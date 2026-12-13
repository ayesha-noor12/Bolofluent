import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_service.dart';
import 'validators.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _codeAccepted = false;      // a code works only once → don't send it twice
  bool _hidePassword = true;

  @override
  void dispose() {
    for (final c in [_code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _show(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _reset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!_codeAccepted) {
        await AuthService.instance.verifyResetCode(widget.email, _code.text.trim());
        _codeAccepted = true;
      }
      await AuthService.instance.updatePassword(_password.text);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      messenger.showSnackBar(const SnackBar(content: Text('Password changed ✅')));
    } on AuthFailure catch (failure) {
      if (mounted) _show(failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await AuthService.instance.sendResetCode(widget.email);
      if (mounted) _show('A new code was sent to ${widget.email}.');
    } on AuthFailure catch (failure) {
      if (mounted) _show(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Enter the code sent to ${widget.email} (check Spam too) and choose a new password.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _code,
                enabled: !_codeAccepted,
                decoration: const InputDecoration(
                    labelText: 'Code', border: OutlineInputBorder(), counterText: ''),
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) => _codeAccepted ? null : validateCode(value),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'New password',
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
                decoration: const InputDecoration(labelText: 'Confirm new password', border: OutlineInputBorder()),
                validator: (value) => value != _password.text ? 'Passwords do not match.' : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _reset,
                child: Text(_busy ? 'Saving…' : 'Save new password'),
              ),
              if (!_codeAccepted)
                TextButton(onPressed: _busy ? null : _resend, child: const Text('Send a new code')),
            ]),
          ),
        ),
      ),
    );
  }
}