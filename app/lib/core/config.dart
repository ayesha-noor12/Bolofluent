/// Where the backend is. Chosen when you run the app, so no code changes are needed:
///   Emulator (default):          flutter run
///   Phone over USB (adb reverse): flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

/// THE one switch between demo data and the FastAPI backend (read once, at build time).
///   false (default) → every module uses in-app demo data; the app never calls the backend.
///   true            → modules use the real API:  flutter run --dart-define=USE_BACKEND=true
/// Authentication is NOT affected: it always uses the real Supabase AuthService.
const bool useBackend = bool.fromEnvironment('USE_BACKEND', defaultValue: false);

/// Supabase project (from env.json via --dart-define-from-file).
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
