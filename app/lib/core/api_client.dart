import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

/// An error with a message we can show to the learner.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// ONE shared HTTP client for the whole app.
/// Every request automatically carries the logged-in user's Supabase token.
class ApiClient {
  ApiClient._() {
    _addAuthInterceptor();          // runs once, when the single instance is created
  }

  /// For test spies only: no interceptor, never used by the app.
  @visibleForTesting
  ApiClient.forTesting();

  static ApiClient? _shared;
  static ApiClient? _testOverride;

  /// The shared client (created on first use; demo mode never touches it).
  static ApiClient get instance => _testOverride ?? (_shared ??= ApiClient._());

  /// Tests put a spy here to prove no backend call happens; null restores the real one.
  @visibleForTesting
  static set debugInstance(ApiClient? client) => _testOverride = client;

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

  // ---------------- Login token ----------------

  /// Adds `Authorization: Bearer <token>` to every request (Supabase session token).
  /// On 401 it refreshes the token once and retries; if that fails, it logs out.
  void _addAuthInterceptor() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = _accessToken();
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) async {
        final alreadyRetried = error.requestOptions.extra['retried'] == true;
        if (error.response?.statusCode != 401 || alreadyRetried || _accessToken() == null) {
          return handler.next(error);
        }
        try {
          final refreshed = await Supabase.instance.client.auth.refreshSession();
          final token = refreshed.session?.accessToken;
          if (token == null) throw Exception('no session');
          final options = error.requestOptions
            ..headers['Authorization'] = 'Bearer $token'
            ..extra['retried'] = true;
          handler.resolve(await _dio.fetch(options));          // send it again once
        } catch (_) {
          try {
            await Supabase.instance.client.auth.signOut();     // AuthGate → Login
          } catch (_) {
            // already logged out — nothing to do
          }
          handler.next(error);
        }
      },
    ));
  }

  /// The current user's token, or null (not logged in, or tests without Supabase).
  String? _accessToken() {
    try {
      return Supabase.instance.client.auth.currentSession?.accessToken;
    } catch (_) {
      return null;
    }
  }

  // ---------------- Friendly errors ----------------

  /// Turn technical errors into sentences a learner understands (SRDS 4.3.2).
  String _friendlyMessage(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    if (status == 401) {
      return 'Your session has ended. Please log in again.';
    }
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;               // our backend's own message (e.g. 403, 409)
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