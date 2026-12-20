import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_service.dart';
import '../data/setup_options.dart';
import '../widgets/choice_card.dart';
import '../widgets/setup_header.dart';
import 'daily_time_screen.dart';

/// Setup step 1 (first screen after sign-up): "What brings you to Bolo Fluent?"
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key, this.auth});

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;

  /// Pre-selected if the learner already chose one before (e.g. closed the app mid-setup).
  late LearningGoal? _goal = LearningGoal.fromName(_auth.profileData['goal']);

  Future<void> _logout() async {
    try {
      await _auth.signOut();                    // AuthGate shows Log in
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    }
  }

  void _continue() => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DailyTimeScreen(goal: _goal!, auth: widget.auth)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The setup screen is the first route, so there is no Back: offer Log out instead.
      appBar: BfHeaderBar(
        leading: BfHeaderLeading.none,
        title: 'Your goal',
        actions: [
          BfRoundIconButton(icon: Icons.logout_rounded, tooltip: 'Log out', onPressed: _logout),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xl),
        children: [
          const SetupHeader(
            step: 1,
            title: 'What brings you to Bolo Fluent?',
            subtitle: "We'll shape your learning plan around it.",
            mood: MascotMood.wave,
          ),
          const SizedBox(height: AppSpacing.xl),
          for (final goal in LearningGoal.values) ...[
            ChoiceCard(
              icon: goal.icon,
              title: goal.title,
              subtitle: goal.subtitle,
              selected: goal == _goal,
              onTap: () => setState(() => _goal = goal),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
          child: BfPillButton(label: 'Continue', onPressed: _goal == null ? null : _continue),
        ),
      ),
    );
  }
}
