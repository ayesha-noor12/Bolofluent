import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../widgets/bf_background.dart';

/// Route helpers so every screen opens with the same motion (and the same page background).
///  * [push]: normal page (fade + 24 px slide, from the theme).
///  * [pushFullScreen]: full-screen flows (lesson, quiz, chat, recording) rise from the bottom.
///  * [fadeTo]: calm cross-fade (results, celebrations, Hero transitions).
class BfRoutes {
  BfRoutes._();

  static Future<T?> push<T>(BuildContext context, Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

  static Future<T?> pushFullScreen<T>(BuildContext context, Widget page) =>
      Navigator.of(context).push<T>(fullScreen<T>(page));

  static Future<T?> fadeTo<T>(BuildContext context, Widget page, {bool replace = false}) {
    final route = fade<T>(page);
    return replace
        ? Navigator.of(context).pushReplacement<T, Object?>(route)
        : Navigator.of(context).push<T>(route);
  }

  static Route<T> fullScreen<T>(Widget page) => PageRouteBuilder<T>(
        fullscreenDialog: true,
        transitionDuration: AppMotion.slow,
        reverseTransitionDuration: AppMotion.base,
        pageBuilder: (_, __, ___) => BfBackground(child: page),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: AppMotion.standard, reverseCurve: AppMotion.exit);
          final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
          final faded = FadeTransition(opacity: curved, child: child);
          if (still) return faded;
          return SlideTransition(
            position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved),
            child: faded,
          );
        },
      );

  static Route<T> fade<T>(Widget page) => PageRouteBuilder<T>(
        transitionDuration: AppMotion.slow,
        reverseTransitionDuration: AppMotion.base,
        pageBuilder: (_, __, ___) => BfBackground(child: page),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: CurvedAnimation(parent: animation, curve: AppMotion.standard), child: child),
      );
}
