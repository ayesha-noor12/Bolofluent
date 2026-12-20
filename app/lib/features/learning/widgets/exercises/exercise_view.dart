import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/exercises.dart';
import 'choice_tile.dart';
import 'choice_view.dart';
import 'match_pairs_view.dart';
import 'typing_view.dart';
import 'word_order_view.dart';

/// Shows any exercise: instruction on top, then the right view for its template.
class ExerciseView extends StatelessWidget {
  const ExerciseView({super.key, required this.exercise, required this.onChanged, required this.checked});

  final Exercise exercise;
  final ValueChanged<Object?> onChanged;
  final bool checked;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final body = switch (e) {
      TeachCard() => _TeachView(card: e),
      ChoiceExercise() => ChoiceView(exercise: e, onChanged: onChanged, checked: checked),
      TypeWordExercise() || DictationExercise() => TypingView(exercise: e, onChanged: onChanged, checked: checked),
      MatchPairsExercise() => MatchPairsView(exercise: e, onChanged: onChanged, checked: checked),
      WordOrderExercise() => WordOrderView(exercise: e, onChanged: onChanged, checked: checked),
      TrueFalseExercise() => _TrueFalseView(exercise: e, onChanged: onChanged, checked: checked),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: BfStatusPill(e.instruction)),
      const SizedBox(height: AppSpacing.lg),
      body,
    ]);
  }
}

/// Teaching card: the word (or rule), meaning, example, listen buttons.
class _TeachView extends StatelessWidget {
  const _TeachView({required this.card});

  final TeachCard card;

  @override
  Widget build(BuildContext context) {
    return BfCard(
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(card.title, style: AppText.h1)),
          if (card.audio != null) BfAudioButton(text: card.audio!, size: 52, filled: true),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Text(card.body, style: AppText.bodyLg),
        if (card.example != null && card.example!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: AppColors.tintSoft, borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.format_quote_rounded, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(card.example!, style: AppText.body.copyWith(fontStyle: FontStyle.italic))),
              BfAudioButton(text: card.example!, size: 36),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _TrueFalseView extends StatefulWidget {
  const _TrueFalseView({required this.exercise, required this.onChanged, required this.checked});

  final TrueFalseExercise exercise;
  final ValueChanged<Object?> onChanged;
  final bool checked;

  @override
  State<_TrueFalseView> createState() => _TrueFalseViewState();
}

class _TrueFalseViewState extends State<_TrueFalseView> {
  bool? _picked;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PromptText(widget.exercise.statement),
      const SizedBox(height: AppSpacing.xl),
      BfOptionGrid(children: [
        for (final value in const [true, false])
          BfOptionPill(
            label: value ? 'True' : 'False',
            leading: Icon(value ? Icons.check_rounded : Icons.close_rounded, size: 20),
            state: optionState(
                checked: widget.checked, picked: _picked == value, correct: value == widget.exercise.isTrue),
            onTap: widget.checked
                ? null
                : () {
                    setState(() => _picked = value);
                    widget.onChanged(value);
                  },
          ),
      ]),
    ]);
  }
}
