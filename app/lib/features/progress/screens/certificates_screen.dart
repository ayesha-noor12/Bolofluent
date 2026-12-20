import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../learning/data/journey.dart';
import '../../quiz/screens/band_up_screen.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';

/// Certificates earned by passing a band checkpoint. Tap one to see it (tilt it with a finger).
class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key, this.repository});

  final ProgressRepository? repository;

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<List<Certificate>> _future = _repository.certificates();

  void _reload() {
    final next = _repository.certificates();
    setState(() {
      _future = next;
    });
  }

  static String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _show(Certificate c) {
    final zone = JourneyZone.values.where((z) => z.band == c.band).firstOrNull;
    showBfSheet<void>(
      context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TiltCertificate(band: c.band, zoneName: zone?.name ?? c.title, date: c.earnedOn),
          const SizedBox(height: AppSpacing.md),
          Text('Drag to tilt', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Certificates'),
      body: BfFutureView<List<Certificate>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (c) => c.isEmpty,
        emptyTitle: 'No certificates yet',
        emptyMessage: 'Pass a checkpoint at the end of a zone to earn your first certificate.',
        builder: (context, items) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            const Center(child: BfIllustration(Illo.certificate, size: 110)),
            const SizedBox(height: AppSpacing.lg),
            for (final (i, c) in items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: BfEntrance(
                  index: i,
                  child: BfCard(
                    padding: EdgeInsets.zero,
                    child: BfListTile(
                      icon: Icons.workspace_premium_rounded,
                      title: c.title,
                      subtitle: 'Earned ${_date(c.earnedOn)}',
                      trailing: BfLevelBadge(c.band),
                      onTap: () => _show(c),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
