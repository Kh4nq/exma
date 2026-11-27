import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/data/remote_auth_repository.dart';
import 'package:exma_mobile/features/auth/domain/auth_models.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';

class _FakeApiClient implements ApiClient {
  final Map<String, Future<ApiResponse<Map<String, dynamic>>> Function(Object?)>
      handlers = {};
  final List<String> calls = [];

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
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
  }) async {
    calls.add('POST $path');
    final handler = handlers['POST $path'];
    if (handler == null) throw UnimplementedError('POST $path');
    return handler(body);
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(String path,
          {Object? body, String? idempotencyKey}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(String path,
          {Object? body, String? idempotencyKey}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(String path,
          {Object? body, String? idempotencyKey}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(String path,
          {required String fileField,
          required String filePath,
          Map<String, String>? fields,
          String? idempotencyKey}) =>
      throw UnimplementedError();

  @override
  Future<List<int>> getBytes(String path) => throw UnimplementedError();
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

    test('restoreSession on 401 TOKEN_EXPIRED clears token and sets notice',
        () async {
      await tokenStore.writeAccessToken('expired_jwt');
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
      expect(c.read(sessionProvider).mode, AppMode.unauthenticated);
      expect(c.read(authControllerProvider).sessionExpiredNotice, isTrue);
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

    expect(find.text('Bữa tối nhà mình'), findsOneWidget);
  });
}
