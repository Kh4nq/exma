import 'dart:async';
import 'dart:io';
import 'package:go_router/go_router.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart'
    show tokenStoreProvider;
import 'package:exma_mobile/shared/data_envelope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/home/application/home_providers.dart';
import 'package:exma_mobile/features/home/presentation/pair_debt_screen.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';

class _Client implements ApiClient {
  final posts = <Object?>[];
  @override
  Future<ApiResponse<Map<String, dynamic>>> post(String path,
      {Object? body, String? idempotencyKey, bool includeAuth = true}) async {
    expect(path, '/settlements/quick-pair');
    expect(idempotencyKey, isNotEmpty);
    posts.add(body);
    return ApiResponse(data: {
      'id': 'batch',
      'transfers': [
        {
          'id': 'new',
          'batch_id': 'batch',
          'from_user_id': 'binh',
          'to_user_id': 'an'
        }
      ]
    }, requestId: 'r', serverTime: DateTime.now());
  }

  int net = -250000;
  Object? error;
  Completer<void>? wait;
  final offsets = <int>[];
  @override
  Future<ApiResponse<Map<String, dynamic>>> get(String path,
      {Map<String, dynamic>? queryParameters, bool includeAuth = true}) async {
    expect(path, '/debts/counterparties/an');
    final offset = queryParameters!['offset'] as int;
    offsets.add(offset);
    final balance = net;
    await wait?.future;
    if (error != null) throw error!;
    return ApiResponse(data: {
      'user_id': 'an',
      'display_name': 'An',
      'net_balance_vnd': balance,
      'available_net_vnd': balance < 0 ? -50000 : balance,
      'active_transfers': [
        if (balance < 0)
          for (final id in ['a', 'b'])
            {
              'id': id,
              'batch_id': id,
              'from_user_id': 'binh',
              'to_user_id': 'an',
              'amount_vnd': 100000,
              'status': 'UNREPORTED'
            }
      ],
      'total': 2,
      'offset': offset,
      'has_more': offset == 0,
      'items': [
        {
          'bill_id': 'b$offset',
          'title': offset == 0 ? 'An mua hộ' : 'Bữa tối',
          'purchase_date': '2026-12-19',
          'net_remaining_vnd': balance,
          'reserved_vnd': balance < 0 ? 200000 : 0
        }
      ]
    }, requestId: 'r', serverTime: DateTime.now());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  sqfliteFfiInit();
  test('DEBTS reminder opens sender ledger', () {
    expect(
        resolveNotificationTargetRoute('DEBTS', 'an',
                eventType: 'DEBT_REMINDER')
            ?.path,
        '/debts/pair/an');
  });

  for (final code in [403, 404]) {
    test('offline first page isolated by account and revoked on $code',
        () async {
      final db = ExmaLocalDb(
          factory: databaseFactoryFfiNoIsolate,
          customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      final client = _Client();
      RemoteCounterpartyDebtRepository repo(String id) =>
          RemoteCounterpartyDebtRepository(client,
              userId: id, cacheStore: AccountReadCacheStore(db));
      final r = repo('binh');
      await r.pair('an');
      client.error = const SocketException('offline');
      expect((await r.pair('an')).isFromStaleCache, isTrue);
      await expectLater(
          repo('other').pair('an'), throwsA(isA<SocketException>()));
      client.error = ApiError(code: 'DENIED', message: '', statusCode: code);
      await expectLater(r.pair('an'), throwsA(isA<ApiError>()));
      client.error = const SocketException('offline');
      await expectLater(r.pair('an'), throwsA(isA<SocketException>()));
    });
  }

  final account = StateProvider((ref) => 'binh');
  Future<ProviderContainer> show(WidgetTester t, _Client client,
      {bool stale = false}) async {
    final router = GoRouter(initialLocation: '/debts/pair/an', routes: [
      GoRoute(
          path: '/debts/pair/:id',
          builder: (_, s) =>
              PairDebtScreen(counterpartyId: s.pathParameters['id']!)),
      for (final path in ['/bills/new', '/bills/:id', '/transfers/:id'])
        GoRoute(
            path: path,
            builder: (_, s) =>
                Scaffold(appBar: AppBar(), body: Text(s.uri.toString())))
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(ProviderScope(overrides: [
      apiClientProvider.overrideWithValue(client),
      if (stale)
        pairDebtProvider.overrideWith((ref, peer) async => DataEnvelope(
            data: (await RemoteCounterpartyDebtRepository(client).pair(peer))
                .data,
            isFromStaleCache: true)),
      billSessionProvider.overrideWith((ref) => SessionState(
          mode: AppMode.authenticated, userId: ref.watch(account))),
      remoteCounterpartyDebtRepositoryProvider.overrideWith((ref) =>
          RemoteCounterpartyDebtRepository(client, userId: ref.watch(account))),
    ], child: MaterialApp.router(routerConfig: router)));
    await t.pump();
    return ProviderScope.containerOf(t.element(find.byType(PairDebtScreen)));
  }

  testWidgets('payer only, multiple reservations, signed available and paging',
      (t) async {
    final client = _Client();
    await show(t, client);
    await t.pumpAndSettle();
    expect(find.text('Bạn cần trả'), findsOneWidget);
    expect(find.text('Có thể trả: 50.000 đ'), findsOneWidget);
    expect(find.byKey(const Key('transfer-a')), findsOneWidget);
    expect(find.byKey(const Key('transfer-b')), findsOneWidget);
    expect(find.text('An mua hộ'), findsOneWidget);
    expect(find.textContaining('19/12/2026'), findsOneWidget);
    await t.ensureVisible(find.text('Xem thêm'));
    await t.tap(find.text('Xem thêm'));
    await t.pumpAndSettle();
    expect(client.offsets, [0, 1]);
    expect(find.text('Bữa tối'), findsOneWidget);
  });
  testWidgets('account changes while loading discard old debtor response',
      (t) async {
    final wait = Completer<void>();
    final client = _Client()..wait = wait;
    final container = await show(t, client);
    client
      ..net = 100000
      ..wait = null;
    container.read(account.notifier).state = 'other';
    await t.pumpAndSettle();
    wait.complete();
    await t.pumpAndSettle();
    expect(find.text('Bạn cần nhận'), findsOneWidget);
    expect(find.text('Bạn cần trả'), findsNothing);
  });
  testWidgets('cached ledger cannot start settlement', (t) async {
    final client = _Client();
    await show(t, client, stale: true);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(
        t
            .widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, 'Trả nhanh'))
            .onPressed,
        isNull);
    expect(client.posts, isEmpty);
  });
  testWidgets('prefilled DIRECT bill and back reload the pair', (t) async {
    final client = _Client();
    await show(t, client);
    await t.pumpAndSettle();
    await t.tap(find.text('Ghi khoản mới'));
    await t.pumpAndSettle();
    expect(
        find.text(
            '/bills/new?scope=DIRECT&participantId=an&participantName=An'),
        findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(client.offsets, [0, 0]);
    await t.ensureVisible(find.text('An mua hộ'));
    await t.tap(find.text('An mua hộ'));
    await t.pumpAndSettle();
    expect(find.text('/bills/b0'), findsOneWidget);
  });
  for (final changed in [true, false]) {
    testWidgets('payment rechecks balance before issuing, changed=$changed',
        (t) async {
      final client = _Client();
      await show(t, client);
      await t.pumpAndSettle();
      await t.tap(find.text('Trả nhanh'));
      await t.pumpAndSettle();
      expect(find.text('Bạn trả cho An'), findsOneWidget);
      if (changed) client.net = 300000;
      await t.tap(find.text('Tạo yêu cầu'));
      await t.pumpAndSettle();
      if (changed) {
        expect(client.posts, isEmpty);
        expect(find.text('Thu nhanh'), findsOneWidget);
      } else {
        expect(client.posts, [
          {
            'counterparty_id': 'an',
            'expected_available_net_vnd': -50000,
            'amount_vnd': 50000
          }
        ]);
        expect(find.text('/transfers/new'), findsOneWidget);
      }
    });
  }
  testWidgets('switch account during confirmation never posts as the new user',
      (t) async {
    final client = _Client();
    final container = await show(t, client);
    await t.pumpAndSettle();
    await t.tap(find.text('Trả nhanh'));
    await t.pumpAndSettle();
    final pending = Completer<void>();
    client.wait = pending;
    await t.tap(find.text('Tạo yêu cầu'));
    await t.pump();
    client.wait = null;
    container.read(account.notifier).state = 'other';
    await t.pump();
    pending.complete();
    await t.pumpAndSettle();
    expect(client.posts, isEmpty);
    expect(find.text('Tạo yêu cầu'), findsNothing);
  });

  testWidgets(
      'invalidated session with unchanged user ID cancels quick payment',
      (t) async {
    final client = _Client();
    final container = await show(t, client);
    await t.pumpAndSettle();
    await t.tap(find.text('Trả nhanh'));
    await t.pumpAndSettle();
    final pending = Completer<void>();
    client.wait = pending;
    await t.tap(find.text('Tạo yêu cầu'));
    await t.pump();
    client.wait = null;
    container.read(tokenStoreProvider).invalidateSessionEpoch();
    await t.pump();
    pending.complete();
    await t.pumpAndSettle();
    expect(client.posts, isEmpty);
    expect(find.text('Tạo yêu cầu'), findsNothing);
  });

  testWidgets('360x800 at 1.2x: receivable confirmation and transfer link',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final client = _Client()..net = 100000;
    final container = await show(t, client);
    await t.pumpAndSettle();
    await t.tap(find.text('Thu nhanh'));
    await t.pumpAndSettle();
    expect(find.text('An trả cho bạn'), findsOneWidget);
    await t.tap(find.text('Đóng'));
    await t.pumpAndSettle();
    client.net = -250000;
    container.invalidate(pairDebtProvider('an'));
    await t.pumpAndSettle();
    final transfer = find.byKey(const Key('transfer-b'));
    await t.ensureVisible(transfer);
    await t.tap(transfer);
    await t.pumpAndSettle();
    expect(find.text('/transfers/b'), findsOneWidget);
    expect(client.posts, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('zero net has no payment action', (t) async {
    await show(t, _Client()..net = 0);
    await t.pumpAndSettle();
    expect(find.text('Đã cân bằng'), findsOneWidget);
    expect(find.text('Trả nhanh'), findsNothing);
  });
}
