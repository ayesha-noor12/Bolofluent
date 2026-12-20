import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_text.dart';

/// Circular progress with a label in the middle, e.g. the daily goal (UI_SPEC §3).
/// The arc sweeps to the new value when it changes. Purple on light lavender.
class BfProgressRing extends StatelessWidget {
  const BfProgressRing({
    super.key,
    required this.value,
    this.label,
    this.caption,
    this.size = 120,
    this.strokeWidth = 10,
    this.semanticLabel,
  });

  final double value;          // 0.0 – 1.0
  final String? label;         // big text in the centre, e.g. "7/10"
  final String? caption;       // small text under it, e.g. "minutes"
  final double size;
  final double strokeWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Semantics(
      label: semanticLabel,
      value: '${(v * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: v),
          duration: still ? Duration.zero : AppMotion.slow,
          curve: AppMotion.standard,
          builder: (context, animated, child) => CustomPaint(
            painter: _RingPainter(
              value: animated,
              strokeWidth: strokeWidth,
              track: AppColors.tintSoft,
              fill: AppColors.primary,
            ),
            child: child,
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(strokeWidth * 1.5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (label != null)
                    Text(label!,
                        style: AppText.h2.copyWith(fontFeatures: AppText.stat.fontFeatures)),
                  if (caption != null) Text(caption!, style: AppText.caption),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.strokeWidth,
    required this.track,
    required this.fill,
  });

  final double value;
  final double strokeWidth;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - strokeWidth) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (value > 0) {
      // Start at 12 o'clock, go clockwise.
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, paint..color = fill);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.track != track || old.fill != fill || old.strokeWidth != strokeWidth;
}
