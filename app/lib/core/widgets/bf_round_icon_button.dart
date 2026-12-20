import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_shadows.dart';

/// white = round white button with a soft shadow (header, back, bell);
/// purple = solid purple with a white icon (arrow on feature cards, send);
/// dark = navigation item on the dark pill;
/// glass = translucent white on purple cards;
/// soft = pale lavender with a purple icon (inside white cards).
enum BfRoundVariant { white, purple, dark, glass, soft }

/// A round icon button: 52 px by default, thin outlined icon in the middle.
class BfRoundIconButton extends StatelessWidget {
  const BfRoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.variant = BfRoundVariant.white,
    this.size = defaultSize,
    this.iconSize,
    this.badge = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final BfRoundVariant variant;
  final double size;
  final double? iconSize;
  /// A small purple dot in the top-right corner (e.g. unread notifications).
  final bool badge;

  static const double defaultSize = 52;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color iconColor, List<BoxShadow>? shadow) = switch (variant) {
      BfRoundVariant.white => (AppColors.surface, AppColors.ink, AppShadows.soft),
      BfRoundVariant.purple => (AppColors.primary, AppColors.onPrimary, AppShadows.soft),
      BfRoundVariant.dark => (AppColors.navItem, AppColors.onNav, null),
      BfRoundVariant.glass => (AppColors.onPrimaryGlass, AppColors.onPrimary, null),
      BfRoundVariant.soft => (AppColors.tintSoft, AppColors.accent, null),
    };
    return Tooltip(
      message: tooltip,
      child: BfPressable(
        onTap: onPressed,
        semanticLabel: tooltip,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          width: size,
          height: size,
          decoration: BoxDecoration(color: fill, shape: BoxShape.circle, boxShadow: shadow),
          child: Stack(alignment: Alignment.center, children: [
            Icon(icon, size: iconSize ?? size * 0.44, color: iconColor),
            if (badge)
              Positioned(
                top: size * 0.24,
                right: size * 0.26,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: fill, width: 1.5),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// The round back (or close) button used at the top-left of pushed screens.
class BfBackButton extends StatelessWidget {
  const BfBackButton({super.key, this.onPressed, this.icon = Icons.arrow_back_rounded});

  final VoidCallback? onPressed;
  final IconData icon;       // use Icons.close_rounded for full-screen flows

  @override
  Widget build(BuildContext context) {
    return BfRoundIconButton(
      icon: icon,
      tooltip: icon == Icons.close_rounded ? 'Close' : 'Back',
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
