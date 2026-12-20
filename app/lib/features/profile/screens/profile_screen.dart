import 'package:flutter/material.dart';

import '../../../core/api_client.dart';
import '../../../core/config.dart';
import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_route.dart';
import '../../auth/data/auth_service.dart';
import '../../peers/screens/blocked_users_screen.dart';
import '../../progress/screens/certificates_screen.dart';
import '../../setup/data/setup_options.dart';
import '../../system/screens/system_states_screen.dart';
import '../data/settings_repository.dart';
import 'delete_account_screen.dart';
import 'privacy_screen.dart';

/// Profile & settings: who you are, learning goal and daily time (saved to the real profile),
/// app preferences, privacy & safety, account actions, and a debug-only developer section.
class ProfileScreen extends StatefulWidget {
  // Hidden from real users (point 5 of the UI audit); kept only for the test that checks it
  // is gone, and in case a future internal build wants it back.
  const ProfileScreen({super.key, this.auth, this.settings, this.healthCheck, this.showDeveloper = false});

  final AuthActions? auth;
  final SettingsRepository? settings;

  /// Calls the server's /health; tests pass a fake.
  final Future<Map<String, dynamic>> Function()? healthCheck;
  final bool showDeveloper;

  static const String version = '1.0.0';

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AuthActions _auth = widget.auth ?? AuthService.instance;
  late final SettingsRepository _settingsRepo = widget.settings ?? settingsRepository();
  late final Future<AppSettings> _settingsFuture = _settingsRepo.load();
  AppSettings? _settings;
  bool _saving = false;
  String? _health;
  bool _healthOk = false;
  bool _checking = false;

  Map<String, dynamic> get _profile => _auth.profileData;

  String get _name {
    final name = profileName(_profile);                    // full_name, or Google's name
    return name.isEmpty ? 'Learner' : name;
  }

  String? get _email {
    final auth = _auth;
    if (auth is AuthService) return auth.user?.email;
    return _profile['email'] as String?;
  }

  Future<void> _saveProfile(Map<String, dynamic> data, String done) async {
    setState(() => _saving = true);
    try {
      await _auth.updateProfileData(data);
      if (mounted) showBfSnackBar(context, done, success: true);
    } catch (error) {
      if (mounted) showBfSnackBar(context, error is AuthFailure ? error.message : friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveSettings(AppSettings next) async {
    final before = _settings;
    setState(() => _settings = next);
    _applyMotion(next);
    try {
      await _settingsRepo.save(next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _settings = before);
      if (before != null) _applyMotion(before);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  void _applyMotion(AppSettings s) {
    BfMotion.enabled = !s.reduceMotion;
    BfMascot.animate = !s.reduceMotion;
  }

  Future<void> _pickGoal() async {
    final current = LearningGoal.fromName(_profile['goal']);
    final goal = await showBfSheet<LearningGoal>(
      context,
      builder: (context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Your goal', style: AppText.h2),
        const SizedBox(height: AppSpacing.md),
        for (final g in LearningGoal.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: BfOptionPill(
              label: g.title,
              alignStart: true,
              leading: Icon(g.icon, color: AppColors.accent),
              state: g == current ? BfOptionState.selected : BfOptionState.idle,
              onTap: () => Navigator.of(context).pop(g),
            ),
          ),
      ]),
    );
    if (goal != null && goal != current) await _saveProfile({'goal': goal.name}, 'Goal updated');
  }

  Future<void> _pickTime() async {
    final current = DailyTime.fromMinutes(_profile['daily_minutes']);
    final time = await showBfSheet<DailyTime>(
      context,
      builder: (context) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Daily practice', style: AppText.h2),
        const SizedBox(height: AppSpacing.md),
        for (final t in DailyTime.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: BfOptionPill(
              label: '${t.minutes} min · ${t.label}',
              alignStart: true,
              leading: Icon(t.icon, color: AppColors.accent),
              state: t == current ? BfOptionState.selected : BfOptionState.idle,
              onTap: () => Navigator.of(context).pop(t),
            ),
          ),
      ]),
    );
    if (time != null && time != current) await _saveProfile({'daily_minutes': time.minutes}, 'Daily goal updated');
  }

  Future<void> _pickReminderHour(AppSettings s) async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.reminderHour, minute: 0));
    if (picked != null) await _saveSettings(s.copyWith(reminderHour: picked.hour));
  }

  Future<void> _logout() async {
    final ok = await showBfConfirm(context,
        title: 'Log out?', message: 'You can log in again with your email and password.', confirmLabel: 'Log out',
        icon: Icons.logout_rounded);
    if (!ok) return;
    try {
      await _auth.signOut();          // AuthGate moves to Log in
    } catch (error) {
      if (mounted) showBfSnackBar(context, error is AuthFailure ? error.message : friendlyError(error));
    }
  }

  /// Only with the backend on (or a test's fake check): demo mode makes no server calls.
  bool get _canCheckServer => useBackend || widget.healthCheck != null;

  Future<void> _checkHealth() async {
    if (!_canCheckServer) return;
    setState(() {
      _checking = true;
      _health = null;
    });
    try {
      final result = await (widget.healthCheck ?? () => ApiClient.instance.get('/health'))();
      if (!mounted) return;
      setState(() {
        _healthOk = true;
        _health = result.entries.map((e) => '${e.key}: ${e.value}').join('\n');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _healthOk = false;
        _health = friendlyError(error);
      });
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final band = _profile['placement_band'] as String?;
    final goal = LearningGoal.fromName(_profile['goal']);
    final time = DailyTime.fromMinutes(_profile['daily_minutes']);
    return Scaffold(
      appBar: bfAppBar(context, title: 'Profile'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          Row(children: [
            BfAvatar(name: _name, size: 72),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_name, style: AppText.hero, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (_email != null)
                  Text(_email!, style: AppText.bodySm, overflow: TextOverflow.ellipsis),
                if (band != null) ...[const SizedBox(height: AppSpacing.xs), BfLevelBadge(band)],
              ]),
            ),
          ]),
          const SizedBox(height: AppSpacing.section),
          const BfSectionHeader(overline: 'LEARNING', title: 'Your plan'),
          const SizedBox(height: AppSpacing.sm),
          BfCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              BfListTile(
                icon: goal?.icon ?? Icons.flag_outlined,
                title: 'Goal',
                subtitle: goal?.title ?? 'Not set',
                onTap: _saving ? null : _pickGoal,
              ),
              const Divider(height: 1),
              BfListTile(
                icon: Icons.timer_outlined,
                title: 'Daily practice',
                subtitle: time == null ? 'Not set' : '${time.minutes} min a day',
                onTap: _saving ? null : _pickTime,
              ),
              const Divider(height: 1),
              BfListTile(
                icon: Icons.workspace_premium_outlined,
                title: 'Certificates',
                onTap: () => BfRoutes.push(context, const CertificatesScreen()),
              ),
            ]),
          ),
          const SizedBox(height: AppSpacing.section),
          const BfSectionHeader(overline: 'APP', title: 'Preferences'),
          const SizedBox(height: AppSpacing.sm),
          FutureBuilder<AppSettings>(
            future: _settingsFuture,
            builder: (context, snap) {
              if (snap.hasError) {
                return BfToneBanner(tone: BfTone.wrong, title: 'Could not load settings', message: friendlyError(snap.error));
              }
              if (!snap.hasData) return const BfShimmer(child: BfSkeletonBox(height: 160));
              final s = _settings ??= snap.data!;
              return BfCard(
                child: Column(children: [
                  BfSwitchRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Daily reminder',
                    subtitle: s.reminders ? 'Every day at ${AppSettings.hourLabel(s.reminderHour)}' : 'Off',
                    value: s.reminders,
                    onChanged: (v) => _saveSettings(s.copyWith(reminders: v)),
                  ),
                  if (s.reminders)
                    Align(
                      alignment: Alignment.centerRight,
                      child: BfPillButton(
                        label: 'Change time',
                        expand: false,
                        variant: BfPillVariant.ghost,
                        onPressed: () => _pickReminderHour(s),
                      ),
                    ),
                  BfSwitchRow(
                    icon: Icons.volume_up_outlined,
                    title: 'Sound effects',
                    value: s.sounds,
                    onChanged: (v) => _saveSettings(s.copyWith(sounds: v)),
                  ),
                  BfSwitchRow(
                    icon: Icons.motion_photos_off_outlined,
                    title: 'Reduce motion',
                    subtitle: 'Fewer moving effects',
                    value: s.reduceMotion,
                    onChanged: (v) => _saveSettings(s.copyWith(reduceMotion: v)),
                  ),
                ]),
              );
            },
          ),
          const SizedBox(height: AppSpacing.section),
          const BfSectionHeader(overline: 'PRIVACY & SAFETY', title: 'Your data'),
          const SizedBox(height: AppSpacing.sm),
          BfCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              BfListTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy',
                subtitle: 'What we keep and why',
                onTap: () => BfRoutes.push(context, PrivacyScreen(settings: _settingsRepo)),
              ),
              const Divider(height: 1),
              BfListTile(
                icon: Icons.block_rounded,
                title: 'Blocked users',
                onTap: () => BfRoutes.push(context, const BlockedUsersScreen()),
              ),
            ]),
          ),
          const SizedBox(height: AppSpacing.section),
          const BfSectionHeader(overline: 'ACCOUNT', title: 'Account'),
          const SizedBox(height: AppSpacing.sm),
          BfCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              BfListTile(icon: Icons.logout_rounded, title: 'Log out', onTap: _logout),
              const Divider(height: 1),
              BfListTile(
                icon: Icons.person_remove_outlined,
                title: 'Delete account',
                subtitle: 'Ask us to delete your account and data',
                onTap: () => BfRoutes.push(context, DeleteAccountScreen(auth: _auth, settings: _settingsRepo)),
              ),
            ]),
          ),
          if (widget.showDeveloper) ...[
            const SizedBox(height: AppSpacing.section),
            const BfSectionHeader(overline: 'DEBUG BUILD ONLY', title: 'Developer'),
            const SizedBox(height: AppSpacing.sm),
            BfCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Demo mode never calls the backend, so there is no server to check.
                if (!_canCheckServer)
                  const BfToneBanner(
                    tone: BfTone.info,
                    title: 'Demo data',
                    message: 'Learning, writing and progress use in-app demo data. '
                        'Run with --dart-define=USE_BACKEND=true to use the server.',
                  )
                else
                  BfPillButton(
                    label: 'Check server health',
                    icon: Icons.dns_outlined,
                    variant: BfPillVariant.outline,
                    loading: _checking,
                    onPressed: _checkHealth,
                  ),
                if (_health != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  BfToneBanner(
                    tone: _healthOk ? BfTone.correct : BfTone.wrong,
                    title: _healthOk ? 'Server is reachable' : 'Server problem',
                    message: _health,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                BfPillButton(
                  label: 'Preview system states',
                  icon: Icons.layers_outlined,
                  variant: BfPillVariant.ghost,
                  onPressed: () => BfRoutes.push(context, const SystemStatesScreen()),
                ),
              ]),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Bolo Fluent · version ${ProfileScreen.version}',
              style: AppText.caption.copyWith(color: AppColors.inkMuted), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
