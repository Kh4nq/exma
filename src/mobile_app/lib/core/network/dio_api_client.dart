import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../config/env.dart';
import '../session/session_state.dart';
import 'api_client.dart';
import 'api_error.dart';
import 'api_response.dart';

/// Dio-backed [ApiClient] implementing HD01 & HD02 §4:
/// - Attaches `Authorization: Bearer <token>` (when `includeAuth` is true) and `X-Client-Platform`.
/// - Attaches `Idempotency-Key` (UUIDv4) on mutating requests.
/// - Never auto-retries timeouts with a new key; throws [NetworkUncertainException].
/// - Invokes [onUnauthorized] ONLY when `includeAuth` was true AND a bearer token was sent.
class DioApiClient implements ApiClient {
  static const _publicAuthPaths = {
    '/auth/register',
    '/auth/login',
    '/auth/verify-otp',
    '/auth/resend-otp',
  };

  final Dio _dio;
  final TokenStore _tokenStore;
  final AppConfig _config;
  final Future<void> Function()? _onUnauthorized;
  final void Function()? _onConnected;
  final Uuid _uuid;

  DioApiClient({
    required Dio dio,
    required TokenStore tokenStore,
    AppConfig config = const AppConfig(),
    Future<void> Function()? onUnauthorized,
    void Function()? onConnected,
    Uuid uuid = const Uuid(),
  })  : _dio = dio,
        _tokenStore = tokenStore,
        _config = config,
        _onUnauthorized = onUnauthorized,
        _onConnected = onConnected,
        _uuid = uuid;

  static const _nonIdempotentMutationPaths = {
    '/auth/register',
    '/auth/login',
    '/auth/verify-otp',
    '/auth/resend-otp',
    '/settlements/preview',
  };

  String _normalizePath(String path) => path.split('?').first;

  bool _shouldAttachAuth(String path, bool includeAuth) {
    if (!includeAuth) return false;
    final cleanPath = _normalizePath(path);
    return !_publicAuthPaths.contains(cleanPath);
  }

  bool _isIdempotentMutation(String path, bool isMutating) {
    if (!isMutating) return false;
    return !_nonIdempotentMutationPaths.contains(_normalizePath(path));
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) =>
      _sendJson(
        method: 'GET',
        path: path,
        queryParameters: queryParameters,
        isMutating: false,
        includeAuth: includeAuth,
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _sendJson(
        method: 'POST',
        path: path,
        body: body,
        idempotencyKey: idempotencyKey,
        isMutating: true,
        includeAuth: includeAuth,
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _sendJson(
        method: 'PUT',
        path: path,
        body: body,
        idempotencyKey: idempotencyKey,
        isMutating: true,
        includeAuth: includeAuth,
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _sendJson(
        method: 'PATCH',
        path: path,
        body: body,
        idempotencyKey: idempotencyKey,
        isMutating: true,
        includeAuth: includeAuth,
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _sendJson(
        method: 'DELETE',
        path: path,
        body: body,
        idempotencyKey: idempotencyKey,
        isMutating: true,
        includeAuth: includeAuth,
      );

  ({String fileName, DioMediaType? contentType}) _resolveMultipartFileMeta({
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
  }) {
    DioMediaType? mediaType;
    String? defaultExt;

    if (fileBytes != null) {
      if (fileBytes.length >= 4 &&
          fileBytes[0] == 0x89 &&
          fileBytes[1] == 0x50 &&
          fileBytes[2] == 0x4E &&
          fileBytes[3] == 0x47) {
        mediaType = DioMediaType('image', 'png');
        defaultExt = '.png';
      } else if (fileBytes.length >= 3 &&
          fileBytes[0] == 0xFF &&
          fileBytes[1] == 0xD8 &&
          fileBytes[2] == 0xFF) {
        mediaType = DioMediaType('image', 'jpeg');
        defaultExt = '.jpg';
      }
    }

    String rawName = (fileName ?? '').trim();
    if (rawName.isEmpty) {
      final cleanedPath =
          filePath.trim().replaceFirst(RegExp(r'^blob:'), '');
      final segments = cleanedPath.split(RegExp(r'[/\\]'));
      rawName = segments.isEmpty ? '' : segments.last.trim();
    }

    final lowerName = rawName.toLowerCase();
    final lowerPath = filePath.trim().toLowerCase();
    if (mediaType == null) {
      if (lowerName.endsWith('.png') || lowerPath.endsWith('.png')) {
        mediaType = DioMediaType('image', 'png');
        defaultExt = '.png';
      } else if (lowerName.endsWith('.jpg') ||
          lowerName.endsWith('.jpeg') ||
          lowerPath.endsWith('.jpg') ||
          lowerPath.endsWith('.jpeg')) {
        mediaType = DioMediaType('image', 'jpeg');
        defaultExt = '.jpg';
      }
    }

    String resolvedName = rawName.isEmpty ? 'qr${defaultExt ?? '.png'}' : rawName;
    if (defaultExt != null) {
      final hasValidExt = resolvedName.toLowerCase().endsWith('.png') ||
          resolvedName.toLowerCase().endsWith('.jpg') ||
          resolvedName.toLowerCase().endsWith('.jpeg');
      if (!hasValidExt) {
        resolvedName = '$resolvedName$defaultExt';
      }
    }

    return (fileName: resolvedName, contentType: mediaType);
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(
    String path, {
    required String fileField,
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
    Map<String, String>? fields,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    final meta = _resolveMultipartFileMeta(
      filePath: filePath,
      fileBytes: fileBytes,
      fileName: fileName,
    );
    final multipartFile = fileBytes != null
        ? MultipartFile.fromBytes(
            fileBytes,
            filename: meta.fileName,
            contentType: meta.contentType,
          )
        : await MultipartFile.fromFile(
            filePath,
            filename: meta.fileName,
            contentType: meta.contentType,
          );
    final formData = FormData.fromMap({
      if (fields != null) ...fields,
      fileField: multipartFile,
    });
    return _sendJson(
      method: 'POST',
      path: path,
      body: formData,
      idempotencyKey: idempotencyKey,
      isMutating: true,
      includeAuth: includeAuth,
    );
  }

  @override
  Future<List<int>> getBytes(
    String path, {
    bool includeAuth = true,
  }) async {
    final effectiveIncludeAuth = _shouldAttachAuth(path, includeAuth);
    var sentBearerToken = false;
    try {
      final (:headers, :hasBearer) = await _buildHeaders(
        includeAuth: effectiveIncludeAuth,
      );
      sentBearerToken = hasBearer;
      final response = await _dio.get<List<int>>(
        path,
        options: Options(
          headers: headers,
          responseType: ResponseType.bytes,
        ),
      );
      _onConnected?.call();
      return response.data ?? const <int>[];
    } on DioException catch (e) {
      await _handleDioException(
        e,
        path: path,
        idempotencyKey: null,
        includeAuth: effectiveIncludeAuth,
        sentBearerToken: sentBearerToken,
      );
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> _sendJson({
    required String method,
    required String path,
    Object? body,
    Map<String, dynamic>? queryParameters,
    String? idempotencyKey,
    required bool isMutating,
    required bool includeAuth,
  }) async {
    final effectiveKey = _isIdempotentMutation(path, isMutating)
        ? (idempotencyKey ?? _uuid.v4())
        : null;
    final effectiveIncludeAuth = _shouldAttachAuth(path, includeAuth);
    var sentBearerToken = false;
    try {
      final (:headers, :hasBearer) = await _buildHeaders(
        idempotencyKey: effectiveKey,
        includeAuth: effectiveIncludeAuth,
      );
      sentBearerToken = hasBearer;
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          headers: headers,
          contentType:
              body is FormData ? Headers.multipartFormDataContentType : null,
          responseType: ResponseType.json,
        ),
      );
      final payload = response.data;
      if (method == 'DELETE') {
        final isEmptyPayload = payload == null ||
            (payload is String && payload.trim().isEmpty) ||
            (payload is List && payload.isEmpty);
        if (response.statusCode == 204 || isEmptyPayload) {
          _onConnected?.call();
          return ApiResponse(
            data: const <String, dynamic>{},
            requestId: response.headers.value('x-request-id') ?? '',
            serverTime: DateTime.now().toUtc(),
          );
        }
        if (payload is Map<String, dynamic> &&
            payload['data'] == null &&
            payload['meta'] is Map<String, dynamic>) {
          _onConnected?.call();
          final meta = payload['meta'] as Map<String, dynamic>;
          return ApiResponse(
            data: const <String, dynamic>{},
            requestId: (meta['request_id'] as String?) ?? '',
            serverTime:
                DateTime.tryParse((meta['server_time'] as String?) ?? '') ??
                    DateTime.now().toUtc(),
          );
        }
      }
      if (payload is! Map<String, dynamic> ||
          payload['data'] is! Map<String, dynamic> ||
          payload['meta'] is! Map<String, dynamic>) {
        throw const ApiError(
          code: 'INVALID_RESPONSE',
          message: 'Phản hồi máy chủ không đúng định dạng JSON.',
        );
      }
      _onConnected?.call();
      return ApiResponse.fromJson(payload, (data) => data);
    } on DioException catch (e) {
      await _handleDioException(
        e,
        path: path,
        idempotencyKey: effectiveKey,
        includeAuth: effectiveIncludeAuth,
        sentBearerToken: sentBearerToken,
      );
    }
  }

  Future<({Map<String, String> headers, bool hasBearer})> _buildHeaders({
    String? idempotencyKey,
    required bool includeAuth,
  }) async {
    final token = includeAuth ? await _tokenStore.readAccessToken() : null;
    final hasBearer = includeAuth && token != null && token.isNotEmpty;
    return (
      headers: {
        'Accept': 'application/json',
        'X-Client-Platform': _config.clientPlatform,
        if (hasBearer) 'Authorization': 'Bearer $token',
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'Idempotency-Key': idempotencyKey,
      },
      hasBearer: hasBearer,
    );
  }

  Never _throwNetworkUncertain(String path, String idempotencyKey, String msg) {
    throw NetworkUncertainException(
      idempotencyKey: idempotencyKey,
      endpoint: path,
      message: msg,
    );
  }

  Future<Never> _handleDioException(
    DioException e, {
    required String path,
    required String? idempotencyKey,
    required bool includeAuth,
    required bool sentBearerToken,
  }) async {
    final isTimeoutOrNetwork = e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError;

    if (isTimeoutOrNetwork && idempotencyKey != null) {
      _throwNetworkUncertain(
        path,
        idempotencyKey,
        'Kết nối mạng bị gián đoạn, chưa rõ máy chủ đã xử lý yêu cầu hay chưa.',
      );
    }

    final statusCode = e.response?.statusCode;
    if (statusCode == 401 &&
        includeAuth &&
        sentBearerToken &&
        _onUnauthorized != null) {
      await _onUnauthorized();
    }

    final data = _decodeErrorBody(e.response?.data);
    if (data != null && data['error'] is Map<String, dynamic>) {
      final err = data['error'] as Map<String, dynamic>;
      throw ApiError(
        statusCode: statusCode,
        code: (err['code'] as String?) ?? 'UNKNOWN_ERROR',
        message: (err['message'] as String?) ?? 'Đã xảy ra lỗi.',
        fieldErrors: _parseFieldErrors(err['field_errors']),
        details: (err['details'] as Map<String, dynamic>?) ?? const {},
        requestId: err['request_id'] as String?,
      );
    }

    throw ApiError(
      statusCode: statusCode,
      code: isTimeoutOrNetwork ? 'NETWORK_ERROR' : 'HTTP_ERROR',
      message: isTimeoutOrNetwork
          ? 'Không thể kết nối tới máy chủ. Vui lòng kiểm tra mạng hoặc bật máy chủ Backend rồi thử lại.'
          : 'Máy chủ không phản hồi hợp lệ. Vui lòng thử lại.',
    );
  }

  /// Decodes JSON error bodies even when [ResponseType.bytes] is used.
  Map<String, dynamic>? _decodeErrorBody(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is List<int>) {
      try {
        final decoded = jsonDecode(utf8.decode(raw));
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return null;
      }
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Supports both `{field: message}` maps and `[{"field": ..., "message": ...}]` lists.
  Map<String, String> _parseFieldErrors(Object? raw) {
    final result = <String, String>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        result[entry.key.toString()] = entry.value.toString();
      }
    } else if (raw is List) {
      for (final item in raw) {
        if (item is Map && item['field'] != null && item['message'] != null) {
          result[item['field'].toString()] = item['message'].toString();
        }
      }
    }
    return result;
  }
}
