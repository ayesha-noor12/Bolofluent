import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../quiz/quiz_models.dart';
import '../quiz/quiz_result_screen.dart';
import '../quiz/quiz_screen.dart';
import 'learning_models.dart';
import 'learning_repository.dart';
import 'lesson_screen.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key, this.repository});

  /// Tests can pass their own repository; the app uses learningRepository().
  final LearningRepository? repository;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  late final LearningRepository _repository =
      widget.repository ?? learningRepository();

  /// Loaded once per screen. To refresh, we rebuild the whole screen (_reload).
  late final Future<(CurrentLevel, LearningPath)> _future = _load();

  Future<(CurrentLevel, LearningPath)> _load() async {
    final current = await _repository.currentLevel();
    final path = await _repository.path();
    return (current, path); // a Dart "record": two values together
  }

  /// Replace this screen with a fresh copy, so it reads the latest progress
  /// (same effect as leaving Learn and opening it again, but with no animation).
  void _reload() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            LearnScreen(repository: widget.repository),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  /// Lesson: open it, wait until the learner comes back, then refresh.
  Future<void> _openLesson(LessonSummary lesson) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            LessonScreen(lessonId: lesson.lessonId, repository: _repository),
      ),
    );
    if (mounted) _reload();
  }

  /// Quiz → (returns result) → Result screen → back here → refresh.
  Future<void> _startQuiz() async {
    final result = await Navigator.of(
      context,
    ).push<QuizResult>(MaterialPageRoute(builder: (_) => const QuizScreen()));
    if (!mounted) return;
    if (result != null) {
      // null = quiz ended early or the learner left
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => QuizResultScreen(result: result)),
      );
      if (!mounted) return;
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: FutureBuilder<(CurrentLevel, LearningPath)>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is ApiException
                        ? error.message
                        : 'Something went wrong.',
                  ),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          final (current, path) = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(), // pull down to refresh
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _levelHeader(context, current),
                const SizedBox(height: 16),
                Text(
                  'Your path',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ...path.levels.map(_pathTile),
                const SizedBox(height: 16),
                Text('Lessons', style: Theme.of(context).textTheme.titleMedium),
                if (current.lessons.isEmpty)
                  const Text('No lessons in this level yet.'),
                ...current.lessons.map(_lessonTile),
                const SizedBox(height: 16),
                _quizButton(current),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _levelHeader(BuildContext context, CurrentLevel current) {
    final progress = current.totalCount == 0
        ? 0.0
        : current.completedCount / current.totalCount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Level ${current.levelNumber}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                Chip(label: Text(current.cefrBand)),
              ],
            ),
            Text(current.levelTitle),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 4),
            Text(
              '${current.completedCount} of ${current.totalCount} lessons done',
            ),
          ],
        ),
      ),
    );
  }

  Widget _pathTile(PathLevel level) {
    final icon = switch (level.status) {
      'done' => const Icon(Icons.check_circle, color: Colors.green),
      'current' => const Icon(Icons.play_circle),
      _ => const Icon(Icons.lock_outline),
    };
    return ListTile(
      dense: true,
      leading: icon,
      title: Text('Level ${level.levelNumber} · ${level.title}'),
      trailing: level.status == 'current' ? const Text('Now') : null,
      enabled: level.status != 'locked',
    );
  }

  Widget _lessonTile(LessonSummary lesson) {
    return ListTile(
      leading: Icon(lesson.isGrammar ? Icons.rule : Icons.menu_book),
      title: Text(lesson.title),
      subtitle: Text(lesson.isGrammar ? 'Grammar' : 'Vocabulary'),
      trailing: lesson.completed
          ? const Icon(Icons.check_circle, color: Colors.green)
          : const Icon(Icons.chevron_right),
      onTap: () => _openLesson(lesson),
    );
  }

  Widget _quizButton(CurrentLevel current) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: current.quizUnlocked ? _startQuiz : null,
          icon: Icon(current.quizUnlocked ? Icons.quiz : Icons.lock),
          label: Text(
            current.quizUnlocked
                ? 'Start level quiz'
                : 'Finish all lessons to unlock the quiz',
          ),
        ),
        if (current.checkpointNext)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '🏁 After this quiz: checkpoint test for ${current.cefrBand}',
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
