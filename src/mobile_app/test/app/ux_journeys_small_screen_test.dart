import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/main.dart';

Future<void> _tapVisible(WidgetTester t, Finder finder) async {
  expect(finder, findsWidgets);
  final target = finder.first;
  final scrollable = find.ancestor(
    of: target,
    matching: find.byType(Scrollable),
  );
  if (scrollable.evaluate().isNotEmpty) {
    await Scrollable.ensureVisible(
      t.element(target),
      alignment: 0.3,
    );
    await t.pumpAndSettle();
  }
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Journey A: Authenticated reachability & back-stack safety (/bills -> /groups -> create group -> back -> /debts -> /stats -> /profile -> filter tile -> back without corrupting counts)',
    (t) async {
      t.view.physicalSize = const Size(420, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      const authSession = SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An',
        email: 'an@example.com',
      );
      final billRepo = MockBillRepository();
      final router = createBillRouter(
        initialLocation: '/bills',
        session: authSession,
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            ...buildDemoMockOverrides(repository: billRepo),
            billSessionProvider.overrideWithValue(authSession),
            billRouterProvider.overrideWithValue(router),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // 1) /bills -> /home -> /groups -> create group -> pushReplacement keeps stack -> back -> /groups -> back -> /home
      expect(router.state.matchedLocation, '/bills');
      await _tapVisible(t, find.byKey(const Key('nav-home')));
      expect(router.state.matchedLocation, '/home');
      await _tapVisible(t, find.byKey(const Key('home-all-groups')));
      expect(router.state.matchedLocation, '/groups');

      await _tapVisible(t, find.byKey(const Key('open-create-group')));
      expect(router.state.matchedLocation, '/groups/new');
      await t.enterText(
        find.byKey(const Key('group-name-field')),
        'Nhóm Du Lịch Đà Lạt',
      );
      await _tapVisible(t, find.byKey(const Key('submit-create-group')));

      expect(router.state.matchedLocation, startsWith('/groups/0193'));
      expect(find.text('Thành viên Nhóm Du Lịch Đà Lạt'), findsOneWidget);
      expect(router.canPop(), isTrue);

      await t.pageBack();
      await t.pumpAndSettle();
      expect(router.state.matchedLocation, '/groups');
      expect(find.text('Nhóm Du Lịch Đà Lạt'), findsOneWidget);

      await t.pageBack();
      await t.pumpAndSettle();
      expect(router.state.matchedLocation, '/home');

      // Newly created group is live in billGroupsProvider (no static override)
      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final liveGroups = container.read(billGroupsProvider);
      expect(
        liveGroups.map((g) => g.name),
        containsAll(['Nhà chung', 'Nhóm Du Lịch Đà Lạt']),
      );

      // 2) /home -> /debts tab -> check balance
      await _tapVisible(t, find.byKey(const Key('nav-debts')));
      expect(router.state.matchedLocation, '/debts');
      expect(find.text('270.000 đ'), findsWidgets);

      // 3) /debts -> /profile tab -> /stats -> back -> /profile
      await _tapVisible(t, find.byKey(const Key('nav-profile')));
      expect(router.state.matchedLocation, '/profile');
      await _tapVisible(t, find.byKey(const Key('profile-monthly-spend-card')));
      expect(router.state.matchedLocation, '/stats');
      expect(find.byKey(const Key('stats-total-spent-card')), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(router.state.matchedLocation, '/profile');

      // 4) /profile -> filter tile (PAID) -> /bills tab -> return to /profile without corrupting UNPAID count!
      final unpaidCard = find.byKey(const Key('profile-payment-count-UNPAID'));
      expect(
        find.descendant(of: unpaidCard, matching: find.text('1')),
        findsOneWidget,
      );

      await _tapVisible(t, find.byKey(const Key('profile-payment-count-PAID')));
      expect(router.state.matchedLocation, '/bills');
      expect(container.read(billFilterProvider).paymentStatus, 'PAID');

      await _tapVisible(t, find.byKey(const Key('nav-profile')));
      expect(router.state.matchedLocation, '/profile');

      // Even though billFilterProvider is still 'PAID', ProfileScreen reads unfiltered bills so UNPAID stays 1!
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-payment-count-UNPAID')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(find.text('270.000 đ'), findsOneWidget);
    },
  );

  testWidgets(
    'Journey B: Guest offline reachability (/guest-home -> /stats -> back -> /search -> back -> /login -> back)',
    (t) async {
      t.view.physicalSize = const Size(420, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      const guestSession = SessionState(
        mode: AppMode.guestOffline,
        userId: 'guest_0001',
        displayName: 'Khách',
      );
      final guestCoffee = BillDetail.fromJson({
        ...BillFixtures.coffee.toJson(),
        'id': 'guest_bill_coffee_01',
        'owner_id': 'guest_0001',
        'payer_id': 'guest_0001',
        'items': [
          {
            ...BillFixtures.coffee.items.single.toJson(),
            'allocations': [
              {
                'beneficiary_id': 'guest_0001',
                'display_name': 'Khách',
                'share_amount_vnd': 60000,
              },
            ],
          },
        ],
        'participant_summaries': [
          {
            'user_id': 'guest_0001',
            'display_name': 'Khách',
            'consumed_vnd': 60000,
            'paid_advance_vnd': 60000,
            'net_obligation_vnd': 0,
          },
        ],
      });
      final guestRepo = MockBillRepository(
        ownerId: 'guest_0001',
        fixtures: [guestCoffee],
      );
      final router = createBillRouter(
        initialLocation: '/guest-home',
        session: guestSession,
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(guestRepo),
            billSessionProvider.overrideWithValue(guestSession),
            tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
            billRouterProvider.overrideWithValue(router),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      expect(router.state.matchedLocation, '/guest-home');

      // 1) /guest-home -> /stats -> back -> /guest-home
      await _tapVisible(t, find.byKey(const Key('guest-home-stats')));
      expect(router.state.matchedLocation, '/stats');
      expect(find.byKey(const Key('stats-total-spent-card')), findsOneWidget);
      expect(find.text('60.000 đ'), findsWidgets);

      await t.pageBack();
      await t.pumpAndSettle();
      expect(router.state.matchedLocation, '/guest-home');

      // 2) /guest-home -> /bills (Guest BillVaultScreen) -> account-only bell/profile hidden
      await _tapVisible(t, find.byKey(const Key('guest-home-bills')));
      expect(router.state.matchedLocation, '/bills');
      expect(find.byKey(const Key('vault-notifications-action')), findsNothing);
      expect(find.byKey(const Key('vault-profile-action')), findsNothing);

      // 3) /bills -> /search -> back -> /bills
      await _tapVisible(t, find.byKey(const Key('vault-search-action')));
      expect(router.state.matchedLocation, '/search');
      expect(find.text('Cà phê'), findsWidgets);

      await t.pageBack();
      await t.pumpAndSettle();
      expect(router.state.matchedLocation, '/bills');

      // 4) /bills -> back -> /guest-home -> Đăng nhập (/login) -> /login
      await t.pageBack();
      await t.pumpAndSettle();
      expect(router.state.matchedLocation, '/guest-home');
      await _tapVisible(t, find.byKey(const Key('guest-home-back')));
      expect(router.state.matchedLocation, '/login');
      expect(find.text('Đăng nhập ExMa'), findsOneWidget);
    },
  );

  testWidgets(
    'Journey D: Demo E2E cross-feature sync (approve claims & close collection on H02 -> confirm H02 without 409; cancel H01 -> /debts drops to 0 đ; settle updates bill status)',
    (t) async {
      t.view.physicalSize = const Size(480, 1050);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      // --- Part 1: Approve claims & close collection on H02 -> confirm H02 without 409 ---
      final sessionState = StateProvider<SessionState>(
        (_) => const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An',
        ),
      );
      final demoBillRepo1 = MockBillRepository();
      final router1 = createBillRouter(
        initialLocation: '/bills/${BillFixtures.h02.id}/edit',
      );
      addTearDown(router1.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: const ValueKey('journey-d-part1'),
          overrides: [
            ...buildDemoMockOverrides(repository: demoBillRepo1),
            billSessionProvider.overrideWith((ref) => ref.watch(sessionState)),
            billRouterProvider.overrideWithValue(router1),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // Step 0 -> Step 1 -> Step 2 on H02 editor: open-claims guard blocks premature confirm
      await _tapVisible(t, find.byKey(const Key('next-step')));
      await _tapVisible(t, find.byKey(const Key('next-step')));
      expect(find.byKey(const Key('editor-open-claims-warning')), findsOneWidget);

      // Open /bills/:id/claims directly from Step 2 warning shortcut
      await _tapVisible(t, find.byKey(const Key('step2-open-claims')));
      expect(router1.state.matchedLocation, '/bills/${BillFixtures.h02.id}/claims');

      // Owner An opens claim collection
      await _tapVisible(t, find.byKey(const Key('open-claim-request-cta')));
      final container1 = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final groupRepo1 = container1.read(groupRepositoryProvider);
      final openedCr = (await groupRepo1.getBillClaims(BillFixtures.h02.id))!;

      // Switch to Bình & Chi submitting claims via singleton GroupRepository
      container1.read(sessionState.notifier).state = const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.binh,
        displayName: 'Bình',
      );
      await t.pump();
      await groupRepo1.submitClaimByRequestId(
        openedCr.id,
        expectedContentVersion: 1,
        selectedItemIds: [
          BillFixtures.h02.items[0].id, // Pizza (shared)
          BillFixtures.h02.items[1].id, // Mì (Bình)
        ],
        idempotencyKey: 'idem_journey_d_binh',
      );

      container1.read(sessionState.notifier).state = const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );
      await t.pump();
      await groupRepo1.submitClaimByRequestId(
        openedCr.id,
        expectedContentVersion: 1,
        selectedItemIds: [
          BillFixtures.h02.items[0].id, // Pizza (shared)
          BillFixtures.h02.items[2].id, // Nước (An + Chi)
        ],
        idempotencyKey: 'idem_journey_d_chi',
      );

      // Switch back to Owner An -> approve both proposals -> 1-tap close & return to single editor
      container1.read(sessionState.notifier).state = const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An',
      );
      container1.invalidate(billClaimsContextProvider(BillFixtures.h02.id));
      await t.pumpAndSettle();

      final latestCr = (await groupRepo1.getBillClaims(BillFixtures.h02.id))!;
      final binhSub =
          latestCr.submissions.firstWhere((s) => s.memberId == BillFixtures.binh);
      final chiSub =
          latestCr.submissions.firstWhere((s) => s.memberId == BillFixtures.chi);

      await _tapVisible(t, find.byKey(Key('claim-member-row-${BillFixtures.binh}')));
      await _tapVisible(t, find.byKey(Key('approve-proposal-${binhSub.id}')));
      await _tapVisible(t, find.byKey(Key('claim-member-row-${BillFixtures.chi}')));
      await _tapVisible(t, find.byKey(Key('approve-proposal-${chiSub.id}')));

      expect(find.byKey(const Key('close-and-go-edit-bill')), findsOneWidget);
      await _tapVisible(t, find.byKey(const Key('close-and-go-edit-bill')));

      // Returned cleanly to the single mounted BillEditorScreen (no duplicate stack!)
      expect(router1.state.matchedLocation, '/bills/${BillFixtures.h02.id}/edit');
      expect(router1.routerDelegate.currentConfiguration.matches.length, 1);

      // Advance Step 0 -> Step 1 -> Step 2 -> Confirm H02 WITHOUT 409!
      await _tapVisible(t, find.byKey(const Key('next-step')));
      await _tapVisible(t, find.byKey(const Key('next-step')));
      expect(find.byKey(const Key('editor-open-claims-warning')), findsNothing);
      await _tapVisible(t, find.byKey(const Key('next-step')));

      expect(router1.state.matchedLocation, '/bills/${BillFixtures.h02.id}');
      expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
      final confirmedH02 =
          (await demoBillRepo1.getBillDetail(BillFixtures.h02.id)).data;
      expect(confirmedH02.status, BillStatus.confirmed);

      // Open /debts -> H01 (270k) + H02 (270k) = 540.000 đ synchronized!
      router1.go('/debts');
      await t.pumpAndSettle();
      expect(find.text('540.000 đ'), findsWidgets);

      // --- Part 2: Cancel H01 BEFORE visiting /debts -> /debts drops to 0 đ ---
      final demoBillRepo2 = MockBillRepository();
      final router2 = createBillRouter(initialLocation: '/bills');
      addTearDown(router2.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: const ValueKey('journey-d-part2'),
          overrides: [
            ...buildDemoMockOverrides(repository: demoBillRepo2),
            billRouterProvider.overrideWithValue(router2),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      router2.push('/bills/${BillFixtures.h01.id}');
      await t.pumpAndSettle();
      await _tapVisible(t, find.byKey(const Key('bill-detail-more-menu')));
      await _tapVisible(t, find.byKey(const Key('cancel-bill-button')));
      expect(router2.state.matchedLocation, '/bills/${BillFixtures.h01.id}/cancel');

      await t.enterText(
        find.byKey(const Key('cancel-reason-field')),
        'Nhập nhầm hóa đơn bữa tối',
      );
      await _tapVisible(t, find.byKey(const Key('confirm-cancel-bill')));
      expect(router2.state.matchedLocation, '/bills/${BillFixtures.h01.id}');
      expect(find.text('Đã hủy'), findsWidgets);

      // Navigate to /debts -> both Cần nhận and Cần trả are 0 đ!
      router2.go('/debts');
      await t.pumpAndSettle();
      final container2 = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final debtsAfterCancel =
          (await container2.read(myPersonalDebtsProvider.future)).data;
      expect(debtsAfterCancel.myToReceiveVnd, 0);
      expect(debtsAfterCancel.myToPayVnd, 0);
      expect(debtsAfterCancel.openSources, isEmpty);
      expect(find.text('270.000 đ'), findsNothing);
      expect(find.text('0 đ'), findsWidgets);

      // --- Part 3: Issuing & confirming settlement syncs PAID back onto MockBillRepository ---
      final demoBillRepo3 = MockBillRepository();
      final session3 = StateProvider<SessionState>(
        (_) => const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.chi,
          displayName: 'Chi',
        ),
      );
      final router3 = createBillRouter(initialLocation: '/debts');
      addTearDown(router3.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: const ValueKey('journey-d-part3'),
          overrides: [
            ...buildDemoMockOverrides(repository: demoBillRepo3),
            billSessionProvider.overrideWith((ref) => ref.watch(session3)),
            billRouterProvider.overrideWithValue(router3),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      final container3 = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final settleRepo3 = container3.read(settlementRepositoryProvider);
      final issuedBatch = await settleRepo3.issueSettlement(
        scope: 'GROUP',
        groupId: BillFixtures.groupId,
        idempotencyKey: 'idem_journey_d_issue',
      );
      expect(
        demoBillRepo3.peekBill(BillFixtures.h01.id)?.activeSettlementBatchId,
        issuedBatch.id,
      );
      expect(
        demoBillRepo3.peekBill(BillFixtures.h01.id)?.paymentStatus,
        BillPaymentStatus.inProgress,
      );

      for (final tr in issuedBatch.transfers) {
        container3.read(session3.notifier).state = SessionState(
          mode: AppMode.authenticated,
          userId: tr.fromUserId,
          displayName: tr.fromDisplayName,
        );
        await t.pump();
        await settleRepo3.reportPaid(
          tr.id,
          expectedVersion: 1,
          idempotencyKey: 'idem_rep_${tr.id}',
        );
        container3.read(session3.notifier).state = const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An',
        );
        await t.pump();
        await settleRepo3.confirmReceived(
          tr.id,
          expectedVersion: 2,
          idempotencyKey: 'idem_conf_${tr.id}',
        );
      }

      expect(
        demoBillRepo3.peekBill(BillFixtures.h01.id)?.paymentStatus,
        BillPaymentStatus.paid,
      );
      router3.go('/profile');
      await t.pumpAndSettle();
      // Both coffee (NOT_APPLICABLE) and H01 (PAID) are now settled -> PAID = 2, UNPAID = 0
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-payment-count-PAID')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-payment-count-UNPAID')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Small-phone 360x800 with TextScaler.linear(1.2): zero RenderFlex overflow across BillVault, GroupsList, Debts, Profile, ItemSearch (+ filter sheet), PriceHistory, and MonthlyStats',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final flutterErrors = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        flutterErrors.add(details);
      };
      addTearDown(() {
        FlutterError.onError = previousOnError;
      });

      const authSession = SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'Nguyễn Lê Minh Quân',
        email: 'nguyenleminhquan@example.com',
      );
      final billRepo = MockBillRepository();
      final router = createBillRouter(
        initialLocation: '/bills',
        session: authSession,
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            ...buildDemoMockOverrides(repository: billRepo),
            billSessionProvider.overrideWithValue(authSession),
            billRouterProvider.overrideWithValue(router),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.2),
            ),
            child: const BillsApp(),
          ),
        ),
      );
      await t.pumpAndSettle();

      void assertCleanLayout(String screenName) {
        final dynamic err = t.takeException();
        expect(err, isNull, reason: 'Unexpected exception on $screenName: $err');
        expect(
          flutterErrors,
          isEmpty,
          reason:
              'FlutterError/overflow on $screenName: ${flutterErrors.map((e) => e.exceptionAsString()).join("; ")}',
        );
      }

      // 1) BillVaultScreen (/bills)
      expect(find.text('Kho hóa đơn'), findsOneWidget);
      assertCleanLayout('BillVaultScreen');

      // 2) GroupsListScreen (/groups)
      router.go('/groups');
      await t.pumpAndSettle();
      expect(find.text('Nhà chung'), findsOneWidget);
      assertCleanLayout('GroupsListScreen');

      // 3) DebtsScreen (/debts)
      router.go('/debts');
      await t.pumpAndSettle();
      expect(find.text('Công nợ'), findsOneWidget);
      assertCleanLayout('DebtsScreen');

      // 4) ProfileScreen (/profile) -> QR button & bottom logout >= 48dp, zero overflow
      router.go('/profile');
      await t.pumpAndSettle();
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      expect(
        t.getSize(find.byKey(const Key('profile-open-payment-info'))).height,
        greaterThanOrEqualTo(48),
      );
      assertCleanLayout('ProfileScreen');
      await t.scrollUntilVisible(
        find.byKey(const Key('profile-logout')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(
        t.getSize(find.byKey(const Key('profile-logout'))).height,
        greaterThanOrEqualTo(48),
      );

      // 5) ItemSearchScreen (/search) + Filter Sheet
      router.go('/search');
      await t.pumpAndSettle();
      assertCleanLayout('ItemSearchScreen');

      await _tapVisible(t, find.byKey(const Key('open-search-filter')));
      assertCleanLayout('ItemSearchScreen FilterSheet');
      final fromDateRect =
          t.getRect(find.byKey(const Key('search-filter-from-date')));
      final toDateRect =
          t.getRect(find.byKey(const Key('search-filter-to-date')));
      expect(fromDateRect.top, lessThan(toDateRect.top));
      expect(fromDateRect.width, greaterThan(260));
      expect(toDateRect.width, greaterThan(260));
      await _tapVisible(t, find.byKey(const Key('apply-search-filter')));
      assertCleanLayout('ItemSearchScreen after FilterSheet');

      // 6) PriceHistoryScreen (/search/history)
      router.go('/search/history?name=pizza&display=Pizza');
      await t.pumpAndSettle();
      expect(find.text('Thấp nhất'), findsOneWidget);
      expect(find.text('Cao nhất'), findsOneWidget);
      assertCleanLayout('PriceHistoryScreen');

      // 7) MonthlyStatsScreen (/stats)
      router.go('/stats?month=2026-11');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('stats-total-spent-card')), findsOneWidget);
      assertCleanLayout('MonthlyStatsScreen');
    },
  );
}
