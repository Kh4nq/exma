import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../config/env.dart';
import '../session/session_state.dart';
import 'api_client.dart';
import 'api_error.dart';
import 'api_response.dart';

enum _RefreshStatus {
  refreshed,
  unauthorized,
  sessionChanged,
  networkError,
  serverError,
}

class _RefreshResult {
  final _RefreshStatus status;
  final String? accessToken;
  final ApiError? error;

  const _RefreshResult(this.status, {this.accessToken, this.error});
}

/// Dio-backed [ApiClient] implementing HD01, HD02 §4 & DP15A:
/// - Attaches `Authorization: Bearer <token>` (when `includeAuth` is true) and `X-Client-Platform`.
/// - Attaches `Idempotency-Key` (UUIDv4) on mutating requests.
/// - Never auto-retries timeouts with a new key; throws [NetworkUncertainException].
/// - Performs single-flight `POST /auth/refresh` on `401 TOKEN_EXPIRED` and retries
///   the original request at most once with the same `Idempotency-Key`.
/// - Never restores a session cleared by logout while refresh was in flight.
/// - Invokes [onUnauthorized] ONLY when `includeAuth` was true, a bearer token was sent,
///   and the active session epoch has not changed.
class DioApiClient implements ApiClient {
  static const _publicAuthPaths = {
    '/auth/register',
    '/auth/login',
    '/auth/verify-otp',
    '/auth/resend-otp',
    '/auth/refresh',
  };

  static const _noAutoRefreshPaths = {
    '/auth/refresh',
    '/auth/logout',
  };

  final Dio _dio;
  final TokenStore _tokenStore;
  final AppConfig _config;
  final Future<void> Function()? _onUnauthorized;
  final void Function()? _onConnected;
  final Uuid _uuid;

  Future<_RefreshResult>? _inFlightRefresh;
  int? _inFlightRefreshEpoch;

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
    '/auth/refresh',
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

  bool _isLogoutOrRefreshEndpoint(String method, String cleanPath) =>
      _noAutoRefreshPaths.contains(cleanPath) ||
      (method == 'DELETE' && cleanPath == '/devices/fcm-token');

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
    return _sendJson(
      method: 'POST',
      path: path,
      bodyBuilder: () async {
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
        return FormData.fromMap({
          if (fields != null) ...fields,
          fileField: multipartFile,
        });
      },
      idempotencyKey: idempotencyKey,
      isMutating: true,
      includeAuth: includeAuth,
    );
  }

  @override
  Future<List<int>> getBytes(
    String path, {
    bool includeAuth = true,
  }) =>
      _getBytesInternal(
        path,
        includeAuth: includeAuth,
        allowRefreshRetry: true,
      );

  Future<List<int>> _getBytesInternal(
    String path, {
    required bool includeAuth,
    required bool allowRefreshRetry,
    int? pinnedEpoch,
    String? pinnedBearerToken,
  }) async {
    final effectiveIncludeAuth = _shouldAttachAuth(path, includeAuth);
    final cleanPath = _normalizePath(path);
    final epochAtStart = pinnedEpoch ?? _tokenStore.sessionEpoch;
    var sentBearerToken = false;
    String? sentBearerValue;
    try {
      final (:headers, :hasBearer, :bearerToken) = await _buildHeaders(
        includeAuth: effectiveIncludeAuth,
        pinnedBearerToken: pinnedBearerToken,
      );
      if (effectiveIncludeAuth && _tokenStore.sessionEpoch != epochAtStart) {
        throw const ApiError(
          statusCode: 401,
          code: 'SESSION_CHANGED',
          message: 'Phiên đăng nhập đã thay đổi.',
        );
      }
      sentBearerToken = hasBearer;
      sentBearerValue = bearerToken;
      final response = await _dio.get<List<int>>(
        path,
        options: Options(
          headers: headers,
          responseType: ResponseType.bytes,
        ),
      );
      if (!effectiveIncludeAuth || _tokenStore.sessionEpoch == epochAtStart) {
        _onConnected?.call();
      }
      return response.data ?? const <int>[];
    } on DioException catch (e) {
      if (allowRefreshRetry &&
          effectiveIncludeAuth &&
          sentBearerToken &&
          !_isLogoutOrRefreshEndpoint('GET', cleanPath) &&
          _isTokenExpired401(e)) {
        final refresh = await _refreshAccessToken(
          epochAtStart: epochAtStart,
          expiredAccessToken: sentBearerValue,
        );
        if (refresh.status == _RefreshStatus.refreshed) {
          if (_tokenStore.sessionEpoch != epochAtStart ||
              refresh.accessToken == null ||
              refresh.accessToken!.isEmpty) {
            throw _toApiError(e);
          }
          return _getBytesInternal(
            path,
            includeAuth: includeAuth,
            allowRefreshRetry: false,
            pinnedEpoch: epochAtStart,
            pinnedBearerToken: refresh.accessToken,
          );
        }
        if (refresh.status != _RefreshStatus.unauthorized) {
          _throwForFailedRefresh(refresh, e);
        }
      }
      await _handleDioException(
        e,
        method: 'GET',
        path: path,
        idempotencyKey: null,
        includeAuth: effectiveIncludeAuth,
        sentBearerToken: sentBearerToken,
        epochAtStart: epochAtStart,
      );
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> _sendJson({
    required String method,
    required String path,
    Object? body,
    Future<FormData> Function()? bodyBuilder,
    Map<String, dynamic>? queryParameters,
    String? idempotencyKey,
    required bool isMutating,
    required bool includeAuth,
    bool allowRefreshRetry = true,
    int? pinnedEpoch,
    String? pinnedBearerToken,
  }) async {
    final effectiveKey = _isIdempotentMutation(path, isMutating)
        ? (idempotencyKey ?? _uuid.v4())
        : null;
    final effectiveIncludeAuth = _shouldAttachAuth(path, includeAuth);
    final cleanPath = _normalizePath(path);
    final epochAtStart = pinnedEpoch ?? _tokenStore.sessionEpoch;
    var sentBearerToken = false;
    String? sentBearerValue;
    try {
      final (:headers, :hasBearer, :bearerToken) = await _buildHeaders(
        idempotencyKey: effectiveKey,
        includeAuth: effectiveIncludeAuth,
        pinnedBearerToken: pinnedBearerToken,
      );
      if (effectiveIncludeAuth && _tokenStore.sessionEpoch != epochAtStart) {
        throw const ApiError(
          statusCode: 401,
          code: 'SESSION_CHANGED',
          message: 'Phiên đăng nhập đã thay đổi.',
        );
      }
      final requestBody = bodyBuilder != null ? await bodyBuilder() : body;
      if (effectiveIncludeAuth && _tokenStore.sessionEpoch != epochAtStart) {
        throw const ApiError(
          statusCode: 401,
          code: 'SESSION_CHANGED',
          message: 'Phiên đăng nhập đã thay đổi.',
        );
      }
      sentBearerToken = hasBearer;
      sentBearerValue = bearerToken;
      final response = await _dio.request<dynamic>(
        path,
        data: requestBody,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          headers: headers,
          contentType: requestBody is FormData
              ? Headers.multipartFormDataContentType
              : null,
          responseType: ResponseType.json,
        ),
      );
      final isCurrentSession =
          !effectiveIncludeAuth || _tokenStore.sessionEpoch == epochAtStart;
      final payload = response.data;
      if (method == 'DELETE') {
        final isEmptyPayload = payload == null ||
            (payload is String && payload.trim().isEmpty) ||
            (payload is List && payload.isEmpty);
        if (response.statusCode == 204 || isEmptyPayload) {
          if (isCurrentSession) _onConnected?.call();
          return ApiResponse(
            data: const <String, dynamic>{},
            requestId: response.headers.value('x-request-id') ?? '',
            serverTime: DateTime.now().toUtc(),
          );
        }
        if (payload is Map<String, dynamic> &&
            payload['data'] == null &&
            payload['meta'] is Map<String, dynamic>) {
          if (isCurrentSession) _onConnected?.call();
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
      if (isCurrentSession) _onConnected?.call();
      return ApiResponse.fromJson(payload, (data) => data);
    } on DioException catch (e) {
      if (allowRefreshRetry &&
          effectiveIncludeAuth &&
          sentBearerToken &&
          !_isLogoutOrRefreshEndpoint(method, cleanPath) &&
          _isTokenExpired401(e)) {
        final refresh = await _refreshAccessToken(
          epochAtStart: epochAtStart,
          expiredAccessToken: sentBearerValue,
        );
        if (refresh.status == _RefreshStatus.refreshed) {
          if (_tokenStore.sessionEpoch != epochAtStart ||
              refresh.accessToken == null ||
              refresh.accessToken!.isEmpty) {
            throw _toApiError(e);
          }
          return _sendJson(
            method: method,
            path: path,
            body: body,
            bodyBuilder: bodyBuilder,
            queryParameters: queryParameters,
            idempotencyKey: effectiveKey,
            isMutating: isMutating,
            includeAuth: includeAuth,
            allowRefreshRetry: false,
            pinnedEpoch: epochAtStart,
            pinnedBearerToken: refresh.accessToken,
          );
        }
        if (refresh.status != _RefreshStatus.unauthorized) {
          _throwForFailedRefresh(refresh, e);
        }
      }
      await _handleDioException(
        e,
        method: method,
        path: path,
        idempotencyKey: effectiveKey,
        includeAuth: effectiveIncludeAuth,
        sentBearerToken: sentBearerToken,
        epochAtStart: epochAtStart,
      );
    }
  }

  Future<({Map<String, String> headers, bool hasBearer, String? bearerToken})>
      _buildHeaders({
    String? idempotencyKey,
    required bool includeAuth,
    String? pinnedBearerToken,
  }) async {
    final token = !includeAuth
        ? null
        : (pinnedBearerToken ?? await _tokenStore.readAccessToken());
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
      bearerToken: hasBearer ? token : null,
    );
  }

  bool _isTokenExpired401(DioException e) {
    if (e.response?.statusCode != 401) return false;
    final data = _decodeJsonMap(e.response?.data);
    if (data == null || data['error'] is! Map<String, dynamic>) return false;
    final err = data['error'] as Map<String, dynamic>;
    return err['code'] == 'TOKEN_EXPIRED';
  }

  Never _throwForFailedRefresh(
    _RefreshResult refresh,
    DioException originalError,
  ) {
    if (refresh.status == _RefreshStatus.sessionChanged) {
      throw _toApiError(originalError);
    }
    if (refresh.status == _RefreshStatus.networkError) {
      throw const ApiError(
        code: 'NETWORK_ERROR',
        message:
            'Không thể kết nối tới máy chủ để làm mới phiên đăng nhập. Vui lòng kiểm tra mạng và thử lại.',
      );
    }
    throw refresh.error ??
        const ApiError(
          statusCode: 503,
          code: 'HTTP_ERROR',
          message: 'Máy chủ tạm thời không phản hồi. Vui lòng thử lại.',
        );
  }

  bool _isTimeoutOrNetworkError(DioException e) =>
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError;

  Future<_RefreshResult> _refreshAccessToken({
    required int epochAtStart,
    required String? expiredAccessToken,
  }) {
    if (_tokenStore.sessionEpoch != epochAtStart) {
      return Future.value(const _RefreshResult(_RefreshStatus.sessionChanged));
    }
    final active = _inFlightRefresh;
    if (active != null && _inFlightRefreshEpoch == epochAtStart) {
      return active;
    }
    late final Future<_RefreshResult> future;
    future = _performRefresh(
      epochAtStart: epochAtStart,
      expiredAccessToken: expiredAccessToken,
    ).whenComplete(() {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
        _inFlightRefreshEpoch = null;
      }
    });
    _inFlightRefresh = future;
    _inFlightRefreshEpoch = epochAtStart;
    return future;
  }

  Future<_RefreshResult> _performRefresh({
    required int epochAtStart,
    required String? expiredAccessToken,
  }) async {
    if (_tokenStore.sessionEpoch != epochAtStart) {
      return const _RefreshResult(_RefreshStatus.sessionChanged);
    }

    final currentAccess = await _tokenStore.readAccessToken();
    if (_tokenStore.sessionEpoch != epochAtStart) {
      return const _RefreshResult(_RefreshStatus.sessionChanged);
    }
    if (currentAccess != null &&
        currentAccess.isNotEmpty &&
        expiredAccessToken != null &&
        currentAccess != expiredAccessToken) {
      return _RefreshResult(
        _RefreshStatus.refreshed,
        accessToken: currentAccess,
      );
    }

    final refreshToken = await _tokenStore.readRefreshToken();
    if (_tokenStore.sessionEpoch != epochAtStart) {
      return const _RefreshResult(_RefreshStatus.sessionChanged);
    }
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      return const _RefreshResult(_RefreshStatus.unauthorized);
    }

    try {
      final response = await _dio.post<dynamic>(
        '/auth/refresh',
        data: {'refresh_token': refreshToken.trim()},
        options: Options(
          headers: {
            'Accept': 'application/json',
            'X-Client-Platform': _config.clientPlatform,
          },
          responseType: ResponseType.json,
        ),
      );
      if (_tokenStore.sessionEpoch != epochAtStart) {
        return const _RefreshResult(_RefreshStatus.sessionChanged);
      }

      final payload = _decodeJsonMap(response.data);
      if (payload == null || payload['data'] is! Map<String, dynamic>) {
        return const _RefreshResult(_RefreshStatus.unauthorized);
      }
      final data = payload['data'] as Map<String, dynamic>;
      final newAccess = (data['access_token'] as String?)?.trim() ?? '';
      final newRefresh = (data['refresh_token'] as String?)?.trim() ?? '';
      if (newAccess.isEmpty || newRefresh.isEmpty) {
        return const _RefreshResult(_RefreshStatus.unauthorized);
      }

      final saved = await _tokenStore.writeTokenPair(
        accessToken: newAccess,
        refreshToken: newRefresh,
        expectedEpoch: epochAtStart,
        advanceEpoch: false,
      );
      if (!saved || _tokenStore.sessionEpoch != epochAtStart) {
        return const _RefreshResult(_RefreshStatus.sessionChanged);
      }
      _onConnected?.call();
      return _RefreshResult(
        _RefreshStatus.refreshed,
        accessToken: newAccess,
      );
    } on DioException catch (e) {
      if (_tokenStore.sessionEpoch != epochAtStart) {
        return const _RefreshResult(_RefreshStatus.sessionChanged);
      }
      if (_isTimeoutOrNetworkError(e)) {
        return const _RefreshResult(_RefreshStatus.networkError);
      }
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        return const _RefreshResult(_RefreshStatus.unauthorized);
      }
      return _RefreshResult(
        _RefreshStatus.serverError,
        error: _toApiError(e),
      );
    }
  }

  Never _throwNetworkUncertain(String path, String idempotencyKey, String msg) {
    throw NetworkUncertainException(
      idempotencyKey: idempotencyKey,
      endpoint: path,
      message: msg,
    );
  }

  ApiError _toApiError(DioException e) {
    final isTimeoutOrNetwork = _isTimeoutOrNetworkError(e);
    final statusCode = e.response?.statusCode;
    final data = _decodeJsonMap(e.response?.data);
    if (data != null && data['error'] is Map<String, dynamic>) {
      final err = data['error'] as Map<String, dynamic>;
      return ApiError(
        statusCode: statusCode,
        code: (err['code'] as String?) ?? 'UNKNOWN_ERROR',
        message: (err['message'] as String?) ?? 'Đã xảy ra lỗi.',
        fieldErrors: _parseFieldErrors(err['field_errors']),
        details: (err['details'] as Map<String, dynamic>?) ?? const {},
        requestId: err['request_id'] as String?,
      );
    }

    return ApiError(
      statusCode: statusCode,
      code: isTimeoutOrNetwork ? 'NETWORK_ERROR' : 'HTTP_ERROR',
      message: isTimeoutOrNetwork
          ? 'Không thể kết nối tới máy chủ. Vui lòng kiểm tra mạng hoặc bật máy chủ Backend rồi thử lại.'
          : 'Máy chủ không phản hồi hợp lệ. Vui lòng thử lại.',
    );
  }

  Future<Never> _handleDioException(
    DioException e, {
    required String method,
    required String path,
    required String? idempotencyKey,
    required bool includeAuth,
    required bool sentBearerToken,
    int? epochAtStart,
  }) async {
    final isTimeoutOrNetwork = _isTimeoutOrNetworkError(e);

    if (isTimeoutOrNetwork && idempotencyKey != null) {
      _throwNetworkUncertain(
        path,
        idempotencyKey,
        'Kết nối mạng bị gián đoạn, chưa rõ máy chủ đã xử lý yêu cầu hay chưa.',
      );
    }

    final statusCode = e.response?.statusCode;
    final epochMatches =
        epochAtStart == null || _tokenStore.sessionEpoch == epochAtStart;
    if (statusCode == 401 &&
        includeAuth &&
        sentBearerToken &&
        epochMatches &&
        !_isLogoutOrRefreshEndpoint(method, _normalizePath(path)) &&
        _onUnauthorized != null) {
      await _onUnauthorized();
    }

    throw _toApiError(e);
  }

  /// Decodes JSON map bodies even when [ResponseType.bytes] or raw JSON strings are used.
  Map<String, dynamic>? _decodeJsonMap(Object? raw) {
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
