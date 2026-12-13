import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'validators.dart';
import 'verify_code_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _isAdult = false;
  bool _showAdultError = false;
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _showAdultError = !_isAdult);
    if (!formOk || !_isAdult) return;

    final email = _email.text.trim();
    setState(() => _busy = true);
    try {
      await AuthService.instance.signUp(
          fullName: _name.text.trim(), email: email, password: _password.text);
      if (!mounted) return;
      // Replace this screen: Back from the code screen goes to Login.
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => VerifyCodeScreen(email: email)));
    } on AuthFailure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder()),
                textCapitalization: TextCapitalization.words,
                validator: (value) => validateRequired(value, 'name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                keyboardType: TextInputType.emailAddress,
                validator: validateEmail,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: '8+ characters, letters and numbers',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: validatePassword,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                obscureText: _hidePassword,
                decoration: const InputDecoration(labelText: 'Confirm password', border: OutlineInputBorder()),
                validator: (value) => value != _password.text ? 'Passwords do not match.' : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _isAdult,
                onChanged: (value) => setState(() {
                  _isAdult = value ?? false;
                  if (_isAdult) _showAdultError = false;
                }),
                title: const Text('I confirm I am 18 years or older'),
                subtitle: _showAdultError
                    ? Text('You must be 18+ to use Bolo Fluent.',
                        style: TextStyle(color: Theme.of(context).colorScheme.error))
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _register,
                child: Text(_busy ? 'Creating account…' : 'Create account'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}