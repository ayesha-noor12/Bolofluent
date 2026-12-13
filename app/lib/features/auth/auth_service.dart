import 'package:supabase_flutter/supabase_flutter.dart';

/// A login/sign-up problem with a message we can show to the learner.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});
  final String message;
  final String? code;          // Supabase error code, e.g. "email_not_confirmed"
}

/// The ONLY place in the app that talks to Supabase Auth.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  GoTrueClient get _auth => Supabase.instance.client.auth;

  Stream<AuthState> get changes => _auth.onAuthStateChange;   // login / logout events
  Session? get session => _auth.currentSession;
  User? get user => _auth.currentUser;

  Future<void> signIn(String email, String password) => _run(() async {
        await _auth.signInWithPassword(email: email, password: password);
      });

  /// Creates the account; Supabase emails a 6-digit code (Step 19C template).
  Future<void> signUp({required String fullName, required String email, required String password}) =>
      _run(() async {
        await _auth.signUp(
          email: email,
          password: password,
          data: {'full_name': fullName, 'is_adult': true},   // → user_metadata → our profile
        );
      });

  Future<void> verifySignupCode(String email, String code) => _run(() async {
        await _auth.verifyOTP(type: OtpType.signup, email: email, token: code);
      });

  Future<void> resendSignupCode(String email) => _run(() async {
        await _auth.resend(type: OtpType.signup, email: email);
      });

  Future<void> sendResetCode(String email) => _run(() async {
        await _auth.resetPasswordForEmail(email);
      });

  /// Checks the reset code. Supabase logs the user in if it is correct.
  Future<void> verifyResetCode(String email, String code) => _run(() async {
        await _auth.verifyOTP(type: OtpType.recovery, email: email, token: code);
      });

  Future<void> updatePassword(String newPassword) => _run(() async {
        await _auth.updateUser(UserAttributes(password: newPassword));
      });

  Future<void> signOut() => _run(() async {
        await _auth.signOut();
      });

  // ---- turn Supabase errors into friendly messages ----
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on AuthRetryableFetchException {
      throw const AuthFailure('Could not reach the server. Check your internet.');
    } on AuthException catch (error) {
      throw AuthFailure(_friendly(error), code: error.code);
    }
  }

  String _friendly(AuthException error) => switch (error.code) {
        'invalid_credentials' => 'Wrong email or password.',
        'email_not_confirmed' => 'Please confirm your email first.',
        'user_already_exists' || 'email_exists' => 'An account with this email already exists. Log in instead.',
        'otp_expired' => 'This code is wrong or has expired.',
        'over_email_send_rate_limit' => 'Too many emails. Please wait a minute and try again.',
        'weak_password' => 'Password too weak: use 8+ characters with letters and numbers.',
        'same_password' => 'Your new password must be different from the old one.',
        _ => error.message,
      };
}