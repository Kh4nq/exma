import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/home/application/home_providers.dart';
import 'package:exma_mobile/features/home/domain/counterparty_debt.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/notification_repository.dart';
import 'package:exma_mobile/features/notifications/domain/push_messaging_gateway.dart';
import 'package:exma_mobile/features/notifications/presentation/notifications_screen.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_models.dart';
import 'package:exma_mobile/shared/data_envelope.dart';

void _expectFourShellTabLabels() {
  const expected = [
    (key: Key('nav-home'), label: 'Tổng quan'),
    (key: Key('nav-bills'), label: 'Hóa đơn'),
    (key: Key('nav-debts'), label: 'Sổ nợ'),
    (key: Key('nav-profile'), label: 'Cá nhân'),
  ];
  for (final tab in expected) {
    expect(
      find.descendant(
        of: find.byKey(tab.key),
        matching: find.text(tab.label),
      ),
      findsOneWidget,
    );
  }
}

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
    _expectFourShellTabLabels();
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

    // Quick-add Bolt item opens /bills/quick outside MainShell; full editor replaces quick entry cleanly.
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill-quick')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('quick-entry')), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsNothing);

    await t.tap(find.byKey(const Key('quick-full-editor')));
    await t.pumpAndSettle();
    expect(find.text('Thêm hóa đơn'), findsOneWidget);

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

  testWidgets(
      'HomeScreen (UI-04) always shows debt summary even at 0 đ, removes duplicate buttons, and opens /debts',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
          myPersonalDebtsProvider.overrideWith(
            (ref) async => DataEnvelope(
              data: const DebtsSummaryDto(
                scope: 'PERSONAL',
                myToPayVnd: 0,
                myToReceiveVnd: 0,
              ),
              fetchedAt: DateTime.utc(2026, 12, 16),
            ),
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
          accessToken: 'jwt_home_test',
        );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('home-search')), findsOneWidget);
    expect(find.text('Chia cùng nhau'), findsOneWidget);
    expect(find.byKey(const Key('home-quick-add')), findsNothing);
    expect(find.byKey(const Key('home-add-person')), findsNothing);
    expect(find.byKey(const Key('home-debts-strip')), findsOneWidget);
    expect(find.textContaining('0 đ'), findsWidgets);
    expect(find.byKey(const Key('home-all-groups')), findsOneWidget);
    expect(find.byKey(const Key('home-new-group')), findsOneWidget);
    expect(find.text('Nhóm'), findsOneWidget);
    expect(find.text('Bạn bè và người quen'), findsOneWidget);

    for (final key in const [
      Key('home-debts-strip'),
      Key('home-all-groups'),
      Key('home-new-group'),
    ]) {
      final size = t.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    await t.tap(find.byKey(const Key('home-debts-strip')));
    await t.pumpAndSettle();
    expect(find.text('Công nợ'), findsOneWidget);
    expect(find.byKey(const Key('nav-debts')), findsOneWidget);
  });

  testWidgets(
      'GuestHomeScreen (UI-57) renders fixed labels, search, offline debt card, and login button returns to /login',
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
    expect(find.text('Sổ nợ ngoại tuyến'), findsOneWidget);
    expect(find.text('Kho hóa đơn'), findsOneWidget);
    expect(find.text('Nhập / Quét hóa đơn'), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const Key('guest-home-groups')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(find.text('Nhóm · Đăng nhập để dùng nhóm'), findsOneWidget);
    expect(find.text('Chia hóa đơn trực tiếp'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Quay lại'), findsNothing);
    expect(find.byKey(const Key('guest-home-search')), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsNothing);
    expect(
      t.getSize(find.byKey(const Key('guest-home-search'))).width,
      greaterThanOrEqualTo(48),
    );
    expect(
      t.getSize(find.byKey(const Key('guest-home-search'))).height,
      greaterThanOrEqualTo(48),
    );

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
    _expectFourShellTabLabels();
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nav-add-bill-menu')), findsOneWidget);
    expect(find.byKey(const Key('nav-add-bill-quick')), findsOneWidget);

    // Hardware/system Back dismisses open quick-add popover cleanly without leaving /home.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('nav-add-bill-menu')), findsNothing);
    expect(find.text('Chia cùng nhau'), findsOneWidget);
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

  test(
      'RemoteCounterpartyDebtRepository parses /debts/counterparties and isolates offline SQLite cache per user',
      () async {
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final cache = AccountReadCacheStore(localDb);
    final client = _FakeCounterpartyApiClient();
    client.nextItems = [
      {
        'user_id': 'u2',
        'display_name': 'Bình',
        'net_balance_vnd': 180000,
        'shared_bill_count': 3,
        'open_bill_count': 1,
        'active_transfer_id': null,
      },
      {
        'user_id': 'u3',
        'display_name': 'Chi',
        'net_balance_vnd': -50000,
        'shared_bill_count': 2,
        'open_bill_count': 1,
        'active_transfer_id': 'tr_1',
      },
    ];

    final repoU1 = RemoteCounterpartyDebtRepository(
      client,
      cacheStore: cache,
      userId: 'u1',
    );
    final repoU4 = RemoteCounterpartyDebtRepository(
      client,
      cacheStore: cache,
      userId: 'u4',
    );

    final online = await repoU1.listCounterparties();
    expect(online.isFromStaleCache, isFalse);
    expect(online.data, hasLength(2));
    expect(online.data.first.userId, 'u2');
    expect(online.data.first.netBalanceVnd, 180000);
    expect(online.data.last.netBalanceVnd, -50000);
    expect(online.data.last.activeTransferId, 'tr_1');
    expect(client.calls, equals(['GET /debts/counterparties']));

    client.offline = true;
    final offlineU1 = await repoU1.listCounterparties();
    expect(offlineU1.isFromStaleCache, isTrue);
    expect(offlineU1.data.map((e) => e.userId), equals(['u2', 'u3']));

    await expectLater(
      repoU4.listCounterparties(),
      throwsA(isA<ApiError>()),
    );
  });

  testWidgets(
      'HomeScreen counterparties show +/- balances @ 360x800 1.2x without overflow and open /debts/pair/:userId',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final flutterErrors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = flutterErrors.add;
    addTearDown(() => FlutterError.onError = previousOnError);

    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
          debtCounterpartiesProvider.overrideWith(
            (ref) async => DataEnvelope(
              data: const [
                CounterpartyDebtDto(
                  userId: 'u2',
                  displayName: 'Bình Nguyễn Văn',
                  netBalanceVnd: 180000,
                  sharedBillCount: 3,
                  openBillCount: 1,
                ),
                CounterpartyDebtDto(
                  userId: 'u3',
                  displayName: 'Chi Trần',
                  netBalanceVnd: -50000,
                  sharedBillCount: 2,
                  openBillCount: 1,
                ),
                CounterpartyDebtDto(
                  userId: 'u4',
                  displayName: 'Mai',
                  netBalanceVnd: 0,
                  sharedBillCount: 1,
                  openBillCount: 0,
                ),
              ],
              fetchedAt: DateTime.utc(2026, 12, 16),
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

    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_home_counterparties_360',
        );
    await t.pumpAndSettle();

    expect(find.text('+180.000 đ'), findsOneWidget);
    expect(find.text('-50.000 đ'), findsOneWidget);
    expect(find.text('Họ nợ bạn · 3 hóa đơn chung'), findsOneWidget);
    expect(find.text('Bạn nợ họ · 2 hóa đơn chung'), findsOneWidget);
    expect(find.text('Đã cân bằng · 1 hóa đơn chung'), findsOneWidget);
    expect(t.takeException(), isNull);
    expect(flutterErrors, isEmpty);

    final binhRow = find.byKey(const Key('home-person-u2'));
    await t.scrollUntilVisible(
      binhRow,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(t.getSize(binhRow).height, greaterThanOrEqualTo(48));

    await t.tap(binhRow);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pair-debt-placeholder')), findsOneWidget);
    expect(find.textContaining('Bình Nguyễn Văn'), findsOneWidget);
  });
}

class _FakeCounterpartyApiClient implements ApiClient {
  final List<String> calls = [];
  List<Map<String, dynamic>> nextItems = const [];
  bool offline = false;

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    calls.add('GET $path');
    if (offline) {
      throw const ApiError(code: 'NETWORK_ERROR', message: 'Mất kết nối.');
    }
    return ApiResponse(
      data: {'items': nextItems},
      requestId: 'req_cp_test',
      serverTime: DateTime.utc(2026, 12, 16, 2, 0),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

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

class _FakePushGateway implements PushMessagingGateway {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<String?> getToken() async => 'fcm_cold_start_token';

  @override
  Future<PushPayload?> getInitialMessage() async => null;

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
