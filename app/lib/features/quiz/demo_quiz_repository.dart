import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../core/constants/skills.dart';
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
  static const int quizXp = 50;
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
      _DemoQuestion(10, 'What does "cook" mean?',
          ['to make food hot and ready to eat', 'a small bowl for drinks', 'to stop sleeping', 'a place to buy food'],
          0, 'In the kitchen'),
    ],
    3: [
      _DemoQuestion(11, 'What does "breakfast" mean?',
          ['the last meal of the day', 'the first meal of the day', 'a drink', 'the job you do'],
          1, 'My day'),
      _DemoQuestion(12, '___ she work here?', ['Do', 'Does', 'Is', 'Are'], 1, 'Present simple'),
      _DemoQuestion(13, '___ you like tea?', ['Does', 'Is', 'Do', 'Am'], 2, 'Present simple'),
      _DemoQuestion(14, 'What does "late" mean?',
          ['after the usual time', 'very early', 'the end of the day', 'not old'],
          0, 'Telling the time'),
      _DemoQuestion(15, 'We watch TV in the ___.', ['breakfast', 'evening', 'station', 'cup'], 1, 'Telling the time'),
    ],
    4: [
      _DemoQuestion(16, 'What does "market" mean?',
          ['a place where trains stop', 'a place where doctors work', 'a place where people buy and sell food', 'a park'],
          2, 'Around town'),
      _DemoQuestion(17, 'I am ___ the station.', ['in', 'at', 'on', 'an'], 1, 'In, on, at'),
      _DemoQuestion(18, 'The book is ___ the table.', ['on', 'in', 'at', 'a'], 0, 'In, on, at'),
      _DemoQuestion(19, 'She is ___ engineer.', ['a', 'the', 'an', 'at'], 2, 'A or an'),
      _DemoQuestion(20, 'I have ___ car.', ['an', 'a', 'on', 'in'], 1, 'A or an'),
    ],
    5: [
      _DemoQuestion(21, 'What does "relax" mean?',
          ['to rest and feel calm', 'to move through water', 'to make a picture', 'to go to work'],
          0, 'Weekend plans'),
      _DemoQuestion(22, 'They ___ happy.', ['was', 'were', 'is', 'am'], 1, 'Was and were'),
      _DemoQuestion(23, 'I ___ at home yesterday.', ['were', 'are', 'was', 'be'], 2, 'Was and were'),
      _DemoQuestion(24, 'What does "swim" mean?',
          ['to look at words', 'to move through water', 'to rest', 'to cook food'],
          1, 'Hobbies'),
      _DemoQuestion(25, 'We ___ my grandmother on Sunday.', ['visit', 'paint', 'late', 'weekend'], 0, 'Weekend plans'),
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

    // Shared demo state: XP, streak and activity (Home and Progress read it).
    if (passed) _learning.store.quizzesPassed++;
    _learning.store.record(
      title: 'Level quiz: ${before.levelTitle}',
      detail: '$score% · ${passed ? 'passed' : 'try again'}',
      skill: Skill.grammar,
      xp: passed ? quizXp : 5,
      minutes: 6,
    );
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