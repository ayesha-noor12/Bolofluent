import 'package:flutter/material.dart';

import '../../../core/config.dart';
import '../../../core/constants/skills.dart';
import '../../../core/theme/app_accents.dart';
import '../../../core/demo_store.dart';
import '../../../core/navigation/bf_routes.dart';
import '../../../core/repositories.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../shell/widgets/bf_app_drawer.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_service.dart';
import '../../home/widgets/goal_card.dart';
import '../../home/widgets/quick_practice.dart';
import '../../shell/widgets/tab_header.dart';
import '../../writing/writing_history_screen.dart';
import '../../writing/writing_models.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';
import 'achievements_screen.dart';
import 'certificates_screen.dart';
import 'challenges_screen.dart';
import 'leaderboard_screen.dart';
import 'plan_screen.dart';
import 'skill_detail_screen.dart';
import 'weaknesses_screen.dart';

/// Progress tab: hero with the streak, two stat cards, the 5-skill radar, the daily goal and
/// streak calendar, the last writing, shortcuts and recent activity.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, this.repository, this.loadRecentWriting, this.auth});

  final ProgressRepository? repository;

  /// The learner's writing history (REAL API in the app). Null = no "last writing" card
  /// (tests and offline demos).
  final Future<List<SubmissionSummary>> Function()? loadRecentWriting;
  /// Tests pass a fake; the app uses AuthService.instance (for the shared drawer/header).
  final AuthActions? auth;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<(LearnerOverview, List<ActivityItem>)> _future = _load();
  late Future<List<SubmissionSummary>>? _writing = widget.loadRecentWriting?.call();

  Future<(LearnerOverview, List<ActivityItem>)> _load() async {
    final results = await Future.wait([_repository.overview(), _repository.activity()]);
    return (results[0] as LearnerOverview, results[1] as List<ActivityItem>);
  }

  /// The shared demo learner, when this screen uses the app's demo data: XP, streak and
  /// activity refresh as soon as a lesson, quiz or writing check is finished elsewhere.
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

  void _reload() {
    if (!mounted) return;
    final next = _load();
    final writing = widget.loadRecentWriting?.call();
    setState(() {
      _future = next;
      _writing = writing;
    });
  }

  void _open(Widget page) => BfRoutes.push(context, page);

  /// The learner's daily goal from setup (10 minutes when unknown, e.g. in tests). Reads the
  /// same auth as Home, so the two screens always show the same goal.
  int _goalMinutes() {
    try {
      final minutes = (widget.auth ?? AuthService.instance).profileData['daily_minutes'];
      return minutes is int && minutes > 0 ? minutes : 10;
    } catch (_) {
      return 10;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = AppSpacing.navClearance + MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      drawer: BfAppDrawer(auth: widget.auth),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          TabHeader(auth: widget.auth),
          Expanded(
            child: BfFutureView<(LearnerOverview, List<ActivityItem>)>(
              future: _future,
              onRetry: _reload,
              builder: (context, data) {
                final (overview, activity) = data;
                return RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, bottom),
                    children: [
                      BfHeroTitle(
                        'Look how far\nyou have come.',
                        status: '${overview.streakDays}-day streak',
                      ),
                      const SizedBox(height: AppSpacing.section),
                      BfStatRow(
                        left: BfStatCard(
                          icon: Icons.local_fire_department_rounded,
                          accent: AppAccent.reward,
                          value: '${overview.streakDays}',
                          unit: 'days',
                          label: 'Streak',
                        ),
                        right: BfStatCard(
                          icon: Icons.bolt_rounded,
                          accent: AppAccent.reward,
                          value: '${overview.xp}',
                          unit: 'XP',
                          label: 'Total XP',
                          labelTrailing: const XpInfoIcon(size: 16),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.section),
                      BfCard(
                        radius: AppRadius.xl,
                        child: Column(children: [
                          const BfSectionHeader(overline: 'SKILL PROFILE', title: 'Your three skills'),
                          const SizedBox(height: AppSpacing.sm),
                          Center(
                            child: BfRadarChart(
                              values: [for (final s in mergeToDisplaySkills(overview.skills)) s.score / 100],
                              labels: [for (final s in mergeToDisplaySkills(overview.skills)) s.skill.label],
                              size: 260,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          for (final s in mergeToDisplaySkills(overview.skills))
                            BfListTile(
                              icon: s.skill.icon,
                              title: s.skill.label,
                              subtitle: s.change > 0 ? '${s.score} / 100 · +${s.change} this week' : '${s.score} / 100',
                              trailing: BfLevelBadge(s.band),
                              padding: EdgeInsets.zero,
                              onTap: () => _open(SkillDetailScreen(skill: s.skill, repository: _repository)),
                            ),
                        ]),
                      ),
                      const SizedBox(height: AppSpacing.section),
                      GoalCard(minutesToday: overview.minutesToday, goalMinutes: _goalMinutes(), week: overview.week),
                      if (_writing != null) ...[
                        const SizedBox(height: AppSpacing.section),
                        const BfSectionHeader(overline: 'WRITING', title: 'Your last writing'),
                        const SizedBox(height: AppSpacing.sm),
                        FutureBuilder<List<SubmissionSummary>>(
                          future: _writing,
                          builder: (context, snap) => RecentWritingCard(
                            item: snap.hasData && snap.data!.isNotEmpty ? snap.data!.first : null,
                            loaded: snap.connectionState == ConnectionState.done,
                            onOpen: () => _open(const WritingHistoryScreen()),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.section),
                      const BfSectionHeader(overline: 'GROW', title: 'Keep improving'),
                      const SizedBox(height: AppSpacing.sm),
                      _ShortcutGrid(items: [
                        (Icons.troubleshoot_rounded, 'Weak points', () => _open(WeaknessesScreen(repository: _repository))),
                        (Icons.event_note_outlined, 'My plan', () => _open(PlanScreen(repository: _repository))),
                        (Icons.emoji_events_outlined, 'Achievements', () => _open(AchievementsScreen(repository: _repository))),
                        (Icons.flag_outlined, 'Challenges', () => _open(ChallengesScreen(repository: _repository))),
                        (Icons.leaderboard_outlined, 'Leaderboard', () => _open(LeaderboardScreen(repository: _repository))),
                        (Icons.workspace_premium_outlined, 'Certificates', () => _open(CertificatesScreen(repository: _repository))),
                      ]),
                      const SizedBox(height: AppSpacing.section),
                      const BfSectionHeader(overline: 'RECENT', title: 'Activity'),
                      const SizedBox(height: AppSpacing.sm),
                      if (activity.isEmpty)
                        Text('Your lessons and practice will appear here.', style: AppText.body)
                      else
                        BfCard(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          child: Column(children: [
                            for (final (i, a) in activity.indexed) ...[
                              if (i > 0) const Divider(height: 1, indent: AppSpacing.md, endIndent: AppSpacing.md),
                              BfListTile(
                                icon: a.skill.icon,
                                title: a.title,
                                subtitle: '${a.detail} · ${timeAgo(a.when, DateTime.now())}',
                                trailing: Text('+${a.xp} XP', style: AppText.labelSm.copyWith(color: AppColors.accent)),
                              ),
                            ],
                          ]),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// "2 h ago", "Yesterday", "3 days ago".
String timeAgo(DateTime when, DateTime now) {
  final diff = now.difference(when);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 2) return 'Yesterday';
  return '${diff.inDays} days ago';
}

/// Shortcuts as white cards with a round icon bubble, three per row.
class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid({required this.items});

  final List<(IconData, String, VoidCallback)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      const gap = AppSpacing.sm;
      final columns = constraints.maxWidth < 300 ? 2 : 3;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final (icon, label, onTap) in items)
          SizedBox(
            width: width,
            child: BfCard(
              onTap: onTap,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.xs),
              child: Column(children: [
                BfIconBubble(icon),
                const SizedBox(height: AppSpacing.xs),
                Text(label, style: AppText.labelSm, textAlign: TextAlign.center, maxLines: 2),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// Label for a skill's practice button.
String practiseLabel(Skill skill) => switch (skill) {
      Skill.vocabulary => 'Review my words',
      Skill.grammar => 'Continue my lessons',
      Skill.writing => 'Practise writing',
      Skill.speaking => 'Talk with AI',
      Skill.pronunciation => 'Train my sounds',
    };
