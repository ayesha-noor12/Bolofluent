import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_bits.dart';
import 'bf_card.dart';

/// Stat card: the big number and its label on the left, a large accent-tinted icon tile
/// right-aligned in the same row, vertically centred. Use two side by side (equal height).
class BfStatCard extends StatelessWidget {
  const BfStatCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.unit,
    this.onTap,
    this.semanticLabel,
    this.accent = AppAccent.brand,
    this.labelTrailing,
  });

  final IconData icon;
  final String value;
  final String? unit;
  final String label;
  final VoidCallback? onTap;
  /// Overrides the read-out label when tappable (e.g. "Open progress"); defaults to the value.
  final String? semanticLabel;
  /// The meaning colour of this stat (streak/XP → reward, vocabulary → mint…).
  final AppAccent accent;
  /// A small widget right after the label (e.g. the "ⓘ" that explains XP).
  final Widget? labelTrailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: onTap != null ? (semanticLabel ?? '$value ${unit ?? ''}, $label') : '$value ${unit ?? ''}, $label',
      excludeSemantics: true,
      child: BfPressable(
        onTap: onTap,
        haptic: false,
        scale: 0.98,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.cardMinHeight),
          child: BfCard(
            glass: true,
            radius: AppSizes.cardRadius,
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(value, style: AppText.cardValue),
                        if (unit != null) ...[
                          const SizedBox(width: 6),
                          Text(unit!, style: AppText.labelSm.copyWith(color: AppColors.inkMuted)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption)),
                    if (labelTrailing != null) ...[const SizedBox(width: 4), labelTrailing!],
                  ]),
                ],
              ),
            ),
              const SizedBox(width: AppSpacing.sm),
              BfIconBubble(icon, accent: accent, size: AppSizes.statCardTile, iconSize: AppSizes.statCardTileIcon),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Two stat cards side by side; they stack on very narrow screens or with very large text.
class BfStatRow extends StatelessWidget {
  const BfStatRow({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
      final stack = box.maxWidth < 280 || (box.maxWidth < 330 && scale > 1.4);
      if (stack) {
        return Column(children: [left, const SizedBox(height: AppSpacing.md), right]);
      }
      return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: left),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: right),
        ]),
      );
    });
  }
}
