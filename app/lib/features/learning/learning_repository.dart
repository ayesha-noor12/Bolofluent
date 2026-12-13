import '../../core/api_client.dart';
import '../../core/config.dart';
import 'demo_learning_repository.dart';
import 'learning_models.dart';

/// What every learning data source must offer. Screens only know THIS.
abstract class LearningRepository {
  Future<CurrentLevel> currentLevel();
  Future<LearningPath> path();
  Future<LessonDetail> lesson(int lessonId);
  Future<LevelProgress> completeLesson(int lessonId);
}

/// The real backend (Step 15 endpoints). Needs login + database.
class ApiLearningRepository implements LearningRepository {
  final ApiClient _client = ApiClient.instance;

  @override
  Future<CurrentLevel> currentLevel() async => CurrentLevel.fromJson(await _client.get('/lessons'));

  @override
  Future<LearningPath> path() async => LearningPath.fromJson(await _client.get('/lessons/path'));

  @override
  Future<LessonDetail> lesson(int lessonId) async =>
      LessonDetail.fromJson(await _client.get('/lessons/$lessonId'));

  @override
  Future<LevelProgress> completeLesson(int lessonId) async =>
      LevelProgress.fromJson(await _client.post('/lessons/$lessonId/complete', {}));
}

/// One shared demo learner (keeps progress while the app runs). Public so the demo quiz can use it.
final DemoLearningRepository demoLearningRepository = DemoLearningRepository();

/// Picks demo or real data from the DEMO_DATA switch.
LearningRepository learningRepository() =>
    useDemoData ? demoLearningRepository : ApiLearningRepository();