import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../quiz_flow.dart';

/// Checkpoint intro: what the band test is, the rules, and Start. The test itself is the
/// anti-cheat QuizScreen with quiz type "checkpoint".
class CheckpointIntroScreen extends StatelessWidget {
  const CheckpointIntroScreen({super.key});

  static const _rules = [
    (Icons.timer_outlined, 'Timed: the clock is shown at the top.'),
    (Icons.fullscreen_rounded, 'Full screen. Screenshots are blocked.'),
    (Icons.phonelink_erase_outlined, 'Leaving the app ends the test.'),
    (Icons.verified_outlined, 'Pass to move up to the next band.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Checkpoint'),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen), children: [
            const Center(child: BfIllustration(Illo.checkpoint, size: 150, glow: true)),
            const SizedBox(height: AppSpacing.lg),
            const BfHeroTitle(
              'Checkpoint test',
              center: true,
              subtitle: 'One calm test covering the whole band. Take a breath: you have practised for this.',
            ),
            const SizedBox(height: AppSpacing.xl),
            BfCard(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Column(children: [
                for (final (icon, text) in _rules) BfListTile(icon: icon, title: text),
              ]),
            ),
            const SizedBox(height: AppSpacing.lg),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
          child: BfPillButton(
            label: 'Start the checkpoint',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () async {
              final navigator = Navigator.of(context);
              await runQuizFlow(context, quizType: QuizTypes.checkpoint);
              if (navigator.mounted) navigator.maybePop();
            },
          ),
        ),
      ]),
    );
  }
}
