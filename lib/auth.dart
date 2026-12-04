import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options.dart';

/// The signed-in shopper, decoupled from Firebase types so the UI stays simple.
class AppUser {
  const AppUser({required this.uid, this.email, this.name});
  final String uid;
  final String? email, name;

  String get displayName {
    final n = name?.trim();
    if (n != null && n.isNotEmpty) return n;
    final e = email;
    if (e != null && e.contains('@')) return e.split('@').first;
    return 'Customer';
  }

  String get initial => displayName.isEmpty ? '?' : displayName[0].toUpperCase();
}

class AuthResult {
  const AuthResult.ok() : error = null;
  const AuthResult.fail(this.error);
  final String? error;
  bool get ok => error == null;
}

/// Thin wrapper over Firebase Authentication.
///
/// Safe to use before Firebase is configured: [available] stays false, every
/// call returns a friendly error, and the rest of the app keeps working.
class AuthService {
  final user = ValueNotifier<AppUser?>(null);

  /// True once Firebase initialised successfully.
  bool available = false;
  StreamSubscription<User?>? _sub;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
          .timeout(const Duration(seconds: 8));
      available = true;
      final auth = FirebaseAuth.instance;
      user.value = _map(auth.currentUser);
      _sub = auth.authStateChanges().listen((u) => user.value = _map(u));
    } catch (e) {
      available = false;
      debugPrint('Firebase unavailable — running without sign-in. ($e)');
    }
  }

  void dispose() => _sub?.cancel();

  AppUser? _map(User? u) =>
      u == null ? null : AppUser(uid: u.uid, email: u.email, name: u.displayName);

  // ───────────────────────── Actions ─────────────────────────

  Future<AuthResult> signIn(String email, String password) => _run(() async {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email.trim(), password: password);
      });

  Future<AuthResult> signUp(String name, String email, String password) => _run(() async {
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email.trim(), password: password);
        final u = cred.user;
        if (u != null) {
          // The account exists now; a failed profile update must not fail sign-up.
          try {
            await u.updateDisplayName(name.trim()).timeout(const Duration(seconds: 8));
          } catch (_) {}
          user.value = _map(FirebaseAuth.instance.currentUser);
          unawaited(u.sendEmailVerification().catchError((_) {}));
        }
      });

  Future<AuthResult> signInWithGoogle() => _run(() async {
        final provider = GoogleAuthProvider()..addScope('email');
        if (kIsWeb) {
          await FirebaseAuth.instance.signInWithPopup(provider);
        } else {
          await FirebaseAuth.instance.signInWithProvider(provider);
        }
      });

  Future<AuthResult> sendPasswordReset(String email) => _run(() async {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      });

  Future<void> signOut() async {
    if (available) await FirebaseAuth.instance.signOut();
  }

  Future<AuthResult> _run(Future<void> Function() action) async {
    if (!available) {
      return const AuthResult.fail(
          'Sign-in isn\'t set up yet. Run `flutterfire configure` — see the README.');
    }
    try {
      await action().timeout(const Duration(seconds: 25));
      return const AuthResult.ok();
    } on TimeoutException {
      // The sign-in may have succeeded even if a follow-up call stalled.
      if (FirebaseAuth.instance.currentUser != null) return const AuthResult.ok();
      return const AuthResult.fail(
          'This is taking too long. Check your connection and try again.');
    } on FirebaseAuthException catch (e) {
      return AuthResult.fail(_message(e));
    } catch (_) {
      return const AuthResult.fail('Something went wrong. Please try again.');
    }
  }

  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address doesn\'t look right.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try signing in.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-canceled':
      case 'canceled':
        return 'Sign-in was cancelled.';
      case 'operation-not-allowed':
        return 'This sign-in method isn\'t enabled in the Firebase console yet.';
      case 'account-exists-with-different-credential':
        return 'This email is already used with a different sign-in method.';
      case 'popup-blocked':
        return 'Your browser blocked the Google sign-in window. '
            'Allow pop-ups for this site, then try again.';
      case 'unauthorized-domain':
        // The site's address is missing from Firebase console → Authentication
        // → Settings → Authorized domains. Email and password still work.
        debugPrint('Firebase: add this site to Authentication → Settings → '
            'Authorized domains to enable Google sign-in here.');
        return 'Google sign-in isn\'t available on this website yet. '
            'Please use your email and password instead.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
