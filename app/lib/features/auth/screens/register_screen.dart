import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_actions.dart';
import '../data/auth_service.dart';
import '../validators.dart';
import '../widgets/adult_confirm_row.dart';
import '../widgets/auth_bear.dart';
import '../widgets/auth_kit.dart';
import '../widgets/password_rules.dart';
import 'login_screen.dart';
import 'verify_code_screen.dart';

/// Sign up: the big bear at the top (it covers its eyes on both password fields), then a white
/// card: Full name · Email · Password (+ strength) · Confirm password · Terms ·
/// [Create account] · or · [Continue with Google].
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.auth});

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  static const String title = 'Create account';
  static const String submitLabel = 'Create account';
  static const String loginInstead = 'Log in instead';
  /// The bear is this fraction of its normal size here, so the card can start higher and the
  /// whole form (including Create account) fits without scrolling on most phones.
  static const double bearScale = 0.72;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  late final AuthBearController _bear = AuthBearController(
    passwordFields: [_passwordFocus, _confirmFocus],
    typingFields: [_name, _email, _password, _confirm],
  );
  bool _terms = false;
  bool _submitted = false;          // after the first submit, every field re-checks live
  bool _busy = false;
  bool _emailExists = false;        // "An account with this email already exists" + Log in instead

  @override
  void dispose() {
    _bear.dispose();                            // first: it listens to the nodes and controllers
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    for (final f in [_nameFocus, _emailFocus, _passwordFocus, _confirmFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    if (_busy || !_terms) return;
    setState(() => _submitted = true);
    final formOk = _formKey.currentState!.validate();
    if (!formOk) {
      _bear.error();                            // the bear shakes its head at the errors
      return;
    }

    FocusScope.of(context).unfocus();
    final email = normalizeEmail(_email.text);
    setState(() {
      _busy = true;
      _emailExists = false;
    });
    try {
      await _auth.signUp(
        fullName: normalizeName(_name.text),
        email: email,
        password: _password.text,              // never trimmed
      );
      if (!mounted) return;
      _bear.success();                          // a happy bounce first…
      await Future<void>.delayed(LoginScreen.cheer);
      if (!mounted) return;
      // …then replace this screen: Back from the code screen goes to Log in.
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => VerifyCodeScreen(email: email, auth: widget.auth)));
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _bear.error();                            // a short shake, then the friendly message
      if (failure.isAlreadyRegistered) {
        setState(() => _emailExists = true);
        return;
      }
      await Future<void>.delayed(LoginScreen.shakeFirst);
      if (mounted) showBfSnackBar(context, failure.message);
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
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Cross-fade to Log in; the blobs morph into its shapes.
  // Opened from Log in → go back to it; otherwise (opened on its own) show Log in in its place.
  void _openLogin() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      BfRoutes.fadeTo(context, LoginScreen(auth: widget.auth), replace: true);
    }
  }

  /// Compact spacing so the whole form, including Create account, fits without scrolling on a
  /// 390×844 phone and up (keyboard closed); the bear is smaller so the card starts higher.
  static const double _fieldHeight = 52;
  static const double _fieldGap = 12;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: _fieldGap);
    return AuthBearScaffold(
      bear: _bear,
      title: RegisterScreen.title,
      sizeScale: RegisterScreen.bearScale,
      padding: const EdgeInsets.all(16),
      titleOverlay: true,
      form: AutofillGroup(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ...authStagger([
              AuthPillField(
                label: 'Full name',
                icon: Icons.person_outline_rounded,
                hint: 'Your name',
                controller: _name,
                focusNode: _nameFocus,
                boxHeight: _fieldHeight,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: validateName,
                onSubmitted: (_) => _emailFocus.requestFocus(),
              ),
              gap,
              AuthPillField(
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                hint: 'you@example.com',
                controller: _email,
                focusNode: _emailFocus,
                boxHeight: _fieldHeight,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: validateEmail,
                onChanged: (_) {
                  if (_emailExists) setState(() => _emailExists = false);
                },
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              if (_emailExists) _ExistsNotice(onLogin: _busy ? null : _openLogin),
              gap,
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                AuthPillField(
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  hint: '8+ characters, a letter and a number',
                  controller: _password,
                  focusNode: _passwordFocus,
                  boxHeight: _fieldHeight,
                  isPassword: true,
                  onRevealChanged: (shown) => _bear.setRevealed(_passwordFocus, shown),
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (value) => validatePassword(value, email: _email.text),
                  onSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                PasswordStrengthBar(controller: _password),
              ]),
              gap,
              AuthPillField(
                label: 'Confirm password',
                icon: Icons.lock_reset_rounded,
                hint: 'Type it again',
                controller: _confirm,
                focusNode: _confirmFocus,
                boxHeight: _fieldHeight,
                isPassword: true,
                onRevealChanged: (shown) => _bear.setRevealed(_confirmFocus, shown),
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) => validateConfirmPassword(value, _password.text),
                onSubmitted: (_) => _register(),
              ),
              const SizedBox(height: AppSpacing.sm),
              TermsConfirmRow(
                value: _terms,
                onChanged: _busy ? null : (value) => setState(() => _terms = value),
              ),
            ]),
            const SizedBox(height: AppSpacing.md),
            AuthPillButton(
              label: RegisterScreen.submitLabel,
              loading: _busy,
              onPressed: _terms ? _register : null,    // disabled until the Terms are accepted
              index: 9,
            ),
            gap,
            ...authStagger([
              const AuthOrDivider(),
              gap,
              AuthGoogleButton(onPressed: _busy ? null : _google),
            ], start: 10),
          ]),
        ),
      ),
      footer: AuthFooterLink(
        prompt: 'Already have an account?',
        link: 'Log in',
        onTap: _busy ? null : _openLogin,
      ),
    );
  }
}

/// Under the email: "An account with this email already exists" and a "Log in instead" link.
class _ExistsNotice extends StatelessWidget {
  const _ExistsNotice({required this.onLogin});

  final VoidCallback? onLogin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
      child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('${AuthMessages.alreadyExists}. ',
            style: AppText.caption.copyWith(fontSize: 12, color: AppColors.error)),
        AuthTextLink(label: RegisterScreen.loginInstead, onTap: onLogin),
      ]),
    );
  }
}
