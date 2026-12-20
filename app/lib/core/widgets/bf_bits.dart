import 'package:flutter/material.dart';

import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Small shared pieces used by many screens.

/// A thin outlined icon inside a round light-lavender bubble (stat cards, list rows, cards).
/// [strong] = purple bubble with a white icon.
class BfIconBubble extends StatelessWidget {
  const BfIconBubble(this.icon,
      {super.key, this.size = AppSizes.tile, this.strong = false, this.color, this.iconColor, this.accent, this.iconSize});

  final IconData icon;
  final double size;
  final bool strong;
  final Color? color;
  final Color? iconColor;
  /// The meaning colour of this tile (writing, speaking…); overridden by [color]/[iconColor].
  final AppAccent? accent;
  /// Overrides the icon's own size (default: proportional to [size], capped at 28).
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? accent?.tint ?? (strong ? AppColors.primary : AppColors.tintSoft);
    final fg = iconColor ?? accent?.color ?? (strong ? AppColors.onPrimary : AppColors.ink);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(size * AppSizes.tileRadius / AppSizes.tile)),
      child: Icon(icon, color: fg, size: iconSize ?? (size * AppSizes.tileIcon / AppSizes.tile).clamp(16, 28)),
    );
  }
}

/// Round avatar with initials (no photos are stored): white ring, lavender fill.
class BfAvatar extends StatelessWidget {
  const BfAvatar({super.key, required this.name, this.size = 44});

  final String name;
  final double size;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.tint, AppColors.mid],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.surface, width: 3),
          boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Text(initials(name),
            style: AppText.label.copyWith(color: AppColors.ink, fontSize: size * 0.34)),
      ),
    );
  }
}

/// A row with a title, optional subtitle and a switch (settings, consent).
class BfSwitchRow extends StatelessWidget {
  const BfSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(children: [
          if (icon != null) ...[BfIconBubble(icon!, size: 40), const SizedBox(width: AppSpacing.sm)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.label),
              if (subtitle != null) Text(subtitle!, style: AppText.bodySm),
            ]),
          ),
          Switch(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }
}

/// Segmented control (2–4 options) as plain text tabs: the active one dark and bold,
/// with a short purple underline. E.g. Day · Week · Month · Year, Feedback | Corrected text.
class BfSegmented<T> extends StatelessWidget {
  const BfSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T value) labelOf;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(children: [
        for (final option in options)
          Expanded(
            child: Semantics(
              selected: option == selected,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(option),
                child: AnimatedContainer(
                  duration: AppMotion.base,
                  curve: AppMotion.standard,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xs),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: option == selected ? AppColors.tintSoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    labelOf(option),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelSm.copyWith(
                      color: option == selected ? AppColors.ink : AppColors.inkMuted,
                      fontWeight: option == selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Correct / wrong / info message: always an icon AND a word, never colour alone.
enum BfTone { correct, wrong, warning, info }

class BfToneBanner extends StatelessWidget {
  const BfToneBanner({super.key, required this.tone, required this.title, this.message});

  final BfTone tone;
  final String title;
  final String? message;

  static (Color fg, Color bg, IconData icon) style(BfTone tone) => switch (tone) {
        BfTone.correct => (AppColors.success, AppColors.successBg, Icons.check_circle_outline_rounded),
        BfTone.wrong => (AppColors.error, AppColors.errorBg, Icons.cancel_outlined),
        BfTone.warning => (AppColors.warning, AppColors.warningBg, Icons.warning_amber_rounded),
        BfTone.info => (AppColors.accent, AppColors.tintSoft, Icons.info_outline_rounded),
      };

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = style(tone);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: fg),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: AppText.label.copyWith(color: fg)),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(message!, style: AppText.bodySm.copyWith(color: AppColors.ink)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Little "label + value" pair used in summaries.
class BfKeyValue extends StatelessWidget {
  const BfKeyValue({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: AppText.caption),
      const SizedBox(height: AppSpacing.xxs),
      Text(value, style: AppText.h3),
    ]);
  }
}

/// "──── or ────" between two alternatives.
class BfOrDivider extends StatelessWidget {
  const BfOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    const line = Expanded(child: Divider(color: AppColors.outline, height: 1));
    return Row(children: [
      line,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Text('or', style: AppText.caption),
      ),
      line,
    ]);
  }
}
