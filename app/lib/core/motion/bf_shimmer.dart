import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import 'motion_prefs.dart';

/// Skeleton loading: a soft light band sweeps over the child (use [BfSkeletonBox] shapes inside).
/// With motion off it is a still lavender block.
class BfShimmer extends StatefulWidget {
  const BfShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<BfShimmer> createState() => _BfShimmerState();
}

class _BfShimmerState extends State<BfShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.shimmer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _controller.value * 2 - 0.5;     // band travels from left to right
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: const [AppColors.tintSoft, AppColors.surface, AppColors.tintSoft],
              stops: [
                (t - 0.25).clamp(0.0, 1.0),
                t.clamp(0.0, 1.0),
                (t + 0.25).clamp(0.0, 1.0),
              ],
            ).createShader(rect),
            child: child,
          );
        },
      ),
    );
  }
}

/// One grey shape of a skeleton.
class BfSkeletonBox extends StatelessWidget {
  const BfSkeletonBox({super.key, this.width, required this.height, this.radius = AppRadius.sm});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.tintSoft,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}
