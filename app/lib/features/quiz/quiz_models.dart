/// A question as the app sees it — NO answer (SRDS 3.1.3).
class QuizQuestion {
  QuizQuestion({required this.questionId, required this.prompt, required this.options});

  final int questionId;
  final String prompt;
  final List<String> options;

  /// Picture for the question (a 3D image named after the key): the word the question is
  /// about, taken from the quotes in the prompt ('What does "bread" mean?' → bread).
  /// Null for questions without a quoted word (e.g. grammar gaps).
  String? get imageKey {
    final match = RegExp(r'"([^"]+)"').firstMatch(prompt);
    if (match == null) return null;
    final key = match
        .group(1)!
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9\s_-]"), '')
        .trim()
        .replaceAll(RegExp(r'[\s-]+'), '_');
    return key.isEmpty ? null : key;
  }

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        questionId: json['question_id'] as int,
        prompt: json['prompt'] as String,
        options: (json['options'] as List).cast<String>(),
      );
}

/// POST /quiz-attempts
class QuizStart {
  QuizStart({
    required this.attemptId,
    required this.quizType,
    required this.cefrBand,
    required this.levelNumber,
    required this.deadline,
    required this.heartbeatIntervalSec,
    required this.questions,
  });

  final int attemptId;
  final String quizType;
  final String cefrBand;
  final int levelNumber;
  final DateTime deadline;
  final int heartbeatIntervalSec;
  final List<QuizQuestion> questions;

  factory QuizStart.fromJson(Map<String, dynamic> json) => QuizStart(
        attemptId: json['attempt_id'] as int,
        quizType: json['quiz_type'] as String,
        cefrBand: json['cefr_band'] as String,
        levelNumber: json['level_number'] as int,
        deadline: DateTime.parse(json['deadline'] as String),
        heartbeatIntervalSec: json['heartbeat_interval_sec'] as int,
        questions: (json['questions'] as List)
            .map((item) => QuizQuestion.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

/// /heartbeat and /terminate
class AttemptStatus {
  AttemptStatus({required this.attemptId, required this.status, required this.secondsLeft});

  final int attemptId;
  final String status;
  final int secondsLeft;

  factory AttemptStatus.fromJson(Map<String, dynamic> json) => AttemptStatus(
        attemptId: json['attempt_id'] as int,
        status: json['status'] as String,
        secondsLeft: json['seconds_left'] as int,
      );
}

/// /submit
class QuizResult {
  QuizResult({
    required this.attemptId,
    required this.status,
    required this.score,
    required this.passMark,
    required this.correctCount,
    required this.total,
    required this.weakTopics,
    required this.promoted,
    this.newLevelNumber,
    this.newCefrBand,
    required this.checkpointUnlocked,
    required this.courseCompleted,
  });

  final int attemptId;
  final String status;          // "passed" or "failed"
  final int score;
  final int passMark;
  final int correctCount;
  final int total;
  final List<String> weakTopics;
  final bool promoted;
  final int? newLevelNumber;
  final String? newCefrBand;
  final bool checkpointUnlocked;
  final bool courseCompleted;

  bool get passed => status == 'passed';

  factory QuizResult.fromJson(Map<String, dynamic> json) => QuizResult(
        attemptId: json['attempt_id'] as int,
        status: json['status'] as String,
        score: json['score'] as int,
        passMark: json['pass_mark'] as int,
        correctCount: json['correct_count'] as int,
        total: json['total'] as int,
        weakTopics: (json['weak_topics'] as List).cast<String>(),
        promoted: json['promoted'] as bool,
        newLevelNumber: json['new_level_number'] as int?,
        newCefrBand: json['new_cefr_band'] as String?,
        checkpointUnlocked: json['checkpoint_unlocked'] as bool,
        courseCompleted: json['course_completed'] as bool,
      );
}