import 'package:dio/dio.dart';

import 'config.dart';

/// An error with a message we can show to the learner.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// ONE shared HTTP client for the whole app.
/// Later, Ayesha adds the login token here (in one place) for every request.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final Dio _dio = Dio(BaseOptions(
    baseUrl: apiBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),   // AI checks can take a few seconds
  ));

  Future<Map<String, dynamic>> get(String path) async {
    try {
      final response = await _dio.get(path);
      return response.data as Map<String, dynamic>;
    } on DioException catch (error) {
      throw ApiException(_friendlyMessage(error));
    }
  }

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    try {
      final response = await _dio.post(path, data: body);
      return response.data as Map<String, dynamic>;
    } on DioException catch (error) {
      throw ApiException(_friendlyMessage(error));
    }
  }

  /// Turn technical errors into sentences a learner understands (SRDS 4.3.2).
  String _friendlyMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;               // our backend's own message
    }
    if (data is Map && data['detail'] is List) {
      return 'Please check what you typed.';         // FastAPI validation error (422)
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Cannot reach the server. Check your connection and try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}