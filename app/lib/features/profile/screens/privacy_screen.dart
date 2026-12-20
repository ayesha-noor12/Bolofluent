import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/settings_repository.dart';

/// Privacy: what is stored and why, two choices, and a copy-of-my-data request.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key, required this.settings});

  final SettingsRepository settings;

  static const kept = <(IconData, String, String)>[
    (Icons.person_outline_rounded, 'Account', 'Your name and email.'),
    (Icons.school_outlined, 'Learning', 'Your level, lessons, quiz results and plan.'),
    (Icons.edit_note_rounded, 'Writing', 'Texts you submit, so you can see your history.'),
    (Icons.mic_none_rounded, 'Voice', 'Recordings are used only to score your speaking.'),
  ];

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  late Future<AppSettings> _future = widget.settings.load();
  AppSettings? _s;
  bool _exporting = false;

  void _reload() {
    final next = widget.settings.load();
    setState(() {
      _future = next;
    });
  }

  Future<void> _save(AppSettings next) async {
    final before = _s;
    setState(() => _s = next);
    try {
      await widget.settings.save(next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _s = before);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      await widget.settings.requestDataExport();
      if (mounted) showBfSnackBar(context, 'Request sent. We will email you a copy within 7 days.', success: true);
    } catch (error) {
      if (mounted) showBfSnackBar(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Privacy'),
      body: BfFutureView<AppSettings>(
        future: _future,
        onRetry: _reload,
        builder: (context, loaded) {
          final s = _s ??= loaded;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              const BfSectionHeader(overline: 'WHAT WE KEEP', title: 'Only what helps you learn'),
              const SizedBox(height: AppSpacing.sm),
              BfCard(
                child: Column(children: [
                  for (final (icon, title, text) in PrivacyScreen.kept)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        BfIconBubble(icon, size: 40),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, style: AppText.label),
                            Text(text, style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                          ]),
                        ),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: AppSpacing.section),
              const BfSectionHeader(overline: 'YOUR CHOICES', title: 'You decide'),
              const SizedBox(height: AppSpacing.sm),
              BfCard(
                child: Column(children: [
                  BfSwitchRow(
                    title: 'Share anonymous usage',
                    subtitle: 'Helps us find bugs. No texts or recordings.',
                    value: s.shareUsage,
                    onChanged: (v) => _save(s.copyWith(shareUsage: v)),
                  ),
                  BfSwitchRow(
                    title: 'Show me on the leaderboard',
                    subtitle: 'Others see your first name and XP only.',
                    value: s.showOnLeaderboard,
                    onChanged: (v) => _save(s.copyWith(showOnLeaderboard: v)),
                  ),
                ]),
              ),
              const SizedBox(height: AppSpacing.lg),
              BfPillButton(
                label: 'Get a copy of my data',
                icon: Icons.download_rounded,
                variant: BfPillVariant.outline,
                loading: _exporting,
                onPressed: _export,
              ),
            ],
          );
        },
      ),
    );
  }
}
