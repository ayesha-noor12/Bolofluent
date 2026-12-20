import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/word_bank.dart';
import 'my_words_screen.dart';

/// One word: pronunciation, meaning, example (all with listen buttons) and when it is reviewed next.
class WordDetailScreen extends StatelessWidget {
  const WordDetailScreen({super.key, required this.word});

  final SavedWord word;

  @override
  Widget build(BuildContext context) {
    final due = word.isDue ? 'Ready to review now' : 'Next review in ${word.dueInDays} day${word.dueInDays == 1 ? '' : 's'}';
    return Scaffold(
      appBar: bfAppBar(context, title: word.topic),
      body: ListView(padding: const EdgeInsets.all(AppSpacing.screen), children: [
        Center(child: BfIllustration.object(BfIllustration.keyFor(word.word), size: 180)),
        const SizedBox(height: AppSpacing.lg),
        BfCard(
          radius: AppRadius.xl,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              BfLevelBadge(word.band),
              const Spacer(),
              StrengthDots(strength: word.strength),
            ]),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(child: Text(word.word, style: AppText.hero)),
              BfAudioButton(text: word.word, size: 56, filled: true),
              const SizedBox(width: AppSpacing.xs),
              BfAudioButton(text: word.word, size: 44, slow: true),
            ]),
            if (word.phonetic != null)
              Text(word.phonetic!, style: AppText.bodyLg.copyWith(color: AppColors.accent)),
            const SizedBox(height: AppSpacing.md),
            Text(word.meaning, style: AppText.bodyLg),
          ]),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(color: AppColors.tintSoft, borderRadius: BorderRadius.circular(AppRadius.lg)),
          child: Row(children: [
            const Icon(Icons.format_quote_rounded, color: AppColors.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(word.example, style: AppText.bodyLg.copyWith(fontStyle: FontStyle.italic))),
            BfAudioButton(text: word.example),
          ]),
        ),
        const SizedBox(height: AppSpacing.md),
        BfCard(
          padding: EdgeInsets.zero,
          child: BfListTile(icon: Icons.event_repeat_rounded, title: due, subtitle: 'Spaced review keeps it in your memory'),
        ),
      ]),
    );
  }
}
