import 'dart:async';

import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/ocr/domain/receipt_currency.dart';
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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../features/ocr/ocr_flow_test.dart' show FakePicker;

const guest = SessionState(mode: AppMode.guestOffline);

class _Engine implements OcrEngine {
  String? receipt;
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
          fullText: receipt ?? (path.endsWith('fx') ? '$line USD' : line),
          lines: receipt?.split('\n') ?? [line],
          elapsedMs: 1);
    } finally {
      active--;
    }
  }
}

class _SpyRepo extends MockBillRepository {
  _SpyRepo([String owner = 'guest_0001'])
      : super(fixtures: const [], ownerId: owner);
  Completer<void>? saving;
  final keys = <String>[];
  bool loseResponse = false;
  bool wrongOwner = false;
  @override
  Future<BillDetail> createDraft(CreateBillInput input,
      {required String idempotencyKey}) async {
    keys.add(idempotencyKey);
    await saving?.future;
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
  const auth = SessionState(mode: AppMode.authenticated, userId: 'user');
  final pick = find.byKey(const Key('ocr-batch'));
  Future<ProviderContainer> open(
    WidgetTester t, {
    String location = '/bills/new?ocr=1',
    SessionState session = guest,
    bool supported = true,
    bool startBatch = true,
    List<String> paths = const ['a', 'b'],
  }) async {
    if (session.isAuthenticated) repo = _SpyRepo(session.userId!);
    final router =
        createBillRouter(initialLocation: location, session: session);
    addTearDown(router.dispose);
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
      billRouterProvider.overrideWithValue(router),
      billGroupsProvider.overrideWithValue(const []),
      billParticipantsProvider.overrideWithValue(const []),
      receiptImagePickerProvider.overrideWithValue(FakePicker()),
      receiptPhotoOcrSupportedProvider.overrideWithValue(supported),
      pickBatchProvider.overrideWithValue(() async => paths),
      identity.overrideWith((ref) => session),
      billSessionProvider.overrideWith((ref) => ref.watch(identity)),
      ocrEngineProvider.overrideWithValue(engine),
      receiptParserProvider.overrideWithValue(parser),
      billRepositoryProvider.overrideWithValue(repo),
      localBillImageStoreProvider.overrideWithValue(images),
      correctionMemoryProvider.overrideWithValue(null),
    ], child: MaterialApp.router(routerConfig: router)));
    await t.pumpAndSettle();
    final container = ProviderScope.containerOf(
        t.element(find.byType(MaterialApp)),
        listen: false);
    if (!startBatch) return container;
    await t.ensureVisible(pick);
    await t.tap(pick);
    await t.pumpAndSettle();
    return container;
  }

  Future<void> press(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  for (final scope in ['PERSONAL', 'GROUP', 'DIRECT']) {
    testWidgets('batch entry for new $scope', (t) async {
      await open(t,
          session: auth,
          location: '/bills/new?scope=$scope&ocr=1',
          startBatch: false);
      expect(find.text('Chọn từ thư viện'), findsOneWidget);
      expect(pick, scope == 'PERSONAL' ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('existing draft keeps single image only', (t) async {
    final c = BillEditorController(repo, guest, [], [])..title = 'Draft';
    await c.submit(confirm: false);
    await open(t, location: '/bills/${c.saved!.id}/edit', startBatch: false);
    await press(t, find.byKey(const Key('step0-scan-receipt')));
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
    expect(pick, findsNothing);
  });

  testWidgets('manual input in a new personal editor disables batch',
      (t) async {
    await open(t, location: '/bills/new', startBatch: false);
    await t.enterText(find.byKey(const Key('bill-title')), 'Keep this');
    await press(t, find.byKey(const Key('step0-scan-receipt')));
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
    expect(pick, findsNothing);
  });

  testWidgets('direct URL cannot assert a clean editor', (t) async {
    await open(t, location: '/bills/new/ocr', startBatch: false);
    expect(find.byType(OcrScanScreen), findsOneWidget);
    expect(pick, findsNothing);
  });

  testWidgets('cannot leave pasted text behind for a batch', (t) async {
    await open(t, startBatch: false);
    await press(t, find.byKey(const Key('ocr-toggle-paste-text')));
    final field = find.byKey(const Key('ocr-paste-text-field'));
    await t.enterText(field, 'Tea 1 x 20000 20000');
    await t.pump();
    expect(pick, findsNothing);
    await t.enterText(field, '');
    await t.pump();
    expect(pick, findsOneWidget);
  });

  testWidgets('Done without saved drafts warns and returns to scanner',
      (t) async {
    await open(t);
    await press(t, find.text('Xong'));
    await press(t, find.text('Đóng'));
    expect(pick, findsOneWidget);
    expect(repo.keys, isEmpty);
  });

  testWidgets('expired session cannot start a batch', (t) async {
    await open(t,
        session: auth.copyWith(sessionExpired: true), startBatch: false);
    expect(pick, findsNothing);
  });

  testWidgets('unsupported platform retains paste without batch', (t) async {
    await open(t, supported: false, startBatch: false);
    expect(find.byKey(const Key('ocr-paste-text-field')), findsOneWidget);
    expect(pick, findsNothing);
  });

  for (final path in ['photo', 'paste', 'batch']) {
    for (final foreign in [true, false]) {
      testWidgets('$path handles foreign=$foreign before VND confirmation',
          (t) async {
        engine.receipt = foreign
            ? 'Coffee 1 x 12 12 USD'
            : 'Coffee 1 x 20000 20000\nTổng 20000 VND\nAccept USD';
        await open(t, startBatch: path == 'batch', paths: ['a']);
        if (path == 'photo') await press(t, find.text('Chọn từ thư viện'));
        if (path == 'paste') {
          await press(t, find.byKey(const Key('ocr-toggle-paste-text')));
          await t.enterText(
              find.byKey(const Key('ocr-paste-text-field')), engine.receipt!);
          await press(t, find.byKey(const Key('ocr-parse-text-submit')));
        }
        if (path == 'batch' && !foreign) await press(t, find.text('Rà soát'));
        expect(find.text(foreignReceiptWarning),
            foreign ? findsOneWidget : findsNothing);
        if (!foreign) {
          expect(find.textContaining('chưa rõ loại tiền'), findsOneWidget);
          expect(find.textContaining('Xác nhận'), findsWidgets);
        }
        expect(repo.keys, isEmpty);
      });
    }
  }

  for (final session in [guest, auth]) {
    testWidgets('Done opens refreshed vault after saving in ${session.mode}',
        (t) async {
      final container = await open(t,
          session: session, paths: session.isGuest ? ['a', 'b'] : ['a']);
      expect((await container.read(billListProvider.future)).data, isEmpty);
      await press(t, find.text('Rà soát').first);
      repo.saving = Completer();
      await press(t, find.byKey(const Key('ocr-apply')));
      expect(
          t
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Xong'))
              .onPressed,
          isNull);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(OcrBatchScreen), findsOneWidget);
      repo.saving!.complete();
      await t.pumpAndSettle();
      await press(t, find.text('Xong'));
      if (session.isGuest) {
        await press(t, find.text('Ở lại'));
        expect(find.textContaining('Đã lưu nháp'), findsOneWidget);
        await press(t, find.text('Xong'));
        await press(t, find.text('Đóng'));
      }
      final router = container.read(billRouterProvider);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/bills');
      expect(router.canPop(), isFalse);
      expect((await container.read(billListProvider.future)).data.single.status,
          BillStatus.draft);
      expect(repo.keys, hasLength(1));
    });
  }
  testWidgets('back after save returns to scanner and keeps draft', (t) async {
    await open(t, paths: ['a']);
    await press(t, find.text('Rà soát'));
    await press(t, find.byKey(const Key('ocr-apply')));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(pick, findsOneWidget);
    expect(images.paths, hasLength(1));
  });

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
