import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../auth/data/auth_actions.dart';
import '../../shell/widgets/bf_app_drawer.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/widgets/tab_header.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'blocked_users_screen.dart';
import 'peer_history_screen.dart';
import 'peer_scenario_screen.dart';
import 'safety_consent_screen.dart';

/// Peers tab: practise role-plays with another learner (safety first).
class PeersScreen extends StatefulWidget {
  const PeersScreen({super.key, this.repository, this.auth});

  final PeerRepository? repository;
  /// Tests pass a fake; the app uses AuthService.instance (for the shared drawer/header).
  final AuthActions? auth;

  @override
  State<PeersScreen> createState() => _PeersScreenState();
}

class _PeersScreenState extends State<PeersScreen> {
  late final PeerRepository _repository = widget.repository ?? peerRepository();
  late Future<List<PeerHistoryItem>> _history = _repository.history();

  void _reload() {
    final next = _repository.history();
    setState(() {
      _history = next;
    });
  }

  Future<void> _start() async {
    if (!await _repository.safetyAccepted()) {
      if (!mounted) return;
      final ok = await BfRoutes.push<bool>(context, SafetyConsentScreen(repository: _repository));
      if (ok != true || !mounted) return;
    }
    if (!mounted) return;
    await BfRoutes.push<void>(context, PeerScenarioScreen(repository: _repository));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: BfAppDrawer(auth: widget.auth),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          TabHeader(auth: widget.auth),
          Expanded(child: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen,
              AppSpacing.navClearance + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            const BfHeroTitle('Talk with\nreal learners.'),
            const SizedBox(height: AppSpacing.section),
            BfEntrance(
              child: BfHighlightCard(
                leading: const BfIllustration(Illo.peersMatch, size: 76),
                title: 'Practise with a real learner',
                subtitle: 'Role-play interviews, cafés and class talks. Get a 5-skill report after.',
                child: BfPillButton(
                  label: 'Find a partner',
                  icon: Icons.people_outline_rounded,
                  variant: BfPillVariant.outline,
                  onPressed: _start,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.section),
            BfSectionHeader(
              overline: 'RECENT',
              title: 'Your sessions',
              actionLabel: 'See all',
              onAction: () => BfRoutes.push(context, PeerHistoryScreen(repository: _repository)),
            ),
            const SizedBox(height: AppSpacing.sm),
            FutureBuilder<List<PeerHistoryItem>>(
              future: _history,
              builder: (context, snap) {
                if (snap.hasError) {
                  return BfToneBanner(tone: BfTone.wrong, title: 'Could not load sessions', message: friendlyError(snap.error!));
                }
                if (!snap.hasData) return const BfSkeletonBox(height: 72);
                final items = snap.data!.take(2).toList();
                if (items.isEmpty) {
                  return Text('No sessions yet. Your first talk will appear here.',
                      style: AppText.body.copyWith(color: AppColors.inkMuted));
                }
                return Column(children: [
                  for (final h in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: PeerHistoryTile(item: h),
                    ),
                ]);
              },
            ),
            const SizedBox(height: AppSpacing.section),
            const BfSectionHeader(overline: 'SAFETY', title: 'You are in control'),
            const SizedBox(height: AppSpacing.sm),
            BfCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                BfListTile(
                  icon: Icons.shield_outlined,
                  title: 'Community rules',
                  subtitle: 'How we keep peer practice safe',
                  onTap: () => BfRoutes.push(context, SafetyConsentScreen(repository: _repository, reviewOnly: true)),
                ),
                const Divider(height: 1),
                BfListTile(
                  icon: Icons.block_rounded,
                  title: 'Blocked users',
                  subtitle: 'People you will never be matched with',
                  onTap: () => BfRoutes.push(context, BlockedUsersScreen(repository: _repository)),
                ),
              ]),
            ),
          ],
        ),
      )),
        ]),
      ),
    );
  }
}
