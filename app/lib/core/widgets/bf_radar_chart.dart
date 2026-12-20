import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/motion_prefs.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_text.dart';

/// Geometry for the radar chart. Axis 0 points straight up, then clockwise.
class RadarGeometry {
  const RadarGeometry._();

  static double angle(int index, int count) => -math.pi / 2 + 2 * math.pi * index / count;

  /// The point for [value] (0..1, clamped) on axis [index].
  static Offset point(Offset center, double radius, int index, int count, double value) {
    final a = angle(index, count);
    final r = radius * value.clamp(0.0, 1.0);
    return center + Offset(math.cos(a) * r, math.sin(a) * r);
  }

  static Path polygon(Offset center, double radius, List<double> values) {
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final p = point(center, radius, i, values.length, values[i]);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }
}

/// A radar (spider) chart of 3+ skills, values 0..1. The shape grows in from the centre.
class BfRadarChart extends StatelessWidget {
  const BfRadarChart({super.key, required this.values, required this.labels, this.size = 240})
      : assert(values.length == labels.length && values.length >= 3);

  final List<double> values;
  final List<String> labels;
  final double size;

  @override
  Widget build(BuildContext context) {
    final motion = BfMotion.of(context);
    final description = [for (var i = 0; i < values.length; i++) '${labels[i]} ${(values[i] * 100).round()}'].join(', ');
    return Semantics(
      label: 'Skills chart: $description',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: motion ? 0 : 1, end: 1),
        duration: motion ? AppMotion.reveal : Duration.zero,
        curve: AppMotion.arc,
        builder: (context, t, _) => CustomPaint(
          size: Size.square(size),
          painter: RadarPainter(values: [for (final v in values) v * t], labels: labels),
        ),
      ),
    );
  }
}

class RadarPainter extends CustomPainter {
  RadarPainter({required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  static const double _labelRoom = 34;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - _labelRoom;
    final n = values.length;

    // Soft lavender rings, the outer one filled very lightly.
    canvas.drawPath(RadarGeometry.polygon(center, radius, List.filled(n, 1.0)),
        Paint()..color = AppColors.tintSoft.withValues(alpha: 0.6));
    final grid = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final ring in [0.25, 0.5, 0.75, 1.0]) {
      canvas.drawPath(RadarGeometry.polygon(center, radius, List.filled(n, ring)), grid);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(center, RadarGeometry.point(center, radius, i, n, 1), grid);
    }

    // The learner's shape: purple at 30 %, purple outline, round lavender dots.
    final shape = RadarGeometry.polygon(center, radius, values);
    canvas.drawPath(shape, Paint()..color = AppColors.primary.withValues(alpha: 0.3));
    canvas.drawPath(
      shape,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < n; i++) {
      final p = RadarGeometry.point(center, radius, i, n, values[i]);
      canvas.drawCircle(p, 6.5, Paint()..color = AppColors.surface);
      canvas.drawCircle(p, 5, Paint()..color = AppColors.tint);
      canvas.drawCircle(p, 5, Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }

    for (var i = 0; i < n; i++) {
      final anchor = RadarGeometry.point(center, radius + 16, i, n, 1);
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: AppText.labelSm.copyWith(color: AppColors.ink)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: _labelRoom * 3);
      var dx = anchor.dx - tp.width / 2;
      dx = dx.clamp(0.0, size.width - tp.width);
      final dy = (anchor.dy - tp.height / 2).clamp(0.0, size.height - tp.height);
      tp.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(RadarPainter old) => old.values != values || old.labels != labels;
}
