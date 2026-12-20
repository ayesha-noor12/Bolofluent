import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_accents.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// primary = purple gradient (the one main action of a screen),
/// outline = white with a thin lavender border, selected = lavender fill,
/// ghost = text only, danger = destructive (rose).
enum BfPillVariant { primary, outline, selected, ghost, danger }

/// The Bolo Fluent button: a 60 px pill. Press = shrink to 97 % and fade to 90 %.
/// Loading = 3 fading dots and taps are ignored.
class BfPillButton extends StatefulWidget {
  const BfPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BfPillVariant.primary,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
    this.accent,
  });

  final String label;
  final VoidCallback? onPressed;      // null = disabled
  final BfPillVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool expand;                  // full width (default) or just as wide as the label
  /// With [BfPillVariant.primary]: a solid fill in the feature's meaning colour instead of
  /// the purple gradient (e.g. "Check my writing" in coral). Ignored by the other variants.
  final AppAccent? accent;

  static const double height = 60;
  static const double _iconSize = 22;

  @override
  State<BfPillButton> createState() => _BfPillButtonState();
}

class _Palette {
  const _Palette(this.text, {this.fill, this.gradient, this.border, this.shadow});
  final Color text;
  final Color? fill;
  final Gradient? gradient;
  final Color? border;
  final List<BoxShadow>? shadow;
}

class _BfPillButtonState extends State<BfPillButton> {
  bool _pressed = false;

  bool get _disabled => widget.onPressed == null && !widget.loading;
  bool get _tappable => widget.onPressed != null && !widget.loading;

  _Palette get _palette {
    if (_disabled) {
      return widget.variant == BfPillVariant.ghost
          ? const _Palette(AppColors.inkMuted)
          : const _Palette(AppColors.inkMuted, fill: AppColors.tintSoft);
    }
    return switch (widget.variant) {
      BfPillVariant.primary => widget.accent != null
          ? _Palette(AppColors.onPrimary, fill: widget.accent!.color, shadow: AppShadows.soft)
          : const _Palette(AppColors.onPrimary, gradient: AppColors.primaryGradient, shadow: AppShadows.soft),
      BfPillVariant.outline =>
        const _Palette(AppColors.ink, fill: AppColors.surface, border: AppColors.outline),
      BfPillVariant.selected =>
        const _Palette(AppColors.ink, fill: AppColors.tint, border: AppColors.tint),
      BfPillVariant.ghost => const _Palette(AppColors.accent),
      BfPillVariant.danger => const _Palette(AppColors.onPrimary, fill: AppColors.error),
    };
  }

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _tap() {
    if (widget.variant == BfPillVariant.primary) HapticFeedback.lightImpact();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final down = _pressed && _tappable;

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: widget.loading
          ? [_LoadingDots(color: palette.text)]
          : [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: BfPillButton._iconSize, color: palette.text),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.button.copyWith(color: palette.text)),
              ),
              if (widget.trailingIcon != null) ...[
                const SizedBox(width: AppSpacing.xs),
                Icon(widget.trailingIcon, size: BfPillButton._iconSize, color: palette.text),
              ],
            ],
    );

    return Semantics(
      button: true,
      enabled: _tappable,
      label: widget.label,
      onTap: _tappable ? _tap : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _tappable ? (_) => _setPressed(true) : null,
        onTapUp: _tappable ? (_) => _setPressed(false) : null,
        onTapCancel: _tappable ? () => _setPressed(false) : null,
        onTap: _tappable ? _tap : null,
        child: AnimatedScale(
          scale: down ? AppMotion.pressScale : 1,
          duration: AppMotion.instant,
          curve: AppMotion.standard,
          child: AnimatedOpacity(
            opacity: down ? AppMotion.pressOpacity : 1,
            duration: AppMotion.instant,
            curve: AppMotion.standard,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standard,
              constraints: const BoxConstraints(minHeight: BfPillButton.height),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: palette.fill,
                gradient: palette.gradient,
                borderRadius: BorderRadius.circular(BfPillButton.height / 2),
                border: palette.border == null ? null : Border.all(color: palette.border!, width: 1.5),
                boxShadow: palette.shadow,
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Three dots that fade in and out one after another (button loading state).
class _LoadingDots extends StatefulWidget {
  const _LoadingDots({required this.color});
  final Color color;

  static const double _dot = 7;
  static const double _gap = 3;

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.celebrate);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // "Remove animations" on: show three still dots instead of a loop.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          // Each dot is brightest at a different moment: a soft wave left → right.
          final t = (_controller.value - i / 3) % 1.0;
          final opacity = 0.3 + 0.7 * (1 - (t * 2 - 1).abs());
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: _LoadingDots._gap),
            child: Opacity(
              opacity: opacity,
              child: Container(
                width: _LoadingDots._dot,
                height: _LoadingDots._dot,
                decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
              ),
            ),
          );
        }),
      ),
    );
  }
}
