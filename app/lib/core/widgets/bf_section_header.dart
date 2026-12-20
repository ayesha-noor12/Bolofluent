import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Section header: optional small overline, a 24 px title, optional "See all" text button.
class BfSectionHeader extends StatelessWidget {
  const BfSectionHeader({
    super.key,
    required this.title,
    this.overline,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? overline;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (overline != null) ...[
                Text(overline!.toUpperCase(), style: AppText.overline),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Semantics(header: true, child: Text(title, style: AppText.h2)),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
        if (actionLabel != null && onAction == null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
            child: Text(actionLabel!, style: AppText.labelSm),
          ),
      ],
    );
  }
}
