import os
import re
import runpy
import tempfile
import time
from datetime import timedelta
from pathlib import Path
from unittest import mock

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from django.conf import settings
from django.core import mail
from django.core.cache import cache
from django.core.exceptions import ImproperlyConfigured
from django.test import SimpleTestCase, override_settings
from django.utils import timezone
from google.auth import crypt, jwt
from google.auth.exceptions import TransportError
from rest_framework.test import APITestCase
from rest_framework.throttling import SimpleRateThrottle
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.tokens import RefreshToken

from . import otp as otp_service
from .models import EmailOTP, PasswordResetOTP, User

REGISTER = '/api/accounts/register/'
VERIFY = '/api/accounts/verify-email/'
RESEND = '/api/accounts/resend-otp/'
LOGIN = '/api/accounts/login/'
REFRESH = '/api/accounts/token/refresh/'
LOGOUT = '/api/accounts/logout/'
FORGOT = '/api/accounts/forgot-password/'
RESET = '/api/accounts/reset-password/'
GOOGLE = '/api/accounts/google-login/'

EMAIL = 'new.person@example.com'
DATA = {
    'first_name': 'Test',
    'email': 'New.Person@Example.com',
    'phone_number': '03001234567',
    'password': 'Str0ng!Passw0rd#',
    'confirm_password': 'Str0ng!Passw0rd#',
}


class EmailOTPTests(APITestCase):
    def setUp(self):
        cache.clear()  # throttle history

    def post(self, url, data):
        with self.captureOnCommitCallbacks(execute=True):
            return self.client.post(url, data, format='json')

    def register(self):
        response = self.post(REGISTER, DATA)
        self.assertEqual(response.status_code, 201, response.data)
        return response

    def sent_code(self):
        return re.search(r'code is (\d{6})', mail.outbox[-1].body).group(1)

    def verify(self, code, email=EMAIL):
        return self.post(VERIFY, {'email': email, 'otp': code})

    def wrong(self, code):
        return f'{(int(code) + 1) % 10 ** 6:06d}'

    def age(self, **fields):
        EmailOTP.objects.update(**fields)

    def past_cooldown(self):
        self.age(last_sent_at=timezone.now() - timedelta(seconds=61))

    def test_registration_is_inactive_and_stores_only_a_hash(self):
        response = self.register()
        self.assertEqual(
            set(response.data), {'id', 'first_name', 'email', 'phone_number'}
        )
        self.assertFalse(User.objects.get(email=EMAIL).is_active)
        self.assertEqual(mail.outbox[-1].to, [EMAIL])
        otp = EmailOTP.objects.get()
        self.assertEqual(len(otp.code_hash), 64)
        self.assertNotIn(self.sent_code(), otp.code_hash)

    def test_invalid_registration_creates_nothing(self):
        response = self.post(REGISTER, {**DATA, 'confirm_password': 'different'})
        self.assertEqual(response.status_code, 400)
        self.assertFalse(User.objects.exists())
        self.assertEqual(mail.outbox, [])

    def test_failed_otp_creation_rolls_back_the_user(self):
        with mock.patch.object(
            EmailOTP.objects, 'create', side_effect=RuntimeError
        ), self.assertRaises(RuntimeError):
            self.post(REGISTER, DATA)
        self.assertFalse(User.objects.exists())

    def test_correct_code_activates_once(self):
        self.register()
        code = self.sent_code()
        self.assertEqual(self.verify(code, 'NEW.person@example.com').status_code, 200)
        self.assertTrue(User.objects.get(email=EMAIL).is_active)
        self.assertFalse(EmailOTP.objects.exists())
        self.assertEqual(self.verify(code).status_code, 400)

    def test_attempts_are_saved_and_limited(self):
        self.register()
        code = self.sent_code()
        for _ in range(5):
            self.assertEqual(self.verify(self.wrong(code)).status_code, 400)
        self.assertEqual(EmailOTP.objects.get().attempts, 5)
        self.assertEqual(self.verify(code).status_code, 400)
        self.assertFalse(User.objects.get(email=EMAIL).is_active)

    def test_expired_code_is_rejected(self):
        self.register()
        self.age(expires_at=timezone.now() - timedelta(seconds=1))
        self.assertEqual(self.verify(self.sent_code()).status_code, 400)

    def test_malformed_code_does_not_use_an_attempt(self):
        self.register()
        self.assertEqual(self.verify('12ab').status_code, 400)
        self.assertEqual(EmailOTP.objects.get().attempts, 0)

    def test_resend_cooldown_then_replaces_code(self):
        self.register()
        first_hash = EmailOTP.objects.get().code_hash
        self.assertEqual(self.post(RESEND, {'email': EMAIL}).status_code, 200)
        self.assertEqual(len(mail.outbox), 1)

        self.past_cooldown()
        self.age(attempts=5)
        with mock.patch.object(otp_service, '_generate_code', return_value='000042'):
            self.post(RESEND, {'email': EMAIL})
        otp = EmailOTP.objects.get()
        self.assertEqual(len(mail.outbox), 2)
        self.assertNotEqual(otp.code_hash, first_hash)
        self.assertEqual(otp.attempts, 0)
        self.assertEqual(self.verify('000042').status_code, 200)

    def test_resend_hourly_limit_and_window_reset(self):
        self.register()
        for _ in range(6):
            self.past_cooldown()
            self.post(RESEND, {'email': EMAIL})
        self.assertEqual(len(mail.outbox), 5)

        self.past_cooldown()
        self.age(window_started_at=timezone.now() - timedelta(hours=1))
        self.post(RESEND, {'email': EMAIL})
        self.assertEqual(len(mail.outbox), 6)

    def test_resend_does_not_reveal_accounts(self):
        unknown = self.post(RESEND, {'email': 'nobody@example.com'})
        self.register()
        self.past_cooldown()
        known = self.post(RESEND, {'email': EMAIL})
        self.assertEqual(unknown.status_code, known.status_code)
        self.assertEqual(unknown.data, known.data)

    def test_disabled_account_cannot_reactivate_itself(self):
        User.objects.create_user(
            username='banned', email='banned@example.com',
            phone_number='0311', password=DATA['password'], is_active=False,
        )
        self.post(RESEND, {'email': 'banned@example.com'})
        self.assertEqual(mail.outbox, [])
        self.assertEqual(
            self.verify('123456', 'banned@example.com').status_code, 400
        )

    def test_send_failure_keeps_account_and_hides_code(self):
        with mock.patch.object(
            otp_service, '_generate_code', return_value='987654'
        ), mock.patch.object(
            otp_service, 'send_mail', side_effect=OSError('987654')
        ), self.assertLogs('accounts.otp', 'ERROR') as logs:
            self.register()
        self.assertTrue(EmailOTP.objects.exists())
        self.assertNotIn('987654', ''.join(logs.output))

    def test_each_endpoint_is_rate_limited_by_ip(self):
        rates = {'register': '1/hour', 'verify_email': '1/hour', 'resend_otp': '1/hour'}
        with mock.patch.object(SimpleRateThrottle, 'THROTTLE_RATES', rates):
            for url in (REGISTER, VERIFY, RESEND):
                self.assertNotEqual(self.post(url, {}).status_code, 429)
                self.assertEqual(self.post(url, {}).status_code, 429)


class LoginTests(APITestCase):
    def setUp(self):
        cache.clear()  # throttle history
        self.user = User.objects.create_user(
            username=EMAIL, email=EMAIL, first_name='Test',
            phone_number=DATA['phone_number'], password=DATA['password'],
        )

    def login(self, email=EMAIL, password=DATA['password']):
        return self.client.post(
            LOGIN, {'email': email, 'password': password}, format='json'
        )

    def deactivate(self):
        self.user.is_active = False
        self.user.save()

    def test_success_returns_working_tokens_and_basic_user_info(self):
        response = self.login(email='New.Person@Example.com')
        self.assertEqual(response.status_code, 200, response.data)
        self.assertEqual(set(response.data), {'access', 'refresh', 'user'})
        self.assertEqual(response.data['user'], {
            'id': self.user.pk,
            'first_name': 'Test',
            'email': EMAIL,
            'phone_number': DATA['phone_number'],
        })
        auth = JWTAuthentication()
        token = auth.get_validated_token(response.data['access'])
        self.assertEqual(auth.get_user(token), self.user)
        RefreshToken(response.data['refresh'])  # raises if invalid

    def test_wrong_password_and_unknown_email_look_the_same(self):
        wrong = self.login(password='wrong-password')
        unknown = self.login(email='nobody@example.com')
        self.assertEqual(wrong.status_code, 401)
        self.assertEqual(unknown.status_code, 401)
        self.assertEqual(wrong.data, unknown.data)
        self.assertNotIn('access', wrong.data)

    def test_unverified_account_is_rejected(self):
        self.deactivate()
        otp_service.create_otp(self.user)
        response = self.login()
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.data['code'], 'email_not_verified')
        self.assertNotIn('access', response.data)
        # Without the password, the account's state is not revealed.
        self.assertEqual(self.login(password='wrong-password').status_code, 401)

    def test_disabled_account_is_rejected(self):
        self.deactivate()
        self.assertEqual(self.login().status_code, 401)


class RefreshTokenTests(APITestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username=EMAIL, email=EMAIL,
            phone_number=DATA['phone_number'], password=DATA['password'],
        )
        self.token = RefreshToken.for_user(self.user)

    def refresh(self, token):
        return self.client.post(REFRESH, {'refresh': str(token)}, format='json')

    def assert_rejected(self, response):
        self.assertEqual(response.status_code, 401, response.data)
        self.assertNotIn('access', response.data)

    def test_valid_token_returns_working_access_token(self):
        response = self.refresh(self.token)
        self.assertEqual(response.status_code, 200, response.data)
        self.assertEqual(set(response.data), {'access'})
        auth = JWTAuthentication()
        token = auth.get_validated_token(response.data['access'])
        self.assertEqual(auth.get_user(token), self.user)

    def test_invalid_tokens_are_rejected(self):
        header, payload, signature = str(self.token).split('.')
        tampered = '.'.join([header, payload, signature[::-1]])
        # An access token must not work as a refresh token.
        for token in ('not-a-token', tampered, self.token.access_token):
            with self.subTest(token=str(token)[:12]):
                response = self.refresh(token)
                self.assert_rejected(response)
                self.assertEqual(response.data['code'], 'token_not_valid')

    def test_missing_token_is_a_bad_request(self):
        response = self.client.post(REFRESH, {}, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertIn('refresh', response.data)

    def test_expired_token_is_rejected(self):
        self.token.set_exp(lifetime=-timedelta(seconds=1))
        response = self.refresh(self.token)
        self.assert_rejected(response)
        self.assertEqual(response.data['code'], 'token_not_valid')

    def test_disabled_or_deleted_user_is_rejected(self):
        self.user.is_active = False
        self.user.save()
        self.assert_rejected(self.refresh(self.token))
        self.user.delete()
        self.assert_rejected(self.refresh(self.token))


class LogoutTests(APITestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username=EMAIL, email=EMAIL,
            phone_number=DATA['phone_number'], password=DATA['password'],
        )
        self.token = RefreshToken.for_user(self.user)
        self.client.credentials(
            HTTP_AUTHORIZATION=f'Bearer {self.token.access_token}'
        )

    def logout(self, token):
        return self.client.post(LOGOUT, {'refresh': str(token)}, format='json')

    def refresh(self, token):
        return self.client.post(REFRESH, {'refresh': str(token)}, format='json')

    def test_logout_blocks_reuse_of_the_refresh_token(self):
        self.assertEqual(self.refresh(self.token).status_code, 200)
        self.assertEqual(self.logout(self.token).status_code, 200)

        reused = self.refresh(self.token)
        self.assertEqual(reused.status_code, 401)
        self.assertNotIn('access', reused.data)
        self.assertEqual(self.logout(self.token).status_code, 400)

    def test_logout_leaves_other_sessions_active(self):
        other_session = RefreshToken.for_user(self.user)
        self.logout(self.token)
        self.assertEqual(self.refresh(other_session).status_code, 200)

    def test_authentication_is_required(self):
        self.client.credentials()
        self.assertEqual(self.logout(self.token).status_code, 401)
        self.assertEqual(self.refresh(self.token).status_code, 200)

    def test_invalid_and_expired_tokens_are_rejected(self):
        expired = RefreshToken.for_user(self.user)
        expired.set_exp(lifetime=-timedelta(seconds=1))
        for token in ('not-a-token', '', expired, self.token.access_token):
            with self.subTest(token=str(token)[:12]):
                response = self.logout(token)
                self.assertEqual(response.status_code, 400)
                self.assertIn('refresh', response.data)

    def test_cannot_log_out_another_user(self):
        other = User.objects.create_user(
            username='other', email='other@example.com',
            phone_number='0311', password=DATA['password'],
        )
        token = RefreshToken.for_user(other)
        self.assertEqual(self.logout(token).status_code, 400)
        self.assertEqual(self.refresh(token).status_code, 200)


class PasswordResetTests(APITestCase):
    NEW_PASSWORD = 'N3w!Secret#Phrase'

    def setUp(self):
        cache.clear()  # throttle history
        self.user = User.objects.create_user(
            username=EMAIL, email=EMAIL, first_name='Test',
            phone_number=DATA['phone_number'], password=DATA['password'],
        )

    def forgot(self, email=EMAIL):
        with self.captureOnCommitCallbacks(execute=True):
            return self.client.post(FORGOT, {'email': email}, format='json')

    def request_code(self):
        self.assertEqual(self.forgot().status_code, 200)
        return re.search(r'code is (\d{6})', mail.outbox[-1].body).group(1)

    def reset(self, code, password=NEW_PASSWORD, email=EMAIL):
        return self.client.post(
            RESET, {'email': email, 'otp': code, 'new_password': password},
            format='json',
        )

    def wrong(self, code):
        return f'{(int(code) + 1) % 10 ** 6:06d}'

    def past_cooldown(self):
        PasswordResetOTP.objects.update(
            last_sent_at=timezone.now() - timedelta(seconds=61)
        )

    def assert_password(self, password):
        self.user.refresh_from_db()
        self.assertTrue(self.user.check_password(password))

    def test_forgot_emails_a_code_and_stores_only_a_hash(self):
        code = self.request_code()
        self.assertEqual(mail.outbox[-1].to, [EMAIL])
        otp = PasswordResetOTP.objects.get()
        self.assertEqual(len(otp.code_hash), 64)
        self.assertNotIn(code, otp.code_hash)
        lifetime = otp.expires_at - otp.last_sent_at
        self.assertEqual(lifetime, timedelta(minutes=10))

    def test_forgot_does_not_reveal_accounts(self):
        known = self.forgot()
        unknown = self.forgot('nobody@example.com')
        self.assertEqual(known.status_code, unknown.status_code)
        self.assertEqual(known.data, unknown.data)
        self.assertEqual(len(mail.outbox), 1)

    def test_forgot_ignores_inactive_accounts(self):
        self.user.is_active = False
        self.user.save()
        self.assertEqual(self.forgot().status_code, 200)
        self.assertEqual(mail.outbox, [])

    def test_forgot_cooldown_and_hourly_limit(self):
        self.forgot()
        self.forgot()
        self.assertEqual(len(mail.outbox), 1)
        for _ in range(6):
            self.past_cooldown()
            self.forgot()
        self.assertEqual(len(mail.outbox), 5)

    def test_new_code_replaces_the_old_one(self):
        with mock.patch.object(otp_service, '_generate_code', return_value='111111'):
            self.forgot()
        self.past_cooldown()
        with mock.patch.object(otp_service, '_generate_code', return_value='222222'):
            self.forgot()
        self.assertEqual(self.reset('111111').status_code, 400)
        self.assertEqual(self.reset('222222').status_code, 200)

    def test_reset_changes_password_once_and_ends_sessions(self):
        tokens = [RefreshToken.for_user(self.user) for _ in range(2)]
        other = User.objects.create_user(
            username='other', email='other@example.com',
            phone_number='0311', password=DATA['password'],
        )
        other_token = RefreshToken.for_user(other)
        code = self.request_code()

        response = self.reset(code, email='New.Person@Example.com')
        self.assertEqual(response.status_code, 200, response.data)
        self.assert_password(self.NEW_PASSWORD)

        def refresh(token):
            return self.client.post(
                REFRESH, {'refresh': str(token)}, format='json'
            ).status_code

        self.assertEqual([refresh(token) for token in tokens], [401, 401])
        self.assertEqual(refresh(other_token), 200)

        self.assertEqual(self.reset(code, 'An0ther!Secret#').status_code, 400)
        self.assert_password(self.NEW_PASSWORD)

    def test_failed_reset_keeps_password_and_sessions(self):
        token = RefreshToken.for_user(self.user)
        code = self.request_code()
        self.assertEqual(self.reset(self.wrong(code)).status_code, 400)
        self.assert_password(DATA['password'])
        response = self.client.post(REFRESH, {'refresh': str(token)}, format='json')
        self.assertEqual(response.status_code, 200)

    def test_attempts_are_saved_and_limited(self):
        code = self.request_code()
        for _ in range(5):
            self.reset(self.wrong(code))
        self.assertEqual(PasswordResetOTP.objects.get().attempts, 5)
        self.assertEqual(self.reset(code).status_code, 400)
        self.assert_password(DATA['password'])

    def test_expired_code_is_rejected(self):
        code = self.request_code()
        PasswordResetOTP.objects.update(expires_at=timezone.now())
        self.assertEqual(self.reset(code).status_code, 400)
        self.assert_password(DATA['password'])

    def test_unknown_email_and_wrong_code_look_the_same(self):
        code = self.request_code()
        wrong = self.reset(self.wrong(code))
        unknown = self.reset(code, email='nobody@example.com')
        self.assertEqual(wrong.status_code, unknown.status_code)
        self.assertEqual(wrong.data, unknown.data)

    def test_rejected_password_does_not_use_up_the_code(self):
        code = self.request_code()
        # Too short, then too similar to the user's email.
        for password in ('123', 'new.person@example'):
            response = self.reset(code, password)
            self.assertEqual(response.status_code, 400)
            self.assertIn('new_password', response.data)
        self.assert_password(DATA['password'])
        self.assertEqual(self.reset(code).status_code, 200)

    def test_both_endpoints_are_rate_limited_by_ip(self):
        rates = {'forgot_password': '1/hour', 'reset_password': '1/hour'}
        with mock.patch.object(SimpleRateThrottle, 'THROTTLE_RATES', rates):
            for url in (FORGOT, RESET):
                codes = [self.client.post(url, {}).status_code for _ in range(2)]
                self.assertEqual(codes, [400, 429])


def make_google_key():
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    private = key.private_bytes(
        serialization.Encoding.PEM,
        serialization.PrivateFormat.TraditionalOpenSSL,
        serialization.NoEncryption(),
    )
    public = key.public_key().public_bytes(
        serialization.Encoding.PEM,
        serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    return crypt.RSASigner.from_string(private, key_id='test-key'), public


@override_settings(GOOGLE_CLIENT_ID='qent-client-id')
class GoogleLoginTests(APITestCase):
    """Only the download of Google's public keys is faked."""

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.signer, cls.public_key = make_google_key()

    def setUp(self):
        cache.clear()  # throttle history
        patcher = mock.patch(
            'google.oauth2.id_token._fetch_certs',
            return_value={'test-key': self.public_key},
        )
        self.fetch_certs = patcher.start()
        self.addCleanup(patcher.stop)

    def token(self, signer=None, **changes):
        now = int(time.time())
        claims = {
            'iss': 'https://accounts.google.com',
            'aud': 'qent-client-id',
            'sub': 'google-123',
            'email': 'Some.One@gmail.com',
            'email_verified': True,
            'given_name': 'Some',
            'iat': now,
            'exp': now + 3600,
            **changes,
        }
        return jwt.encode(signer or self.signer, claims).decode()

    def login(self, token=None, **extra):
        return self.client.post(
            GOOGLE, {'id_token': token or self.token(), **extra}, format='json'
        )

    def make_user(self, **fields):
        return User.objects.create_user(**{
            'username': 'some.one', 'email': 'some.one@gmail.com',
            'phone_number': '0300', 'password': DATA['password'], **fields,
        })

    def assert_rejected(self, response, status_code, code=None):
        self.assertEqual(response.status_code, status_code, response.data)
        self.assertNotIn('access', response.data)
        if code:
            self.assertEqual(response.data['code'], code)

    def test_new_user_is_created_from_google_data_only(self):
        response = self.login(email='evil@example.com', first_name='Evil')
        self.assertEqual(response.status_code, 200, response.data)
        self.assertEqual(set(response.data), {'access', 'refresh', 'user'})
        user = User.objects.get()
        self.assertEqual(response.data['user'], {
            'id': user.pk, 'first_name': 'Some',
            'email': 'some.one@gmail.com', 'phone_number': None,
        })
        self.assertTrue(user.is_active)
        self.assertFalse(user.has_usable_password())
        auth = JWTAuthentication()
        token = auth.get_validated_token(response.data['access'])
        self.assertEqual(auth.get_user(token), user)
        RefreshToken(response.data['refresh'])  # raises if invalid

    def test_several_google_users_can_have_no_phone_number(self):
        self.login()
        other = self.token(sub='google-456', email='other@gmail.com')
        self.assertEqual(self.login(other).status_code, 200)
        self.assertEqual(User.objects.filter(phone_number=None).count(), 2)

    def test_returning_user_is_matched_by_google_id(self):
        first = self.login()
        again = self.login(self.token(email='renamed@gmail.com'))
        self.assertEqual(again.status_code, 200)
        self.assertEqual(again.data['user']['id'], first.data['user']['id'])
        self.assertEqual(User.objects.count(), 1)

    def test_invalid_tokens_are_rejected(self):
        now = int(time.time())
        other_signer, _ = make_google_key()
        tokens = {
            'malformed': 'not-a-token',
            'wrong signature': self.token(signer=other_signer),
            'other app': self.token(aud='another-client-id'),
            'wrong issuer': self.token(iss='https://evil.example.com'),
            'expired': self.token(iat=now - 7200, exp=now - 3600),
            'unverified email': self.token(email_verified=False),
        }
        for name, token in tokens.items():
            with self.subTest(name):
                self.assert_rejected(self.login(token), 401)
        self.assertFalse(User.objects.exists())

    def test_missing_token_is_a_bad_request(self):
        response = self.client.post(GOOGLE, {}, format='json')
        self.assert_rejected(response, 400)

    def test_verified_account_with_same_gmail_is_linked(self):
        user = self.make_user()
        response = self.login()
        self.assertEqual(response.status_code, 200, response.data)
        user.refresh_from_db()
        self.assertEqual(response.data['user']['id'], user.pk)
        self.assertEqual(user.google_id, 'google-123')
        self.assertTrue(user.check_password(DATA['password']))
        self.assertEqual(user.phone_number, '0300')

    def test_existing_account_with_non_google_mailbox_is_not_linked(self):
        user = self.make_user(email='me@example.com')
        response = self.login(self.token(email='me@example.com'))
        self.assert_rejected(response, 409, 'email_already_registered')
        user.refresh_from_db()
        self.assertIsNone(user.google_id)

    def test_account_linked_to_another_google_user_is_not_relinked(self):
        self.make_user(google_id='someone-else')
        self.assert_rejected(self.login(), 409, 'email_already_registered')

    def test_unverified_account_is_taken_over_without_old_password(self):
        user = self.make_user(is_active=False)
        otp_service.create_otp(user)
        self.assertEqual(self.login().status_code, 200)
        user.refresh_from_db()
        self.assertTrue(user.is_active)
        self.assertFalse(user.has_usable_password())
        self.assertIsNone(user.phone_number)
        self.assertFalse(EmailOTP.objects.exists())

    def test_disabled_accounts_are_rejected(self):
        user = self.make_user(is_active=False)
        self.assert_rejected(self.login(), 403, 'account_disabled')
        user.google_id = 'google-123'
        user.save()
        self.assert_rejected(self.login(), 403, 'account_disabled')
        user.refresh_from_db()
        self.assertFalse(user.is_active)

    def test_missing_client_id_or_google_outage_is_unavailable(self):
        with override_settings(GOOGLE_CLIENT_ID=''), \
                self.assertLogs('accounts.google', 'ERROR'):
            self.assert_rejected(self.login(), 503)
        self.fetch_certs.side_effect = TransportError('offline')
        with self.assertLogs('accounts.google', 'ERROR'):
            self.assert_rejected(self.login(), 503)

    def test_staff_and_superusers_cannot_use_google_login(self):
        for number, role in enumerate(('is_staff', 'is_superuser')):
            with self.subTest(role):
                email = f'{role}@gmail.com'
                user = self.make_user(
                    username=role, email=email, phone_number=str(number),
                    **{role: True},
                )
                token = self.token(sub=role, email=email)
                self.assert_rejected(
                    self.login(token), 403, 'google_login_not_allowed'
                )
                user.refresh_from_db()
                self.assertIsNone(user.google_id)
                self.assertTrue(user.check_password(DATA['password']))

                # Also when the account was linked before becoming staff.
                user.google_id = role
                user.save()
                self.assert_rejected(
                    self.login(token), 403, 'google_login_not_allowed'
                )

    def test_unverified_staff_account_is_not_taken_over(self):
        user = self.make_user(is_active=False, is_staff=True)
        otp_service.create_otp(user)
        self.assert_rejected(self.login(), 403, 'google_login_not_allowed')
        user.refresh_from_db()
        self.assertFalse(user.is_active)
        self.assertTrue(user.has_usable_password())

    def test_google_only_user_can_set_a_password(self):
        self.login()
        user = User.objects.get()
        self.assertFalse(user.has_usable_password())

        with self.captureOnCommitCallbacks(execute=True):
            self.client.post(FORGOT, {'email': user.email}, format='json')
        self.assertEqual(mail.outbox[-1].to, [user.email])
        code = re.search(r'code is (\d{6})', mail.outbox[-1].body).group(1)
        response = self.client.post(
            RESET,
            {'email': user.email, 'otp': code, 'new_password': DATA['password']},
            format='json',
        )
        self.assertEqual(response.status_code, 200, response.data)

        response = self.client.post(
            LOGIN, {'email': user.email, 'password': DATA['password']},
            format='json',
        )
        self.assertEqual(response.status_code, 200, response.data)
        self.assertEqual(self.login().status_code, 200)  # Google still works


class ForwardedForThrottleTests(APITestCase):
    def setUp(self):
        cache.clear()  # throttle history

    def statuses(self, *forwarded_for):
        rates = {'login': '1/hour'}
        with mock.patch.object(SimpleRateThrottle, 'THROTTLE_RATES', rates):
            return [
                self.client.post(
                    LOGIN, {}, format='json', HTTP_X_FORWARDED_FOR=value
                ).status_code
                for value in forwarded_for
            ]

    def proxies(self, number):
        return override_settings(
            REST_FRAMEWORK={**settings.REST_FRAMEWORK, 'NUM_PROXIES': number}
        )

    def test_header_is_ignored_without_a_proxy(self):
        with self.proxies(0):
            self.assertEqual(self.statuses('1.1.1.1', '2.2.2.2'), [400, 429])

    def test_only_the_address_added_by_the_proxy_counts(self):
        with self.proxies(1):
            # The client faked the first address; the proxy added the second.
            self.assertEqual(
                self.statuses('1.1.1.1, 5.5.5.5', '2.2.2.2, 5.5.5.5'), [400, 429]
            )
            self.assertEqual(self.statuses('1.1.1.1, 6.6.6.6'), [400])


class SettingsTests(SimpleTestCase):
    PATH = Path(settings.BASE_DIR) / 'config' / 'settings.py'

    def load(self, **variables):
        names = ('DJANGO_SECRET_KEY', 'DJANGO_NUM_PROXIES')
        environ = {k: v for k, v in os.environ.items() if k not in names}
        with mock.patch.dict(os.environ, {**environ, **variables}, clear=True):
            return runpy.run_path(str(self.PATH))

    def test_secret_key_comes_only_from_the_environment(self):
        loaded = self.load(DJANGO_SECRET_KEY='from-environment')
        self.assertEqual(loaded['SECRET_KEY'], 'from-environment')
        for variables in ({}, {'DJANGO_SECRET_KEY': ''}):
            with self.assertRaises(ImproperlyConfigured):
                self.load(**variables)

    def test_proxy_count_defaults_to_zero_and_is_configurable(self):
        loaded = self.load(DJANGO_SECRET_KEY='x')
        self.assertEqual(loaded['REST_FRAMEWORK']['NUM_PROXIES'], 0)
        loaded = self.load(DJANGO_SECRET_KEY='x', DJANGO_NUM_PROXIES='2')
        self.assertEqual(loaded['REST_FRAMEWORK']['NUM_PROXIES'], 2)

    def test_email_password_strips_spaces(self):
        loaded = self.load(
            DJANGO_SECRET_KEY='x',
            QENT_EMAIL_HOST_USER=' sender@gmail.com ',
            QENT_EMAIL_HOST_PASSWORD='abcd efgh ijkl mnop',
        )
        self.assertEqual(loaded['EMAIL_USER'], 'sender@gmail.com')
        self.assertEqual(loaded['EMAIL_PASSWORD'], 'abcdefghijklmnop')
        self.assertEqual(
            loaded['MAILERS']['default']['BACKEND'],
            'django.core.mail.backends.smtp.EmailBackend',
        )


class EnvLoaderTests(SimpleTestCase):
    def test_load_env_respects_existing_vars_quotes_comments_and_blanks(self):
        from config.env import load_env

        with tempfile.TemporaryDirectory() as tmp:
            env_file = Path(tmp) / '.env'
            env_file.write_text(
                '\n'.join([
                    '# comment line',
                    '',
                    'NEW_KEY="quoted value"',
                    "SINGLE_KEY='single'",
                    'export EXPORTED_KEY=abc',
                    'EXISTING_KEY=from_file',
                    'BLANK_KEY=',
                    'INVALID_LINE_WITHOUT_EQUALS',
                ]),
                encoding='utf-8',
            )
            with mock.patch.dict(
                os.environ, {'EXISTING_KEY': 'from_os'}, clear=True
            ):
                load_env(env_file)
                self.assertEqual(os.environ['NEW_KEY'], 'quoted value')
                self.assertEqual(os.environ['SINGLE_KEY'], 'single')
                self.assertEqual(os.environ['EXPORTED_KEY'], 'abc')
                self.assertEqual(os.environ['EXISTING_KEY'], 'from_os')
                self.assertNotIn('BLANK_KEY', os.environ)
