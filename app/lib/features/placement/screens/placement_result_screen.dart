import 'package:flutter/material.dart';

import '../../../core/constants/cefr.dart';
import '../../../core/constants/skills.dart';
import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../data/placement_models.dart';
import 'plan_ready_screen.dart';

/// Placement result: the level is revealed (badge pops, skills slide in one by one).
/// "See my plan" opens "Your plan is ready", which finishes setup.
class PlacementResultScreen extends StatefulWidget {
  const PlacementResultScreen({super.key, required this.result, this.auth});

  final PlacementResult result;

  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;

  @override
  State<PlacementResultScreen> createState() => _PlacementResultScreenState();
}

class _PlacementResultScreenState extends State<PlacementResultScreen> {
  void _next() => BfRoutes.push(context, PlanReadyScreen(result: widget.result, auth: widget.auth));

  /// The band for one of the 3 shown skills: the lower (safer) band of the skills that fold
  /// into it (e.g. grammar folds into Writing).
  String _mergedBand(Skill skill) {
    final group = Skill.values.where((s) => s.displaySkill == skill);
    final bands = [for (final s in group) widget.result.skillBands[s] ?? 'A1'];
    return bands.reduce((a, b) => cefrIndex(a) <= cefrIndex(b) ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    final band = widget.result.overallBand;
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: BfConfetti(pieces: 24)),
        SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, AppSpacing.xl, AppSpacing.screen, AppSpacing.lg),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: BfImageMascot(mood: MascotMood.celebrate, size: 130, dropIn: true)),
                  const SizedBox(height: AppSpacing.lg),
                  Text('YOUR LEVEL', textAlign: TextAlign.center, style: AppText.overline),
                  const SizedBox(height: AppSpacing.sm),
                  // Reveal: the badge pops in with a small overshoot.
                  Center(child: _PopIn(child: BfLevelBadge(band, large: true))),
                  const SizedBox(height: AppSpacing.md),
                  BfEntrance(
                    index: 2,
                    child: Text(cefrMeaning(band), textAlign: TextAlign.center, style: AppText.body),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BfCard(
                    radius: 32,
                    child: Column(children: [
                      for (final (i, skill) in displaySkills.indexed) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        BfEntrance(
                          index: 3 + i,
                          child: _SkillRow(skill: skill, band: _mergedBand(skill)),
                        ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Your plan starts at this level. It adapts as you practise.',
                      textAlign: TextAlign.center, style: AppText.caption),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
              child: BfPillButton(
                label: 'See my plan',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Scales its child from 0.6 to 1 with the "pop" curve (small overshoot).
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!BfMotion.of(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: AppMotion.reveal,
      curve: AppMotion.pop,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: child,
    );
  }
}

/// One skill: icon bubble, name, level badge and a bar showing the level (A1 = 1/5 … C1 = 5/5).
class _SkillRow extends StatelessWidget {
  const _SkillRow({required this.skill, required this.band});

  final Skill skill;
  final String band;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${skill.label}: $band',
      excludeSemantics: true,
      child: Row(children: [
        BfIconBubble(skill.icon),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(skill.label, style: AppText.label.copyWith(color: AppColors.ink))),
              BfLevelBadge(band),
            ]),
            const SizedBox(height: AppSpacing.xs),
            BfProgressBar(value: (cefrIndex(band) + 1) / cefrBands.length),
          ]),
        ),
      ]),
    );
  }
}
