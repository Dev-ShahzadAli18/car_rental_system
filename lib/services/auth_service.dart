import 'package:car_rental_system/models/user.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthResult {
  const GoogleAuthResult.success() : errorMessage = null, cancelled = false;

  const GoogleAuthResult.cancelled() : errorMessage = null, cancelled = true;

  const GoogleAuthResult.failure(this.errorMessage) : cancelled = false;

  final String? errorMessage;
  final bool cancelled;

  bool get isSuccess => !cancelled && errorMessage == null;
}

class AuthService {
  static Future<void>? _googleSignInInitialization;

  /// Returns true if a user is currently authenticated with Firebase
  static bool get isLoggedIn {
    try {
      return firebase_auth.FirebaseAuth.instance.currentUser != null;
    } catch (e) {
      debugPrint("AuthService.isLoggedIn check: $e");
      return false;
    }
  }

  /// Returns current authenticated Firebase user or null
  static firebase_auth.User? get currentUser {
    try {
      return firebase_auth.FirebaseAuth.instance.currentUser;
    } catch (e) {
      debugPrint("AuthService.currentUser check: $e");
      return null;
    }
  }

  /// Signs in with Google and exchanges its ID token for a Firebase credential.
  static Future<GoogleAuthResult> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        await firebase_auth.FirebaseAuth.instance.signInWithPopup(
          firebase_auth.GoogleAuthProvider(),
        );
      } else {
        _googleSignInInitialization ??= GoogleSignIn.instance.initialize();
        await _googleSignInInitialization;

        final googleUser = await GoogleSignIn.instance.authenticate();
        final idToken = googleUser.authentication.idToken;
        if (idToken == null) {
          return const GoogleAuthResult.failure(
            "Google sign-in did not return an ID token.",
          );
        }

        final credential = firebase_auth.GoogleAuthProvider.credential(
          idToken: idToken,
        );
        await firebase_auth.FirebaseAuth.instance.signInWithCredential(
          credential,
        );
      }

      return const GoogleAuthResult.success();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return const GoogleAuthResult.cancelled();
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        return const GoogleAuthResult.failure(
          "Google sign-in is missing Android OAuth configuration. Add a web "
          "OAuth client to Firebase, register this app's signing SHA-1, and "
          "download the updated google-services.json.",
        );
      }
      return GoogleAuthResult.failure(
        error.description ?? "Google sign-in failed.",
      );
    } on firebase_auth.FirebaseAuthException catch (error) {
      if (error.code == "popup-closed-by-user" ||
          error.code == "cancelled-popup-request") {
        return const GoogleAuthResult.cancelled();
      }
      return GoogleAuthResult.failure(
        error.message ?? "Google sign-in failed.",
      );
    } on PlatformException catch (error, stackTrace) {
      debugPrint(
        "AuthService.signInWithGoogle platform error "
        "(${error.code}): ${error.message}\n$stackTrace",
      );
      if (error.code == "channel-error") {
        return const GoogleAuthResult.failure(
          "The Android Google Sign-In plugin is not registered in this app "
          "instance. Fully stop the app, rebuild it, and launch it again.",
        );
      }
      return GoogleAuthResult.failure(
        "Google sign-in failed (${error.code}): "
        "${error.message ?? "Unknown platform error"}",
      );
    } catch (error, stackTrace) {
      debugPrint(
        "AuthService.signInWithGoogle unexpected error: "
        "$error\n$stackTrace",
      );
      return GoogleAuthResult.failure(
        "Google sign-in failed (${error.runtimeType}): $error",
      );
    }
  }

  /// Sign in with email and password
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await firebase_auth.FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return null;
    } on firebase_auth.FirebaseAuthException catch (error) {
      return error.message ?? "Authentication failed";
    } catch (e) {
      return "An unexpected error occurred: $e";
    }
  }

  /// Create an auth account and save its non-sensitive profile in Firestore.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
  }) async {
    firebase_auth.User? authUser;
    try {
      final credential = await firebase_auth.FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      authUser = credential.user;

      if (authUser == null) {
        return "Account creation failed: Firebase did not return a user.";
      }

      await authUser.updateDisplayName(name);

      final user = UserModel(
        uid: authUser.uid,
        name: name,
        email: email,
        phoneNumber: phoneNumber,
      );
      await FirebaseFirestore.instance
          .collection('all users')
          .doc(authUser.uid)
          .set(user.toMap());
      return null;
    } on firebase_auth.FirebaseAuthException catch (error) {
      final cleanupError = await _deleteIncompleteAccount(authUser);
      final message = error.message ?? "Account creation failed";
      if (cleanupError != null) {
        return "$message. Account cleanup also failed: $cleanupError";
      }
      return message;
    } on FirebaseException catch (error) {
      final cleanupError = await _deleteIncompleteAccount(authUser);
      if (cleanupError != null) {
        return "Could not save your profile: ${error.message ?? error.code}. "
            "Account cleanup also failed: $cleanupError";
      }
      return "Could not save your profile: ${error.message ?? error.code}";
    } catch (e) {
      final cleanupError = await _deleteIncompleteAccount(authUser);
      if (cleanupError != null) {
        return "An unexpected error occurred: $e. "
            "Account cleanup also failed: $cleanupError";
      }
      return "An unexpected error occurred: $e";
    }
  }

  static Future<String?> _deleteIncompleteAccount(
    firebase_auth.User? authUser,
  ) async {
    if (authUser == null) {
      return null;
    }

    try {
      await authUser.delete();
      return null;
    } on firebase_auth.FirebaseAuthException catch (error) {
      return error.message ?? error.code;
    } catch (error) {
      return error.toString();
    }
  }

  /// Sign out the current user
  static Future<void> signOut() async {
    try {
      await firebase_auth.FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint("AuthService.signOut error: $e");
    }
  }
}
