import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../widgets/bf_background.dart';

/// Page push for every MaterialPageRoute:
/// the new page fades in while sliding 24 px from the right; going back reverses it.
/// With "remove animations" switched on, it is a plain fade.
///
/// It also paints the page background behind every route (scaffolds are transparent),
/// so no screen has to set its own background.
///
/// Registered once in AppTheme.pageTransitionsTheme, so no push needs to change.
class BfPageTransitionsBuilder extends PageTransitionsBuilder {
  const BfPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.slow;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.standard,
      reverseCurve: AppMotion.exit,
    );
    final fade = FadeTransition(opacity: curved, child: BfBackground(child: child));

    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) return fade;

    return AnimatedBuilder(
      animation: curved,
      child: fade,
      builder: (context, child) => Transform.translate(
        offset: Offset((1 - curved.value) * AppMotion.pageSlide, 0),
        child: child,
      ),
    );
  }
}
