import 'package:flutter/material.dart';
import 'package:exma_mobile/features/guest/data/guest_search_stats_repository.dart';
import 'package:exma_mobile/features/search_stats/data/mock_search_stats_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_settlement_repository.dart';

const an = BillFixtures.an, binh = BillFixtures.binh, chi = BillFixtures.chi;
const people = [
  BillParticipant(an, 'An'),
  BillParticipant(binh, 'Bình'),
  BillParticipant(chi, 'Chi')
];
const groups = [BillGroup(BillFixtures.groupId, 'Nhà chung', people)];
const session =
    SessionState(mode: AppMode.authenticated, userId: an, displayName: 'An');

class _CountingRepo extends MockBillRepository {
  _CountingRepo([this.timeout]) : super(fixtures: const []);
  final String? timeout;
  final creates = <String>[], confirms = <String>[];
  @override
  Future<BillDetail> createDraft(CreateBillInput input,
      {required String idempotencyKey}) async {
    creates.add(idempotencyKey);
    if (timeout == 'changedShares') {
      input = CreateBillInput(
          title: input.title,
          purchaseDate: input.purchaseDate,
          scope: input.scope,
          items: [
            item([chi])
          ]);
    }
    final draft =
        await super.createDraft(input, idempotencyKey: idempotencyKey);
    if (timeout == 'create' && creates.length == 1)
      throw NetworkUncertainException(
          idempotencyKey: idempotencyKey,
          endpoint: '/bills',
          message: 'timeout');
    return draft;
  }

  @override
  Future<BillDetail> confirmBill(String id,
      {required int expectedVersion, required String idempotencyKey}) async {
    confirms.add(idempotencyKey);
    expect(expectedVersion, currentBills.single.version);
    if (timeout == 'before' && confirms.length == 1)
      throw NetworkUncertainException(
          idempotencyKey: idempotencyKey,
          endpoint: '/bills/$id/confirm',
          message: 'timeout');
    final bill = await super.confirmBill(id,
        expectedVersion: expectedVersion, idempotencyKey: idempotencyKey);
    if (timeout == 'confirm' && confirms.length == 1)
      throw NetworkUncertainException(
          idempotencyKey: idempotencyKey,
          endpoint: '/bills/$id/confirm',
          message: 'timeout');
    return bill;
  }
}

Finder key(String id) => find.byKey(ValueKey(id));
Future<void> enter(WidgetTester t, String text,
    [String id = 'quick-entry']) async {
  await t.enterText(key(id), text);
  await t.pumpAndSettle();
}

Future<void> start(WidgetTester t, BillRepository repo,
    {List<BillParticipant> participants = people,
    bool fromHome = false}) async {
  t.view.physicalSize = const Size(360, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router =
      createBillRouter(initialLocation: fromHome ? '/home' : '/bills/quick');
  addTearDown(router.dispose);
  await t.pumpWidget(ProviderScope(overrides: [
    billRepositoryProvider.overrideWithValue(repo),
    billRouterProvider.overrideWithValue(router),
    billSessionProvider.overrideWithValue(session),
    billParticipantsProvider.overrideWithValue(participants),
    billGroupsProvider.overrideWithValue(groups),
  ], child: const BillsApp()));
  await t.pumpAndSettle();
  if (fromHome) {
    await t.tap(key('nav-add-bill'));
    await t.pumpAndSettle();
    await t.tap(key('nav-add-bill-quick'));
    await t.pumpAndSettle();
  }
}

void main() {
  sqfliteFfiInit();
  testWidgets(
      'Review equal split then double tap creates and confirms just once',
      (t) async {
    final repo = _CountingRepo();
    await start(t, repo, fromHome: true);
    await enter(t, 'Lẩu 480k chia Bình Chi');
    expect(repo.creates, isEmpty);
    expect(find.text('Bình trả An'), findsOneWidget);
    expect(find.text('Chi trả An'), findsOneWidget);
    expect(find.text('160.000 đ'), findsNWidgets(3));
    await t.tap(key('quick-save'));
    await t.tap(key('quick-save'));
    await t.pumpAndSettle();
    expect(repo.creates, hasLength(1));
    expect(repo.confirms, hasLength(1));
    final bill = repo.currentBills.single;
    expect(bill.status, BillStatus.confirmed);
    expect({for (final o in bill.obligations) o.debtorId: o.originalAmountVnd},
        {binh: 160000, chi: 160000});
    expect(bill.obligations.every((o) => o.creditorId == an), isTrue);
  });

  testWidgets('Choosing direct first still suggests people and loan direction',
      (t) async {
    final repo = _CountingRepo();
    await start(t, repo);
    await t.tap(find.text('Bạn bè'));
    await t.pumpAndSettle();
    await enter(t, 'Bình mượn 200k');
    expect(find.text('Bình trả An'), findsOneWidget);
    await enter(t, 'Mượn Bình 200k');
    expect(find.textContaining('Bình không có phần hưởng'), findsOneWidget);
    expect(repo.creates, isEmpty);
  });

  test('A changed beneficiary with the same total must stay a draft', () async {
    final repo = _CountingRepo('changedShares');
    final c = BillEditorController(repo, session, people, groups)
      ..title = 'Vay'
      ..scope = 'DIRECT'
      ..items = [
        item([binh])
      ];
    addTearDown(c.dispose);
    await c.submit(confirm: true);
    expect(repo.confirms, isEmpty);
    expect(c.saved!.status, BillStatus.draft);
    expect(c.error, isNotNull);
  });

  for (final sentence in [
    'Bình mượn 200k',
    'Cafe 90k',
    'Cafe 90k nhóm Nhà chung'
  ]) {
    testWidgets(sentence, (t) async {
      final repo = _CountingRepo();
      await start(t, repo);
      await enter(t, sentence);
      await t.tap(key('quick-save'));
      await t.pumpAndSettle();
      final bill = repo.currentBills.single;
      expect(bill.status, BillStatus.confirmed);
      if (sentence.startsWith('Bình')) {
        expect(bill.obligations.single.debtorId, binh);
        expect(bill.obligations.single.originalAmountVnd, 200000);
      } else if (sentence.contains('nhóm')) {
        expect(bill.groupId, BillFixtures.groupId);
        expect(bill.obligations, hasLength(2));
      } else {
        expect(bill.scope.jsonValue, 'PERSONAL');
        expect(bill.totalAmountVnd, 90000);
        expect(bill.obligations, isEmpty);
      }
    });
  }
  testWidgets('Mượn Bình 200k does not add the payer as a beneficiary',
      (t) async {
    final repo = _CountingRepo();
    await start(t, repo);
    await enter(t, 'Mượn Bình 200k');
    final c = ProviderScope.containerOf(t.element(find.byType(BillsApp)))
        .read(quickEditorProvider);
    expect(c.effectivePayerId, binh);
    expect(c.items.single.beneficiaryIds, [an]);
    expect(find.textContaining('Bình không có phần hưởng'), findsOneWidget);
    expect(t.widget<FilledButton>(key('quick-save')).onPressed, isNull);
    expect(repo.creates, isEmpty);
  });

  testWidgets('Reverse loan, unknown name and duplicate names require review',
      (t) async {
    final repo = _CountingRepo();
    await start(t, repo,
        participants: [...people, const BillParticipant('other', 'Bình')]);
    for (final text in ['Bình mượn 200k', 'Tú mượn 200k', 'Mượn Chi 200k']) {
      await enter(t, text);
      expect(t.widget<FilledButton>(key('quick-save')).onPressed, isNull,
          reason: text);
    }
    expect(find.textContaining('Chi không có phần hưởng'), findsOneWidget);
    await enter(t, 'Bình mượn 200k');
    await t.tap(key('person-other'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(key('quick-save')).onPressed, isNotNull);
    expect(repo.creates, isEmpty);
  });
  testWidgets(
      'Manual corrections survive parser changes and invalid percentages block confirmation',
      (t) async {
    final repo = _CountingRepo();
    await start(t, repo);
    await enter(t, 'Cafe 90k');
    await enter(t, 'Ăn trưa', 'quick-title');
    await enter(t, '100001', 'quick-amount');
    await enter(t, 'Lẩu 480k chia Bình Chi');
    expect(find.text('Ăn trưa'), findsOneWidget);
    expect(find.text('100001'), findsOneWidget);
    await t.ensureVisible(find.text('%'));
    await t.tap(find.text('%'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(key('quick-save')).onPressed, isNull);
    for (final id in [an, binh, chi]) {
      await enter(t, id == an ? '50' : '25', 'percent-$id');
    }
    expect(t.widget<FilledButton>(key('quick-save')).onPressed, isNotNull);
    await t.tap(key('quick-save'));
    await t.pumpAndSettle();
    expect(repo.currentBills.single.title, 'Ăn trưa');
    expect(repo.currentBills.single.items.single.splitMode, 'PERCENT');
  });

  testWidgets('Adjustments and payer selection match the posted debts',
      (t) async {
    final repo = _CountingRepo();
    await start(t, repo);
    await enter(t, 'Lẩu 480k chia Bình Chi');
    await enter(t, '100.001', 'quick-amount');
    Future<void> tapText(String text) async {
      final target = find.text(text);
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tapText('Tùy chọn');
    await tapText('Bình ứng');
    await enter(t, '100002', 'quick-discount');
    expect(t.widget<FilledButton>(key('quick-save')).onPressed, isNull);
    await enter(t, '2', 'quick-discount');
    await enter(t, '1', 'quick-fee');
    expect(find.text('An trả Bình'), findsOneWidget);
    expect(find.text('33.334 đ'), findsOneWidget);
    await t.tap(key('quick-save'));
    await t.pumpAndSettle();
    final b = repo.currentBills.single;
    expect(b.totalAmountVnd, 100000);
    expect(b.payerId, binh);
    expect({for (final o in b.obligations) o.debtorId: o.originalAmountVnd},
        {an: 33334, chi: 33333});
  });

  for (final step in ['create', 'before', 'confirm']) {
    test('Recover $step timeout without duplicating the loan', () async {
      final repo = _CountingRepo(step);
      final c = BillEditorController(repo, session, people, groups)
        ..title = 'Vay'
        ..scope = 'DIRECT'
        ..items = [
          item([binh])
        ];
      addTearDown(c.dispose);
      await c.submit(confirm: true);
      expect(c.uncertain, isNotNull);
      if (step != 'create') expect(c.saved!.id, repo.currentBills.single.id);
      await c.checkStatus();
      expect(c.confirmed!.obligations.single.originalAmountVnd, 100001);
      expect(repo.currentBills, hasLength(1));
      expect(repo.creates, hasLength(step == 'create' ? 2 : 1));
      expect(repo.confirms, hasLength(step == 'before' ? 2 : 1));
      expect(repo.creates.toSet(), hasLength(1));
      expect(repo.confirms.toSet(), hasLength(1));
      expect(repo.creates.first, isNot(repo.confirms.first));
    });
  }

  test(
      'Adjusted payer and amounts survive JSON and editing, old drafts default to zero',
      () async {
    final repo = _CountingRepo();
    final c = BillEditorController(repo, session, people, groups)
      ..scope = 'DIRECT'
      ..title = 'Lẩu'
      ..payerId = binh
      ..discountVnd = 2
      ..extraFeeVnd = 1
      ..items = [
        item([an, binh, chi])
      ];
    addTearDown(c.dispose);
    expect(c.consumed, {an: 33334, binh: 33333, chi: 33333});
    expect(CreateBillInput.fromJson(c.input.toJson()).payerId, binh);
    await c.submit(confirm: false);
    final json = c.saved!.toJson();
    expect(json['subtotal_vnd'], 100001);
    expect(BillDetail.fromJson(json).totalAmountVnd, 100000);
    final old = BillDetail.fromJson({...json}
      ..remove('subtotal_vnd')
      ..remove('discount_vnd')
      ..remove('extra_fee_vnd'));
    expect(old.subtotalVnd, old.totalAmountVnd);
    final edit = BillEditorController(repo, session, people, groups);
    addTearDown(edit.dispose);
    await edit.load(c.saved!.id);
    edit.title = 'Sửa';
    await edit.submit(confirm: true);
    final b = edit.confirmed!;
    expect(b.discountVnd, 2);
    expect(b.extraFeeVnd, 1);
    expect(b.obligations.every((o) => o.creditorId == binh), isTrue);
    expect(
        b.participantSummaries
            .map((s) => s.consumedVnd)
            .reduce((a, b) => a + b),
        100000);
    final stats = (await MockSearchStatsRepository(repo, ownerId: binh)
            .getMonthlyStats(b.purchaseDate.substring(0, 7)))
        .data;
    expect(stats.totalSpentVnd, 33333);
    expect(stats.byCategory.single.spentVnd, 33333);
    c.discountVnd = 100003;
    expect(c.canConfirm, isFalse);
    c.discountVnd = 0;
    c.scope = 'PERSONAL';
    c.items = [
      item([an])
    ];
    expect(c.canConfirm, isFalse);
    c.scope = 'GROUP';
    c.groupId = BillFixtures.groupId;
    c.payerId = 'outsider';
    expect(c.canConfirm, isFalse);
  });

  test('Guest DIRECT uses only SQLite and the net receivable survives reload',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final repo = GuestBillRepository(db);
    await repo.upsertParticipant('guest_02', 'Bình');
    final c = BillEditorController(
        repo,
        const SessionState(mode: AppMode.guestOffline),
        const [BillParticipant('guest_02', 'Bình')],
        const [])
      ..scope = 'DIRECT'
      ..title = 'Lẩu'
      ..discountVnd = 2
      ..extraFeeVnd = 1
      ..items = [
        item(['guest_02'])
      ];
    addTearDown(c.dispose);
    await c.submit(confirm: true);
    final saved =
        (await GuestBillRepository(db).getBillDetail(c.confirmed!.id)).data;
    expect(saved.totalAmountVnd, 100000);
    expect(saved.discountVnd, 2);
    expect(saved.extraFeeVnd, 1);
    expect(
        (await SqliteGuestSettlementRepository(db).getOverview())
            .myToReceiveVnd,
        100000);
    final stats =
        (await GuestSearchStatsRepository(db, guestOwnerId: 'guest_02')
                .getMonthlyStats(saved.purchaseDate.substring(0, 7)))
            .data;
    expect(stats.totalSpentVnd, 100000);
    expect(stats.byCategory.single.spentVnd, 100000);
    expect(stats.sourceBills.single.userConsumedVnd, 100000);
    expect(stats.recentMonths.last.totalSpentVnd, 100000);
  });
}

BillItemInput item(List<String> ids) => BillItemInput(
    name: 'Lẩu',
    unit: 'phần',
    unitPriceVnd: 100001,
    quantity: ExactQuantity.parse('1'),
    beneficiaryIds: ids);
