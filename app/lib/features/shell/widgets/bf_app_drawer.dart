import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_route.dart';
import '../../auth/data/auth_service.dart';
import '../../learning/learning_repository.dart';
import '../../placement/screens/placement_intro_screen.dart';
import '../../profile/screens/help_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../progress/data/progress_models.dart';
import '../../progress/data/progress_repository.dart';
import '../../progress/screens/challenges_screen.dart';
import '../../progress/screens/plan_screen.dart';
import '../shell_scope.dart';
import '../task_router.dart';

/// The one drawer for every main tab: the logo, who you are, your level and streak, then one
/// tile per feature. Tabs switch tabs (the bottom nav stays in sync); everything else pushes
/// its screen. Opens with the ☰ button or a swipe from the left edge; the back button closes
/// it first — both are Scaffold/Drawer defaults, nothing extra is wired up for them.
///
/// Loads its own header (name, level, streak) from the demo repositories, so any screen can
/// just add `drawer: const BfAppDrawer()` with no extra plumbing.
class BfAppDrawer extends StatefulWidget {
  const BfAppDrawer({super.key, this.auth, this.progress, this.learning});

  /// Tests pass fakes; the app uses the real services.
  final AuthActions? auth;
  final ProgressRepository? progress;
  final LearningRepository? learning;

  @override
  State<BfAppDrawer> createState() => _BfAppDrawerState();
}

class _BfAppDrawerState extends State<BfAppDrawer> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  late final ProgressRepository _progress = widget.progress ?? progressRepository();
  late final LearningRepository _learning = widget.learning ?? learningRepository();

  String? _band;
  int? _streakDays;

  @override
  void initState() {
    super.initState();
    _progress.overview().then((o) {
      if (mounted) setState(() => _streakDays = o.streakDays);
    }).catchError((_) {});
    _learning.currentLevel().then((l) {
      if (mounted) setState(() => _band = l.cefrBand);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.auth;
    final name = profileName(_auth.profileData);
    final band = _band;
    final streakDays = _streakDays;
    final media = MediaQuery.sizeOf(context);
    final width = media.width * AppSizes.drawerWidthFraction < AppSizes.drawerWidthMax
        ? media.width * AppSizes.drawerWidthFraction
        : AppSizes.drawerWidthMax;

    void go(Widget page) {
      Navigator.of(context).pop();
      BfRoutes.push(context, page);
    }

    void goTab(int tab) {
      Navigator.of(context).pop();
      ShellScope.maybeOf(context)?.openTab(tab);
    }

    void goTask(TaskKind kind) {
      Navigator.of(context).pop();
      openTask(context, kind);
    }

    Future<void> logout() async {
      final ok = await showBfConfirm(context,
          title: 'Log out?', message: 'You can log in again with your email and password.', confirmLabel: 'Log out',
          icon: Icons.logout_rounded);
      if (!ok || !context.mounted) return;
      Navigator.of(context).pop();
      try {
        await _auth.signOut();      // AuthGate moves to Log in
      } catch (error) {
        if (context.mounted) showBfSnackBar(context, error is AuthFailure ? error.message : friendlyError(error));
      }
    }

    return Drawer(
      width: width,
      backgroundColor: AppColors.glassField,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topRight: Radius.circular(AppRadius.xl), bottomRight: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const BfLogo(),
              const SizedBox(height: AppSpacing.md),
              Text(name.isEmpty ? 'Learner' : name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: AppSpacing.xs),
              Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                if (band != null) BfLevelBadge(band),
                if (streakDays != null)
                  _AmberChip(icon: Icons.local_fire_department_rounded, label: '$streakDays day streak'),
              ]),
            ]),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs), children: [
              _DrawerItem(
                icon: Icons.checklist_rounded,
                label: 'My Plan',
                onTap: () => go(const PlanScreen()),
              ),
              _DrawerItem(
                icon: Icons.edit_note_rounded,
                accent: AppAccent.writing,
                label: 'Practice Writing',
                onTap: () => goTask(TaskKind.writing),
              ),
              _DrawerItem(
                icon: Icons.graphic_eq_rounded,
                accent: AppAccent.pronunciation,
                label: 'Pronunciation',
                onTap: () => goTask(TaskKind.pronunciation),
              ),
              _DrawerItem(
                icon: Icons.record_voice_over_rounded,
                accent: AppAccent.speaking,
                label: 'Talk with AI Partner',
                onTap: () => goTask(TaskKind.speaking),
              ),
              _DrawerItem(
                icon: Icons.people_alt_rounded,
                accent: AppAccent.peers,
                label: 'Peer Practice',
                onTap: () => goTab(ShellScope.peers),
              ),
              _DrawerItem(
                icon: Icons.menu_book_rounded,
                accent: AppAccent.vocabulary,
                label: 'Lessons & Journey',
                onTap: () => goTab(ShellScope.learn),
              ),
              _DrawerItem(
                icon: Icons.insights_rounded,
                label: 'Progress',
                onTap: () => goTab(ShellScope.progress),
              ),
              _DrawerItem(
                icon: Icons.emoji_events_rounded,
                accent: AppAccent.reward,
                label: 'Challenges & Streaks',
                onTap: () => go(const ChallengesScreen()),
              ),
              _DrawerItem(
                icon: Icons.fact_check_rounded,
                label: 'Retake Placement Test',
                onTap: () => go(PlacementIntroScreen(auth: auth)),
              ),
              _DrawerItem(
                icon: Icons.settings_outlined,
                label: 'Profile & Settings',
                onTap: () => go(ProfileScreen(auth: auth)),
              ),
              _DrawerItem(
                icon: Icons.help_outline_rounded,
                label: 'Help',
                onTap: () => go(const HelpScreen()),
              ),
            ]),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
            child: BfListTile(
              icon: Icons.logout_rounded,
              accent: const AppAccent(AppColors.error, AppColors.errorBg, AppColors.error),
              title: 'Log out',
              onTap: logout,
            ),
          ),
        ]),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({required this.icon, required this.label, required this.onTap, this.accent = AppAccent.brand});

  final IconData icon;
  final String label;
  final AppAccent accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.drawerItemHeight),
      child: BfListTile(
        icon: icon,
        accent: accent,
        title: label,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      ),
    );
  }
}

/// Small amber pill: the streak chip in the drawer header.
class _AmberChip extends StatelessWidget {
  const _AmberChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(color: AppColors.rewardTint, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: AppColors.rewardText),
        const SizedBox(width: 4),
        Text(label, style: AppText.labelSm.copyWith(color: AppColors.rewardText)),
      ]),
    );
  }
}
