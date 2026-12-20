import 'package:flutter/material.dart';

import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/widgets/widgets.dart';
import '../../learning/learning_models.dart';

/// "Continue: lesson title": the learner's current level from the REAL learning data,
/// as a feature card with a round arrow.
class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.level, required this.onContinue, this.error, this.onRetry});

  final CurrentLevel? level;      // null while loading or after an error
  final VoidCallback onContinue;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final level = this.level;
    if (error != null) {
      return BfFeatureCard(
        icon: Icons.error_outline_rounded,
        heading: 'Could not load your lessons',
        subtitle: error,
        actionTooltip: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onTap: onRetry,
      );
    }
    if (level == null) {
      return const BfShimmer(child: BfSkeletonBox(height: 196, radius: AppRadius.xl));
    }
    final progress = level.totalCount == 0 ? 0.0 : level.completedCount / level.totalCount;
    final next = level.lessons.where((l) => !l.completed).firstOrNull;
    final status = level.completedCount == 0
        ? 'Not started'
        : (next == null ? 'Lessons done' : 'In progress');
    return BfFeatureCard(
      icon: Icons.menu_book_rounded,
      accent: AppAccent.vocabulary,
      heading: next != null
          ? 'Continue: ${next.title}'
          : (level.quizUnlocked ? 'Continue: Level quiz' : 'Continue learning'),
      subtitle: 'Level ${level.levelNumber} · ${level.levelTitle}',
      status: status,
      actionTooltip: 'Continue',
      onTap: onContinue,
      child: BfProgressBar(
        value: progress,
        accent: AppAccent.vocabulary,
        semanticLabel: '${level.completedCount} of ${level.totalCount} lessons done',
      ),
    );
  }
}
