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
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/notification_repository.dart';
import 'package:exma_mobile/features/notifications/domain/push_messaging_gateway.dart';
import 'package:exma_mobile/features/notifications/presentation/notifications_screen.dart';

void main() {
  sqfliteFfiInit();

  testWidgets(
      'MainShell renders 4 tabs with unread badge and switches tabs in authenticated mode',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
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
          accessToken: 'jwt_shell_test',
        );
    container.read(notificationControllerProvider.notifier).state =
        NotificationsState(
      items: [
        NotificationItemDto.fromJson({
          'id': 'n_1',
          'event_type': 'BILL_CONFIRMED',
          'resource_type': 'BILL',
          'resource_id': 'b1',
          'title': 'Thông báo 1',
          'body': 'Nội dung 1',
          'is_read': false,
          'created_at': '2026-11-27T12:00:00Z',
        }),
        NotificationItemDto.fromJson({
          'id': 'n_2',
          'event_type': 'BILL_CONFIRMED',
          'resource_type': 'BILL',
          'resource_id': 'b2',
          'title': 'Thông báo 2',
          'body': 'Nội dung 2',
          'is_read': false,
          'created_at': '2026-11-27T12:05:00Z',
        }),
      ],
    );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('nav-home')), findsOneWidget);
    expect(find.byKey(const Key('nav-bills')), findsOneWidget);
    expect(find.byKey(const Key('nav-debts')), findsOneWidget);
    expect(find.byKey(const Key('nav-profile')), findsOneWidget);
    expect(find.byKey(const Key('nav-notifications')), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-home')),
        matching: find.text('Tổng quan'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-bills')),
        matching: find.text('Hóa đơn'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-debts')),
        matching: find.text('Sổ nợ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-profile')),
        matching: find.text('Cá nhân'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-notifications')),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );

    for (final key in const [
      Key('nav-home'),
      Key('nav-bills'),
      Key('nav-debts'),
      Key('nav-profile'),
      Key('nav-notifications'),
      Key('nav-add-bill'),
    ]) {
      final size = t.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    await t.tap(find.byKey(const Key('nav-bills')));
    await t.pumpAndSettle();
    expect(find.text('Kho hóa đơn'), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-profile')));
    await t.pumpAndSettle();
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-home')));
    await t.pumpAndSettle();
    expect(find.text('Chia cùng nhau'), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-debts')));
    await t.pumpAndSettle();
    expect(find.text('Công nợ'), findsOneWidget);
    // /debts lives inside MainShell so all 4 bottom tabs stay visible.
    expect(find.byKey(const Key('nav-debts')), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-home')));
    await t.pumpAndSettle();
    expect(find.text('Chia cùng nhau'), findsOneWidget);

    // Bell icon pushes /notifications outside MainShell, then back returns to /home.
    await t.tap(find.byKey(const Key('nav-notifications')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('notif-search')), findsOneWidget);
    expect(find.byKey(const Key('nav-debts')), findsNothing);

    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Chia cùng nhau'), findsOneWidget);

    // Quick-add Bolt item opens /bills/quick outside MainShell, then back returns to /home.
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill-quick')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('quick-split-placeholder')), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsNothing);

    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Chia cùng nhau'), findsOneWidget);
  });

  testWidgets('MainShell hides 4-tab bar in guestOffline mode', (t) async {
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final tokenStore = InMemoryTokenStore();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    container.read(sessionProvider.notifier).enterGuestMode();
    container.read(billRouterProvider).go('/bills');
    await t.pumpAndSettle();

    expect(find.text('Kho hóa đơn'), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsNothing);
    expect(find.byKey(const Key('nav-bills')), findsNothing);
    expect(find.byKey(const Key('nav-debts')), findsNothing);
    expect(find.byKey(const Key('nav-notifications')), findsNothing);
    expect(find.byKey(const Key('nav-profile')), findsNothing);
    expect(find.byKey(const Key('nav-add-bill')), findsNothing);
  });

  testWidgets('HomeScreen (UI-04) renders search bar, banner, groups, and friends',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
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
          accessToken: 'jwt_home_test',
        );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('home-search')), findsOneWidget);
    expect(find.text('Chia cùng nhau'), findsOneWidget);
    expect(find.byKey(const Key('home-quick-add')), findsOneWidget);
    expect(find.byKey(const Key('home-all-groups')), findsOneWidget);
    expect(find.byKey(const Key('home-new-group')), findsOneWidget);
    expect(find.byKey(const Key('home-add-person')), findsOneWidget);
    expect(find.text('Nhóm'), findsOneWidget);
    expect(find.text('Bạn bè và người quen'), findsOneWidget);
  });

  testWidgets(
      'GuestHomeScreen (UI-57) renders offline cards and back button returns to /login',
      (t) async {
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final tokenStore = InMemoryTokenStore();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    container.read(sessionProvider.notifier).enterGuestMode();
    container.read(billRouterProvider).go('/guest-home');
    await t.pumpAndSettle();

    expect(find.text('Trang chủ của bạn'), findsOneWidget);
    expect(find.text('CHI TIÊU THÁNG'), findsOneWidget);
    expect(find.text('Nhóm · Đăng nhập để dùng nhóm'), findsOneWidget);
    expect(find.text('Nhập hoặc quét hóa đơn'), findsOneWidget);
    expect(find.text('Chia hóa đơn trực tiếp'), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsNothing);

    await t.tap(find.byKey(const Key('guest-home-back')));
    await t.pumpAndSettle();

    expect(find.text('Đăng nhập ExMa'), findsOneWidget);
    expect(container.read(sessionProvider).mode, AppMode.unauthenticated);
  });

  testWidgets(
      'HomeScreen (UI-04) renders populated groups and friends excluding self',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
          billGroupsProvider.overrideWithValue([
            const BillGroup(
              'g1',
              'Nhà chung',
              [
                BillParticipant(BillFixtures.an, 'An'),
                BillParticipant(BillFixtures.binh, 'Bình'),
              ],
            ),
          ]),
          billParticipantsProvider.overrideWithValue([
            const BillParticipant(BillFixtures.an, 'An'),
            const BillParticipant(BillFixtures.binh, 'Bình'),
          ]),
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
          accessToken: 'jwt_home_populated',
        );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('home-group-g1')), findsOneWidget);
    expect(find.text('Nhà chung'), findsOneWidget);
    expect(find.byKey(const Key('home-person-${BillFixtures.binh}')),
        findsOneWidget);
    expect(find.text('Bình'), findsOneWidget);
    expect(
        find.byKey(const Key('home-person-${BillFixtures.an}')), findsNothing);
  });

  testWidgets(
      'NotificationsScreen (UI-40) shows search action and groups unread vs read sections',
      (t) async {
    final fakeRepo = _FakeNotificationRepository([
      NotificationItemDto.fromJson({
        'id': 'n_unread',
        'event_type': 'TRANSFER_REPORTED',
        'resource_type': 'TRANSFER',
        'resource_id': 'tr_1',
        'title': 'Bình báo đã chuyển',
        'body': '180.000 đ',
        'is_read': false,
        'created_at': '2026-11-27T12:00:00Z',
      }),
      NotificationItemDto.fromJson({
        'id': 'n_read',
        'event_type': 'BILL_CONFIRMED',
        'resource_type': 'BILL',
        'resource_id': 'b_1',
        'title': 'Hóa đơn đã chốt',
        'body': 'Bữa tối nhà mình',
        'is_read': true,
        'created_at': '2026-11-27T11:00:00Z',
      }),
    ]);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('notif-search')), findsOneWidget);
    expect(find.text('CẦN XỬ LÝ'), findsOneWidget);
    expect(find.text('CẬP NHẬT'), findsOneWidget);
    expect(find.text('Bình báo đã chuyển'), findsOneWidget);
    expect(find.text('Hóa đơn đã chốt'), findsOneWidget);
  });

  testWidgets(
      'MainShell prefetches notifications and syncs FCM once on authenticated cold-start to /home',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();
    final fakeNotifRepo = _FakeNotificationRepository([
      NotificationItemDto.fromJson({
        'id': 'n_bg_1',
        'event_type': 'BILL_CONFIRMED',
        'resource_type': 'BILL',
        'resource_id': 'b_1',
        'title': 'Thông báo nền',
        'body': 'Chưa đọc',
        'is_read': false,
        'created_at': '2026-11-27T12:00:00Z',
      }),
    ]);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
          notificationRepositoryProvider.overrideWithValue(fakeNotifRepo),
          pushMessagingGatewayProvider.overrideWithValue(_FakePushGateway()),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
              email: 'an@example.com',
            ),
          ),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('Chia cùng nhau'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(fakeNotifRepo.registeredTokens, ['fcm_cold_start_token']);
  });

  testWidgets(
      'BillVaultScreen hides duplicate bottom create button when authenticated inside MainShell',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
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
          accessToken: 'jwt_vault_dedup',
        );
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('nav-bills')));
    await t.pumpAndSettle();

    expect(find.text('Kho hóa đơn'), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill')), findsOneWidget);
    expect(find.text('Tạo hóa đơn'), findsNothing);
  });

  testWidgets(
      'MainShell + button toggles quick-add popover (close state) with OCR and manual entry',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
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
          accessToken: 'jwt_quick_add_popover',
        );
    await t.pumpAndSettle();

    // Popover initially closed
    expect(find.byKey(const Key('nav-add-bill-menu')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-add-bill')),
        matching: find.byIcon(Icons.add_rounded),
      ),
      findsOneWidget,
    );

    // Tap + opens 3-way popover & turns FAB into X
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nav-add-bill-menu')), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill-quick')), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill-ocr')), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill-manual')), findsOneWidget);
    expect(find.text('Ghi nợ nhanh'), findsOneWidget);
    expect(find.text('Quét hóa đơn'), findsOneWidget);
    expect(find.text('Nhập chi tiết'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-add-bill')),
        matching: find.byIcon(Icons.close_rounded),
      ),
      findsOneWidget,
    );

    // Tap backdrop dismisses menu cleanly
    await t.tap(find.byKey(const Key('nav-add-bill-backdrop')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nav-add-bill-menu')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-add-bill')),
        matching: find.byIcon(Icons.add_rounded),
      ),
      findsOneWidget,
    );

    // Open menu -> manual entry navigates to BillEditorScreen
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill-manual')));
    await t.pumpAndSettle();
    expect(find.text('Thêm hóa đơn'), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill-menu')), findsNothing);

    // Return to /home -> open menu -> OCR entry launches OcrScanScreen & cancel does not loop
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill-ocr')));
    await t.pumpAndSettle();
    expect(find.text('Quét hóa đơn'), findsOneWidget);

    await t.tap(find.text('Hủy OCR'));
    await t.pumpAndSettle();
    expect(find.text('Thêm hóa đơn'), findsOneWidget);
  });

  testWidgets(
      'HomeScreen renders ExmaGhostMascot and quick-add popover fits 360x800 @ 1.2x text scale cleanly',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
        ],
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
          child: const BillsApp(),
        ),
      ),
    );
    await t.pumpAndSettle();

    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_home_mascot_360',
        );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('home-mascot')), findsOneWidget);
    expect(find.byKey(const Key('nav-notifications')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-home')),
        matching: find.text('Tổng quan'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-bills')),
        matching: find.text('Hóa đơn'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-debts')),
        matching: find.text('Sổ nợ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-profile')),
        matching: find.text('Cá nhân'),
      ),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nav-add-bill-menu')), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill-quick')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Router registers /debts/pair/:userId and handles /bills -> push(/debts) -> back safely inside ShellRoute',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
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
          accessToken: 'jwt_pair_route_test',
        );
    await t.pumpAndSettle();

    final router = container.read(billRouterProvider);
    router.go('/bills');
    await t.pumpAndSettle();
    router.push('/debts');
    await t.pumpAndSettle();
    expect(find.text('Công nợ'), findsOneWidget);
    expect(find.byKey(const Key('nav-debts')), findsOneWidget);

    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Kho hóa đơn'), findsOneWidget);

    router.push('/debts/pair/u2?name=B%C3%ACnh');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pair-debt-placeholder')), findsOneWidget);
    expect(find.textContaining('Bình'), findsOneWidget);
  });
}

class _FakePushGateway implements PushMessagingGateway {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<String?> getToken() async => 'fcm_cold_start_token';

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<PushPayload> get onForegroundMessage => const Stream.empty();

  @override
  Stream<PushPayload> get onNotificationOpened => const Stream.empty();
}

class _FakeNotificationRepository implements NotificationRepository {
  final List<NotificationItemDto> _items;
  final List<String> registeredTokens = [];
  _FakeNotificationRepository(this._items);

  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final filtered =
        unreadOnly ? _items.where((i) => !i.isRead).toList() : _items;
    return NotificationListPage(
      items: filtered,
      unreadCount: _items.where((i) => !i.isRead).length,
    );
  }

  @override
  Future<NotificationItemDto> markRead(String notificationId) async =>
      _items.firstWhere((i) => i.id == notificationId).copyWith(isRead: true);

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> registerFcmToken({
    required String fcmToken,
    String platform = 'ANDROID',
  }) async {
    registeredTokens.add(fcmToken);
  }

  @override
  Future<void> unregisterFcmToken(String fcmToken) async {}
}
