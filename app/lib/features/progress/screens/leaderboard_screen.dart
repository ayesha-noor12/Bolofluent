import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';

/// This week's XP league: podium for the top 3, then the list; the learner's row is highlighted.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, this.repository});

  final ProgressRepository? repository;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<List<LeaderboardEntry>> _future = _repository.leaderboard();

  void _reload() {
    final next = _repository.leaderboard();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Leaderboard', actions: [const XpInfoIcon()]),
      body: BfFutureView<List<LeaderboardEntry>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (e) => e.isEmpty,
        emptyTitle: 'League starts soon',
        emptyMessage: 'Earn XP this week to join a league.',
        builder: (context, entries) {
          final top = entries.take(3).toList();
          final rest = entries.skip(3).toList();
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              Text('This week · resets on Monday', style: AppText.bodySm.copyWith(color: AppColors.inkMuted), textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              if (top.length == 3)
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: _Podium(entry: top[1], height: 90)),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: _Podium(entry: top[0], height: 120)),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: _Podium(entry: top[2], height: 70)),
                ])
              else
                for (final e in top) _Row(entry: e),
              const SizedBox(height: AppSpacing.md),
              for (final e in rest) _Row(entry: e),
            ],
          );
        },
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.entry, required this.height});

  final LeaderboardEntry entry;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      BfAvatar(name: entry.name, size: 52),
      const SizedBox(height: AppSpacing.xxs),
      Text(entry.name, style: AppText.labelSm, maxLines: 1, overflow: TextOverflow.ellipsis),
      Text('${entry.xp} XP', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
      const SizedBox(height: AppSpacing.xs),
      Container(
        height: height,
        alignment: Alignment.topCenter,
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        decoration: BoxDecoration(
          color: entry.rank == 1 ? AppColors.primary : AppColors.tint,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: Text('${entry.rank}',
            style: AppText.h2.copyWith(color: entry.rank == 1 ? AppColors.onPrimary : AppColors.ink)),
      ),
    ]);
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: BfCard(
        color: entry.isMe ? AppColors.tintSoft : null,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Row(children: [
          SizedBox(width: 28, child: Text('${entry.rank}', style: AppText.label.copyWith(color: AppColors.inkMuted))),
          BfAvatar(name: entry.name, size: 36),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(entry.isMe ? '${entry.name} (you)' : entry.name, style: AppText.label)),
          Text('${entry.xp} XP', style: AppText.labelSm.copyWith(color: AppColors.accent)),
        ]),
      ),
    );
  }
}
