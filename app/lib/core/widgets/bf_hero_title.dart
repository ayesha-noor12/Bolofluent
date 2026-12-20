import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// The big, bold purple heading under the header ("Learn English with AI."),
/// with an optional status pill next to it and an optional muted line under it.
class BfHeroTitle extends StatelessWidget {
  const BfHeroTitle(this.text, {super.key, this.status, this.subtitle, this.center = false, this.color});

  final String text;
  final String? status;
  final String? subtitle;
  final bool center;
  /// Default purple; ink for quieter screens.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final heading = Semantics(
      header: true,
      child: Text(
        text,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: AppText.hero.copyWith(color: color),
      ),
    );
    return Column(
      crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status == null || center)
          heading
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: heading),
            const SizedBox(width: AppSpacing.sm),
            Padding(padding: const EdgeInsets.only(top: AppSpacing.xs), child: BfStatusPill(status!)),
          ]),
        if (status != null && center) ...[const SizedBox(height: AppSpacing.sm), BfStatusPill(status!)],
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(subtitle!, textAlign: center ? TextAlign.center : TextAlign.start, style: AppText.body),
        ],
      ],
    );
  }
}

/// A small fully rounded status pill ("In progress"): lavender fill, purple text.
/// [onPrimary] = translucent white version for purple cards.
class BfStatusPill extends StatelessWidget {
  const BfStatusPill(this.text, {super.key, this.icon, this.onPrimary = false, this.color, this.textColor});

  final String text;
  final IconData? icon;
  final bool onPrimary;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final fg = textColor ?? (onPrimary ? AppColors.onPrimary : AppColors.accent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
      decoration: BoxDecoration(
        color: color ?? (onPrimary ? AppColors.onPrimaryGlass : const Color(0xFFE7DEFF)),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: AppSpacing.xxs)],
        Flexible(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.labelSm.copyWith(color: fg)),
        ),
      ]),
    );
  }
}
