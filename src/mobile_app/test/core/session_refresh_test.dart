import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/dio_api_client.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/secure_token_store.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/presentation/login_screen.dart';
import 'package:exma_mobile/features/auth/presentation/verify_otp_screen.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/push_messaging_gateway.dart';

class _DelayedAccountReadCacheStore extends AccountReadCacheStore {
  final Completer<void> started = Completer<void>();
  final Completer<void> gate = Completer<void>();
  final List<String> clearedUsers = [];

  _DelayedAccountReadCacheStore() : super(ExmaLocalDb());

  @override
  Future<void> clearForUser(String userId) async {
    clearedUsers.add(userId);
    if (!started.isCompleted) started.complete();
    await gate.future;
  }
}

class _FakeFlutterSecureStorage extends FlutterSecureStorage {
  static const _legacyKeys = {
    'exma_access_token',
    'exma_refresh_token',
    'exma_cached_session_user',
  };

  final Map<String, String> values = {};
  bool pauseNextSessionWrite = false;
  bool failNextSessionWrite = false;
  bool pauseBeforeLegacyDeletes = false;
  bool failLegacyDeletes = false;
  String? failDeleteKey;
  Completer<void> sessionWriteStarted = Completer<void>();
  Completer<void> sessionWriteGate = Completer<void>();
  Completer<void> legacyDeleteStarted = Completer<void>();
  Completer<void> legacyDeleteGate = Completer<void>();

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (key == 'exma_session_v1' && failNextSessionWrite) {
      throw PlatformException(
        code: 'STORAGE_WRITE_FAILED',
        message: 'Simulated keystore write failure',
      );
    }
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
    if (key == 'exma_session_v1' && pauseNextSessionWrite) {
      pauseNextSessionWrite = false;
      if (!sessionWriteStarted.isCompleted) {
        sessionWriteStarted.complete();
      }
      await sessionWriteGate.future;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (_legacyKeys.contains(key)) {
      if (pauseBeforeLegacyDeletes) {
        pauseBeforeLegacyDeletes = false;
        if (!legacyDeleteStarted.isCompleted) {
          legacyDeleteStarted.complete();
        }
        await legacyDeleteGate.future;
      }
      if (failLegacyDeletes || failDeleteKey == key) {
        throw PlatformException(
          code: 'LEGACY_DELETE_FAILED',
          message: 'Simulated legacy key delete failure',
        );
      }
    }
    values.remove(key);
  }
}

class _FailingWriteSessionTokenStore extends InMemoryTokenStore {
  bool failWriteSession = false;

  @override
  Future<bool> writeSession({
    required String accessToken,
    String? refreshToken,
    required CachedSessionUser user,
    int? expectedEpoch,
    void Function()? onCommitted,
  }) async {
    if (failWriteSession) {
      throw Exception('Simulated writeSession failure');
    }
    return super.writeSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: user,
      expectedEpoch: expectedEpoch,
      onCommitted: onCommitted,
    );
  }
}

class _FakePushGateway extends NoopPushMessagingGateway {
  final String? token;
  const _FakePushGateway(this.token);

  @override
  Future<String?> getToken() async => token;
}

typedef _RecordedRequest = ({
  RequestOptions options,
  Uint8List bodyBytes,
});

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Uint8List bodyBytes,
);

class _RecordingAdapter implements HttpClientAdapter {
  final _AdapterHandler handler;
  final List<_RecordedRequest> requests = [];

  _RecordingAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final builder = BytesBuilder(copy: false);
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        builder.add(chunk);
      }
    }
    final bytes = builder.takeBytes();
    requests.add((options: options, bodyBytes: bytes));
    return handler(options, bytes);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  Map<String, dynamic> body, {
  int statusCode = 200,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody _okEnvelope(
  Map<String, dynamic> data, {
  int statusCode = 200,
}) =>
    _jsonResponse(
      {
        'data': data,
        'meta': {
          'request_id': 'req_dp15a',
          'server_time': '2026-12-29T12:00:00Z',
        },
      },
      statusCode: statusCode,
    );

ResponseBody _errEnvelope(
  int statusCode,
  String code,
  String message,
) =>
    _jsonResponse(
      {
        'error': {
          'code': code,
          'message': message,
        },
      },
      statusCode: statusCode,
    );

Map<String, dynamic> _decodeJsonBody(
  RequestOptions options,
  Uint8List bodyBytes,
) {
  if (bodyBytes.isNotEmpty) {
    return jsonDecode(utf8.decode(bodyBytes)) as Map<String, dynamic>;
  }
  final data = options.data;
  if (data is Map<String, dynamic>) return data;
  if (data is String && data.isNotEmpty) {
    return jsonDecode(data) as Map<String, dynamic>;
  }
  return const {};
}

Map<String, dynamic> _userJson({
  String id = 'u_an',
  String email = 'an@example.com',
  String displayName = 'An',
}) =>
    {
      'id': id,
      'email': email,
      'display_name': displayName,
    };

Map<String, dynamic> _tokenPayload({
  required String accessToken,
  required String refreshToken,
  String id = 'u_an',
  String email = 'an@example.com',
  String displayName = 'An',
  bool includeOtpFalse = false,
}) =>
    {
      if (includeOtpFalse) 'otp_required': false,
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': 'Bearer',
      'expires_at': '2027-01-28T12:00:00Z',
      'user': _userJson(id: id, email: email, displayName: displayName),
    };

void main() {
  Dio buildDio(_RecordingAdapter adapter) =>
      Dio(BaseOptions(baseUrl: 'http://10.0.2.2:8000/api/v1'))
        ..httpClientAdapter = adapter;

  ProviderContainer buildContainer({
    required TokenStore tokenStore,
    required _RecordingAdapter adapter,
  }) {
    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        tokenStoreProvider.overrideWithValue(tokenStore),
        dioProvider.overrideWithValue(buildDio(adapter)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test(
      'new device requires OTP, logout revokes refresh token & keeps device_id, trusted login skips OTP',
      () async {
    final tokenStore = InMemoryTokenStore();
    var loginAttempt = 0;
    String? verifiedDeviceId;
    String? logoutRefreshToken;
    String? trustedLoginDeviceId;

    final adapter = _RecordingAdapter((options, bytes) async {
      final body = _decodeJsonBody(options, bytes);
      if (options.path == '/auth/login') {
        loginAttempt++;
        if (loginAttempt == 1) {
          expect(body['device_id'], isA<String>());
          expect((body['device_id'] as String).isNotEmpty, isTrue);
          return _okEnvelope({
            'otp_required': true,
            'challenge': {
              'challenge_id': 'ch_new_dev',
              'purpose': 'LOGIN',
              'masked_email': 'an***@example.com',
              'expires_in_seconds': 300,
              'resend_after_seconds': 60,
            },
          });
        }
        trustedLoginDeviceId = body['device_id'] as String?;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_trusted_2',
            refreshToken: 'refresh_trusted_2',
            includeOtpFalse: true,
          ),
        );
      }
      if (options.path == '/auth/verify-otp') {
        verifiedDeviceId = body['device_id'] as String?;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_1',
            refreshToken: 'refresh_1',
          ),
        );
      }
      if (options.path == '/auth/logout') {
        logoutRefreshToken = body['refresh_token'] as String?;
        return _okEnvelope({'logged_out': true, 'user_id': 'u_an'});
      }
      throw StateError('Unexpected path: ${options.method} ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    final auth = container.read(authControllerProvider.notifier);

    // 1. First login on new device requires OTP.
    expect(
      await auth.login(email: 'an@example.com', password: 'Password123!'),
      isTrue,
    );
    expect(container.read(sessionProvider).isAuthenticated, isFalse);
    expect(
      container.read(authControllerProvider).pendingChallenge?.challengeId,
      'ch_new_dev',
    );
    final originalDeviceId = await tokenStore.readOrCreateDeviceId();

    // 2. Verify OTP attaches same device_id and stores both access & refresh tokens.
    expect(await auth.verifyOtp('123456'), isTrue);
    expect(verifiedDeviceId, originalDeviceId);
    expect(await tokenStore.readAccessToken(), 'access_1');
    expect(await tokenStore.readRefreshToken(), 'refresh_1');
    expect(container.read(sessionProvider).isAuthenticated, isTrue);

    // 3. Logout sends refresh_token to revoke device session but preserves device_id.
    await auth.logout();
    expect(logoutRefreshToken, 'refresh_1');
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    expect(await tokenStore.readOrCreateDeviceId(), originalDeviceId);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);

    // 4. Subsequent login on trusted device skips OTP completely.
    expect(
      await auth.login(email: 'an@example.com', password: 'Password123!'),
      isTrue,
    );
    expect(trustedLoginDeviceId, originalDeviceId);
    expect(container.read(authControllerProvider).pendingChallenge, isNull);
    expect(container.read(sessionProvider).isAuthenticated, isTrue);
    expect(await tokenStore.readAccessToken(), 'access_trusted_2');
    expect(await tokenStore.readRefreshToken(), 'refresh_trusted_2');
  });

  testWidgets(
      'LoginScreen navigates straight to /home when trusted device returns otp_required=false',
      (t) async {
    final tokenStore = InMemoryTokenStore(initialDeviceId: 'dev-trusted-ui');
    final adapter = _RecordingAdapter((options, bytes) async {
      if (options.path == '/auth/login') {
        final body = _decodeJsonBody(options, bytes);
        expect(body['device_id'], 'dev-trusted-ui');
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_ui',
            refreshToken: 'refresh_ui',
            includeOtpFalse: true,
          ),
        );
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/verify-otp',
          builder: (_, __) => const Scaffold(body: Text('OTP_SCREEN')),
        ),
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: Text('HOME_SCREEN')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          tokenStoreProvider.overrideWithValue(tokenStore),
          dioProvider.overrideWithValue(buildDio(adapter)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('login-email')), 'an@example.com');
    await t.enterText(
        find.byKey(const Key('login-password')), 'Password123!');
    await t.tap(find.byKey(const Key('login-submit')));
    await t.pumpAndSettle();

    expect(find.text('HOME_SCREEN'), findsOneWidget);
    expect(find.text('OTP_SCREEN'), findsNothing);
    expect(await tokenStore.readAccessToken(), 'access_ui');
    expect(await tokenStore.readRefreshToken(), 'refresh_ui');
  });

  test(
      '401 TOKEN_EXPIRED refreshes once preserving Idempotency-Key and restoreSession keeps rotated tokens',
      () async {
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeTokenPair(
      accessToken: 'access_expired_1',
      refreshToken: 'refresh_1',
    );
    var refreshCalls = 0;

    final adapter = _RecordingAdapter((options, bytes) async {
      final authHeader = options.headers['Authorization'];
      if (options.path == '/auth/refresh') {
        expect(authHeader, isNull);
        refreshCalls++;
        final body = _decodeJsonBody(options, bytes);
        if (refreshCalls == 1) {
          expect(body['refresh_token'], 'refresh_1');
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_2',
              refreshToken: 'refresh_2',
            ),
          );
        }
        expect(body['refresh_token'], 'refresh_2');
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_3',
            refreshToken: 'refresh_3',
          ),
        );
      }
      if (options.path == '/bills') {
        if (authHeader == 'Bearer access_expired_1') {
          return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
        }
        expect(authHeader, 'Bearer access_2');
        expect(options.headers['Idempotency-Key'], 'idem-bill-1');
        return _okEnvelope({'id': 'bill_ok'});
      }
      if (options.path == '/users/me') {
        if (authHeader == 'Bearer access_2') {
          return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
        }
        expect(authHeader, 'Bearer access_3');
        return _okEnvelope(_userJson());
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    final apiClient = container.read(apiClientProvider);

    final billRes = await apiClient.post(
      '/bills',
      body: {'title': 'Lẩu'},
      idempotencyKey: 'idem-bill-1',
    );
    expect(billRes.data['id'], 'bill_ok');
    expect(refreshCalls, 1);
    expect(await tokenStore.readAccessToken(), 'access_2');
    expect(await tokenStore.readRefreshToken(), 'refresh_2');

    // restoreSession() must keep newly rotated tokens rather than overwriting with stale access_2.
    final restored =
        await container.read(authControllerProvider.notifier).restoreSession();
    expect(restored, isTrue);
    expect(refreshCalls, 2);
    expect(await tokenStore.readAccessToken(), 'access_3');
    expect(await tokenStore.readRefreshToken(), 'refresh_3');
    expect(container.read(sessionProvider).isAuthenticated, isTrue);
  });

  test(
      'three concurrent 401 TOKEN_EXPIRED requests share one refresh and retry at most once',
      () async {
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeTokenPair(
      accessToken: 'access_old',
      refreshToken: 'refresh_old',
    );
    final refreshStarted = Completer<void>();
    final allInitial401sSent = Completer<void>();
    final refreshGate = Completer<void>();
    var initialExpiredCount = 0;
    var refreshCalls = 0;

    final adapter = _RecordingAdapter((options, bytes) async {
      final authHeader = options.headers['Authorization'];
      if (options.path == '/auth/refresh') {
        refreshCalls++;
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        await refreshGate.future;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_new',
            refreshToken: 'refresh_new',
          ),
        );
      }
      if (authHeader == 'Bearer access_old') {
        initialExpiredCount++;
        if (initialExpiredCount == 3 && !allInitial401sSent.isCompleted) {
          allInitial401sSent.complete();
        }
        return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
      }
      expect(authHeader, 'Bearer access_new');
      return _okEnvelope({'path': options.path});
    });

    final client = DioApiClient(dio: buildDio(adapter), tokenStore: tokenStore);
    final f1 = client.get('/debts');
    final f2 = client.post(
      '/bills',
      body: {'title': 'B1'},
      idempotencyKey: 'idem-p1',
    );
    final f3 = client.put(
      '/bills/1',
      body: {'title': 'B1-upd'},
      idempotencyKey: 'idem-p2',
    );

    await Future.wait([allInitial401sSent.future, refreshStarted.future]);
    await Future<void>(() {});
    expect(refreshCalls, 1);
    refreshGate.complete();

    final results = await Future.wait([f1, f2, f3]);
    expect(results.map((r) => r.data['path']).toList(), [
      '/debts',
      '/bills',
      '/bills/1',
    ]);
    expect(refreshCalls, 1);
    expect(await tokenStore.readAccessToken(), 'access_new');
    expect(await tokenStore.readRefreshToken(), 'refresh_new');

    final billPostRetries = adapter.requests
        .where((r) =>
            r.options.path == '/bills' &&
            r.options.headers['Authorization'] == 'Bearer access_new')
        .toList();
    expect(billPostRetries.single.options.headers['Idempotency-Key'], 'idem-p1');

    final billPutRetries = adapter.requests
        .where((r) =>
            r.options.path == '/bills/1' &&
            r.options.headers['Authorization'] == 'Bearer access_new')
        .toList();
    expect(billPutRetries.single.options.headers['Idempotency-Key'], 'idem-p2');

    // If retry STILL returns 401 TOKEN_EXPIRED, stop after 1 retry (no loop).
    var loopRefreshCalls = 0;
    var unauthorizedCalls = 0;
    final loopAdapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/refresh') {
        loopRefreshCalls++;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_still_bad',
            refreshToken: 'refresh_still_bad',
          ),
        );
      }
      return _errEnvelope(401, 'TOKEN_EXPIRED', 'Still expired');
    });
    final loopClient = DioApiClient(
      dio: buildDio(loopAdapter),
      tokenStore: tokenStore,
      onUnauthorized: () async => unauthorizedCalls++,
    );
    await expectLater(
      () => loopClient.get('/debts'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.code, 'code', 'TOKEN_EXPIRED'),
      ),
    );
    expect(loopRefreshCalls, 1);
    expect(unauthorizedCalls, 1);
  });

  test('logout during in-flight refresh never resurrects logged-out account',
      () async {
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeTokenPair(
      accessToken: 'access_old',
      refreshToken: 'refresh_old',
    );
    final refreshGate = Completer<void>();
    final refreshStarted = Completer<void>();
    var unauthorizedCalls = 0;

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/refresh') {
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        await refreshGate.future;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_zombie',
            refreshToken: 'refresh_zombie',
          ),
        );
      }
      if (options.path == '/auth/logout') {
        return _okEnvelope({'logged_out': true, 'user_id': 'u_an'});
      }
      return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_old',
          refreshToken: 'refresh_old',
        );

    final client = DioApiClient(
      dio: buildDio(adapter),
      tokenStore: tokenStore,
      onUnauthorized: () async => unauthorizedCalls++,
    );

    final pendingReq = client.get('/users/me');
    await refreshStarted.future;

    // User logs out while /auth/refresh is still pending.
    await container.read(authControllerProvider.notifier).logout();
    refreshGate.complete();

    await expectLater(
      pendingReq,
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
    expect(container.read(sessionProvider).sessionExpired, isFalse);
    expect(unauthorizedCalls, 0);
  });

  test('revoked refresh token expires session and /auth/refresh never self-refreshes',
      () async {
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeTokenPair(
      accessToken: 'access_old',
      refreshToken: 'refresh_revoked',
    );
    var refreshCalls = 0;

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/refresh') {
        refreshCalls++;
        return _errEnvelope(
          401,
          'REFRESH_TOKEN_REVOKED',
          'Refresh token revoked',
        );
      }
      return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_old',
          refreshToken: 'refresh_revoked',
        );

    await expectLater(
      () => container.read(apiClientProvider).get('/bills'),
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    expect(refreshCalls, 1);
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    expect(container.read(sessionProvider).sessionExpired, isTrue);

    // Direct call to /auth/refresh returning 401 TOKEN_EXPIRED must never self-refresh.
    var directUnauthorized = 0;
    var directRefreshCalls = 0;
    final directAdapter = _RecordingAdapter((options, _) async {
      directRefreshCalls++;
      return _errEnvelope(401, 'TOKEN_EXPIRED', 'Expired');
    });
    final directClient = DioApiClient(
      dio: buildDio(directAdapter),
      tokenStore: tokenStore,
      onUnauthorized: () async => directUnauthorized++,
    );
    await expectLater(
      () => directClient.post(
        '/auth/refresh',
        body: {'refresh_token': 'bad'},
        includeAuth: false,
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'TOKEN_EXPIRED')),
    );
    expect(directRefreshCalls, 1);
    expect(directUnauthorized, 0);
  });

  test('network error during refresh keeps tokens and does not expire session',
      () async {
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeTokenPair(
      accessToken: 'access_old',
      refreshToken: 'refresh_valid',
    );
    var unauthorizedCalls = 0;

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/refresh') {
        throw DioException.connectionError(
          reason: 'No internet',
          requestOptions: options,
        );
      }
      return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
    });

    final client = DioApiClient(
      dio: buildDio(adapter),
      tokenStore: tokenStore,
      onUnauthorized: () async => unauthorizedCalls++,
    );

    await expectLater(
      () => client.get('/debts'),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'NETWORK_ERROR')),
    );
    expect(unauthorizedCalls, 0);
    expect(await tokenStore.readAccessToken(), 'access_old');
    expect(await tokenStore.readRefreshToken(), 'refresh_valid');
  });

  test('multipart QR upload and binary QR download retry cleanly after 401 refresh',
      () async {
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeTokenPair(
      accessToken: 'access_expired',
      refreshToken: 'refresh_ok',
    );
    final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);
    var refreshCalls = 0;

    final adapter = _RecordingAdapter((options, _) async {
      final authHeader = options.headers['Authorization'];
      if (options.path == '/auth/refresh') {
        refreshCalls++;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_refreshed',
            refreshToken: 'refresh_rotated',
          ),
        );
      }
      if (authHeader == 'Bearer access_expired') {
        return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
      }
      expect(authHeader, 'Bearer access_refreshed');
      if (options.path == '/users/me/payment-profile/qr') {
        expect(options.headers['Idempotency-Key'], 'qr-idem-99');
        return _okEnvelope({'has_qr': true});
      }
      if (options.path == '/transfers/tr_1/recipient-qr') {
        return ResponseBody.fromBytes(
          pngBytes,
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
          },
        );
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final client = DioApiClient(dio: buildDio(adapter), tokenStore: tokenStore);

    final uploadRes = await client.postMultipart(
      '/users/me/payment-profile/qr',
      fileField: 'file',
      filePath: 'qr.png',
      fileBytes: pngBytes,
      fileName: 'qr.png',
      idempotencyKey: 'qr-idem-99',
    );
    expect(uploadRes.data['has_qr'], isTrue);
    expect(refreshCalls, 1);

    final uploadAttempts = adapter.requests
        .where((r) => r.options.path == '/users/me/payment-profile/qr')
        .toList();
    expect(uploadAttempts.length, 2);
    expect(uploadAttempts[0].bodyBytes.isNotEmpty, isTrue);
    expect(uploadAttempts[1].bodyBytes.isNotEmpty, isTrue);
    expect(
      uploadAttempts[1].options.headers['Idempotency-Key'],
      'qr-idem-99',
    );
    expect(
      utf8.decode(uploadAttempts[1].bodyBytes, allowMalformed: true),
      contains('qr.png'),
    );

    // Expire access token again to verify binary getBytes() also refreshes & retries.
    await tokenStore.writeAccessToken('access_expired');
    final downloaded = await client.getBytes('/transfers/tr_1/recipient-qr');
    expect(downloaded, pngBytes);
    expect(refreshCalls, 2);
  });

  testWidgets(
      '503 EMAIL_DELIVERY_FAILED displays Vietnamese message and allows immediate OTP resend',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    var resendAttempts = 0;

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/login') {
        return _okEnvelope({
          'otp_required': true,
          'challenge': {
            'challenge_id': 'ch_initial',
            'purpose': 'LOGIN',
            'masked_email': 'an***@example.com',
            'expires_in_seconds': 300,
            'resend_after_seconds': 0,
          },
        });
      }
      if (options.path == '/auth/resend-otp') {
        resendAttempts++;
        if (resendAttempts == 1) {
          return _errEnvelope(
            503,
            'EMAIL_DELIVERY_FAILED',
            'Không thể gửi mã xác minh lúc này.',
          );
        }
        return _okEnvelope({
          'challenge_id': 'ch_resent',
          'purpose': 'LOGIN',
          'masked_email': 'an***@example.com',
          'expires_in_seconds': 300,
          'resend_after_seconds': 60,
        });
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/verify-otp',
          builder: (_, __) => const VerifyOtpScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('login-email')), 'an@example.com');
    await t.enterText(
        find.byKey(const Key('login-password')), 'Password123!');
    await t.tap(find.byKey(const Key('login-submit')));
    await t.pumpAndSettle();

    // First resend returns 503 EMAIL_DELIVERY_FAILED -> button stays immediately enabled.
    await t.tap(find.byKey(const Key('otp-resend')));
    await t.pumpAndSettle();
    expect(resendAttempts, 1);
    expect(
      find.text(
        'Không thể gửi mã xác minh qua email lúc này. Bạn có thể bấm gửi lại ngay.',
      ),
      findsOneWidget,
    );
    expect(find.text('Gửi lại mã'), findsOneWidget);

    // Immediate retry succeeds and updates challenge_id.
    await t.tap(find.byKey(const Key('otp-resend')));
    await t.pumpAndSettle();
    expect(resendAttempts, 2);
    expect(
      container.read(authControllerProvider).pendingChallenge?.challengeId,
      'ch_resent',
    );
  });

  test(
      'logout invalidates in-flight refresh immediately even while POST /auth/logout is pending',
      () async {
    final tokenStore = InMemoryTokenStore();
    final refreshStarted = Completer<void>();
    final refreshGate = Completer<void>();
    final logoutStarted = Completer<void>();
    final logoutGate = Completer<void>();
    var unauthorizedCalls = 0;

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/refresh') {
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        await refreshGate.future;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_zombie',
            refreshToken: 'refresh_zombie',
          ),
        );
      }
      if (options.path == '/auth/logout') {
        if (!logoutStarted.isCompleted) logoutStarted.complete();
        await logoutGate.future;
        return _okEnvelope({'logged_out': true, 'user_id': 'u_an'});
      }
      return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_old',
          refreshToken: 'refresh_old',
        );

    final client = DioApiClient(
      dio: buildDio(adapter),
      tokenStore: tokenStore,
      onUnauthorized: () async => unauthorizedCalls++,
    );

    final pendingReq = client.get('/debts');
    await refreshStarted.future;

    // Start logout and wait until /auth/logout is pending (clearAccessToken not yet called).
    final pendingLogout = container.read(authControllerProvider.notifier).logout();
    await logoutStarted.future;

    // Refresh finishes while /auth/logout is still in flight -> must be rejected by epoch bump.
    refreshGate.complete();
    await expectLater(
      pendingReq,
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    expect(await tokenStore.readAccessToken(), isNot('access_zombie'));
    expect(await tokenStore.readRefreshToken(), isNot('refresh_zombie'));

    logoutGate.complete();
    await pendingLogout;

    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
    expect(container.read(sessionProvider).sessionExpired, isFalse);
    expect(unauthorizedCalls, 0);
  });

  test(
      'restoreSession does not authenticate if logout happens while GET /users/me is in flight',
      () async {
    final tokenStore = InMemoryTokenStore();
    final meStarted = Completer<void>();
    final meGate = Completer<void>();

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/users/me') {
        if (!meStarted.isCompleted) meStarted.complete();
        await meGate.future;
        return _okEnvelope(_userJson());
      }
      if (options.path == '/auth/logout') {
        return _okEnvelope({'logged_out': true, 'user_id': 'u_an'});
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await tokenStore.writeTokenPair(
      accessToken: 'access_boot',
      refreshToken: 'refresh_boot',
    );

    final auth = container.read(authControllerProvider.notifier);
    final pendingRestore = auth.restoreSession();
    await meStarted.future;

    await auth.logout();
    meGate.complete();

    expect(await pendingRestore, isFalse);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
  });

  test(
      'account switch during A refresh never retries A with B token or touches B session',
      () async {
    final tokenStore = InMemoryTokenStore();
    final aRefreshCompleted = Completer<void>();
    var unauthorizedCalls = 0;
    final sentDebtHeaders = <String?>[];

    final adapter = _RecordingAdapter((options, _) async {
      final authHeader = options.headers['Authorization'] as String?;
      if (options.path == '/debts') {
        sentDebtHeaders.add(authHeader);
        if (authHeader == 'Bearer access_A1') {
          return _errEnvelope(401, 'TOKEN_EXPIRED', 'A expired');
        }
        return _okEnvelope({'owner': authHeader});
      }
      if (options.path == '/auth/refresh') {
        final res = _okEnvelope(
          _tokenPayload(
            accessToken: 'access_A2',
            refreshToken: 'refresh_A2',
            id: 'u_an',
            email: 'an@example.com',
            displayName: 'An',
          ),
        );
        // Simulate Account B logging in right after A's refresh response returns
        // (and before A can write/retry).
        if (!aRefreshCompleted.isCompleted) {
          aRefreshCompleted.complete();
        }
        return res;
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_A1',
          refreshToken: 'refresh_A1',
        );

    final client = DioApiClient(
      dio: buildDio(adapter),
      tokenStore: tokenStore,
      onUnauthorized: () async => unauthorizedCalls++,
    );

    final reqA = client.get('/debts');
    // Immediately switch to Account B while A's refresh is in flight.
    await aRefreshCompleted.future;
    final switched = await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'access_B1',
          refreshToken: 'refresh_B1',
        );
    expect(switched, isTrue);

    await expectLater(
      reqA,
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    expect(sentDebtHeaders, ['Bearer access_A1']);
    expect(sentDebtHeaders, isNot(contains('Bearer access_B1')));
    expect(container.read(sessionProvider).userId, 'u_binh');
    expect(container.read(sessionProvider).sessionExpired, isFalse);
    expect(await tokenStore.readAccessToken(), 'access_B1');
    expect(await tokenStore.readRefreshToken(), 'refresh_B1');
    expect(unauthorizedCalls, 0);
  });

  test(
      'stale A responses (revoked refresh, restore 401, slow logout, slow login) never wipe or overwrite B',
      () async {
    // (a) A's revoked refresh 401 arrives after B logged in.
    {
      final tokenStore = InMemoryTokenStore();
      final refreshStarted = Completer<void>();
      final refreshGate = Completer<void>();
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/refresh') {
          if (!refreshStarted.isCompleted) refreshStarted.complete();
          await refreshGate.future;
          return _errEnvelope(401, 'REFRESH_TOKEN_REVOKED', 'Revoked');
        }
        return _errEnvelope(401, 'TOKEN_EXPIRED', 'Expired');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );

      final reqA = container.read(apiClientProvider).get('/bills');
      await refreshStarted.future;

      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_binh',
            displayName: 'Bình',
            email: 'binh@example.com',
            accessToken: 'access_B1',
            refreshToken: 'refresh_B1',
          );
      refreshGate.complete();

      await expectLater(reqA, throwsA(isA<ApiError>()));
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(container.read(sessionProvider).sessionExpired, isFalse);
      expect(await tokenStore.readAccessToken(), 'access_B1');
      expect(await tokenStore.readRefreshToken(), 'refresh_B1');
    }

    // (b) A's restoreSession() gets 401 after B logged in.
    {
      final tokenStore = InMemoryTokenStore();
      final meStarted = Completer<void>();
      final meGate = Completer<void>();
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/users/me') {
          if (!meStarted.isCompleted) meStarted.complete();
          await meGate.future;
          return _errEnvelope(401, 'UNAUTHORIZED', 'Invalid token');
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      await tokenStore.writeTokenPair(
        accessToken: 'access_A1',
        refreshToken: 'refresh_A1',
      );
      final restoreA =
          container.read(authControllerProvider.notifier).restoreSession();
      await meStarted.future;

      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_binh',
            displayName: 'Bình',
            email: 'binh@example.com',
            accessToken: 'access_B1',
            refreshToken: 'refresh_B1',
          );
      meGate.complete();

      expect(await restoreA, isFalse);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(container.read(authControllerProvider).sessionExpiredNotice, isFalse);
      expect(await tokenStore.readAccessToken(), 'access_B1');
    }

    // (c) A's slow logout finishes after B logged in.
    {
      final tokenStore = InMemoryTokenStore();
      final logoutStarted = Completer<void>();
      final logoutGate = Completer<void>();
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/logout') {
          if (!logoutStarted.isCompleted) logoutStarted.complete();
          await logoutGate.future;
          return _okEnvelope({'logged_out': true, 'user_id': 'u_an'});
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );

      final logoutA = container.read(authControllerProvider.notifier).logout();
      await logoutStarted.future;

      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_binh',
            displayName: 'Bình',
            email: 'binh@example.com',
            accessToken: 'access_B1',
            refreshToken: 'refresh_B1',
          );
      logoutGate.complete();
      await logoutA;

      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(await tokenStore.readAccessToken(), 'access_B1');
      expect(await tokenStore.readRefreshToken(), 'refresh_B1');
    }

    // (d) A's slow trusted login finishes after B logged in.
    {
      final tokenStore = InMemoryTokenStore();
      final loginAStarted = Completer<void>();
      final loginAGate = Completer<void>();
      final adapter = _RecordingAdapter((options, bytes) async {
        if (options.path == '/auth/login') {
          final body = _decodeJsonBody(options, bytes);
          if (body['email'] == 'an@example.com') {
            if (!loginAStarted.isCompleted) loginAStarted.complete();
            await loginAGate.future;
            return _okEnvelope(
              _tokenPayload(
                accessToken: 'access_A_late',
                refreshToken: 'refresh_A_late',
                id: 'u_an',
                email: 'an@example.com',
                displayName: 'An',
                includeOtpFalse: true,
              ),
            );
          }
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B_win',
              refreshToken: 'refresh_B_win',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      final auth = container.read(authControllerProvider.notifier);

      final pendingLoginA =
          auth.login(email: 'an@example.com', password: 'Password123!');
      await loginAStarted.future;

      expect(
        await auth.login(email: 'binh@example.com', password: 'Password123!'),
        isTrue,
      );
      expect(container.read(sessionProvider).userId, 'u_binh');

      loginAGate.complete();
      expect(await pendingLoginA, isFalse);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(await tokenStore.readAccessToken(), 'access_B_win');
      expect(await tokenStore.readRefreshToken(), 'refresh_B_win');
    }
  });

  test(
      'multipart upload started under A never dispatches with B token if account switches before send',
      () async {
    final tokenStore = InMemoryTokenStore();
    final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);
    final refreshStarted = Completer<void>();
    final refreshGate = Completer<void>();
    final sentAuthHeaders = <String?>[];

    final adapter = _RecordingAdapter((options, _) async {
      final authHeader = options.headers['Authorization'] as String?;
      if (options.path == '/auth/refresh') {
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        await refreshGate.future;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_A2',
            refreshToken: 'refresh_A2',
            id: 'u_an',
            email: 'an@example.com',
            displayName: 'An',
          ),
        );
      }
      if (options.path == '/users/me/payment-profile/qr') {
        sentAuthHeaders.add(authHeader);
        return _errEnvelope(401, 'TOKEN_EXPIRED', 'Expired');
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_A1',
          refreshToken: 'refresh_A1',
        );

    final pendingUpload = container.read(apiClientProvider).postMultipart(
          '/users/me/payment-profile/qr',
          fileField: 'file',
          filePath: 'qr.png',
          fileBytes: pngBytes,
          fileName: 'qr.png',
          idempotencyKey: 'qr-switch-1',
        );
    await refreshStarted.future;

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'access_B1',
          refreshToken: 'refresh_B1',
        );
    refreshGate.complete();

    await expectLater(pendingUpload, throwsA(isA<ApiError>()));
    expect(sentAuthHeaders, ['Bearer access_A1']);
    expect(container.read(sessionProvider).userId, 'u_binh');
    expect(await tokenStore.readAccessToken(), 'access_B1');
  });

  test(
      'rotated token pair is preserved when retry goes offline (mutation & restoreSession)',
      () async {
    // Case 1: Mutating POST refreshes (access_1, refresh_1) -> (access_2, refresh_2),
    // retry hits connectionError -> throws NetworkUncertainException and keeps rotated pair.
    {
      final tokenStore = InMemoryTokenStore();
      await tokenStore.writeTokenPair(
        accessToken: 'access_1',
        refreshToken: 'refresh_1',
      );
      var unauthorizedCalls = 0;

      final adapter = _RecordingAdapter((options, _) async {
        final authHeader = options.headers['Authorization'];
        if (options.path == '/auth/refresh') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_2',
              refreshToken: 'refresh_2',
            ),
          );
        }
        if (options.path == '/bills') {
          if (authHeader == 'Bearer access_1') {
            return _errEnvelope(401, 'TOKEN_EXPIRED', 'Expired');
          }
          expect(authHeader, 'Bearer access_2');
          throw DioException.connectionError(
            reason: 'Went offline before retry reached server',
            requestOptions: options,
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final client = DioApiClient(
        dio: buildDio(adapter),
        tokenStore: tokenStore,
        onUnauthorized: () async => unauthorizedCalls++,
      );

      await expectLater(
        () => client.post(
          '/bills',
          body: {'title': 'Offline retry'},
          idempotencyKey: 'idem-offline-1',
        ),
        throwsA(
          isA<NetworkUncertainException>()
              .having((e) => e.idempotencyKey, 'idempotencyKey', 'idem-offline-1'),
        ),
      );
      expect(unauthorizedCalls, 0);
      expect(await tokenStore.readAccessToken(), 'access_2');
      expect(await tokenStore.readRefreshToken(), 'refresh_2');
    }

    // Case 2: restoreSession() refreshes (access_1, refresh_1) -> (access_2, refresh_2),
    // retry of GET /users/me goes offline -> restores cached offline session WITHOUT
    // overwriting TokenStore back to stale access_1.
    {
      final tokenStore = InMemoryTokenStore();
      await tokenStore.writeTokenPair(
        accessToken: 'access_1',
        refreshToken: 'refresh_1',
      );
      await tokenStore.writeCachedUser(
        const CachedSessionUser(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
        ),
      );

      final adapter = _RecordingAdapter((options, _) async {
        final authHeader = options.headers['Authorization'];
        if (options.path == '/auth/refresh') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_2',
              refreshToken: 'refresh_2',
            ),
          );
        }
        if (options.path == '/users/me') {
          if (authHeader == 'Bearer access_1') {
            return _errEnvelope(401, 'TOKEN_EXPIRED', 'Expired');
          }
          expect(authHeader, 'Bearer access_2');
          throw DioException.connectionError(
            reason: 'Offline during retry',
            requestOptions: options,
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      final restored = await container
          .read(authControllerProvider.notifier)
          .restoreSession();

      expect(restored, isTrue);
      expect(container.read(sessionProvider).isAuthenticated, isTrue);
      expect(container.read(sessionProvider).isNetworkOffline, isTrue);
      expect(await tokenStore.readAccessToken(), 'access_2');
      expect(await tokenStore.readRefreshToken(), 'refresh_2');
    }
  });

  test(
      'request A started during pending login B or verifyOtp B never retries with B token',
      () async {
    // Subcase (a): A's request starts while B's trusted /auth/login is pending.
    {
      final tokenStore = InMemoryTokenStore();
      final loginBStarted = Completer<void>();
      final loginBGate = Completer<void>();
      final reqAStarted = Completer<void>();
      final reqAGate = Completer<void>();
      final debtAuthHeaders = <String?>[];
      var refreshCalls = 0;

      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          if (!loginBStarted.isCompleted) loginBStarted.complete();
          await loginBGate.future;
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B1',
              refreshToken: 'refresh_B1',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        if (options.path == '/debts') {
          debtAuthHeaders.add(options.headers['Authorization'] as String?);
          if (!reqAStarted.isCompleted) reqAStarted.complete();
          await reqAGate.future;
          return _errEnvelope(401, 'TOKEN_EXPIRED', 'A expired');
        }
        if (options.path == '/auth/refresh') {
          refreshCalls++;
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_unexpected',
              refreshToken: 'refresh_unexpected',
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );

      final auth = container.read(authControllerProvider.notifier);
      final loginBFuture =
          auth.login(email: 'binh@example.com', password: 'Password123!');
      await loginBStarted.future;

      // Request A starts during B's pending login (while access_A1 is still stored).
      final reqAFuture = container.read(apiClientProvider).get('/debts');
      await reqAStarted.future;
      expect(debtAuthHeaders, ['Bearer access_A1']);

      // B login commits before A gets 401 TOKEN_EXPIRED.
      loginBGate.complete();
      expect(await loginBFuture, isTrue);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(await tokenStore.readAccessToken(), 'access_B1');

      reqAGate.complete();
      await expectLater(
        reqAFuture,
        throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(debtAuthHeaders, ['Bearer access_A1']);
      expect(refreshCalls, 0);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(container.read(sessionProvider).sessionExpired, isFalse);
      expect(await tokenStore.readAccessToken(), 'access_B1');
      expect(await tokenStore.readRefreshToken(), 'refresh_B1');
    }

    // Subcase (b): A's request starts while B's /auth/verify-otp is pending.
    {
      final tokenStore = InMemoryTokenStore();
      final verifyBStarted = Completer<void>();
      final verifyBGate = Completer<void>();
      final reqAStarted = Completer<void>();
      final reqAGate = Completer<void>();
      final debtAuthHeaders = <String?>[];
      var refreshCalls = 0;

      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope({
            'otp_required': true,
            'challenge': {
              'challenge_id': 'ch_B',
              'purpose': 'LOGIN',
              'masked_email': 'bi***@example.com',
              'expires_in_seconds': 300,
              'resend_after_seconds': 60,
            },
          });
        }
        if (options.path == '/auth/verify-otp') {
          if (!verifyBStarted.isCompleted) verifyBStarted.complete();
          await verifyBGate.future;
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B_otp',
              refreshToken: 'refresh_B_otp',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
            ),
          );
        }
        if (options.path == '/debts') {
          debtAuthHeaders.add(options.headers['Authorization'] as String?);
          if (!reqAStarted.isCompleted) reqAStarted.complete();
          await reqAGate.future;
          return _errEnvelope(401, 'TOKEN_EXPIRED', 'A expired');
        }
        if (options.path == '/auth/refresh') {
          refreshCalls++;
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_unexpected',
              refreshToken: 'refresh_unexpected',
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );

      final auth = container.read(authControllerProvider.notifier);
      expect(
        await auth.login(email: 'binh@example.com', password: 'Password123!'),
        isTrue,
      );
      final verifyBFuture = auth.verifyOtp('123456');
      await verifyBStarted.future;

      final reqAFuture = container.read(apiClientProvider).get('/debts');
      await reqAStarted.future;
      expect(debtAuthHeaders, ['Bearer access_A1']);

      verifyBGate.complete();
      expect(await verifyBFuture, isTrue);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(await tokenStore.readAccessToken(), 'access_B_otp');

      reqAGate.complete();
      await expectLater(
        reqAFuture,
        throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(debtAuthHeaders, ['Bearer access_A1']);
      expect(refreshCalls, 0);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(container.read(sessionProvider).sessionExpired, isFalse);
      expect(await tokenStore.readAccessToken(), 'access_B_otp');
      expect(await tokenStore.readRefreshToken(), 'refresh_B_otp');
    }
  });

  test(
      'refresh A started during pending login B never overwrites B tokens or retries A',
      () async {
    final tokenStore = InMemoryTokenStore();
    final loginBStarted = Completer<void>();
    final loginBGate = Completer<void>();
    final refreshAStarted = Completer<void>();
    final refreshAGate = Completer<void>();
    final debtAuthHeaders = <String?>[];
    String? refreshRequestToken;

    final adapter = _RecordingAdapter((options, bytes) async {
      if (options.path == '/auth/login') {
        if (!loginBStarted.isCompleted) loginBStarted.complete();
        await loginBGate.future;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_B1',
            refreshToken: 'refresh_B1',
            id: 'u_binh',
            email: 'binh@example.com',
            displayName: 'Bình',
            includeOtpFalse: true,
          ),
        );
      }
      if (options.path == '/debts') {
        debtAuthHeaders.add(options.headers['Authorization'] as String?);
        return _errEnvelope(401, 'TOKEN_EXPIRED', 'A expired');
      }
      if (options.path == '/auth/refresh') {
        final body = _decodeJsonBody(options, bytes);
        refreshRequestToken = body['refresh_token'] as String?;
        if (!refreshAStarted.isCompleted) refreshAStarted.complete();
        await refreshAGate.future;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_A2',
            refreshToken: 'refresh_A2',
            id: 'u_an',
            email: 'an@example.com',
            displayName: 'An',
          ),
        );
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_A1',
          refreshToken: 'refresh_A1',
        );

    final auth = container.read(authControllerProvider.notifier);
    final loginBFuture =
        auth.login(email: 'binh@example.com', password: 'Password123!');
    await loginBStarted.future;

    // A's request gets 401 and begins refreshing with refresh_A1 during B's pending login.
    final reqAFuture = container.read(apiClientProvider).get('/debts');
    await refreshAStarted.future;
    expect(refreshRequestToken, 'refresh_A1');

    // B's login completes and commits B's token pair.
    loginBGate.complete();
    expect(await loginBFuture, isTrue);
    expect(container.read(sessionProvider).userId, 'u_binh');
    expect(await tokenStore.readAccessToken(), 'access_B1');
    expect(await tokenStore.readRefreshToken(), 'refresh_B1');

    // A's stale refresh returns (access_A2, refresh_A2) after B logged in.
    refreshAGate.complete();
    await expectLater(
      reqAFuture,
      throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    expect(debtAuthHeaders, ['Bearer access_A1']);
    expect(container.read(sessionProvider).userId, 'u_binh');
    expect(container.read(sessionProvider).sessionExpired, isFalse);
    expect(await tokenStore.readAccessToken(), 'access_B1');
    expect(await tokenStore.readRefreshToken(), 'refresh_B1');
  });

  test(
      'slow logout A awaiting clearForUser never wipes B OTP challenge or blocks verifyOtp B',
      () async {
    final tokenStore = InMemoryTokenStore();
    final delayedCache = _DelayedAccountReadCacheStore();

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/logout') {
        return _okEnvelope({'logged_out': true, 'user_id': 'u_an'});
      }
      if (options.path == '/auth/login') {
        return _okEnvelope({
          'otp_required': true,
          'challenge': {
            'challenge_id': 'ch_B_during_logout',
            'purpose': 'LOGIN',
            'masked_email': 'bi***@example.com',
            'expires_in_seconds': 300,
            'resend_after_seconds': 60,
          },
        });
      }
      if (options.path == '/auth/verify-otp') {
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_B_otp',
            refreshToken: 'refresh_B_otp',
            id: 'u_binh',
            email: 'binh@example.com',
            displayName: 'Bình',
          ),
        );
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        tokenStoreProvider.overrideWithValue(tokenStore),
        dioProvider.overrideWithValue(buildDio(adapter)),
        accountReadCacheProvider.overrideWithValue(delayedCache),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_A1',
          refreshToken: 'refresh_A1',
        );
    container.read(notificationControllerProvider.notifier).state =
        NotificationsState(
      items: [
        NotificationItemDto.fromJson({
          'id': 'n_an',
          'event_type': 'BILL_CONFIRMED',
          'resource_type': 'BILL',
          'resource_id': 'b1',
          'title': 'Thông báo của An',
          'body': 'Chi tiết',
          'is_read': false,
          'created_at': '2026-12-29T12:00:00Z',
        }),
      ],
    );

    final auth = container.read(authControllerProvider.notifier);
    final logoutAFuture = auth.logout();
    await delayedCache.started.future;

    // A's session and UI notifications are already cleared while clearForUser awaits.
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
    expect(container.read(notificationControllerProvider).items, isEmpty);

    // B logs in and receives an OTP challenge while logout A is suspended in clearForUser.
    expect(
      await auth.login(email: 'binh@example.com', password: 'Password123!'),
      isTrue,
    );
    expect(
      container.read(authControllerProvider).pendingChallenge?.challengeId,
      'ch_B_during_logout',
    );

    // Logout A finishes its finally block -> must NOT wipe B's OTP challenge.
    delayedCache.gate.complete();
    await logoutAFuture;

    expect(delayedCache.clearedUsers, ['u_an']);
    expect(
      container.read(authControllerProvider).pendingChallenge?.challengeId,
      'ch_B_during_logout',
    );
    expect(container.read(authControllerProvider).isLoading, isFalse);

    // B can complete OTP verification cleanly.
    expect(await auth.verifyOtp('123456'), isTrue);
    expect(container.read(sessionProvider).userId, 'u_binh');
    expect(await tokenStore.readAccessToken(), 'access_B_otp');
    expect(await tokenStore.readRefreshToken(), 'refresh_B_otp');
  });

  test(
      'writeSession failure clears credentials, prevents session A + token B, and resets loading',
      () async {
    // 1. Unauthenticated trusted login fails on writeSession.
    {
      final tokenStore = _FailingWriteSessionTokenStore()
        ..failWriteSession = true;
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B1',
              refreshToken: 'refresh_B1',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container =
          buildContainer(tokenStore: tokenStore, adapter: adapter);
      final auth = container.read(authControllerProvider.notifier);

      expect(
        await auth.login(email: 'binh@example.com', password: 'Password123!'),
        isFalse,
      );
      final authState = container.read(authControllerProvider);
      expect(authState.isLoading, isFalse);
      expect(authState.errorCode, 'UNKNOWN_ERROR');
      expect(authState.errorMessage, isNotNull);
      expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
      expect(await tokenStore.readCachedUser(), isNull);
    }

    // 2. Account switch (A -> B) via trusted login fails on writeSession.
    {
      final tokenStore = _FailingWriteSessionTokenStore();
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B_switch',
              refreshToken: 'refresh_B_switch',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container =
          buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );
      container.read(notificationControllerProvider.notifier).state =
          NotificationsState(
        items: [
          NotificationItemDto.fromJson({
            'id': 'n_an_before_fail',
            'event_type': 'BILL_CONFIRMED',
            'resource_type': 'BILL',
            'resource_id': 'b1',
            'title': 'Thông báo của An',
            'body': 'Chi tiết',
            'is_read': false,
            'created_at': '2026-12-29T12:00:00Z',
          }),
        ],
      );

      tokenStore.failWriteSession = true;
      final auth = container.read(authControllerProvider.notifier);

      expect(
        await auth.login(email: 'binh@example.com', password: 'Password123!'),
        isFalse,
      );
      final authState = container.read(authControllerProvider);
      expect(authState.isLoading, isFalse);
      expect(authState.errorCode, 'UNKNOWN_ERROR');
      expect(authState.errorMessage, isNotNull);
      expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(container.read(sessionProvider).userId, isNull);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
      expect(await tokenStore.readCachedUser(), isNull);
      expect(container.read(notificationControllerProvider).items, isEmpty);
    }

    // 3. Account switch (A -> B) via verifyOtp fails on writeSession, then retry succeeds.
    {
      final tokenStore = _FailingWriteSessionTokenStore();
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope({
            'otp_required': true,
            'challenge': {
              'challenge_id': 'ch_B_storage_fail',
              'purpose': 'LOGIN',
              'masked_email': 'bi***@example.com',
              'expires_in_seconds': 300,
              'resend_after_seconds': 60,
            },
          });
        }
        if (options.path == '/auth/verify-otp') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B_otp',
              refreshToken: 'refresh_B_otp',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container =
          buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );

      final auth = container.read(authControllerProvider.notifier);
      expect(
        await auth.login(email: 'binh@example.com', password: 'Password123!'),
        isTrue,
      );

      tokenStore.failWriteSession = true;
      expect(await auth.verifyOtp('123456'), isFalse);
      final failedState = container.read(authControllerProvider);
      expect(failedState.isLoading, isFalse);
      expect(failedState.errorCode, 'UNKNOWN_ERROR');
      expect(failedState.errorMessage, isNotNull);
      expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(container.read(sessionProvider).userId, isNull);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
      expect(await tokenStore.readCachedUser(), isNull);

      tokenStore.failWriteSession = false;
      expect(await auth.verifyOtp('123456'), isTrue);
      final recoveredState = container.read(authControllerProvider);
      expect(recoveredState.isLoading, isFalse);
      expect(recoveredState.errorCode, isNull);
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(await tokenStore.readAccessToken(), 'access_B_otp');
      expect(await tokenStore.readRefreshToken(), 'refresh_B_otp');
    }
  });

  test(
      'SecureTokenStore interrupted B write by failing C rolls back atomically so offline restore never yields B+A',
      () async {
    final fakeStorage = _FakeFlutterSecureStorage();
    final tokenStore = SecureTokenStore(storage: fakeStorage);
    final adapter = _RecordingAdapter((options, bytes) async {
      if (options.path == '/auth/login') {
        final body = _decodeJsonBody(options, bytes);
        if (body['email'] == 'binh@example.com') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B1',
              refreshToken: 'refresh_B1',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        return _errEnvelope(401, 'INVALID_CREDENTIALS', 'Wrong password');
      }
      if (options.path == '/users/me') {
        throw DioException.connectionError(
          reason: 'Offline cold start',
          requestOptions: options,
        );
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_A1',
          refreshToken: 'refresh_A1',
        );

    // Pause B inside FlutterSecureStorage.write AFTER writing {B} to the map.
    fakeStorage.pauseNextSessionWrite = true;
    final auth = container.read(authControllerProvider.notifier);
    final loginBFuture =
        auth.login(email: 'binh@example.com', password: 'Password123!');
    await fakeStorage.sessionWriteStarted.future;

    // While B is suspended mid-write, C attempts login and FAILS.
    expect(
      await auth.login(email: 'chi@example.com', password: 'wrong'),
      isFalse,
    );
    expect(
      container.read(authControllerProvider).errorCode,
      'INVALID_CREDENTIALS',
    );

    // Resume B's write -> SecureTokenStore rolls back to snapshot {A}.
    fakeStorage.sessionWriteGate.complete();
    expect(await loginBFuture, isFalse);

    expect(container.read(sessionProvider).userId, 'u_an');
    expect(await tokenStore.readAccessToken(), 'access_A1');
    expect(await tokenStore.readRefreshToken(), 'refresh_A1');
    expect((await tokenStore.readCachedUser())?.userId, 'u_an');

    // Simulate cold restart with a fresh SecureTokenStore + offline restoreSession().
    final restartedStore = SecureTokenStore(storage: fakeStorage);
    final restartedContainer =
        buildContainer(tokenStore: restartedStore, adapter: adapter);
    final restored = await restartedContainer
        .read(authControllerProvider.notifier)
        .restoreSession();

    expect(restored, isTrue);
    expect(restartedContainer.read(sessionProvider).userId, 'u_an');
    expect(restartedContainer.read(sessionProvider).isNetworkOffline, isTrue);
    expect(await restartedStore.readAccessToken(), 'access_A1');
    expect(await restartedStore.readRefreshToken(), 'refresh_A1');
    expect((await restartedStore.readCachedUser())?.userId, 'u_an');
  });

  test(
      'SecureTokenStore blocks mid-write request with SESSION_CHANGED and never sends B token under A identity',
      () async {
    final fakeStorage = _FakeFlutterSecureStorage();
    final tokenStore = SecureTokenStore(storage: fakeStorage);
    final debtAuthHeaders = <String?>[];

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/login') {
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_B1',
            refreshToken: 'refresh_B1',
            id: 'u_binh',
            email: 'binh@example.com',
            displayName: 'Bình',
            includeOtpFalse: true,
          ),
        );
      }
      if (options.path == '/debts') {
        debtAuthHeaders.add(options.headers['Authorization'] as String?);
        return _okEnvelope({'ok': true});
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_A1',
          refreshToken: 'refresh_A1',
        );

    fakeStorage.pauseNextSessionWrite = true;
    final auth = container.read(authControllerProvider.notifier);
    final loginBFuture =
        auth.login(email: 'binh@example.com', password: 'Password123!');
    await fakeStorage.sessionWriteStarted.future;

    // Session is still A while SecureTokenStore write of B is suspended in _opQueue.
    expect(container.read(sessionProvider).userId, 'u_an');
    final reqMidWrite = container.read(apiClientProvider).get('/debts');

    // Release B's write -> B commits synchronously with epoch bump.
    fakeStorage.sessionWriteGate.complete();
    expect(await loginBFuture, isTrue);

    await expectLater(
      reqMidWrite,
      throwsA(
        isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
      ),
    );
    expect(debtAuthHeaders, isEmpty);
    expect(container.read(sessionProvider).userId, 'u_binh');

    // Subsequent request under B dispatches cleanly with token B.
    await container.read(apiClientProvider).get('/debts');
    expect(debtAuthHeaders, ['Bearer access_B1']);
  });

  test(
      'SecureTokenStore PlatformException on write during login/verifyOtp cleans credentials and resets loading',
      () async {
    // 1. Unauthenticated trusted login throws PlatformException on storage write.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      final tokenStore = SecureTokenStore(storage: fakeStorage);
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B1',
              refreshToken: 'refresh_B1',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container =
          buildContainer(tokenStore: tokenStore, adapter: adapter);
      fakeStorage.failNextSessionWrite = true;
      expect(
        await container
            .read(authControllerProvider.notifier)
            .login(email: 'binh@example.com', password: 'Password123!'),
        isFalse,
      );
      expect(container.read(authControllerProvider).isLoading, isFalse);
      expect(container.read(authControllerProvider).errorCode, 'UNKNOWN_ERROR');
      expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
      expect(await tokenStore.readCachedUser(), isNull);
    }

    // 2. Account switch A -> B via verifyOtp throws PlatformException on storage write.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      final tokenStore = SecureTokenStore(storage: fakeStorage);
      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope({
            'otp_required': true,
            'challenge': {
              'challenge_id': 'ch_B_plat',
              'purpose': 'LOGIN',
              'masked_email': 'bi***@example.com',
              'expires_in_seconds': 300,
              'resend_after_seconds': 60,
            },
          });
        }
        if (options.path == '/auth/verify-otp') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B_plat',
              refreshToken: 'refresh_B_plat',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final container =
          buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'access_A1',
            refreshToken: 'refresh_A1',
          );

      final auth = container.read(authControllerProvider.notifier);
      expect(
        await auth.login(email: 'binh@example.com', password: 'Password123!'),
        isTrue,
      );
      fakeStorage.failNextSessionWrite = true;
      expect(await auth.verifyOtp('123456'), isFalse);
      expect(container.read(authControllerProvider).isLoading, isFalse);
      expect(container.read(authControllerProvider).errorCode, 'UNKNOWN_ERROR');
      expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(container.read(sessionProvider).userId, isNull);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
      expect(await tokenStore.readCachedUser(), isNull);
    }
  });

  test(
      'voluntary logout with expired JWT never refreshes or shows session expired notice',
      () async {
    final tokenStore = InMemoryTokenStore();
    var refreshCalls = 0;

    final adapter = _RecordingAdapter((options, _) async {
      if (options.path == '/auth/refresh') {
        refreshCalls++;
        return _okEnvelope(
          _tokenPayload(
            accessToken: 'access_should_not_refresh',
            refreshToken: 'refresh_should_not_refresh',
          ),
        );
      }
      if (options.path.startsWith('/devices/fcm-token') ||
          options.path == '/auth/logout') {
        return _errEnvelope(401, 'TOKEN_EXPIRED', 'Token expired');
      }
      throw StateError('Unexpected path: ${options.path}');
    });

    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        tokenStoreProvider.overrideWithValue(tokenStore),
        dioProvider.overrideWithValue(buildDio(adapter)),
        pushMessagingGatewayProvider
            .overrideWithValue(const _FakePushGateway('fcm_tok_123')),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'access_expired',
          refreshToken: 'refresh_valid',
        );

    await container.read(authControllerProvider.notifier).logout();

    expect(refreshCalls, 0);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
    expect(container.read(sessionProvider).sessionExpired, isFalse);
    expect(container.read(authControllerProvider).sessionExpiredNotice, isFalse);
    expect(container.read(authControllerProvider).isLoading, isFalse);
    expect(await tokenStore.readAccessToken(), isNull);
    expect(await tokenStore.readRefreshToken(), isNull);
    expect(await tokenStore.readCachedUser(), isNull);
  });

  test(
      'interrupted logout or failed legacy delete never resurrects legacy account keys on offline cold start',
      () async {
    final legacyUserA = jsonEncode({
      'user_id': 'u_an',
      'display_name': 'An',
      'email': 'an@example.com',
    });
    final sessionB = jsonEncode({
      'access_token': 'access_B1',
      'refresh_token': 'refresh_B1',
      'user': {
        'user_id': 'u_binh',
        'display_name': 'Bình',
        'email': 'binh@example.com',
      },
    });

    // 1. Logout paused between clearing exma_session_v1 and deleting legacy keys.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      fakeStorage.values['exma_access_token'] = 'access_A_legacy';
      fakeStorage.values['exma_refresh_token'] = 'refresh_A_legacy';
      fakeStorage.values['exma_cached_session_user'] = legacyUserA;
      fakeStorage.values['exma_session_v1'] = sessionB;

      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/logout') {
          return _okEnvelope({'logged_out': true, 'user_id': 'u_binh'});
        }
        if (options.path == '/users/me') {
          throw DioException.connectionError(
            reason: 'Offline cold start',
            requestOptions: options,
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final tokenStore = SecureTokenStore(storage: fakeStorage);
      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      fakeStorage.pauseBeforeLegacyDeletes = true;

      final logoutFuture =
          container.read(authControllerProvider.notifier).logout();
      await fakeStorage.legacyDeleteStarted.future;

      // Simulate cold offline restart while legacy keys are still on disk.
      final restartedStore = SecureTokenStore(storage: fakeStorage);
      final restartedContainer =
          buildContainer(tokenStore: restartedStore, adapter: adapter);
      final restored = await restartedContainer
          .read(authControllerProvider.notifier)
          .restoreSession();

      expect(restored, isFalse);
      expect(
        restartedContainer.read(sessionProvider).mode,
        AppMode.unauthenticated,
      );
      expect(await restartedStore.readAccessToken(), isNull);
      expect(await restartedStore.readRefreshToken(), isNull);
      expect(await restartedStore.readCachedUser(), isNull);

      fakeStorage.legacyDeleteGate.complete();
      await logoutFuture;
      expect(fakeStorage.values['exma_access_token'], isNull);
      expect(fakeStorage.values['exma_refresh_token'], isNull);
      expect(fakeStorage.values['exma_cached_session_user'], isNull);
    }

    // 2. Legacy key deletion throws PlatformException during logout.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      fakeStorage.values['exma_access_token'] = 'access_A_legacy';
      fakeStorage.values['exma_refresh_token'] = 'refresh_A_legacy';
      fakeStorage.values['exma_cached_session_user'] = legacyUserA;
      fakeStorage.values['exma_session_v1'] = sessionB;
      fakeStorage.failLegacyDeletes = true;

      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/logout') {
          return _okEnvelope({'logged_out': true, 'user_id': 'u_binh'});
        }
        if (options.path == '/users/me') {
          throw DioException.connectionError(
            reason: 'Offline cold start',
            requestOptions: options,
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final tokenStore = SecureTokenStore(storage: fakeStorage);
      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      await container.read(authControllerProvider.notifier).logout();

      expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(container.read(authControllerProvider).isLoading, isFalse);

      final restartedStore = SecureTokenStore(storage: fakeStorage);
      final restartedContainer =
          buildContainer(tokenStore: restartedStore, adapter: adapter);
      final restored = await restartedContainer
          .read(authControllerProvider.notifier)
          .restoreSession();

      expect(restored, isFalse);
      expect(
        restartedContainer.read(sessionProvider).mode,
        AppMode.unauthenticated,
      );
      expect(await restartedStore.readAccessToken(), isNull);
      expect(await restartedStore.readRefreshToken(), isNull);
      expect(await restartedStore.readCachedUser(), isNull);
    }

    // 3. Backwards-compatible legacy upgrade: reads A, then login B migrates and cleans legacy keys.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      fakeStorage.values['exma_access_token'] = 'access_A_legacy';
      fakeStorage.values['exma_refresh_token'] = 'refresh_A_legacy';
      fakeStorage.values['exma_cached_session_user'] = legacyUserA;

      final adapter = _RecordingAdapter((options, _) async {
        if (options.path == '/auth/login') {
          return _okEnvelope(
            _tokenPayload(
              accessToken: 'access_B_migrated',
              refreshToken: 'refresh_B_migrated',
              id: 'u_binh',
              email: 'binh@example.com',
              displayName: 'Bình',
              includeOtpFalse: true,
            ),
          );
        }
        throw StateError('Unexpected path: ${options.path}');
      });

      final tokenStore = SecureTokenStore(storage: fakeStorage);
      expect(await tokenStore.readAccessToken(), 'access_A_legacy');
      expect(await tokenStore.readRefreshToken(), 'refresh_A_legacy');
      expect((await tokenStore.readCachedUser())?.userId, 'u_an');

      final container = buildContainer(tokenStore: tokenStore, adapter: adapter);
      expect(
        await container
            .read(authControllerProvider.notifier)
            .login(email: 'binh@example.com', password: 'Password123!'),
        isTrue,
      );
      expect(container.read(sessionProvider).userId, 'u_binh');
      expect(await tokenStore.readAccessToken(), 'access_B_migrated');
      expect(await tokenStore.readRefreshToken(), 'refresh_B_migrated');
      expect((await tokenStore.readCachedUser())?.userId, 'u_binh');
      expect(fakeStorage.values['exma_access_token'], isNull);
      expect(fakeStorage.values['exma_refresh_token'], isNull);
      expect(fakeStorage.values['exma_cached_session_user'], isNull);
    }
  });

  test(
      'SecureTokenStore deletes remaining legacy keys on partial failure and keeps session key on double failure',
      () async {
    final legacyUserA = jsonEncode({
      'user_id': 'u_an',
      'display_name': 'An',
      'email': 'an@example.com',
    });
    final sessionB = jsonEncode({
      'access_token': 'access_B1',
      'refresh_token': 'refresh_B1',
      'user': {
        'user_id': 'u_binh',
        'display_name': 'Bình',
        'email': 'binh@example.com',
      },
    });

    // 1. Partial legacy delete failure: deleting exma_access_token throws,
    //    but exma_refresh_token and exma_cached_session_user are still deleted,
    //    and '{}' tombstone prevents reading the surviving legacy access token.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      fakeStorage.values['exma_access_token'] = 'access_A_legacy';
      fakeStorage.values['exma_refresh_token'] = 'refresh_A_legacy';
      fakeStorage.values['exma_cached_session_user'] = legacyUserA;
      fakeStorage.values['exma_session_v1'] = sessionB;
      fakeStorage.failDeleteKey = 'exma_access_token';

      final store = SecureTokenStore(storage: fakeStorage);
      expect(await store.clearAccessToken(), isTrue);

      expect(fakeStorage.values['exma_session_v1'], '{}');
      expect(fakeStorage.values['exma_access_token'], 'access_A_legacy');
      expect(fakeStorage.values['exma_refresh_token'], isNull);
      expect(fakeStorage.values['exma_cached_session_user'], isNull);
      expect(await store.readAccessToken(), isNull);
      expect(await store.readRefreshToken(), isNull);
      expect(await store.readCachedUser(), isNull);
    }

    // 2. Double failure: tombstone write throws AND legacy deletes throw while
    //    legacy keys exist -> rethrow and keep exma_session_v1 intact rather
    //    than deleting it and resurrecting legacy account A.
    {
      final fakeStorage = _FakeFlutterSecureStorage();
      fakeStorage.values['exma_access_token'] = 'access_A_legacy';
      fakeStorage.values['exma_refresh_token'] = 'refresh_A_legacy';
      fakeStorage.values['exma_cached_session_user'] = legacyUserA;
      fakeStorage.values['exma_session_v1'] = sessionB;
      fakeStorage.failNextSessionWrite = true;
      fakeStorage.failLegacyDeletes = true;

      final store = SecureTokenStore(storage: fakeStorage);
      await expectLater(
        () => store.clearAccessToken(),
        throwsA(isA<PlatformException>()),
      );

      expect(fakeStorage.values['exma_session_v1'], sessionB);
      expect((await store.readCachedUser())?.userId, 'u_binh');
    }
  });
}
