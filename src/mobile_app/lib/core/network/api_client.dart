import 'api_response.dart';

/// Shared HTTP client contract for all REST API calls (HD02 §4).
abstract class ApiClient {
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  });

  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  });

  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  });

  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  });

  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  });

  /// Upload QR image via multipart/form-data (HD06).
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(
    String path, {
    required String fileField,
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
    Map<String, String>? fields,
    String? idempotencyKey,
    bool includeAuth = true,
  });

  /// Download binary data with JWT attached (private QR image in HD06).
  Future<List<int>> getBytes(
    String path, {
    bool includeAuth = true,
  });
}
