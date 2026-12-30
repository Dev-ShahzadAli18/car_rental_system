"""Email one-time codes: creation, delivery and verification."""

import logging
import secrets
from datetime import timedelta
from typing import NamedTuple

from django.contrib.auth.password_validation import validate_password
from django.core.mail import send_mail
from django.db import transaction
from django.utils import timezone
from django.utils.crypto import constant_time_compare, salted_hmac
from rest_framework_simplejwt.token_blacklist.models import (
    BlacklistedToken,
    OutstandingToken,
)

from .models import EmailOTP, PasswordResetOTP, User

logger = logging.getLogger(__name__)

CODE_LIFETIME = timedelta(minutes=10)
MAX_ATTEMPTS = 5
RESEND_COOLDOWN = timedelta(seconds=60)
SEND_WINDOW = timedelta(hours=1)
MAX_SENDS_PER_WINDOW = 5


class Purpose(NamedTuple):
    salt: str  # keeps a code for one purpose from matching another
    subject: str
    message: str


VERIFY_EMAIL = Purpose(
    salt='accounts.email_otp',
    subject='Your Qent verification code',
    message='Your verification code is {code}. It expires in {minutes} minutes.\n\n'
            'If you did not sign up for Qent, ignore this email.',
)
RESET_PASSWORD = Purpose(
    salt='accounts.password_reset_otp',
    subject='Your Qent password reset code',
    message='Your password reset code is {code}. It expires in {minutes} minutes.\n\n'
            'If you did not ask to reset your password, ignore this email.',
)


def _generate_code():
    return f'{secrets.randbelow(10 ** 6):06d}'


def _hash_code(user_id, code, purpose):
    # Keyed with SECRET_KEY, so a leaked table cannot be brute-forced alone.
    return salted_hmac(
        purpose.salt, f'{user_id}:{code}', algorithm='sha256'
    ).hexdigest()


def _send_code(user_id, email, code, purpose):
    minutes = int(CODE_LIFETIME.total_seconds() // 60)
    try:
        send_mail(
            purpose.subject,
            purpose.message.format(code=code, minutes=minutes),
            None,  # DEFAULT_FROM_EMAIL
            [email],
        )
    except Exception as error:
        # Log the error type only: the message body contains the code.
        logger.error(
            'Could not send "%s" email to user %s (%s)',
            purpose.subject, user_id, type(error).__name__,
        )


def _send_after_commit(user, code, purpose):
    user_id, email = user.pk, user.email
    transaction.on_commit(lambda: _send_code(user_id, email, code, purpose))


def _create_code(model, user, purpose):
    code = _generate_code()
    now = timezone.now()
    model.objects.create(
        user=user,
        code_hash=_hash_code(user.pk, code, purpose),
        expires_at=now + CODE_LIFETIME,
        last_sent_at=now,
        window_started_at=now,
        send_count=1,
    )
    _send_after_commit(user, code, purpose)


def _renew_code(otp, purpose):
    """Replace and email the code, unless a per-account limit applies."""
    now = timezone.now()
    if now - otp.last_sent_at < RESEND_COOLDOWN:
        return
    if now - otp.window_started_at >= SEND_WINDOW:
        otp.window_started_at = now
        otp.send_count = 0
    if otp.send_count >= MAX_SENDS_PER_WINDOW:
        return

    code = _generate_code()
    otp.code_hash = _hash_code(otp.user_id, code, purpose)
    otp.expires_at = now + CODE_LIFETIME
    otp.attempts = 0
    otp.last_sent_at = now
    otp.send_count += 1
    otp.save()
    _send_after_commit(otp.user, code, purpose)


def _check_code(otp, code, purpose):
    """Return True if the code is valid. Counts a wrong code as an attempt.

    The caller must not raise after False, or the attempt is rolled back.
    """
    if otp.attempts >= MAX_ATTEMPTS or timezone.now() >= otp.expires_at:
        return False
    if constant_time_compare(
        otp.code_hash, _hash_code(otp.user_id, code, purpose)
    ):
        return True
    otp.attempts += 1
    otp.save(update_fields=['attempts'])
    return False


def _locked_pending_otp(email):
    """Return the locked OTP row of an unverified account, or None."""
    return (
        EmailOTP.objects.select_for_update()
        .select_related('user')
        .filter(user__email__iexact=email, user__is_active=False)
        .first()
    )


def create_otp(user):
    """Create the first code for a newly registered user and email it."""
    _create_code(EmailOTP, user, VERIFY_EMAIL)


@transaction.atomic
def resend_otp(email):
    """Send a new verification code, unless a per-account limit applies."""
    otp = _locked_pending_otp(email)
    if otp is not None:
        _renew_code(otp, VERIFY_EMAIL)


@transaction.atomic
def verify_otp(email, code):
    """Activate the account if the code is correct. Return True on success."""
    otp = _locked_pending_otp(email)
    if otp is None or not _check_code(otp, code, VERIFY_EMAIL):
        return False

    otp.user.is_active = True
    otp.user.save(update_fields=['is_active'])
    otp.delete()
    return True


def _locked_active_user(email):
    """Return the locked user, so reset requests for one account run in turn."""
    return (
        User.objects.select_for_update()
        .filter(email__iexact=email, is_active=True)
        .first()
    )


@transaction.atomic
def send_password_reset_otp(email):
    """Email a reset code to an active user, within the per-account limits.

    Google-only users can use this too, to set their first password.
    """
    user = _locked_active_user(email)
    if user is None:
        return

    otp = PasswordResetOTP.objects.filter(user=user).first()
    if otp is None:
        _create_code(PasswordResetOTP, user, RESET_PASSWORD)
    else:
        _renew_code(otp, RESET_PASSWORD)


@transaction.atomic
def reset_password(email, code, new_password):
    """Set the password if the code is correct. Return True on success.

    Raises Django's ValidationError if the code is correct but the password is
    too similar to the user's details. The code then stays valid.
    """
    user = _locked_active_user(email)
    if user is None:
        return False
    otp = PasswordResetOTP.objects.filter(user=user).first()
    if otp is None or not _check_code(otp, code, RESET_PASSWORD):
        return False

    validate_password(new_password, user=user)
    user.set_password(new_password)
    user.save(update_fields=['password'])
    otp.delete()
    _blacklist_refresh_tokens(user)
    return True


def _blacklist_refresh_tokens(user):
    tokens = OutstandingToken.objects.filter(
        user=user, blacklistedtoken__isnull=True
    )
    BlacklistedToken.objects.bulk_create(
        [BlacklistedToken(token=token) for token in tokens],
        ignore_conflicts=True,
    )
