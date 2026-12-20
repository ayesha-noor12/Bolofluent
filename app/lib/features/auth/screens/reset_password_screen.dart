import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_actions.dart';
import '../data/auth_service.dart';
import '../validators.dart';
import '../widgets/auth_kit.dart';
import '../widgets/auth_title.dart';
import '../widgets/password_rules.dart';
import '../widgets/resend_code_button.dart';
import 'password_changed_screen.dart';

/// Reset password: the 6-digit recovery code, then a new password + confirm (the same rules as
/// Sign up, with the strength bar) → updateUser. The code logs the learner in, so they are
/// signed in afterwards.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.email, this.auth});

  final String email;

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  static const String submitLabel = 'Save new password';

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  bool _busy = false;
  bool _submitted = false;         // after the first submit, the fields re-check live
  bool _codeAccepted = false;      // a code works only once → don't send it twice
  String? _codeError;

  @override
  void dispose() {
    for (final c in [_code, _password, _confirm]) {
      c.dispose();
    }
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (_busy) return;
    setState(() => _submitted = true);
    final formOk = _formKey.currentState!.validate();
    final codeProblem = _codeAccepted ? null : validateOtp(_code.text);
    setState(() => _codeError = codeProblem);
    if (!formOk || codeProblem != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!_codeAccepted) {
        try {
          await _auth.verifyResetCode(widget.email, cleanOtp(_code.text));
        } on AuthFailure catch (failure) {
          // Wrong/expired code: show it under the boxes (with a shake) and let them retype.
          if (mounted) {
            _code.clear();
            setState(() => _codeError = failure.message);
          }
          return;
        }
        _codeAccepted = true;
      }
      await _auth.updatePassword(_password.text);         // never trimmed
      if (!mounted) return;
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => const PasswordChangedScreen()));
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await _auth.sendResetCode(widget.email);
      if (mounted) showBfSnackBar(context, 'A new code was sent to ${widget.email}.', success: true);
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AuthSizes.gap);
    return AuthScaffold(
      title: AuthTitle(
        title: 'New\npassword',
        subtitleSpans: [
          const TextSpan(text: 'Enter the code we sent to '),
          AuthTitle.bold(widget.email),
          const TextSpan(text: ' (check Spam too) and pick a new password.'),
        ],
      ),
      mascot: ListenableBuilder(
        listenable: Listenable.merge([_passwordFocus, _confirmFocus]),
        builder: (context, _) => BfImageMascot(
          mood: _codeError != null
              ? MascotMood.sad
              : (_passwordFocus.hasFocus || _confirmFocus.hasFocus ? MascotMood.coverEyes : MascotMood.thinking),
          size: 128,
          dropIn: true,
        ),
      ),
      form: Form(
        key: _formKey,
        autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.disabled,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ...authStagger([
            BfCodeInput(
              controller: _code,
              enabled: !_codeAccepted && !_busy,
              hasError: _codeError != null,
              errorText: _codeError,
              onChanged: (_) {
                if (_codeError != null) setState(() => _codeError = null);
              },
              onCompleted: (_) => _passwordFocus.requestFocus(),   // next: the new password
            ),
            gap,
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              AuthPillField(
                label: 'New password',
                icon: Icons.lock_outline_rounded,
                hint: '8+ characters, a letter and a number',
                controller: _password,
                focusNode: _passwordFocus,
                isPassword: true,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) => validatePassword(value, email: widget.email),
                onSubmitted: (_) => _confirmFocus.requestFocus(),
              ),
              PasswordStrengthBar(controller: _password),
            ]),
            gap,
            AuthPillField(
              label: 'Confirm new password',
              icon: Icons.lock_reset_rounded,
              hint: 'Type it again',
              controller: _confirm,
              focusNode: _confirmFocus,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: (value) => validateConfirmPassword(value, _password.text),
              onSubmitted: (_) => _reset(),
            ),
          ]),
          const SizedBox(height: AppSpacing.xl),
          AuthPillButton(label: ResetPasswordScreen.submitLabel, loading: _busy, onPressed: _reset, index: 6),
          if (!_codeAccepted) ...[
            const SizedBox(height: AppSpacing.sm),
            ResendCodeButton(onResend: _resend, enabled: !_busy),
          ],
        ]),
      ),
    );
  }
}
