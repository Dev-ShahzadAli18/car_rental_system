import 'dart:convert';

import 'package:car_rental_system/models/user.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';

class GoogleAuthResult {
  const GoogleAuthResult.success() : errorMessage = null, cancelled = false;

  const GoogleAuthResult.cancelled() : errorMessage = null, cancelled = true;

  const GoogleAuthResult.failure(this.errorMessage) : cancelled = false;

  final String? errorMessage;
  final bool cancelled;

  bool get isSuccess => !cancelled && errorMessage == null;
}

class SignInResult {
  const SignInResult.success()
    : errorMessage = null,
      emailNotVerified = false;

  const SignInResult.emailNotVerified()
    : errorMessage = null,
      emailNotVerified = true;

  const SignInResult.failure(this.errorMessage) : emailNotVerified = false;

  final String? errorMessage;
  final bool emailNotVerified;

  bool get isSuccess => !emailNotVerified && errorMessage == null;
}

/// Accounts and login, using the Django backend.
class AuthService {
  static const _googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');
  static const _storage = FlutterSecureStorage();
  static const _sessionKey = 'session';
  static const _shortTimeout = Duration(seconds: 5);

  static bool _googleReady = false;
  static UserModel? _user;
  static String? _refreshToken;

  static bool get isLoggedIn => _user != null;

  static UserModel? get currentUser => _user;

  /// Loads the saved login when the app starts.
  static Future<void> restoreSession() async {
    try {
      final saved = await _storage.read(key: _sessionKey);
      if (saved == null) return;

      final session = jsonDecode(saved) as Map<String, dynamic>;
      final refreshToken = session['refresh'] as String;
      final user = UserModel.fromMap(session['user'] as Map<String, dynamic>);
      try {
        await _newAccessToken(refreshToken);
      } on ApiException catch (error) {
        if (error.statusCode == 401) {
          await _clearSession(); // expired, logged out or disabled
          return;
        }
        // Stay logged in when the server cannot be reached.
      }
      _refreshToken = refreshToken;
      _user = user;
    } catch (error) {
      debugPrint('AuthService.restoreSession: ${error.runtimeType}');
    }
  }

  static Future<SignInResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _startSession(
        await ApiClient.post('login', {'email': email, 'password': password}),
      );
      return const SignInResult.success();
    } on ApiException catch (error) {
      if (error.code == 'email_not_verified') {
        return const SignInResult.emailNotVerified();
      }
      return SignInResult.failure(error.message);
    }
  }

  /// Creates an account. It stays inactive until [verifyEmail] succeeds.
  /// Returns an error message, or null on success, like the methods below.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
  }) {
    return _send('register', {
      'first_name': name,
      'email': email,
      'phone_number': phoneNumber,
      'password': password,
      'confirm_password': password,
    });
  }

  static Future<String?> verifyEmail({
    required String email,
    required String code,
  }) {
    return _send('verify-email', {'email': email, 'otp': code});
  }

  static Future<String?> resendVerificationCode(String email) {
    return _send('resend-otp', {'email': email});
  }

  static Future<String?> sendPasswordResetCode(String email) {
    return _send('forgot-password', {'email': email});
  }

  static Future<String?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return _send('reset-password', {
      'email': email,
      'otp': code,
      'new_password': newPassword,
    });
  }

  /// Signs in with Google. Django verifies the ID token.
  static Future<GoogleAuthResult> signInWithGoogle() async {
    if (_googleClientId.isEmpty) {
      return const GoogleAuthResult.failure(
        'Google login is not set up yet. Please use your email.',
      );
    }
    try {
      final google = GoogleSignIn.instance;
      if (!_googleReady) {
        await google.initialize(serverClientId: _googleClientId);
        _googleReady = true;
      }
      if (!google.supportsAuthenticate()) {
        return const GoogleAuthResult.failure(
          'Google login is not available on this device.',
        );
      }

      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        return const GoogleAuthResult.failure('Google sign-in failed.');
      }
      await _startSession(
        await ApiClient.post('google-login', {'id_token': idToken}),
      );
      return const GoogleAuthResult.success();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return const GoogleAuthResult.cancelled();
      }
      return const GoogleAuthResult.failure('Google sign-in failed.');
    } on PlatformException {
      return const GoogleAuthResult.failure('Google sign-in failed.');
    } on ApiException catch (error) {
      return GoogleAuthResult.failure(error.message);
    }
  }

  /// Logs out on this device, even when the server cannot be reached.
  static Future<void> signOut() async {
    final refreshToken = _refreshToken;
    await _clearSession();

    if (refreshToken != null) {
      try {
        await ApiClient.post(
          'logout',
          {'refresh': refreshToken},
          accessToken: await _newAccessToken(refreshToken),
          timeout: _shortTimeout,
        );
      } on ApiException catch (error) {
        debugPrint('AuthService.signOut: ${error.message}');
      }
    }
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (error) {
        debugPrint('AuthService.signOut Google: ${error.runtimeType}');
      }
    }
  }

  static Future<String?> _send(String path, Map<String, dynamic> body) async {
    try {
      await ApiClient.post(path, body);
      return null;
    } on ApiException catch (error) {
      return error.message;
    }
  }

  static Future<String> _newAccessToken(String refreshToken) async {
    final data = await ApiClient.post(
      'token/refresh',
      {'refresh': refreshToken},
      timeout: _shortTimeout,
    );
    return data['access'] as String;
  }

  static Future<void> _startSession(Map<String, dynamic> data) async {
    _refreshToken = data['refresh'] as String;
    _user = UserModel.fromMap(data['user'] as Map<String, dynamic>);
    try {
      await _storage.write(
        key: _sessionKey,
        value: jsonEncode({'refresh': _refreshToken, 'user': _user!.toMap()}),
      );
    } catch (error) {
      // Still logged in, but only until the app is closed.
      debugPrint('AuthService could not save the login: ${error.runtimeType}');
    }
  }

  static Future<void> _clearSession() async {
    _refreshToken = null;
    _user = null;
    try {
      await _storage.delete(key: _sessionKey);
    } catch (error) {
      debugPrint('AuthService could not clear the login: ${error.runtimeType}');
    }
  }
}
