/// Which root screen AuthGate shows (UI_SPEC §5).
enum AuthRoute { loggedOut, setup, shell }

/// Pure decision, so it can be unit-tested without Supabase:
/// not logged in → onboarding (first launch) or Log in; setup not finished → Setup;
/// otherwise → the app.
AuthRoute routeFor({required bool hasSession, required Map<String, dynamic> profileData}) {
  if (!hasSession) return AuthRoute.loggedOut;
  if (profileData['setup_done'] != true) return AuthRoute.setup;
  return AuthRoute.shell;
}

/// The learner's name: full_name (our sign-up) or name (Google), trimmed; '' when neither is set.
String profileName(Map<String, dynamic> profileData) {
  for (final key in const ['full_name', 'name']) {
    final value = profileData[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return '';
}
