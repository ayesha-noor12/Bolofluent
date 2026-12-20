import 'package:app/features/auth/data/auth_actions.dart';
import 'package:app/features/auth/data/auth_service.dart';

/// Stands in for Supabase in widget tests: records every call, no network.
class FakeAuth implements AuthActions {
  FakeAuth({Map<String, dynamic>? profile}) {
    if (profile != null) _profile.addAll(profile);
  }

  final calls = <String>[];
  bool wrongCode = false;                         // verifySignupCode / verifyResetCode fail when true

  /// Thrown by the next signIn / signUp / signInWithGoogle when set.
  AuthFailure? signInError;
  AuthFailure? signUpError;
  AuthFailure? googleError;

  /// Every call waits this long first (to test double taps and loaders).
  Duration delay = Duration.zero;

  /// The last signUp arguments.
  ({String fullName, String email, String password})? lastSignUp;

  /// Every map passed to updateProfileData, in order.
  final profileUpdates = <Map<String, dynamic>>[];
  final Map<String, dynamic> _profile = {};

  static const AuthFailure invalidCredentials =
      AuthFailure(AuthMessages.invalidCredentials, code: 'invalid_credentials');
  static const AuthFailure notConfirmed = AuthFailure(AuthMessages.emailNotConfirmed, code: 'email_not_confirmed');
  static const AuthFailure alreadyExists = AuthFailure(AuthMessages.alreadyExists, code: 'user_already_exists');
  static const AuthFailure badCode = AuthFailure(AuthMessages.badCode, code: 'otp_expired');

  Future<void> _wait() => delay == Duration.zero ? Future<void>.value() : Future<void>.delayed(delay);

  @override
  Future<void> signIn(String email, String password) async {
    calls.add('signIn:$email');
    await _wait();
    if (signInError != null) throw signInError!;
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    calls.add('signUp:$email');
    lastSignUp = (fullName: fullName, email: email, password: password);
    await _wait();
    if (signUpError != null) throw signUpError!;
  }

  @override
  Future<void> signInWithGoogle() async {
    calls.add('google');
    await _wait();
    if (googleError != null) throw googleError!;
  }

  @override
  Future<void> verifySignupCode(String email, String code) async {
    calls.add('verify:$email:$code');
    await _wait();
    if (wrongCode) throw badCode;
  }

  @override
  Future<void> resendSignupCode(String email) async => calls.add('resend:$email');

  @override
  Future<void> sendResetCode(String email) async => calls.add('sendReset:$email');

  @override
  Future<void> verifyResetCode(String email, String code) async {
    calls.add('verifyReset:$code');
    if (wrongCode) throw badCode;
  }

  @override
  Future<void> updatePassword(String newPassword) async => calls.add('updatePassword');

  @override
  Future<void> signOut() async => calls.add('signOut');

  @override
  Map<String, dynamic> get profileData => Map.unmodifiable(_profile);

  @override
  Future<void> updateProfileData(Map<String, dynamic> data) async {
    profileUpdates.add(data);
    _profile.addAll(data);                        // merge, like Supabase user_metadata
  }
}
