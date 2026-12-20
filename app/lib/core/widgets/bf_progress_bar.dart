import 'package:flutter/material.dart';

import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';

/// Pill progress bar, 8 tall, animates when the value changes.
/// Purple on light lavender; [accent] recolours it to a feature's meaning colour;
/// [onPrimary] = white on translucent white (inside purple cards).
class BfProgressBar extends StatelessWidget {
  const BfProgressBar({
    super.key,
    required this.value,
    this.onPrimary = false,
    this.accent,
    this.semanticLabel,
  });

  final double value;              // 0.0 – 1.0
  final bool onPrimary;
  /// The feature's meaning colour (writing, speaking…); brand lavender when null.
  final AppAccent? accent;
  final String? semanticLabel;

  static const double height = 8;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(AppRadius.pill);
    return Semantics(
      label: semanticLabel,
      value: '${(v * 100).round()}%',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: radius,
          child: ColoredBox(
            color: onPrimary ? AppColors.onPrimaryGlass : (accent?.tint ?? AppColors.tintSoft),
            child: AnimatedFractionallySizedBox(
              duration: AppMotion.slow,
              curve: AppMotion.standard,
              alignment: Alignment.centerLeft,
              widthFactor: v,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: onPrimary ? AppColors.onPrimary : accent?.color,
                  gradient: (onPrimary || accent != null) ? null : AppColors.primaryGradient,
                  borderRadius: radius,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
