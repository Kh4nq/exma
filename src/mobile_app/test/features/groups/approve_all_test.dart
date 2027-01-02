import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart';
import 'package:exma_mobile/features/groups/data/mock_group_repository.dart';
import 'package:exma_mobile/features/groups/domain/group_repository.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/presentation/bill_editor_screen.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_models.dart';

const _participants = [
  BillParticipant(BillFixtures.an, 'An'),
  BillParticipant(BillFixtures.binh, 'Bình'),
  BillParticipant(BillFixtures.chi, 'Chi'),
];

Future<ProviderContainer> _pumpGroupsApp(
  WidgetTester t, {
  required BillRepository billRepo,
  required GroupRepository groupRepo,
  required String location,
  String userId = BillFixtures.an,
  String displayName = 'An',
}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);

  await t.pumpWidget(
    ProviderScope(
      overrides: [
        billRepositoryProvider.overrideWithValue(billRepo),
        myPersonalDebtsProvider.overrideWith((ref) async {
          final bill = (await billRepo.getBillDetail(BillFixtures.h02.id)).data;
          return DataEnvelope(
              data: DebtsSummaryDto(
                  scope: 'PERSONAL',
                  myToPayVnd: 0,
                  myToReceiveVnd: bill.obligations
                      .fold<int>(0, (sum, o) => sum + o.remainingAmountVnd)));
        }),
        groupRepositoryProvider.overrideWithValue(groupRepo),
        billRouterProvider.overrideWithValue(router),
        billSessionProvider.overrideWithValue(
          SessionState(
            mode: AppMode.authenticated,
            userId: userId,
            displayName: displayName,
          ),
        ),
        billParticipantsProvider.overrideWithValue(_participants),
      ],
      child: const BillsApp(),
    ),
  );
  await t.pumpAndSettle();
  return ProviderScope.containerOf(t.element(find.byType(BillsApp)));
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  final h = BillFixtures.h02;
  late MockBillRepository bills;
  late MockGroupRepository groups;
  setUp(() async {
    bills = MockBillRepository();
    groups = MockGroupRepository()
      ..buildConfirmedBill = bills.buildConfirmedBill
      ..readBillDetail = bills.peekBill
      ..onBillSynced = bills.putSyncedBill;
    final cr = await groups.openClaimRequest(h.id, idempotencyKey: 'open');
    groups.currentUserId = BillFixtures.binh;
    groups.currentDisplayName = 'Bình';
    await groups.submitClaimByRequestId(cr.id,
        expectedContentVersion: h.contentVersion,
        selectedItemIds: h.items.map((i) => i.id).toList(),
        idempotencyKey: 'submit');
    groups.currentUserId = BillFixtures.an;
  });
  Future<ProviderContainer> pump(WidgetTester t,
          {String user = BillFixtures.an}) =>
      _pumpGroupsApp(t,
          billRepo: bills,
          groupRepo: groups,
          location: '/bills/${h.id}/claims',
          userId: user);
  const close = 'Đóng & chốt hóa đơn ngay';
  testWidgets('Approve keeps collection open, closing requires review',
      (t) async {
    final container = await pump(t);
    final sub = container.listen(myPersonalDebtsProvider, (_, __) {});
    addTearDown(sub.close);
    int receivable() => container
        .read(myPersonalDebtsProvider)
        .requireValue
        .data
        .myToReceiveVnd;
    await t.pumpAndSettle();
    expect(receivable(), 0);
    expect(find.text('1 lượt chờ duyệt'), findsOneWidget);
    await _tap(t, find.text('Duyệt tất cả'));
    final cr = (await groups.getBillClaims(h.id))!;
    expect(cr.isOpen, isTrue);
    expect(cr.submissions.single.status, 'APPROVED');
    expect(bills.peekBill(h.id)!.status, BillStatus.draft);
    expect(receivable(), 0);
    await _tap(t, find.text(close));
    expect(bills.peekBill(h.id)!.status, BillStatus.draft);
    await _tap(t, find.text('Xác nhận chốt'));
    expect(bills.peekBill(h.id)!.status, BillStatus.confirmed);
    expect(bills.peekBill(h.id)!.obligations, isNotEmpty);
    final total = bills
        .peekBill(h.id)!
        .obligations
        .fold<int>(0, (sum, o) => sum + o.remainingAmountVnd);
    expect(total, greaterThan(0));
    expect(receivable(), total);
    expect((await groups.getBillClaims(h.id))!.isOpen, isFalse);
  });
  testWidgets('Closing approves pending submissions in the same action',
      (t) async {
    groups.currentUserId = BillFixtures.chi;
    groups.currentDisplayName = 'Chi';
    await groups.submitClaimByRequestId((await groups.getBillClaims(h.id))!.id,
        expectedContentVersion: h.contentVersion,
        selectedItemIds: [h.items.first.id],
        idempotencyKey: 'second');
    groups.currentUserId = BillFixtures.an;
    await pump(t);
    expect(find.text('2 lượt chờ duyệt'), findsOneWidget);
    await _tap(t, find.text(close));
    await _tap(t, find.text('Xác nhận chốt'));
    final cr = (await groups.getBillClaims(h.id))!;
    expect(cr.isOpen, isFalse);
    expect(cr.submissions.map((s) => s.status), ['APPROVED', 'APPROVED']);
    expect(find.text(close), findsNothing);
    expect(bills.peekBill(h.id)!.status, BillStatus.confirmed);
  });
  testWidgets(
      'A replaced submission invalidates an open review even with the same count',
      (t) async {
    await pump(t);
    await _tap(t, find.text(close));
    final cr = (await groups.getBillClaims(h.id))!;
    groups.currentUserId = BillFixtures.binh;
    await groups.submitClaimByRequestId(cr.id,
        expectedContentVersion: h.contentVersion,
        selectedItemIds: [h.items.first.id],
        idempotencyKey: 'replace-after-review');
    groups.currentUserId = BillFixtures.an;
    await _tap(t, find.text('Xác nhận chốt'));
    expect(find.textContaining('kiểm tra lại phiên bản mới'), findsOneWidget);
    expect(bills.peekBill(h.id)!.status, BillStatus.draft);
    final updated = (await groups.getBillClaims(h.id))!;
    expect(updated.isOpen, isTrue);
    expect(
        updated.submissions.where((s) => s.status == 'PENDING'), hasLength(1));
  });
  test('Bulk approval preserves existing ratios on unchanged items', () async {
    final bill = bills.peekBill(h.id)!;
    final item = bill.items.firstWhere((i) =>
        i.allocations.length > 1 &&
        i.allocations.any((a) => a.beneficiaryId == BillFixtures.binh));
    final weighted = {
      ...item.toJson(),
      'split_mode': 'RATIO',
      'allocations': [
        for (final a in item.allocations)
          {...a.toJson(), 'split_weight': a.shareAmountVnd}
      ]
    };
    bills.putSyncedBill(BillDetail.fromJson({
      ...bill.toJson(),
      'items': [
        for (final i in bill.items) i.id == item.id ? weighted : i.toJson()
      ]
    }));
    final cr = (await groups.getBillClaims(h.id))!;
    await groups.approveAllClaims(h.id,
        expectedVersion: bill.version,
        expectedContentVersion: bill.contentVersion,
        expectedPendingIds: [cr.submissions.single.id],
        finalize: false,
        idempotencyKey: 'keep-ratio');
    final after =
        bills.peekBill(h.id)!.items.firstWhere((i) => i.id == item.id);
    expect(after.toJson(), weighted);
  });
  testWidgets('409 reloads bill before retry', (t) async {
    await pump(t);
    final original = bills.peekBill(h.id)!;
    bills.putSyncedBill(BillDetail.fromJson(
        {...original.toJson(), 'version': original.version + 1}));
    await _tap(t, find.text('Duyệt tất cả'));
    expect(find.textContaining('kiểm tra lại phiên bản mới'), findsOneWidget);
    await _tap(t, find.text('Duyệt tất cả'));
    expect((await groups.getBillClaims(h.id))!.submissions.single.status,
        'APPROVED');
  });
  testWidgets('Unassigned items block closing', (t) async {
    final bill = bills.peekBill(h.id)!;
    groups.currentUserId = BillFixtures.binh;
    await groups.submitClaimByRequestId((await groups.getBillClaims(h.id))!.id,
        expectedContentVersion: h.contentVersion,
        selectedItemIds: [h.items.first.id],
        idempotencyKey: 'replace');
    groups.currentUserId = BillFixtures.an;
    bills.putSyncedBill(BillDetail.fromJson({
      ...bill.toJson(),
      'items': [
        for (final i in bill.items) {...i.toJson(), 'allocations': []}
      ]
    }));
    await pump(t);
    await _tap(t, find.text(close));
    expect(find.textContaining('Chưa có người hưởng'), findsOneWidget);
    expect(find.text('Xác nhận chốt'), findsNothing);
  });
  testWidgets('Member cannot bulk approve', (t) async {
    await pump(t, user: BillFixtures.binh);
    expect(find.text('Duyệt tất cả'), findsNothing);
    expect(find.text(close), findsNothing);
  });
  testWidgets('Reuse creates a separate draft without previous claims or debts',
      (t) async {
    final source = BillFixtures.h01;
    final before = bills.peekBill(source.id)!.toJson();
    final container = await _pumpGroupsApp(t,
        billRepo: bills, groupRepo: groups, location: '/bills/${source.id}');
    await _tap(t, find.text('Dùng lại hóa đơn'));
    await _tap(t, find.text('Tạo nháp mới'));
    final seed =
        t.widget<BillEditorScreen>(find.byType(BillEditorScreen)).duplicate!;
    final editor = container.read(duplicateEditorProvider(seed));
    expect(editor.saved, isNull);
    expect(editor.title, source.title);
    expect(
        editor.purchaseDate, DateTime.now().toIso8601String().substring(0, 10));
    expect(editor.payerId, source.payerId);
    expect(editor.groupId, source.groupId);
    expect(editor.items.first.beneficiaryIds,
        source.items.first.allocations.map((a) => a.beneficiaryId));
    await editor.submit(confirm: false);
    await t.pumpAndSettle();
    final draft = editor.saved!;
    expect(draft.id, isNot(source.id));
    expect(
        draft.items
            .map((i) => i.id)
            .toSet()
            .intersection(source.items.map((i) => i.id).toSet()),
        isEmpty);
    expect(draft.status, BillStatus.draft);
    expect(draft.obligations, isEmpty);
    expect(await groups.getBillClaims(draft.id), isNull);
    expect(bills.peekBill(source.id)!.toJson(), before);
  });
}
