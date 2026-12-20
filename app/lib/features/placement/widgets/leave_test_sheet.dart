import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// "Leave the placement test?" bottom sheet. Returns true when the learner wants to leave.
Future<bool> showLeaveTestSheet(BuildContext context) async {
  final leave = await showBfSheet<bool>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Leave the placement test?', style: AppText.h2, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text('Your answers so far will not be saved. You can start again from the intro.',
            style: AppText.body, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xl),
        BfPillButton(label: 'Keep going', onPressed: () => Navigator.of(context).pop(false)),
        const SizedBox(height: AppSpacing.xs),
        BfPillButton(
          label: 'Leave test',
          variant: BfPillVariant.ghost,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  return leave ?? false;
}
