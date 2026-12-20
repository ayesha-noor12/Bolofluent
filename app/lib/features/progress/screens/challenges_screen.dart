import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';

/// Weekly challenges with progress, days left and the XP reward.
class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key, this.repository});

  final ProgressRepository? repository;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<List<Challenge>> _future = _repository.challenges();

  void _reload() {
    final next = _repository.challenges();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Challenges', actions: [const XpInfoIcon()]),
      body: BfFutureView<List<Challenge>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (c) => c.isEmpty,
        emptyTitle: 'No challenges this week',
        emptyMessage: 'New challenges start every Monday.',
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screen),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, i) {
            final c = items[i];
            final finished = c.progress >= c.goal;
            return BfEntrance(
              index: i,
              child: BfCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(c.title, style: AppText.h3)),
                    BfChip(label: '+${c.xp} XP', icon: Icons.bolt_rounded),
                  ]),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(c.description, style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                  const SizedBox(height: AppSpacing.sm),
                  BfProgressBar(value: c.progress / c.goal, semanticLabel: '${c.progress} of ${c.goal}'),
                  const SizedBox(height: AppSpacing.xxs),
                  Row(children: [
                    Text('${c.progress} / ${c.goal}', style: AppText.labelSm),
                    const Spacer(),
                    Icon(finished ? Icons.check_circle_rounded : Icons.schedule_rounded,
                        size: 16, color: finished ? AppColors.success : AppColors.inkMuted),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(finished ? 'Complete' : '${c.daysLeft} days left',
                        style: AppText.caption.copyWith(color: AppColors.inkMuted)),
                  ]),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}
