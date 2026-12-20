import 'package:flutter/widgets.dart';

import 'motion_prefs.dart';

/// Moves its child slower than the page scrolls, for depth (journey map scenery, onboarding art).
/// [factor] 0 = stays still, 1 = moves with the content. Listens to the given [controller]
/// (a ScrollController or a PageController).
class BfParallax extends StatelessWidget {
  const BfParallax({
    super.key,
    required this.controller,
    required this.child,
    this.factor = 0.5,
    this.axis = Axis.vertical,
    this.origin = 0,
  });

  final ScrollController controller;
  final Widget child;
  final double factor;
  final Axis axis;
  /// Scroll offset at which the child sits in its normal place.
  final double origin;

  @override
  Widget build(BuildContext context) {
    if (!BfMotion.of(context)) return child;
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final offset = controller.hasClients && controller.positions.length == 1
            ? controller.offset
            : origin;
        final shift = (offset - origin) * (1 - factor);
        return Transform.translate(
          offset: axis == Axis.vertical ? Offset(0, shift) : Offset(shift, 0),
          child: child,
        );
      },
    );
  }
}
