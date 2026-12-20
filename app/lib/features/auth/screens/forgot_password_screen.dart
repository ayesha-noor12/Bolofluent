import 'package:flutter/material.dart';

import '../../../core/widgets/widgets.dart';
import '../data/auth_actions.dart';
import '../data/auth_service.dart';
import '../validators.dart';
import '../widgets/auth_bear.dart';
import '../widgets/auth_kit.dart';
import 'login_screen.dart';
import 'reset_password_screen.dart';

/// Forgot password: the same bear as Log in, a card with the email field and "Send code".
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.auth});

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  static const String title = 'Forgot password?';
  static const String subtitle = 'Enter your email and we will send you a 6-digit code to reset your password.';

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  late final AuthBearController _bear = AuthBearController(typingFields: [_email]);
  bool _busy = false;

  @override
  void dispose() {
    _bear.dispose();                            // first: it listens to the controller
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) {
      _bear.error();
      return;
    }
    FocusScope.of(context).unfocus();
    final email = normalizeEmail(_email.text);
    setState(() => _busy = true);
    try {
      await _auth.sendResetCode(email);
      if (!mounted) return;
      _bear.success();
      await Future<void>.delayed(LoginScreen.cheer);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(email: email, auth: widget.auth)));
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _bear.error();
      await Future<void>.delayed(LoginScreen.shakeFirst);
      if (mounted) showBfSnackBar(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthBearScaffold(
      bear: _bear,
      title: ForgotPasswordScreen.title,
      subtitle: ForgotPasswordScreen.subtitle,
      form: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ...authStagger([
            AuthPillField(
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              hint: 'you@example.com',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.send,
              autofillHints: const [AutofillHints.email],
              validator: validateEmail,
              onSubmitted: (_) => _send(),
            ),
          ]),
          const SizedBox(height: AuthSizes.gap),
          AuthPillButton(label: 'Send code', loading: _busy, onPressed: _send, index: 3),
        ]),
      ),
    );
  }
}
