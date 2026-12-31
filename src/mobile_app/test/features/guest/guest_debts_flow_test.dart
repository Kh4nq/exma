import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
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

  testWidgets(
      'DP15C post-login prompt sheet shows DIRECT notice, retries mid-sync failure, and keeps guest data @ 360x800 1.2x',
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

    final p1 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Ăn sáng cá nhân',
        purchaseDate: '2026-12-16',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Phở bò',
            unit: 'tô',
            unitPriceVnd: 50000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
          ),
        ],
      ),
      idempotencyKey: 'ui_p1',
    );
    await guestRepo.confirmBill(
      p1.id,
      expectedVersion: p1.version,
      idempotencyKey: 'ui_p1c',
    );

    final p2 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Cà phê cá nhân',
        purchaseDate: '2026-12-17',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Bạc xỉu',
            unit: 'ly',
            unitPriceVnd: 35000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
          ),
        ],
      ),
      idempotencyKey: 'ui_p2',
    );
    await guestRepo.confirmBill(
      p2.id,
      expectedVersion: p2.version,
      idempotencyKey: 'ui_p2c',
    );

    final direct = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Lẩu cùng Bình',
        purchaseDate: '2026-12-18',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Lẩu thái',
            unit: 'nồi',
            unitPriceVnd: 200000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId, 'peer_binh'],
          ),
        ],
      ),
      idempotencyKey: 'ui_d1',
    );
    await guestRepo.confirmBill(
      direct.id,
      expectedVersion: direct.version,
      idempotencyKey: 'ui_d1c',
    );

    final remoteRepo = _RecordingRemoteBillRepository()
      ..failConfirmForTitle = p2.title;
    final tokenStore = InMemoryTokenStore();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(_EmptyApiClient()),
          tokenStoreProvider.overrideWithValue(tokenStore),
          exmaLocalDbProvider.overrideWithValue(localDb),
          remoteBillRepositoryProvider.overrideWithValue(remoteRepo),
          notificationRepositoryProvider.overrideWithValue(
            _EmptyNotificationRepository(),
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

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_dp15c_an',
        );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('guest-sync-sheet')), findsOneWidget);
    expect(find.byKey(const Key('guest-sync-direct-notice')), findsOneWidget);
    expect(
      t.getSize(find.byKey(const Key('guest-sync-confirm'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      t.getSize(find.byKey(const Key('guest-sync-decline'))).height,
      greaterThanOrEqualTo(48),
    );
    expect(t.takeException(), isNull);

    // Attempt 1: bill #2 fails confirmBill with NetworkUncertainException.
    final confirmBtn = find.byKey(const Key('guest-sync-confirm'));
    await t.ensureVisible(confirmBtn);
    await t.pumpAndSettle();
    await t.tap(confirmBtn);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-error')), findsOneWidget);
    expect(find.textContaining('Đồng bộ tạm dừng (1 xong, 1 lỗi)'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(t.takeException(), isNull);

    // Attempt 2: network recovers -> retry completes without duplicate creates.
    remoteRepo.failConfirmForTitle = null;
    await t.ensureVisible(confirmBtn);
    await t.pumpAndSettle();
    await t.tap(confirmBtn);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-success')), findsOneWidget);
    expect(find.byKey(const Key('guest-sync-done')), findsOneWidget);
    expect(t.takeException(), isNull);

    final doneBtn = find.byKey(const Key('guest-sync-done'));
    await t.ensureVisible(doneBtn);
    await t.pumpAndSettle();
    await t.tap(doneBtn);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsNothing);

    expect(remoteRepo.createdTitles, [p1.title, p2.title]);
    expect(remoteRepo.createdTitles, hasLength(2));

    // Original guest bills remain untouched.
    final remaining =
        await guestRepo.listBills(const BillFilterQuery(view: 'VAULT'));
    expect(remaining.data, hasLength(3));
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'DP15C decline persists across app restart and prompts separately for another account',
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
    final p1 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Trà sữa cá nhân',
        purchaseDate: '2026-12-19',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Trà sữa',
            unit: 'ly',
            unitPriceVnd: 45000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
          ),
        ],
      ),
      idempotencyKey: 'dec_ui_1',
    );
    await guestRepo.confirmBill(
      p1.id,
      expectedVersion: p1.version,
      idempotencyKey: 'dec_ui_1c',
    );

    final remoteRepo = _RecordingRemoteBillRepository();
    await t.pumpWidget(
      ProviderScope(
        key: const ValueKey('app-session-1'),
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(_EmptyApiClient()),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          remoteBillRepositoryProvider.overrideWithValue(remoteRepo),
          notificationRepositoryProvider.overrideWithValue(
            _EmptyNotificationRepository(),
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

    final container1 =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container1.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_dec_an_1',
        );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('guest-sync-sheet')), findsOneWidget);
    final declineBtn = find.byKey(const Key('guest-sync-decline'));
    await t.ensureVisible(declineBtn);
    await t.pumpAndSettle();
    await t.tap(declineBtn);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsNothing);
    expect(remoteRepo.createdTitles, isEmpty);

    // Simulate app restart by unmounting and mounting a fresh ProviderScope + BillsApp
    // sharing the same SQLite database handle.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();

    await t.pumpWidget(
      ProviderScope(
        key: const ValueKey('app-session-2'),
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(_EmptyApiClient()),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          remoteBillRepositoryProvider.overrideWithValue(remoteRepo),
          notificationRepositoryProvider.overrideWithValue(
            _EmptyNotificationRepository(),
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

    final container2 =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container2.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_dec_an_2',
        );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsNothing);

    // Switching to u_binh triggers the prompt for u_binh.
    await container2.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_dec_binh',
        );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsOneWidget);

    final remaining =
        await guestRepo.listBills(const BillFilterQuery(view: 'VAULT'));
    expect(remaining.data, hasLength(1));
  });

  testWidgets(
      'DP15C switching account while sheet is open swaps to the new account prompt and offline bootstrap waits for reconnect',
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
    final p1 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Bánh mì cá nhân',
        purchaseDate: '2026-12-20',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Bánh mì',
            unit: 'ổ',
            unitPriceVnd: 25000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
          ),
        ],
      ),
      idempotencyKey: 'swap_ui_1',
    );
    await guestRepo.confirmBill(
      p1.id,
      expectedVersion: p1.version,
      idempotencyKey: 'swap_ui_1c',
    );

    final remoteRepo = _RecordingRemoteBillRepository();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          apiClientProvider.overrideWithValue(_EmptyApiClient()),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          remoteBillRepositoryProvider.overrideWithValue(remoteRepo),
          notificationRepositoryProvider.overrideWithValue(
            _EmptyNotificationRepository(),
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

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));

    // 1. Offline-bootstrapped session waits until network reconnects to show prompt.
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_an',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_offline_an',
          isNetworkOffline: true,
        );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsNothing);

    container.read(sessionProvider.notifier).setNetworkOffline(false);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsOneWidget);

    // 2. Switching directly from u_an -> u_binh while u_an's sheet is open swaps cleanly.
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_binh',
          displayName: 'Bình',
          email: 'binh@example.com',
          accessToken: 'jwt_swap_binh',
        );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guest-sync-sheet')), findsOneWidget);
    expect(t.takeException(), isNull);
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

class _EmptyApiClient implements ApiClient {
  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async =>
      ApiResponse(
        data: const {
          'items': [],
          'my_to_receive_vnd': 0,
          'my_to_pay_vnd': 0,
          'counterparty_net': [],
        },
        requestId: 'req_empty',
        serverTime: DateTime.utc(2026, 12, 20),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingRemoteBillRepository extends MockBillRepository
    implements RemoteBillRepository {
  _RecordingRemoteBillRepository() : super(fixtures: const [], ownerId: 'u_an');

  String? failConfirmForTitle;
  final List<String> createdTitles = [];
  final Map<String, String> _titleByBillId = {};

  @override
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  }) async {
    createdTitles.add(input.title);
    final created = await super.createDraft(
      input,
      idempotencyKey: idempotencyKey,
    );
    _titleByBillId[created.id] = input.title;
    return created;
  }

  @override
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    if (failConfirmForTitle != null &&
        _titleByBillId[billId] == failConfirmForTitle) {
      throw NetworkUncertainException(
        idempotencyKey: idempotencyKey,
        endpoint: 'POST /bills/$billId/confirm',
        message: 'Mất kết nối khi xác nhận',
      );
    }
    return super.confirmBill(
      billId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }
}
