import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'peer_chat_screen.dart';

/// "It's a match": who the partner is, both roles and the shared goal.
class MatchFoundScreen extends StatelessWidget {
  const MatchFoundScreen({super.key, required this.match, required this.repository});

  final PeerMatch match;
  final PeerRepository repository;

  @override
  Widget build(BuildContext context) {
    final partner = match.partner;
    final prefs = match.preferences;
    final motion = BfMotion.of(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          if (motion) const Positioned.fill(child: IgnorePointer(child: BfConfetti())),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: AppSpacing.lg),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: motion ? 0.4 : 1, end: 1),
                    duration: motion ? AppMotion.slow : Duration.zero,
                    curve: AppMotion.pop,
                    builder: (context, s, child) => Transform.scale(scale: s, child: child),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const BfImageMascot(mood: MascotMood.celebrate, size: 96),
                      const SizedBox(width: AppSpacing.md),
                      BfAvatar(name: partner.name, size: 88),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  BfHeroTitle(
                    'You matched with ${partner.name.split(' ').first}!',
                    center: true,
                    status: '★ ${partner.rating.toStringAsFixed(1)} · ${partner.sessions} talks · ${partner.city}',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(child: BfLevelBadge(partner.band)),
                  const SizedBox(height: AppSpacing.lg),
                  BfFeatureCard(
                    icon: Icons.theater_comedy_rounded,
                    accent: AppAccent.peers,
                    heading: prefs.scenario.title,
                    subtitle: match.sharedGoal,
                    child: Column(children: [
                      BfKeyValue(label: 'You', value: prefs.myRole),
                      const SizedBox(height: AppSpacing.xs),
                      BfKeyValue(label: partner.name.split(' ').first, value: prefs.partnerRole),
                      const SizedBox(height: AppSpacing.xs),
                      BfKeyValue(label: 'Length', value: '${prefs.minutes} min'),
                    ]),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                BfPillButton(
                  label: 'Start talking',
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: () => Navigator.of(context).pushReplacement(
                    BfRoutes.fullScreen<void>(PeerChatScreen(match: match, repository: repository)),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                BfPillButton(label: 'Not now', variant: BfPillVariant.ghost, onPressed: () => Navigator.of(context).pop()),
              ]),
            ),
          ]),
        ]),
      ),
    );
  }
}
