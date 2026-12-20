import 'package:flutter/material.dart';

import '../../../core/motion/bf_pressable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';

/// One answer of a single-choice question (setup goal / daily time), as a large rounded pill:
/// white with a thin lavender border; selected = solid lavender, purple icon bubble and a tick.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  static const double _iconBox = 48;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: BfPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected ? AppColors.tint : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: selected ? AppColors.tint : AppColors.outline, width: 1.5),
            boxShadow: selected ? null : AppShadows.soft,
          ),
          child: Row(children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              width: _iconBox,
              height: _iconBox,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.tintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: selected ? AppColors.onPrimary : AppColors.ink),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: AppText.label),
                  if (subtitle != null) Text(subtitle!, style: AppText.bodySm),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primary : AppColors.outline,
            ),
          ]),
        ),
      ),
    );
  }
}
