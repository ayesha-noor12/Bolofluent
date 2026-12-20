import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Bottom message: the same dark as the navigation pill, lavender icon, optional Retry.
/// `success` swaps the info icon for a tick.
void showBfSnackBar(BuildContext context, String message, {VoidCallback? onRetry, bool success = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    backgroundColor: AppColors.navDark,
    behavior: SnackBarBehavior.floating,
    content: Row(children: [
      Icon(success ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded, color: AppColors.tint),
      const SizedBox(width: AppSpacing.sm),
      Expanded(child: Text(message, style: AppText.bodySm.copyWith(color: AppColors.onPrimary))),
    ]),
    duration: Duration(seconds: onRetry == null ? 4 : 8),
    action: onRetry == null
        ? null
        : SnackBarAction(label: 'Retry', textColor: AppColors.tint, onPressed: onRetry),
  ));
}
