import '../../core/api_client.dart';
import '../../core/repositories.dart';
import 'writing_models.dart';

/// Demo or real data, chosen in ONE place ([Repositories], from the USE_BACKEND switch).
WritingRepository writingRepository() => Repositories.writing();

/// What every writing data source must offer. Screens only know THIS.
abstract class WritingRepository {
  /// A topic for the learner's writing level (UC-04 step 1).
  Future<WritingTopic> randomTopic();

  /// Checks AND saves the writing to the learner's history.
  /// Send topicId for a random topic, or topicText for the learner's own topic.
  Future<WritingResult> submit({required String text, int? topicId, String? topicText});

  /// Newest first.
  Future<List<SubmissionSummary>> history({int page = 1, int pageSize = 20});

  Future<SubmissionDetail> submission(int submissionId);
}

/// The real backend: the ONLY place in the app that calls the writing API.
/// Every call carries the login token (ApiClient interceptor, Step 19E).
class ApiWritingRepository implements WritingRepository {
  ApiWritingRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  @override
  Future<WritingTopic> randomTopic() async =>
      WritingTopic.fromJson(await _client.get('/writing/topics/random'));

  @override
  Future<WritingResult> submit({required String text, int? topicId, String? topicText}) async {
    final json = await _client.post('/writing/submissions', {
      'text': text,
      if (topicId != null) 'topic_id': topicId,
      if (topicText != null) 'topic_text': topicText,
    });
    return WritingResult.fromJson(json);
  }

  @override
  Future<List<SubmissionSummary>> history({int page = 1, int pageSize = 20}) async {
    final json = await _client.get('/writing/submissions?page=$page&page_size=$pageSize');
    return (json['items'] as List)
        .map((item) => SubmissionSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SubmissionDetail> submission(int submissionId) async =>
      SubmissionDetail.fromJson(await _client.get('/writing/submissions/$submissionId'));
}
