import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/motion_prefs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text.dart';

/// The daily-goal "water ring": a round glass that fills with water as minutes are practised.
/// The surface is two sine waves that drift sideways (loop) — still when motion is off.
class WaterRing extends StatefulWidget {
  const WaterRing({
    super.key,
    required this.value,
    required this.label,
    this.caption,
    this.size = 132,
  });

  final double value;         // 0..1 of the daily goal
  final String label;         // e.g. "7/10"
  final String? caption;      // e.g. "min"
  final double size;

  @override
  State<WaterRing> createState() => _WaterRingState();
}

class _WaterRingState extends State<WaterRing> with SingleTickerProviderStateMixin {
  late final AnimationController _wave;

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(vsync: this, duration: AppMotion.wave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_wave.isAnimating) _wave.repeat();
    } else {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value.clamp(0.0, 1.0);
    final full = v >= 1;
    final textColor = v > 0.55 ? AppColors.onPrimary : AppColors.ink;
    return Semantics(
      label: 'Daily goal ${widget.label} ${widget.caption ?? ''}',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: widget.size,
        // Water rises to the new level when the value changes.
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: v),
          duration: BfMotion.of(context) ? AppMotion.celebrate : Duration.zero,
          curve: AppMotion.standard,
          builder: (context, level, _) => AnimatedBuilder(
            animation: _wave,
            builder: (context, _) => CustomPaint(
              painter: WaterRingPainter(level: level, phase: _wave.value * 2 * math.pi),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (full) Icon(Icons.check_rounded, color: textColor, size: widget.size * 0.16),
                  FittedBox(
                    child: Text(widget.label, style: AppText.stat.copyWith(color: textColor)),
                  ),
                  if (widget.caption != null)
                    Text(widget.caption!, style: AppText.caption.copyWith(color: textColor)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pure geometry, unit-tested: where the water surface is and its wave shape.
class WaterGeometry {
  WaterGeometry._();

  /// Wave height as a share of the glass size; smaller when nearly empty or full.
  static double amplitude(double size, double level) =>
      size * 0.035 * math.sin(level.clamp(0.0, 1.0) * math.pi).clamp(0.35, 1.0);

  /// y of the still water surface inside a glass of [size] (0 = top, size = bottom).
  static double surfaceY(double size, double level) => size * (1 - level.clamp(0.0, 1.0));

  /// Closed path of the water body: a sine wave on top, filled down to the bottom.
  static Path wavePath(Size size, double level, double phase, {double cycles = 1.5, double shift = 0}) {
    final base = surfaceY(size.height, level);
    final amp = level <= 0 ? 0.0 : amplitude(size.height, level);
    final path = Path()..moveTo(0, size.height);
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = base + math.sin((x / size.width) * cycles * 2 * math.pi + phase + shift) * amp;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    return path;
  }
}

class WaterRingPainter extends CustomPainter {
  WaterRingPainter({required this.level, required this.phase});

  final double level;
  final double phase;

  static const double _rim = 6;
  static const LinearGradient _water = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.primaryLight, AppColors.primaryPressed],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Glass
    canvas.drawCircle(center, radius, Paint()..color = AppColors.tintSoft);

    // Water, clipped to the inside of the glass
    final inner = Rect.fromCircle(center: center, radius: radius - _rim);
    canvas.save();
    canvas.clipPath(Path()..addOval(inner));
    canvas.translate(inner.left, inner.top);
    final box = inner.size;
    canvas.drawPath(
      WaterGeometry.wavePath(box, level, phase * 1.3, shift: math.pi),
      Paint()..color = AppColors.tint,
    );
    canvas.drawPath(
      WaterGeometry.wavePath(box, level, phase),
      Paint()..shader = _water.createShader(Offset.zero & box),
    );
    canvas.restore();

    // Rim
    canvas.drawCircle(
      center,
      radius - _rim / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _rim
        ..color = level >= 1 ? AppColors.primary : AppColors.tint,
    );
  }

  @override
  bool shouldRepaint(WaterRingPainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.phase != phase;
}
