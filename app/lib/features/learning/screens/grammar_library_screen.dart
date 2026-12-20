import 'package:flutter/material.dart';

import '../../../core/constants/cefr.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/word_bank.dart';

/// Grammar library: every grammar point by band; tap one for the rule, examples and a common mistake.
class GrammarLibraryScreen extends StatefulWidget {
  const GrammarLibraryScreen({super.key, this.repository});

  final WordBankRepository? repository;

  @override
  State<GrammarLibraryScreen> createState() => _GrammarLibraryScreenState();
}

class _GrammarLibraryScreenState extends State<GrammarLibraryScreen> {
  late final WordBankRepository _repository = widget.repository ?? wordBankRepository();
  late Future<List<GrammarTopic>> _future = _repository.grammar();

  void _reload() {
    final next = _repository.grammar();
    setState(() {
      _future = next;
    });
  }

  void _open(GrammarTopic topic) {
    showBfSheet<void>(context, builder: (_) => _TopicSheet(topic: topic));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Learn'),
      body: BfFutureView<List<GrammarTopic>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (topics) => topics.isEmpty,
        emptyTitle: 'No grammar yet',
        builder: (context, topics) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
          children: [
            BfHeroTitle('Grammar library', subtitle: '${topics.length} topics, from A1 to C1'),
            for (final band in cefrBands)
              if (topics.any((t) => t.band == band)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
                  child: Row(children: [
                    BfLevelBadge(band),
                    const SizedBox(width: AppSpacing.xs),
                    Text('${topics.where((t) => t.band == band).length} topics',
                        style: AppText.caption.copyWith(color: AppColors.inkMuted)),
                  ]),
                ),
                for (final topic in topics.where((t) => t.band == band))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: BfCard(
                      padding: EdgeInsets.zero,
                      child: BfListTile(
                        icon: Icons.rule_rounded,
                        title: topic.title,
                        subtitle: topic.summary,
                        onTap: () => _open(topic),
                      ),
                    ),
                  ),
              ],
          ],
        ),
      ),
    );
  }
}

class _TopicSheet extends StatelessWidget {
  const _TopicSheet({required this.topic});

  final GrammarTopic topic;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [BfLevelBadge(topic.band), const SizedBox(width: AppSpacing.xs), Expanded(child: Text(topic.title, style: AppText.h2))]),
        const SizedBox(height: AppSpacing.md),
        Text(topic.rule, style: AppText.bodyLg),
        const SizedBox(height: AppSpacing.md),
        Text('EXAMPLES', style: AppText.overline.copyWith(color: AppColors.inkMuted)),
        const SizedBox(height: AppSpacing.xs),
        for (final example in topic.examples)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(children: [
              Expanded(child: Text(example, style: AppText.body)),
              BfAudioButton(text: example, size: 36),
            ]),
          ),
        const SizedBox(height: AppSpacing.md),
        BfToneBanner(tone: BfTone.wrong, title: 'Common mistake', message: topic.mistake),
        const SizedBox(height: AppSpacing.xs),
        BfToneBanner(tone: BfTone.correct, title: 'Say it like this', message: topic.fix),
      ]),
    );
  }
}
