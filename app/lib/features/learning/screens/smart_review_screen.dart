import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/exercises.dart';
import '../data/lesson_session.dart';
import '../data/word_bank.dart';
import '../widgets/exercise_player.dart';

/// Smart review: the words that are due today (spaced repetition), as quick exercises.
/// Results update each word's memory strength.
class SmartReviewScreen extends StatefulWidget {
  const SmartReviewScreen({super.key, this.repository});

  final WordBankRepository? repository;

  @override
  State<SmartReviewScreen> createState() => _SmartReviewScreenState();
}

class _SmartReviewScreenState extends State<SmartReviewScreen> {
  late final WordBankRepository _repository = widget.repository ?? wordBankRepository();
  late Future<List<SavedWord>> _future = _repository.words();
  LessonSession? _finished;
  List<SavedWord> _due = const [];

  void _reload() {
    final next = _repository.words();
    setState(() {
      _future = next;
    });
  }

  Future<void> _finish(LessonSession session) async {
    final results = <String, bool>{};
    for (final entry in session.firstTry.entries) {
      final step = entry.key;
      final word = switch (step) {
        ChoiceExercise() => step.prompt,
        TypeWordExercise() => step.word,
        _ => null,
      };
      if (word != null) results[word] = entry.value;
    }
    await _repository.saveReview(results);
    if (mounted) setState(() => _finished = session);
  }

  @override
  Widget build(BuildContext context) {
    final finished = _finished;
    return Scaffold(
      body: SafeArea(
        child: finished != null
            ? _Done(session: finished, count: _due.length)
            : BfFutureView<List<SavedWord>>(
                future: _future,
                onRetry: _reload,
                isEmpty: (words) => !words.any((w) => w.isDue),
                emptyTitle: 'All caught up',
                emptyMessage: 'No words need review today. Come back tomorrow!',
                emptyActionLabel: 'Back',
                onEmptyAction: () => Navigator.of(context).maybePop(),
                builder: (context, words) {
                  _due = words.where((w) => w.isDue).take(8).toList();
                  return ExercisePlayer(
                    steps: buildReview(_due),
                    onClose: () => Navigator.of(context).maybePop(),
                    onFinished: _finish,
                  );
                },
              ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.session, required this.count});

  final LessonSession session;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: Column(children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(children: [
                const BfImageMascot(mood: MascotMood.happy, size: 140, dropIn: true),
                const SizedBox(height: AppSpacing.lg),
                BfHeroTitle(
                  'Review done',
                  center: true,
                  status: '${session.firstTryCorrect} of ${session.gradedCount} on the first try',
                  subtitle: 'Words you missed will come back sooner.',
                ),
              ]),
            ),
          ),
        ),
        BfPillButton(label: 'Done', onPressed: () => Navigator.of(context).maybePop()),
      ]),
    );
  }
}
