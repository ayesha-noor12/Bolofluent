import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// Squash-and-stretch numbers for a hop, as plain maths so it can be unit-tested.
///
/// t goes 0 → 1 over the hop:
///  * 0.00–0.15  crouch (squash: wider, shorter)
///  * 0.15–0.85  in the air (stretch: taller, thinner), following an arc
///  * 0.85–1.00  landing (squash again, then settle to 1)
class JumpPose {
  const JumpPose({required this.scaleX, required this.scaleY, required this.lift});

  final double scaleX;
  final double scaleY;
  /// 0..1 of the arc height (1 = top of the jump).
  final double lift;

  static const double _crouchEnd = 0.15;
  static const double _landStart = 0.85;

  static JumpPose at(double t, {double squash = AppMotion.squash}) {
    final x = t.clamp(0.0, 1.0);
    if (x < _crouchEnd) {
      final k = math.sin(x / _crouchEnd * math.pi);           // 0 → 1 → 0 (quick crouch)
      return JumpPose(scaleX: 1 + squash * k, scaleY: 1 - squash * k, lift: 0);
    }
    if (x > _landStart) {
      final k = math.sin((x - _landStart) / (1 - _landStart) * math.pi);
      return JumpPose(scaleX: 1 + squash * k, scaleY: 1 - squash * k, lift: 0);
    }
    final air = (x - _crouchEnd) / (_landStart - _crouchEnd);  // 0..1 in the air
    final lift = math.sin(air * math.pi);                     // up, then down
    final stretch = squash * 0.6 * math.sin(air * math.pi);
    return JumpPose(scaleX: 1 - stretch * 0.5, scaleY: 1 + stretch, lift: lift);
  }

  /// Position along a hop from [from] to [to] with an arc [height] px above the straight line.
  static Offset arcPoint(Offset from, Offset to, double t, double height) {
    final x = t.clamp(0.0, 1.0);
    final base = Offset(lerpDouble(from.dx, to.dx, x)!, lerpDouble(from.dy, to.dy, x)!);
    return base - Offset(0, math.sin(x * math.pi) * height);
  }
}

/// Plays one hop of its child when [trigger] changes (e.g. mascot jumps on the spot when tapped).
/// For travelling hops (journey map) use [JumpPose.arcPoint] with your own controller.
class BfSpringJump extends StatefulWidget {
  const BfSpringJump({super.key, required this.child, required this.trigger, this.height = 24});

  final Widget child;
  final Object trigger;
  final double height;

  @override
  State<BfSpringJump> createState() => _BfSpringJumpState();
}

class _BfSpringJumpState extends State<BfSpringJump> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.jump);
  }

  @override
  void didUpdateWidget(BfSpringJump oldWidget) {
    super.didUpdateWidget(oldWidget);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (oldWidget.trigger != widget.trigger && !still) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final pose = JumpPose.at(_controller.value);
        return Transform.translate(
          offset: Offset(0, -pose.lift * widget.height),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(pose.scaleX, pose.scaleY, 1),
            child: child,
          ),
        );
      },
    );
  }
}
