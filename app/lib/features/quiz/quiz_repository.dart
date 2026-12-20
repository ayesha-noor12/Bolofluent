import '../../core/api_client.dart';
import '../../core/repositories.dart';
import 'quiz_models.dart';

abstract class QuizRepository {
  Future<QuizStart> start(String quizType);
  Future<AttemptStatus> heartbeat(int attemptId);
  Future<AttemptStatus> terminate(int attemptId, String reason);
  Future<QuizResult> submit(int attemptId, Map<int, int> answers);   // questionId → chosen option
}

/// The real backend (Step 16 endpoints).
class ApiQuizRepository implements QuizRepository {
  final ApiClient _client = ApiClient.instance;

  @override
  Future<QuizStart> start(String quizType) async =>
      QuizStart.fromJson(await _client.post('/quiz-attempts', {'quiz_type': quizType}));

  @override
  Future<AttemptStatus> heartbeat(int attemptId) async =>
      AttemptStatus.fromJson(await _client.post('/attempts/$attemptId/heartbeat', {}));

  @override
  Future<AttemptStatus> terminate(int attemptId, String reason) async =>
      AttemptStatus.fromJson(await _client.post('/attempts/$attemptId/terminate', {'reason': reason}));

  @override
  Future<QuizResult> submit(int attemptId, Map<int, int> answers) async {
    final body = {
      'answers': [
        for (final entry in answers.entries)
          {'question_id': entry.key, 'chosen_index': entry.value},
      ],
    };
    return QuizResult.fromJson(await _client.post('/attempts/$attemptId/submit', body));
  }
}

/// Demo or real data, chosen in ONE place ([Repositories], from the USE_BACKEND switch).
/// The demo quiz keeps the 15 s heartbeat local: it never calls the server.
QuizRepository quizRepository() => Repositories.quiz();