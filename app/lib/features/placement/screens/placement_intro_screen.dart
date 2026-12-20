import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_service.dart';
import '../data/placement_models.dart';
import '../data/placement_repository.dart';
import 'placement_test_screen.dart';

/// Setup step 3 (dark): what the placement test checks, then Start — or skip and begin at A1.
class PlacementIntroScreen extends StatefulWidget {
  const PlacementIntroScreen({super.key, this.auth, this.repository});

  /// Tests pass fakes; the app uses AuthService.instance and the demo repository.
  final AuthActions? auth;
  final PlacementRepository? repository;

  @override
  State<PlacementIntroScreen> createState() => _PlacementIntroScreenState();
}

class _PlacementIntroScreenState extends State<PlacementIntroScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  bool _skipping = false;

  void _start() => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlacementTestScreen(auth: widget.auth, repository: widget.repository)));

  /// Skip the test: start at A1 and finish setup.
  Future<void> _skip() async {
    setState(() => _skipping = true);
    try {
      await _auth.updateProfileData({'placement_band': 'A1', 'setup_done': true});
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);   // AuthGate shows the app
    } on AuthFailure catch (failure) {
      if (mounted) showBfSnackBar(context, failure.message);
    } finally {
      if (mounted) setState(() => _skipping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Placement test'),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: BfImageMascot(mood: MascotMood.wave, size: 120, dropIn: true)),
              const SizedBox(height: AppSpacing.lg),
              const BfHeroTitle(
                "Let's find your level",
                center: true,
                status: 'About 10 minutes',
                subtitle: 'There is no pass or fail — just answer as well as you can.',
              ),
              const SizedBox(height: AppSpacing.xl),
              BfCard(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Column(children: [
                  for (final section in PlacementSection.values)
                    BfListTile(
                      icon: section.skill.icon,
                      title: section.label,
                      subtitle: section.instruction,
                    ),
                ]),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(children: [
                const BfIconBubble(Icons.mic_none_rounded),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'The speaking part uses your microphone. Find a quiet place before you start.',
                    style: AppText.bodySm,
                  ),
                ),
              ]),
            ]),
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(
              AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            BfPillButton(
              label: 'Start',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: _skipping ? null : _start,
            ),
            const SizedBox(height: AppSpacing.xs),
            BfPillButton(
              label: 'Skip — start from A1',
              variant: BfPillVariant.ghost,
              loading: _skipping,
              onPressed: _skip,
            ),
          ]),
        ),
      ]),
    );
  }
}
