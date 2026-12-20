import 'exercises.dart';

/// The rules of one lesson run (pure, unit-tested):
/// - steps are shown in order; a wrong answer puts that exercise once more at the end;
/// - accuracy = first-try correct answers / graded exercises (teach cards are not graded);
/// - XP = 10 per lesson + 2 per first-try correct answer.
class LessonSession {
  LessonSession(List<Exercise> steps) : _queue = [...steps], _graded = steps.where((s) => s is! TeachCard).length;

  final List<Exercise> _queue;
  final int _graded;
  final Set<Exercise> _retried = {};
  int _index = 0;
  int _firstTryCorrect = 0;

  /// First-try result of every graded step (smart review updates word strength from this).
  final Map<Exercise, bool> firstTry = {};

  Exercise get current => _queue[_index];
  int get index => _index;
  int get length => _queue.length;
  bool get isLast => _index == _queue.length - 1;

  /// 0..1 for the progress bar.
  double get progress => _queue.isEmpty ? 1 : _index / _queue.length;

  int get gradedCount => _graded;
  int get firstTryCorrect => _firstTryCorrect;
  double get accuracy => _graded == 0 ? 1 : _firstTryCorrect / _graded;
  int get xp => 10 + 2 * _firstTryCorrect;

  /// Records the result of the current step. Returns whether it was correct.
  bool answer(Object? value) {
    final step = current;
    final correct = step.check(value);
    if (step is TeachCard) return true;
    final isRetry = _retried.contains(step);
    if (!isRetry) firstTry[step] = correct;
    if (correct && !isRetry) _firstTryCorrect++;
    if (!correct && !isRetry) {
      _retried.add(step);
      _queue.add(step);                 // try once more at the end
    }
    return correct;
  }

  /// Moves on. Returns false when the lesson is finished.
  bool next() {
    if (_index >= _queue.length - 1) return false;
    _index++;
    return true;
  }
}
