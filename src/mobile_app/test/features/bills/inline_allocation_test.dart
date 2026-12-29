import 'dart:async';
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

import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';

const an = BillFixtures.an, binh = BillFixtures.binh, chi = BillFixtures.chi;
const people = [
  BillParticipant(an, 'An'),
  BillParticipant(binh, 'Bình'),
  BillParticipant(chi, 'Chi')
];
const groups = [BillGroup(BillFixtures.groupId, 'Nhà chung', people)];
const session =
    SessionState(mode: AppMode.authenticated, userId: an, displayName: 'An');

BillItemInput dish(String name, List<String> ids, {bool weighted = false}) =>
    BillItemInput(
        name: name,
        unit: 'phần',
        quantity: ExactQuantity.parse('1'),
        unitPriceVnd: 100001,
        beneficiaryIds: ids,
        splitMode: weighted ? 'PERCENT' : 'EQUAL',
        beneficiaryWeights: weighted ? {binh: 70, chi: 30} : const {});

class Cache implements BatchBeneficiarySuggester {
  int calls = 0;
  Completer<void>? pending;
  @override
  Future<BeneficiarySuggestion?> suggest(
          {required String itemName,
          required String scopeNamespace,
          String? groupId,
          required List<String> allowedParticipantIds}) =>
      throw StateError('Unexpected per-item query');
  @override
  Future<Map<int, BeneficiarySuggestion>> suggestBatch(
      {required List<String> itemNames,
      required String scopeNamespace,
      String? groupId,
      required List<String> allowedParticipantIds,
      List<String?>? categoryCodes}) async {
    calls++;
    await pending?.future;
    return {
      for (final i in itemNames.asMap().keys)
        i: const BeneficiarySuggestion(
            beneficiaryIds: [chi], matchCount: 3, reasonText: 'Lịch sử')
    };
  }
}

final sessionFeed = StateProvider<SessionState>((ref) => session);
final repoFeed = StateProvider<BillRepository>(
    (ref) => MockBillRepository(fixtures: const []));

Future<BillEditorController> start(WidgetTester t, Cache cache) async {
  t.view.physicalSize = const Size(360, 800);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 1.2;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router = createBillRouter(initialLocation: '/bills/new');
  addTearDown(router.dispose);
  await t.pumpWidget(ProviderScope(overrides: [
    billRouterProvider.overrideWithValue(router),
    billRepositoryProvider.overrideWith((ref) => ref.watch(repoFeed)),
    billSessionProvider.overrideWith((ref) => ref.watch(sessionFeed)),
    billGroupsProvider.overrideWithValue(groups),
    billParticipantsProvider.overrideWithValue(people),
    beneficiarySuggesterProvider.overrideWithValue(cache),
  ], child: const BillsApp()));
  await t.pumpAndSettle();
  final c = ProviderScope.containerOf(t.element(find.byType(BillsApp)))
      .read(billEditorProvider('new'));
  c
    ..title = 'Trưa'
    ..scope = 'DIRECT'
    ..items = [
      dish('Cơm', [an]),
      dish('Canh', [binh, chi], weighted: true),
      dish('Trà', [])
    ]
    ..step = 1
    ..changed();
  await t.pumpAndSettle();
  return c;
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Finder key(String s) => find.byKey(ValueKey(s));

class _GuardRepo extends MockBillRepository {
  _GuardRepo({this.swap = false, this.timeout = false})
      : super(fixtures: const []);
  final bool swap, timeout;
  final saved = Completer<void>(), release = Completer<void>();
  final reading = Completer<void>(), resumeRead = Completer<void>();
  int confirms = 0;
  BillDetail Function(BillDetail)? onRead;

  @override
  Future<BillDetail> createDraft(CreateBillInput input,
      {required String idempotencyKey}) async {
    if (swap) {
      input = CreateBillInput(
          title: input.title,
          purchaseDate: input.purchaseDate,
          scope: input.scope,
          items: [
            dish('Cơm', [chi]),
            dish('Canh', [binh])
          ]);
    }
    final draft =
        await super.createDraft(input, idempotencyKey: idempotencyKey);
    saved.complete();
    await release.future;
    return draft;
  }

  @override
  Future<DataEnvelope<BillDetail>> getBillDetail(String id) async {
    reading.complete();
    await resumeRead.future;
    final response = await super.getBillDetail(id);
    return DataEnvelope(data: onRead?.call(response.data) ?? response.data);
  }

  @override
  Future<BillDetail> confirmBill(String id,
      {required int expectedVersion, required String idempotencyKey}) async {
    confirms++;
    if (timeout && confirms == 1) {
      throw NetworkUncertainException(
          idempotencyKey: idempotencyKey,
          endpoint: '/bills/$id/confirm',
          message: 'timeout');
    }
    return super.confirmBill(id,
        expectedVersion: expectedVersion, idempotencyKey: idempotencyKey);
  }
}

BillEditorController _twoLines(BillRepository repo) =>
    BillEditorController(repo, session, people, groups)
      ..title = 'Trưa'
      ..scope = 'DIRECT'
      ..items = [
        dish('Cơm', [binh]),
        dish('Canh', [chi])
      ];

void main() {
  test('A disposed editor never confirms a delayed save', () async {
    final repo = _GuardRepo();
    final c = _twoLines(repo);
    final pending = c.submit(confirm: true);
    await repo.saved.future;
    c.dispose();
    repo.release.complete();
    await pending;
    expect(repo.confirms, 0);
    expect(repo.currentBills.single.status, BillStatus.draft);
  });

  testWidgets('Changing accounts while a save is pending stops confirmation',
      (t) async {
    final c = await start(t, Cache());
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final repo = _GuardRepo();
    container.read(repoFeed.notifier).state = repo;
    await t.pumpAndSettle();
    c.items = [
      dish('Cơm', [binh])
    ];
    final pending = c.submit(confirm: true);
    await t.pumpAndSettle();
    expect(repo.saved.isCompleted, isTrue);
    container.read(sessionFeed.notifier).state = const SessionState(
        mode: AppMode.authenticated, userId: binh, displayName: 'Bình');
    await t.pumpAndSettle();
    expect(c.disposed, isTrue);
    repo.release.complete();
    await pending;
    expect(repo.confirms, 0);
    expect(repo.currentBills.single.status, BillStatus.draft);
    expect(container.read(billEditorProvider('new')).items, isEmpty);
  });

  test('A late status read cannot trigger another confirm after disposal',
      () async {
    final repo = _GuardRepo(timeout: true)..release.complete();
    final c = _twoLines(repo);
    await c.submit(confirm: true);
    expect(c.uncertain, isNotNull);
    final pending = c.checkStatus();
    await repo.reading.future;
    c.dispose();
    repo.resumeRead.complete();
    await pending;
    expect(repo.confirms, 1);
    expect(repo.currentBills.single.status, BillStatus.draft);
  });

  test('Recovery rejects offsetting one-dong errors on individual lines',
      () async {
    final repo = _GuardRepo(timeout: true)
      ..release.complete()
      ..resumeRead.complete();
    final c = _twoLines(repo)
      ..items = [
        dish('Cơm', [binh, chi]),
        dish('Canh', [binh, chi])
      ];
    addTearDown(c.dispose);
    await c.submit(confirm: true);
    expect(c.uncertain, isNotNull);
    repo.onRead = (bill) {
      final json = bill.toJson();
      final lines = json['items'] as List;
      for (final (index, line) in lines.indexed) {
        // Keep the totals of each person and each line unchanged.
        final delta = index == 0 ? 1 : -1;
        line['allocations'][0]['share_amount_vnd'] += delta;
        line['allocations'][1]['share_amount_vnd'] -= delta;
      }
      return BillDetail.fromJson(json);
    };
    await c.checkStatus();
    expect(repo.confirms, 1);
    expect(c.error, contains('Phần chia món'));
    expect(c.saved!.status, BillStatus.draft);
    expect(c.confirmed, isNull);
  });

  test('Equal-priced items with swapped beneficiaries stay in draft', () async {
    final repo = _GuardRepo(swap: true)..release.complete();
    final c = _twoLines(repo);
    addTearDown(c.dispose);
    await c.submit(confirm: true);
    expect(c.error, contains('phần chia'));
    expect(c.saved!.status, BillStatus.draft);
    expect(repo.confirms, 0);
    expect(c.hasUnsavedChanges, isTrue);
  });

  testWidgets('A category-only edit warns before exit and survives saving',
      (t) async {
    final c = await start(t, Cache());
    await tap(t, key('save-draft'));
    expect(c.hasUnsavedChanges, isFalse);
    c.putItem(
        BillItemInput.fromJson(
            {...c.items.first.toJson(), 'category_code': 'FOOD_DRINK'}),
        index: 0,
        categoryEdited: true);
    expect(c.hasUnsavedChanges, isTrue);
    await t.pumpAndSettle();
    await tap(t, find.text('Quay lại'));
    await tap(t, find.text('Quay lại'));
    expect(find.text('Thoát không lưu?'), findsOneWidget);
    await tap(t, find.text('Ở lại'));
    await tap(t, key('save-draft'));
    expect(c.hasUnsavedChanges, isFalse);
    await c.load(c.saved!.id);
    expect(c.items.first.categoryCode, ItemCategory.foodDrink);
  });

  testWidgets(
      'Reconnect preserves the saved draft identity and split on the new bill route',
      (t) async {
    final c = await start(t, Cache());
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await tap(t, key('save-draft'));
    final id = c.saved!.id;
    container.read(sessionFeed.notifier).state =
        session.copyWith(isNetworkOffline: true);
    await t.pumpAndSettle();
    container.read(sessionFeed.notifier).state = session;
    container.read(repoFeed.notifier).state =
        MockBillRepository(fixtures: const []);
    await t.pumpAndSettle();
    final editor = container.read(billEditorProvider('new'));
    expect(editor.saved?.id, id);
    expect(editor.items[1].beneficiaryWeights, {binh: 70, chi: 30});
    expect(editor.step, 1);
  });

  test(
      'A group refresh cannot move a populated draft or restore a revoked member',
      () {
    final c =
        BillEditorController(MockBillRepository(), session, people, groups)
          ..setScope('GROUP', group: BillFixtures.groupId)
          ..title = 'Trưa'
          ..items = [
            dish('Cơm', [binh]),
            dish('Trà', [chi])
          ];
    addTearDown(c.dispose);
    final undo = c.removeItem(1)!;
    c.updateGroups(const [BillGroup('other', 'Khác', people)]);
    expect(c.groupId, BillFixtures.groupId);
    expect(c.canConfirm, isFalse);
    c.updateGroups(const [
      BillGroup(BillFixtures.groupId, 'Nhà chung',
          [BillParticipant(an, 'An'), BillParticipant(binh, 'Bình')])
    ]);
    undo();
    expect(c.items.single.name, 'Cơm');
    c.assignEqual(0, [chi]);
    expect(c.items.single.beneficiaryIds, [binh]);
  });

  test('Itemized OCR preserves manual weights and never adds the printed total',
      () {
    final c =
        BillEditorController(MockBillRepository(), session, people, groups)
          ..setScope('GROUP', group: BillFixtures.groupId)
          ..title = 'Trưa'
          ..items = [
            dish('Canh', [binh, chi], weighted: true)
          ]
          ..discountVnd = 2
          ..extraFeeVnd = 1;
    addTearDown(c.dispose);
    final p = OcrApplyPayload(
        preferredScope: 'GROUP',
        preferredGroupId: BillFixtures.groupId,
        printedTotalVnd: 300000,
        merchantGuess: 'Quán A',
        purchaseDateGuess: '2026-12-22',
        imagePath: 'original.jpg',
        items: [
          dish('Mới', [chi])
        ]);
    expect(c.applyOcrPayload(p), isTrue);
    expect(c.items.first.beneficiaryWeights, {binh: 70, chi: 30});
    expect(c.items.last.beneficiaryIds, [chi]);
    expect(c.total, 200001);
    expect((c.merchantName, c.purchaseDate, c.pendingImagePath),
        ('Quán A', '2026-12-22', 'original.jpg'));
    expect(
        c.applyOcrPayload(const OcrApplyPayload(
            items: [], quickTotalOnly: true, printedTotalVnd: 300000)),
        isFalse);
    expect(c.items, hasLength(2));
  });

  test('OCR needs consent before changing a populated group draft', () {
    final c =
        BillEditorController(MockBillRepository(), session, people, groups)
          ..setScope('DIRECT')
          ..payerId = binh
          ..items = [
            dish('Cơm', [binh])
          ];
    addTearDown(c.dispose);
    final p = OcrApplyPayload(items: [
      dish('Trà', [chi])
    ], preferredScope: 'GROUP', preferredGroupId: BillFixtures.groupId);
    expect(c.applyOcrPayload(p), isFalse);
    expect(c.payerId, binh);
    expect(c.items, hasLength(1));
    expect(c.applyOcrPayload(p, allowExistingScopeChange: true), isTrue);
    expect(c.payerId, isNull);
    expect(c.items, hasLength(2));
  });

  test(
      'Rounding and ratio match backend split_amount_vnd and allocate_bill_adjustments',
      () async {
    final c = BillEditorController(
        MockBillRepository(fixtures: const []), session, people, groups)
      ..setScope('GROUP', group: BillFixtures.groupId)
      ..title = 'Trưa'
      ..items = [
        dish('Cơm', [chi, binh, an])
      ]
      ..discountVnd = 1234
      ..extraFeeVnd = 567;
    addTearDown(c.dispose);
    expect(c.consumed, {an: 33112, binh: 33111, chi: 33111});
    c
      ..items = [
        BillItemInput(
            name: 'Cơm',
            unit: 'phần',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: 100001,
            beneficiaryIds: [binh, chi],
            splitMode: 'RATIO',
            beneficiaryWeights: {binh: 2, chi: 3})
      ]
      ..discountVnd = 2222
      ..extraFeeVnd = 987;
    expect(c.consumed, {an: 0, binh: 39506, chi: 59260});
    await c.submit(confirm: false);
    await c.load(c.saved!.id);
    expect(c.items.single.beneficiaryWeights, {binh: 2, chi: 3});
    expect(c.consumed, {an: 0, binh: 39506, chi: 59260});
  });

  testWidgets(
      'Quick OCR route seeds one editable total and retains the original image',
      (t) async {
    final router = createBillRouter(initialLocation: '/bills');
    addTearDown(router.dispose);
    final repo = MockBillRepository(fixtures: const []);
    await t.pumpWidget(ProviderScope(overrides: [
      billRouterProvider.overrideWithValue(router),
      billRepositoryProvider.overrideWithValue(repo),
      billSessionProvider.overrideWithValue(session),
      billGroupsProvider.overrideWithValue(groups),
      billParticipantsProvider.overrideWithValue(people),
    ], child: const BillsApp()));
    await t.pumpAndSettle();
    const payload = OcrApplyPayload(
        items: [],
        quickTotalOnly: true,
        printedTotalVnd: 98765,
        merchantGuess: 'Quán A',
        purchaseDateGuess: '2026-12-22',
        imagePath: 'original.jpg',
        preferredScope: 'GROUP',
        preferredGroupId: BillFixtures.groupId);
    router.go('/bills/quick',
        extra: (namespace: session.scopeNamespace, payload: payload));
    await t.pumpAndSettle();
    final c = ProviderScope.containerOf(t.element(find.byType(BillsApp)))
        .read(quickEditorProvider);
    expect(c.items.single.lineTotalVnd, 98765);
    expect(c.groupId, BillFixtures.groupId);
    expect(c.items.single.beneficiaryIds, [an, binh, chi]);
    expect((c.title, c.purchaseDate, c.pendingImagePath),
        ('Quán A', '2026-12-22', 'original.jpg'));
    await t.enterText(key('quick-amount'), '90000');
    await t.pumpAndSettle();
    expect(c.items.single.lineTotalVnd, 90000);
    expect(repo.currentBills, isEmpty);
  });

  test('Quick OCR rejects partial, mixed, invalid or inaccessible receipts',
      () {
    final c =
        BillEditorController(MockBillRepository(), session, people, groups);
    addTearDown(c.dispose);
    for (final payload in [
      const OcrApplyPayload(items: [], quickTotalOnly: true),
      const OcrApplyPayload(
          items: [], quickTotalOnly: true, printedTotalVnd: 0),
      const OcrApplyPayload(
          items: [],
          quickTotalOnly: true,
          printedTotalVnd: 1,
          preferredScope: 'GROUP',
          preferredGroupId: 'unknown'),
      OcrApplyPayload(items: [
        dish('Trà', [an])
      ], quickTotalOnly: true, printedTotalVnd: 100),
    ]) {
      expect(c.seedQuickTotal(payload), isFalse);
      expect(c.title, isEmpty);
      expect(c.items, isEmpty);
    }
  });

  testWidgets(
      'Inline choices survive back, undo restores the exact weighted row',
      (t) async {
    final c = await start(t, Cache());
    await tap(t, key('inline-0-$binh'));
    expect(c.items.first.beneficiaryIds, [an, binh]);
    await tap(t, key('inline-0-$an'));
    expect(c.items.first.beneficiaryIds, [binh]);
    await tap(t, find.byTooltip('Xóa Canh'));
    expect(c.items.map((i) => i.name), ['Cơm', 'Trà']);
    await tap(t, find.text('Hoàn tác'));
    expect(c.items[1].beneficiaryWeights, {binh: 70, chi: 30});
    await tap(t, find.text('Quay lại'));
    expect(c.step, 0);
    await tap(t, key('next-step'));
    expect(c.items.first.beneficiaryIds, [binh]);
    expect(c.items[1].splitMode, 'PERCENT');
  });

  testWidgets(
      'Batch suggestion is opt-in and leaves manual allocations untouched',
      (t) async {
    final cache = Cache();
    final c = await start(t, cache);
    await tap(t, key('suggest-items'));
    expect(cache.calls, 1);
    expect(c.items.last.beneficiaryIds, isEmpty);
    await tap(t, key('apply-suggestion-2'));
    expect(c.items.last.beneficiaryIds, [chi]);
    expect(c.items.first.beneficiaryIds, [an]);
    expect(c.items[1].beneficiaryWeights, {binh: 70, chi: 30});
  });

  testWidgets(
      'Group payer outside beneficiaries with adjustments and foreign prices survives draft reload',
      (t) async {
    final c = await start(t, Cache());
    c
      ..setScope('GROUP', group: BillFixtures.groupId)
      ..items = [
        dish('Canh', [binh, chi], weighted: true)
      ]
      ..setCurrency('USD', defaultRate: 25000)
      ..step = 0
      ..changed();
    await t.pumpAndSettle();
    await tap(t, key('bill-adjustments'));
    await tap(t, key('payer-$chi'));
    expect(c.effectivePayerId, chi);
    await tap(t, key('payer-$an'));
    await t.enterText(key('bill-discount'), '2');
    await t.enterText(key('bill-fee'), '1');
    await t.pumpAndSettle();
    expect(c.total, 100000);
    final preview = c.consumed;
    expect(preview, {binh: 70000, chi: 30000, an: 0});
    await tap(t, find.text('Lưu bản nháp'));
    await c.load(c.saved!.id);
    await t.pumpAndSettle();
    expect(c.currencyCode, 'USD');
    expect(c.exchangeRateToVnd, 25000);
    expect(c.items.single.beneficiaryWeights, {binh: 70, chi: 30});
    expect(c.consumed, preview);
    await c.submit(confirm: true);
    expect({
      for (final p in c.confirmed!.participantSummaries) p.userId: p.consumedVnd
    }, preview);
  });

  testWidgets('A delayed batch cannot override a manual assignment', (t) async {
    final cache = Cache()..pending = Completer<void>();
    final c = await start(t, cache);
    await tap(t, key('suggest-items'));
    await tap(t, key('inline-2-$binh'));
    cache.pending!.complete();
    await t.pumpAndSettle();
    expect(c.items.last.beneficiaryIds, [binh]);
    expect(key('apply-suggestion-2'), findsNothing);
    expect(cache.calls, 1);
  });

  test(
      'Undo in personal scope preserves the original percentage split and is single-use',
      () {
    final c =
        BillEditorController(MockBillRepository(), session, people, groups)
          ..scope = 'DIRECT'
          ..items = [
            dish('Canh', [binh, chi], weighted: true),
            dish('Cơm', [an])
          ];
    addTearDown(c.dispose);
    c.setScope('PERSONAL');
    final undo = c.removeItem(0)!;
    undo();
    undo();
    c.setScope('DIRECT');
    expect(c.items, hasLength(2));
    expect(c.items.first.beneficiaryWeights, {binh: 70, chi: 30});
    final stale = c.removeItem(0)!;
    c.setScope('GROUP', group: BillFixtures.groupId);
    stale();
    expect(c.items.single.name, 'Cơm');
  });

  test('Changing group removes outsiders and resets payer', () {
    final c = BillEditorController(MockBillRepository(), session, people, [
      ...groups,
      const BillGroup('other', 'Khác',
          [BillParticipant(an, 'An'), BillParticipant(chi, 'Chi')])
    ]);
    addTearDown(c.dispose);
    c
      ..setScope('GROUP', group: BillFixtures.groupId)
      ..payerId = binh
      ..items = [
        dish('Canh', [binh, chi], weighted: true)
      ]
      ..setScope('GROUP', group: 'other');
    expect(c.effectivePayerId, an);
    expect(c.items.single.beneficiaryIds, [chi]);
    expect(c.items.single.splitMode, 'EQUAL');
  });
}
