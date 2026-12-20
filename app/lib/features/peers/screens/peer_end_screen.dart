import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'peer_rate_screen.dart';
import 'peer_skill_report_screen.dart';

/// Talk ended: what the learner did, then rate the partner (or skip to the report).
class PeerEndScreen extends StatelessWidget {
  const PeerEndScreen({super.key, required this.stats, required this.repository});

  final PeerSessionStats stats;
  final PeerRepository repository;

  @override
  Widget build(BuildContext context) {
    final name = stats.match.partner.name.split(' ').first;
    final minutes = stats.duration.inMinutes;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: AppSpacing.lg),
                const Center(child: BfImageMascot(mood: MascotMood.happy, size: 140, dropIn: true)),
                const SizedBox(height: AppSpacing.lg),
                BfHeroTitle(
                  'Nice talk with $name!',
                  center: true,
                  status: '${stats.myWords} words · ${stats.myMessages} messages',
                  subtitle: 'Every real conversation makes the next one easier.',
                ),
                const SizedBox(height: AppSpacing.xl),
                BfStatRow(
                  left: BfStatCard(
                    icon: Icons.timer_outlined,
                    value: minutes < 1 ? '<1' : '$minutes',
                    unit: 'min',
                    label: 'Talking time',
                  ),
                  right: BfStatCard(
                    icon: Icons.notes_rounded,
                    value: '${stats.myWords}',
                    unit: 'words',
                    label: 'You wrote',
                  ),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              BfPillButton(
                label: 'Rate $name',
                icon: Icons.star_outline_rounded,
                onPressed: () => BfRoutes.fadeTo<void>(context, PeerRateScreen(stats: stats, repository: repository), replace: true),
              ),
              const SizedBox(height: AppSpacing.xs),
              BfPillButton(
                label: 'Skip to my report',
                variant: BfPillVariant.ghost,
                onPressed: () =>
                    BfRoutes.fadeTo<void>(context, PeerSkillReportScreen(stats: stats, repository: repository), replace: true),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
