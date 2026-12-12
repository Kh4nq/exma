import 'dart:async';

import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/local_bill_image_store.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_batch_controller.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_batch_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_memory.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const guest = SessionState(mode: AppMode.guestOffline);

class _Engine implements OcrEngine {
  final paths = <String>[];
  int active = 0;
  int peak = 0;
  Completer<void>? gate;
  bool fail = true;
  @override
  Future<OcrRawResult> recognizeImage(String path) async {
    paths.add(path);
    active++;
    if (active > peak) peak = active;
    try {
      await gate?.future;
      if (fail && path.endsWith('bad')) throw const FormatException();
      final line =
          path.endsWith('a') ? 'Tea 1 x 30000 30000' : 'Coffee 1 x 20000 20000';
      return OcrRawResult(
          success: true,
          fullText: path.endsWith('fx') ? '$line USD' : line,
          lines: [line],
          elapsedMs: 1);
    } finally {
      active--;
    }
  }
}

class _SpyRepo extends MockBillRepository {
  _SpyRepo() : super(fixtures: const [], ownerId: 'guest_0001');
  final keys = <String>[];
  bool loseResponse = false;
  bool wrongOwner = false;
  @override
  Future<BillDetail> createDraft(CreateBillInput input,
      {required String idempotencyKey}) async {
    keys.add(idempotencyKey);
    final saved =
        await super.createDraft(input, idempotencyKey: idempotencyKey);
    if (wrongOwner)
      return BillDetail.fromJson({...saved.toJson(), 'owner_id': 'other'});
    if (loseResponse) {
      loseResponse = false;
      throw NetworkUncertainException(
          idempotencyKey: idempotencyKey, endpoint: '/bills', message: 'lost');
    }
    return saved;
  }
}

class _Images implements LocalBillImageStore {
  bool fail = false;
  final paths = <String, String>{};
  @override
  Future<void> attachImage(
      {required String scopeNamespace,
      required String billId,
      required String localFilePath}) async {
    if (fail) throw StateError('storage full');
    paths[billId] = localFilePath;
  }

  @override
  Future<String?> getImagePath(
          {required String scopeNamespace, required String billId}) async =>
      paths[billId];
  @override
  Future<void> removeImage(
      {required String scopeNamespace, required String billId}) async {
    paths.remove(billId);
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late _Engine engine;
  late _SpyRepo repo;
  late _Images images;
  late List<String> dropped;
  final parser = LayoutReceiptParser(classifier: StubCategoryClassifier());
  setUp(() {
    engine = _Engine();
    repo = _SpyRepo();
    images = _Images();
    dropped = [];
  });
  OcrBatchController queue(List<String> paths,
          {BillRepository? repository, LocalBillImageStore? store}) =>
      OcrBatchController(
          paths: paths,
          engine: engine,
          parser: parser,
          prepare: (p) async => (
                originalPath: 'private/$p',
                ocrPath: 'cache/$p',
                corrected: true
              ),
          discard: (p) async => dropped.add(p),
          newEditor: () => BillEditorController(
              repository ?? repo, guest, [], [],
              imageStore: store ?? images));

  test(
      'independent Guest SQLite drafts, one failed image, retry, double tap, no confirm',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final vault = GuestBillRepository(db);
    final store = SqliteLocalBillImageStore(db);
    final q = queue(['a', 'bad', 'b', 'a'], repository: vault, store: store);
    await q.run();
    expect(q.entries.map((e) => e.stage),
        [ScanStage.ready, ScanStage.failed, ScanStage.ready]);
    expect(q.completed, 3);
    expect(engine.peak, 1);
    expect((await vault.listBills(const BillFilter())).data, isEmpty);
    final a = q.entries.first;
    final b = q.entries.last;
    expect(a.review!.computedTotalVnd, 30000);
    expect(b.review!.computedTotalVnd, 20000);
    engine.fail = false;
    await q.retry(q.entries[1]);
    expect(q.entries[1].stage, ScanStage.ready);
    q.skip(q.entries[1]);
    await Future.wait([q.save(a), q.save(a)]);
    await q.save(a);
    await q.save(b);
    expect(a.draftId, isNot(equals(b.draftId)));
    expect((await vault.listBills(const BillFilter())).data, hasLength(2));
    for (final e in [a, b]) {
      final saved = (await vault.getBillDetail(e.draftId!)).data;
      expect(saved.status, BillStatus.draft);
      expect(saved.totalAmountVnd, e == a ? 30000 : 20000);
      expect(
          await store.getImagePath(
              scopeNamespace: guest.scopeNamespace, billId: saved.id),
          'private/${e.path}');
      expect(
          await store.getImagePath(
              scopeNamespace: 'user:other', billId: saved.id),
          isNull);
    }
    q.dispose();
    expect(dropped,
        containsAll(['cache/a', 'cache/b', 'cache/bad', 'private/bad']));
    expect(dropped, isNot(contains('private/a')));
    expect(dropped, isNot(contains('private/b')));
  });

  test('Guest cannot leave a duplicate when hydration fails after insert',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final sql = await db.database;
    // Inject a bad read only in this ephemeral fixture.
    await sql.execute(
        """CREATE TRIGGER invalid_result AFTER INSERT ON guest_bill_items
      BEGIN UPDATE guest_bill_items SET category_code='INVALID' WHERE id=new.id; END""");
    final q = queue(['a'],
        repository: GuestBillRepository(db),
        store: SqliteLocalBillImageStore(db));
    await q.run();
    final e = q.entries.single;
    await q.save(e);
    expect(e.stage, ScanStage.saveFailed);
    expect(await sql.query('guest_bills'), isEmpty);
    await sql.execute('DROP TRIGGER invalid_result');
    await q.save(e);
    expect(e.stage, ScanStage.saved);
    expect(await sql.query('guest_bills'), hasLength(1));
    q.dispose();
  });

  test('retry a reviewed image clears edits and keeps other results', () async {
    final q = queue(['a', 'b']);
    await q.run();
    final other = q.entries.last.review;
    q.entries.first.review!.remove(0);
    await q.retry(q.entries.first);
    expect(q.entries.first.review!.computedTotalVnd, 30000);
    expect(q.entries.last.review, same(other));
    expect(dropped, contains('private/a'));
    q.dispose();
  });

  test('wrong-account response never receives the photo', () async {
    repo.wrongOwner = true;
    final q = queue(['a']);
    await q.run();
    await q.save(q.entries.single);
    expect(q.entries.single.stage, ScanStage.saveFailed);
    expect(images.paths, isEmpty);
    q.dispose();
  });

  test('cancel in flight drains late result, retry only selected row',
      () async {
    final q = queue(['a', 'b']);
    engine.gate = Completer();
    final future = q.run();
    await Future<void>.delayed(Duration.zero);
    expect(engine.paths, ['cache/a']);
    q.cancel();
    engine.gate!.complete();
    await future;
    expect(
        q.entries
            .every((e) => e.stage == ScanStage.cancelled && e.review == null),
        isTrue);
    expect(dropped, containsAll(['cache/a', 'private/a']));
    await q.retry(q.entries.last);
    expect(engine.paths, ['cache/a', 'cache/b']);
    expect(q.entries.last.review!.computedTotalVnd, 20000);
    q.dispose();
    expect(dropped, contains('private/b'));
  });

  test('session disposal drops current image and never starts another',
      () async {
    final q = queue(['a', 'b']);
    engine.gate = Completer();
    final future = q.run();
    await Future<void>.delayed(Duration.zero);
    q.dispose();
    engine.gate!.complete();
    await future;
    expect(engine.paths, ['cache/a']);
    expect(dropped, containsAll(['cache/a', 'private/a']));
    expect(repo.keys, isEmpty);
  });

  test('lost response reuses key and attachment retry does not create again',
      () async {
    final q = queue(['a', 'fx']);
    repo.loseResponse = true;
    images.fail = true;
    await q.run();
    final e = q.entries.first;
    expect(q.entries.last.stage, ScanStage.failed);
    await q.save(e);
    expect(e.stage, ScanStage.saveFailed);
    await q.save(e);
    expect(e.stage, ScanStage.saveFailed);
    expect(repo.keys, hasLength(2));
    expect(repo.keys.toSet(), hasLength(1));
    images.fail = false;
    await q.save(e);
    expect(e.stage, ScanStage.saved);
    expect(repo.keys, hasLength(2));
    expect(images.paths[e.draftId], 'private/a');
    expect((await repo.listBills(const BillFilter())).data, hasLength(1));
    q.dispose();
  });

  test('batch size bounded before preparing any input', () {
    expect(() => queue(List.generate(11, (i) => '$i')), throwsArgumentError);
    expect(engine.paths, isEmpty);
  });
  final identity = StateProvider<SessionState>((ref) => guest);
  Future<ProviderContainer> open(WidgetTester t) async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(receiptMlKitChannel,
        (call) async {
      final path = call.arguments['path'];
      if (call.method == 'retainOriginal') return 'private/$path';
      if (call.method == 'correctImage')
        return {'corrected': true, 'path': 'cache/$path'};
      if (call.method == 'discardImages')
        dropped.addAll((call.arguments['paths'] as List).cast<String>());
      return null;
    });
    addTearDown(() => binding.defaultBinaryMessenger
        .setMockMethodCallHandler(receiptMlKitChannel, null));
    t.view.physicalSize = const Size(380, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(ProviderScope(overrides: [
      isMockOcrProvider.overrideWithValue(false),
      receiptPhotoOcrSupportedProvider.overrideWithValue(true),
      pickBatchProvider.overrideWithValue(() async => ['a', 'b']),
      billSessionProvider.overrideWith((ref) => ref.watch(identity)),
      ocrEngineProvider.overrideWithValue(engine),
      receiptParserProvider.overrideWithValue(parser),
      billRepositoryProvider.overrideWithValue(repo),
      localBillImageStoreProvider.overrideWithValue(images),
      correctionMemoryProvider.overrideWithValue(null),
    ], child: const MaterialApp(home: OcrScanScreen())));
    await t.pumpAndSettle();
    final container = ProviderScope.containerOf(
        t.element(find.byType(OcrScanScreen)),
        listen: false);
    final pick = find.byKey(const Key('ocr-batch'));
    await t.ensureVisible(pick);
    await t.tap(pick);
    await t.pumpAndSettle();
    return container;
  }

  testWidgets('Android batch review edits only one entry and saves one draft',
      (t) async {
    await open(t);
    expect(find.text('Rà soát'), findsNWidgets(2));
    await t.tap(find.text('Rà soát').first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Sửa dòng OCR 1'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('ocr-name')), 'Manual');
    await t.tap(find.byKey(const Key('ocr-save-line')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('ocr-apply')));
    await t.pumpAndSettle();
    expect(find.textContaining('Ảnh 1 · Đã lưu nháp'), findsOneWidget);
    expect(images.paths.values, ['private/a']);
    final draft = (await repo.listBills(const BillFilter())).data.single;
    expect(draft.items.single.name, 'Manual');
    expect(draft.status, BillStatus.draft);
    await t.tap(find.text('Rà soát'));
    await t.pumpAndSettle();
    expect(find.text('Manual'), findsNothing);
    expect(find.textContaining('Coffee'), findsWidgets);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  });

  testWidgets('account change removes the pending batch and late OCR',
      (t) async {
    engine.gate = Completer();
    final container = await open(t);
    expect(find.byType(OcrBatchScreen), findsOneWidget);
    container.read(identity.notifier).state =
        const SessionState(mode: AppMode.authenticated, userId: 'other');
    await t.pumpAndSettle();
    engine.gate!.complete();
    await t.pumpAndSettle();
    expect(find.byType(OcrBatchScreen), findsNothing);
    expect(dropped, contains('private/a'));
    expect(repo.keys, isEmpty);
  });
}
