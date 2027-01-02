import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/data/remote_auth_repository.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/data/firebase_push_messaging_gateway.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/push_messaging_gateway.dart';

class _ControllablePushGateway implements PushMessagingGateway {
  String? token;
  PushPayload? initialMessage;
  Future<bool> Function()? onRequestPermission;
  Future<String?> Function()? onGetToken;
  Future<PushPayload?> Function()? onGetInitialMessage;

  final _tokenRefreshController = StreamController<String>.broadcast();
  final _foregroundController = StreamController<PushPayload>.broadcast();
  final _openedController = StreamController<PushPayload>.broadcast();

  _ControllablePushGateway({
    this.token = 'tok_initial_123456',
    this.initialMessage,
  });

  void emitTokenRefresh(String nextToken) =>
      _tokenRefreshController.add(nextToken);

  void emitForeground(PushPayload payload) =>
      _foregroundController.add(payload);

  void emitOpened(PushPayload payload) => _openedController.add(payload);

  @override
  Future<bool> requestPermission() async {
    if (onRequestPermission != null) return onRequestPermission!();
    return true;
  }

  @override
  Future<String?> getToken() async {
    if (onGetToken != null) return onGetToken!();
    return token;
  }

  @override
  Future<PushPayload?> getInitialMessage() async {
    if (onGetInitialMessage != null) return onGetInitialMessage!();
    final msg = initialMessage;
    initialMessage = null;
    return msg;
  }

  @override
  Stream<String> get onTokenRefresh => _tokenRefreshController.stream;

  @override
  Stream<PushPayload> get onForegroundMessage => _foregroundController.stream;

  @override
  Stream<PushPayload> get onNotificationOpened => _openedController.stream;

  Future<void> dispose() async {
    await _tokenRefreshController.close();
    await _foregroundController.close();
    await _openedController.close();
  }
}

class _RecordingApiClient implements ApiClient {
  final List<String> calls = [];
  final List<Map<String, dynamic>> registeredTokenBodies = [];
  final Map<String, Future<ApiResponse<Map<String, dynamic>>> Function()>
      handlers = {};

  static ApiResponse<Map<String, dynamic>> ok(Map<String, dynamic> data) =>
      ApiResponse(
        data: data,
        requestId: 'req_dp15b',
        serverTime: DateTime.utc(2026, 12, 31, 12, 0),
      );

  ApiResponse<Map<String, dynamic>> _defaultGetResponse(String path) {
    if (path == '/users/me') {
      return ok({
        'id': 'u_chi',
        'email': 'chi@example.com',
        'display_name': 'Chi',
      });
    }
    if (path == '/debts/summary') {
      return ok({
        'my_to_receive_vnd': 0,
        'my_to_pay_vnd': 0,
        'counterparty_net': const [],
        'member_balances': const [],
        'open_obligations': const [],
        'active_batches': const [],
      });
    }
    if (path == '/debts/counterparties' ||
        path == '/notifications' ||
        path == '/bills' ||
        path == '/groups' ||
        path == '/invitations/incoming' ||
        path == '/settlements') {
      return ok({'items': const [], 'unread_count': 0, 'has_more': false});
    }
    if (path.startsWith('/debts/counterparties/')) {
      final uid = path.split('/').last;
      return ok({
        'user_id': uid,
        'display_name': 'An',
        'net_balance_vnd': -150000,
        'available_net_vnd': -150000,
        'active_transfers': const [],
        'total': 0,
        'offset': 0,
        'has_more': false,
        'items': const [],
      });
    }
    if (path.startsWith('/transfers/')) {
      final tid = path.split('/').last;
      return ok({
        'id': tid,
        'batch_id': 'batch_1',
        'from_user_id': 'u_chi',
        'from_display_name': 'Chi',
        'to_user_id': 'u_an',
        'to_display_name': 'An',
        'amount_vnd': 100000,
        'status': 'PENDING_CONFIRMATION',
        'version': 1,
      });
    }
    if (path.startsWith('/claim-requests/')) {
      final rid = path.split('/').last;
      return ok({
        'id': rid,
        'bill_id': 'b_group_1',
        'bill_version': 1,
        'bill_content_version': 1,
        'status': 'OPEN',
        'created_at': '2026-12-31T08:00:00Z',
        'submissions': const [],
      });
    }
    return ok({'items': const []});
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    calls.add('GET $path');
    final handler = handlers['GET $path'];
    if (handler != null) return handler();
    return _defaultGetResponse(path);
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    calls.add('POST $path');
    if (path == '/devices/fcm-token' && body is Map) {
      registeredTokenBodies.add(Map<String, dynamic>.from(body));
    }
    final handler = handlers['POST $path'];
    if (handler != null) return handler();
    if (path.endsWith('/read')) {
      final id = path.split('/')[2];
      return ok({
        'id': id,
        'event_type': 'DEBT_REMINDER',
        'resource_type': 'DEBTS',
        'resource_id': 'u_an',
        'title': 'Nhắc nhở',
        'body': 'An nhắc nợ',
        'is_read': true,
        'created_at': '2026-12-31T08:00:00Z',
      });
    }
    return ok({'ok': true});
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    calls.add('DELETE $path');
    final handler = handlers['DELETE $path'];
    if (handler != null) return handler();
    return ok({'ok': true});
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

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
  }) =>
      throw UnimplementedError();

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) =>
      throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
      'PushPayload parsing and resolveNotificationTargetRoute cover DEBT_REMINDER, TRANSFER, INVITATION, and CLAIM_REQUEST',
      () {
    final shortForm = PushPayload.fromMap({
      'notification_id': '  n_1  ',
      'type': 'DEBT_REMINDER',
      'ref_type': 'DEBTS',
      'ref_id': ' u_an ',
      'title': 'Nhắc nhở công nợ',
      'body': 150000,
    });
    expect(shortForm.notificationId, 'n_1');
    expect(shortForm.eventType, 'DEBT_REMINDER');
    expect(shortForm.resourceType, 'DEBTS');
    expect(shortForm.resourceId, 'u_an');
    expect(shortForm.body, '150000');
    expect(shortForm.isEmpty, isFalse);

    final fullForm = PushPayload.fromMap({
      'notification_id': '   ',
      'event_type': 'CLAIM_REQUEST_OPENED',
      'resource_type': 'CLAIM_REQUEST',
      'resource_id': 'cr_1',
    });
    expect(fullForm.notificationId, isNull);
    expect(fullForm.isEmpty, isFalse);

    expect(PushPayload.fromMap(const {}).isEmpty, isTrue);

    final remPair = resolveNotificationTargetRoute(
      'DEBTS',
      'u_an',
      eventType: 'DEBT_REMINDER',
    );
    expect(remPair?.path, '/debts/pair/u_an');
    expect(remPair?.verificationEndpoint, '/debts/counterparties/u_an');

    final remFallback = resolveNotificationTargetRoute(
      'DEBTS',
      '',
      eventType: 'DEBT_REMINDER',
    );
    expect(remFallback?.path, '/debts');
    expect(remFallback?.verificationEndpoint, isNull);

    final remTransfer = resolveNotificationTargetRoute(
      'TRANSFER',
      'tr_9',
      eventType: 'DEBT_REMINDER',
    );
    expect(remTransfer?.path, '/transfers/tr_9');
    expect(remTransfer?.verificationEndpoint, '/transfers/tr_9');

    final inv = resolveNotificationTargetRoute('INVITATION', '');
    expect(inv?.path, '/groups');
    expect(inv?.verificationEndpoint, isNull);

    final claim = resolveNotificationTargetRoute('CLAIM_REQUEST', 'cr_1');
    expect(claim?.path, '/claims/cr_1');
    expect(claim?.verificationEndpoint, '/claim-requests/cr_1');

    expect(resolveNotificationTargetRoute('UNKNOWN', 'x'), isNull);
  });

  test(
      'FirebasePushMessagingGateway bridges MethodChannel, handles Android 13+ permission, falls back safely on MissingPluginException, and respects pushPlatformOverrides',
      () async {
    const channel = MethodChannel(FirebasePushMessagingGateway.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    var permissionResult = true;
    String? tokenResult = '  tok_android_123456  ';
    Map<Object?, Object?>? initialResult = {
      'notification_id': 'n_init',
      'type': 'DEBT_REMINDER',
      'ref_type': 'DEBTS',
      'ref_id': 'u_an',
      'title': 'Nhắc nợ',
      'body': 'An nhắc bạn',
    };

    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'isConfigured':
          return true;
        case 'hasPermission':
          return permissionResult;
        case 'requestPermission':
          return permissionResult;
        case 'getToken':
          return tokenResult;
        case 'getInitialMessage':
          final value = initialResult;
          initialResult = null;
          return value;
        default:
          return null;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final gateway = FirebasePushMessagingGateway(channel: channel);
    addTearDown(gateway.dispose);

    expect(await gateway.hasPermission(), isTrue);
    expect(await gateway.requestPermission(), isTrue);
    permissionResult = false;
    expect(await gateway.hasPermission(), isFalse);
    expect(await gateway.requestPermission(), isFalse);

    expect(await gateway.getToken(), 'tok_android_123456');
    tokenResult = '   ';
    expect(await gateway.getToken(), isNull);

    final initial = await gateway.getInitialMessage();
    expect(initial?.notificationId, 'n_init');
    expect(initial?.resourceType, 'DEBTS');
    expect(initial?.resourceId, 'u_an');
    expect(await gateway.getInitialMessage(), isNull);

    final refreshedTokens = <String>[];
    final foregroundPayloads = <PushPayload>[];
    final openedPayloads = <PushPayload>[];
    final s1 = gateway.onTokenRefresh.listen(refreshedTokens.add);
    final s2 = gateway.onForegroundMessage.listen(foregroundPayloads.add);
    final s3 = gateway.onNotificationOpened.listen(openedPayloads.add);
    addTearDown(() async {
      await s1.cancel();
      await s2.cancel();
      await s3.cancel();
    });

    Future<void> emitNative(String method, Object? args) async {
      final data = const StandardMethodCodec().encodeMethodCall(
        MethodCall(method, args),
      );
      await messenger.handlePlatformMessage(channel.name, data, (_) {});
    }

    await emitNative('onTokenRefresh', '  tok_rotated_999  ');
    await emitNative('onTokenRefresh', '   ');
    await emitNative('onForegroundMessage', const <String, String>{});
    await emitNative('onForegroundMessage', {
      'type': 'TRANSFER_REPORTED',
      'ref_type': 'TRANSFER',
      'ref_id': 'tr_fg',
      'title': 'Đã báo chuyển',
    });
    await emitNative('onNotificationOpened', {
      'type': 'CLAIM_REQUEST_OPENED',
      'ref_type': 'CLAIM_REQUEST',
      'ref_id': 'cr_bg',
    });

    expect(refreshedTokens, ['tok_rotated_999']);
    expect(foregroundPayloads, hasLength(1));
    expect(foregroundPayloads.single.resourceId, 'tr_fg');
    expect(openedPayloads, hasLength(1));
    expect(openedPayloads.single.resourceId, 'cr_bg');

    // MissingPluginException fallback on a separate gateway instance.
    messenger.setMockMethodCallHandler(channel, null);
    final missingGateway = FirebasePushMessagingGateway(channel: channel);
    addTearDown(missingGateway.dispose);
    expect(await missingGateway.getInitialMessage(), isNull);
    expect(await missingGateway.hasPermission(), isFalse);
    expect(await missingGateway.requestPermission(), isFalse);
    expect(await missingGateway.getToken(), isNull);

    // Platform composition checks.
    final androidContainer = ProviderContainer(
      overrides: pushPlatformOverrides(
        platform: TargetPlatform.android,
        web: false,
      ),
    );
    addTearDown(androidContainer.dispose);
    expect(
      androidContainer.read(pushMessagingGatewayProvider),
      isA<FirebasePushMessagingGateway>(),
    );

    final webContainer = ProviderContainer(
      overrides: pushPlatformOverrides(
        platform: TargetPlatform.android,
        web: true,
      ),
    );
    addTearDown(webContainer.dispose);
    expect(
      webContainer.read(pushMessagingGatewayProvider),
      isA<NoopPushMessagingGateway>(),
    );

    final iosContainer = ProviderContainer(
      overrides: pushPlatformOverrides(
        platform: TargetPlatform.iOS,
        web: false,
      ),
    );
    addTearDown(iosContainer.dispose);
    expect(
      iosContainer.read(pushMessagingGatewayProvider),
      isA<NoopPushMessagingGateway>(),
    );
  });

  testWidgets(
      'Cold start via ExmaApp restores session and routes DEBT_REMINDER to /debts/pair/:userId',
      (t) async {
    final client = _RecordingApiClient();
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeAccessToken('jwt_chi');
    final gateway = _ControllablePushGateway(
      initialMessage: const PushPayload(
        notificationId: 'n_cold_1',
        eventType: 'DEBT_REMINDER',
        resourceType: 'DEBTS',
        resourceId: 'u_an',
        title: 'Nhắc nhở công nợ',
        body: 'An nhắc bạn thanh toán',
      ),
    );
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const ExmaApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);
    expect(
      router.state.uri.toString(),
      '/debts/pair/u_an',
    );
    expect(client.calls, contains('GET /debts/counterparties/u_an'));
    expect(client.calls, contains('POST /notifications/n_cold_1/read'));
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Foreground banner, lock-screen opens (INVITATION, CLAIM_REQUEST, DEBT_REMINDER), and app resume refresh authoritative server data',
      (t) async {
    final client = _RecordingApiClient();
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_chi',
          displayName: 'Chi',
          email: 'chi@example.com',
          accessToken: 'jwt_chi_fg',
        );
    await t.pumpAndSettle();
    final router = container.read(billRouterProvider);
    client.calls.clear();

    // 1. Foreground TRANSFER_REPORTED shows banner, refreshes data, and does not auto-navigate.
    client.handlers['GET /notifications'] = () async => _RecordingApiClient.ok({
          'items': [
            {
              'id': 'n_fg_tr',
              'event_type': 'TRANSFER_REPORTED',
              'resource_type': 'TRANSFER',
              'resource_id': 'tr_1',
              'title': 'Đã báo chuyển tiền',
              'body': 'Chi vừa báo chuyển 100.000 đ',
              'is_read': false,
              'created_at': '2026-12-31T08:00:00Z',
            },
          ],
          'unread_count': 1,
          'has_more': false,
        });
    gateway.emitForeground(const PushPayload(
      notificationId: 'n_fg_tr',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_1',
      title: 'Đã báo chuyển tiền',
      body: 'Chi vừa báo chuyển 100.000 đ',
    ));
    await t.pumpAndSettle();

    expect(
      router.state.uri.toString(),
      '/home',
    );
    expect(find.byKey(const Key('push-foreground-banner')), findsOneWidget);
    expect(client.calls, contains('GET /notifications'));
    expect(client.calls, contains('GET /debts/counterparties'));
    expect(client.calls, contains('GET /bills'));

    // Tapping "Xem" verifies server permission, marks read, and navigates.
    await t.tap(find.text('Xem'));
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/transfers/tr_1',
    );
    expect(client.calls, contains('GET /transfers/tr_1'));
    expect(client.calls, contains('POST /notifications/n_fg_tr/read'));

    // 2. Lock-screen / background INVITATION -> /groups.
    router.go('/home');
    await t.pumpAndSettle();
    gateway.emitOpened(const PushPayload(
      notificationId: 'n_bg_inv',
      eventType: 'GROUP_INVITATION',
      resourceType: 'INVITATION',
      resourceId: 'inv_1',
      title: 'Lời mời nhóm',
      body: 'An mời bạn vào Nhà chung',
    ));
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/groups',
    );
    expect(client.calls, contains('POST /notifications/n_bg_inv/read'));

    // 3. Lock-screen / background CLAIM_REQUEST -> /claims/cr_1.
    router.go('/home');
    await t.pumpAndSettle();
    gateway.emitOpened(const PushPayload(
      notificationId: 'n_bg_cr',
      eventType: 'CLAIM_REQUEST_OPENED',
      resourceType: 'CLAIM_REQUEST',
      resourceId: 'cr_1',
      title: 'Yêu cầu chọn món',
      body: 'Hãy chọn món bạn dùng',
    ));
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/claims/cr_1',
    );
    expect(client.calls, contains('GET /claim-requests/cr_1'));
    expect(client.calls, contains('POST /notifications/n_bg_cr/read'));

    // 4. Lock-screen / background DEBT_REMINDER -> /debts/pair/u_an.
    router.go('/home');
    await t.pumpAndSettle();
    gateway.emitOpened(const PushPayload(
      notificationId: 'n_bg_rem',
      eventType: 'DEBT_REMINDER',
      resourceType: 'DEBTS',
      resourceId: 'u_an',
      title: 'Nhắc nhở công nợ',
      body: 'An nhắc bạn kiểm tra sổ nợ',
    ));
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/debts/pair/u_an',
    );
    expect(client.calls, contains('GET /debts/counterparties/u_an'));
    expect(client.calls, contains('POST /notifications/n_bg_rem/read'));

    // 5. AppLifecycleState.resumed triggers fresh server reads.
    router.go('/home');
    await t.pumpAndSettle();
    final notifCallsBefore =
        client.calls.where((c) => c == 'GET /notifications').length;
    final debtCallsBefore =
        client.calls.where((c) => c == 'GET /debts/counterparties').length;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(
      client.calls.where((c) => c == 'GET /notifications').length,
      greaterThan(notifCallsBefore),
    );
    expect(
      client.calls.where((c) => c == 'GET /debts/counterparties').length,
      greaterThan(debtCallsBefore),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Account switch, Guest discard, mid-flight cancellation, 404 blocking, and FCM token rotation/unregister behave safely',
      (t) async {
    final client = _RecordingApiClient();
    final tokenStore = InMemoryTokenStore();
    final gateway = _ControllablePushGateway(
      token: 'tok_v1_123456',
      initialMessage: const PushPayload(
        notificationId: 'n_discard',
        eventType: 'SETTLEMENT_TRANSFER_ISSUED',
        resourceType: 'TRANSFER',
        resourceId: 'tr_old',
        title: 'Lệnh chuyển cũ',
        body: 'Không được mở sau khi vào Khách / đổi tài khoản',
      ),
    );
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);

    // Part A: Pending cold-start payload is discarded on Guest mode entry.
    container.read(authControllerProvider.notifier).continueAsGuest();
    await t.pumpAndSettle();
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_1',
        );
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/home',
    );
    expect(client.calls, isNot(contains('GET /transfers/tr_old')));

    // Token v1 registered on login.
    expect(
      client.registeredTokenBodies.map((b) => b['fcm_token']).toList(),
      ['tok_v1_123456'],
    );

    // Part D (rotation): emitting onTokenRefresh registers tok_v2 and unregisters tok_v1.
    gateway.emitTokenRefresh('tok_v2_654321');
    await t.pumpAndSettle();
    expect(
      client.registeredTokenBodies.map((b) => b['fcm_token']).toList(),
      ['tok_v1_123456', 'tok_v2_654321'],
    );
    expect(
      client.calls,
      contains('DELETE /devices/fcm-token?fcm_token=tok_v1_123456'),
    );

    // Part B: Mid-flight openPushPayload is cancelled on account switch via Completer.
    final verifyStarted = Completer<void>();
    final verifyGate = Completer<void>();
    client.handlers['GET /transfers/tr_an_race'] = () async {
      if (!verifyStarted.isCompleted) {
        verifyStarted.complete();
      }
      await verifyGate.future;
      return _RecordingApiClient.ok({
        'id': 'tr_an_race',
        'batch_id': 'batch_race',
        'from_user_id': 'u_an',
        'from_display_name': 'An',
        'to_user_id': 'u_chi',
        'to_display_name': 'Chi',
        'amount_vnd': 50000,
        'status': 'UNREPORTED',
        'version': 1,
      });
    };
    gateway.emitOpened(const PushPayload(
      notificationId: 'n_race',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_an_race',
      title: 'Đang xác minh',
      body: 'Sẽ đổi tài khoản giữa chừng',
    ));
    await verifyStarted.future;
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_binh_1',
        );
    verifyGate.complete();
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/home',
    );
    expect(client.calls, isNot(contains('POST /notifications/n_race/read')));

    // Part C: Cross-account 404 is blocked safely with SnackBar.
    client.handlers['GET /debts/counterparties/u_other'] = () async {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Not found',
      );
    };
    gateway.emitOpened(const PushPayload(
      notificationId: 'n_404',
      eventType: 'DEBT_REMINDER',
      resourceType: 'DEBTS',
      resourceId: 'u_other',
      title: 'Nhắc nợ cũ',
      body: 'Không thuộc tài khoản hiện tại',
    ));
    await t.pumpAndSettle();
    expect(
      router.state.uri.toString(),
      '/home',
    );
    expect(find.byKey(const Key('push-blocked-snackbar')), findsOneWidget);
    expect(
      find.text('Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại.'),
      findsOneWidget,
    );

    // Part D (logout unregister): tok_v2 is unregistered BEFORE POST /auth/logout.
    gateway.emitTokenRefresh('tok_v2_654321');
    await t.pumpAndSettle();
    client.calls.clear();
    await container.read(authControllerProvider.notifier).logout();
    await t.pumpAndSettle();
    final unregisterIdx = client.calls.indexOf(
      'DELETE /devices/fcm-token?fcm_token=tok_v2_654321',
    );
    final logoutIdx = client.calls.indexOf('POST /auth/logout');
    expect(unregisterIdx, greaterThanOrEqualTo(0));
    expect(logoutIdx, greaterThan(unregisterIdx));
  });

  test(
      'Mid-permission session switch cancels stale syncFcmToken without registering token',
      () async {
    final permStarted = Completer<void>();
    final permGate = Completer<void>();
    final isolatedClient = _RecordingApiClient();
    final isolatedGateway = _ControllablePushGateway(token: 'tok_stale_an')
      ..onRequestPermission = () async {
        permStarted.complete();
        await permGate.future;
        return true;
      };
    addTearDown(isolatedGateway.dispose);
    final isolatedStore = InMemoryTokenStore();
    final isolatedContainer = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(isolatedClient),
        tokenStoreProvider.overrideWithValue(isolatedStore),
        pushMessagingGatewayProvider.overrideWithValue(isolatedGateway),
      ],
    );
    addTearDown(isolatedContainer.dispose);

    await isolatedContainer.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_perm',
        );
    final syncFuture = isolatedContainer
        .read(notificationControllerProvider.notifier)
        .syncFcmToken();
    await permStarted.future;
    await isolatedContainer.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_binh_perm',
        );
    permGate.complete();
    await syncFuture;
    expect(isolatedClient.registeredTokenBodies, isEmpty);
  });

  testWidgets(
      'In-flight getInitialMessage is discarded after entering Guest and authenticating',
      (t) async {
    final initialCompleter = Completer<PushPayload?>();
    final client = _RecordingApiClient();
    final tokenStore = InMemoryTokenStore();
    final gateway = _ControllablePushGateway()
      ..onGetInitialMessage = () => initialCompleter.future;
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);

    container.read(authControllerProvider.notifier).continueAsGuest();
    await t.pumpAndSettle();
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_late_cold',
        );
    await t.pumpAndSettle();

    initialCompleter.complete(const PushPayload(
      notificationId: 'n_late_cold',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_late_cold',
      title: 'Cold start muộn',
      body: 'Phải bị bỏ qua sau khi vào Khách',
    ));
    await t.pumpAndSettle();

    expect(router.state.uri.toString(), '/home');
    expect(client.calls, isNot(contains('GET /transfers/tr_late_cold')));
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Foreground SnackBar action ignores account switch, query-param route avoids duplicate push, and resume refreshes outside MainShell',
      (t) async {
    final client = _RecordingApiClient();
    final tokenStore = InMemoryTokenStore();
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_banner',
        );
    await t.pumpAndSettle();

    // 1. Capture foreground SnackBar action for u_an, switch to u_binh, then invoke action.
    client.handlers['GET /notifications'] = () async => _RecordingApiClient.ok({
          'items': [
            {
              'id': 'n_fg_stale',
              'event_type': 'TRANSFER_REPORTED',
              'resource_type': 'TRANSFER',
              'resource_id': 'tr_fg_stale',
              'title': 'Chuyển tiền cũ',
              'body': 'Thuộc tài khoản An',
              'is_read': false,
              'created_at': '2026-12-31T08:00:00Z',
            },
          ],
          'unread_count': 1,
          'has_more': false,
        });
    gateway.emitForeground(const PushPayload(
      notificationId: 'n_fg_stale',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_fg_stale',
      title: 'Chuyển tiền cũ',
      body: 'Thuộc tài khoản An',
    ));
    await t.pumpAndSettle();

    final action = t.widget<SnackBarAction>(find.byType(SnackBarAction));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_binh_banner',
        );
    await t.pumpAndSettle();
    client.calls.clear();

    action.onPressed();
    await t.pumpAndSettle();
    expect(router.state.uri.toString(), '/home');
    expect(client.calls, isNot(contains('GET /transfers/tr_fg_stale')));

    // 2. Duplicate route suppression when query parameters are present.
    router.go('/debts/pair/u_an?name=An');
    await t.pumpAndSettle();
    gateway.emitOpened(const PushPayload(
      notificationId: 'n_dup_pair',
      eventType: 'DEBT_REMINDER',
      resourceType: 'DEBTS',
      resourceId: 'u_an',
      title: 'Nhắc nợ',
      body: 'Đang mở sẵn sổ nợ An',
    ));
    await t.pumpAndSettle();
    expect(router.state.uri.toString(), '/debts/pair/u_an?name=An');
    expect(router.canPop(), isFalse);

    // 3. Resume refresh triggers outside MainShell (e.g., on /transfers/:id).
    router.go('/transfers/tr_resume_1');
    await t.pumpAndSettle();
    client.calls.clear();

    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(client.calls, contains('GET /transfers/tr_resume_1'));
    expect(client.calls, contains('GET /notifications'));
    expect(t.takeException(), isNull);
  });

  test(
      'Stale bootstrapAuthenticatedSession and slow clearFcmToken abort safely across session switch',
      () async {
    final listStarted = Completer<void>();
    final listGate = Completer<ApiResponse<Map<String, dynamic>>>();
    final isolatedClient = _RecordingApiClient();
    isolatedClient.handlers['GET /notifications'] = () {
      if (!listStarted.isCompleted) {
        listStarted.complete();
      }
      return listGate.future;
    };

    final tokenStarted = Completer<void>();
    final tokenGate = Completer<String?>();
    final isolatedGateway = _ControllablePushGateway(token: null)
      ..onGetToken = () {
        if (!tokenStarted.isCompleted) {
          tokenStarted.complete();
        }
        return tokenGate.future;
      };
    addTearDown(isolatedGateway.dispose);

    final isolatedStore = InMemoryTokenStore();
    final isolatedContainer = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(isolatedClient),
        tokenStoreProvider.overrideWithValue(isolatedStore),
        pushMessagingGatewayProvider.overrideWithValue(isolatedGateway),
      ],
    );
    addTearDown(isolatedContainer.dispose);

    await isolatedContainer.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_boot',
        );

    final oldController =
        isolatedContainer.read(notificationControllerProvider.notifier);
    final bootstrapFuture = oldController.bootstrapAuthenticatedSession();
    await listStarted.future;

    final clearFuture = oldController.clearFcmToken();
    await tokenStarted.future;

    // Switch account while both GET /notifications and getToken() are in flight.
    await isolatedContainer.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_binh_boot',
        );

    listGate.complete(_RecordingApiClient.ok({
      'items': [
        {
          'id': 'n_stale_an',
          'event_type': 'DEBT_REMINDER',
          'resource_type': 'DEBTS',
          'resource_id': 'u_chi',
          'title': 'Cũ của An',
          'body': 'Không được đổ vào Bình',
          'is_read': false,
          'created_at': '2026-12-31T08:00:00Z',
        },
      ],
      'unread_count': 1,
      'has_more': false,
    }));
    tokenGate.complete('tok_shared_device');

    await bootstrapFuture;
    await clearFuture;

    expect(
      isolatedContainer.read(notificationControllerProvider).items,
      isEmpty,
    );
    expect(
      isolatedClient.calls,
      isNot(contains('DELETE /devices/fcm-token?fcm_token=tok_shared_device')),
    );
  });

  testWidgets(
      'Cross-account foreground push after logout/login does not display previous account banner content',
      (t) async {
    final client = _RecordingApiClient();
    client.handlers['GET /notifications'] = () async => _RecordingApiClient.ok({
          'items': const [],
          'unread_count': 0,
          'has_more': false,
        });
    client.handlers['GET /transfers/tr_an_only'] = () async {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Not found',
      );
    };
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));

    // An logs in, logs out, then Bình logs in.
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_fg_sec',
        );
    await t.pumpAndSettle();
    await container.read(authControllerProvider.notifier).logout();
    await t.pumpAndSettle();
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_binh_fg_sec',
        );
    await t.pumpAndSettle();

    // Delayed push with notification_id belonging to An.
    gateway.emitForeground(const PushPayload(
      notificationId: 'n_an_delayed',
      eventType: 'DEBT_REMINDER',
      resourceType: 'DEBTS',
      resourceId: 'u_chi',
      title: 'An vừa nhận nhắc nợ',
      body: 'Nội dung riêng của An',
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('push-foreground-banner')), findsNothing);
    expect(find.textContaining('An vừa nhận nhắc nợ'), findsNothing);
    expect(find.textContaining('Nội dung riêng của An'), findsNothing);

    // Delayed push without notification_id pointing to An's inaccessible transfer.
    gateway.emitForeground(const PushPayload(
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_an_only',
      title: 'Giao dịch riêng của An',
      body: 'Không được lộ cho Bình',
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('push-foreground-banner')), findsNothing);
    expect(find.textContaining('Giao dịch riêng của An'), findsNothing);

    // Delayed push carrying explicit recipientUserId for An.
    gateway.emitForeground(const PushPayload(
      recipientUserId: 'u_an',
      eventType: 'DEBT_REMINDER',
      resourceType: 'DEBTS',
      resourceId: 'u_chi',
      title: 'Nhắc nợ của An',
      body: 'Recipient khác phiên Bình',
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('push-foreground-banner')), findsNothing);
    expect(find.textContaining('Nhắc nợ của An'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'PairDebtScreen refreshes pairDebtProvider on TRANSFER_CONFIRMED foreground push and app resume',
      (t) async {
    var netBalance = -150000;
    final client = _RecordingApiClient();
    client.handlers['GET /debts/counterparties/u_an'] = () async =>
        _RecordingApiClient.ok({
          'user_id': 'u_an',
          'display_name': 'An',
          'net_balance_vnd': netBalance,
          'available_net_vnd': netBalance,
          'active_transfers': const [],
          'total': 0,
          'offset': 0,
          'has_more': false,
          'items': const [],
        });
    client.handlers['GET /notifications'] = () async => _RecordingApiClient.ok({
          'items': const [],
          'unread_count': 0,
          'has_more': false,
        });

    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_binh_pair',
        );
    await t.pumpAndSettle();

    container.read(billRouterProvider).go('/debts/pair/u_an');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pair-debt-screen')), findsOneWidget);
    expect(find.text('150.000 đ'), findsOneWidget);

    // 1. Server balance drops to -50.000đ, TRANSFER_CONFIRMED foreground push arrives.
    netBalance = -50000;
    client.calls.clear();
    gateway.emitForeground(const PushPayload(
      eventType: 'TRANSFER_CONFIRMED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_confirmed_1',
      title: 'Đã xác nhận thanh toán',
      body: 'An đã xác nhận 100.000 đ',
    ));
    await t.pumpAndSettle();
    expect(client.calls, contains('GET /debts/counterparties/u_an'));
    expect(find.text('50.000 đ'), findsOneWidget);
    expect(find.text('150.000 đ'), findsNothing);

    // 2. Server balance drops to -20.000đ, app resumes from background.
    netBalance = -20000;
    client.calls.clear();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(client.calls, contains('GET /debts/counterparties/u_an'));
    expect(find.text('20.000 đ'), findsOneWidget);
    expect(find.text('50.000 đ'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test(
      'Permission denied blocks both syncFcmToken and handleTokenRefresh (generic gateway and FirebasePushMessagingGateway)',
      () async {
    // Part A: generic PushMessagingGateway.
    final client = _RecordingApiClient();
    final gateway = _ControllablePushGateway(token: 'tok_denied_1')
      ..onRequestPermission = () async => false;
    addTearDown(gateway.dispose);
    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(client),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        pushMessagingGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_denied',
        );
    final ctrl = container.read(notificationControllerProvider.notifier);
    await ctrl.syncFcmToken();
    await ctrl.handleTokenRefresh('tok_rotated_while_denied');
    expect(client.registeredTokenBodies, isEmpty);
    expect(client.calls, isNot(contains('POST /devices/fcm-token')));

    // Part B: FirebasePushMessagingGateway checks hasPermission (never prompts requestPermission).
    const channel = MethodChannel(FirebasePushMessagingGateway.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final methodCalls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      methodCalls.add(call.method);
      if (call.method == 'isConfigured') return true;
      if (call.method == 'hasPermission') return false;
      if (call.method == 'requestPermission') return false;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final nativeClient = _RecordingApiClient();
    final nativeGateway = FirebasePushMessagingGateway(channel: channel);
    addTearDown(nativeGateway.dispose);
    final nativeContainer = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(nativeClient),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        pushMessagingGatewayProvider.overrideWithValue(nativeGateway),
      ],
    );
    addTearDown(nativeContainer.dispose);

    await nativeContainer.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_native_denied',
        );
    await nativeContainer
        .read(notificationControllerProvider.notifier)
        .handleTokenRefresh('tok_native_rotated_denied');

    expect(methodCalls, contains('hasPermission'));
    expect(methodCalls, isNot(contains('requestPermission')));
    expect(nativeClient.registeredTokenBodies, isEmpty);
    expect(nativeClient.calls, isNot(contains('POST /devices/fcm-token')));
  });

  testWidgets(
      'Shared resource push missing both notification_id and recipientUserId refreshes data without showing banner',
      (t) async {
    final client = _RecordingApiClient();
    client.handlers['GET /transfers/tr_shared'] = () async =>
        _RecordingApiClient.ok({
          'id': 'tr_shared',
          'batch_id': 'batch_shared',
          'from_user_id': 'u_an',
          'from_display_name': 'An',
          'to_user_id': 'u_chi',
          'to_display_name': 'Chi',
          'amount_vnd': 100000,
          'status': 'PENDING_CONFIRMATION',
          'version': 1,
        });
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_chi',
          displayName: 'Chi',
          email: 'chi@example.com',
          accessToken: 'jwt_chi_shared_fg',
        );
    await t.pumpAndSettle();
    client.calls.clear();

    gateway.emitForeground(const PushPayload(
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_shared',
      title: 'Nội dung của An',
      body: 'Không được hiện cho Chi',
    ));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('push-foreground-banner')), findsNothing);
    expect(find.textContaining('Nội dung của An'), findsNothing);
    expect(find.textContaining('Không được hiện cho Chi'), findsNothing);
    expect(client.calls, contains('GET /notifications'));
    expect(client.calls, contains('GET /debts/counterparties'));
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Opening push with mismatched recipientUserId blocks navigation, verification, and markAsRead even on shared transfer',
      (t) async {
    final client = _RecordingApiClient();
    client.handlers['GET /transfers/tr_shared'] = () async =>
        _RecordingApiClient.ok({
          'id': 'tr_shared',
          'batch_id': 'batch_shared',
          'from_user_id': 'u_an',
          'from_display_name': 'An',
          'to_user_id': 'u_chi',
          'to_display_name': 'Chi',
          'amount_vnd': 100000,
          'status': 'PENDING_CONFIRMATION',
          'version': 1,
        });
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_chi',
          displayName: 'Chi',
          email: 'chi@example.com',
          accessToken: 'jwt_chi_shared_open',
        );
    await t.pumpAndSettle();
    client.calls.clear();

    gateway.emitOpened(const PushPayload(
      notificationId: 'n_an_shared',
      recipientUserId: 'u_an',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_shared',
      title: 'Thông báo của An',
      body: 'Chi không được mở thay An',
    ));
    await t.pumpAndSettle();

    expect(router.state.uri.toString(), '/home');
    expect(client.calls, isNot(contains('GET /transfers/tr_shared')));
    expect(
      client.calls,
      isNot(contains('POST /notifications/n_an_shared/read')),
    );
    expect(find.byKey(const Key('push-blocked-snackbar')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test(
      'Out-of-order permission checks during consecutive token rotations keep only the newer token',
      () async {
    final perm1 = Completer<bool>();
    final perm2 = Completer<bool>();
    var callCount = 0;

    final client = _RecordingApiClient();
    final gateway = _ControllablePushGateway(token: null)
      ..onRequestPermission = () {
        callCount += 1;
        return callCount == 1 ? perm1.future : perm2.future;
      };
    addTearDown(gateway.dispose);

    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(client),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        pushMessagingGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_rotate_order',
        );

    final ctrl = container.read(notificationControllerProvider.notifier);
    final f1 = ctrl.handleTokenRefresh('tok_old_111111');
    final f2 = ctrl.handleTokenRefresh('tok_new_222222');

    // Newer token permission completes first; older token resolves later.
    perm2.complete(true);
    await f2;
    perm1.complete(true);
    await f1;

    expect(
      client.registeredTokenBodies.map((b) => b['fcm_token']).toList(),
      ['tok_new_222222'],
    );
  });

  testWidgets(
      'Logout while rotated POST /devices/fcm-token is in flight unregisters both old and new tokens',
      (t) async {
    final regStarted = Completer<void>();
    final regGate = Completer<ApiResponse<Map<String, dynamic>>>();
    final client = _RecordingApiClient();
    final gateway = _ControllablePushGateway(token: 'tok_old_111111');
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_inflight_logout',
        );
    await t.pumpAndSettle();
    expect(
      client.registeredTokenBodies.map((b) => b['fcm_token']).toList(),
      ['tok_old_111111'],
    );

    client.handlers['POST /devices/fcm-token'] = () {
      if (!regStarted.isCompleted) {
        regStarted.complete();
      }
      return regGate.future;
    };
    client.calls.clear();

    final rotateFuture = container
        .read(notificationControllerProvider.notifier)
        .handleTokenRefresh('tok_new_222222');
    await regStarted.future;

    final logoutFuture = container.read(authControllerProvider.notifier).logout();
    regGate.complete(_RecordingApiClient.ok({'ok': true}));
    await rotateFuture;
    await logoutFuture;
    await t.pumpAndSettle();

    final oldDelIdx = client.calls.indexOf(
      'DELETE /devices/fcm-token?fcm_token=tok_old_111111',
    );
    final newDelIdx = client.calls.indexOf(
      'DELETE /devices/fcm-token?fcm_token=tok_new_222222',
    );
    final logoutIdx = client.calls.indexOf('POST /auth/logout');
    expect(oldDelIdx, greaterThanOrEqualTo(0));
    expect(newDelIdx, greaterThanOrEqualTo(0));
    expect(logoutIdx, greaterThan(oldDelIdx));
    expect(logoutIdx, greaterThan(newDelIdx));
  });

  testWidgets(
      'resolveAndOpenPush blocks navigation on shared transfer when markRead returns 404 without recipientUserId',
      (t) async {
    final client = _RecordingApiClient();
    client.handlers['GET /transfers/tr_shared'] = () async =>
        _RecordingApiClient.ok({
          'id': 'tr_shared',
          'batch_id': 'batch_shared',
          'from_user_id': 'u_an',
          'from_display_name': 'An',
          'to_user_id': 'u_chi',
          'to_display_name': 'Chi',
          'amount_vnd': 100000,
          'status': 'PENDING_CONFIRMATION',
          'version': 1,
        });
    client.handlers['POST /notifications/n_an/read'] = () async {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy thông báo.',
      );
    };
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_chi',
          displayName: 'Chi',
          email: 'chi@example.com',
          accessToken: 'jwt_chi_404_read',
        );
    await t.pumpAndSettle();

    gateway.emitOpened(const PushPayload(
      notificationId: 'n_an',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_shared',
      title: 'Thông báo của An',
      body: 'Chi không được mở thay An',
    ));
    await t.pumpAndSettle();

    expect(router.state.uri.toString(), '/home');
    expect(find.byKey(const Key('push-blocked-snackbar')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test(
      'FirebasePushMessagingGateway skips requestPermission, hasPermission, and getToken when isConfigured is false',
      () async {
    const channel = MethodChannel(FirebasePushMessagingGateway.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final methodCalls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      methodCalls.add(call.method);
      if (call.method == 'isConfigured') return false;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final client = _RecordingApiClient();
    final gateway = FirebasePushMessagingGateway(channel: channel);
    addTearDown(gateway.dispose);

    expect(await gateway.requestPermission(), isFalse);
    expect(await gateway.hasPermission(), isFalse);
    expect(await gateway.getToken(), isNull);

    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(client),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        pushMessagingGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_unconfigured',
        );
    await container.read(notificationControllerProvider.notifier).syncFcmToken();

    expect(methodCalls, contains('isConfigured'));
    expect(methodCalls, isNot(contains('requestPermission')));
    expect(methodCalls, isNot(contains('hasPermission')));
    expect(methodCalls, isNot(contains('getToken')));
    expect(client.calls, isNot(contains('POST /devices/fcm-token')));
  });

  testWidgets(
      'Logout awaits in-flight POST /devices/fcm-token before DELETE so server retains zero tokens',
      (t) async {
    final serverTokens = <String>{};
    final events = <String>[];
    final regStarted = Completer<void>();
    final regGate = Completer<ApiResponse<Map<String, dynamic>>>();
    final client = _RecordingApiClient();
    client.handlers['POST /devices/fcm-token'] = () async {
      final tok = client.registeredTokenBodies.last['fcm_token'] as String;
      if (tok == 'tok_new_222222') {
        if (!regStarted.isCompleted) {
          regStarted.complete();
        }
        await regGate.future;
      }
      serverTokens.add(tok);
      events.add('POST_DONE $tok');
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['DELETE /devices/fcm-token?fcm_token=tok_old_111111'] =
        () async {
      serverTokens.remove('tok_old_111111');
      events.add('DELETE tok_old_111111');
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['DELETE /devices/fcm-token?fcm_token=tok_new_222222'] =
        () async {
      serverTokens.remove('tok_new_222222');
      events.add('DELETE tok_new_222222');
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['POST /auth/logout'] = () async {
      events.add('LOGOUT');
      return _RecordingApiClient.ok({'ok': true});
    };

    final gateway = _ControllablePushGateway(token: 'tok_old_111111');
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_post_delete_order',
        );
    await t.pumpAndSettle();
    expect(serverTokens, {'tok_old_111111'});

    final rotateFuture = container
        .read(notificationControllerProvider.notifier)
        .handleTokenRefresh('tok_new_222222');
    await regStarted.future;

    final logoutFuture = container.read(authControllerProvider.notifier).logout();
    regGate.complete(_RecordingApiClient.ok({'ok': true}));
    await rotateFuture;
    await logoutFuture;
    await t.pumpAndSettle();

    expect(serverTokens, isEmpty);
    final postDoneIdx = events.indexOf('POST_DONE tok_new_222222');
    final deleteNewIdx = events.indexOf('DELETE tok_new_222222');
    final logoutIdx = events.indexOf('LOGOUT');
    expect(postDoneIdx, greaterThanOrEqualTo(0));
    expect(deleteNewIdx, greaterThan(postDoneIdx));
    expect(logoutIdx, greaterThan(deleteNewIdx));
  });

  testWidgets(
      'resolveAndOpenPush fails closed on shared transfer when markRead returns 503 without recipientUserId',
      (t) async {
    final client = _RecordingApiClient();
    client.handlers['GET /transfers/tr_shared'] = () async =>
        _RecordingApiClient.ok({
          'id': 'tr_shared',
          'batch_id': 'batch_shared',
          'from_user_id': 'u_an',
          'from_display_name': 'An',
          'to_user_id': 'u_chi',
          'to_display_name': 'Chi',
          'amount_vnd': 100000,
          'status': 'PENDING_CONFIRMATION',
          'version': 1,
        });
    client.handlers['POST /notifications/n_an/read'] = () async {
      throw const ApiError(
        statusCode: 503,
        code: 'SERVICE_UNAVAILABLE',
        message: 'Dịch vụ tạm thời gián đoạn.',
      );
    };
    final gateway = _ControllablePushGateway();
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final router = container.read(billRouterProvider);
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_chi',
          displayName: 'Chi',
          email: 'chi@example.com',
          accessToken: 'jwt_chi_503_read',
        );
    await t.pumpAndSettle();

    gateway.emitOpened(const PushPayload(
      notificationId: 'n_an',
      eventType: 'TRANSFER_REPORTED',
      resourceType: 'TRANSFER',
      resourceId: 'tr_shared',
      title: 'Thông báo của An',
      body: 'Chi không được mở khi markRead 503',
    ));
    await t.pumpAndSettle();

    expect(router.state.uri.toString(), '/home');
    expect(find.byKey(const Key('push-blocked-snackbar')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Token rotation during delayed DELETE or POST /auth/logout is blocked completely',
      (t) async {
    final serverTokens = <String>{};
    final delStarted = Completer<void>();
    final delGate = Completer<ApiResponse<Map<String, dynamic>>>();
    final logoutStarted = Completer<void>();
    final logoutGate = Completer<ApiResponse<Map<String, dynamic>>>();

    final client = _RecordingApiClient();
    client.handlers['POST /devices/fcm-token'] = () async {
      final tok = client.registeredTokenBodies.last['fcm_token'] as String;
      serverTokens.add(tok);
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['DELETE /devices/fcm-token?fcm_token=tok_old_111111'] =
        () async {
      if (!delStarted.isCompleted) {
        delStarted.complete();
      }
      await delGate.future;
      serverTokens.remove('tok_old_111111');
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['POST /auth/logout'] = () async {
      if (!logoutStarted.isCompleted) {
        logoutStarted.complete();
      }
      await logoutGate.future;
      return _RecordingApiClient.ok({'ok': true});
    };

    final gateway = _ControllablePushGateway(token: 'tok_old_111111');
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_mid_logout_rotate',
        );
    await t.pumpAndSettle();
    expect(serverTokens, {'tok_old_111111'});

    final logoutFuture = container.read(authControllerProvider.notifier).logout();
    await delStarted.future;

    // Rotate during delayed DELETE.
    await container
        .read(notificationControllerProvider.notifier)
        .handleTokenRefresh('tok_mid_delete');
    gateway.emitTokenRefresh('tok_mid_delete_stream');
    await t.pump();

    delGate.complete(_RecordingApiClient.ok({'ok': true}));
    await logoutStarted.future;

    // Rotate during delayed POST /auth/logout.
    await container
        .read(notificationControllerProvider.notifier)
        .handleTokenRefresh('tok_mid_logout');

    logoutGate.complete(_RecordingApiClient.ok({'ok': true}));
    await logoutFuture;
    await t.pumpAndSettle();

    expect(serverTokens, isEmpty);
    expect(
      client.registeredTokenBodies.map((b) => b['fcm_token']).toList(),
      ['tok_old_111111'],
    );
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Concurrent syncFcmToken and handleTokenRefresh for same token deduplicate POST and logout awaits it before DELETE',
      (t) async {
    final serverTokens = <String>{};
    final events = <String>[];
    var postCount = 0;
    final postStarted = Completer<void>();
    final postGate = Completer<ApiResponse<Map<String, dynamic>>>();

    final client = _RecordingApiClient();
    client.handlers['POST /devices/fcm-token'] = () async {
      postCount += 1;
      final tok = client.registeredTokenBodies.last['fcm_token'] as String;
      if (!postStarted.isCompleted) {
        postStarted.complete();
      }
      await postGate.future;
      serverTokens.add(tok);
      events.add('POST_DONE $tok');
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['DELETE /devices/fcm-token?fcm_token=tok_same_111'] =
        () async {
      serverTokens.remove('tok_same_111');
      events.add('DELETE tok_same_111');
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['POST /auth/logout'] = () async {
      events.add('LOGOUT');
      return _RecordingApiClient.ok({'ok': true});
    };

    final gateway = _ControllablePushGateway(token: 'tok_same_111');
    addTearDown(gateway.dispose);
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(client),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          authRepositoryProvider
              .overrideWithValue(RemoteAuthRepository(client)),
          pushMessagingGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_dedup_same',
        );
    final syncFuture = container
        .read(notificationControllerProvider.notifier)
        .syncFcmToken();
    await postStarted.future;

    final dupRefreshFuture = container
        .read(notificationControllerProvider.notifier)
        .handleTokenRefresh('tok_same_111');
    await t.pump();

    final logoutFuture = container.read(authControllerProvider.notifier).logout();
    postGate.complete(_RecordingApiClient.ok({'ok': true}));
    await syncFuture;
    await dupRefreshFuture;
    await logoutFuture;
    await t.pumpAndSettle();

    expect(postCount, 1);
    expect(serverTokens, isEmpty);
    final postDoneIdx = events.indexOf('POST_DONE tok_same_111');
    final deleteIdx = events.indexOf('DELETE tok_same_111');
    final logoutIdx = events.indexOf('LOGOUT');
    expect(postDoneIdx, greaterThanOrEqualTo(0));
    expect(deleteIdx, greaterThan(postDoneIdx));
    expect(logoutIdx, greaterThan(deleteIdx));
    expect(t.takeException(), isNull);
  });

  test(
      'Slow POST superseded by faster token rotation unregisters the stale token once settled',
      () async {
    final serverTokens = <String>{};
    final slowStarted = Completer<void>();
    final slowGate = Completer<ApiResponse<Map<String, dynamic>>>();

    final client = _RecordingApiClient();
    client.handlers['POST /devices/fcm-token'] = () async {
      final tok = client.registeredTokenBodies.last['fcm_token'] as String;
      if (tok == 'tok_slow_1') {
        if (!slowStarted.isCompleted) {
          slowStarted.complete();
        }
        await slowGate.future;
      }
      serverTokens.add(tok);
      return _RecordingApiClient.ok({'ok': true});
    };
    client.handlers['DELETE /devices/fcm-token?fcm_token=tok_slow_1'] =
        () async {
      serverTokens.remove('tok_slow_1');
      return _RecordingApiClient.ok({'ok': true});
    };

    final gateway = _ControllablePushGateway(token: 'tok_slow_1');
    addTearDown(gateway.dispose);
    final container = ProviderContainer(
      overrides: [
        demoModeProvider.overrideWithValue(false),
        apiClientProvider.overrideWithValue(client),
        tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
        pushMessagingGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_an_superseded',
        );

    final ctrl = container.read(notificationControllerProvider.notifier);
    final slowFuture = ctrl.handleTokenRefresh('tok_slow_1');
    await slowStarted.future;

    await ctrl.handleTokenRefresh('tok_fast_2');
    expect(serverTokens, {'tok_fast_2'});

    slowGate.complete(_RecordingApiClient.ok({'ok': true}));
    await slowFuture;

    expect(serverTokens, {'tok_fast_2'});
  });
}
