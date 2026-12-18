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

void main() {
  sqfliteFfiInit();

  test('unauthenticated redirects protected routes to /login', () {
    const session = SessionState(mode: AppMode.unauthenticated);
    expect(guardRoute(session, '/bills'), '/login');
    expect(guardRoute(session, '/bills/quick'), '/login');
    expect(guardRoute(session, '/debts/pair/u2'), '/login');
    expect(guardRoute(session, '/groups'), '/login');
    expect(guardRoute(session, '/login'), isNull);
    expect(guardRoute(session, '/guest-home'), isNull);
  });

  test(
      'guestOffline allows bills/cancel/search/stats, redirects /home to /guest-home, and blocks account-only routes',
      () {
    const session = SessionState(
      mode: AppMode.guestOffline,
      userId: 'guest_0001',
    );
    expect(guardRoute(session, '/home'), '/guest-home');
    expect(guardRoute(session, '/guest-home'), isNull);
    expect(guardRoute(session, '/bills'), isNull);
    expect(guardRoute(session, '/bills/new'), isNull);
    expect(guardRoute(session, '/bills/quick'), isNull);
    expect(guardRoute(session, '/bills/123/cancel'), isNull);
    expect(guardRoute(session, '/search'), isNull);
    expect(guardRoute(session, '/stats'), isNull);
    expect(guardRoute(session, '/debts'), isNull);
    expect(guardRoute(session, '/debts/pair/u2'), isNull);
    expect(guardRoute(session, '/groups'), '/guest-require-login');
    expect(guardRoute(session, '/settlements/new'), '/guest-require-login');
    expect(guardRoute(session, '/transfers/t1'), '/guest-require-login');
    expect(guardRoute(session, '/notifications'), '/guest-require-login');
    expect(guardRoute(session, '/bills/123/claims'), '/guest-require-login');
  });

  test('authenticated allows protected routes and redirects /login to /home',
      () {
    const session = SessionState(
      mode: AppMode.authenticated,
      userId: 'user_1',
    );
    expect(guardRoute(session, '/login'), '/home');
    expect(guardRoute(session, '/groups'), isNull);
    expect(guardRoute(session, '/bills/quick'), isNull);
    expect(guardRoute(session, '/debts'), isNull);
    expect(guardRoute(session, '/debts/pair/u2'), isNull);
    expect(guardRoute(session, '/notifications'), isNull);
  });

  testWidgets(
      'billRouterProvider keeps a single GoRouter instance and preserves stack across SessionState updates',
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
    final initialRouter = container.read(billRouterProvider);
    expect(find.text('Đăng nhập ExMa'), findsOneWidget);

    // Authenticate -> refreshes redirect on same GoRouter instance (/login -> /home)
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_1',
        );
    await t.pumpAndSettle();
    expect(container.read(billRouterProvider), same(initialRouter));
    expect(find.text('Chia cùng nhau'), findsOneWidget);

    await t.tap(find.byKey(const Key('nav-bills')));
    await t.pumpAndSettle();
    expect(find.text('Kho hóa đơn'), findsOneWidget);

    // Push detail onto navigation stack, then toggle offline flag -> history preserved!
    await t.tap(find.text('Bữa tối nhà mình'));
    await t.pumpAndSettle();
    expect(find.text('Chi tiết hóa đơn'), findsOneWidget);

    container.read(sessionProvider.notifier).setNetworkOffline(true);
    await t.pumpAndSettle();
    expect(container.read(billRouterProvider), same(initialRouter));
    expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
    expect(initialRouter.canPop(), isTrue);

    // Logout -> redirects to /login on same GoRouter without StateError!
    await container.read(sessionProvider.notifier).logout();
    await t.pumpAndSettle();
    expect(container.read(billRouterProvider), same(initialRouter));
    expect(find.text('Đăng nhập ExMa'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Guest session can cancel confirmed local bill via /bills/:id/cancel and UI-59 continues to /guest-home',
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
    final guestRepo = container.read(guestBillRepositoryProvider);
    final draft = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Cà phê khách',
        purchaseDate: '2026-11-07',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Bạc xỉu',
            unit: 'ly',
            unitPriceVnd: 35000,
            quantity: ExactQuantity.parse('1'),
          ),
        ],
      ),
      idempotencyKey: 'g_create',
    );
    final confirmed = await guestRepo.confirmBill(
      draft.id,
      expectedVersion: 1,
      idempotencyKey: 'g_confirm',
    );
    expect(confirmed.status, BillStatus.confirmed);

    final router = container.read(billRouterProvider);
    router.go('/groups');
    await t.pumpAndSettle();
    expect(find.text('Tính năng này cần tài khoản'), findsOneWidget);
    await t.tap(find.byKey(const Key('guest-continue-trial')));
    await t.pumpAndSettle();
    expect(find.text('Trang chủ của bạn'), findsOneWidget);

    await t.tap(find.byKey(const Key('guest-home-bills')));
    await t.pumpAndSettle();
    expect(find.text('Kho hóa đơn'), findsOneWidget);
    expect(find.text('Cà phê khách'), findsOneWidget);

    await t.tap(find.text('Cà phê khách'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('bill-detail-more-menu')), findsOneWidget);

    await t.tap(find.byKey(const Key('bill-detail-more-menu')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cancel-bill-button')), findsOneWidget);

    await t.tap(find.byKey(const Key('cancel-bill-button')));
    await t.pumpAndSettle();
    expect(find.text('Tác động khi hủy hóa đơn'), findsOneWidget);
    await t.enterText(
      find.byKey(const Key('cancel-reason-field')),
      'Nhập trùng hóa đơn khách',
    );
    await t.tap(find.byKey(const Key('confirm-cancel-bill')));
    await t.pumpAndSettle();

    expect(find.text('Đã hủy'), findsOneWidget);
    expect(find.text('Lý do: Nhập trùng hóa đơn khách'), findsOneWidget);
  });
}
