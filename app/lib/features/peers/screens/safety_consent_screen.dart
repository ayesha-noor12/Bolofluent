import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_repository.dart';

/// Community rules. Shown once before the first match (the learner must agree);
/// later it can be opened read-only from the Peers tab.
class SafetyConsentScreen extends StatefulWidget {
  const SafetyConsentScreen({super.key, required this.repository, this.reviewOnly = false});

  final PeerRepository repository;
  final bool reviewOnly;

  static const rules = <(IconData, String, String)>[
    (Icons.favorite_border_rounded, 'Be kind and patient', 'Everyone here is learning. Mistakes are normal.'),
    (Icons.lock_outline_rounded, 'Keep personal details private', 'Never share your phone number, address or social media.'),
    (Icons.chat_bubble_outline_rounded, 'Stay on the practice topic', 'Talks are about the role-play you both chose.'),
    (Icons.flag_outlined, 'Report or block anytime', 'Use the menu in the chat. Reports go to our team.'),
  ];

  @override
  State<SafetyConsentScreen> createState() => _SafetyConsentScreenState();
}

class _SafetyConsentScreenState extends State<SafetyConsentScreen> {
  bool _agree = false;
  bool _saving = false;

  Future<void> _accept() async {
    setState(() => _saving = true);
    try {
      await widget.repository.acceptSafety();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Community rules'),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                const Center(child: BfIllustration(Illo.peersSafety, size: 140, glow: true)),
                const SizedBox(height: AppSpacing.md),
                const BfHeroTitle(
                  'Safe practice for everyone',
                  center: true,
                  subtitle: 'Peer practice connects you with another learner. Please follow these rules.',
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final (i, (icon, title, text)) in SafetyConsentScreen.rules.indexed)
                  BfEntrance(
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        BfIconBubble(icon),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, style: AppText.label),
                            Text(text, style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
          if (!widget.reviewOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.md),
              child: Column(children: [
                BfSwitchRow(
                  title: 'I agree to the community rules',
                  value: _agree,
                  onChanged: (v) => setState(() => _agree = v),
                ),
                const SizedBox(height: AppSpacing.xs),
                BfPillButton(label: 'I agree', loading: _saving, onPressed: _agree ? _accept : null),
              ]),
            ),
        ]),
      ),
    );
  }
}
