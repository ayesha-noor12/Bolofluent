import 'dart:async';
import 'dart:io' show SocketException;

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_actions.dart';

/// A login/sign-up problem with a message we can show to the learner.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});
  final String message;
  final String? code;          // Supabase error code, e.g. "email_not_confirmed"

  bool get isAlreadyRegistered => code == 'user_already_exists' || code == 'email_exists';
  bool get isEmailNotConfirmed => code == 'email_not_confirmed';

  @override
  String toString() => 'AuthFailure($code)';     // never the server text or a password
}

/// Every message the learner can see after an auth error. Raw server text is never shown.
class AuthMessages {
  AuthMessages._();

  static const String invalidCredentials = 'Email or password is incorrect';
  static const String emailNotConfirmed = 'Please confirm your email first.';
  static const String alreadyExists = 'An account with this email already exists';
  static const String weakPassword = 'Password is too weak: use 8+ characters with letters and numbers.';
  static const String samePassword = 'Your new password must be different from the old one.';
  static const String badCode = 'This code is wrong or has expired.';
  static const String rateLimit = 'Too many attempts, please wait and try again';
  static const String offline = 'No internet connection. Check it and try again.';
  static const String googleNotOpened = 'Could not open Google sign-in. Please try again.';
  static const String unknown = 'Something went wrong, please try again';
}

/// Supabase error code (and HTTP status) → the friendly message. Pure, so it is unit-tested.
String friendlyAuthMessage(String? code, {String? statusCode}) => switch (code) {
      'invalid_credentials' || 'user_not_found' => AuthMessages.invalidCredentials,
      'email_not_confirmed' => AuthMessages.emailNotConfirmed,
      'user_already_exists' || 'email_exists' => AuthMessages.alreadyExists,
      'weak_password' => AuthMessages.weakPassword,
      'same_password' => AuthMessages.samePassword,
      'otp_expired' || 'otp_disabled' || 'invalid_otp' => AuthMessages.badCode,
      'over_email_send_rate_limit' || 'over_request_rate_limit' || 'over_sms_send_rate_limit' =>
        AuthMessages.rateLimit,
      _ when statusCode == '429' => AuthMessages.rateLimit,
      _ => AuthMessages.unknown,
    };

/// The ONLY place in the app that talks to Supabase Auth.
class AuthService implements AuthActions {
  AuthService._();
  static final AuthService instance = AuthService._();

  /// Google sends the learner back here (AndroidManifest intent-filter + Supabase redirect URL).
  static const String oauthRedirect = 'io.bolofluent.app://login-callback';

  /// A request that takes longer counts as "no internet".
  static const Duration timeout = Duration(seconds: 20);

  GoTrueClient get _auth => Supabase.instance.client.auth;

  Stream<AuthState> get changes => _auth.onAuthStateChange;   // login / logout events
  Session? get session => _auth.currentSession;
  User? get user => _auth.currentUser;

  @override
  Future<void> signIn(String email, String password) => _run(() async {
        await _auth.signInWithPassword(email: email, password: password);
      });

  /// Creates the account; Supabase emails a 6-digit code (Step 19C template).
  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) =>
      _run(() async {
        final response = await _auth.signUp(
          email: email,
          password: password,
          data: {'full_name': fullName},   // → user_metadata → our profile
        );
        // With email confirmation on, Supabase answers an existing email with a user that has no
        // identities (instead of an error), so nobody can probe emails. Treat it as "exists".
        final identities = response.user?.identities;
        if (identities != null && identities.isEmpty) {
          throw const AuthFailure(AuthMessages.alreadyExists, code: 'user_already_exists');
        }
      });

  @override
  Future<void> signInWithGoogle() => _run(() async {
        final opened = await _auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: oauthRedirect,
          authScreenLaunchMode: LaunchMode.externalApplication,
        );
        if (!opened) throw const AuthFailure(AuthMessages.googleNotOpened, code: 'oauth_not_opened');
      });

  @override
  Future<void> verifySignupCode(String email, String code) => _run(() async {
        await _auth.verifyOTP(type: OtpType.signup, email: email, token: code);
      });

  @override
  Future<void> resendSignupCode(String email) => _run(() async {
        await _auth.resend(type: OtpType.signup, email: email);
      });

  @override
  Future<void> sendResetCode(String email) => _run(() async {
        await _auth.resetPasswordForEmail(email);
      });

  /// Checks the reset code. Supabase logs the user in if it is correct.
  @override
  Future<void> verifyResetCode(String email, String code) => _run(() async {
        await _auth.verifyOTP(type: OtpType.recovery, email: email, token: code);
      });

  @override
  Future<void> updatePassword(String newPassword) => _run(() async {
        await _auth.updateUser(UserAttributes(password: newPassword));
      });

  @override
  Future<void> signOut() => _run(() async {
        await _auth.signOut();
      });

  /// Profile settings saved in Supabase user_metadata (setup answers, placement band …).
  @override
  Map<String, dynamic> get profileData => _auth.currentUser?.userMetadata ?? const {};

  /// Saves profile settings. Supabase merges these keys into user_metadata and sends a
  /// "userUpdated" event, so AuthGate sees the change (e.g. setup_done) by itself.
  @override
  Future<void> updateProfileData(Map<String, dynamic> data) => _run(() async {
        await _auth.updateUser(UserAttributes(data: data));
      });

  // ---- turn every error into a friendly AuthFailure ----
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action().timeout(timeout);
    } on AuthFailure {
      rethrow;
    } on AuthRetryableFetchException {
      throw const AuthFailure(AuthMessages.offline, code: 'network');
    } on TimeoutException {
      throw const AuthFailure(AuthMessages.offline, code: 'timeout');
    } on SocketException {
      throw const AuthFailure(AuthMessages.offline, code: 'network');
    } on AuthException catch (error) {
      throw AuthFailure(friendlyAuthMessage(error.code, statusCode: error.statusCode), code: error.code);
    } catch (_) {
      throw const AuthFailure(AuthMessages.unknown);
    }
  }
}
