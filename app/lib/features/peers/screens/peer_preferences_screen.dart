import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'matching_screen.dart';

/// Step 2 of matching: role, partner level and session length.
class PeerPreferencesScreen extends StatefulWidget {
  const PeerPreferencesScreen({super.key, required this.scenario, required this.repository});

  final PeerScenario scenario;
  final PeerRepository repository;

  @override
  State<PeerPreferencesScreen> createState() => _PeerPreferencesScreenState();
}

class _PeerPreferencesScreenState extends State<PeerPreferencesScreen> {
  late PeerPreferences _prefs = PeerPreferences(scenario: widget.scenario);

  @override
  Widget build(BuildContext context) {
    final roles = widget.scenario.roles;
    return Scaffold(
      appBar: bfAppBar(context, title: widget.scenario.title),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                Text('Set up your talk', style: AppText.h2),
                const SizedBox(height: AppSpacing.xxs),
                Text(widget.scenario.description, style: AppText.body.copyWith(color: AppColors.inkMuted)),
                const SizedBox(height: AppSpacing.xl),
                Text('Your role', style: AppText.label),
                const SizedBox(height: AppSpacing.xs),
                BfSegmented<int>(
                  options: const [0, 1],
                  selected: _prefs.myRoleIndex,
                  labelOf: (i) => roles[i],
                  onChanged: (i) => setState(() => _prefs = _prefs.copyWith(myRoleIndex: i)),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Partner level', style: AppText.label),
                const SizedBox(height: AppSpacing.xs),
                BfSegmented<PartnerLevel>(
                  options: PartnerLevel.values,
                  selected: _prefs.level,
                  labelOf: (l) => l.label,
                  onChanged: (l) => setState(() => _prefs = _prefs.copyWith(level: l)),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Length', style: AppText.label),
                const SizedBox(height: AppSpacing.xs),
                BfSegmented<int>(
                  options: const [5, 10, 15],
                  selected: _prefs.minutes,
                  labelOf: (m) => '$m min',
                  onChanged: (m) => setState(() => _prefs = _prefs.copyWith(minutes: m)),
                ),
                const SizedBox(height: AppSpacing.xl),
                BfToneBanner(
                  tone: BfTone.info,
                  title: 'You will be the ${_prefs.myRole.toLowerCase()}',
                  message: 'Your partner plays the ${_prefs.partnerRole.toLowerCase()}. Conversation cards guide you both.',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.md),
            child: BfPillButton(
              label: 'Find a partner',
              icon: Icons.radar_rounded,
              onPressed: () => BfRoutes.pushFullScreen<void>(
                  context, MatchingScreen(preferences: _prefs, repository: widget.repository)),
            ),
          ),
        ]),
      ),
    );
  }
}
