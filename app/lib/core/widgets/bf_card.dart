import 'package:flutter/material.dart';

import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'bf_glass_card.dart';

/// Card: a frosted glass card, lots of room inside (20 px minimum).
/// [glass] = blurred (hero cards); default is "lite" glass (no blur — long scrolling lists).
/// [color] overrides the fill with a flat tint (e.g. a quiet inner card) and drops the blur.
class BfCard extends StatelessWidget {
  const BfCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.card),
    this.color,
    this.onTap,
    this.radius = AppRadius.lg,
    this.shadow = true,
    this.glass = false,
    this.minHeight,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;
  final bool shadow;
  /// Blurred glass (costs more while scrolling); false = lite glass, no blur.
  final bool glass;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    Widget card;
    if (color != null) {
      // A flat tint (e.g. a quiet inner card): no blur, no shadow needed.
      card = DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: shape),
        child: Padding(padding: padding, child: child),
      );
    } else {
      card = BfGlassCard(
        radius: radius,
        padding: padding,
        lite: !glass,
        shadow: shadow ? null : const [],
        child: child,
      );
    }
    final sized = minHeight == null
        ? card
        : ConstrainedBox(constraints: BoxConstraints(minHeight: minHeight!), child: card);
    if (onTap == null) return sized;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(borderRadius: shape, onTap: onTap, child: sized),
    );
  }
}
