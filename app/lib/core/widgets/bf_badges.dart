import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// CEFR level pill on the lavender ramp: A1 lightest … C1 deepest.
class BfLevelBadge extends StatelessWidget {
  const BfLevelBadge(this.level, {super.key, this.large = false});

  final String level;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? AppSpacing.md : AppSpacing.sm,
        vertical: large ? 6 : AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: AppColors.levelFill(level),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        level,
        style: (large ? AppText.label : AppText.labelSm).copyWith(color: AppColors.levelText(level)),
      ),
    );
  }
}

/// Pill chip: white with a thin lavender border; selected = purple with white text.
class BfChip extends StatelessWidget {
  const BfChip({super.key, required this.label, this.selected = false, this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  static const double _minHeight = 44;
  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? AppColors.onPrimary : AppColors.ink;
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.standard,
        decoration: ShapeDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          shape: StadiumBorder(side: BorderSide(color: selected ? AppColors.primary : AppColors.outline)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[
                    Icon(icon, size: _iconSize, color: textColor),
                    const SizedBox(width: AppSpacing.xxs),
                  ],
                  // Long labels wrap inside the chip instead of overflowing on a narrow phone.
                  Flexible(child: Text(label, style: AppText.labelSm.copyWith(color: textColor))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
