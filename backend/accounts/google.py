"""Google Sign-In: ID token verification and account matching."""

import logging
from functools import partial

from django.conf import settings
from django.db import IntegrityError, transaction
from google.auth.exceptions import GoogleAuthError, TransportError
from google.auth.transport.requests import Request
from google.oauth2 import id_token
from rest_framework import status
from rest_framework.exceptions import (
    APIException,
    AuthenticationFailed,
    PermissionDenied,
)

from .models import User

logger = logging.getLogger(__name__)

REQUEST_TIMEOUT = 10  # seconds, for fetching Google's public keys
CLOCK_SKEW = 10  # seconds


class GoogleLoginUnavailable(APIException):
    status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    default_detail = 'Google login is not available right now.'


class EmailConflict(APIException):
    status_code = status.HTTP_409_CONFLICT
    default_detail = {
        'detail': 'An account with this email already exists. '
                  'Log in with your password.',
        'code': 'email_already_registered',
    }


def verify_google_token(token):
    """Return the claims of a valid Google ID token, or raise an API error."""
    if not settings.GOOGLE_CLIENT_ID:
        # Without an audience, Google's library would accept tokens issued to
        # any other app, so never continue without one.
        logger.error('GOOGLE_CLIENT_ID is not set.')
        raise GoogleLoginUnavailable

    try:
        claims = id_token.verify_oauth2_token(
            token,
            partial(Request(), timeout=REQUEST_TIMEOUT),
            audience=settings.GOOGLE_CLIENT_ID,
            clock_skew_in_seconds=CLOCK_SKEW,
        )
    except TransportError:
        logger.error("Could not fetch Google's public keys.")
        raise GoogleLoginUnavailable
    except (ValueError, GoogleAuthError):
        raise AuthenticationFailed('Invalid Google token.')

    if (
        not claims.get('sub')
        or not claims.get('email')
        or claims.get('email_verified') is not True
    ):
        raise AuthenticationFailed('Invalid Google token.')
    return claims


def get_google_user(claims, generate_username):
    """Return the active user for verified claims, creating one if needed."""
    try:
        return _find_or_create(claims, generate_username)
    except IntegrityError:
        # Another request created the same account at the same moment.
        return _find_or_create(claims, generate_username)


@transaction.atomic
def _find_or_create(claims, generate_username):
    # Google's "sub" never changes, while a person's email address can.
    google_id = claims['sub']
    email = claims['email'].lower()
    first_name = (claims.get('given_name') or claims.get('name') or '')[:150]
    users = User.objects.select_for_update()

    user = users.filter(google_id=google_id).first()
    if user is None:
        user = users.filter(email__iexact=email).first()
        if user is None:
            return User.objects.create_user(
                username=generate_username(email),
                email=email,
                first_name=first_name,
                google_id=google_id,
            )

        if user.google_id or not _google_controls_email(claims, email):
            raise EmailConflict
        _reject_staff(user)
        if not user.is_active and hasattr(user, 'email_otp'):
            _take_over_unverified_account(user, first_name)
        if user.is_active:
            user.google_id = google_id
            user.save()

    _reject_staff(user)
    if not user.is_active:
        raise PermissionDenied({
            'detail': 'This account is disabled.',
            'code': 'account_disabled',
        })
    return user


def _reject_staff(user):
    # A Google account must not become a second way into an admin account.
    if user.is_staff or user.is_superuser:
        raise PermissionDenied({
            'detail': 'Google login is not available for this account.',
            'code': 'google_login_not_allowed',
        })


def _google_controls_email(claims, email):
    """Whether Google itself runs the mailbox (Gmail or Google Workspace).

    For other addresses Google only checked ownership once, possibly long ago,
    which is not enough to open an account that already exists.
    """
    return email.endswith('@gmail.com') or bool(claims.get('hd'))


def _take_over_unverified_account(user, first_name):
    # Whoever registered never proved they own this email. Drop the details
    # they chose, so that they cannot log in with their password.
    user.set_unusable_password()
    user.phone_number = None
    user.first_name = first_name
    user.is_active = True
    user.email_otp.delete()
