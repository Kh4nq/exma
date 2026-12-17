import 'dart:io';

import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_edit_line_screen.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_memory.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const guest = SessionState(mode: AppMode.guestOffline);
const personal = (namespace: 'guest:local', context: 'PERSONAL');
const source = ParsedReceiptItem(
    name: 'Cà phê O1',
    unit: 'ly',
    quantity: '2',
    unitPriceVnd: 15000,
    lineTotalVnd: 30000,
    suggestedCategoryCode: 'FOOD_DRINK',
    needsReview: false,
    reviewReasons: [],
    rawLine: 'Cà phê O1 2 x 15000');
BillItemInput edit(String name, ItemCategory category) => BillItemInput(
    name: name,
    unit: 'ly',
    quantity: ExactQuantity.parse('2'),
    unitPriceVnd: 15000,
    categoryCode: category);

OcrApplyPayload payload(String name, ItemCategory category) {
  final review = OcrReviewController(const OcrParseResult(
      schemaVersion: '1.0.0',
      status: OcrParseStatus.readyForReview,
      computedTotalVnd: 60000,
      items: [source, source]));
  review.remove(0);
  review.update(0, edit(name, category));
  return review.toApplyPayload();
}

class _Hints extends CorrectionMemory {
  _Hints() : super(ExmaLocalDb());
  @override
  Future<CorrectionHint> suggest(CorrectionScope scope, String name) async => (
        name: name == source.name ? 'Cà phê 01' : null,
        category: ItemCategory.shopping
      );
}

void main() {
  sqfliteFfiInit();
  late ExmaLocalDb db;
  late String path;
  late CorrectionMemory memory;
  BillEditorController editor() =>
      BillEditorController(GuestBillRepository(db), guest, [], [],
          memory: memory)
        ..title = 'Test';
  Future<BillEditorController> confirm(
      String name, ItemCategory category) async {
    final c = editor()..applyOcrPayload(payload(name, category));
    await c.submit(confirm: true);
    expect(c.confirmed?.status, BillStatus.confirmed, reason: c.error);
    return c;
  }

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('exma_memory_');
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    path = '${dir.path}/test.db';
    db = ExmaLocalDb(factory: databaseFactoryFfi, customPath: path);
    memory = CorrectionMemory(db);
  });

  test('Guest offline review -> apply -> draft -> reopen -> confirm -> restart',
      () async {
    final c = editor()
      ..applyOcrPayload(payload('Cà phê 01', ItemCategory.groceries));
    expect((await memory.suggest(personal, source.name!)).name, isNull);
    await c.submit(confirm: false);
    expect(c.saved!.status, BillStatus.draft);
    expect((await memory.suggest(personal, 'Cà phê 01')).category, isNull);
    expect((await memory.suggest(personal, source.name!)).name, isNull);
    await db.close();
    final reopened = editor();
    await reopened.load(c.saved!.id);
    expect(reopened.total, 30000);
    await reopened.submit(confirm: true);
    expect(reopened.confirmed?.totalAmountVnd, 30000, reason: reopened.error);
    await db.close();
    final next = CorrectionMemory(db);
    expect((await next.suggest(personal, ' CÀ   PHÊ o1 ')).name, 'Cà phê 01');
    expect((await next.suggest(personal, 'Cà phê 01')).category,
        ItemCategory.groceries);
    for (final other in ['Ca phe O1', 'Cà phê O2', 'Cà phê-O1']) {
      expect((await next.suggest(personal, other)).name, isNull);
    }
    expect(
        (await next.suggest(
                (namespace: 'guest:local', context: 'DIRECT'), source.name!))
            .name,
        isNull);
    expect(
        (await next.suggest(
                (namespace: 'user:u', context: 'PERSONAL'), source.name!))
            .name,
        isNull);
  });

  for (final index in [-1, 1, 2]) {
    test('ignore out-of-bounds correction $index and persist valid feedback',
        () async {
      final c = editor()..putItem(edit('Corrected', ItemCategory.shopping));
      await c.submit(confirm: true);
      const feedback = (ocrName: 'Raw', categoryEdited: true);
      await memory.save(guest, c.confirmed!, c.items, {
        index: feedback,
        0: feedback,
      });
      expect((await memory.suggest(personal, 'Raw')).name, 'Corrected');
    });
  }

  test('history bound retains the most recent confirmed corrections', () async {
    final sql = await db.database;
    final batch = sql.batch();
    for (var i = 0; i < CorrectionMemory.maxLines; i++) {
      batch.insert('ai_corrections', {
        'namespace': personal.namespace,
        'context': personal.context,
        'bill_id': 'old$i',
        'line': 0,
        'confirmed': 1,
        'version': 1,
        'ocr_key': 'old$i',
        'name': 'Item',
        'name_key': 'item'
      });
    }
    await batch.commit(noResult: true);
    await confirm('A', ItemCategory.shopping);
    expect((await sql.query('ai_corrections')),
        hasLength(CorrectionMemory.maxLines));
    expect((await memory.suggest(personal, 'old0')).name, isNull);
    expect((await memory.suggest(personal, source.name!)).name, 'A');
  });

  test('one vote per confirmed bill, abstain on conflict then recover',
      () async {
    final first = await confirm('A', ItemCategory.shopping);
    await memory.save(guest, first.confirmed!, first.items,
        {0: (ocrName: source.name, categoryEdited: true)});
    await confirm('B', ItemCategory.health);
    expect((await memory.suggest(personal, source.name!)).name, isNull);
    await confirm('A', ItemCategory.health);
    expect((await memory.suggest(personal, source.name!)).name, 'A');
    expect((await memory.suggest(personal, 'A')).category, isNull);
    await confirm('A', ItemCategory.shopping);
    expect(
        (await memory.suggest(personal, 'A')).category, ItemCategory.shopping);
  });

  test('no learning from deleted lines, cancelled or unconfirmed edits',
      () async {
    final c = editor()..applyOcrPayload(payload('Other', ItemCategory.travel));
    c.removeItem(0);
    c.putItem(edit('Tea', ItemCategory.shopping));
    await c.submit(confirm: true);
    expect(c.confirmed, isNotNull);
    expect((await memory.suggest(personal, source.name!)).name, isNull);
    expect((await memory.suggest(personal, 'Tea')).category, isNull);
  });

  test('AI4 manual feedback isolated by account, group and status', () async {
    final c = BillEditorController(
        MockBillRepository(ownerId: 'u', fixtures: const []),
        const SessionState(mode: AppMode.authenticated, userId: 'u'),
        [],
        const [
          BillGroup('g1', 'Group', [BillParticipant('u', 'User')])
        ],
        memory: memory)
      ..title = 'Bill'
      ..setScope('GROUP', group: 'g1');
    c.putItem(
        BillItemInput(
            name: 'Tea',
            unit: 'ly',
            unitPriceVnd: 7000,
            quantity: ExactQuantity.parse('1'),
            categoryCode: ItemCategory.health,
            beneficiaryIds: ['u']),
        categoryEdited: true);
    await c.submit(confirm: true);
    expect(c.confirmed, isNotNull, reason: c.error);
    expect((await memory.suggest(c.memoryScope!, 'Tea')).category,
        ItemCategory.health);
    for (final scope in [
      personal,
      (namespace: 'user:v', context: 'GROUP:g1'),
      (namespace: 'user:u', context: 'GROUP:g2')
    ]) {
      expect((await memory.suggest(scope, 'Tea')).category, isNull);
    }
  });

  testWidgets('future suggestions require explicit taps, never change money',
      (t) async {
    await t.pumpWidget(ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(guest),
          correctionMemoryProvider.overrideWithValue(_Hints())
        ],
        child: const MaterialApp(
            home: OcrEditLineScreen(item: source, memoryScope: personal))));
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    String field(String key) =>
        t.widget<TextField>(find.byKey(Key(key))).controller!.text;
    expect(field('ocr-name'), source.name);
    await t.tap(find.textContaining('Dùng tên đã sửa'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(field('ocr-name'), 'Cà phê 01');
    await t.tap(find.textContaining('Dùng phân loại đã sửa'));
    await t.pumpAndSettle();
    expect(field('ocr-price'), '15000');
    expect(field('ocr-quantity'), '2');
    expect(find.text('Mua sắm'), findsWidgets);
    await t.enterText(find.byKey(const Key('ocr-name')), 'Manual');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(field('ocr-name'), 'Manual');
  });

  for (final version in [1, 2]) {
    test('migrate v$version to v3 preserving old rows and images', () async {
      final old = await databaseFactoryFfi.openDatabase(path,
          options: OpenDatabaseOptions(
              version: version,
              onCreate: (d, v) async {
                await d.execute(
                    'CREATE TABLE guest_bills(id TEXT PRIMARY KEY,total_amount_vnd INTEGER${v == 2 ? ",currency_code TEXT,exchange_rate_to_vnd INTEGER" : ""})');
                await d.execute(
                    'CREATE TABLE guest_bill_items(id TEXT PRIMARY KEY${v == 2 ? ",split_mode TEXT" : ""})');
                await d.execute(
                    'CREATE TABLE guest_item_allocations(share_amount_vnd INTEGER${v == 2 ? ",split_weight INTEGER" : ""})');
                await d.execute(
                    'CREATE TABLE local_bill_images(scope_namespace TEXT,bill_id TEXT,local_file_path TEXT)');
                await d.execute(
                    'CREATE TABLE account_read_cache(user_id TEXT,payload_json TEXT)');
                await d.insert('guest_bills', {
                  'id': 'b',
                  'total_amount_vnd': 30000,
                  if (v == 2) ...{
                    'currency_code': 'USD',
                    'exchange_rate_to_vnd': 25000
                  }
                });
                await d.insert('guest_bill_items',
                    {'id': 'i', if (v == 2) 'split_mode': 'RATIO'});
                await d.insert('guest_item_allocations',
                    {'share_amount_vnd': 30000, if (v == 2) 'split_weight': 3});
                await d.insert('local_bill_images', {
                  'scope_namespace': 'guest:local',
                  'bill_id': 'b',
                  'local_file_path': 'old.jpg'
                });
                await d.insert('account_read_cache',
                    {'user_id': 'u', 'payload_json': '{}'});
              }));
      await old.close();
      final current = await db.database;
      expect(await current.getVersion(), ExmaLocalDb.schemaVersion);
      final bill = (await current.query('guest_bills')).single;
      expect(bill['total_amount_vnd'], 30000);
      expect(bill['currency_code'], version == 1 ? 'VND' : 'USD');
      expect(bill['exchange_rate_to_vnd'], version == 1 ? 1 : 25000);
      expect((await current.query('guest_bill_items')).single['split_mode'],
          version == 1 ? 'EQUAL' : 'RATIO');
      expect(
          (await current.query('guest_item_allocations'))
              .single['split_weight'],
          version == 1 ? null : 3);
      expect(
          await SqliteLocalBillImageStore(db)
              .getImagePath(scopeNamespace: 'guest:local', billId: 'b'),
          'old.jpg');
      expect((await current.query('account_read_cache')).single['payload_json'],
          '{}');
      expect(await current.query('ai_corrections'), isEmpty);
    });
  }
}
