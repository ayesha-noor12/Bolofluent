import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// The page background behind EVERY screen: a soft lavender gradient (top → middle → a
/// near-white bottom) with two large, heavily blurred glows for depth. Painted once by the
/// page routes, so screens (transparent scaffolds) never set a background themselves.
/// Static: no animation.
class BfBackground extends StatelessWidget {
  const BfBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,       // dark clock/battery icons on the light page
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Stack(children: [
          const Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: _Glows()))),
          Positioned.fill(child: child),
        ]),
      ),
    );
  }
}

/// Two radial gradients that fade to transparent: the look of a heavy blur, at no blur cost.
/// One large glow near the top-right, one near the middle-left.
class _Glows extends StatelessWidget {
  const _Glows();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth.isFinite ? box.maxWidth : 400.0;
      final h = box.maxHeight.isFinite ? box.maxHeight : 800.0;
      return Stack(clipBehavior: Clip.hardEdge, children: [
        Positioned(top: -w * 0.45, right: -w * 0.35, child: _circle(w * 1.15, AppColors.glow1, 0.35)),
        Positioned(top: h * 0.42 - w * 0.5, left: -w * 0.55, child: _circle(w * 1.05, AppColors.glow2, 0.30)),
      ]);
    });
  }

  Widget _circle(double diameter, Color color, double alpha) => Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.45),
            color.withValues(alpha: 0),
          ], stops: const [0, 0.45, 1]),
        ),
      );
}
