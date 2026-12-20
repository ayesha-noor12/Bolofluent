import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// Top of each setup screen: "Step x of 3" pill and progress bar, the mascot and a big
/// purple hero question.
class SetupHeader extends StatelessWidget {
  const SetupHeader({
    super.key,
    required this.step,
    required this.title,
    this.subtitle,
    this.mood = MascotMood.idle,
  });

  final int step;
  final String title;
  final String? subtitle;
  final MascotMood mood;

  /// Goal, daily time, placement test.
  static const int totalSteps = 3;
  static const double _mascotSize = 72;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        BfStatusPill('Step $step of $totalSteps'),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: BfProgressBar(value: step / totalSteps, semanticLabel: 'Setup progress')),
      ]),
      const SizedBox(height: AppSpacing.xl),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: BfHeroTitle(title)),
        const SizedBox(width: AppSpacing.sm),
        BfImageMascot(mood: mood, size: _mascotSize, dropIn: true),
      ]),
      if (subtitle != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(subtitle!, style: AppText.body),
      ],
    ]);
  }
}
