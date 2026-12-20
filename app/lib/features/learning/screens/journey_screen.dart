import 'package:flutter/material.dart';

import '../../../core/config.dart';
import '../../../core/demo_store.dart';
import '../../../core/navigation/bf_routes.dart';
import '../../../core/repositories.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../quiz/quiz_flow.dart';
import '../data/journey.dart';
import '../learning_models.dart';
import '../learning_repository.dart';
import '../widgets/journey_header.dart';
import '../widgets/journey_map.dart';
import '../widgets/node_sheet.dart';
import '../../shell/widgets/bf_app_drawer.dart';
import '../../shell/widgets/tab_header.dart';
import 'level_overview_screen.dart';
import 'smart_review_screen.dart';

/// Learn tab: the "River Road" journey map from A1 Village to C1 Skyline (REAL learning data).
/// Tapping a stop opens a sheet; the current level opens with a Hero into its overview.
/// When the learner comes back with progress, the mascot hops to the new stop.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key, this.repository, this.isTab = false, this.auth});

  final LearningRepository? repository;
  final bool isTab;
  /// Tests pass a fake; the app uses AuthService.instance (for the shared drawer/header).
  final AuthActions? auth;

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  late final LearningRepository _repository = widget.repository ?? learningRepository();
  late Future<(CurrentLevel, LearningPath)> _future = _load();

  /// The shared demo learner (demo mode, app repositories): the map moves on as soon as a
  /// lesson or quiz is finished, even when it was started from Home.
  late final DemoStore? _demo = !useBackend && widget.repository == null ? Repositories.demoStore : null;

  @override
  void initState() {
    super.initState();
    _demo?.addListener(_reload);
  }

  @override
  void dispose() {
    _demo?.removeListener(_reload);
    super.dispose();
  }

  Future<(CurrentLevel, LearningPath)> _load() async {
    final current = await _repository.currentLevel();
    final path = await _repository.path();
    return (current, path);
  }

  void _reload() {
    if (!mounted) return;
    final next = _load();
    setState(() {
      _future = next;
    });
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // Shown by the error state.
    }
  }

  Future<void> _onNodeTap(JourneyNode node, CurrentLevel current) async {
    final action = await showNodeSheet(context, node, current);
    if (!mounted || action == null) return;
    switch (action) {
      case NodeAction.openLevel:
        await BfRoutes.push(context, LevelOverviewScreen(repository: _repository, heroTag: node.heroTag));
      case NodeAction.startQuiz:
        await runQuizFlow(context);
      case NodeAction.review:
        await BfRoutes.push(context, const SmartReviewScreen());
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.isTab ? BfAppDrawer(auth: widget.auth) : null,
      body: FutureBuilder<(CurrentLevel, LearningPath)>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done && !snapshot.hasData) {
            return const SafeArea(child: BfSkeletonList(items: 5, itemHeight: 90));
          }
          if (snapshot.hasError) {
            return SafeArea(child: BfErrorState(message: friendlyError(snapshot.error), onRetry: _reload));
          }
          final (current, path) = snapshot.data!;
          final nodes = buildJourney(path, current);
          final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
          // Map's clearance above the nav's floating group (its own bottom margin + height)
          // plus the required 16 px gap above it.
          final mapBottomClearance = safeBottom + BfFloatingNav.margin + BfFloatingNav.height + AppSpacing.md;
          if (!widget.isTab) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: Stack(children: [
                JourneyMap(
                  nodes: nodes,
                  bottomClearance: AppSpacing.xl,
                  onNodeTap: (node) => _onNodeTap(node, current),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: JourneyHeader(current: current, showBack: true),
                ),
              ]),
            );
          }
          return Column(children: [
            SafeArea(bottom: false, child: TabHeader(auth: widget.auth)),
            const SizedBox(height: AppSpacing.sm),
            JourneyHeader(current: current, safeTop: false),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: JourneyMap(
                  nodes: nodes,
                  bottomClearance: mapBottomClearance,
                  onNodeTap: (node) => _onNodeTap(node, current),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
