import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/word_bank.dart';
import 'smart_review_screen.dart';
import 'word_detail_screen.dart';

enum _Filter { all, due, mastered }

/// My words: every word met in lessons, searchable, with its memory strength and a review shortcut.
class MyWordsScreen extends StatefulWidget {
  const MyWordsScreen({super.key, this.repository});

  final WordBankRepository? repository;

  @override
  State<MyWordsScreen> createState() => _MyWordsScreenState();
}

class _MyWordsScreenState extends State<MyWordsScreen> {
  late final WordBankRepository _repository = widget.repository ?? wordBankRepository();
  late Future<List<SavedWord>> _future = _repository.words();
  _Filter _filter = _Filter.all;
  String _query = '';

  void _reload() {
    final next = _repository.words();
    setState(() {
      _future = next;
    });
  }

  List<SavedWord> _visible(List<SavedWord> words) => words.where((w) {
        final matches = _query.isEmpty || w.word.contains(_query) || w.meaning.contains(_query);
        return matches &&
            switch (_filter) {
              _Filter.all => true,
              _Filter.due => w.isDue,
              _Filter.mastered => w.strength >= 5,
            };
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'My words'),
      body: BfFutureView<List<SavedWord>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (words) => words.isEmpty,
        emptyTitle: 'No words yet',
        emptyMessage: 'Words from your lessons will collect here.',
        builder: (context, words) {
          final due = words.where((w) => w.isDue).length;
          final list = _visible(words);
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
            children: [
              BfHeroTitle(
                '${words.length} words',
                status: due == 0 ? 'Nothing to review right now' : '$due ready for review',
              ),
              if (due > 0) ...[
                const SizedBox(height: AppSpacing.lg),
                BfHighlightCard(
                  overline: 'Smart review',
                  title: 'Review',
                  subtitle: 'Words fade if you do not use them. A short review keeps them.',
                  actionTooltip: 'Start review',
                  onTap: () async {
                    await BfRoutes.pushFullScreen<void>(context, SmartReviewScreen(repository: _repository));
                    _reload();
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              BfTextField(
                label: 'Search',
                hint: 'Find a word or meaning',
                prefixIcon: Icons.search_rounded,
                onChanged: (text) => setState(() => _query = text.trim().toLowerCase()),
              ),
              const SizedBox(height: AppSpacing.sm),
              BfSegmented<_Filter>(
                options: _Filter.values,
                selected: _filter,
                onChanged: (f) => setState(() => _filter = f),
                labelOf: (f) => switch (f) { _Filter.all => 'All', _Filter.due => 'To review', _Filter.mastered => 'Mastered' },
              ),
              const SizedBox(height: AppSpacing.md),
              if (list.isEmpty)
                const BfToneBanner(tone: BfTone.info, title: 'No words match'),
              for (final (i, w) in list.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: BfEntrance(
                    index: i,
                    child: BfCard(
                      padding: EdgeInsets.zero,
                      child: BfListTile(
                        title: w.word,
                        subtitle: w.meaning,
                        trailing: StrengthDots(strength: w.strength),
                        onTap: () => BfRoutes.push(context, WordDetailScreen(word: w)),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Five small drops: how well a word is remembered.
class StrengthDots extends StatelessWidget {
  const StrengthDots({super.key, required this.strength});

  final int strength;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memory strength $strength of 5',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 5; i++)
          Icon(i < strength ? Icons.water_drop_rounded : Icons.water_drop_outlined,
              size: 14, color: i < strength ? AppColors.primary : AppColors.tint),
      ]),
    );
  }
}
