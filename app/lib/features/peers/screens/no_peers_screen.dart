import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../speaking/screens/speaking_home_screen.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'matching_screen.dart';

/// Cold start: nobody fits right now. Offer the AI partner, or widen the search.
class NoPeersScreen extends StatelessWidget {
  const NoPeersScreen({super.key, required this.preferences, required this.repository});

  final PeerPreferences preferences;
  final PeerRepository repository;

  @override
  Widget build(BuildContext context) {
    final canWiden = preferences.level != PartnerLevel.any;
    return Scaffold(
      appBar: bfAppBar(context, title: 'No partner yet'),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(children: [
            const Spacer(),
            const BfIllustration(Illo.peersNone, size: 160, glow: true),
            const SizedBox(height: AppSpacing.lg),
            BfHeroTitle(
              'No one is free right now',
              center: true,
              subtitle: canWiden
                  ? 'Nobody at "${preferences.level.label}" is online. Try any level, or practise the same role-play with your AI partner.'
                  : 'More learners join in the evening. Meanwhile, your AI partner is always ready.',
            ),
            const Spacer(),
            BfPillButton(
              label: 'Practise with AI instead',
              icon: Icons.smart_toy_outlined,
              onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SpeakingHomeScreen())),
            ),
            if (canWiden) ...[
              const SizedBox(height: AppSpacing.sm),
              BfPillButton(
                label: 'Try any level',
                variant: BfPillVariant.outline,
                onPressed: () => Navigator.of(context).pushReplacement(BfRoutes.fullScreen<void>(
                  MatchingScreen(preferences: preferences.copyWith(level: PartnerLevel.any), repository: repository),
                )),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            BfPillButton(label: 'Back', variant: BfPillVariant.ghost, onPressed: () => Navigator.of(context).pop()),
          ]),
        ),
      ),
    );
  }
}
