import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../learning/demo_learning_repository.dart';
import 'quiz_models.dart';
import 'quiz_repository.dart';

class _DemoQuestion {
  const _DemoQuestion(this.id, this.prompt, this.options, this.answer, this.topic);
  final int id;
  final String prompt;
  final List<String> options;
  final int answer;             // stays inside this class — like on the real server
  final String topic;
}

class _DemoAttempt {
  _DemoAttempt(this.id, this.questions, this.deadline) : lastHeartbeat = DateTime.now();
  final int id;
  final List<_DemoQuestion> questions;
  final DateTime deadline;
  DateTime lastHeartbeat;
  String status = 'in_progress';
}

/// In-app copy of the Step 16 quiz rules (unlock, deadline, 45 s heartbeat, 70 % pass, weak topics).
class DemoQuizRepository implements QuizRepository {
  DemoQuizRepository(this._learning);

  final DemoLearningRepository _learning;
  static const int _passMark = 70;
  static const Duration _duration = Duration(minutes: 10);
  static const Duration _heartbeatTimeout = Duration(seconds: 45);

  // band position (level) → questions
  static const Map<int, List<_DemoQuestion>> _bank = {
    1: [
      _DemoQuestion(1, 'What does "mother" mean?',
          ['a boy with the same parents as you', 'your female parent', 'not old', 'higher than most people'],
          1, 'Family words'),
      _DemoQuestion(2, 'What does "tall" mean?',
          ['higher than most people', 'your female parent', 'nice and caring to others', 'not old'],
          0, 'Describing people'),
      _DemoQuestion(3, 'What does "kind" mean?',
          ['not old', 'the father of your mother or father', 'nice and caring to others', 'higher than most people'],
          2, 'Describing people'),
      _DemoQuestion(4, 'She ___ happy.', ['am', 'is', 'are', 'be'], 1, "Verb 'to be'"),
      _DemoQuestion(5, 'They ___ at home.', ['is', 'am', 'are', 'was'], 2, "Verb 'to be'"),
    ],
    2: [
      _DemoQuestion(6, 'What does "bread" mean?',
          ['small white grains you cook', 'a food made from flour and baked', 'the clear drink from rain', 'a fruit'],
          1, 'Food and drink'),
      _DemoQuestion(7, 'What does "rice" mean?',
          ['small white grains you cook', 'a food made from flour and baked', 'a hot drink', 'a vegetable'],
          0, 'Food and drink'),
      _DemoQuestion(8, '___ a cat in the garden.', ['There are', 'There is', 'It are', 'They is'], 1,
          'There is / there are'),
      _DemoQuestion(9, '___ two chairs in the room.', ['There is', 'It is', 'There are', 'They is'], 2,
          'There is / there are'),
    ],
  };

  int _nextId = 1;
  _DemoAttempt? _attempt;

  @override
  Future<QuizStart> start(String quizType) async {
    final current = await _learning.currentLevel();
    if (!current.quizUnlocked) throw ApiException('Finish all lessons of this level first.');
    final bank = _bank[current.bandPosition] ?? [];
    if (bank.isEmpty) throw ApiException('This quiz has no questions yet.');

    final questions = [...bank]..shuffle();                 // new order every attempt
    final attempt = _DemoAttempt(_nextId++, questions, DateTime.now().add(_duration));
    _attempt = attempt;
    return QuizStart(
      attemptId: attempt.id,
      quizType: quizType,
      cefrBand: current.cefrBand,
      levelNumber: current.levelNumber,
      deadline: attempt.deadline,
      heartbeatIntervalSec: 15,
      questions: [
        for (final q in questions)
          QuizQuestion(questionId: q.id, prompt: q.prompt, options: q.options),   // no answer!
      ],
    );
  }

  /// Same checks as the server's _ensure_active.
  _DemoAttempt _check(int attemptId) {
    final attempt = _attempt;
    if (attempt == null || attempt.id != attemptId) throw ApiException('Quiz attempt not found.');
    if (attempt.status != 'in_progress') throw ApiException('This quiz has already ended.');
    final now = DateTime.now();
    if (now.isAfter(attempt.deadline)) {
      attempt.status = 'expired';
      throw ApiException('Time is up for this quiz.');
    }
    if (now.difference(attempt.lastHeartbeat) > _heartbeatTimeout) {
      attempt.status = 'terminated';
      throw ApiException('This quiz ended because you left the app or stopped responding.');
    }
    return attempt;
  }

  AttemptStatus _status(_DemoAttempt attempt) => AttemptStatus(
        attemptId: attempt.id,
        status: attempt.status,
        secondsLeft: attempt.deadline.difference(DateTime.now()).inSeconds.clamp(0, 1 << 31),
      );

  @override
  Future<AttemptStatus> heartbeat(int attemptId) async {
    final attempt = _check(attemptId);
    attempt.lastHeartbeat = DateTime.now();
    return _status(attempt);
  }

  @override
  Future<AttemptStatus> terminate(int attemptId, String reason) async {
    final attempt = _attempt;
    if (attempt == null || attempt.id != attemptId) throw ApiException('Quiz attempt not found.');
    if (attempt.status == 'in_progress') attempt.status = 'terminated';
    return _status(attempt);
  }

  @override
  Future<QuizResult> submit(int attemptId, Map<int, int> answers) async {
    final attempt = _check(attemptId);
    var correct = 0;
    final weakTopics = <String>[];
    for (final q in attempt.questions) {
      if (answers[q.id] == q.answer) {
        correct++;
      } else if (!weakTopics.contains(q.topic)) {
        weakTopics.add(q.topic);
      }
    }
    final score = (100 * correct / attempt.questions.length).round();
    final passed = score >= _passMark;
    attempt.status = passed ? 'passed' : 'failed';

    // Promotion (same rule as the server's _promote)
    final before = await _learning.currentLevel();
    final isLastLevel = before.bandPosition >= before.levelsInBand;
    if (passed && !isLastLevel) _learning.moveToNextLevel();

    return QuizResult(
      attemptId: attempt.id,
      status: attempt.status,
      score: score,
      passMark: _passMark,
      correctCount: correct,
      total: attempt.questions.length,
      weakTopics: passed ? [] : weakTopics,
      promoted: passed && !isLastLevel,
      newLevelNumber: passed && !isLastLevel ? before.levelNumber + 1 : null,
      newCefrBand: passed && !isLastLevel ? before.cefrBand : null,
      checkpointUnlocked: passed && isLastLevel,
      courseCompleted: false,
    );
  }

  /// Tests only: the correct answers of the current attempt.
  @visibleForTesting
  Map<int, int> answerKey() => {for (final q in _attempt!.questions) q.id: q.answer};
}