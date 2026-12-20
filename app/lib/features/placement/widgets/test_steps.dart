import 'package:flutter/material.dart';

import '../../../core/speaker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/placement_models.dart';
import '../data/placement_scoring.dart';
import 'record_panel.dart';

/// Picture key for a question: the answer word ("green" → green.png). The placement data has no
/// picture field, so it is derived here; long answers get the friendly drawn fallback.
String placementImageKey(ChoiceQuestion question) =>
    BfIllustration.keyFor(question.options[question.correctIndex]);

/// A multiple-choice question in the MCQ layout: big question, big 3D picture with a soft glow,
/// options in a 2 × 2 grid of pills. Calm on purpose: no right/wrong colours during the test.
class ChoiceStep extends StatelessWidget {
  const ChoiceStep({
    super.key,
    required this.question,
    required this.selected,
    required this.onSelect,
  });

  final ChoiceQuestion question;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final long = question.options.any((o) => o.length > 22);
    return LayoutBuilder(builder: (context, box) {
      final image = (box.maxWidth * 0.6).clamp(120.0, 240.0);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Choose the correct answer', textAlign: TextAlign.center, style: AppText.h1),
        const SizedBox(height: AppSpacing.lg),
        Center(child: BfIllustration.object(placementImageKey(question), size: image)),
        const SizedBox(height: AppSpacing.lg),
        Text(question.prompt, textAlign: TextAlign.center, style: AppText.bodyLg),
        const SizedBox(height: AppSpacing.xl),
        BfOptionGrid(forceColumn: long, children: [
          for (var i = 0; i < question.options.length; i++)
            BfOptionPill(
              label: question.options[i],
              state: selected == i ? BfOptionState.selected : BfOptionState.idle,
              alignStart: long,
              onTap: () => onSelect(i),
            ),
        ]),
      ]);
    });
  }
}

/// The writing task: prompt, a multiline field and a live word counter.
class WritingStep extends StatelessWidget {
  const WritingStep({super.key, required this.prompt, required this.controller});

  final WritingPrompt prompt;
  final TextEditingController controller;

  static const int _lines = 8;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      BfCard(
        color: AppColors.tintSoft,
        child: Text(prompt.prompt, style: AppText.bodyLg),
      ),
      const SizedBox(height: AppSpacing.lg),
      BfTextField(
        label: 'Your text',
        controller: controller,
        hint: 'Start writing here…',
        maxLines: _lines,
        minLines: 6,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
      ),
      const SizedBox(height: AppSpacing.xs),
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final words = PlacementScoring.countWords(controller.text);
          final enough = words >= prompt.minWords;
          return Text(
            '$words words · at least ${prompt.minWords}',
            textAlign: TextAlign.right,
            style: AppText.caption.copyWith(color: enough ? AppColors.success : AppColors.inkMuted),
          );
        },
      ),
    ]);
  }
}

/// A sentence to read aloud: listen (text-to-speech), then record.
class SpeakingStep extends StatelessWidget {
  const SpeakingStep({
    super.key,
    required this.sentence,
    required this.recordState,
    required this.waveform,
    required this.onRecordTap,
  });

  final SpeakingSentence sentence;
  final RecordState recordState;
  final List<double> waveform;
  final VoidCallback onRecordTap;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const BfHeroTitle('Read this sentence aloud', center: true),
      const SizedBox(height: AppSpacing.xl),
      BfCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(sentence.text, style: AppText.h2),
          const SizedBox(height: AppSpacing.md),
          BfPillButton(
            label: 'Listen',
            icon: Icons.volume_up_outlined,
            variant: BfPillVariant.outline,
            expand: false,
            onPressed: () => Speaker.instance.speak(sentence.text),
          ),
        ]),
      ),
      const SizedBox(height: AppSpacing.xxl),
      RecordPanel(state: recordState, waveform: waveform, onTap: onRecordTap),
    ]);
  }
}
