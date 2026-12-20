import 'package:flutter/material.dart';

import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_bits.dart';

/// List row: an icon tile (the feature's meaning colour), title, optional subtitle,
/// trailing widget (default: a chevron when tappable). `selected` = lavender background.
class BfListTile extends StatelessWidget {
  const BfListTile({
    super.key,
    required this.title,
    this.icon,
    this.accent = AppAccent.brand,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
  });

  final String title;
  final IconData? icon;
  /// The meaning colour of the icon tile (writing, speaking…); brand lavender by default.
  final AppAccent accent;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    final end = trailing ??
        (onTap == null ? null : const Icon(Icons.chevron_right_rounded, size: AppSizes.rowIcon, color: AppColors.inkMuted));

    return Material(
      color: selected ? AppColors.tintSoft : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        splashColor: AppColors.tintSoft,
        highlightColor: AppColors.tintSoft.withValues(alpha: 0.5),
        child: Padding(
          padding: padding,
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            if (icon != null) ...[
              BfIconBubble(icon!, accent: accent, color: selected ? AppColors.surface : null),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: AppText.label, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppText.bodySm, maxLines: 3, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
            if (end != null) ...[
              const SizedBox(width: AppSpacing.xs),
              end,
            ],
          ]),
        ),
      ),
    );
  }
}
