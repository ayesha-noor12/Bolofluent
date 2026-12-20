import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';

/// The 5-skill report: radar chart, score bars, highlight, and explained tips.
class PeerSkillReportScreen extends StatefulWidget {
  const PeerSkillReportScreen({super.key, required this.stats, required this.repository});

  final PeerSessionStats stats;
  final PeerRepository repository;

  @override
  State<PeerSkillReportScreen> createState() => _PeerSkillReportScreenState();
}

class _PeerSkillReportScreenState extends State<PeerSkillReportScreen> {
  late Future<PeerSkillReport> _future = widget.repository.skillReport(widget.stats);

  void _reload() {
    final next = widget.repository.skillReport(widget.stats);
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Your talk report'),
      body: BfFutureView<PeerSkillReport>(
        future: _future,
        onRetry: _reload,
        loading: const BfLoadingMascot(message: 'Building your report…'),
        builder: (context, r) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
          children: [
            BfCard(
              radius: 32,
              child: Column(children: [
                Text('${r.overall}', style: AppText.display.copyWith(color: AppColors.primary)),
                Text('overall · ${widget.stats.match.preferences.scenario.title}',
                    style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: BfRadarChart(
                    values: [for (final v in r.scores.values) v / 100],
                    labels: r.scores.keys.toList(),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            BfCard(
              child: Column(children: [
                for (final (i, e) in r.scores.entries.indexed) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  Row(children: [
                    Expanded(child: Text(e.key, style: AppText.label)),
                    if (e.key == r.strongest)
                      const Padding(
                        padding: EdgeInsets.only(right: AppSpacing.xs),
                        child: BfChip(label: 'Strongest', icon: Icons.arrow_upward_rounded),
                      ),
                    if (e.key == r.weakest)
                      const Padding(
                        padding: EdgeInsets.only(right: AppSpacing.xs),
                        child: BfChip(label: 'Focus next', icon: Icons.center_focus_strong_outlined),
                      ),
                    Text('${e.value}', style: AppText.label.copyWith(color: AppColors.accent)),
                  ]),
                  const SizedBox(height: AppSpacing.xxs),
                  BfProgressBar(value: e.value / 100, semanticLabel: '${e.key} ${e.value} of 100'),
                ],
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            BfToneBanner(tone: BfTone.correct, title: 'Highlight', message: r.highlight),
            const SizedBox(height: AppSpacing.section),
            const BfSectionHeader(overline: 'TIPS', title: 'Say it even better'),
            const SizedBox(height: AppSpacing.sm),
            for (final (i, t) in r.tips.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: BfEntrance(index: i, child: BfTipCard(said: t.said, better: t.better, why: t.why)),
              ),
            const SizedBox(height: AppSpacing.md),
            BfPillButton(label: 'Done', onPressed: () => Navigator.of(context).maybePop()),
          ],
        ),
      ),
    );
  }
}
