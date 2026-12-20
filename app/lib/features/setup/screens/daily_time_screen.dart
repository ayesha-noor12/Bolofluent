import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_service.dart';
import '../../placement/screens/placement_intro_screen.dart';
import '../data/setup_options.dart';
import '../widgets/choice_card.dart';
import '../widgets/setup_header.dart';

/// Setup step 2: "How much time per day?" — then saves goal + daily time and opens the placement.
class DailyTimeScreen extends StatefulWidget {
  const DailyTimeScreen({super.key, required this.goal, this.auth});

  final LearningGoal goal;

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  @override
  State<DailyTimeScreen> createState() => _DailyTimeScreenState();
}

class _DailyTimeScreenState extends State<DailyTimeScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  late DailyTime? _time = DailyTime.fromMinutes(_auth.profileData['daily_minutes']);
  bool _saving = false;

  Future<void> _continue() async {
    setState(() => _saving = true);
    try {
      // Saved in Supabase user_metadata (UI_SPEC §7), so it survives closing the app.
      await _auth.updateProfileData({'goal': widget.goal.name, 'daily_minutes': _time!.minutes});
      if (!mounted) return;
      Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PlacementIntroScreen(auth: widget.auth)));
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xl),
        children: [
          const SetupHeader(
            step: 2,
            title: 'How much time per day?',
            subtitle: 'Small daily steps work best. You can change this later.',
            mood: MascotMood.thinking,
          ),
          const SizedBox(height: AppSpacing.xl),
          for (final time in DailyTime.values) ...[
            ChoiceCard(
              icon: time.icon,
              title: '${time.minutes} min',
              subtitle: time.label,
              selected: time == _time,
              onTap: () => setState(() => _time = time),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
          child: BfPillButton(
            label: 'Continue',
            loading: _saving,
            onPressed: _time == null ? null : _continue,
          ),
        ),
      ),
    );
  }
}
