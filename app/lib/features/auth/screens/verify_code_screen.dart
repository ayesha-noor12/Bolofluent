import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_actions.dart';
import '../data/auth_service.dart';
import '../validators.dart';
import '../widgets/auth_kit.dart';
import '../widgets/auth_title.dart';
import '../widgets/resend_code_button.dart';

/// "Check your email" — enter the 6-digit sign-up code. Submits by itself after the 6th digit.
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({super.key, required this.email, this.auth});

  final String email;

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  final _code = TextEditingController();
  bool _busy = false;
  bool _verified = false;      // the code worked: no more submits
  String? _error;              // shown under the boxes (with a shake)

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify(String code) async {
    if (_busy || _verified) return;
    final problem = validateOtp(code);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.verifySignupCode(widget.email, cleanOtp(code));
      if (!mounted) return;
      _verified = true;                                  // navigate once, even if a second tap slipped in
      // The snackbar lives above all pages, so it stays visible after we go back.
      showBfSnackBar(context, 'Email confirmed — welcome! 🎉', success: true);
      // Logged in now: AuthGate (the first route) already shows Home → go back to it.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _code.clear();                                   // let them type the code again
      setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await _auth.resendSignupCode(widget.email);
      if (mounted) showBfSnackBar(context, 'A new code was sent to ${widget.email}.', success: true);
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      formBelowTitle: true,
      title: AuthTitle(
        title: 'Check your\nemail',
        subtitleSpans: [
          const TextSpan(text: 'We sent a 6-digit code to '),
          AuthTitle.bold(widget.email),
          const TextSpan(text: '. Check Spam too.'),
        ],
      ),
      // The mascot looks along the boxes while the code is typed; sad on a wrong code.
      mascot: ListenableBuilder(
        listenable: _code,
        builder: (context, _) => BfImageMascot(
          mood: _error != null ? MascotMood.sad : MascotMood.lookAtField,
          lookX: _code.text.length / BfCodeInput.length * 1.6 - 0.8,
          size: 128,
          dropIn: true,
        ),
      ),
      // A strong-glass card, the same shape as the bear's form card on the other auth screens.
      form: BfGlassCard(
        strong: true,
        radius: AuthBearScaffold.cardRadius,
        padding: const EdgeInsets.all(AuthBearScaffold.cardPadding),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ...authStagger([
            BfCodeInput(
              controller: _code,
              autofocus: true,
              hasError: _error != null,
              errorText: _error,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onCompleted: _verify,                       // auto-submit after 6 digits
            ),
          ]),
          const SizedBox(height: AppSpacing.xl),
          AuthPillButton(label: 'Confirm', loading: _busy, onPressed: () => _verify(_code.text), index: 3),
          const SizedBox(height: AppSpacing.sm),
          ResendCodeButton(onResend: _resend, enabled: !_busy),
        ]),
      ),
    );
  }
}
