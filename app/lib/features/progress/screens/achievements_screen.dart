import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';

/// Badges: unlocked ones in colour with a tick, locked ones show their progress.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key, this.repository});

  final ProgressRepository? repository;

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<List<Achievement>> _future = _repository.achievements();

  void _reload() {
    final next = _repository.achievements();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Achievements', actions: [const XpInfoIcon()]),
      body: BfFutureView<List<Achievement>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (a) => a.isEmpty,
        emptyTitle: 'No badges yet',
        emptyMessage: 'Finish lessons and practice to earn your first badge.',
        builder: (context, items) {
          final unlocked = items.where((a) => a.unlocked).length;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              Row(children: [
                const BfIllustration(Illo.achievements, size: 72),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text('$unlocked of ${items.length} badges earned', style: AppText.h3)),
              ]),
              const SizedBox(height: AppSpacing.lg),
              LayoutBuilder(builder: (context, c) {
                final w = (c.maxWidth - AppSpacing.sm) / 2;
                return Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
                  for (final (i, a) in items.indexed)
                    SizedBox(width: w, child: BfEntrance(index: i, child: _Badge(a))),
                ]);
              }),
            ],
          );
        },
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.a);

  final Achievement a;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${a.title}, ${a.unlocked ? 'earned' : '${a.progress} of ${a.goal}'}',
      excludeSemantics: true,
      child: BfCard(
        color: a.unlocked ? AppColors.surface : AppColors.stripe,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: a.unlocked ? AppColors.primary : AppColors.tintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(a.icon, size: 28, color: a.unlocked ? AppColors.onPrimary : AppColors.inkMuted),
            ),
            if (a.unlocked)
              const Positioned(
                right: -6,
                bottom: -6,
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.surface,
                  child: Icon(Icons.check_circle_rounded, size: 22, color: AppColors.success),
                ),
              ),
          ]),
          const SizedBox(height: AppSpacing.sm),
          Text(a.title, style: AppText.label, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xxs),
          Text(a.description, style: AppText.caption.copyWith(color: AppColors.inkMuted), textAlign: TextAlign.center, maxLines: 2),
          const SizedBox(height: AppSpacing.xs),
          if (a.unlocked) ...[
            Text('Earned', style: AppText.labelSm.copyWith(color: AppColors.success)),
            if (a.xp > 0) Text('+${a.xp} XP', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
          ] else ...[
            BfProgressBar(value: a.progress / a.goal),
            const SizedBox(height: AppSpacing.xxs),
            Text('${a.progress} / ${a.goal}', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
            if (a.xp > 0) Text('+${a.xp} XP', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
          ],
        ]),
      ),
    );
  }
}
