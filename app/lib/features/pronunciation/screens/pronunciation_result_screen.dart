import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/pronunciation_models.dart';

/// End of a drill: average of the best try per word, compared with the sound's score before.
class PronunciationResultScreen extends StatelessWidget {
  const PronunciationResultScreen({super.key, required this.summary});

  final DrillSummary summary;

  @override
  Widget build(BuildContext context) {
    final sound = summary.sound;
    final better = summary.average > sound.score;
    return Scaffold(
      appBar: bfAppBar(context, title: 'Drill complete'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          Center(
            child: BfImageMascot(mood: better ? MascotMood.celebrate : MascotMood.happy, size: 130, dropIn: true),
          ),
          const SizedBox(height: AppSpacing.md),
          BfHeroTitle(
            '${sound.symbol} practice done',
            center: true,
            subtitle: better
                ? 'Today you beat your usual ${sound.score}. Keep the habit going.'
                : 'Short daily drills will lift your ${sound.symbol} score.',
          ),
          const SizedBox(height: AppSpacing.section),
          BfStatRow(
            left: BfStatCard(icon: Icons.today_outlined, value: '${summary.average}', unit: '/ 100', label: 'Today'),
            right: BfStatCard(icon: Icons.history_rounded, value: '${sound.score}', unit: '/ 100', label: 'Before'),
          ),
          const SizedBox(height: AppSpacing.section),
          const BfSectionHeader(overline: 'WORDS', title: 'Best try per word'),
          const SizedBox(height: AppSpacing.sm),
          if (summary.bestScores.isEmpty)
            Text('No words were recorded.', style: AppText.body)
          else
            BfCard(
              child: Column(children: [
                for (final (i, e) in summary.bestScores.entries.indexed) ...[
                  if (i > 0) const Divider(height: AppSpacing.lg),
                  Row(children: [
                    Icon(e.value >= 80 ? Icons.check_circle_outline_rounded : Icons.adjust_rounded,
                        size: 20, color: e.value >= 80 ? AppColors.success : AppColors.warning),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: Text(e.key, style: AppText.label)),
                    BfAudioButton(text: e.key, size: 36),
                    const SizedBox(width: AppSpacing.xs),
                    Text(e.value >= 80 ? '${e.value} · clear' : '${e.value} · almost', style: AppText.caption),
                  ]),
                ],
              ]),
            ),
          const SizedBox(height: AppSpacing.xl),
          BfPillButton(label: 'Done', onPressed: () => Navigator.of(context).maybePop()),
        ],
      ),
    );
  }
}
