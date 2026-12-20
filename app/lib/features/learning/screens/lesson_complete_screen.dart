import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../learning_models.dart';

/// "Lesson complete": celebrating mascot (jump + confetti), XP and accuracy cards, new words,
/// and what unlocked. Returns true to the player (which returns it to the level overview).
class LessonCompleteScreen extends StatelessWidget {
  const LessonCompleteScreen({
    super.key,
    required this.title,
    required this.xp,
    required this.accuracy,
    required this.progress,
    required this.newWords,
  });

  final String title;
  final int xp;
  final double accuracy;
  final LevelProgress progress;
  final int newWords;

  @override
  Widget build(BuildContext context) {
    final percent = (accuracy * 100).round();
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: BfConfetti()),
        SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: AppSpacing.lg),
                  const Center(child: BfImageMascot(mood: MascotMood.celebrate, size: 150, dropIn: true)),
                  const SizedBox(height: AppSpacing.lg),
                  BfHeroTitle(
                    'Lesson complete!',
                    center: true,
                    subtitle: title,
                    status: newWords > 0 ? '$newWords new ${newWords == 1 ? 'word' : 'words'}' : null,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  BfStatRow(
                    left: BfStatCard(icon: Icons.bolt_outlined, value: '+$xp', unit: 'XP', label: 'Earned in this lesson'),
                    right: BfStatCard(
                        icon: Icons.track_changes_outlined, value: '$percent', unit: '%', label: 'Accuracy'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BfCard(
                    child: Row(children: [
                      BfIconBubble(progress.quizUnlocked ? Icons.lock_open_outlined : Icons.route_outlined),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          progress.quizUnlocked
                              ? 'All lessons done: the level quiz is unlocked.'
                              : '${progress.completedCount} of ${progress.totalCount} lessons done in this level.',
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
              child: BfPillButton(
                label: 'Continue',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
