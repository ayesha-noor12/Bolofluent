import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_sheet.dart';

/// A small "ⓘ" that explains XP, wherever XP is shown (Challenges, Progress, achievements,
/// leaderboard): tapping it opens a short sheet with the explanation.
class XpInfoIcon extends StatelessWidget {
  const XpInfoIcon({super.key, this.size = 20});

  final double size;

  static const String explanation =
      'XP (experience points) are points you earn for lessons, quizzes, writing checks and '
      'challenges. They count towards your streak rewards, achievements and leaderboard rank.';

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'What is XP?',
      child: BfPressable(
        onTap: () => showBfSheet<void>(
          context,
          scrollable: false,
          builder: (sheetContext) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('XP', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.xs),
              Text(explanation, style: AppText.body, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
        semanticLabel: 'What is XP?',
        child: Icon(Icons.info_outline_rounded, size: size, color: AppColors.inkMuted),
      ),
    );
  }
}
