import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService._();

  /// Optional override via `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
  ///
  /// On Android, when omitted, `google_sign_in` v7.x reads
  /// `default_web_client_id` generated from `android/app/google-services.json`
  /// (requires an `oauth_client` entry with `client_type: 3`).
  static const String _envServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static Future<void>? _googleInitFuture;

  /// Initializes `GoogleSignIn.instance` at most once.
  /// If initialization fails, clears the cached future so a later attempt
  /// can retry after configuration is fixed.
  static Future<void> ensureGoogleInitialized() {
    final existing = _googleInitFuture;
    if (existing != null) return existing;

    final serverClientId =
        _envServerClientId.trim().isEmpty ? null : _envServerClientId.trim();
    final future = GoogleSignIn.instance
        .initialize(serverClientId: serverClientId)
        .catchError((Object error) {
      _googleInitFuture = null;
      throw error;
    });
    _googleInitFuture = future;
    return future;
  }

  /// Authenticates with Google and signs in to Firebase Auth.
  ///
  /// Returns `null` if the user cancels the Google sign-in popup/chooser.
  static Future<UserCredential?> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      try {
        return await FirebaseAuth.instance.signInWithPopup(provider);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        rethrow;
      }
    }

    await ensureGoogleInitialized();

    final GoogleSignInAccount googleUser;
    try {
      googleUser = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }

    final idToken = googleUser.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'Google did not return an ID token.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  /// Signs out of BOTH FirebaseAuth and GoogleSignIn (wrapped in try/catch)
  /// so the Google account chooser appears cleanly on the next login.
  static Future<void> signOutAll() async {
    Object? firebaseError;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      firebaseError = e;
    }

    if (!kIsWeb) {
      try {
        await ensureGoogleInitialized();
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Ignore if Google Sign-In is unavailable, uninitialized, or the user
        // originally signed in with email/password.
      }
    }

    if (firebaseError != null) {
      throw firebaseError;
    }
  }
}
