import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show
        debugPrint,
        defaultTargetPlatform,
        kDebugMode,
        kIsWeb,
        TargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'package:brian_app/config/google_sign_in_config.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/services/user_profile_service.dart';

class AuthFlowException implements Exception {
  final String code;
  final String message;

  const AuthFlowException(this.code, this.message);

  @override
  String toString() => 'AuthFlowException($code): $message';
}

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: const <String>['email', 'profile'],
              serverClientId:
                  kIsWeb ? null : googleSignInServerClientId,
            );

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await upsertUserProfileToFirestore(credential.user, provider: 'password');
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<void> signOut() async {
    await Future.wait<void>(<Future<void>>[
      _googleSignIn.signOut(),
      _firebaseAuth.signOut(),
    ]);
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await upsertUserProfileToFirestore(credential.user, provider: 'password');
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  /// True if [email] is already tied to a Firebase Auth account (Email and others).
  Future<bool> isEmailAlreadyRegistered(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return false;
    try {
      // UX: show "already registered" hint (email enumeration; Firebase may limit in production).
      // ignore: deprecated_member_use
      final methods = await _firebaseAuth.fetchSignInMethodsForEmail(trimmed);
      return methods.isNotEmpty;
    } on FirebaseAuthException {
      return false;
    }
  }

  Future<UserCredential> signInWithGoogle() async {
    try {
      await _googleSignIn.signOut();
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        throw const AuthFlowException(
          'google-cancelled',
          'Google login was cancelled.',
        );
      }

      final authentication = await account.authentication;
      if (authentication.idToken == null || authentication.idToken!.isEmpty) {
        throw const AuthFlowException(
          'google-no-id-token',
          'Google sign-in did not return an ID token. In Firebase Console add this '
          'app\'s SHA-1 (and SHA-256) fingerprint, download the new '
          'google-services.json, enable Google under Authentication → Sign-in '
          'method, or pass Web client ID: '
          'flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=….apps.googleusercontent.com',
        );
      }
      final googleCredential = GoogleAuthProvider.credential(
        accessToken: authentication.accessToken,
        idToken: authentication.idToken,
      );
      final credential =
          await _firebaseAuth.signInWithCredential(googleCredential);

      await upsertUserProfileToFirestore(credential.user, provider: 'google');
      return credential;
    } on AuthFlowException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } on PlatformException catch (e, st) {
      if (kDebugMode) {
        debugPrint('signInWithGoogle PlatformException: $e\n$st');
      }
      throw AuthFlowException(
        'google-platform',
        e.message ?? e.code,
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('signInWithGoogle: $e\n$st');
      }
      throw const AuthFlowException(
        'google-failed',
        'Google login failed. Please try again.',
      );
    }
  }

  Future<UserCredential> signInWithApple() async {
    if (!(defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS)) {
      throw const AuthFlowException(
        'apple-unsupported',
        'Apple Sign-In is available only on Apple platforms.',
      );
    }

    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      final credential = await _firebaseAuth.signInWithCredential(
        oauthCredential,
      );

      final user = credential.user;
      if (user != null) {
        final givenName = appleCredential.givenName?.trim();
        final familyName = appleCredential.familyName?.trim();
        final fullName = [
          if (givenName != null && givenName.isNotEmpty) givenName,
          if (familyName != null && familyName.isNotEmpty) familyName,
        ].join(' ');
        if (fullName.isNotEmpty && (user.displayName ?? '').trim().isEmpty) {
          await user.updateDisplayName(fullName);
          await user.reload();
          final refreshed = _firebaseAuth.currentUser;
          if (refreshed != null) {
            UsersData.updateCurrentUserFromAuth(refreshed);
          }
        }
      }

      await upsertUserProfileToFirestore(
        _firebaseAuth.currentUser,
        provider: 'apple',
      );
      return credential;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AuthFlowException(
          'apple-cancelled',
          'Apple login was cancelled.',
        );
      }
      throw const AuthFlowException(
        'apple-failed',
        'Apple login failed. Please try again.',
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    } catch (_) {
      throw const AuthFlowException(
        'apple-failed',
        'Apple login failed. Please try again.',
      );
    }
  }

  Future<void> upsertUserProfileToFirestore(
    User? user, {
    required String provider,
  }) async {
    if (user == null) return;
    await UserProfileService(firestore: _firestore).upsertWithWelcomeBonus(
      user,
      provider: provider,
    );
  }

  AuthFlowException _mapFirebaseAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return const AuthFlowException(
          'invalid-email',
          'Please enter a valid email.',
        );
      case 'user-not-found':
        return const AuthFlowException(
          'user-not-found',
          'User not found.',
        );
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthFlowException(
          'wrong-password',
          'Wrong email or password.',
        );
      case 'email-already-in-use':
        return const AuthFlowException(
          'email-already-in-use',
          'This email is already used by another account.',
        );
      case 'weak-password':
        return const AuthFlowException(
          'weak-password',
          'Password is too weak. Use at least 6 characters.',
        );
      case 'account-exists-with-different-credential':
        return const AuthFlowException(
          'account-exists',
          'Account already exists with a different sign-in provider.',
        );
      case 'network-request-failed':
        return const AuthFlowException(
          'network',
          'Network error. Check connection and retry.',
        );
      default:
        return AuthFlowException(
          e.code,
          e.message ?? 'Authentication failed. Please try again.',
        );
    }
  }
}
