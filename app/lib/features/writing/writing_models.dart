/// One mistake in the learner's text (from the backend's "issues" list).
class WritingIssue {
  WritingIssue({
    required this.offset,
    required this.length,
    required this.category,
    required this.severity,
    required this.message,
    this.suggestion,
  });

  final int offset;            // where the mistake starts in the text
  final int length;            // how many characters
  final String category;       // spelling, grammar, punctuation...
  final String severity;       // "error" or "warning" (SRDS Table 5.3)
  final String message;
  final String? suggestion;    // "?" = may be null (no fix offered)

  bool get isError => severity == 'error';

  factory WritingIssue.fromJson(Map<String, dynamic> json) => WritingIssue(
        offset: json['offset'] as int,
        length: json['length'] as int,
        category: json['category'] as String,
        severity: json['severity'] as String,
        message: json['message'] as String,
        suggestion: json['suggestion'] as String?,
      );
}

/// The full feedback for one piece of writing.
class WritingResult {
  WritingResult({
    required this.wordCount,
    required this.score,
    required this.estimatedLevel,
    required this.levelConfidence,
    required this.levelSource,
    required this.errorCount,
    required this.warningCount,
    required this.correctedText,
    required this.issues,
  });

  final int wordCount;
  final int score;
  final String estimatedLevel;
  final double levelConfidence;
  final String levelSource;
  final int errorCount;
  final int warningCount;
  final String correctedText;
  final List<WritingIssue> issues;

  factory WritingResult.fromJson(Map<String, dynamic> json) => WritingResult(
        wordCount: json['word_count'] as int,
        score: json['score'] as int,
        estimatedLevel: json['estimated_level'] as String,
        levelConfidence: (json['level_confidence'] as num).toDouble(),
        levelSource: json['level_source'] as String,
        errorCount: json['error_count'] as int,
        warningCount: json['warning_count'] as int,
        correctedText: json['corrected_text'] as String,
        issues: (json['issues'] as List)
            .map((item) => WritingIssue.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

/// GET /writing/topics/random  (backend TopicOut)
class WritingTopic {
  WritingTopic({required this.topicId, required this.level, required this.prompt});

  final int topicId;
  final String level;          // A1..C1
  final String prompt;

  factory WritingTopic.fromJson(Map<String, dynamic> json) => WritingTopic(
        topicId: json['topic_id'] as int,
        level: json['level'] as String,
        prompt: json['prompt'] as String,
      );
}

/// One row of GET /writing/submissions  (backend SubmissionSummary)
class SubmissionSummary {
  SubmissionSummary({
    required this.submissionId,
    required this.topic,
    required this.score,
    required this.estimatedLevel,
    required this.errorCount,
    required this.warningCount,
    required this.createdAt,
  });

  final int submissionId;
  final String topic;
  final int score;
  final String estimatedLevel;
  final int errorCount;
  final int warningCount;
  final DateTime createdAt;

  factory SubmissionSummary.fromJson(Map<String, dynamic> json) => SubmissionSummary(
        submissionId: json['submission_id'] as int,
        topic: json['topic'] as String,
        score: json['score'] as int,
        estimatedLevel: json['estimated_level'] as String,
        errorCount: json['error_count'] as int,
        warningCount: json['warning_count'] as int,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}

/// GET /writing/submissions/{id}  (backend SubmissionOut = feedback + topic + text)
class SubmissionDetail {
  SubmissionDetail({
    required this.submissionId,
    required this.topic,
    required this.text,
    required this.createdAt,
    required this.result,
  });

  final int submissionId;
  final String topic;
  final String text;
  final DateTime createdAt;
  final WritingResult result;

  factory SubmissionDetail.fromJson(Map<String, dynamic> json) => SubmissionDetail(
        submissionId: json['submission_id'] as int,
        topic: json['topic'] as String,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
        result: WritingResult.fromJson(json),     // same fields as a fresh check
      );
}