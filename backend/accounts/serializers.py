from django.contrib.auth import get_user_model
from django.contrib.auth.backends import AllowAllUsersModelBackend
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import transaction
from rest_framework import serializers
from rest_framework.exceptions import AuthenticationFailed, PermissionDenied
from rest_framework.validators import UniqueValidator
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.serializers import TokenRefreshSerializer
from rest_framework_simplejwt.settings import api_settings as jwt_settings
from rest_framework_simplejwt.tokens import RefreshToken

from .google import get_google_user, verify_google_token
from .otp import create_otp

User = get_user_model()


class RegisterSerializer(serializers.ModelSerializer):
    first_name = serializers.CharField(max_length=150)
    email = serializers.EmailField(
        max_length=254,
        validators=[
            UniqueValidator(
                queryset=User.objects.all(),
                lookup='iexact',
                message='A user with this email already exists.',
            )
        ],
    )
    phone_number = serializers.CharField(
        max_length=20,
        validators=[
            UniqueValidator(
                queryset=User.objects.all(),
                message='A user with this phone number already exists.',
            )
        ],
    )
    password = serializers.CharField(write_only=True, trim_whitespace=False)
    confirm_password = serializers.CharField(write_only=True, trim_whitespace=False)

    class Meta:
        model = User
        fields = [
            'id',
            'first_name',
            'email',
            'phone_number',
            'password',
            'confirm_password',
        ]

    def validate_email(self, value):
        return value.lower()

    def validate(self, attrs):
        if attrs['password'] != attrs['confirm_password']:
            raise serializers.ValidationError(
                {'confirm_password': 'Passwords do not match.'}
            )

        attrs['username'] = self._generate_username(attrs['email'])

        # An unsaved user lets Django reject passwords similar to these values.
        user = User(
            username=attrs['username'],
            email=attrs['email'],
            first_name=attrs['first_name'],
        )
        try:
            validate_password(attrs['password'], user=user)
        except DjangoValidationError as error:
            raise serializers.ValidationError({'password': error.messages})

        return attrs

    @transaction.atomic
    def create(self, validated_data):
        validated_data.pop('confirm_password')
        user = User.objects.create_user(**validated_data, is_active=False)
        create_otp(user)
        return user

    @staticmethod
    def _generate_username(email):
        # Usernames are limited to letters, digits and @.+-_ (150 characters),
        # while valid emails can be longer or contain other characters.
        max_length = User._meta.get_field('username').max_length
        base = ''.join(c for c in email if c.isalnum() or c in '@.+-_')
        username = base[:max_length]

        number = 1
        while User.objects.filter(username__iexact=username).exists():
            suffix = f'_{number}'
            username = base[:max_length - len(suffix)] + suffix
            number += 1

        return username


class ResendOTPSerializer(serializers.Serializer):
    email = serializers.EmailField(max_length=254)


class VerifyEmailSerializer(ResendOTPSerializer):
    otp = serializers.RegexField(
        r'^[0-9]{6}$',
        error_messages={'invalid': 'Enter the 6-digit code.'},
    )


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['id', 'first_name', 'email', 'phone_number']


def login_data(user):
    refresh = RefreshToken.for_user(user)
    return {
        'access': str(refresh.access_token),
        'refresh': str(refresh),
        'user': UserSerializer(user).data,
    }


class LoginSerializer(serializers.Serializer):
    email = serializers.EmailField(max_length=254)
    password = serializers.CharField(trim_whitespace=False)

    def validate_email(self, value):
        return value.lower()

    def validate(self, attrs):
        # This backend checks the password of inactive users too, so only someone
        # who knows the password can learn that an account is unverified.
        user = AllowAllUsersModelBackend().authenticate(
            self.context.get('request'),
            username=attrs['email'],
            password=attrs['password'],
        )

        if user is not None and not user.is_active and hasattr(user, 'email_otp'):
            raise PermissionDenied({
                'detail': 'Verify your email before logging in.',
                'code': 'email_not_verified',
            })
        if user is None or not user.is_active:
            raise AuthenticationFailed('Incorrect email or password.')

        return login_data(user)


class RefreshTokenSerializer(TokenRefreshSerializer):
    def validate(self, attrs):
        try:
            return super().validate(attrs)
        except User.DoesNotExist:
            # Simple JWT does not handle tokens whose user has been deleted.
            raise TokenError('Token is invalid')


class LogoutSerializer(serializers.Serializer):
    refresh = serializers.CharField()

    def validate_refresh(self, value):
        message = 'Token is invalid or expired.'
        try:
            token = RefreshToken(value)  # also rejects blacklisted tokens
        except TokenError:
            raise serializers.ValidationError(message)

        # Users may only log out their own sessions.
        user_id = token.get(jwt_settings.USER_ID_CLAIM)
        if str(user_id) != str(self.context['request'].user.pk):
            raise serializers.ValidationError(message)

        return token

    def save(self):
        self.validated_data['refresh'].blacklist()


class ForgotPasswordSerializer(serializers.Serializer):
    email = serializers.EmailField(max_length=254)


class ResetPasswordSerializer(VerifyEmailSerializer):
    new_password = serializers.CharField(trim_whitespace=False)

    def validate_new_password(self, value):
        # Checks that need the user run later, once the code is confirmed.
        try:
            validate_password(value)
        except DjangoValidationError as error:
            raise serializers.ValidationError(error.messages)
        return value


class GoogleLoginSerializer(serializers.Serializer):
    id_token = serializers.CharField()

    def validate(self, attrs):
        claims = verify_google_token(attrs['id_token'])
        user = get_google_user(claims, RegisterSerializer._generate_username)
        return login_data(user)
