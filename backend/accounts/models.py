
from django.conf import settings
from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    email = models.EmailField(unique=True)
    # Empty for users who signed up with Google, which does not share it.
    phone_number = models.CharField(
        max_length=20, unique=True, null=True, blank=True
    )
    google_id = models.CharField(
        max_length=255, unique=True, null=True, blank=True, editable=False
    )
    profile_picture = models.ImageField(
        upload_to='profile_pictures/',
        blank=True,
        null=True
    )

    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['username', 'phone_number']

    def __str__(self):
        return self.email


class OneTimeCode(models.Model):
    """Fields shared by all emailed codes. See accounts/otp.py."""

    code_hash = models.CharField(max_length=64)
    expires_at = models.DateTimeField()
    attempts = models.PositiveSmallIntegerField(default=0)
    last_sent_at = models.DateTimeField()
    window_started_at = models.DateTimeField()
    send_count = models.PositiveSmallIntegerField(default=0)

    class Meta:
        abstract = True


class EmailOTP(OneTimeCode):
    """Pending email verification. The row is deleted once the user verifies."""

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='email_otp',
    )

    def __str__(self):
        return f'Email OTP for user {self.user_id}'


class PasswordResetOTP(OneTimeCode):
    """Pending password reset. The row is deleted once the password is reset."""

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name='password_reset_otp',
    )

    def __str__(self):
        return f'Password reset OTP for user {self.user_id}'
