import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'validators.dart';
import 'verify_code_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() => _busy = true);
    try {
      await AuthService.instance.signIn(email, _password.text);
      // Success: AuthGate sees the new session and shows Home.
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.code == 'email_not_confirmed') {
        // Registered but never entered the code → send a new one and ask for it.
        try {
          await AuthService.instance.resendSignupCode(email);
        } on AuthFailure {
          // e.g. rate limit — they can press "Send a new code" on the next screen
        }
        if (!mounted) return;
        Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => VerifyCodeScreen(email: email)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Bolo Fluent',
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                const Text('Log in to continue learning', textAlign: TextAlign.center),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: validateEmail,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (value) => validateRequired(value, 'password'),
                  onFieldSubmitted: (_) => _login(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                    child: const Text('Forgot password?'),
                  ),
                ),
                FilledButton(
                  onPressed: _busy ? null : _login,
                  child: Text(_busy ? 'Logging in…' : 'Log in'),
                ),
                const SizedBox(height: 16),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text("Don't have an account?"),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const RegisterScreen())),
                    child: const Text('Create one'),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}