import 'package:flutter/material.dart';

import '../../../core/constants/skills.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/task_router.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';
import 'progress_screen.dart';

/// One skill: band, score, 8-week trend, strengths, what to focus on, and a practice button.
class SkillDetailScreen extends StatefulWidget {
  const SkillDetailScreen({super.key, required this.skill, this.repository});

  final Skill skill;
  final ProgressRepository? repository;

  @override
  State<SkillDetailScreen> createState() => _SkillDetailScreenState();
}

class _SkillDetailScreenState extends State<SkillDetailScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<SkillDetail> _future = _repository.skill(widget.skill);

  void _reload() {
    final next = _repository.skill(widget.skill);
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: widget.skill.label),
      body: BfFutureView<SkillDetail>(
        future: _future,
        onRetry: _reload,
        builder: (context, d) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
          children: [
            BfCard(
              child: Row(children: [
                BfProgressRing(value: d.score.score / 100, size: 96, label: '${d.score.score}', caption: 'of 100'),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text('Level ', style: AppText.label),
                      BfLevelBadge(d.score.band),
                    ]),
                    const SizedBox(height: AppSpacing.xs),
                    Row(children: [
                      Icon(d.score.change > 0 ? Icons.trending_up_rounded : Icons.trending_flat_rounded,
                          size: 18, color: d.score.change > 0 ? AppColors.success : AppColors.inkMuted),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(d.score.change > 0 ? '+${d.score.change} points this week' : 'Steady this week',
                            style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                      ),
                    ]),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            BfCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Last 8 weeks', style: AppText.label),
                const SizedBox(height: AppSpacing.md),
                BfLineChart(values: d.history, semanticLabel: '${widget.skill.label} over 8 weeks: ${d.history.join(', ')}'),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            _ListCard(title: 'You are good at', icon: Icons.check_circle_rounded, color: AppColors.success, items: d.strengths),
            const SizedBox(height: AppSpacing.md),
            _ListCard(title: 'Focus next', icon: Icons.center_focus_strong_rounded, color: AppColors.accent, items: d.focus),
            const SizedBox(height: AppSpacing.xl),
            BfPillButton(
              label: practiseLabel(widget.skill),
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => openTask(context, taskForSkill(widget.skill)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({required this.title, required this.icon, required this.color, required this.items});

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return BfCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: AppText.label),
        const SizedBox(height: AppSpacing.xs),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(item, style: AppText.body)),
            ]),
          ),
      ]),
    );
  }
}
