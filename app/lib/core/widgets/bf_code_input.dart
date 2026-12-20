import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Six boxes for the email code (UI_SPEC §3).
///
/// How it works: ONE invisible text field lies on top of six boxes that only DISPLAY the digits.
/// So typing moves to the next box by itself, backspace goes back, and pasting (or the phone's
/// one-time-code autofill) "123456" fills all boxes at once. `hasError` = red borders + a shake.
class BfCodeInput extends StatefulWidget {
  const BfCodeInput({
    super.key,
    required this.onCompleted,
    this.onChanged,
    this.controller,
    this.focusNode,
    this.hasError = false,
    this.errorText,
    this.autofocus = false,
    this.enabled = true,
  });

  /// Called once all 6 digits are filled.
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool hasError;
  final String? errorText;
  final bool autofocus;
  final bool enabled;

  static const int length = 6;
  static const double boxHeight = 60;
  static const double _shakeDistance = 8;
  /// The active (or wrong) box's border; the others keep a plain 1 px border.
  static const double _activeWidth = 2;
  static const double _normalWidth = 1;

  @override
  State<BfCodeInput> createState() => _BfCodeInputState();
}

class _BfCodeInputState extends State<BfCodeInput> with SingleTickerProviderStateMixin {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  late final AnimationController _shake;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(vsync: this, duration: AppMotion.slow);
    _controller.addListener(_rebuild);
    _focus.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(BfCodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasError && !oldWidget.hasError) _shakeOnce();
  }

  @override
  void dispose() {
    _controller.removeListener(_rebuild);
    _focus.removeListener(_rebuild);
    if (widget.controller == null) _controller.dispose();   // only dispose what we created
    if (widget.focusNode == null) _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _shakeOnce() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!still) _shake.forward(from: 0);
  }

  void _onChanged(String value) {
    widget.onChanged?.call(value);
    if (value.length == BfCodeInput.length) widget.onCompleted(value);
  }

  @override
  Widget build(BuildContext context) {
    final code = _controller.text;
    final focused = _focus.hasFocus;
    // The box that receives the next digit (the last one when the code is full).
    final activeIndex = math.min(code.length, BfCodeInput.length - 1);

    final boxes = Row(
      children: [
        for (var i = 0; i < BfCodeInput.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _CodeBox(
              digit: i < code.length ? code[i] : '',
              active: focused && i == activeIndex,
              hasError: widget.hasError,
            ),
          ),
        ],
      ],
    );

    // Invisible field on top: it gets the taps, the keyboard and the paste menu.
    final hiddenField = TextField(
      controller: _controller,
      focusNode: _focus,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.oneTimeCode],
      autocorrect: false,
      enableSuggestions: false,
      showCursor: false,
      cursorColor: Colors.transparent,
      style: AppText.body.copyWith(color: Colors.transparent),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,                 // "Code: 123 456" → "123456"
        LengthLimitingTextInputFormatter(BfCodeInput.length),
      ],
      // Fully invisible: no border in any state (the global InputDecorationTheme must not leak
      // its rounded purple focus border onto this field — that was the bug), no fill, no counter.
      decoration: const InputDecoration(
        isCollapsed: true,
        contentPadding: EdgeInsets.zero,
        filled: false,
        counterText: '',
        hintText: null,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
      ),
      onChanged: _onChanged,
    );

    return Semantics(
      label: 'Verification code, ${BfCodeInput.length} digits',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final t = _shake.value;
              final dx = math.sin(t * math.pi * 4) * BfCodeInput._shakeDistance * (1 - t);
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: SizedBox(
              height: BfCodeInput.boxHeight,
              child: Stack(children: [
                Positioned.fill(child: ExcludeSemantics(child: boxes)),
                Positioned.fill(child: hiddenField),
              ]),
            ),
          ),
          if (widget.hasError && widget.errorText != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(widget.errorText!, style: AppText.caption.copyWith(color: AppColors.error)),
          ],
        ],
      ),
    );
  }
}

/// One box that shows one digit.
class _CodeBox extends StatelessWidget {
  const _CodeBox({
    required this.digit,
    required this.active,
    required this.hasError,
  });

  final String digit;
  final bool active;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    // Only the active (or wrong) box gets a 2 px highlight border and a soft glow; every
    // other box keeps its plain 1 px #E2D9FF border and no shadow.
    final highlighted = active || hasError;
    final border = hasError ? AppColors.error : (active ? AppColors.primary : AppColors.outline);

    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.glassField,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: border, width: highlighted ? BfCodeInput._activeWidth : BfCodeInput._normalWidth),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: (hasError ? AppColors.error : AppColors.primary).withValues(alpha: 0.18),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Text(digit, style: AppText.h2),
    );
  }
}
