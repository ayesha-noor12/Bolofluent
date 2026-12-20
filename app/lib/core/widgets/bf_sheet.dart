import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_bits.dart';
import 'bf_pill_button.dart';

/// Bottom sheet with the app's look: white, radius 32 on top, drag handle, safe bottom padding.
Future<T?> showBfSheet<T>(BuildContext context, {required WidgetBuilder builder, bool scrollable = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: scrollable,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl))),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen,
            AppSpacing.xl + MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: builder(sheetContext),
      ),
    ),
  );
}

/// Asks "are you sure?" and returns true when confirmed. [danger] makes the confirm button rose.
Future<bool> showBfConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool danger = false,
  IconData? icon,
}) async {
  final result = await showBfSheet<bool>(
    context,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (icon != null) ...[
          Center(
            child: BfIconBubble(
              icon,
              size: 64,
              color: danger ? AppColors.errorBg : AppColors.tintSoft,
              iconColor: danger ? AppColors.error : AppColors.ink,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(title, style: AppText.h2, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text(message, style: AppText.body, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xl),
        BfPillButton(
          label: confirmLabel,
          variant: danger ? BfPillVariant.danger : BfPillVariant.primary,
          onPressed: () => Navigator.of(sheetContext).pop(true),
        ),
        const SizedBox(height: AppSpacing.xs),
        BfPillButton(
          label: cancelLabel,
          variant: BfPillVariant.ghost,
          onPressed: () => Navigator.of(sheetContext).pop(false),
        ),
      ],
    ),
  );
  return result ?? false;
}
