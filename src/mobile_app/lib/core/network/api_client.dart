import 'api_response.dart';

/// Shared HTTP client contract for all REST API calls (HD02 §4).
abstract class ApiClient {
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  });

  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
  });

  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
  });

  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
  });

  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
  });

  /// Upload QR image via multipart/form-data (HD06).
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(
    String path, {
    required String fileField,
    required String filePath,
    Map<String, String>? fields,
    String? idempotencyKey,
  });

  /// Download binary data with JWT attached (private QR image in HD06).
  Future<List<int>> getBytes(String path);
}
