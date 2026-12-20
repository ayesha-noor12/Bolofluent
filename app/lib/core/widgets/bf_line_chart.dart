import 'package:flutter/material.dart';

import '../motion/motion_prefs.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// A small line chart (0..100 values, left → right) that draws itself in.
class BfLineChart extends StatelessWidget {
  const BfLineChart({super.key, required this.values, this.height = 140, this.semanticLabel});

  final List<int> values;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final motion = BfMotion.of(context);
    return Semantics(
      label: semanticLabel ?? 'Chart: ${values.join(', ')}',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: motion ? 0 : 1, end: 1),
        duration: motion ? AppMotion.reveal : Duration.zero,
        curve: AppMotion.standard,
        builder: (context, t, _) => CustomPaint(
          size: Size(double.infinity, height),
          painter: LineChartPainter(values, progress: t),
        ),
      ),
    );
  }
}

class LineChartPainter extends CustomPainter {
  LineChartPainter(this.values, {this.progress = 1});

  final List<int> values;
  final double progress;

  /// Where value [i] sits inside [size] (y = 0 at the top for 100).
  static Offset pointFor(int i, int value, int count, Size size) {
    final x = count <= 1 ? size.width / 2 : size.width * i / (count - 1);
    final y = size.height - size.height * value.clamp(0, 100) / 100;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final grid = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (final f in [0.25, 0.5, 0.75]) {
      canvas.drawLine(Offset(0, size.height * f), Offset(size.width, size.height * f), grid);
    }
    final line = Path();
    for (var i = 0; i < values.length; i++) {
      final p = pointFor(i, values[i], values.length, size);
      i == 0 ? line.moveTo(p.dx, p.dy) : line.lineTo(p.dx, p.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress + 6, size.height));
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(values.length == 1 ? size.width / 2 : 0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.mid.withValues(alpha: 0.35), AppColors.mid.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final last = pointFor(values.length - 1, values.last, values.length, size);
    canvas.drawCircle(last, 6, Paint()..color = AppColors.surface);
    canvas.drawCircle(last, 4, Paint()..color = AppColors.primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(LineChartPainter old) => old.progress != progress || old.values != values;
}
