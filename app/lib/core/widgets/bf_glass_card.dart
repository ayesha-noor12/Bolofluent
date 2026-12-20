import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The app's glassmorphism card: the page behind it shows through a frosted blur, under a
/// translucent white fill and a 1 px light edge, with a soft purple shadow.
///
/// * Normal (feature cards): blur sigma 20, white at 55 %.
/// * [strong] (the auth form cards): blur sigma 22, white at 50 %.
/// * [lite]: the same look WITHOUT the blur (white at 70 %) — use it for cards inside long
///   scrolling lists, where a BackdropFilter would re-blur the page on every frame.
///
/// Blurred cards are clipped (ClipRRect) and isolated (RepaintBoundary) so the blur stays cheap.
class BfGlassCard extends StatelessWidget {
  const BfGlassCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 24,
    this.strong = false,
    this.lite = false,
    this.shadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool strong;
  final bool lite;
  /// Overrides the default soft purple shadow (e.g. a card that already had its own shadow).
  final List<BoxShadow>? shadow;

  static const List<BoxShadow> _defaultShadow = [
    BoxShadow(color: AppColors.glassShadow, blurRadius: 24, offset: Offset(0, 8)),
  ];

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final fill = lite ? AppColors.glassFillLite : (strong ? AppColors.glassFillStrong : AppColors.glassFill);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: shape,
        border: Border.all(color: AppColors.glassBorder, width: 1),
      ),
      child: Padding(padding: padding, child: child),
    );

    if (!lite) {
      final sigma = strong ? 22.0 : 20.0;
      surface = RepaintBoundary(
        child: ClipRRect(
          borderRadius: shape,
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: surface),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: shadow ?? _defaultShadow),
      child: surface,
    );
  }
}
