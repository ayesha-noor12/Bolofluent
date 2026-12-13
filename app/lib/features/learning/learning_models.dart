class LessonSummary {
  LessonSummary({
    required this.lessonId,
    required this.title,
    required this.lessonType,
    required this.position,
    required this.completed,
  });

  final int lessonId;
  final String title;
  final String lessonType;     // "vocabulary" or "grammar"
  final int position;
  final bool completed;

  bool get isGrammar => lessonType == 'grammar';

  factory LessonSummary.fromJson(Map<String, dynamic> json) => LessonSummary(
        lessonId: json['lesson_id'] as int,
        title: json['title'] as String,
        lessonType: json['lesson_type'] as String,
        position: json['position'] as int,
        completed: json['completed'] as bool,
      );
}

class LevelProgress {
  LevelProgress({required this.completedCount, required this.totalCount, required this.quizUnlocked});

  final int completedCount;
  final int totalCount;
  final bool quizUnlocked;

  factory LevelProgress.fromJson(Map<String, dynamic> json) => LevelProgress(
        completedCount: json['completed_count'] as int,
        totalCount: json['total_count'] as int,
        quizUnlocked: json['quiz_unlocked'] as bool,
      );
}

/// GET /lessons — my current level.
class CurrentLevel {
  CurrentLevel({
    required this.levelNumber,
    required this.cefrBand,
    required this.levelTitle,
    required this.bandPosition,
    required this.levelsInBand,
    required this.checkpointNext,
    required this.lessons,
    required this.completedCount,
    required this.totalCount,
    required this.quizUnlocked,
  });

  final int levelNumber;       // my personal "Level 1, 2, 3…"
  final String cefrBand;       // content difficulty: A1..C1
  final String levelTitle;
  final int bandPosition;
  final int levelsInBand;
  final bool checkpointNext;   // last level of the band → checkpoint test after the quiz
  final List<LessonSummary> lessons;
  final int completedCount;
  final int totalCount;
  final bool quizUnlocked;

  factory CurrentLevel.fromJson(Map<String, dynamic> json) => CurrentLevel(
        levelNumber: json['level_number'] as int,
        cefrBand: json['cefr_band'] as String,
        levelTitle: json['level_title'] as String,
        bandPosition: json['band_position'] as int,
        levelsInBand: json['levels_in_band'] as int,
        checkpointNext: json['checkpoint_next'] as bool,
        lessons: (json['lessons'] as List)
            .map((item) => LessonSummary.fromJson(item as Map<String, dynamic>))
            .toList(),
        completedCount: json['completed_count'] as int,
        totalCount: json['total_count'] as int,
        quizUnlocked: json['quiz_unlocked'] as bool,
      );
}

/// One level on the path: done / current / locked.
class PathLevel {
  PathLevel({required this.levelNumber, required this.bandPosition, required this.title, required this.status});

  final int levelNumber;
  final int bandPosition;
  final String title;
  final String status;         // "done", "current" or "locked"

  factory PathLevel.fromJson(Map<String, dynamic> json) => PathLevel(
        levelNumber: json['level_number'] as int,
        bandPosition: json['band_position'] as int,
        title: json['title'] as String,
        status: json['status'] as String,
      );
}

/// GET /lessons/path
class LearningPath {
  LearningPath({required this.cefrBand, required this.levels});

  final String cefrBand;
  final List<PathLevel> levels;

  factory LearningPath.fromJson(Map<String, dynamic> json) => LearningPath(
        cefrBand: json['cefr_band'] as String,
        levels: (json['levels'] as List)
            .map((item) => PathLevel.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

/// GET /lessons/{id} — a lesson with its words or grammar point.
class LessonDetail {
  LessonDetail({
    required this.lessonId,
    required this.title,
    required this.lessonType,
    required this.position,
    required this.completed,
    required this.content,
  });

  final int lessonId;
  final String title;
  final String lessonType;
  final int position;
  final bool completed;
  final Map<String, dynamic> content;

  bool get isGrammar => lessonType == 'grammar';

  /// Vocabulary lesson: [{"word": ..., "meaning": ..., "example": ...}, ...]
  List<Map<String, dynamic>> get words =>
      ((content['words'] as List?) ?? []).cast<Map<String, dynamic>>();

  /// Grammar lesson
  String get explanation => content['explanation'] as String? ?? '';
  List<String> get examples => ((content['examples'] as List?) ?? []).cast<String>();

  LessonDetail copyWith({bool? completed}) => LessonDetail(
        lessonId: lessonId, title: title, lessonType: lessonType, position: position,
        completed: completed ?? this.completed, content: content,
      );

  factory LessonDetail.fromJson(Map<String, dynamic> json) => LessonDetail(
        lessonId: json['lesson_id'] as int,
        title: json['title'] as String,
        lessonType: json['lesson_type'] as String,
        position: json['position'] as int,
        completed: json['completed'] as bool,
        content: json['content'] as Map<String, dynamic>,
      );
}