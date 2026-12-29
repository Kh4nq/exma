import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/notification_repository.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';

void main() {
  sqfliteFfiInit();

  testWidgets(
      'DP14 Guest offline /debts and /debts/pair/:userId settle, undo, and render cleanly at 360x800 @ 1.2x',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final flutterErrors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = flutterErrors.add;
    addTearDown(() => FlutterError.onError = previousOnError);

    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final guestRepo = GuestBillRepository(localDb);
    await guestRepo.upsertParticipant('peer_binh', 'Bình');
    await guestRepo.upsertParticipant('peer_chi', 'Chi');

    final b1 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Lẩu cuối tuần',
        purchaseDate: '2026-12-16',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Lẩu',
            unit: 'nồi',
            unitPriceVnd: 300000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [
              ExmaLocalDb.defaultGuestId,
              'peer_binh',
              'peer_chi',
            ],
          ),
        ],
      ),
      idempotencyKey: 'gd_1',
    );
    await guestRepo.confirmBill(
      b1.id,
      expectedVersion: 1,
      idempotencyKey: 'gd_1c',
    );

    final b2 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Cà phê sáng',
        purchaseDate: '2026-12-17',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Cà phê',
            unit: 'ly',
            unitPriceVnd: 60000,
            quantity: ExactQuantity.parse('2'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId, 'peer_binh'],
          ),
        ],
      ),
      idempotencyKey: 'gd_2',
    );
    await guestRepo.confirmBill(
      b2.id,
      expectedVersion: 1,
      idempotencyKey: 'gd_2c',
    );

    final router = createBillRouter(initialLocation: '/debts');
    addTearDown(router.dispose);
    final tokenStore = InMemoryTokenStore();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          billRouterProvider.overrideWithValue(router),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.guestOffline,
              userId: ExmaLocalDb.defaultGuestId,
              displayName: 'Khách',
            ),
          ),
        ],
        child: const MediaQuery(
          data: MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.2),
          ),
          child: BillsApp(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Sổ nợ ngoại tuyến'), findsOneWidget);
    expect(find.byKey(const Key('nav-debts')), findsNothing);
    expect(find.byKey(const Key('bill-page-fallback-back')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('guest-debts-to-receive-card')),
        matching: find.text('260.000 đ'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('guest-debt-peer-peer_binh')), findsOneWidget);
    expect(find.text('+160.000 đ'), findsOneWidget);
    expect(find.byKey(const Key('guest-debt-peer-peer_chi')), findsOneWidget);
    expect(find.text('+100.000 đ'), findsOneWidget);
    expect(
      t.getSize(find.byKey(const Key('guest-debts-new-direct'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(t.takeException(), isNull);
    expect(flutterErrors, isEmpty);

    // Open Bình 1-1 offline debt detail
    await t.tap(find.byKey(const Key('guest-debt-peer-peer_binh')));
    await t.pumpAndSettle();

    expect(find.text('Bình'), findsOneWidget);
    expect(find.text('Bình đang nợ bạn'), findsOneWidget);
    expect(find.text('+160.000 đ'), findsOneWidget);
    expect(
      t.getSize(find.byKey(const Key('guest-pair-settle-all'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(t.takeException(), isNull);
    expect(flutterErrors, isEmpty);

    // Settle one bill (Cà phê 60k) -> Bình drops 160k -> 100k
    final settleCafeBtn = find.byKey(Key('guest-settle-bill-${b2.id}'));
    await t.scrollUntilVisible(
      settleCafeBtn,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(settleCafeBtn);
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('guest-pair-summary-card')),
        matching: find.text('+100.000 đ'),
      ),
      findsOneWidget,
    );

    // Undo restores +160k, then Settle all drops Bình to 0 đ
    await t.tap(find.byKey(Key('guest-unsettle-bill-${b2.id}')));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('guest-pair-summary-card')),
        matching: find.text('+160.000 đ'),
      ),
      findsOneWidget,
    );

    await t.scrollUntilVisible(
      find.byKey(const Key('guest-pair-settle-all')),
      -160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('guest-pair-settle-all')));
    await t.pumpAndSettle();
    expect(find.text('Đã cân bằng với Bình'), findsOneWidget);
    expect(find.byKey(const Key('guest-pair-settle-all')), findsNothing);

    // Back to /debts -> Tổng cần nhận drops 260k -> 100k (Chi only)
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Sổ nợ ngoại tuyến'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('guest-debts-to-receive-card')),
        matching: find.text('100.000 đ'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'BillPage omits fallback back on authenticated /debts tab and keeps fallback back on direct /notifications',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(true),
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
          notificationRepositoryProvider.overrideWithValue(
            _EmptyNotificationRepository(),
          ),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_billpage_fallback_test',
        );
    await t.pumpAndSettle();

    final router = container.read(billRouterProvider);
    router.go('/debts');
    await t.pumpAndSettle();
    expect(find.text('Công nợ'), findsOneWidget);
    expect(find.byKey(const Key('bill-page-fallback-back')), findsNothing);

    router.go('/notifications');
    await t.pumpAndSettle();
    expect(find.text('Thông báo'), findsOneWidget);
    expect(find.byKey(const Key('bill-page-fallback-back')), findsOneWidget);

    await t.tap(find.byKey(const Key('bill-page-fallback-back')));
    await t.pumpAndSettle();
    expect(find.text('Chia cùng nhau'), findsOneWidget);
  });

  testWidgets(
      'DP14 GuestHomeScreen wires search, debts, pair shortcut, scan/vault split, and quick DIRECT split @ 360x800 1.2x',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final guestRepo = GuestBillRepository(localDb);
    await guestRepo.upsertParticipant('peer_binh', 'Bình');

    final directBill = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Bữa trưa',
        purchaseDate: '2026-12-17',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Cơm tấm',
            unit: 'phần',
            unitPriceVnd: 200000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId, 'peer_binh'],
          ),
        ],
      ),
      idempotencyKey: 'gh_1',
    );
    await guestRepo.confirmBill(
      directBill.id,
      expectedVersion: 1,
      idempotencyKey: 'gh_1c',
    );

    final router = createBillRouter(initialLocation: '/guest-home');
    addTearDown(router.dispose);
    final tokenStore = InMemoryTokenStore();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          billRouterProvider.overrideWithValue(router),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.guestOffline,
              userId: ExmaLocalDb.defaultGuestId,
              displayName: 'Khách',
            ),
          ),
        ],
        child: const MediaQuery(
          data: MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.2),
          ),
          child: BillsApp(),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Nhận 100.000 đ'), findsOneWidget);

    for (final key in const [
      Key('guest-home-back'),
      Key('guest-home-search'),
    ]) {
      final size = t.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    expect(
      t.getSize(find.byKey(const Key('guest-home-new-bill'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      t.getSize(find.byKey(const Key('guest-home-debts'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(t.takeException(), isNull);

    // 1) Search button opens /search -> back returns to /guest-home
    await t.tap(find.byKey(const Key('guest-home-search')));
    await t.pumpAndSettle();
    expect(router.state.matchedLocation, '/search');
    await t.pageBack();
    await t.pumpAndSettle();

    // 2) Bottom CTA opens /bills/quick?scope=DIRECT -> back returns to /guest-home
    await t.tap(find.byKey(const Key('guest-home-new-bill')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('quick-entry')), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('guest-home-new-bill')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('quick-entry')), 'Bình mượn 200k');
    await t.pumpAndSettle();
    expect(find.text('Bình trả Khách'), findsOneWidget);
    await t.tap(find.byKey(const Key('quick-save')));
    await t.pumpAndSettle();
    expect(router.state.matchedLocation, startsWith('/bills/'));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Nhận 300.000 đ'), findsOneWidget);

    // 3) Debt summary card opens /debts -> back returns to /guest-home
    await t.tap(find.byKey(const Key('guest-home-debts')));
    await t.pumpAndSettle();
    expect(find.text('Sổ nợ ngoại tuyến'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    // 4) Lazy ListView items below the fold meet 48dp height and no overflow occurs
    for (final key in const [
      Key('guest-home-bills'),
      Key('guest-home-scan-bill'),
    ]) {
      final target = find.byKey(key);
      await t.scrollUntilVisible(
        target,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(t.getSize(target).height, greaterThanOrEqualTo(48));
    }
    expect(t.takeException(), isNull);

    // 5) Peer row appears in scrollable list, >= 48dp, and opens /debts/pair/:userId
    final peerRow = find.byKey(const Key('guest-home-peer-peer_binh'));
    await t.scrollUntilVisible(
      peerRow,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(peerRow, findsOneWidget);
    expect(find.text('+300.000 đ'), findsOneWidget);
    expect(t.getSize(peerRow).height, greaterThanOrEqualTo(48));
    await t.tap(peerRow);
    await t.pumpAndSettle();
    expect(find.text('Bình'), findsOneWidget);
    expect(find.text('Bình đang nợ bạn'), findsOneWidget);
  });
}

class _EmptyNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async =>
      const NotificationListPage(items: [], unreadCount: 0);

  @override
  Future<NotificationItemDto> markRead(String notificationId) =>
      throw UnimplementedError();

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> registerFcmToken({
    required String fcmToken,
    String platform = 'ANDROID',
  }) async {}

  @override
  Future<void> unregisterFcmToken(String fcmToken) async {}
}
