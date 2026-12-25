import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/data/remote_auth_repository.dart';
import 'package:exma_mobile/features/auth/domain/auth_models.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, Future<ApiResponse<Map<String, dynamic>>> Function(Object?)>
      handlers = {};
  final List<String> calls = [];

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    calls.add('GET $path');
    final handler = handlers['GET $path'];
    if (handler == null) throw UnimplementedError('GET $path');
    return handler(queryParameters);
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    calls.add('POST $path');
    final handler = handlers['POST $path'];
    if (handler == null) throw UnimplementedError('POST $path');
    return handler(body);
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(String path,
          {required String fileField,
          required String filePath,
          List<int>? fileBytes,
          String? fileName,
          Map<String, String>? fields,
          String? idempotencyKey,
          bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) =>
      throw UnimplementedError();
}

ApiResponse<Map<String, dynamic>> _ok(Map<String, dynamic> data) => ApiResponse(
      data: data,
      requestId: 'req_test',
      serverTime: DateTime.utc(2026, 11, 26, 10, 0),
    );

void main() {
  late _FakeApiClient apiClient;
  late InMemoryTokenStore tokenStore;

  setUp(() {
    apiClient = _FakeApiClient();
    tokenStore = InMemoryTokenStore();
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(tokenStore),
        authRepositoryProvider.overrideWithValue(RemoteAuthRepository(apiClient)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('AuthController & RemoteAuthRepository (Case 3)', () {
    test('login -> invalid OTP is blocked, resend + valid OTP authenticates',
        () async {
      apiClient.handlers['POST /auth/login'] = (_) async => _ok({
            'challenge_id': 'ch_1',
            'purpose': 'LOGIN',
            'masked_email': 'a***@example.com',
            'expires_in_seconds': 300,
            'resend_after_seconds': 60,
          });
      apiClient.handlers['POST /auth/verify-otp'] = (body) async {
        final map = body as Map<String, dynamic>;
        if (map['code'] == '000000') {
          throw const ApiError(
            statusCode: 400,
            code: 'OTP_INVALID',
            message: 'Invalid OTP',
          );
        }
        return _ok({
          'access_token': 'jwt_valid_123',
          'token_type': 'Bearer',
          'expires_at': '2026-12-03T10:00:00Z',
          'user': {
            'id': '01930000-0000-7000-8000-000000000001',
            'email': 'an@example.com',
            'display_name': 'An',
          },
        });
      };
      apiClient.handlers['POST /auth/resend-otp'] = (_) async => _ok({
            'challenge_id': 'ch_2',
            'purpose': 'LOGIN',
            'masked_email': 'a***@example.com',
            'expires_in_seconds': 300,
            'resend_after_seconds': 60,
          });

      final c = makeContainer();
      final auth = c.read(authControllerProvider.notifier);

      expect(await auth.login(email: 'an@example.com', password: 'Password123'),
          isTrue);
      expect(c.read(authControllerProvider).pendingChallenge?.challengeId, 'ch_1');

      // Wrong OTP does not authenticate or write JWT
      expect(await auth.verifyOtp('000000'), isFalse);
      expect(c.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(c.read(authControllerProvider).errorCode, 'OTP_INVALID');

      // Resend replaces challenge_id
      expect(await auth.resendOtp(), isTrue);
      expect(c.read(authControllerProvider).pendingChallenge?.challengeId, 'ch_2');

      // Valid OTP authenticates and persists JWT
      expect(await auth.verifyOtp('403268'), isTrue);
      expect(c.read(sessionProvider).mode, AppMode.authenticated);
      expect(c.read(sessionProvider).scopeNamespace,
          'user:01930000-0000-7000-8000-000000000001');
      expect(await tokenStore.readAccessToken(), 'jwt_valid_123');
    });

    test('restoreSession on 401 TOKEN_EXPIRED clears token, cached user, and sets notice',
        () async {
      await tokenStore.writeAccessToken('expired_jwt');
      await tokenStore.writeCachedUser(const CachedSessionUser(
        userId: '01930000-0000-7000-8000-000000000001',
        displayName: 'An',
        email: 'an@example.com',
      ));
      apiClient.handlers['GET /users/me'] = (_) async {
        throw const ApiError(
          statusCode: 401,
          code: 'TOKEN_EXPIRED',
          message: 'Expired',
        );
      };

      final c = makeContainer();
      final ok = await c.read(authControllerProvider.notifier).restoreSession();
      expect(ok, isFalse);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readCachedUser(), isNull);
      expect(c.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(c.read(authControllerProvider).sessionExpiredNotice, isTrue);
    });

    test(
        'restoreSession on NETWORK_ERROR restores cached user in offline mode (HT-02)',
        () async {
      await tokenStore.writeAccessToken('offline_jwt');
      await tokenStore.writeCachedUser(const CachedSessionUser(
        userId: '01930000-0000-7000-8000-000000000001',
        displayName: 'An',
        email: 'an@example.com',
      ));
      apiClient.handlers['GET /users/me'] = (_) async {
        throw const ApiError(
          code: 'NETWORK_ERROR',
          message: 'Offline',
        );
      };

      final c = makeContainer();
      final ok = await c.read(authControllerProvider.notifier).restoreSession();
      expect(ok, isTrue);
      final session = c.read(sessionProvider);
      expect(session.mode, AppMode.authenticated);
      expect(session.isNetworkOffline, isTrue);
      expect(session.userId, '01930000-0000-7000-8000-000000000001');
      expect(session.displayName, 'An');
      expect(await tokenStore.readAccessToken(), 'offline_jwt');
    });

    test('logout clears JWT even when offline; guest mode stays isolated',
        () async {
      await tokenStore.writeAccessToken('jwt_active');
      apiClient.handlers['POST /auth/logout'] = (_) async {
        throw const NetworkUncertainException(
          idempotencyKey: 'k',
          endpoint: '/auth/logout',
          message: 'offline',
        );
      };

      final c = makeContainer();
      await c.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u1',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'jwt_active',
          );
      await c.read(authControllerProvider.notifier).logout();

      expect(c.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(await tokenStore.readAccessToken(), isNull);

      c.read(authControllerProvider.notifier).continueAsGuest();
      expect(c.read(sessionProvider).mode, AppMode.guestOffline);
      expect(c.read(sessionProvider).scopeNamespace, 'guest:local');
    });

    test('register validates inputs and maps OTP_MAX_ATTEMPTS', () async {
      final c = makeContainer();
      final auth = c.read(authControllerProvider.notifier);

      expect(
        await auth.register(
            displayName: '  ', email: 'an@example.com', password: 'Password123'),
        isFalse,
      );
      expect(
        await auth.register(
            displayName: 'An', email: 'bad-email', password: 'Password123'),
        isFalse,
      );
      expect(
        await auth.register(
            displayName: 'An', email: 'an@example.com', password: 'short'),
        isFalse,
      );

      apiClient.handlers['POST /auth/register'] = (_) async => _ok({
            'challenge_id': 'ch_reg',
            'purpose': 'REGISTER',
            'masked_email': 'a***@example.com',
            'expires_in_seconds': 300,
            'resend_after_seconds': 60,
          });
      apiClient.handlers['POST /auth/verify-otp'] = (_) async {
        throw const ApiError(
          statusCode: 400,
          code: 'OTP_MAX_ATTEMPTS',
          message: 'Too many attempts',
        );
      };

      expect(
        await auth.register(
            displayName: 'An', email: 'an@example.com', password: 'Password123'),
        isTrue,
      );
      expect(await auth.verifyOtp('123456'), isFalse);
      expect(c.read(authControllerProvider).errorCode, 'OTP_MAX_ATTEMPTS');
    });

    test('TC-03: resendOtp maps 429 RATE_LIMITED and verifyOtp maps OTP_EXPIRED',
        () async {
      apiClient.handlers['POST /auth/login'] = (_) async => _ok({
            'challenge_id': 'ch_tc03',
            'purpose': OtpPurpose.login,
            'masked_email': 'a***@example.com',
            'expires_in_seconds': 300,
            'resend_after_seconds': 60,
          });
      apiClient.handlers['POST /auth/resend-otp'] = (_) async {
        throw const ApiError(
          statusCode: 429,
          code: 'RATE_LIMITED',
          message: 'Vui lòng chờ 60 giây',
        );
      };
      apiClient.handlers['POST /auth/verify-otp'] = (_) async {
        throw const ApiError(
          statusCode: 400,
          code: 'OTP_EXPIRED',
          message: 'OTP đã hết hạn',
        );
      };

      final c = makeContainer();
      final auth = c.read(authControllerProvider.notifier);

      expect(
        await auth.login(email: 'an@example.com', password: 'Password123'),
        isTrue,
      );
      expect(await auth.resendOtp(), isFalse);
      expect(c.read(authControllerProvider).errorCode, 'RATE_LIMITED');

      expect(await auth.verifyOtp('123456'), isFalse);
      expect(c.read(authControllerProvider).errorCode, 'OTP_EXPIRED');
    });

    test(
        'TC-04: register enforces 7 vs 8 char password boundary and maps 409 EMAIL_ALREADY_EXISTS',
        () async {
      final c = makeContainer();
      final auth = c.read(authControllerProvider.notifier);

      expect(
        await auth.register(
          displayName: 'An',
          email: 'an@example.com',
          password: '1234567',
        ),
        isFalse,
      );
      expect(c.read(authControllerProvider).errorCode, 'VALIDATION_ERROR');
      expect(apiClient.calls, isEmpty);

      apiClient.handlers['POST /auth/register'] = (_) async {
        throw const ApiError(
          statusCode: 409,
          code: 'EMAIL_ALREADY_EXISTS',
          message: 'Email đã tồn tại',
        );
      };

      expect(
        await auth.register(
          displayName: 'An',
          email: 'an@example.com',
          password: '12345678',
        ),
        isFalse,
      );
      expect(apiClient.calls, contains('POST /auth/register'));
      expect(
        c.read(authControllerProvider).errorCode,
        'EMAIL_ALREADY_EXISTS',
      );
    });
  });

  testWidgets('Login -> VerifyOtp -> BillsVault widget flow', (t) async {
    apiClient.handlers['POST /auth/login'] = (_) async => _ok({
          'challenge_id': 'ch_w1',
          'purpose': OtpPurpose.login,
          'masked_email': 'a***@example.com',
          'expires_in_seconds': 300,
          'resend_after_seconds': 60,
        });
    apiClient.handlers['POST /auth/verify-otp'] = (_) async => _ok({
          'access_token': 'jwt_widget',
          'token_type': 'Bearer',
          'expires_at': '2026-12-03T10:00:00Z',
          'user': {
            'id': '01930000-0000-7000-8000-000000000001',
            'email': 'an@example.com',
            'display_name': 'An',
          },
        });

    final router = createBillRouter(initialLocation: '/login');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(apiClient)),
          billRepositoryProvider.overrideWithValue(MockBillRepository()),
          billRouterProvider.overrideWithValue(router),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('login-email')), 'an@example.com');
    await t.enterText(find.byKey(const Key('login-password')), 'Password123');
    await t.tap(find.byKey(const Key('login-submit')));
    await t.pumpAndSettle();

    expect(find.text('Nhập mã 6 chữ số'), findsOneWidget);
    await t.enterText(find.byKey(const Key('otp-code')), '403268');
    await t.tap(find.byKey(const Key('otp-submit')));
    await t.pumpAndSettle();

    expect(find.text('Chia cùng nhau'), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-bills')));
    await t.pumpAndSettle();
    expect(find.text('Bữa tối nhà mình'), findsOneWidget);
  });

  testWidgets(
      'RegisterScreen (UI-02) shows GT-04 card, blocks mismatched confirm password, and proceeds on match',
      (t) async {
    apiClient.handlers['POST /auth/register'] = (_) async => _ok({
          'challenge_id': 'ch_reg_ui',
          'purpose': OtpPurpose.register,
          'masked_email': 'm***@example.com',
          'expires_in_seconds': 300,
          'resend_after_seconds': 60,
        });

    final router = createBillRouter(initialLocation: '/register');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(apiClient)),
          billRouterProvider.overrideWithValue(router),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('register-gt04-card')), findsOneWidget);
    expect(find.textContaining('lưu riêng trên thiết bị'), findsOneWidget);

    await t.enterText(find.byKey(const Key('register-name')), 'Minh');
    await t.enterText(
        find.byKey(const Key('register-email')), 'minh@example.com');
    await t.enterText(
        find.byKey(const Key('register-password')), 'Password123');
    await t.enterText(
        find.byKey(const Key('register-confirm-password')), 'Password999');
    await t.ensureVisible(find.byKey(const Key('register-submit')));
    await t.tap(find.byKey(const Key('register-submit')));
    await t.pumpAndSettle();

    expect(find.text('Mật khẩu xác nhận không khớp.'), findsOneWidget);
    expect(apiClient.calls.where((c) => c == 'POST /auth/register'), isEmpty);

    await t.enterText(
        find.byKey(const Key('register-confirm-password')), 'Password123');
    await t.tap(find.byKey(const Key('register-submit')));
    await t.pumpAndSettle();

    expect(apiClient.calls, contains('POST /auth/register'));
    expect(find.text('Nhập mã 6 chữ số'), findsOneWidget);
  });

  testWidgets(
      'Logout from ProfileScreen resets notifications and transitions without BillRepository StateError',
      (t) async {
    apiClient.handlers['GET /notifications'] = (_) async => _ok({
          'items': [
            {
              'id': 'n_stale',
              'event_type': 'BILL_CONFIRMED',
              'resource_type': 'BILL',
              'resource_id': 'b1',
              'title': 'Thông báo cũ',
              'body': 'Nội dung cũ',
              'is_read': false,
              'created_at': '2026-11-27T12:00:00Z',
            }
          ],
        });
    apiClient.handlers['POST /auth/logout'] = (_) async => _ok({'logged_out': true});
    apiClient.handlers['GET /bills'] = (_) async => _ok({'items': []});

    await tokenStore.writeAccessToken('jwt_logout_test');
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          apiClientProvider.overrideWithValue(apiClient),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(apiClient)),
        ],
        child: const BillsApp(),
      ),
    );
    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));

    // Seed notification state and authenticate
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_logout',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_logout_test',
        );
    container.read(notificationControllerProvider.notifier).state =
        NotificationsState(
      items: [
        NotificationItemDto.fromJson({
          'id': 'n_stale',
          'event_type': 'BILL_CONFIRMED',
          'resource_type': 'BILL',
          'resource_id': 'b1',
          'title': 'Thông báo cũ',
          'body': 'Nội dung cũ',
          'is_read': false,
          'created_at': '2026-11-27T12:00:00Z',
        }),
      ],
    );
    expect(container.read(unreadNotificationCountProvider), 1);
    await t.pumpAndSettle();
    expect(find.text('Chia cùng nhau'), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-profile')));
    await t.pumpAndSettle();
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);

    await t.scrollUntilVisible(
      find.byKey(const Key('profile-logout')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('profile-logout')));
    await t.pumpAndSettle();

    expect(t.takeException(), isNull);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
    expect(container.read(notificationControllerProvider).items, isEmpty);
    expect(container.read(unreadNotificationCountProvider), 0);
    expect(find.text('Đăng nhập ExMa'), findsOneWidget);
  });
}
