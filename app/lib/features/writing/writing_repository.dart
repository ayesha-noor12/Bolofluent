import '../../core/api_client.dart';
import 'writing_models.dart';

/// The ONLY place in the app that calls the writing API.
/// Every call carries the login token (ApiClient interceptor, Step 19E).
class WritingRepository {
  WritingRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// A topic for the learner's writing level (UC-04 step 1).
  Future<WritingTopic> randomTopic() async =>
      WritingTopic.fromJson(await _client.get('/writing/topics/random'));

  /// Checks AND saves the writing to the learner's history.
  /// Send topicId for a random topic, or topicText for the learner's own topic.
  Future<WritingResult> submit({required String text, int? topicId, String? topicText}) async {
    final json = await _client.post('/writing/submissions', {
      'text': text,
      if (topicId != null) 'topic_id': topicId,
      if (topicText != null) 'topic_text': topicText,
    });
    return WritingResult.fromJson(json);
  }

  /// Newest first.
  Future<List<SubmissionSummary>> history({int page = 1, int pageSize = 20}) async {
    final json = await _client.get('/writing/submissions?page=$page&page_size=$pageSize');
    return (json['items'] as List)
        .map((item) => SubmissionSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<SubmissionDetail> submission(int submissionId) async =>
      SubmissionDetail.fromJson(await _client.get('/writing/submissions/$submissionId'));
}