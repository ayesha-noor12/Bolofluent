import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/widgets.dart';

/// Big, centred question text used by most exercises (a word, a meaning or a sentence).
class PromptText extends StatelessWidget {
  const PromptText(this.text, {super.key, this.audio});

  final String text;
  final String? audio;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(text, textAlign: TextAlign.center, style: AppText.h1.copyWith(height: 1.2)),
      if (audio != null) ...[
        const SizedBox(height: AppSpacing.sm),
        BfAudioButton(text: audio!),
      ],
    ]);
  }
}

/// Maps "checked" exercise state to an option pill state: right answer green, the learner's
/// wrong pick rose, everything else calm.
BfOptionState optionState({required bool checked, required bool picked, required bool correct}) {
  if (!checked) return picked ? BfOptionState.selected : BfOptionState.idle;
  if (correct) return BfOptionState.correct;
  return picked ? BfOptionState.wrong : BfOptionState.idle;
}
