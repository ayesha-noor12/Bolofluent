import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/exercises.dart';
import 'choice_tile.dart';

/// Type-the-word and dictation: a prompt (meaning, or a listen button) and one text field.
class TypingView extends StatefulWidget {
  const TypingView({super.key, required this.exercise, required this.onChanged, required this.checked});

  final Exercise exercise;            // TypeWordExercise or DictationExercise
  final ValueChanged<Object?> onChanged;
  final bool checked;

  @override
  State<TypingView> createState() => _TypingViewState();
}

class _TypingViewState extends State<TypingView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final isDictation = e is DictationExercise;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (e is DictationExercise) ...[
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          BfAudioButton(text: e.sentence, size: 88, filled: true),
          const SizedBox(width: AppSpacing.md),
          BfAudioButton(text: e.sentence, size: 56, slow: true),
        ]),
      ] else if (e is TypeWordExercise) ...[
        Text('MEANING', textAlign: TextAlign.center, style: AppText.overline),
        const SizedBox(height: AppSpacing.xs),
        PromptText(e.meaning),
      ],
      const SizedBox(height: AppSpacing.xl),
      BfTextField(
        label: isDictation ? 'What you heard' : 'The word',
        controller: _controller,
        enabled: !widget.checked,
        hint: isDictation ? 'Type the sentence' : 'Type here',
        maxLines: isDictation ? 3 : 1,
        textInputAction: TextInputAction.done,
        onChanged: (text) => widget.onChanged(text.trim().isEmpty ? null : text),
      ),
    ]);
  }
}
