import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/data/remote_notification_repository.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/push_messaging_gateway.dart';

class _FakeApiClient implements ApiClient {
  final List<String> calls = [];
  final Map<String, Future<ApiResponse<Map<String, dynamic>>> Function()>
      handlers = {};

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    calls.add('GET $path');
    final h = handlers['GET $path'];
    if (h != null) return h();
    throw UnimplementedError('GET $path');
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    calls.add('POST $path');
    final h = handlers['POST $path'];
    if (h != null) return h();
    throw UnimplementedError('POST $path');
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    calls.add('DELETE $path');
    final h = handlers['DELETE $path'];
    if (h != null) return h();
    throw UnimplementedError('DELETE $path');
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

class _FakePushGateway implements PushMessagingGateway {
  final bool granted;
  final String? token;
  _FakePushGateway({this.granted = true, this.token = 'fcm_token_1234567890'});

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<PushPayload?> getInitialMessage() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<PushPayload> get onForegroundMessage => const Stream.empty();

  @override
  Stream<PushPayload> get onNotificationOpened => const Stream.empty();
}

ApiResponse<Map<String, dynamic>> _ok(Map<String, dynamic> data) => ApiResponse(
      data: data,
      requestId: 'req_notif',
      serverTime: DateTime.utc(2026, 11, 27, 12, 0),
    );

Map<String, dynamic> _notifJson(String id,
        {bool isRead = false, String resourceType = 'BILL', String resourceId = 'b1'}) =>
    {
      'id': id,
      'event_type': 'BILL_CONFIRMED',
      'resource_type': resourceType,
      'resource_id': resourceId,
      'title': 'Hóa đơn mới',
      'body': 'An đã xác nhận hóa đơn',
      'is_read': isRead,
      'created_at': '2026-11-27T12:00:00Z',
    };

void main() {
  late _FakeApiClient client;

  setUp(() {
    client = _FakeApiClient();
  });

  test('RemoteNotificationRepository calls BE7 endpoints accurately', () async {
    client.handlers['GET /notifications'] = () async => _ok({
          'items': [_notifJson('n1')],
          'unread_count': 1,
          'has_more': false,
        });
    client.handlers['POST /notifications/n1/read'] =
        () async => _ok(_notifJson('n1', isRead: true));
    client.handlers['POST /notifications/read-all'] = () async => _ok({'ok': true});
    client.handlers['POST /devices/fcm-token'] = () async => _ok({'ok': true});
    client.handlers['DELETE /devices/fcm-token?fcm_token=tok_1234567890'] =
        () async => _ok({'ok': true});

    final repo = RemoteNotificationRepository(client);
    final page = await repo.listNotifications();
    expect(page.items.single.id, 'n1');
    expect(page.unreadCount, 1);

    final updated = await repo.markRead('n1');
    expect(updated.isRead, isTrue);

    await repo.markAllRead();
    await repo.registerFcmToken(fcmToken: 'tok_1234567890');
    await repo.unregisterFcmToken('tok_1234567890');

    expect(client.calls, [
      'GET /notifications',
      'POST /notifications/n1/read',
      'POST /notifications/read-all',
      'POST /devices/fcm-token',
      'DELETE /devices/fcm-token?fcm_token=tok_1234567890',
    ]);
  });

  test('NotificationController blocks stale/revoked 404 push and syncs FCM',
      () async {
    client.handlers['GET /notifications'] = () async => _ok({
          'items': [_notifJson('n1', resourceType: 'BILL', resourceId: 'b_revoked')],
        });
    client.handlers['POST /notifications/n1/read'] =
        () async => _ok(_notifJson('n1', isRead: true, resourceId: 'b_revoked'));
    client.handlers['GET /bills/b_revoked'] = () async {
      throw const ApiError(statusCode: 404, code: 'NOT_FOUND', message: 'Not found');
    };
    client.handlers['POST /devices/fcm-token'] = () async => _ok({'ok': true});

    final c = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(client),
      billSessionProvider.overrideWithValue(
        const SessionState(mode: AppMode.authenticated, userId: 'u1'),
      ),
      pushMessagingGatewayProvider.overrideWithValue(_FakePushGateway()),
    ]);
    addTearDown(c.dispose);

    final ctrl = c.read(notificationControllerProvider.notifier);
    await ctrl.loadNotifications();
    expect(c.read(unreadNotificationCountProvider), 1);

    final route = await ctrl.resolveAndOpen(
      c.read(notificationControllerProvider).items.single,
    );
    expect(route, isNull);
    expect(
      c.read(notificationControllerProvider).navigationBlockedMessage,
      contains('không còn quyền'),
    );
    expect(c.read(unreadNotificationCountProvider), 0);

    await ctrl.syncFcmToken();
    expect(client.calls, contains('POST /devices/fcm-token'));

    // Unread-only filter removes items when marked all read
    await ctrl.loadNotifications(unreadOnly: true);
    client.handlers['POST /notifications/read-all'] = () async => _ok({'ok': true});
    await ctrl.markAllAsRead();
    expect(c.read(notificationControllerProvider).items, isEmpty);
  });

  test('NotificationController blocks guestOffline & maps target routes',
      () async {
    final c = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(client),
      billSessionProvider.overrideWithValue(
        const SessionState(mode: AppMode.guestOffline, userId: 'guest_0001'),
      ),
      pushMessagingGatewayProvider.overrideWithValue(
        _FakePushGateway(granted: false, token: null),
      ),
    ]);
    addTearDown(c.dispose);

    final ctrl = c.read(notificationControllerProvider.notifier);
    await ctrl.syncFcmToken();
    expect(client.calls, isEmpty);

    final item = NotificationItemDto.fromJson(
      _notifJson('n2', isRead: true, resourceType: 'SETTLEMENT_BATCH', resourceId: 'sb1'),
    );
    expect(await ctrl.resolveAndOpen(item), isNull);
    expect(
      resolveNotificationTargetRoute('TRANSFER', 't1')?.path,
      '/transfers/t1',
    );
    expect(resolveNotificationTargetRoute('UNKNOWN', 'x'), isNull);
  });

  testWidgets('NotificationsScreen renders items and blocks revoked target',
      (t) async {
    client.handlers['GET /notifications'] = () async => _ok({
          'items': [_notifJson('n1', resourceType: 'BILL', resourceId: 'b_gone')],
        });
    client.handlers['POST /notifications/n1/read'] =
        () async => _ok(_notifJson('n1', isRead: true, resourceId: 'b_gone'));
    client.handlers['GET /bills/b_gone'] = () async {
      throw const ApiError(statusCode: 403, code: 'FORBIDDEN', message: 'Denied');
    };

    final router = createBillRouter(initialLocation: '/notifications');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          billSessionProvider.overrideWithValue(
            const SessionState(mode: AppMode.authenticated, userId: 'u1'),
          ),
          billRouterProvider.overrideWithValue(router),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Hóa đơn mới'), findsOneWidget);
    await t.tap(find.byKey(const Key('notif-item-n1')));
    await t.pumpAndSettle();

    expect(find.textContaining('không còn quyền'), findsOneWidget);
  });

  test(
      'resolveNotificationTargetRoute and resolveAndOpen verify SETTLEMENT_BATCH and TRANSFER permissions',
      () async {
    final batchTarget =
        resolveNotificationTargetRoute('SETTLEMENT_BATCH', 'sb_1');
    expect(batchTarget?.path, '/settlements/sb_1');
    expect(batchTarget?.verificationEndpoint, '/settlements/sb_1');

    final transferTarget = resolveNotificationTargetRoute('TRANSFER', 'tr_1');
    expect(transferTarget?.path, '/transfers/tr_1');
    expect(transferTarget?.verificationEndpoint, '/transfers/tr_1');

    client.handlers['GET /settlements/sb_1'] = () async => _ok({'id': 'sb_1'});
    client.handlers['GET /transfers/tr_1'] = () async => _ok({'id': 'tr_1'});
    client.handlers['GET /settlements/sb_denied'] = () async {
      throw const ApiError(statusCode: 403, code: 'FORBIDDEN', message: 'Denied');
    };
    client.handlers['GET /transfers/tr_missing'] = () async {
      throw const ApiError(statusCode: 404, code: 'NOT_FOUND', message: 'Missing');
    };

    final c = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(client),
      billSessionProvider.overrideWithValue(
        const SessionState(mode: AppMode.authenticated, userId: 'u1'),
      ),
    ]);
    addTearDown(c.dispose);

    final ctrl = c.read(notificationControllerProvider.notifier);

    expect(
      await ctrl.resolveAndOpen(
        NotificationItemDto.fromJson(
          _notifJson('n_sb_ok', isRead: true, resourceType: 'SETTLEMENT_BATCH', resourceId: 'sb_1'),
        ),
      ),
      '/settlements/sb_1',
    );
    expect(
      await ctrl.resolveAndOpen(
        NotificationItemDto.fromJson(
          _notifJson('n_tr_ok', isRead: true, resourceType: 'TRANSFER', resourceId: 'tr_1'),
        ),
      ),
      '/transfers/tr_1',
    );

    expect(
      await ctrl.resolveAndOpen(
        NotificationItemDto.fromJson(
          _notifJson('n_sb_403', isRead: true, resourceType: 'SETTLEMENT_BATCH', resourceId: 'sb_denied'),
        ),
      ),
      isNull,
    );
    expect(
      c.read(notificationControllerProvider).navigationBlockedMessage,
      contains('không còn quyền'),
    );

    expect(
      await ctrl.resolveAndOpen(
        NotificationItemDto.fromJson(
          _notifJson('n_tr_404', isRead: true, resourceType: 'TRANSFER', resourceId: 'tr_missing'),
        ),
      ),
      isNull,
    );
    expect(
      c.read(notificationControllerProvider).navigationBlockedMessage,
      contains('không còn quyền'),
    );
  });

  test(
      'TC-36/TC-37: NoopPushMessagingGateway fallback is safe, markRead has no business side-effect, and INVITATION opens /groups',
      () async {
    client.handlers['POST /notifications/n_inv/read'] = () async => _ok(
          _notifJson(
            'n_inv',
            isRead: true,
            resourceType: 'INVITATION',
            resourceId: 'inv_1',
          ),
        );

    final c = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(client),
      billSessionProvider.overrideWithValue(
        const SessionState(mode: AppMode.authenticated, userId: 'u1'),
      ),
    ]);
    addTearDown(c.dispose);

    final ctrl = c.read(notificationControllerProvider.notifier);
    await ctrl.syncFcmToken();
    await ctrl.clearFcmToken();
    expect(client.calls, isEmpty);

    final route = await ctrl.resolveAndOpen(
      NotificationItemDto.fromJson(
        _notifJson(
          'n_inv',
          isRead: false,
          resourceType: 'INVITATION',
          resourceId: 'inv_1',
        ),
      ),
    );
    expect(route, '/groups');
    expect(client.calls, ['POST /notifications/n_inv/read']);
  });
}
