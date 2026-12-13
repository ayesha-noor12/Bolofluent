import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_screen.dart';
import 'auth_service.dart';
import 'login_screen.dart';

/// Shows Home when logged in, Login when not — and switches automatically.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService.instance.changes,
      builder: (context, _) =>
          AuthService.instance.session == null ? const LoginScreen() : const HomeScreen(),
    );
  }
}