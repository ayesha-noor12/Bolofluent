import '../../core/api_client.dart';
import 'writing_models.dart';

/// The ONLY place in the app that calls the writing API.
class WritingRepository {
  WritingRepository({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// TEMPORARY: uses /writing/check (nothing is saved).
  /// When Supabase is connected, this switches to POST /writing/submissions.
  Future<WritingResult> check(String text) async {
    final json = await _client.post('/writing/check', {'text': text});
    return WritingResult.fromJson(json);
  }
}