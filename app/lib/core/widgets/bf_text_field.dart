import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Text field with the label ABOVE it: a white 60 px pill with a thin lavender outline,
/// purple border on focus, rose border + message on error, eye toggle for passwords.
/// Multi-line fields keep the white fill but use a rounded card shape instead of a pill.
class BfTextField extends StatefulWidget {
  const BfTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hint,
    this.helperText,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.isPassword = false,
    this.autofillHints,
    this.inputFormatters,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.none,
    this.prefixIcon,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;          // screens use it to know when a field is focused (mascot)
  final String? hint;
  final String? helperText;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool isPassword;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int? maxLines;
  final int? minLines;
  final bool enabled;
  final TextCapitalization textCapitalization;
  final IconData? prefixIcon;

  static const double _focusWidth = 1.5;

  @override
  State<BfTextField> createState() => _BfTextFieldState();
}

class _BfTextFieldState extends State<BfTextField> {
  bool _hidden = true;

  bool get _multiline => !widget.isPassword && (widget.maxLines == null || widget.maxLines! > 1);

  OutlineInputBorder _border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(_multiline ? AppRadius.lg : AppRadius.pill),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xs),
          child: Text(widget.label, style: AppText.labelSm),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onSubmitted,
          onChanged: widget.onChanged,
          obscureText: widget.isPassword && _hidden,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          maxLength: widget.maxLength,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          minLines: widget.isPassword ? null : widget.minLines,
          enabled: widget.enabled,
          textCapitalization: widget.textCapitalization,
          cursorColor: AppColors.primary,
          style: AppText.bodyLg,
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: widget.helperText,
            counterText: '',
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: _multiline ? AppSpacing.md : 18),
            border: _border(AppColors.outline),
            enabledBorder: _border(AppColors.outline),
            disabledBorder: _border(AppColors.divider),
            focusedBorder: _border(AppColors.primary, BfTextField._focusWidth),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error, BfTextField._focusWidth),
            prefixIcon: widget.prefixIcon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.xs),
                    child: Icon(widget.prefixIcon, color: AppColors.inkMuted),
                  ),
            suffixIcon: widget.isPassword
                ? Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      color: AppColors.inkMuted,
                      icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _hidden = !_hidden),
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
