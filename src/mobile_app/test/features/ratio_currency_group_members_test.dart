import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/domain/bill_splitter.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/bill_widgets.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart';
import 'package:exma_mobile/features/groups/data/mock_group_repository.dart';
import 'package:exma_mobile/features/groups/domain/group_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/shared/currency_format.dart';

const _testParticipants = [
  BillParticipant(BillFixtures.an, 'An'),
  BillParticipant(BillFixtures.binh, 'Bình'),
  BillParticipant(BillFixtures.chi, 'Chi'),
];

Future<void> _pumpTestApp(
  WidgetTester t, {
  required BillRepository billRepo,
  GroupRepository? groupRepo,
  required String location,
  String userId = BillFixtures.an,
  String displayName = 'An',
}) async {
  t.view.physicalSize = const Size(480, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);

  await t.pumpWidget(
    ProviderScope(
      overrides: [
        billRepositoryProvider.overrideWithValue(billRepo),
        if (groupRepo != null)
          groupRepositoryProvider.overrideWithValue(groupRepo),
        billRouterProvider.overrideWithValue(router),
        billSessionProvider.overrideWithValue(
          SessionState(
            mode: AppMode.authenticated,
            userId: userId,
            displayName: displayName,
          ),
        ),
        billParticipantsProvider.overrideWithValue(_testParticipants),
      ],
      child: const BillsApp(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _enterTextVisible(
  WidgetTester t,
  Finder f,
  String text,
) async {
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pumpAndSettle();
}

void main() {
  sqfliteFfiInit();

  test('splitAmountVnd supports PERCENT & RATIO with Largest Remainder + ASCII tie-breaker', () {
    final percentShares = splitAmountVnd(
      lineTotalVnd: 101,
      beneficiaryIds: ['user-b', 'user-a'],
      splitMode: 'PERCENT',
      beneficiaryWeights: const {'user-b': 70, 'user-a': 30},
    );
    expect(percentShares, {'user-a': 30, 'user-b': 71});
    expect(percentShares.values.reduce((a, b) => a + b), 101);

    final tiedPercent = splitAmountVnd(
      lineTotalVnd: 1,
      beneficiaryIds: ['user-b', 'user-a'],
      splitMode: 'PERCENT',
      beneficiaryWeights: const {'user-b': 50, 'user-a': 50},
    );
    expect(tiedPercent, {'user-a': 1, 'user-b': 0});

    final ratioShares = splitAmountVnd(
      lineTotalVnd: 100000,
      beneficiaryIds: ['c', 'a', 'b'],
      splitMode: 'RATIO',
      beneficiaryWeights: const {'a': 1, 'b': 2, 'c': 3},
    );
    expect(ratioShares, {'a': 16667, 'b': 33333, 'c': 50000});

    expect(
      () => splitAmountVnd(
        lineTotalVnd: 1000,
        beneficiaryIds: ['a', 'b'],
        splitMode: 'PERCENT',
        beneficiaryWeights: const {'a': 50, 'b': 40},
      ),
      throwsArgumentError,
    );
    expect(
      () => splitAmountVnd(
        lineTotalVnd: 1000,
        beneficiaryIds: ['a', 'b'],
        splitMode: 'RATIO',
        beneficiaryWeights: const {'a': 0, 'b': 2},
      ),
      throwsArgumentError,
    );
  });

  test('currency helpers format and parse foreign prices cleanly', () {
    final usd = currencyByCode('usd');
    expect(usd.code, 'USD');
    expect(usd.defaultRateVnd, greaterThan(1));
    expect(currencyByCode('unknown').code, 'VND');
    expect(parseForeignDecimal('12,5'), 12.5);
    expect(parseForeignDecimal('abc'), isNull);
    expect(formatForeignApprox(250000, 'USD', 25000), '10.00 USD');
    expect(formatForeignApprox(100000, 'VND', 1), '100000 VND');
  });

  test('GuestBillRepository SQLite v2 persists currency & PERCENT weights through confirm', () async {
    final db = ExmaLocalDb(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    final repo = GuestBillRepository(db);
    await repo.upsertParticipant('p_binh', 'Bình');

    final draft = await repo.createDraft(
      CreateBillInput(
        title: 'Khách sạn Singapore',
        purchaseDate: '2026-11-22',
        scope: 'DIRECT',
        currencyCode: 'USD',
        exchangeRateToVnd: 25000,
        items: [
          BillItemInput(
            name: 'Phòng đôi',
            unit: 'đêm',
            unitPriceVnd: 2500000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const ['guest_0001', 'p_binh'],
            splitMode: 'PERCENT',
            beneficiaryWeights: const {'guest_0001': 60, 'p_binh': 40},
          ),
        ],
      ),
      idempotencyKey: 'guest_ratio_1',
    );
    expect(draft.currencyCode, 'USD');
    expect(draft.exchangeRateToVnd, 25000);
    expect(draft.items.single.splitMode, 'PERCENT');
    final allocMap = {
      for (final a in draft.items.single.allocations) a.beneficiaryId: a,
    };
    expect(allocMap['guest_0001']!.shareAmountVnd, 1500000);
    expect(allocMap['guest_0001']!.splitWeight, 60);
    expect(allocMap['p_binh']!.shareAmountVnd, 1000000);
    expect(allocMap['p_binh']!.splitWeight, 40);

    final confirmed = await repo.confirmBill(
      draft.id,
      expectedVersion: draft.version,
      idempotencyKey: 'guest_ratio_confirm',
    );
    expect(confirmed.status, BillStatus.confirmed);
    expect(confirmed.currencyCode, 'USD');
    expect(confirmed.exchangeRateToVnd, 25000);
    expect(confirmed.items.single.splitMode, 'PERCENT');
  });

  test('MockBillRepository preserves currency & RATIO weights on update & confirm', () async {
    final repo = MockBillRepository(ownerId: BillFixtures.an);
    final draft = await repo.createDraft(
      CreateBillInput(
        title: 'Ăn tối',
        purchaseDate: '2026-11-22',
        scope: 'DIRECT',
        currencyCode: 'JPY',
        exchangeRateToVnd: 170,
        items: [
          BillItemInput(
            name: 'Ramen',
            unit: 'tô',
            unitPriceVnd: 300000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [BillFixtures.an, BillFixtures.binh],
            splitMode: 'RATIO',
            beneficiaryWeights: const {
              BillFixtures.an: 1,
              BillFixtures.binh: 2,
            },
          ),
        ],
      ),
      idempotencyKey: 'mock_ratio_1',
    );
    expect(draft.currencyCode, 'JPY');
    expect(draft.exchangeRateToVnd, 170);
    expect(draft.items.single.splitMode, 'RATIO');

    final confirmed = await repo.confirmBill(
      draft.id,
      expectedVersion: draft.version,
      idempotencyKey: 'mock_ratio_confirm',
    );
    expect(confirmed.status, BillStatus.confirmed);
    expect(confirmed.currencyCode, 'JPY');
    expect(confirmed.items.single.splitMode, 'RATIO');
    final allocMap = {
      for (final a in confirmed.items.single.allocations) a.beneficiaryId: a,
    };
    expect(allocMap[BillFixtures.an]!.shareAmountVnd, 100000);
    expect(allocMap[BillFixtures.an]!.splitWeight, 1);
    expect(allocMap[BillFixtures.binh]!.shareAmountVnd, 200000);
    expect(allocMap[BillFixtures.binh]!.splitWeight, 2);
  });

  testWidgets('BillEditorScreen + BillItemDialog supports foreign currency & PERCENT split', (t) async {
    final billRepo = MockBillRepository(ownerId: BillFixtures.an);
    await _pumpTestApp(t, billRepo: billRepo, location: '/bills/new');

    await t.enterText(find.byKey(const Key('bill-title')), 'Chuyến công tác');
    await _tapVisible(t, find.text(scopeLabel('DIRECT')));

    // Select USD currency and set exchange rate = 25000
    await _tapVisible(t, find.byKey(const Key('currency-options')));
    await _tapVisible(t, find.byKey(const Key('bill-currency')));
    await _tapVisible(t, find.textContaining('USD').last);
    expect(find.byKey(const Key('bill-exchange-rate')), findsOneWidget);
    await t.enterText(find.byKey(const Key('bill-exchange-rate')), '25000');
    await t.pumpAndSettle();

    // Move to Step 1 (items) and open add-item dialog
    await _tapVisible(t, find.byKey(const Key('next-step')));
    await _tapVisible(t, find.byKey(const Key('add-item')));

    await t.enterText(find.byKey(const Key('item-name')), 'Taxi sân bay');
    await t.enterText(find.byKey(const Key('item-foreign-price')), '10');
    await t.pumpAndSettle();
    final vndPriceField = t.widget<TextField>(find.byKey(const Key('item-price')));
    expect(vndPriceField.controller?.text, '250000');

    // Select An & Bình and switch split mode to PERCENT
    await _tapVisible(t, find.widgetWithText(CheckboxListTile, 'An'));
    await _tapVisible(t, find.widgetWithText(CheckboxListTile, 'Bình'));
    await _tapVisible(t, find.byKey(const Key('split-mode-PERCENT')));

    expect(find.byKey(const Key('item-weight-${BillFixtures.an}')), findsOneWidget);
    await _enterTextVisible(
      t,
      find.byKey(const Key('item-weight-${BillFixtures.an}')),
      '70',
    );
    await _enterTextVisible(
      t,
      find.byKey(const Key('item-weight-${BillFixtures.binh}')),
      '30',
    );

    await _tapVisible(t, find.byKey(const Key('save-item')));
    expect(find.textContaining('An (70%), Bình (30%)'), findsOneWidget);

    // Move to Step 2 (summary) and check foreign currency summary + shares
    await _tapVisible(t, find.byKey(const Key('next-step')));
    expect(find.textContaining('Tiền tệ gốc: USD'), findsOneWidget);
    expect(find.textContaining('10.00 USD'), findsOneWidget);
  });

  testWidgets('GroupDetailScreen MR-07: Owner removes member (blocked when open debt), Member leaves cleanly', (t) async {
    var hasDebt = true;
    final groupRepoOwner = MockGroupRepository(
      currentUserId: BillFixtures.chi,
      currentDisplayName: 'Chi',
    )..hasBlockingMemberDebt = (_, __) => hasDebt;

    await _pumpTestApp(
      t,
      billRepo: MockBillRepository(ownerId: BillFixtures.chi),
      groupRepo: groupRepoOwner,
      location: '/groups/${BillFixtures.groupId}',
      userId: BillFixtures.chi,
      displayName: 'Chi',
    );

    await _tapVisible(t, find.byKey(const Key('group-tab-members')));
    expect(find.byKey(const Key('member-menu-${BillFixtures.an}')), findsOneWidget);
    expect(find.byKey(const Key('remove-member-${BillFixtures.an}')), findsNothing);
    expect(find.byKey(const Key('leave-group-button')), findsNothing);

    // Blocked removal due to open debt (via ⋮ menu)
    await _tapVisible(t, find.byKey(const Key('member-menu-${BillFixtures.an}')));
    await _tapVisible(t, find.byKey(const Key('remove-member-${BillFixtures.an}')));
    await _tapVisible(t, find.byKey(const Key('confirm-remove-member')));
    expect(find.textContaining('công nợ'), findsWidgets);
    expect(find.byKey(const Key('group-member-${BillFixtures.an}')), findsOneWidget);

    // Clear debt and remove An cleanly (via ⋮ menu)
    hasDebt = false;
    await _tapVisible(t, find.byKey(const Key('member-menu-${BillFixtures.an}')));
    await _tapVisible(t, find.byKey(const Key('remove-member-${BillFixtures.an}')));
    await _tapVisible(t, find.byKey(const Key('confirm-remove-member')));
    expect(find.text('Đã gỡ An khỏi nhóm.'), findsOneWidget);
    expect(find.byKey(const Key('group-member-${BillFixtures.an}')), findsNothing);

    // Now pump as Member An (using Bình's id in default fixture which includes Chi, An, Bình)
    final groupRepoMember = MockGroupRepository(
      currentUserId: BillFixtures.an,
      currentDisplayName: 'An',
    )..hasBlockingMemberDebt = (_, __) => hasDebt;

    await _pumpTestApp(
      t,
      billRepo: MockBillRepository(ownerId: BillFixtures.an),
      groupRepo: groupRepoMember,
      location: '/groups/${BillFixtures.groupId}',
      userId: BillFixtures.an,
      displayName: 'An',
    );

    await _tapVisible(t, find.byKey(const Key('group-tab-members')));
    expect(find.byKey(const Key('leave-group-button')), findsOneWidget);
    expect(find.byKey(const Key('member-menu-${BillFixtures.chi}')), findsNothing);
    expect(find.byKey(const Key('remove-member-${BillFixtures.chi}')), findsNothing);

    await _tapVisible(t, find.byKey(const Key('leave-group-button')));
    await _tapVisible(t, find.byKey(const Key('confirm-leave-group')));
    expect(find.text('Nhóm của bạn'), findsOneWidget);
  });

  test('BillEditorController falls back safely to EQUAL when scope/group change drops a PERCENT beneficiary', () {
    final repo = MockBillRepository(ownerId: BillFixtures.an);
    const g1 = BillGroup(
      'g1',
      'Nhóm 1',
      [
        BillParticipant(BillFixtures.an, 'An'),
        BillParticipant(BillFixtures.binh, 'Bình'),
      ],
    );
    const g2 = BillGroup(
      'g2',
      'Nhóm 2',
      [BillParticipant(BillFixtures.an, 'An')],
    );
    final c = BillEditorController(
      repo,
      const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An',
      ),
      _testParticipants,
      const [g1, g2],
    );
    c.setScope('GROUP', group: 'g1');
    c.putItem(
      BillItemInput(
        name: 'Lẩu',
        unit: 'nồi',
        unitPriceVnd: 200000,
        quantity: ExactQuantity.parse('1'),
        beneficiaryIds: const [BillFixtures.an, BillFixtures.binh],
        splitMode: 'PERCENT',
        beneficiaryWeights: const {BillFixtures.an: 60, BillFixtures.binh: 40},
      ),
    );
    expect(c.items.single.splitMode, 'PERCENT');

    // Switching to g2 drops Bình -> should NOT throw ArgumentError and should reset to EQUAL
    c.setScope('GROUP', group: 'g2');
    expect(c.items.single.splitMode, 'EQUAL');
    expect(c.items.single.beneficiaryIds, [BillFixtures.an]);
    expect(c.items.single.beneficiaryWeights, isEmpty);
  });

  testWidgets('BillItemDialog "Chọn tất cả" in PERCENT mode seeds weights summing to 100 and enables Save', (t) async {
    final billRepo = MockBillRepository(ownerId: BillFixtures.an);
    await _pumpTestApp(t, billRepo: billRepo, location: '/bills/new');

    await t.enterText(find.byKey(const Key('bill-title')), 'Test Select All Percent');
    await _tapVisible(t, find.text(scopeLabel('DIRECT')));
    await _tapVisible(t, find.byKey(const Key('next-step')));
    await _tapVisible(t, find.byKey(const Key('add-item')));

    await t.enterText(find.byKey(const Key('item-name')), 'Pizza');
    await t.enterText(find.byKey(const Key('item-price')), '300000');
    await t.pumpAndSettle();

    await _tapVisible(t, find.byKey(const Key('split-mode-PERCENT')));
    await _tapVisible(t, find.byKey(const Key('item-select-all-beneficiaries')));
    await _tapVisible(t, find.byKey(const Key('save-item')));

    expect(find.textContaining('Kiểu chia: Theo phần trăm (%)'), findsOneWidget);
  });

  test('Notification GROUP_MEMBER_REMOVED routes to /groups without verification endpoint; MR-07 errors map in Vietnamese', () {
    final removedRoute = resolveNotificationTargetRoute(
      'GROUP',
      BillFixtures.groupId,
      eventType: 'GROUP_MEMBER_REMOVED',
    );
    expect(removedRoute, isNotNull);
    expect(removedRoute!.path, '/groups');
    expect(removedRoute.verificationEndpoint, isNull);

    final debtMsg = formatGroupApiError(
      const ApiError(
        statusCode: 409,
        code: 'MEMBER_HAS_OPEN_DEBT',
        message: 'Raw fallback',
      ),
    );
    expect(debtMsg, contains('công nợ'));
    final ownerMsg = formatGroupApiError(
      const ApiError(
        statusCode: 409,
        code: 'OWNER_CANNOT_LEAVE',
        message: '',
      ),
    );
    expect(ownerMsg, contains('Chủ nhóm'));
  });

  test('MockBillRepository PAID filter includes confirmed NOT_APPLICABLE and excludes DRAFT; currency resets to VND', () async {
    final repo = MockBillRepository(ownerId: BillFixtures.an);
    final personalDraft = await repo.createDraft(
      CreateBillInput(
        title: 'Cafe cá nhân',
        purchaseDate: '2026-11-22',
        scope: 'PERSONAL',
        currencyCode: 'USD',
        exchangeRateToVnd: 25000,
        items: [
          BillItemInput(
            name: 'Latte',
            unit: 'ly',
            unitPriceVnd: 50000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [BillFixtures.an],
          ),
        ],
      ),
      idempotencyKey: 'paid_filter_draft',
    );

    // Switch back from USD to VND
    final updatedVnd = await repo.updateDraft(
      personalDraft.id,
      UpdateBillInput(
        expectedVersion: personalDraft.version,
        title: personalDraft.title,
        purchaseDate: personalDraft.purchaseDate,
        scope: 'PERSONAL',
        currencyCode: 'VND',
        exchangeRateToVnd: 1,
        items: [
          BillItemInput(
            name: 'Latte',
            unit: 'ly',
            unitPriceVnd: 50000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [BillFixtures.an],
          ),
        ],
      ),
      idempotencyKey: 'reset_vnd_1',
    );
    expect(updatedVnd.currencyCode, 'VND');
    expect(updatedVnd.exchangeRateToVnd, 1);

    // Before confirm, NOT in PAID list
    final beforePaid = await repo.listBills(const BillFilter(paymentStatus: 'PAID'));
    expect(beforePaid.data.any((b) => b.id == updatedVnd.id), isFalse);

    // After confirm, included in PAID list
    await repo.confirmBill(
      updatedVnd.id,
      expectedVersion: updatedVnd.version,
      idempotencyKey: 'confirm_paid_personal',
    );
    final afterPaid = await repo.listBills(const BillFilter(paymentStatus: 'PAID'));
    expect(afterPaid.data.any((b) => b.id == updatedVnd.id), isTrue);
  });
}
