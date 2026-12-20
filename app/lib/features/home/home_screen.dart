import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/demo_store.dart';
import '../../core/navigation/bf_routes.dart';
import '../../core/repositories.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../auth/data/auth_actions.dart';
import '../auth/data/auth_route.dart';
import '../auth/data/auth_service.dart';
import '../learning/learning_models.dart';
import '../learning/learning_repository.dart';
import '../learning/screens/journey_screen.dart';
import '../progress/data/progress_models.dart';
import '../progress/data/progress_repository.dart';
import '../progress/screens/progress_screen.dart';
import '../shell/shell_scope.dart';
import '../shell/task_router.dart';
import '../shell/widgets/bf_app_drawer.dart';
import '../shell/widgets/tab_header.dart';
import 'widgets/continue_card.dart';
import 'widgets/home_header.dart';

/// Home: header row → hero "Learn English with AI." → two stat cards (time learned today,
/// lessons completed) → "Continue: lesson" feature card → today's practice highlight card.
/// Nothing else: the plan, skills radar, streak calendar and recent writing live on Progress.
/// Each block loads on its own, so one slow or failing source never blanks the page.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.auth,
    this.progress,
    this.learning,
    this.onOpenLearn,
    this.onOpenPractice,
  });

  final AuthActions? auth;
  final ProgressRepository? progress;
  final LearningRepository? learning;
  /// Overrides where "Continue" goes (tests). Default: the Learn tab, or a pushed journey.
  final VoidCallback? onOpenLearn;
  /// Overrides where today's practice card goes (tests). Default: AI Speaking.
  final VoidCallback? onOpenPractice;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  late final ProgressRepository _progress = widget.progress ?? progressRepository();
  late final LearningRepository _learning = widget.learning ?? learningRepository();

  LearnerOverview? _overview;
  bool _overviewFailed = false;
  CurrentLevel? _level;
  String? _levelError;

  /// The shared demo learner, when this screen uses the app's demo repositories:
  /// a finished lesson, quiz or writing check elsewhere refreshes Home at once.
  late final DemoStore? _demo =
      !useBackend && widget.progress == null && widget.learning == null ? Repositories.demoStore : null;

  @override
  void initState() {
    super.initState();
    _demo?.addListener(_loadAll);
    _loadAll();
  }

  @override
  void dispose() {
    _demo?.removeListener(_loadAll);
    super.dispose();
  }

  Future<void> _loadAll() => Future.wait([_loadOverview(), _loadLevel()]);

  Future<void> _loadOverview() async {
    try {
      final overview = await _progress.overview();
      if (mounted) setState(() { _overview = overview; _overviewFailed = false; });
    } catch (_) {
      if (mounted) setState(() => _overviewFailed = true);
    }
  }

  Future<void> _loadLevel() async {
    try {
      final level = await _learning.currentLevel();
      if (mounted) setState(() { _level = level; _levelError = null; });
    } catch (error) {
      if (mounted) setState(() => _levelError = friendlyError(error));
    }
  }

  void _openLearn() {
    if (widget.onOpenLearn != null) return widget.onOpenLearn!();
    final shell = ShellScope.maybeOf(context);
    if (shell != null) {
      shell.openTab(ShellScope.learn);
    } else {
      BfRoutes.push(context, const JourneyScreen());
    }
  }

  void _openPractice() {
    if (widget.onOpenPractice != null) return widget.onOpenPractice!();
    openTask(context, TaskKind.speaking);
  }

  void _openProgress() {
    final shell = ShellScope.maybeOf(context);
    if (shell != null) {
      shell.openTab(ShellScope.progress);
    } else {
      BfRoutes.push(context, ProgressScreen(auth: widget.auth));
    }
  }

  int get _goalMinutes {
    final minutes = _auth.profileData['daily_minutes'];
    return minutes is int && minutes > 0 ? minutes : 10;
  }

  @override
  Widget build(BuildContext context) {
    final overview = _overview;
    final level = _level;
    final name = profileName(_auth.profileData);           // full_name, or Google's name
    final loadingStats = overview == null && !_overviewFailed;

    return Scaffold(
      drawer: BfAppDrawer(auth: widget.auth),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadAll,
          child: ListView(
            padding: EdgeInsets.only(bottom: AppSpacing.navClearance + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              TabHeader(name: name),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: AppSpacing.xs),
                  BfEntrance(child: HomeHeader(name: name)),
                  const SizedBox(height: AppSpacing.section),
                  BfEntrance(
                    index: 1,
                    child: loadingStats
                        ? const BfShimmer(child: BfSkeletonBox(height: 168, radius: 28))
                        : BfStatRow(
                            left: BfStatCard(
                              icon: Icons.schedule_outlined,
                              value: overview == null ? '–' : '${overview.minutesToday}',
                              unit: 'Min',
                              label: 'Learned today · goal $_goalMinutes',
                              onTap: _openProgress,
                              semanticLabel: 'Open progress',
                            ),
                            right: BfStatCard(
                              icon: Icons.menu_book_outlined,
                              value: level == null ? '–' : '${level.completedCount}',
                              unit: 'Lessons',
                              label: 'Completed in this level',
                              onTap: _openLearn,
                              semanticLabel: 'Open my lessons',
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  BfEntrance(
                    index: 2,
                    child: ContinueCard(level: level, error: _levelError, onRetry: _loadLevel, onContinue: _openLearn),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  BfEntrance(
                    index: 3,
                    child: BfHighlightCard(
                      overline: "Today's practice",
                      title: 'Talk your way to fluency',
                      subtitle: 'A short chat with your AI partner.',
                      actionTooltip: 'Start AI Speaking',
                      onTap: _openPractice,
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
