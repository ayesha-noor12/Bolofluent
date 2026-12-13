/// Where the backend is. Chosen when you run the app, so no code changes are needed:
///   Emulator (default):          flutter run
///   Phone over USB (adb reverse): flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

/// true  → learning screens use in-app demo data (no login/database needed)
/// false → real backend. Run with: --dart-define=DEMO_DATA=false  (after Supabase is connected)
const bool useDemoData = bool.fromEnvironment('DEMO_DATA', defaultValue: true);

/// Supabase project (from env.json via --dart-define-from-file).
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');