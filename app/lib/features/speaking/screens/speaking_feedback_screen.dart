import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/speaking_models.dart';
import '../data/speaking_repository.dart';

/// Session feedback: overall score, fluency / grammar / vocabulary / pronunciation,
/// what went well, and explainable tips (what you said → a better way → why).
class SpeakingFeedbackScreen extends StatefulWidget {
  const SpeakingFeedbackScreen({super.key, required this.scenario, required this.learnerTurns, required this.repository});

  final SpeakingScenario scenario;
  final List<String> learnerTurns;
  final SpeakingRepository repository;

  @override
  State<SpeakingFeedbackScreen> createState() => _SpeakingFeedbackScreenState();
}

class _SpeakingFeedbackScreenState extends State<SpeakingFeedbackScreen> {
  late Future<SpeakingFeedback> _future = _load();

  Future<SpeakingFeedback> _load() => widget.repository.feedback(widget.scenario.id, widget.learnerTurns);

  void _reload() {
    final next = _load();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Your feedback'),
      body: BfFutureView<SpeakingFeedback>(
        future: _future,
        onRetry: _reload,
        loading: const BfLoadingMascot(message: 'Listening back to your talk…'),
        builder: (context, f) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
          children: [
            BfCard(
              radius: 32,
              child: Row(children: [
                BfProgressRing(value: f.overall / 100, size: 96, label: '${f.overall}', caption: 'overall'),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.scenario.title, style: AppText.h3),
                    const SizedBox(height: AppSpacing.xxs),
                    Text('${f.wordsPerMinute} words per minute', style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            BfCard(
              child: Column(children: [
                for (final (i, entry) in f.scores.entries.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  BfEntrance(index: i, child: _ScoreRow(label: entry.key, value: entry.value)),
                ],
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            BfToneBanner(tone: BfTone.correct, title: 'What went well', message: f.strength),
            const SizedBox(height: AppSpacing.section),
            const BfSectionHeader(overline: 'TIPS', title: 'Say it even better'),
            const SizedBox(height: AppSpacing.sm),
            for (final (i, tip) in f.tips.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: BfEntrance(index: i, child: BfTipCard(title: tip.title, icon: tip.skill.icon, said: tip.said, better: tip.better, why: tip.why)),
              ),
            const SizedBox(height: AppSpacing.md),
            BfPillButton(label: 'Done', onPressed: () => Navigator.of(context).maybePop()),
          ],
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(label, style: AppText.label)),
        Text('$value', style: AppText.label.copyWith(color: AppColors.accent)),
      ]),
      const SizedBox(height: AppSpacing.xxs),
      BfProgressBar(value: value / 100, semanticLabel: '$label $value of 100'),
    ]);
  }
}
