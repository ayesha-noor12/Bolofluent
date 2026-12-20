import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';

/// Report a partner: reason, optional details, and optionally block. Pops `true` when sent.
class ReportUserScreen extends StatefulWidget {
  const ReportUserScreen({super.key, required this.user, required this.repository});

  final PeerUser user;
  final PeerRepository repository;

  @override
  State<ReportUserScreen> createState() => _ReportUserScreenState();
}

class _ReportUserScreenState extends State<ReportUserScreen> {
  ReportReason? _reason;
  bool _alsoBlock = true;
  bool _sending = false;
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null) return;
    setState(() => _sending = true);
    try {
      await widget.repository.reportUser(widget.user, reason, _details.text.trim());
      if (_alsoBlock) await widget.repository.block(widget.user);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(const SnackBar(content: Text('Thank you. Our team will review this report.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.user.name.split(' ').first;
    return Scaffold(
      appBar: bfAppBar(context, title: 'Report $first'),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                Text('What happened?', style: AppText.h2),
                const SizedBox(height: AppSpacing.xxs),
                Text('Reports are private. $first will not see who reported them.',
                    style: AppText.body.copyWith(color: AppColors.inkMuted)),
                const SizedBox(height: AppSpacing.lg),
                for (final r in ReportReason.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: BfOptionPill(
                      label: r.label,
                      alignStart: true,
                      state: _reason == r ? BfOptionState.selected : BfOptionState.idle,
                      onTap: () => setState(() => _reason = r),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                BfTextField(
                  label: 'Details (optional)',
                  controller: _details,
                  hint: 'Tell us what was said or done',
                  maxLines: 4,
                  maxLength: 300,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: AppSpacing.sm),
                BfSwitchRow(
                  title: 'Also block $first',
                  subtitle: 'You will never be matched again',
                  value: _alsoBlock,
                  onChanged: (v) => setState(() => _alsoBlock = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.md),
            child: BfPillButton(
              label: 'Send report',
              variant: BfPillVariant.danger,
              loading: _sending,
              onPressed: _reason == null ? null : _send,
            ),
          ),
        ]),
      ),
    );
  }
}
