import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/navigation/app_navigator.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/bf_assets.dart';
import 'features/auth/screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
    throw StateError('Supabase settings missing. Run with --dart-define-from-file=env.json');
  }
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  await BfAssets.preload();             // which optional 3D / mascot PNGs are bundled
  runApp(const BoloFluentApp());
}

class BoloFluentApp extends StatelessWidget {
  const BoloFluentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bolo Fluent',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,    // lets AuthGate close pushed screens on login/logout
      theme: AppTheme.light(),          // ← all design tokens come from here
      home: const AuthGate(),
    );
  }
}