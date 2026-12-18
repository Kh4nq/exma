import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/bill_widgets.dart';

Future<void> _tap(WidgetTester t, Finder f) async {
  await Scrollable.ensureVisible(
    t.element(f),
    alignment: 0.3,
  );
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test(
    'resolveLogicalParentRoute maps every deep-linked / go() screen to its safe parent',
    () {
      expect(resolveLogicalParentRoute('/bills', isGuest: false), isNull);
      expect(resolveLogicalParentRoute('/bills', isGuest: true), '/guest-home');
      expect(resolveLogicalParentRoute('/guest-home', isGuest: true), isNull);
      expect(
        resolveLogicalParentRoute('/bills/trash', isGuest: false),
        '/bills',
      );
      expect(
        resolveLogicalParentRoute('/bills/trash', isGuest: true),
        '/guest-home',
      );
      expect(
        resolveLogicalParentRoute('/bills/b1', isGuest: false),
        '/bills',
      );
      expect(
        resolveLogicalParentRoute('/bills/b1', isGuest: true),
        '/guest-home',
      );
      expect(
        resolveLogicalParentRoute('/bills/b1/cancel', isGuest: false),
        '/bills/b1',
      );
      expect(
        resolveLogicalParentRoute('/bills/new/ocr', isGuest: false),
        '/bills/new',
      );
      expect(
        resolveLogicalParentRoute('/groups/g1', isGuest: false),
        '/groups',
      );
      expect(resolveLogicalParentRoute('/groups', isGuest: false), '/bills');
      expect(resolveLogicalParentRoute('/claims/c1', isGuest: false), '/bills');
      expect(resolveLogicalParentRoute('/debts', isGuest: false), '/bills');
      expect(
        resolveLogicalParentRoute('/settlements/s1', isGuest: false),
        '/debts',
      );
      expect(
        resolveLogicalParentRoute('/transfers/t1', isGuest: false),
        '/debts',
      );
      expect(
        resolveLogicalParentRoute('/transfers/t1/qr', isGuest: false),
        '/transfers/t1',
      );
      expect(
        resolveLogicalParentRoute('/payment-profile', isGuest: false),
        '/profile',
      );
      expect(
        resolveLogicalParentRoute('/search/history', isGuest: false),
        '/search',
      );
      expect(resolveLogicalParentRoute('/search', isGuest: false), '/bills');
      expect(
        resolveLogicalParentRoute('/search', isGuest: true),
        '/guest-home',
      );
      expect(resolveLogicalParentRoute('/stats', isGuest: false), '/profile');
      expect(resolveLogicalParentRoute('/stats', isGuest: true), '/guest-home');
    },
  );

  testWidgets(
    'BillPage renders fallback BackButton when canPop is false and respects Guest home & PopScope',
    (t) async {
      final guestBill = BillDetail.fromJson({
        ...BillFixtures.coffee.toJson(),
        'id': 'guest_bill_coffee',
        'owner_id': 'guest_0001',
        'payer_id': 'guest_0001',
      });
      final repo = MockBillRepository(
        ownerId: 'guest_0001',
        fixtures: [guestBill],
      );
      final router = createBillRouter(
        initialLocation: '/bills/guest_bill_coffee',
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(repo),
            billRouterProvider.overrideWithValue(router),
            // Deliberately pass userId: null in guestOffline mode to verify fallback owner check!
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.guestOffline,
                displayName: 'Khách',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // Fallback back button is present on deep-linked detail screen
      expect(find.byKey(const Key('bill-page-fallback-back')), findsOneWidget);
      // Guest owner check with null userId still recognizes 'guest_0001'
      expect(find.byKey(const Key('bill-detail-more-menu')), findsOneWidget);
      await t.tap(find.byKey(const Key('bill-detail-more-menu')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('cancel-bill-button')), findsOneWidget);
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      // Null merchantName does not leave a dangling bullet
      expect(find.text('07/11/2026 • '), findsNothing);
      expect(find.text('07/11/2026'), findsOneWidget);

      // Tapping fallback BackButton routes Guest to /guest-home (where root hides fallback back)
      await t.tap(find.byKey(const Key('bill-page-fallback-back')));
      await t.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/guest-home');
      expect(find.byKey(const Key('bill-page-fallback-back')), findsNothing);
    },
  );

  testWidgets(
    'BillVaultScreen removes duplicate nav chips/header buttons and populates BillFilterDialog dynamically',
    (t) async {
      final repo = MockBillRepository();
      final authRouter = createBillRouter(initialLocation: '/bills');
      addTearDown(authRouter.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: const ValueKey('auth-scope'),
          overrides: [
            billRepositoryProvider.overrideWithValue(repo),
            billRouterProvider.overrideWithValue(authRouter),
            demoModeProvider.overrideWithValue(true),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: BillFixtures.an,
                displayName: 'An',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // P0: duplicate navigation chips & redundant bell/profile actions removed
      expect(find.byKey(const Key('vault-search-action')), findsOneWidget);
      expect(find.byKey(const Key('vault-quick-groups')), findsNothing);
      expect(find.byKey(const Key('vault-quick-debts')), findsNothing);
      expect(find.byKey(const Key('vault-quick-stats')), findsNothing);
      expect(find.byKey(const Key('vault-notifications-action')), findsNothing);
      expect(find.byKey(const Key('vault-profile-action')), findsNothing);
      expect(
        t.getSize(find.byKey(const Key('vault-filter-pill'))).height,
        greaterThanOrEqualTo(48),
      );

      // Without static overrides, BillFilterDialog dynamically watches groups & participants
      await _tap(t, find.byKey(const Key('vault-filter-pill')));
      await _tap(t, find.text('Nhóm').last);
      expect(find.text('Nhà chung'), findsWidgets);
      await t.tap(find.text('Nhà chung').last);
      await t.pumpAndSettle();
      await _tap(t, find.text('Người hưởng'));
      expect(find.text('Bình'), findsWidgets);
      await t.tap(find.text('Bình').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Áp dụng'));
      await t.pumpAndSettle();

      final container =
          ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final filtered = (await container.read(billListProvider.future)).data;
      final unfiltered =
          (await container.read(unfilteredBillListProvider.future)).data;
      expect(filtered.length, lessThan(unfiltered.length));
      expect(unfiltered.length, 4);

      // Switch to Guest session -> keeps clean AppBar and shows fallback back to /guest-home
      final guestRouter = createBillRouter(initialLocation: '/bills');
      addTearDown(guestRouter.dispose);
      await t.pumpWidget(
        ProviderScope(
          key: const ValueKey('guest-scope'),
          overrides: [
            billRepositoryProvider.overrideWithValue(repo),
            billRouterProvider.overrideWithValue(guestRouter),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.guestOffline,
                userId: 'guest_0001',
                displayName: 'Khách',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      expect(find.byKey(const Key('vault-notifications-action')), findsNothing);
      expect(find.byKey(const Key('vault-profile-action')), findsNothing);
      expect(find.byKey(const Key('vault-quick-stats')), findsNothing);
      expect(find.byKey(const Key('bill-page-fallback-back')), findsOneWidget);
      await t.tap(find.byKey(const Key('bill-page-fallback-back')));
      await t.pumpAndSettle();
      expect(guestRouter.state.matchedLocation, '/guest-home');
    },
  );

  testWidgets(
    'Open-claims confirm guard blocks H02 until closed via MockBillRepository.applyClaimMutation, and settlement sync updates cancel preview',
    (t) async {
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final repo = MockBillRepository();
      final router = createBillRouter(
        initialLocation: '/bills/${BillFixtures.h02.id}/edit',
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(repo),
            billRouterProvider.overrideWithValue(router),
            demoModeProvider.overrideWithValue(true),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: BillFixtures.an,
                displayName: 'An',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // Advance to Step 3 on H02 (claimStatus == COLLECTING)
      await t.tap(find.byKey(const Key('next-step')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('next-step')));
      await t.pumpAndSettle();

      expect(find.byKey(const Key('editor-open-claims-warning')), findsOneWidget);
      expect(find.byKey(const Key('step2-open-claims')), findsOneWidget);
      expect(
        t.widget<FilledButton>(find.byKey(const Key('next-step'))).onPressed,
        isNull,
      );

      // Sync claim approval + close collection on H02 -> version bumps, contentVersion preserved
      final beforeContentVersion = BillFixtures.h02.contentVersion;
      final synced = repo.applyClaimMutation(
        BillFixtures.h02.id,
        claimStatus: BillClaimStatus.closed,
        proposerUserId: BillFixtures.chi,
        proposerDisplayName: 'Chi',
        claimedItemIds: {BillFixtures.h02.items.first.id},
      );
      expect(synced!.claimStatus, BillClaimStatus.closed);
      expect(synced.contentVersion, beforeContentVersion);
      expect(synced.version, BillFixtures.h02.version + 1);

      final container =
          ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final editor = container.read(billEditorProvider(BillFixtures.h02.id));
      await editor.load(BillFixtures.h02.id);
      await t.pumpAndSettle();

      expect(editor.canConfirm, isTrue);
      await t.tap(find.byKey(const Key('next-step')));
      await t.pumpAndSettle();
      expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
      expect(find.byKey(const Key('detail-settle-cta')), findsOneWidget);
      expect(find.byKey(const Key('detail-open-group-chip')), findsOneWidget);

      // Verify applySettlementState hooks for 2a / 2b / 2c
      repo.applySettlementState(
        BillFixtures.h01.id,
        activeSettlementBatchId: 'batch_lock_1',
      );
      await expectLater(
        repo.getCancelPreview(BillFixtures.h01.id),
        throwsA(
          isA<ApiError>().having(
            (e) => e.code,
            'code',
            'BILL_LOCKED_IN_SETTLEMENT',
          ),
        ),
      );

      repo.applySettlementState(
        BillFixtures.h01.id,
        clearActiveBatch: true,
        pendingTransferId: 'tr_pending_1',
      );
      await expectLater(
        repo.getCancelPreview(BillFixtures.h01.id),
        throwsA(
          isA<ApiError>().having(
            (e) => e.code,
            'code',
            'BILL_HAS_PENDING_TRANSFER',
          ),
        ),
      );

      final settled = repo.applySettlementState(
        BillFixtures.h01.id,
        clearPendingTransfer: true,
        markAllPaid: true,
      );
      expect(settled!.paymentStatus, BillPaymentStatus.paid);
      await expectLater(
        repo.getCancelPreview(BillFixtures.h01.id),
        throwsA(
          isA<ApiError>().having(
            (e) => e.code,
            'code',
            'BILL_HAS_CONFIRMED_RECEIPT',
          ),
        ),
      );
    },
  );

  testWidgets(
    'BillEditorScreen query params, empty-group CTA, PERSONAL toggle beneficiary restore, select-all, and 360x800@1.2x layout safety',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.2;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      final repo = MockBillRepository();
      final router = createBillRouter(
        initialLocation: '/bills/new?scope=GROUP&groupId=missing',
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(repo),
            billRouterProvider.overrideWithValue(router),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: BillFixtures.an,
                displayName: 'An',
              ),
            ),
            billGroupsProvider.overrideWithValue(const []),
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant(BillFixtures.an, 'An'),
              BillParticipant(BillFixtures.binh, 'Bình'),
              BillParticipant(BillFixtures.chi, 'Chi'),
            ]),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      // Scroll down on 360x800@1.2x to verify empty-group CTA renders with zero overflow
      await t.scrollUntilVisible(
        find.byKey(const Key('editor-create-group-cta')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('editor-create-group-cta')), findsOneWidget);
      expect(t.takeException(), isNull);

      // Switch to DIRECT, enter info, go to Step 2
      await _tap(t, find.text('Chia trực tiếp'));
      await t.scrollUntilVisible(
        find.byKey(const Key('bill-title')),
        -120,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('bill-title')), 'Lẩu cuối tuần');
      await t.tap(find.byKey(const Key('next-step')));
      await t.pumpAndSettle();

      // Open BillItemDialog: typing price before name shows live VND without premature red error
      await _tap(t, find.byKey(const Key('add-item')));
      await t.enterText(find.byKey(const Key('item-price')), '180000');
      await t.pump();
      expect(find.text('Hiển thị: 180.000 đ'), findsOneWidget);
      expect(find.textContaining('Tên và đơn vị không được rỗng'), findsNothing);

      await t.enterText(find.byKey(const Key('item-name')), 'Nồi lẩu');
      await t.pump();
      await _tap(t, find.byKey(const Key('item-select-all-beneficiaries')));
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(const Key('save-item')));
      await t.pumpAndSettle();

      final container =
          ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final editor = container.read(billEditorProvider('new'));
      expect(editor.items.single.beneficiaryIds.length, 3);

      // Toggling PERSONAL -> DIRECT restores stashed 3 beneficiaries instead of wiping to [An]
      editor.setScope('PERSONAL');
      expect(editor.items.single.beneficiaryIds, [BillFixtures.an]);
      editor.setScope('DIRECT');
      expect(editor.items.single.beneficiaryIds.length, 3);

      // Navigate across Vault, FilterDialog, Detail, and Trash at 360x800 @ 1.2x text scale with zero overflow
      router.go('/bills');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      await _tap(t, find.byKey(const Key('vault-filter-pill')));
      expect(t.takeException(), isNull);
      await t.tap(find.text('Xóa bộ lọc'));
      await t.pumpAndSettle();

      router.go('/bills/${BillFixtures.h01.id}');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      router.go('/bills/trash');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
