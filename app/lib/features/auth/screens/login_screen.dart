import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_actions.dart';
import '../data/auth_service.dart';
import '../validators.dart';
import '../widgets/auth_bear.dart';
import '../widgets/auth_kit.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'verify_code_screen.dart';

/// Log in: the big bear at the top (it covers its eyes while the password is typed), then a white
/// card: Email · Password · [Log in] · Forgot password? · or · [Continue with Google].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.auth});

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  static const String title = 'Welcome back';

  /// The bear's happy bounce plays this long before the next screen opens.
  static const Duration cheer = Duration(milliseconds: 550);

  /// The error waits for the bear's shake.
  static const Duration shakeFirst = Duration(milliseconds: 350);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  late final AuthBearController _bear =
      AuthBearController(passwordFields: [_passwordFocus], typingFields: [_email, _password]);
  bool _submitted = false;          // after the first submit, the fields re-check live
  bool _busy = false;

  @override
  void dispose() {
    _bear.dispose();                            // first: it listens to the nodes and controllers
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) {
      _bear.error();                            // the bear shakes its head at the field errors
      return;
    }
    FocusScope.of(context).unfocus();          // hide the keyboard, the bear uncovers its eyes
    final email = normalizeEmail(_email.text);
    setState(() => _busy = true);
    try {
      await _auth.signIn(email, _password.text);
      if (!mounted) return;
      _bear.success();                          // a happy bounce first…
      await Future<void>.delayed(LoginScreen.cheer);
      if (!mounted) return;
      // …then AuthGate (the first route) shows Home → close anything pushed on top of it.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      if (failure.isEmailNotConfirmed) {
        // Registered but never entered the code → send a new one and ask for it.
        try {
          await _auth.resendSignupCode(email);
        } on AuthFailure {
          // e.g. rate limit — they can press "Resend code" on the next screen
        }
        if (!mounted) return;
        await Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => VerifyCodeScreen(email: email, auth: widget.auth)));
      } else {
        _bear.error();                          // a short shake, then the friendly message
        await Future<void>.delayed(LoginScreen.shakeFirst);
        if (mounted) showBfSnackBar(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _auth.signInWithGoogle();          // the session arrives through the app link
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);   // also when the learner closes the browser
    }
  }

  void _openForgot() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ForgotPasswordScreen(auth: widget.auth)));

  /// Cross-fade to Sign up; the blobs morph into its shapes.
  // Log in is AuthGate's root screen, so Sign up is pushed on top (never replaces it).
  void _openRegister() => BfRoutes.fadeTo(context, RegisterScreen(auth: widget.auth));

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AuthSizes.gap);
    return AuthBearScaffold(
      bear: _bear,
      title: LoginScreen.title,
      form: AutofillGroup(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ...authStagger([
              AuthPillField(
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                hint: 'you@example.com',
                controller: _email,
                focusNode: _emailFocus,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: validateEmail,
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              gap,
              AuthPillField(
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                hint: 'Your password',
                controller: _password,
                focusNode: _passwordFocus,
                isPassword: true,
                onRevealChanged: (shown) => _bear.setRevealed(_passwordFocus, shown),
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: (value) => validateRequired(value, 'password'),
                onSubmitted: (_) => _login(),
              ),
            ]),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: AuthTextLink(label: 'Forgot password?', onTap: _busy ? null : _openForgot),
            ),
            const SizedBox(height: AppSpacing.xs),
            AuthPillButton(label: 'Log in', loading: _busy, onPressed: _login, index: 4),
            gap,
            ...authStagger([
              const AuthOrDivider(),
              gap,
              AuthGoogleButton(onPressed: _busy ? null : _google),
            ], start: 5),
          ]),
        ),
      ),
      footer: AuthFooterLink(
        prompt: "Don't have an account?",
        link: 'Sign up',
        onTap: _busy ? null : _openRegister,
      ),
    );
  }
}
