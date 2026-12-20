import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'peer_preferences_screen.dart';

/// Step 1 of matching: choose the role-play.
class PeerScenarioScreen extends StatefulWidget {
  const PeerScenarioScreen({super.key, required this.repository});

  final PeerRepository repository;

  @override
  State<PeerScenarioScreen> createState() => _PeerScenarioScreenState();
}

class _PeerScenarioScreenState extends State<PeerScenarioScreen> {
  late Future<List<PeerScenario>> _future = widget.repository.scenarios();

  void _reload() {
    final next = widget.repository.scenarios();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Choose a role-play'),
      body: BfFutureView<List<PeerScenario>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (s) => s.isEmpty,
        emptyTitle: 'No role-plays yet',
        emptyMessage: 'Check back soon for new situations.',
        builder: (context, scenarios) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            for (final (i, s) in scenarios.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: BfEntrance(
                  index: i,
                  child: BfCard(
                    radius: 32,
                    onTap: () => BfRoutes.push(context, PeerPreferencesScreen(scenario: s, repository: widget.repository)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      BfIconBubble(s.icon),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(s.title, style: AppText.h3)),
                            BfLevelBadge(s.band),
                          ]),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(s.description, style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                          const SizedBox(height: AppSpacing.xs),
                          Text('${s.roles[0]} · ${s.roles[1]}', style: AppText.labelSm.copyWith(color: AppColors.accent)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
