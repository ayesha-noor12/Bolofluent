import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_round_icon_button.dart';

/// "Time left: 08:41": a small light-lavender pill with the time in bold.
/// Under a minute it turns rose (with the same words, so colour is never the only signal).
class BfTimerPill extends StatelessWidget {
  const BfTimerPill({super.key, required this.remaining, this.label = 'Time left'});

  final Duration remaining;
  final String label;

  static String clock(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final urgent = remaining.inSeconds < 60;
    final fg = urgent ? AppColors.error : AppColors.ink;
    // On a narrow phone or with large text only the clock is shown; screen readers still hear the label.
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    final compact = MediaQuery.sizeOf(context).width / scale < 400;
    return Semantics(
      label: '$label ${remaining.inMinutes} minutes ${remaining.inSeconds % 60} seconds',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.base,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: urgent ? AppColors.errorBg : AppColors.tintSoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.timer_outlined, size: 18, color: fg),
          const SizedBox(width: 6),
          Text.rich(
            TextSpan(children: [
              if (!compact)
                TextSpan(text: '$label: ', style: AppText.labelSm.copyWith(color: fg, fontWeight: FontWeight.w500)),
              TextSpan(
                text: clock(remaining),
                style: AppText.labelSm.copyWith(
                    color: fg, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A white 60 px pill text input with a round purple action button inside it
/// ("Ask me anything…" + send). [onSend] gets the trimmed text; empty text is not sent.
class BfPillInput extends StatefulWidget {
  const BfPillInput({
    super.key,
    required this.hint,
    required this.onSend,
    this.controller,
    this.focusNode,
    this.enabled = true,
    this.actionIcon = Icons.arrow_upward_rounded,
    this.actionTooltip = 'Send',
    this.maxLength,
    this.leading,
  });

  final String hint;
  final ValueChanged<String> onSend;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool enabled;
  final IconData actionIcon;
  final String actionTooltip;
  final int? maxLength;
  final Widget? leading;

  static const double height = 60;

  @override
  State<BfPillInput> createState() => _BfPillInputState();
}

class _BfPillInputState extends State<BfPillInput> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: BfPillInput.height),
      padding: const EdgeInsets.only(left: AppSpacing.xl, right: AppSpacing.xxs + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(BfPillInput.height / 2),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.soft,
      ),
      child: Row(children: [
        if (widget.leading != null) ...[widget.leading!, const SizedBox(width: AppSpacing.xs)],
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: widget.focusNode,
            enabled: widget.enabled,
            minLines: 1,
            maxLines: 4,
            maxLength: widget.maxLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            style: AppText.bodyLg,
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              counterText: '',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              hintText: widget.hint,
              hintStyle: AppText.body,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        BfRoundIconButton(
          icon: widget.actionIcon,
          tooltip: widget.actionTooltip,
          variant: BfRoundVariant.purple,
          size: 48,
          onPressed: widget.enabled ? _send : null,
        ),
      ]),
    );
  }
}

/// Horizontally scrolling suggestion pills. The active pill is solid purple with white text.
class BfSuggestionPills extends StatelessWidget {
  const BfSuggestionPills({super.key, required this.items, required this.onTap, this.active});

  final List<String> items;
  final ValueChanged<String>? onTap;
  final String? active;

  static const double height = 44;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return SizedBox(
      height: height * scale.clamp(1.0, 1.6),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, i) {
          final on = items[i] == active;
          return Semantics(
            button: true,
            selected: on,
            child: GestureDetector(
              onTap: onTap == null ? null : () => onTap!(items[i]),
              child: AnimatedContainer(
                duration: AppMotion.fast,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: on ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: on ? AppColors.primary : AppColors.outline),
                ),
                child: Text(
                  items[i],
                  maxLines: 1,
                  style: AppText.labelSm.copyWith(color: on ? AppColors.onPrimary : AppColors.ink),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
