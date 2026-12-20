import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../data/settings_repository.dart';

/// Ask for the account to be deleted. The learner types DELETE to confirm;
/// afterwards they see what happens next and can log out.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, required this.auth, required this.settings});

  final AuthActions auth;
  final SettingsRepository settings;

  static const confirmWord = 'DELETE';
  static const reasons = ['I finished learning', 'I use another app', 'Too many notifications', 'Something else'];

  /// True when the typed text confirms deletion (case and spaces ignored).
  static bool confirms(String typed) => typed.trim().toUpperCase() == confirmWord;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _typed = TextEditingController();
  String? _reason;
  bool _sending = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    setState(() => _sending = true);
    try {
      await widget.settings.requestAccountDeletion(_reason);
      if (mounted) setState(() => _done = true);
    } catch (error) {
      if (mounted) showBfSnackBar(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _logout() async {
    try {
      await widget.auth.signOut();
    } catch (_) {
      if (mounted) showBfSnackBar(context, 'Could not log out. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Delete account'),
      body: _done
          ? BfSystemState(
              illo: Illo.deleteAccount,
              title: 'Request received',
              message: 'Your account and learning data will be deleted within 30 days. '
                  'Log in before then if you change your mind.',
              actionLabel: 'Log out',
              onAction: _logout,
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                const Center(child: BfIllustration(Illo.deleteAccount, size: 120)),
                const SizedBox(height: AppSpacing.md),
                Text('We are sorry to see you go', style: AppText.h2, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.md),
                const BfToneBanner(
                  tone: BfTone.warning,
                  title: 'This will remove',
                  message: 'Your profile, level, lessons, writing history, certificates and peer history. It cannot be undone.',
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Why are you leaving? (optional)', style: AppText.label),
                const SizedBox(height: AppSpacing.xs),
                Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                  for (final r in DeleteAccountScreen.reasons)
                    BfChip(label: r, selected: _reason == r, onTap: () => setState(() => _reason = _reason == r ? null : r)),
                ]),
                const SizedBox(height: AppSpacing.lg),
                BfTextField(
                  label: 'Type ${DeleteAccountScreen.confirmWord} to confirm',
                  controller: _typed,
                  textCapitalization: TextCapitalization.characters,
                ),
                const SizedBox(height: AppSpacing.lg),
                BfPillButton(
                  label: 'Request deletion',
                  variant: BfPillVariant.danger,
                  loading: _sending,
                  onPressed: DeleteAccountScreen.confirms(_typed.text) ? _request : null,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('You stay logged in until you log out.',
                    style: AppText.caption.copyWith(color: AppColors.inkMuted), textAlign: TextAlign.center),
              ],
            ),
    );
  }
}
