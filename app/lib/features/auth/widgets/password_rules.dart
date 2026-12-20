import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../validators.dart';

/// Password strength under a new-password field (Sign up and Reset password): three segments
/// that fill weak (rose) → medium (amber) → strong (green), with the word next to them.
/// Hidden while the field is empty. Uses [passwordStrength] from validators.dart.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.controller});

  final TextEditingController controller;

  static const double barHeight = 4;

  static String labelOf(PasswordStrength strength) => switch (strength) {
        PasswordStrength.weak => 'Weak',
        PasswordStrength.medium => 'Medium',
        PasswordStrength.strong => 'Strong',
      };

  static Color colorOf(PasswordStrength strength) => switch (strength) {
        PasswordStrength.weak => AppColors.error,
        PasswordStrength.medium => AppColors.warning,
        PasswordStrength.strong => AppColors.success,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.text.isEmpty) return const SizedBox.shrink();
        final strength = passwordStrength(controller.text);
        final filled = strength.index + 1;
        final color = colorOf(strength);
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Semantics(
            label: 'Password strength: ${labelOf(strength)}',
            excludeSemantics: true,
            child: Row(children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: AnimatedContainer(
                    duration: AppMotion.fast,
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: i < filled ? color : AppColors.tintSoft,
                      borderRadius: BorderRadius.circular(barHeight),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.sm),
              Text(labelOf(strength), style: AppText.caption.copyWith(fontSize: 12, color: color)),
            ]),
          ),
        );
      },
    );
  }
}
