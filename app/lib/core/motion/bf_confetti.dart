import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'motion_prefs.dart';

/// A one-shot burst of soft aqua confetti that falls over its area (band-up, lesson complete).
/// Pieces are drawn by a painter: no images, no package. Nothing is drawn when motion is off.
class BfConfetti extends StatefulWidget {
  const BfConfetti({super.key, this.pieces = 36, this.seed = 7, this.play = true});

  final int pieces;
  final int seed;           // same seed → same pattern (stable in screenshots)
  final bool play;

  @override
  State<BfConfetti> createState() => _BfConfettiState();
}

class _BfConfettiState extends State<BfConfetti> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Piece> _pieces = _Piece.generate(widget.pieces, widget.seed);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.confetti);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && widget.play && BfMotion.of(context)) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!BfMotion.of(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_pieces, _controller),
        ),
      ),
    );
  }
}

class _Piece {
  _Piece(this.x, this.delay, this.speed, this.drift, this.spin, this.size, this.color, this.round);

  final double x;        // 0..1 start across the width
  final double delay;    // 0..0.3 of the animation
  final double speed;    // how far down it falls (in screen heights)
  final double drift;    // sideways sway
  final double spin;
  final double size;
  final Color color;
  final bool round;

  static const _colors = [
    AppColors.tint, AppColors.mid, AppColors.primary, AppColors.tintSoft, AppColors.blush,
  ];

  static List<_Piece> generate(int count, int seed) {
    final random = math.Random(seed);
    return List.generate(count, (i) => _Piece(
          random.nextDouble(),
          random.nextDouble() * 0.3,
          0.8 + random.nextDouble() * 0.6,
          (random.nextDouble() - 0.5) * 60,
          random.nextDouble() * 8,
          5 + random.nextDouble() * 5,
          _colors[i % _colors.length],
          random.nextBool(),
        ));
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.progress) : super(repaint: progress);

  final List<_Piece> pieces;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t == 0 || t == 1) return;
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local == 0) continue;
      final y = -20 + local * size.height * p.speed;
      final x = p.x * size.width + math.sin(local * math.pi * 3) * p.drift;
      final paint = Paint()..color = p.color.withValues(alpha: 1 - local * local);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * p.spin);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
              Radius.circular(p.size * 0.15)),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => oldDelegate.pieces != pieces;
}
