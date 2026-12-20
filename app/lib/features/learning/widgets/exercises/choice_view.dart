import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/exercises.dart';
import 'choice_tile.dart';

/// Meaning / word / listen / fill-the-gap / correct-sentence: pick one option.
/// MCQ layout: big centred question, a large 3D picture with a soft glow (when the exercise has
/// a picture), then the options as a 2 × 2 grid of pills.
class ChoiceView extends StatefulWidget {
  const ChoiceView({super.key, required this.exercise, required this.onChanged, required this.checked});

  final ChoiceExercise exercise;
  final ValueChanged<Object?> onChanged;
  final bool checked;          // true after "Check": show right/wrong, no more changes

  @override
  State<ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends State<ChoiceView> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final long = e.options.any((o) => o.length > 22);
    final image = e.imageKey;
    return LayoutBuilder(builder: (context, box) {
      final imageSize = (box.maxWidth * 0.6).clamp(120.0, 240.0);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (e.style == ChoiceStyle.listen)
          Center(child: BfAudioButton(text: e.audio ?? '', size: 96, filled: true))
        else if (e.prompt.isNotEmpty)
          PromptText(e.prompt, audio: e.style == ChoiceStyle.meaning ? e.prompt : null),
        if (image != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Center(child: BfIllustration.object(image, size: imageSize)),
        ],
        const SizedBox(height: AppSpacing.xl),
        BfOptionGrid(forceColumn: long, children: [
          for (var i = 0; i < e.options.length; i++)
            BfOptionPill(
              label: e.options[i],
              alignStart: long,
              state: optionState(checked: widget.checked, picked: _picked == i, correct: i == e.answerIndex),
              onTap: widget.checked
                  ? null
                  : () {
                      setState(() => _picked = i);
                      widget.onChanged(i);
                    },
            ),
        ]),
      ]);
    });
  }
}
