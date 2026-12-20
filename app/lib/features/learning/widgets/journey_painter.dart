import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../data/journey.dart';

/// Draws the River Road: soft zone bands, a wide calm river, the road on top with a dashed
/// centre line, and the travelled part in primary aqua.
class JourneyPainter extends CustomPainter {
  JourneyPainter({required this.layout, required this.nodes, required this.travelledTo});

  final JourneyLayout layout;
  final List<JourneyNode> nodes;
  final int travelledTo;

  static const double _river = 46;
  static const double _road = 14;

  @override
  void paint(Canvas canvas, Size size) {
    _zones(canvas, size);

    final road = layout.road();
    // River bank (wide, soft) and water
    canvas.drawPath(road, _stroke(AppColors.tintSoft, _river + 18));
    canvas.drawPath(road, _stroke(AppColors.tint.withValues(alpha: 0.55), _river));
    // Road
    canvas.drawPath(road, _stroke(AppColors.surface, _road));
    _dashed(canvas, road, AppColors.tint);

    // Travelled part
    if (travelledTo > 0) {
      final done = layout.road(upTo: travelledTo);
      canvas.drawPath(done, _stroke(AppColors.primary, _road));
      _dashed(canvas, done, AppColors.mid);
    }
  }

  void _zones(Canvas canvas, Size size) {
    // Each zone gets a band of background from its first stop down to the previous zone.
    var bottom = size.height;
    for (final zone in JourneyZone.values) {
      final indexes = [for (var i = 0; i < nodes.length; i++) if (nodes[i].zone == zone) i];
      if (indexes.isEmpty) continue;
      final top = zone == JourneyZone.values.last
          ? 0.0
          : layout.center(indexes.last).dy - JourneyLayout.spacing / 2 - JourneyLayout.zoneGap / 2;
      final paint = Paint()
        ..color = zone.index.isEven ? AppColors.background : AppColors.tintSoft.withValues(alpha: 0.45);
      canvas.drawRect(Rect.fromLTRB(0, top, size.width, bottom), paint);
      bottom = top;
    }
  }

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _dashed(Canvas canvas, Path path, Color color) {
    final paint = _stroke(color, 2.5);
    const dash = 10.0;
    const gap = 9.0;
    for (final ui.PathMetric metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, (d + dash).clamp(0, metric.length)), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(JourneyPainter oldDelegate) =>
      oldDelegate.layout != layout || oldDelegate.travelledTo != travelledTo || oldDelegate.nodes != nodes;
}
