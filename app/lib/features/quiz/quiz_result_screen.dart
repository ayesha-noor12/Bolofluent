import 'package:flutter/material.dart';

import '../../core/navigation/bf_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'quiz_flow.dart';
import 'quiz_models.dart';
import 'screens/band_up_screen.dart';
import 'screens/checkpoint_intro_screen.dart';

/// Quiz result: pass → celebrating mascot, score card, what unlocked (highlight card);
/// fail → sad mascot, weak topics to review and a calm "try again later".
class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({super.key, required this.result, this.quizType = QuizTypes.level});

  final QuizResult result;
  final String quizType;

  bool get _bandUp => result.passed && quizType == QuizTypes.checkpoint && result.newCefrBand != null;

  void _next(BuildContext context) {
    if (_bandUp) {
      BfRoutes.fadeTo<void>(context, BandUpScreen(band: result.newCefrBand!), replace: true);
    } else if (result.checkpointUnlocked) {
      BfRoutes.push<void>(context, const CheckpointIntroScreen());
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final passed = result.passed;
    final String button = _bandUp
        ? 'Celebrate'
        : result.checkpointUnlocked
            ? 'Go to the checkpoint'
            : 'Back to my journey';
    final (IconData icon, String title, String body)? unlocked = result.courseCompleted
        ? (Icons.workspace_premium_outlined, 'Course complete!', 'You reached the end of the River Road.')
        : result.checkpointUnlocked
            ? (Icons.flag_outlined, 'Checkpoint test unlocked', 'Pass it to move up to the next CEFR band.')
            : result.promoted
                ? (
                    Icons.trending_up_rounded,
                    'You moved up to Level ${result.newLevelNumber}!',
                    'Band ${result.newCefrBand}. The mascot is already hopping to the next stop.'
                  )
                : null;
    return Scaffold(
      body: Stack(children: [
        if (passed) const Positioned.fill(child: BfConfetti()),
        SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.all(AppSpacing.screen), children: [
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: BfImageMascot(
                      mood: passed ? MascotMood.celebrate : MascotMood.sad, size: 140, dropIn: true),
                ),
                const SizedBox(height: AppSpacing.lg),
                BfHeroTitle(
                  passed ? 'Passed!' : 'Not passed yet',
                  center: true,
                  subtitle: passed ? null : 'Review the lessons, then try the quiz again.',
                ),
                const SizedBox(height: AppSpacing.xl),
                BfCard(
                  radius: 32,
                  child: Column(children: [
                    BfCountUp(value: result.score, suffix: '%', style: AppText.display.copyWith(color: AppColors.primary)),
                    const SizedBox(height: AppSpacing.xxs),
                    Text('${result.correctCount} of ${result.total} correct · pass mark ${result.passMark}%',
                        textAlign: TextAlign.center, style: AppText.body),
                    const SizedBox(height: AppSpacing.md),
                    BfProgressBar(value: result.score / 100, semanticLabel: 'Score ${result.score} percent'),
                  ]),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (unlocked != null)
                  BfHighlightCard(
                    leading: BfIconBubble(unlocked.$1, color: AppColors.onPrimaryGlass, iconColor: AppColors.onPrimary),
                    title: unlocked.$2,
                    subtitle: unlocked.$3,
                  ),
                if (!passed && result.weakTopics.isNotEmpty) ...[
                  Text('REVIEW THESE TOPICS', style: AppText.overline),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                    for (final topic in result.weakTopics) BfChip(label: topic, icon: Icons.replay_rounded),
                  ]),
                ],
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
              child: BfPillButton(label: button, onPressed: () => _next(context)),
            ),
          ]),
        ),
      ]),
    );
  }
}
