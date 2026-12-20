import 'package:flutter/material.dart';

import '../../../core/constants/cefr.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../learning/data/journey.dart';

/// Band-up celebration: confetti and a certificate the learner can tilt with a finger (3D).
class BandUpScreen extends StatelessWidget {
  const BandUpScreen({super.key, required this.band, this.date});

  final String band;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final zone = JourneyZone.values.firstWhere((z) => z.band == band, orElse: () => JourneyZone.a2);
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: BfConfetti(pieces: 60)),
        SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Column(children: [
                  const SizedBox(height: AppSpacing.md),
                  const BfImageMascot(mood: MascotMood.celebrate, size: 120, dropIn: true),
                  const SizedBox(height: AppSpacing.md),
                  BfHeroTitle(
                    'Welcome to ${zone.name}!',
                    center: true,
                    status: 'New band reached',
                    subtitle: cefrMeaning(band),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TiltCertificate(band: band, zoneName: zone.name, date: date ?? DateTime.now()),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Drag the certificate to tilt it', style: AppText.caption),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
              child: BfPillButton(
                label: 'Continue my journey',
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// A certificate card with a perspective tilt that follows the finger and springs back.
class TiltCertificate extends StatefulWidget {
  const TiltCertificate({super.key, required this.band, required this.zoneName, required this.date});

  final String band;
  final String zoneName;
  final DateTime date;

  /// Largest tilt in radians.
  static const double maxTilt = 0.35;

  @override
  State<TiltCertificate> createState() => _TiltCertificateState();
}

class _TiltCertificateState extends State<TiltCertificate> with SingleTickerProviderStateMixin {
  Offset _tilt = Offset.zero;            // x = around Y axis, y = around X axis
  late final AnimationController _back;
  Offset _from = Offset.zero;

  @override
  void initState() {
    super.initState();
    _back = AnimationController(vsync: this, duration: AppMotion.celebrate)
    ..addListener(() => setState(() => _tilt = Offset.lerp(_from, Offset.zero, AppMotion.spring.transform(_back.value))!));
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details, Size size) {
    _back.stop();
    setState(() {
      _tilt = Offset(
        (_tilt.dx + details.delta.dx / size.width).clamp(-TiltCertificate.maxTilt, TiltCertificate.maxTilt),
        (_tilt.dy - details.delta.dy / size.height).clamp(-TiltCertificate.maxTilt, TiltCertificate.maxTilt),
      );
    });
  }

  void _release() {
    _from = _tilt;
    if (BfMotion.of(context)) {
      _back.forward(from: 0);
    } else {
      setState(() => _tilt = Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.date;
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxWidth * 0.66);
      final matrix = Matrix4.identity()
        ..setEntry(3, 2, 0.0012)                      // perspective
        ..rotateX(_tilt.dy)
        ..rotateY(_tilt.dx);
      return GestureDetector(
        onPanUpdate: (details) => _drag(details, size),
        onPanEnd: (_) => _release(),
        child: Transform(
          alignment: Alignment.center,
          transform: matrix,
          child: Semantics(
            label: 'Certificate: ${widget.band} ${widget.zoneName} reached on ${d.day}/${d.month}/${d.year}',
            excludeSemantics: true,
            child: Container(
              width: size.width,
              height: size.height,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(-1 + _tilt.dx, -1),
                  end: const Alignment(1, 1),
                  colors: const [AppColors.surface, AppColors.tintSoft, AppColors.tint],
                ),
                borderRadius: BorderRadius.circular(AppRadius.xl),
                boxShadow: AppShadows.soft,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const BfIconBubble(Icons.workspace_premium_outlined),
                  const Spacer(),
                  BfLevelBadge(widget.band, large: true),
                ]),
                const Spacer(),
                Text('Bolo Fluent certificate', style: AppText.overline.copyWith(color: AppColors.accent)),
                const SizedBox(height: AppSpacing.xxs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('${widget.band} · ${widget.zoneName}', style: AppText.h1.copyWith(color: AppColors.ink)),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text('Reached on ${d.day}/${d.month}/${d.year}',
                    style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
              ]),
            ),
          ),
        ),
      );
    });
  }
}
