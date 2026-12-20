import 'package:flutter/material.dart';

import '../../../core/widgets/widgets.dart';
import '../widgets/auth_kit.dart';
import '../widgets/auth_title.dart';

/// Shown after a successful password reset. The reset code already logged the learner in,
/// so "Continue" (or Back) goes to the first route, where AuthGate shows Home.
class PasswordChangedScreen extends StatelessWidget {
  const PasswordChangedScreen({super.key});

  void _continue(BuildContext context) =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,                                   // Back = Continue, never the old form
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _continue(context);
      },
      child: AuthScaffold(
        showBack: false,
        title: const AuthTitle(
          title: 'Password\nupdated',
          subtitle: 'Your new password is saved and you are logged in.',
        ),
        mascot: const BfImageMascot(mood: MascotMood.celebrate, size: 128, dropIn: true),
        form: AuthPillButton(label: 'Continue', onPressed: () => _continue(context), index: 2),
      ),
    );
  }
}
