import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'peer_skill_report_screen.dart';

/// Rate the partner (1–5 stars plus quick tags). Ratings help future matching.
class PeerRateScreen extends StatefulWidget {
  const PeerRateScreen({super.key, required this.stats, required this.repository});

  final PeerSessionStats stats;
  final PeerRepository repository;

  static const tags = ['Friendly', 'Clear speaker', 'Patient', 'Good questions', 'Stayed on topic'];

  @override
  State<PeerRateScreen> createState() => _PeerRateScreenState();
}

class _PeerRateScreenState extends State<PeerRateScreen> {
  int _stars = 0;
  final Set<String> _tags = {};
  bool _saving = false;

  void _toReport() => BfRoutes.fadeTo<void>(
      context, PeerSkillReportScreen(stats: widget.stats, repository: widget.repository), replace: true);

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      await widget.repository.rate(widget.stats.match.sessionId, _stars, _tags);
      if (mounted) _toReport();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = widget.stats.match.partner;
    final first = partner.name.split(' ').first;
    return Scaffold(
      appBar: bfAppBar(context, title: 'Rate your partner'),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                Center(child: BfAvatar(name: partner.name, size: 84)),
                const SizedBox(height: AppSpacing.md),
                Text('How was talking with $first?', style: AppText.h2, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.lg),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i star${i == 1 ? '' : 's'}',
                      iconSize: 44,
                      onPressed: () => setState(() => _stars = i),
                      icon: AnimatedScale(
                        scale: i <= _stars ? 1.1 : 1,
                        duration: AppMotion.fast,
                        curve: AppMotion.pop,
                        child: Icon(i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: i <= _stars ? AppColors.primary : AppColors.inkMuted),
                      ),
                    ),
                ]),
                if (_stars > 0)
                  Text(const ['', 'Poor', 'Okay', 'Good', 'Great', 'Excellent'][_stars],
                      style: AppText.label.copyWith(color: AppColors.accent), textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.xl),
                Text('What was good? (optional)', style: AppText.label),
                const SizedBox(height: AppSpacing.xs),
                Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
                  for (final t in PeerRateScreen.tags)
                    BfChip(
                      label: t,
                      selected: _tags.contains(t),
                      icon: _tags.contains(t) ? Icons.check_rounded : null,
                      onTap: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t)),
                    ),
                ]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.md),
            child: Column(children: [
              BfPillButton(label: 'Send rating', loading: _saving, onPressed: _stars == 0 ? null : _submit),
              const SizedBox(height: AppSpacing.xs),
              BfPillButton(label: 'Skip', variant: BfPillVariant.ghost, onPressed: _saving ? null : _toReport),
            ]),
          ),
        ]),
      ),
    );
  }
}
