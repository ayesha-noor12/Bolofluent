import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_service.dart';
import '../../setup/data/setup_options.dart';
import '../data/placement_models.dart';
import '../data/starter_plan.dart';

/// "Your plan is ready": the daily routine built from the placement and setup answers, shown as
/// a roadmap timeline. "Start learning" saves the result and setup_done → AuthGate shows the app.
class PlanReadyScreen extends StatefulWidget {
  const PlanReadyScreen({super.key, required this.result, this.auth});

  final PlacementResult result;
  final AuthActions? auth;

  @override
  State<PlanReadyScreen> createState() => _PlanReadyScreenState();
}

class _PlanReadyScreenState extends State<PlanReadyScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  late final StarterPlan _plan = StarterPlan.build(
    widget.result,
    goal: LearningGoal.fromName(_auth.profileData['goal']),
    time: DailyTime.fromMinutes(_auth.profileData['daily_minutes']),
  );
  bool _saving = false;

  Future<void> _start() async {
    setState(() => _saving = true);
    try {
      await _auth.updateProfileData({
        'placement_band': widget.result.overallBand,
        'placement_skills': {
          for (final entry in widget.result.skillBands.entries) entry.key.name: entry.value,
        },
        'setup_done': true,
      });
      if (!mounted) return;
      // AuthGate now shows the app shell as the first route → close the setup screens on top.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message, onRetry: _start);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Your plan'),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
            children: [
              const Center(child: BfIllustration(Illo.planReady, size: 140, glow: true)),
              const SizedBox(height: AppSpacing.lg),
              BfEntrance(
                child: BfHeroTitle(
                  'Your plan is ready',
                  center: true,
                  status: '${_plan.minutes} min a day · ${_plan.startBand}',
                  subtitle: 'We will focus on ${_plan.focus.label.toLowerCase()} first.',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('EVERY DAY', style: AppText.overline),
              const SizedBox(height: AppSpacing.sm),
              BfEntrance(
                index: 2,
                child: BfTimeline(items: [
                  for (final (i, task) in _plan.daily.indexed)
                    BfTimelineItem(
                      title: task.title,
                      subtitle: task.skill.label,
                      icon: task.skill.icon,
                      current: i == 0,
                      trailing: Text('${task.minutes} min', style: AppText.labelSm),
                    ),
                ]),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('The plan updates itself as your skills grow.',
                  textAlign: TextAlign.center, style: AppText.caption),
            ],
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(
              AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
          child: BfPillButton(label: 'Start learning', loading: _saving, onPressed: _start),
        ),
      ]),
    );
  }
}
