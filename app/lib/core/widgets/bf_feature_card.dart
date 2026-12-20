import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_bits.dart';
import 'bf_glass_card.dart';
import 'bf_hero_title.dart';
import 'bf_round_icon_button.dart';

/// The shared card for one feature or action, used everywhere in the app: a frosted glass
/// card with an icon tile and a one-line heading side by side at the top (vertically centred,
/// the heading taking the rest of the width, up to 2 lines then ellipsis), an optional
/// subtitle under it, optional extra content (a number, a progress bar, a button…), and an
/// optional status pill with a round arrow at the bottom.
class BfFeatureCard extends StatelessWidget {
  const BfFeatureCard({
    super.key,
    required this.icon,
    required this.heading,
    this.accent = AppAccent.brand,
    this.subtitle,
    this.status,
    this.onTap,
    this.actionTooltip = 'Open',
    this.actionIcon = Icons.arrow_forward_rounded,
    this.child,
  });

  final IconData icon;
  /// One line next to the icon tile (18–20 px, bold).
  final String heading;
  /// The feature's meaning colour (writing, speaking…); brand lavender by default.
  final AppAccent accent;
  final String? subtitle;
  final String? status;
  final VoidCallback? onTap;
  final String actionTooltip;
  final IconData actionIcon;
  /// Extra content under the subtitle (e.g. a big value or a progress bar).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return BfPressable(
      onTap: onTap,
      haptic: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.cardMinHeight),
        child: BfGlassCard(
          radius: AppSizes.cardRadius,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              BfIconBubble(icon, accent: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(heading, style: AppText.cardHeading, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ]),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(subtitle!, style: AppText.bodySm),
            ],
            if (child != null) ...[const SizedBox(height: AppSpacing.md), child!],
            if (status != null || onTap != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (status != null) Flexible(child: BfStatusPill(status!)) else const SizedBox.shrink(),
                  if (onTap != null)
                    BfRoundIconButton(
                      icon: actionIcon,
                      tooltip: actionTooltip,
                      variant: BfRoundVariant.purple,
                      onPressed: onTap,
                    )
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Highlight card: solid purple gradient, big white text and one faint white swirl.
/// [tilt] rotates it a little (−3°) when it is used as a stacked "next" card.
class BfHighlightCard extends StatelessWidget {
  const BfHighlightCard({
    super.key,
    required this.title,
    this.overline,
    this.subtitle,
    this.onTap,
    this.actionTooltip = 'Open',
    this.tilt = false,
    this.leading,
    this.icon,
    this.child,
  });

  final String title;
  final String? overline;
  final String? subtitle;
  final VoidCallback? onTap;
  final String actionTooltip;
  final bool tilt;
  final Widget? leading;
  /// When set, a translucent white icon tile sits beside the title on one line.
  final IconData? icon;
  /// Extra content under the subtitle (e.g. a white pill button with a label).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    final card = BfPressable(
      onTap: onTap,
      haptic: false,
      child: Container(
        decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: radius, boxShadow: AppShadows.soft),
        child: ClipRRect(
          borderRadius: radius,
          child: CustomPaint(
            painter: const BfSwirlPainter(),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (leading != null) ...[leading!, const SizedBox(height: AppSpacing.md)],
                if (overline != null) ...[
                  Text(overline!.toUpperCase(), style: AppText.overline.copyWith(color: AppColors.onPrimaryMuted)),
                  const SizedBox(height: AppSpacing.xs),
                ],
                if (icon == null)
                  Text(title, style: AppText.h1.copyWith(color: AppColors.onPrimary))
                else
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    BfIconBubble(icon!, color: AppColors.onPrimaryGlass, iconColor: AppColors.onPrimary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(title,
                          style: AppText.h1.copyWith(color: AppColors.onPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(subtitle!, style: AppText.bodySm.copyWith(color: AppColors.onPrimaryMuted)),
                ],
                if (child != null) ...[const SizedBox(height: AppSpacing.lg), child!],
                if (onTap != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Align(
                    alignment: Alignment.centerRight,
                    child: BfRoundIconButton(
                      icon: Icons.arrow_forward_rounded,
                      tooltip: actionTooltip,
                      variant: BfRoundVariant.glass,
                      onPressed: onTap,
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
    if (!tilt) return card;
    return Transform.rotate(angle: -3 * math.pi / 180, child: card);
  }
}

/// One thin, faint white curved line across a purple card.
class BfSwirlPainter extends CustomPainter {
  const BfSwirlPainter({this.opacity = 0.22});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = AppColors.onPrimary.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(w * 0.35, h * 1.05)
      ..cubicTo(w * 0.55, h * 0.55, w * 1.05, h * 0.85, w * 0.88, h * 0.35)
      ..cubicTo(w * 0.78, h * 0.05, w * 0.55, h * 0.2, w * 0.68, h * 0.42)
      ..cubicTo(w * 0.8, h * 0.62, w * 1.1, h * 0.3, w * 1.1, h * 0.05);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(BfSwirlPainter oldDelegate) => oldDelegate.opacity != opacity;
}
