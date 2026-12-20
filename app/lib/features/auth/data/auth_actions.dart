/// Everything the auth SCREENS need from the auth backend.
///
/// The app uses [AuthService] (Supabase). Tests pass a fake that implements this class,
/// so screens can be tested without network or Supabase.
abstract class AuthActions {
  Future<void> signIn(String email, String password);

  /// [fullName] goes to user_metadata as full_name.
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// Opens Google sign-in in the browser. Returns once it is open; the session arrives later
  /// through the app link (AuthGate reacts to it). Closing the browser is not an error.
  Future<void> signInWithGoogle();

  Future<void> verifySignupCode(String email, String code);

  Future<void> resendSignupCode(String email);

  Future<void> sendResetCode(String email);

  Future<void> verifyResetCode(String email, String code);

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();

  /// The logged-in learner's profile (Supabase user_metadata): goal, daily_minutes,
  /// placement_band, setup_done … Empty when nobody is logged in.
  Map<String, dynamic> get profileData;

  /// Adds/updates keys in the profile; other keys stay as they are.
  Future<void> updateProfileData(Map<String, dynamic> data);
}
