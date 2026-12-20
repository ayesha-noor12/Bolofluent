import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text.dart';
import 'auth_kit.dart';

/// A full-width tappable checkbox row: 40 px high, a 22 px box, 13–14 px text, with an
/// optional 12 px error under it. Used for "I agree to the Terms".
class AuthCheckRow extends StatelessWidget {
  const AuthCheckRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.showError = false,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? errorText;
  final bool showError;

  static const double rowHeight = 40;
  static const double boxSize = 22;

  @override
  Widget build(BuildContext context) {
    final boxBorder = showError ? AppColors.error : (value ? AppColors.primary : AuthColors.placeholder);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          checked: value,
          label: label,
          excludeSemantics: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AuthSizes.radius),
              onTap: onChanged == null ? null : () => onChanged!(!value),
              child: AnimatedContainer(
                duration: AppMotion.fast,
                height: rowHeight,
                padding: const EdgeInsets.fromLTRB(2, 0, 10, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AuthSizes.radius),
                  border: Border.all(color: showError ? AppColors.error : Colors.transparent, width: 1.5),
                ),
                child: Row(children: [
                  AnimatedContainer(
                    duration: AppMotion.fast,
                    width: boxSize,
                    height: boxSize,
                    decoration: BoxDecoration(
                      color: value ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: boxBorder, width: 1.5),
                    ),
                    child: value ? const Icon(Icons.check_rounded, size: 16, color: AppColors.onPrimary) : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(label, style: AppText.bodySm.copyWith(fontSize: 14, color: AuthColors.title)),
                  ),
                ]),
              ),
            ),
          ),
        ),
        if (showError && errorText != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(errorText!, style: AppText.caption.copyWith(fontSize: 12, color: AppColors.error)),
          ),
      ],
    );
  }
}

/// "I agree to the Terms and Privacy Policy". Create account stays disabled until it is ticked.
class TermsConfirmRow extends StatelessWidget {
  const TermsConfirmRow({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  static const String label = 'I agree to the Terms of Use and Privacy Policy';

  @override
  Widget build(BuildContext context) => AuthCheckRow(label: label, value: value, onChanged: onChanged);
}
