import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_service.dart';
import 'validators.dart';

/// "Check your email" — enter the 6-digit sign-up code.
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _show(String message) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthService.instance.verifySignupCode(widget.email, _code.text.trim());
      if (!mounted) return;
      // Logged in now: AuthGate (the first route) already shows Home → go back to it.
      Navigator.of(context).popUntil((route) => route.isFirst);
      messenger.showSnackBar(const SnackBar(content: Text('Email confirmed — welcome! 🎉')));
    } on AuthFailure catch (failure) {
      if (mounted) _show(failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await AuthService.instance.resendSignupCode(widget.email);
      if (mounted) _show('A new code was sent to ${widget.email}.');
    } on AuthFailure catch (failure) {
      if (mounted) _show(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check your email')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.mark_email_read_outlined, size: 64),
              const SizedBox(height: 16),
              Text('We sent a 6-digit code to\n${widget.email}', textAlign: TextAlign.center),
              const Text('(Check Spam too.)', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              TextFormField(
                controller: _code,
                decoration: const InputDecoration(
                    labelText: 'Code', border: OutlineInputBorder(), counterText: ''),
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: validateCode,
                onFieldSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _verify,
                child: Text(_busy ? 'Checking…' : 'Confirm'),
              ),
              TextButton(onPressed: _busy ? null : _resend, child: const Text('Send a new code')),
            ]),
          ),
        ),
      ),
    );
  }
}