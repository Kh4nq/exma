import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/data/mock_ocr_service.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_picker.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/receipt_image_screen.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';

const _writeTestScreenshots = bool.fromEnvironment(
  'EXMA_WRITE_TEST_SCREENSHOTS',
  defaultValue: false,
);

class FixtureBundle extends CachingAssetBundle {
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

class FakePicker implements ReceiptImagePicker {
  final Object? error;
  final String? path;
  final calls = <ImageSource>[];
  FakePicker({this.error, this.path = 'local-receipt.jpg'});
  @override
  Future<String?> pickImage(ImageSource source) async {
    calls.add(source);
    if (error != null) throw error!;
    return path;
  }
}

class _PreviewPicker extends CorrectingReceiptImagePicker {
  _PreviewPicker() : super(sourcePicker: FakePicker());
  final kept = <bool>[];

  @override
  ReceiptImageSelection get lastSelection =>
      (originalPath: 'original.jpg', ocrPath: 'corrected.jpg', corrected: true);

  @override
  Future<String> pickImage(ImageSource source) async => lastSelection.ocrPath;

  @override
  Future<void> discard(ReceiptImageSelection selection,
      {bool keepOriginal = false}) async {
    kept.add(keepOriginal);
  }
}

class _TextEngine implements OcrEngine {
  final String text;
  const _TextEngine(this.text);

  @override
  Future<OcrRawResult> recognizeImage(String localFilePath) async =>
      OcrRawResult(
        success: true,
        fullText: text,
        lines: text.split('\n'),
        elapsedMs: 1,
      );
}

class SpyRepo extends MockBillRepository {
  int creates = 0, confirms = 0, updates = 0;
  @override
  Future<BillDetail> createDraft(CreateBillInput input,
      {required String idempotencyKey}) {
    creates++;
    return super.createDraft(input, idempotencyKey: idempotencyKey);
  }

  @override
  Future<BillDetail> updateDraft(String id, UpdateBillInput input,
      {required String idempotencyKey}) {
    updates++;
    return super.updateDraft(id, input, idempotencyKey: idempotencyKey);
  }

  @override
  Future<BillDetail> confirmBill(String id,
      {required int expectedVersion, required String idempotencyKey}) {
    confirms++;
    return super.confirmBill(id,
        expectedVersion: expectedVersion, idempotencyKey: idempotencyKey);
  }
}

Future<ProviderContainer> start(WidgetTester t,
    {MockOcrScenario scenario = MockOcrScenario.totalMismatch,
    FakePicker? picker,
    String? photoText,
    SpyRepo? repo,
    String? draftId}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router = createBillRouter(
      initialLocation: draftId == null ? '/bills/new' : '/bills/$draftId/edit');
  addTearDown(router.dispose);
  await t.pumpWidget(ProviderScope(overrides: [
    billRouterProvider.overrideWithValue(router),
    billRepositoryProvider.overrideWithValue(repo ?? SpyRepo()),
    billSessionProvider.overrideWithValue(const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An')),
    billParticipantsProvider.overrideWithValue(const [
      BillParticipant(BillFixtures.an, 'An'),
      BillParticipant(BillFixtures.binh, 'Bình'),
      BillParticipant(BillFixtures.chi, 'Chi')
    ]),
    billGroupsProvider.overrideWithValue(const [
      BillGroup(BillFixtures.groupId, 'Nhà chung', [
        BillParticipant(BillFixtures.an, 'An'),
        BillParticipant(BillFixtures.binh, 'Bình'),
        BillParticipant(BillFixtures.chi, 'Chi')
      ])
    ]),
    mockOcrScenarioProvider.overrideWith((ref) => scenario),
    mockOcrServiceProvider.overrideWith((ref) => MockOcrService(
        scenario: ref.watch(mockOcrScenarioProvider), bundle: FixtureBundle())),
    receiptImagePickerProvider.overrideWithValue(picker ?? FakePicker()),
    if (photoText != null) ...[
      ocrEngineProvider.overrideWithValue(_TextEngine(photoText)),
      receiptParserProvider.overrideWithValue(const LayoutReceiptParser()),
    ],
  ], child: const RepaintBoundary(key: Key('ocr-preview'), child: BillsApp())));
  await t.pumpAndSettle();
  final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
  final c = container.read(billEditorProvider(draftId ?? 'new'));
  if (draftId == null) {
    c.title = 'Bữa tối nhà mình';
    c.setScope('DIRECT');
  }
  c.step = 1;
  c.changed();
  await t.pumpAndSettle();
  return container;
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.pump();
  if (f.evaluate().isEmpty && find.byType(Scrollable).evaluate().isNotEmpty) {
    await t.scrollUntilVisible(
      f,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
  }
  final target = f.first;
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

Future<void> scan(WidgetTester t, {String source = 'Dùng ảnh mẫu'}) async {
  await tap(t, find.byKey(const Key('scan-receipt')));
  await tap(t, find.text(source));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('AI13-A', () {
    final totalField = find.byKey(const Key('ocr-quick-total-input'));
    final quick = find.byKey(const Key('ocr-quick-total'));
    for (final accept in [true, false]) {
      testWidgets(
          'opt-in scan transfers the original only on acceptance ($accept)',
          (t) async {
        final picker = _PreviewPicker();
        final results = <OcrApplyPayload?>[];
        await t.pumpWidget(ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
                const SessionState(mode: AppMode.guestOffline)),
            receiptImagePickerProvider.overrideWithValue(picker),
            ocrEngineProvider.overrideWithValue(
                const _TextEngine('Ngày: 07/11/2026\nTổng cộng 45000')),
            receiptParserProvider
                .overrideWithValue(const LayoutReceiptParser()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  results.add(await Navigator.push<OcrApplyPayload>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const OcrScanScreen(allowQuickTotal: true),
                    ),
                  ));
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ));
        await tap(t, find.text('Open'));
        await tap(t, find.text('Chụp ảnh'));
        await t.enterText(totalField, '46000');
        await t.pumpAndSettle();
        expect(picker.kept, isEmpty);
        if (accept) {
          final submit = t.widget<OutlinedButton>(quick).onPressed!;
          await t.tap(quick);
          submit(); // Simulate a queued second press during the pop transition.
          await t.pumpAndSettle();
          final p = results.single!;
          expect(p.quickTotalOnly, isTrue);
          expect(p.items, isEmpty);
          expect(p.printedTotalVnd, 46000);
          expect(p.purchaseDateGuess, '2026-11-07');
          expect(p.imagePath, 'original.jpg');
        } else {
          await tap(t, find.byKey(const Key('ocr-retake')));
          expect(results, isEmpty);
          expect(find.byType(OcrReviewScreen), findsNothing);
        }
        expect(picker.kept, [accept]);
        expect(t.takeException(), isNull);
      });
    }

    for (final photo in [true, false]) {
      testWidgets(
          'total-only ${photo ? "photo" : "paste"} reaches review and cancels safely',
          (t) async {
        const text = 'Tổng cộng 125.000';
        final repo = SpyRepo();
        final container = await start(t, repo: repo, photoText: text);
        final draft = container.read(billEditorProvider('new'));
        draft.pendingImagePath = 'existing.jpg';
        final before = jsonEncode(draft.input.toJson());
        if (photo) {
          await scan(t, source: 'Chụp ảnh');
        } else {
          await tap(t, find.byKey(const Key('scan-receipt')));
          await tap(t, find.byKey(const Key('ocr-toggle-paste-text')));
          await t.enterText(
              find.byKey(const Key('ocr-paste-text-field')), text);
          await tap(t, find.byKey(const Key('ocr-parse-text-submit')));
        }
        expect(find.byType(OcrReviewScreen), findsOneWidget);
        final c =
            t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen)).controller;
        expect(c.items, isEmpty);
        expect(c.canApply, isFalse);
        expect(c.quickTotalVnd, 125000);
        expect(c.imagePath, photo ? 'local-receipt.jpg' : null);
        expect(find.byKey(const Key('ocr-discrepancy')), findsNothing);
        expect(quick, findsNothing,
            reason: 'The current editor only accepts rows');
        await t.enterText(totalField, '120.000');
        await t.pump();
        expect(c.toQuickTotalPayload().printedTotalVnd, 120000);
        await tap(t, find.text('Hủy OCR'));
        expect(jsonEncode(draft.input.toJson()), before);
        expect(draft.pendingImagePath, 'existing.jpg');
        expect([repo.creates, repo.updates, repo.confirms], [0, 0, 0]);
      });
    }

    Future<OcrReviewController> openReview(
        WidgetTester t, String text, List<OcrApplyPayload> sent) async {
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = OcrReviewController(
        const LayoutReceiptParser()
            .parse(await _TextEngine(text).recognizeImage('')),
        imagePath: 'original.jpg',
        initialScope: 'PERSONAL',
      );
      addTearDown(c.dispose);
      await t.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: OcrReviewScreen(
            controller: c,
            onQuickTotal: sent.add,
            onCancel: () {},
            allowScopeSelection: true,
            availableGroups: const [
              BillGroup('g', 'Nhà chung', [BillParticipant('u', 'An')]),
            ],
          ),
        ),
      ));
      await t.pumpAndSettle();
      return c;
    }

    testWidgets(
        'missing total requires explicit valid VND, never the sum of rows',
        (t) async {
      final sent = <OcrApplyPayload>[];
      final c = await openReview(t, 'Tea 1 x 25000', sent);
      expect(c.computedTotalVnd, 25000);
      expect(c.quickTotalVnd, isNull);
      expect(totalField, findsOneWidget);
      await t.enterText(totalField, '50000');
      await t.pump();
      expect(c.canQuickTotal, isTrue);
      for (final value in ['', '0', '-1', '20.50', '1e6', '1000000000001']) {
        await t.enterText(totalField, value);
        await t.pump();
        expect(c.canQuickTotal, isFalse, reason: value);
        expect(c.toQuickTotalPayload, throwsStateError);
        expect(t.widget<OutlinedButton>(quick).onPressed, isNull);
        expect(c.canApply, isTrue);
      }
      await t.enterText(totalField, '32.000');
      await tap(t, quick);
      expect(sent.single.printedTotalVnd, 32000);
      expect(sent.single.items, isEmpty);
      expect(c.toApplyPayload().printedTotalVnd, isNull);
    });

    testWidgets(
        'an edited total survives group change and Undo without adding a row',
        (t) async {
      final sent = <OcrApplyPayload>[];
      final c = await openReview(t, 'Tea 1 x 25000\nTổng cộng 28000', sent);
      expect(c.discrepancyVnd, 3000);
      expect(totalField, findsOneWidget);
      await t.enterText(totalField, '26,000');
      await tap(t, find.byKey(const Key('ocr-scope-group')));
      await tap(t, find.byTooltip('Xóa dòng OCR 1'));
      await tap(t, find.text('Hoàn tác'));
      expect(c.discrepancyVnd, 3000);
      expect(find.byKey(const Key('ocr-discrepancy')), findsOneWidget);
      expect(sent, isEmpty);
      await tap(t, quick);
      final p = sent.single;
      expect(p.quickTotalOnly, isTrue);
      expect(p.printedTotalVnd, 26000);
      expect(p.preferredGroupId, 'g');
      expect(p.imagePath, 'original.jpg');
      expect(p.items, isEmpty);
      expect(p.edits, isEmpty);
      expect(c.source.printedTotalVnd, 28000);
      expect(c.toApplyPayload().items.single.lineTotalVnd, 25000);
      expect(c.toApplyPayload().printedTotalVnd, 28000);
    });

    testWidgets(
        'conflicting printed totals stay unresolved after clearing an edit',
        (t) async {
      final c = await openReview(
          t, 'Tea 1 x 25000\nTổng cộng 25000\nTổng cộng 28000', []);
      expect(c.source.printedTotalVnd, isNull);
      expect(c.canQuickTotal, isFalse);
      await t.enterText(totalField, '28000');
      await t.enterText(totalField, '');
      await t.pump();
      expect(c.canQuickTotal, isFalse);
      expect(c.toQuickTotalPayload, throwsStateError);
    });

    testWidgets('ambiguous currency cannot unlock a total-only scan',
        (t) async {
      // Put the uncertain marker in the footer so it cannot be parsed as a row.
      const text = 'Tổng cộng 45000\nUSD ?';
      final parsed = const LayoutReceiptParser()
          .parse(await const _TextEngine(text).recognizeImage(''));
      expect(parsed.items, isEmpty);
      expect(parsed.printedTotalVnd, 45000);
      await start(t, photoText: text);
      await scan(t, source: 'Chụp ảnh');
      expect(find.byType(OcrReviewScreen), findsNothing);
      expect(
          find.textContaining('Không xác định được dòng hàng'), findsOneWidget);
    });

    test('oversized printed total cannot become a Quick Split price', () {
      final c = OcrReviewController(const OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.failedNoItems,
        printedTotalVnd: 1000000000001,
        computedTotalVnd: 0,
        items: [],
      ));
      addTearDown(c.dispose);
      expect(c.canQuickTotal, isFalse);
      expect(c.toQuickTotalPayload, throwsStateError);
    });

    test('quick total rejects leading-zero decimals, mixed separators, and tabs',
        () {
      final c = OcrReviewController(const OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.failedNoItems,
        printedTotalVnd: 45000,
        computedTotalVnd: 0,
        items: [],
      ));
      addTearDown(c.dispose);
      // Clearing a detected printed total must not fall back to source total.
      c.editQuickTotal('');
      expect(c.canQuickTotal, isFalse);
      expect(c.quickTotalVnd, isNull);
      expect(c.toQuickTotalPayload, throwsStateError);

      for (final bad in [
        '   ',
        '\t',
        '\n',
        '\r',
        '\u00A0',
        '\t45000',
        '45000\t',
        '\n45000',
        '45000\n',
        '\r45000',
        '45000\r\n',
        '\v45000',
        '\f45000',
        '\u00A045000',
        '45000\u00A0',
        '45\u00A0000',
        '45000\u200B',
        '0.500',
        '0,500',
        '01.000',
        '00,500',
        '1,000.000',
        '1.000,000',
        '1 000.000',
        '50\t000',
        '50\n000',
        '50\r000',
      ]) {
        c.editQuickTotal(bad);
        expect(c.canQuickTotal, isFalse, reason: 'should reject "$bad"');
        expect(c.quickTotalVnd, isNull, reason: 'should reject "$bad"');
        expect(c.toQuickTotalPayload, throwsStateError,
            reason: 'should reject "$bad"');
      }

      for (final (good, expected) in [
        ('1', 1),
        (' 45000 ', 45000),
        (' 32.000 ', 32000),
        ('32.000', 32000),
        ('26,000', 26000),
        ('1 250 000', 1250000),
        ('1.000.000.000.000', 1000000000000),
      ]) {
        c.editQuickTotal(good);
        expect(c.canQuickTotal, isTrue, reason: 'should accept "$good"');
        expect(c.quickTotalVnd, expected, reason: 'should accept "$good"');
      }
    });

    testWidgets(
        'quick total blocks duplicate submission without immediate pop, unlocks on edit/failure/cancellation, and rejects stale replaced-controller callbacks',
        (t) async {
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      OcrReviewController makeCtrl(int n) => OcrReviewController(
            OcrParseResult(
              schemaVersion: '1.0.0',
              status: OcrParseStatus.failedNoItems,
              printedTotalVnd: n,
              computedTotalVnd: 0,
              items: const [],
            ),
            imagePath: 'image$n.jpg',
          );

      // 1) Duplicate synchronous calls and repeated tap without pop submit once, then edit unlocks retry
      final c1 = makeCtrl(45000);
      final c2 = makeCtrl(99000);
      addTearDown(() {
        c1.dispose();
        c2.dispose();
      });
      final active = ValueNotifier<OcrReviewController>(c1);
      addTearDown(active.dispose);
      final sent = <OcrApplyPayload>[];
      var shouldFailOnce = false;
      BuildContext? reviewContext;

      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (ctx) {
                reviewContext = ctx;
                return ValueListenableBuilder<OcrReviewController>(
                  valueListenable: active,
                  builder: (_, ctrl, __) => OcrReviewScreen(
                    controller: ctrl,
                    onQuickTotal: (p) {
                      if (shouldFailOnce) {
                        shouldFailOnce = false;
                        throw StateError('transient quick-total failure');
                      }
                      sent.add(p);
                    },
                    onCancel: () {},
                  ),
                );
              },
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      final cb1 = t.widget<OutlinedButton>(quick).onPressed!;
      cb1();
      cb1();
      expect(sent.map((e) => e.printedTotalVnd).toList(), [45000]);
      await t.pumpAndSettle();
      // Button stays locked after non-popping submission until edited, route-returned, or swapped
      expect(t.widget<OutlinedButton>(quick).onPressed, isNull);

      // Editing total unlocks retry and submits updated value
      await t.enterText(totalField, '47000');
      await t.pumpAndSettle();
      expect(t.widget<OutlinedButton>(quick).onPressed, isNotNull);
      await tap(t, quick);
      expect(sent.map((e) => e.printedTotalVnd).toList(), [45000, 47000]);

      // Failure path: exception unlocks immediately so retry succeeds
      await t.enterText(totalField, '48000');
      await t.pumpAndSettle();
      shouldFailOnce = true;
      final failingCb = t.widget<OutlinedButton>(quick).onPressed!;
      expect(() => failingCb(), throwsStateError);
      await t.pumpAndSettle();
      expect(t.widget<OutlinedButton>(quick).onPressed, isNotNull);
      await tap(t, quick);
      expect(sent.map((e) => e.printedTotalVnd).toList(), [45000, 47000, 48000]);

      // Cancellation path: pushing a child route and popping back unlocks retry without editing
      Navigator.of(reviewContext!).push<void>(
        MaterialPageRoute(
          builder: (ctx) => Scaffold(
            body: TextButton(
              key: const Key('cancel-child-route'),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Hủy'),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, find.byKey(const Key('cancel-child-route')));
      expect(t.widget<OutlinedButton>(quick).onPressed, isNotNull);
      await tap(t, quick);
      expect(
        sent.map((e) => e.printedTotalVnd).toList(),
        [45000, 47000, 48000, 48000],
      );

      // Controller replacement path: stale callback from c1 is ignored, new c2 callback works
      await t.enterText(totalField, '49000');
      await t.pumpAndSettle();
      final staleCb = t.widget<OutlinedButton>(quick).onPressed!;
      active.value = c2;
      await t.pumpAndSettle();
      expect(find.text('99000'), findsOneWidget);
      staleCb();
      expect(
        sent.map((e) => e.printedTotalVnd).toList(),
        [45000, 47000, 48000, 48000],
      );
      await tap(t, quick);
      expect(
        sent.map((e) => e.printedTotalVnd).toList(),
        [45000, 47000, 48000, 48000, 99000],
      );
      expect(sent.last.imagePath, 'image99000.jpg');
    });

    testWidgets(
        'quick total input flags leading/trailing control whitespace in UI errorText',
        (t) async {
      final sent = <OcrApplyPayload>[];
      final c = await openReview(t, 'Tổng cộng 45000', sent);

      await t.enterText(totalField, '\t45000');
      await t.pump();
      expect(
        find.text('Nhập số nguyên từ 1 đến 1.000.000.000.000 đ.'),
        findsOneWidget,
      );
      expect(t.widget<OutlinedButton>(quick).onPressed, isNull);

      await t.enterText(totalField, '45000\t');
      await t.pump();
      expect(
        find.text('Nhập số nguyên từ 1 đến 1.000.000.000.000 đ.'),
        findsOneWidget,
      );
      expect(t.widget<OutlinedButton>(quick).onPressed, isNull);

      await t.enterText(totalField, '\u00A045000');
      await t.pump();
      expect(
        find.text('Nhập số nguyên từ 1 đến 1.000.000.000.000 đ.'),
        findsOneWidget,
      );
      expect(t.widget<OutlinedButton>(quick).onPressed, isNull);

      // Programmatic newline/CR control whitespace also flags errorText & disables quick submit
      c.editQuickTotal('45000\n');
      await t.pump();
      expect(
        find.text('Nhập số nguyên từ 1 đến 1.000.000.000.000 đ.'),
        findsOneWidget,
      );
      expect(t.widget<OutlinedButton>(quick).onPressed, isNull);

      await t.enterText(totalField, '   ');
      await t.pump();
      expect(
        find.text('Nhập số nguyên từ 1 đến 1.000.000.000.000 đ.'),
        findsNothing,
      );
      expect(t.widget<OutlinedButton>(quick).onPressed, isNull);
    });

    testWidgets(
        'queued submit callback after controller disposal is a safe no-op',
        (t) async {
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final sent = <OcrApplyPayload>[];
      var appliedCalls = 0;
      final c = OcrReviewController(
        const LayoutReceiptParser().parse(
          await const _TextEngine('Tea 1 x 25000\nTổng cộng 25000')
              .recognizeImage(''),
        ),
        initialScope: 'PERSONAL',
      );
      await t.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push<OcrApplyPayload>(
                context,
                MaterialPageRoute(
                  builder: (_) => OcrReviewScreen(
                    controller: c,
                    onApply: () => appliedCalls++,
                    onQuickTotal: sent.add,
                    onCancel: () {},
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await tap(t, find.text('Open'));
      final quickCb = t.widget<OutlinedButton>(quick).onPressed!;
      final applyCb =
          t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed!;
      c.dispose();
      expect(() => quickCb(), returnsNormally);
      expect(() => applyCb(), returnsNormally);
      expect(sent, isEmpty);
      expect(appliedCalls, 0);
    });

    testWidgets(
        'legacy total-only review hides unusable scope selector and keeps copyable total',
        (t) async {
      await start(t, photoText: 'Tổng cộng 75.000');
      await scan(t, source: 'Chụp ảnh');
      expect(find.byType(OcrReviewScreen), findsOneWidget);
      expect(totalField, findsOneWidget);
      expect(find.byKey(const Key('ocr-scope-selector')), findsNothing);
      expect(quick, findsNothing);
      expect(find.byKey(const Key('ocr-apply')), findsNothing);
      await tap(t, find.text('Hủy OCR'));
      expect(find.byType(OcrReviewScreen), findsNothing);
    });

    testWidgets(
        'swapping OcrReviewController refreshes the quick-total field value',
        (t) async {
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c1 = OcrReviewController(const OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.failedNoItems,
        printedTotalVnd: 45000,
        computedTotalVnd: 0,
        items: [],
      ));
      final c2 = OcrReviewController(const OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.failedNoItems,
        printedTotalVnd: 99000,
        computedTotalVnd: 0,
        items: [],
      ));
      addTearDown(() {
        c1.dispose();
        c2.dispose();
      });
      final active = ValueNotifier<OcrReviewController>(c1);
      addTearDown(active.dispose);
      await t.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: ValueListenableBuilder<OcrReviewController>(
            valueListenable: active,
            builder: (_, ctrl, __) => OcrReviewScreen(
              controller: ctrl,
              onQuickTotal: (_) {},
              onCancel: () {},
            ),
          ),
        ),
      ));
      expect(find.text('45000'), findsOneWidget);
      active.value = c2;
      await t.pumpAndSettle();
      expect(find.text('99000'), findsOneWidget);
      expect(find.text('45000'), findsNothing);
    });

    test('BillEditorController.ocrChangesExistingScope ignores quickTotalOnly',
        () {
      final repo = SpyRepo();
      final editor = BillEditorController(
        repo,
        const SessionState(mode: AppMode.authenticated, userId: 'u1'),
        const [BillParticipant('u1', 'An')],
        const [BillGroup('g1', 'Nhà chung', [BillParticipant('u1', 'An')])],
      );
      addTearDown(editor.dispose);
      editor.items = [
        BillItemInput(
          name: 'Phở',
          unit: 'tô',
          unitPriceVnd: 50000,
          quantity: ExactQuantity.parse('1'),
          beneficiaryIds: const ['u1'],
        ),
      ];
      const quickPayload = OcrApplyPayload(
        items: [],
        preferredScope: 'GROUP',
        preferredGroupId: 'g1',
        quickTotalOnly: true,
        printedTotalVnd: 50000,
      );
      expect(editor.ocrChangesExistingScope(quickPayload), isFalse);
      expect(editor.applyOcrPayload(quickPayload), isFalse);
    });
  });
  test(
      'all four root-bundled fixture payloads match HD05, preserve nulls and failures',
      () async {
    for (final s in MockOcrScenario.values.take(4)) {
      final service = MockOcrService(scenario: s);
      final raw = await service.recognizeImage('fixture.jpg');
      final result = service.parse(raw);
      expect(result.schemaVersion, '1.0.0');
      expect(raw.success, true);
      if (s == MockOcrScenario.clear) {
        expect(result.computedTotalVnd, 360000);
        expect(result.items.map((i) => i.name), ['Pizza', 'Mì', 'Nước']);
      }
      if (s == MockOcrScenario.totalMismatch) {
        expect(result.discrepancyVnd, 30000);
        expect(result.items.last.unitPriceVnd, 10000);
        expect(result.items.last.needsReview, true);
      }
      if (s == MockOcrScenario.missingFields) {
        expect(result.items.last.unitPriceVnd, isNull);
        expect(result.items.last.quantity, isNull);
        expect(result.items.last.lineTotalVnd, isNull);
      }
      if (s == MockOcrScenario.noText) {
        expect(result.status, OcrParseStatus.failedNoItems);
        expect(result.items, isEmpty);
      }
    }
  });
  testWidgets(
      '30000 mismatch -> edit Water -> 360000 matched -> FE2 draft assignment without confirm',
      (t) async {
    final repo = SpyRepo();
    final container = await start(t, repo: repo);
    final editor = container.read(billEditorProvider('new'));
    await scan(t);
    expect(find.text('Kiểm tra hóa đơn'), findsOneWidget);
    expect(
        find.text(
            'Lệch 30.000 đ — Tổng in 360.000 đ · Dòng đọc được 330.000 đ'),
        findsOneWidget);
    expect(find.text('Cần kiểm tra'), findsOneWidget);
    expect(find.text('Phân loại đề xuất: Ăn uống'), findsNWidgets(3));
    expect(t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed,
        isNull);
    expect(editor.items, isEmpty);
    await tap(t, find.byTooltip('Sửa dòng OCR 3'));
    expect(find.text('Sửa dòng OCR'), findsOneWidget);
    await t.enterText(find.byKey(const Key('ocr-price')), '20000');
    await t.pump();
    expect(find.text('3 × 20.000 đ = 60.000 đ'), findsOneWidget);
    await tap(t, find.byKey(const Key('ocr-save-line')));
    expect(find.byKey(const Key('ocr-discrepancy')), findsNothing);
    expect(find.text('Tổng dòng đã khớp tổng in'), findsOneWidget);
    expect(find.text('Cần kiểm tra'), findsNothing);
    await tap(t, find.byKey(const Key('ocr-apply')));
    expect(find.textContaining('Bước 2/3'), findsOneWidget);
    expect(editor.total, 360000);
    expect(editor.items.map((i) => i.name), ['Pizza', 'Mì', 'Nước']);
    expect(editor.items.last.lineTotalVnd, 60000);
    expect(editor.items.every((i) => i.beneficiaryIds.isEmpty), true);
    expect(editor.confirmed, isNull);
    expect(repo.confirms, 0);
    expect(repo.creates, 0);
    expect(repo.updates, 0);
  });
  testWidgets(
      'cancel reviewed OCR keeps all previous draft fields, categories and beneficiaries',
      (t) async {
    final container = await start(t);
    final c = container.read(billEditorProvider('new'));
    c.putItem(BillItemInput(
        name: 'Món cũ',
        unit: 'phần',
        unitPriceVnd: 90000,
        quantity: ExactQuantity.parse('1'),
        categoryCode: ItemCategory.groceries,
        beneficiaryIds: [BillFixtures.binh]));
    final before = jsonEncode(c.input.toJson());
    await scan(t);
    await tap(t, find.byTooltip('Sửa dòng OCR 3'));
    await t.enterText(find.byKey(const Key('ocr-price')), '20000');
    await tap(t, find.byKey(const Key('ocr-save-line')));
    await tap(t, find.text('Hủy OCR'));
    expect(jsonEncode(c.input.toJson()), before);
    expect(find.text('Món cũ'), findsOneWidget);
    expect(c.items.single.categoryCode, ItemCategory.groceries);
    expect(c.items.single.beneficiaryIds, [BillFixtures.binh]);
  });
  testWidgets(
      'apply appends to existing rows and PERSONAL auto-assigns owner only',
      (t) async {
    final container = await start(t, scenario: MockOcrScenario.clear);
    final c = container.read(billEditorProvider('new'));
    c.setScope('PERSONAL');
    c.putItem(BillItemInput(
        name: 'Món cũ',
        unit: 'phần',
        unitPriceVnd: 10000,
        quantity: ExactQuantity.parse('1'),
        categoryCode: ItemCategory.shopping));
    await scan(t);
    await tap(t, find.byKey(const Key('ocr-apply')));
    expect(c.items.length, 4);
    expect(c.total, 370000);
    expect(c.items.first.categoryCode, ItemCategory.shopping);
    expect(
        c.items.every((i) => listEquals(i.beneficiaryIds, [BillFixtures.an])),
        true);
    expect(c.saved, isNull);
  });
  testWidgets(
      'missing price/quantity remain blank, block apply and must be repaired',
      (t) async {
    await start(t, scenario: MockOcrScenario.missingFields);
    await scan(t);
    expect(t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed,
        isNull);
    await tap(t, find.byTooltip('Sửa dòng OCR 2'));
    expect(
        t
            .widget<TextField>(find.byKey(const Key('ocr-price')))
            .controller!
            .text,
        '');
    expect(
        t
            .widget<TextField>(find.byKey(const Key('ocr-quantity')))
            .controller!
            .text,
        '');
    expect(
        t
            .widget<FilledButton>(find.byKey(const Key('ocr-save-line')))
            .onPressed,
        isNull);
    await t.enterText(find.byKey(const Key('ocr-price')), '10001');
    await t.enterText(find.byKey(const Key('ocr-quantity')), '0.3333');
    await t.pump();
    expect(
        t
            .widget<FilledButton>(find.byKey(const Key('ocr-save-line')))
            .onPressed,
        isNull);
    await t.enterText(find.byKey(const Key('ocr-price')), '40000');
    await t.enterText(find.byKey(const Key('ocr-quantity')), '1');
    await tap(t, find.byKey(const Key('ocr-save-line')));
    expect(find.text('Tổng dòng đã khớp tổng in'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed,
        isNotNull);
  });
  for (final s in [
    MockOcrScenario.permissionDenied,
    MockOcrScenario.imageUnreadable,
    MockOcrScenario.noText
  ]) {
    testWidgets('mock ${s.name} allows manual fallback without draft mutation',
        (t) async {
      final container = await start(t, scenario: s);
      final c = container.read(billEditorProvider('new'));
      final before = jsonEncode(c.input.toJson());
      await scan(t, source: 'Chụp ảnh');
      expect(find.text('Kiểm tra hóa đơn'), findsNothing);
      expect(
          find.textContaining(s == MockOcrScenario.permissionDenied
              ? 'Chưa có quyền'
              : s == MockOcrScenario.imageUnreadable
                  ? 'Ảnh không đọc được'
                  : 'Không xác định được dòng hàng'),
          findsOneWidget);
      expect(t.takeException(), isNull);
      await tap(t, find.text('Chuyển sang nhập tay'));
      expect(find.byKey(const Key('add-item')), findsOneWidget);
      expect(jsonEncode(c.input.toJson()), before);
    });
  }
  for (final code in ['camera_access_denied', 'invalid_image']) {
    testWidgets('native picker $code is caught and can fall back to manual',
        (t) async {
      final picker = FakePicker(error: PlatformException(code: code));
      await start(t, picker: picker);
      await scan(t,
          source:
              code == 'camera_access_denied' ? 'Chụp ảnh' : 'Chọn từ thư viện');
      expect(
          picker.calls.single,
          code == 'camera_access_denied'
              ? ImageSource.camera
              : ImageSource.gallery);
      expect(
          find.textContaining(code == 'camera_access_denied'
              ? 'Chưa có quyền'
              : 'Ảnh không đọc được'),
          findsOneWidget);
      await tap(t, find.text('Chuyển sang nhập tay'));
      expect(find.byKey(const Key('add-item')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('cancel native picker does not enter review or mutate draft',
      (t) async {
    final c = await start(t, picker: FakePicker(path: null));
    final editor = c.read(billEditorProvider('new'));
    final before = jsonEncode(editor.input.toJson());
    await scan(t, source: 'Chọn từ thư viện');
    expect(find.text('Quét hóa đơn'), findsOneWidget);
    expect(find.text('Kiểm tra hóa đơn'), findsNothing);
    await tap(t, find.text('Hủy OCR'));
    expect(jsonEncode(editor.input.toJson()), before);
  });
  testWidgets(
      'existing GROUP draft loads and OCR cancellation preserves persisted snapshot',
      (t) async {
    final repo = SpyRepo();
    final id = BillFixtures.h02.id;
    final container = await start(t, repo: repo, draftId: id);
    final c = container.read(billEditorProvider(id));
    expect(c.loadFailed, false);
    expect(c.scope, 'GROUP');
    final before = jsonEncode(c.input.toJson());
    await scan(t);
    await tap(t, find.text('Hủy OCR'));
    expect(jsonEncode(c.input.toJson()), before);
    expect(repo.updates, 0);
    expect(repo.confirms, 0);
  });
  test(
      'review deletion removes missing row without synthesizing adjustment or mutating source',
      () {
    final source = MockOcrService.parseFixture(
        jsonDecode(File('assets/ocr/hd05_3.json').readAsStringSync())
            as Map<String, dynamic>);
    final c = OcrReviewController(source);
    expect(c.canApply, false);
    c.remove(1);
    expect(c.canApply, true);
    expect(c.computedTotalVnd, 45000);
    expect(c.discrepancyVnd, 40000);
    expect(c.toDraftItems().length, 1);
    expect(source.items.length, 2);
    c.dispose();
  });
  testWidgets('render OCR review at phone width without overflow', (t) async {
    await t.runAsync(() async {
      final font = File('${Platform.environment['WINDIR']}/Fonts/arial.ttf');
      if (font.existsSync()) {
        final loader = FontLoader('Roboto')
          ..addFont(
              Future.value(ByteData.sublistView(await font.readAsBytes())));
        await loader.load();
      }
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    await start(t);
    await scan(t);
    expect(t.takeException(), isNull);
    await t.runAsync(() async {
      final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('ocr-preview')));
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      if (_writeTestScreenshots) {
        final file = File('../../tmp/fe6-review.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
      }
      image.dispose();
    });
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'OcrReviewScreen passes merchantGuess, purchaseDateGuess, and scanned imagePath and saves image to SqliteLocalBillImageStore',
      (t) async {
    sqfliteFfiInit();
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final imageStore = SqliteLocalBillImageStore(localDb);
    final repo = SpyRepo();
    final picker = FakePicker(path: '/tmp/scanned_receipt_h01.jpg');
    final router = createBillRouter(initialLocation: '/bills/new');
    addTearDown(router.dispose);

    t.view.physicalSize = const Size(480, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          exmaLocalDbProvider.overrideWithValue(localDb),
          localBillImageStoreProvider.overrideWithValue(imageStore),
          billRouterProvider.overrideWithValue(router),
          billRepositoryProvider.overrideWithValue(repo),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          mockOcrScenarioProvider.overrideWith((ref) => MockOcrScenario.clear),
          mockOcrServiceProvider.overrideWith(
            (ref) => MockOcrService(
              scenario: ref.watch(mockOcrScenarioProvider),
              bundle: FixtureBundle(),
            ),
          ),
          receiptImagePickerProvider.overrideWithValue(picker),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    final editor = container.read(billEditorProvider('new'));
    // Leave merchantName blank & purchaseDate unedited, enter title, go to Step 1
    await t.enterText(find.byKey(const Key('bill-title')), 'Hóa đơn quét');
    await tap(t, find.byKey(const Key('next-step')));

    // Scan via gallery so real imagePath is captured
    await scan(t, source: 'Chọn từ thư viện');
    expect(find.text('Quán Nhà'), findsOneWidget);
    expect(find.text('Ngày hóa đơn: 2026-11-07'), findsOneWidget);

    await tap(t, find.byKey(const Key('ocr-apply')));
    expect(editor.merchantName, 'Quán Nhà');
    expect(editor.purchaseDate, '2026-11-07');
    expect(editor.items.length, 3);

    // Save draft -> image path is persisted in SqliteLocalBillImageStore
    await tap(t, find.text('Lưu bản nháp'));
    expect(editor.saved, isNotNull);
    final storedPath = await imageStore.getImagePath(
      scopeNamespace: 'user:${BillFixtures.an}',
      billId: editor.saved!.id,
    );
    expect(storedPath, '/tmp/scanned_receipt_h01.jpg');
  });

  testWidgets(
      'Step 1 OCR shortcut auto-fills draft, and OcrReviewScreen supports rescan, image preview, and localized review reasons',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final picker = FakePicker(path: '/tmp/receipt_preview.jpg');
    final router = createBillRouter(initialLocation: '/bills/new');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billRouterProvider.overrideWithValue(router),
          billRepositoryProvider.overrideWithValue(SpyRepo()),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          mockOcrScenarioProvider
              .overrideWith((ref) => MockOcrScenario.totalMismatch),
          mockOcrServiceProvider.overrideWith(
            (ref) => MockOcrService(
              scenario: ref.watch(mockOcrScenarioProvider),
              bundle: FixtureBundle(),
            ),
          ),
          receiptImagePickerProvider.overrideWithValue(picker),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    // Launch OCR directly from Step 1 without pre-filling title/merchant/date
    await tap(t, find.byKey(const Key('step0-scan-receipt')));
    await tap(t, find.text('Chọn từ thư viện'));

    expect(find.text('Kiểm tra hóa đơn'), findsOneWidget);
    expect(find.text('Ngày hóa đơn: 2026-11-07'), findsOneWidget);
    expect(find.byKey(const Key('ocr-retake')), findsOneWidget);
    expect(find.byKey(const Key('ocr-view-original')), findsOneWidget);

    // Preview receipt image screen safely even when local file does not exist on disk
    await tap(t, find.byKey(const Key('ocr-view-original')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.byType(ReceiptImageScreen), findsOneWidget);
    expect(find.text('Ảnh hóa đơn gốc'), findsOneWidget);
    Navigator.of(t.element(find.byType(ReceiptImageScreen))).pop();
    await t.pumpAndSettle();

    // The Quick Total input has its own horizontal scrollable.
    final reviewScroll = find.descendant(
      of: find.byType(OcrReviewScreen),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    // Scroll to flagged row #3 on 360x800 to inspect localized review reasons & rawLine
    await t.scrollUntilVisible(
      find.text('Cần kiểm tra'),
      150,
      scrollable: reviewScroll,
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Lý do:'), findsWidgets);
    expect(find.textContaining('Dòng gốc:'), findsWidgets);

    // Scroll back up and retake -> returns to OcrScanScreen without popping BillEditorScreen
    await t.scrollUntilVisible(
      find.byKey(const Key('ocr-retake')),
      -150,
      scrollable: reviewScroll,
    );
    await t.pumpAndSettle();
    await tap(t, find.byKey(const Key('ocr-retake')));
    expect(find.text('Quét hóa đơn'), findsOneWidget);

    // Switch scenario to clear & scan again -> auto-fills title, merchant, date, and items
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    container.read(mockOcrScenarioProvider.notifier).state =
        MockOcrScenario.clear;
    await t.pumpAndSettle();
    await tap(t, find.text('Chọn từ thư viện'));
    await tap(t, find.byKey(const Key('ocr-apply')));

    final editor = container.read(billEditorProvider('new'));
    expect(editor.title, 'Hóa đơn Quán Nhà');
    expect(editor.merchantName, 'Quán Nhà');
    expect(editor.purchaseDate, '2026-11-07');
    expect(editor.items.length, 3);
    expect(t.takeException(), isNull);
  });
}
