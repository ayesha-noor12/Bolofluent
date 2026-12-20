import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/task_router.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';

/// The adaptive plan: today's tasks (tick them off) and the rest of the week, each with its reason.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, this.repository});

  final ProgressRepository? repository;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<(List<PlanTask>, Set<String>)> _future = _load();
  int _tab = 0;                         // 0 = Day (today's tasks), 1 = Week (coming up)

  /// Weekly plan plus the ids that are today's tasks.
  Future<(List<PlanTask>, Set<String>)> _load() async {
    final results = await Future.wait([_repository.weeklyPlan(), _repository.overview()]);
    final today = {for (final t in (results[1] as LearnerOverview).plan) t.id};
    return (results[0] as List<PlanTask>, today);
  }

  void _reload() {
    final next = _load();
    setState(() {
      _future = next;
    });
  }

  Future<void> _toggle(PlanTask task) async {
    try {
      await _repository.setTaskDone(task.id, !task.done);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) showBfSnackBar(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'My plan'),
      body: BfFutureView<(List<PlanTask>, Set<String>)>(
        future: _future,
        onRetry: _reload,
        isEmpty: (d) => d.$1.isEmpty,
        emptyTitle: 'No plan yet',
        emptyMessage: 'Finish the placement test and we will build your plan.',
        builder: (context, data) {
          final (tasks, todayIds) = data;
          final today = tasks.where((t) => todayIds.contains(t.id)).toList();
          final later = tasks.where((t) => !todayIds.contains(t.id)).toList();
          final done = today.where((t) => t.done).length;
          final showToday = _tab == 0;
          final list = showToday ? today : later;
          final current = showToday ? list.indexWhere((t) => !t.done) : -1;
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
            children: [
              BfTextTabs(labels: const ['Day', 'Week'], selected: _tab, onChanged: (i) => setState(() => _tab = i)),
              const SizedBox(height: AppSpacing.md),
              Row(children: [
                Expanded(
                  child: BfHeroTitle(
                    showToday ? 'Do these today' : 'Coming up',
                    subtitle: 'Your plan changes with your results. Weak skills get more time.',
                  ),
                ),
                if (showToday) ...[
                  const SizedBox(width: AppSpacing.sm),
                  BfProgressRing(value: today.isEmpty ? 0 : done / today.length, size: 72, label: '$done/${today.length}'),
                ],
              ]),
              const SizedBox(height: AppSpacing.section),
              if (list.isEmpty)
                const BfToneBanner(tone: BfTone.info, title: 'Nothing planned here yet')
              else
                BfTimeline(items: [
                  for (final (i, t) in list.indexed)
                    BfTimelineItem(
                      title: t.title,
                      subtitle: t.reason == null ? '${t.minutes} min' : '${t.minutes} min · ${t.reason}',
                      icon: t.skill.icon,
                      done: t.done,
                      current: i == current,
                      onTap: () => openTask(context, t.kind),
                      trailing: showToday
                          ? BfRoundIconButton(
                              icon: t.done ? Icons.check_rounded : Icons.radio_button_unchecked_rounded,
                              tooltip: t.done ? 'Mark as not done' : 'Mark as done',
                              size: 40,
                              variant: t.done ? BfRoundVariant.purple : BfRoundVariant.soft,
                              onPressed: () => _toggle(t),
                            )
                          : null,
                    ),
                ]),
            ],
          );
        },
      ),
    );
  }
}

