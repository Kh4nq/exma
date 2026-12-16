import 'dart:io';

import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_picker.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_hints.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_memory.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/image/receipt_image_sizing.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ml_kit_ocr_engine.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FilePicker implements ReceiptImagePicker {
  _FilePicker(this.path);
  final String path;
  @override
  Future<String?> pickImage(ImageSource source) async => path;
}

class _FakeCorrectionMemory extends CorrectionMemory {
  _FakeCorrectionMemory(this.suggestions) : super(ExmaLocalDb());
  final Map<(String context, String name), CorrectionHint> suggestions;

  @override
  Future<CorrectionHint> suggest(CorrectionScope scope, String name) async =>
      suggestions[(scope.context, name.trim())] ?? (name: null, category: null);
}

ParsedReceiptItem _item({
  required String? name,
  String unit = 'ly',
  String? quantity = '1',
  int? unitPriceVnd = 25000,
  int? lineTotalVnd = 25000,
  String categoryCode = 'FOOD_DRINK',
  bool needsReview = false,
  List<ReviewReason> reviewReasons = const [],
  String? rawLine,
}) =>
    ParsedReceiptItem(
      name: name,
      unit: unit,
      quantity: quantity,
      unitPriceVnd: unitPriceVnd,
      lineTotalVnd: lineTotalVnd,
      suggestedCategoryCode: categoryCode,
      needsReview: needsReview,
      reviewReasons: reviewReasons,
      rawLine: rawLine ?? '${name ?? ''} $quantity x $unitPriceVnd',
    );

PositionedOcrResult _positionedRows(List<List<(String, double, double)>> rows,
    {int width = 800, int height = 1200}) {
  final lines = <OcrTextRegion>[];
  for (var i = 0; i < rows.length; i++) {
    final words = rows[i];
    final top = 30.0 + i * 36.0;
    final bottom = top + 20.0;
    final text = words.map((w) => w.$1).join(' ');
    lines.add(OcrTextRegion(
      text: text,
      box: (
        left: words.first.$2,
        top: top,
        right: words.last.$3,
        bottom: bottom,
      ),
      children: [
        for (final w in words)
          OcrTextRegion(
            text: w.$1,
            box: (left: w.$2, top: top, right: w.$3, bottom: bottom),
          ),
      ],
    ));
  }
  return PositionedOcrResult(
    fullText: lines.map((l) => l.text).join('\n'),
    lines: lines.map((l) => l.text).toList(),
    elapsedMs: 1,
    geometry: OcrPageGeometry(
      width: width,
      height: height,
      blocks: [
        OcrTextRegion(
          text: lines.map((l) => l.text).join('\n'),
          children: lines,
        ),
      ],
    ),
  );
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase A audit', () {
    OcrReviewController review({String? groupId, int? printed = 50000}) {
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.readyForReview,
          printedTotalVnd: printed,
          computedTotalVnd: 50000,
          discrepancyVnd: printed == null ? null : printed - 50000,
          items: [_item(name: 'Coffee'), _item(name: 'Tea')],
        ),
        initialScope: groupId == null ? 'PERSONAL' : 'GROUP',
        initialGroupId: groupId,
      );
      addTearDown(c.dispose);
      return c;
    }

    test('a computed sum never substitutes for an absent or zero printed total',
        () {
      for (final printed in [null, 0]) {
        final c = review(printed: printed);
        expect(c.canApply, isTrue);
        expect(c.quickTotalVnd, isNull);
        c.remove(0);
        expect(c.computedTotalVnd, 25000);
        expect(c.canQuickTotal, isFalse);
        expect(c.toQuickTotalPayload, throwsStateError);
      }
    });

    test('unverified rows do not provide a quick total', () {
      const text = 'Tea 1 x 25000\nCoffee 2 x ???';
      final parsed = const VietnameseReceiptParser().parse(const OcrRawResult(
        success: true,
        fullText: text,
        lines: [],
        elapsedMs: 1,
      ));
      final c = OcrReviewController(parsed);
      addTearDown(c.dispose);
      expect(c.canApply, isFalse);
      expect(c.computedTotalVnd, 25000);
      expect(c.canQuickTotal, isFalse);
      expect(c.toQuickTotalPayload, throwsStateError);
    });

    testWidgets(
        'revoked group blocks both payloads and stale correction hints until reselected',
        (t) async {
      t.view.physicalSize = const Size(800, 1200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = review(groupId: 'g1');
      const g1 = BillGroup('g1', 'First', [BillParticipant('u1', 'An')]);
      const g2 = BillGroup('g2', 'Second', [BillParticipant('u1', 'An')]);
      final groups = ValueNotifier([g1, g2]);
      addTearDown(groups.dispose);
      OcrApplyPayload? quick;
      await t.pumpWidget(ProviderScope(
          child: MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<OcrApplyPayload>(
                        builder: (_) => ValueListenableBuilder(
                          valueListenable: groups,
                          builder: (_, value, __) => OcrReviewScreen(
                            controller: c,
                            memoryScope: const (
                              namespace: 'user:u1',
                              context: 'GROUP:g1'
                            ),
                            resolveMemoryScope: (_, id) => id == 'g1'
                                ? null
                                : (namespace: 'user:u1', context: 'GROUP:$id'),
                            allowScopeSelection: true,
                            availableGroups: value,
                            onCancel: () {},
                            onQuickTotal: (p) => quick = p,
                          ),
                        ),
                      )),
                  child: const Text('Open'),
                )),
      )));
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(find.byType(CorrectionHints), findsNothing);
      groups.value = [g2];
      await t.pumpAndSettle();
      expect(find.byType(CorrectionHints), findsNothing);
      expect(find.byKey(const Key('ocr-quick-total')), findsNothing);
      expect(
          t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed,
          isNull);
      await t.tap(find.byKey(const Key('ocr-scope-group')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('ocr-quick-total')));
      expect(quick?.preferredGroupId, 'g2');
      expect(c.toApplyPayload().preferredGroupId, 'g2');
    });

    for (final session in [
      const SessionState(mode: AppMode.guestOffline),
      const SessionState(mode: AppMode.authenticated, userId: 'u1'),
      const SessionState(
          mode: AppMode.authenticated, userId: 'u1', sessionExpired: true),
    ]) {
      testWidgets(
          'scan excludes inaccessible groups for ${session.mode.name} expired=${session.sessionExpired}',
          (t) async {
        t.view.physicalSize = const Size(800, 1200);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWithValue(const [
              BillGroup('g1', 'Private', [BillParticipant('u2', 'Other')]),
              BillGroup('g2', 'Mine', [BillParticipant('u1', 'An')]),
            ]),
          ],
          child: MaterialApp(
              home: OcrScanScreen(memoryScope: (
            namespace: session.scopeNamespace,
            context: 'GROUP:g1',
          ))),
        ));
        await t.tap(find.byKey(const Key('ocr-toggle-paste-text')));
        await t.pumpAndSettle();
        await t.enterText(
            find.byKey(const Key('ocr-paste-text-field')), 'Tea 1 x 25000');
        final submit = find.byKey(const Key('ocr-parse-text-submit'));
        await t.ensureVisible(submit);
        await t.pumpAndSettle();
        await t.tap(submit);
        await t.pumpAndSettle();
        final screen = t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen));
        expect(
            screen.availableGroups.map((g) => g.id),
            session.isAuthenticated && !session.sessionExpired
                ? ['g2']
                : <String>[]);
        expect(
            t
                .widgetList<CorrectionHints>(find.byType(CorrectionHints))
                .map((hint) => hint.scope.context),
            isNot(contains('GROUP:g1')));
        if (session.isGuest) {
          expect(find.byKey(const Key('ocr-scope-group')), findsNothing);
          expect(screen.controller.preferredGroupId, isNull);
          expect(screen.controller.preferredScope, 'PERSONAL');
        }
      });
    }

    testWidgets('undo while editing a different row preserves the edit target',
        (t) async {
      final c = review();
      await t.pumpWidget(
          MaterialApp(home: OcrReviewScreen(controller: c, onCancel: () {})));
      await t.tap(find.byTooltip('Xóa dòng OCR 1'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Sửa dòng OCR 1'));
      await t.pumpAndSettle();
      await t.tap(find.text('Hoàn tác'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('ocr-name')), 'Green tea');
      await t.tap(find.byKey(const Key('ocr-save-line')));
      await t.pumpAndSettle();
      expect(c.items.map((i) => i.name), ['Coffee', 'Green tea']);
      expect(c.toApplyPayload().edits[1]?.ocrName, 'Tea');
    });

    test('a product after a contact-like label with quantity and price is kept',
        () {
      const text = 'Điện thoại: Nokia 1 350000\nĐiện thoại: 028 3812 3456';
      final parsed = const VietnameseReceiptParser().parse(const OcrRawResult(
        success: true,
        fullText: text,
        lines: [],
        elapsedMs: 1,
      ));
      expect(parsed.items.map((i) => i.name), ['Điện thoại: Nokia']);
      expect(parsed.computedTotalVnd, 350000);
    });

    test('payment rows with empty table cells are still excluded', () {
      const text = 'Tea 1 x 25000\nTiền thối | | | 5000\nKhách trả | | | 30000';
      final parsed = const VietnameseReceiptParser().parse(const OcrRawResult(
        success: true,
        fullText: text,
        lines: [],
        elapsedMs: 1,
      ));
      expect(parsed.items.map((i) => i.name), ['Tea']);
    });

    test('payment-like item names with arithmetic survive text OCR', () {
      const text = 'Trà khách 2 x 25000 50000\nTiền thối 10000';
      final parsed = const VietnameseReceiptParser().parse(const OcrRawResult(
        success: true,
        fullText: text,
        lines: [],
        elapsedMs: 1,
      ));
      expect(parsed.items.map((i) => i.name), ['Trà khách']);
      expect(parsed.computedTotalVnd, 50000);
    });

    test('payment-like item names with arithmetic survive layout OCR', () {
      final parsed = const LayoutReceiptParser().parse(_positionedRows([
        [
          ('Món', 24, 90),
          ('SL', 280, 310),
          ('Đơn giá', 380, 460),
          ('Thành tiền', 540, 640)
        ],
        [
          ('Trà khách', 24, 150),
          ('2', 280, 295),
          ('25,000', 380, 445),
          ('50,000', 540, 605)
        ],
        [('Tiền thối:', 24, 120), ('10,000', 540, 605)],
        [('Tổng cộng', 24, 130), ('50,000', 540, 615)],
      ]));
      expect(parsed.items.map((i) => i.name), ['Trà khách']);
      expect(parsed.computedTotalVnd, 50000);
    });
  });

  group('AI13 Item 1 — Image resize maxWidth 1600, orientation, bbox, source hash', () {
    test('computeReceiptResizePlan caps width to 1600 while keeping aspect ratio & EXIF orientation',
        () {
      final landscape = computeReceiptResizePlan(
        rawWidth: 4032,
        rawHeight: 3024,
        exifRotationDegrees: 0,
      );
      expect(landscape.inSampleSize, 2);
      expect(landscape.targetWidth, 1600);
      expect(landscape.targetHeight, 1200);
      expect((landscape.targetWidth / landscape.targetHeight - 4 / 3).abs(),
          lessThan(0.002));
      expect(landscape.wasResized, isTrue);

      // Raw 4000x3000 with 90-deg EXIF rotation is upright 3000x4000 (portrait).
      final rotated = computeReceiptResizePlan(
        rawWidth: 4000,
        rawHeight: 3000,
        exifRotationDegrees: 90,
      );
      expect(rotated.rawUprightWidth, 3000);
      expect(rotated.rawUprightHeight, 4000);
      expect(rotated.inSampleSize, 2);
      expect(rotated.targetWidth, 1500);
      expect(rotated.targetHeight, 2000);
      expect(rotated.targetWidth, lessThanOrEqualTo(1600));

      final midRes = computeReceiptResizePlan(
        rawWidth: 2400,
        rawHeight: 1800,
        exifRotationDegrees: 0,
      );
      expect(midRes.inSampleSize, 1);
      expect(midRes.targetWidth, 1600);
      expect(midRes.targetHeight, 1200);

      final small = computeReceiptResizePlan(
        rawWidth: 1200,
        rawHeight: 2000,
        exifRotationDegrees: 0,
      );
      expect(small.inSampleSize, 1);
      expect(small.targetWidth, 1200);
      expect(small.targetHeight, 2000);
      expect(small.wasResized, isFalse);

      final rotated180 = computeReceiptResizePlan(
        rawWidth: 4000,
        rawHeight: 3000,
        exifRotationDegrees: 180,
      );
      expect(rotated180.rawUprightWidth, 4000);
      expect(rotated180.rawUprightHeight, 3000);
      expect(rotated180.targetWidth, 1600);
      expect(rotated180.targetHeight, 1200);

      final rotated270 = computeReceiptResizePlan(
        rawWidth: 4000,
        rawHeight: 3000,
        exifRotationDegrees: 270,
      );
      expect(rotated270.rawUprightWidth, 3000);
      expect(rotated270.rawUprightHeight, 4000);
      expect(rotated270.targetWidth, 1500);
      expect(rotated270.targetHeight, 2000);
      expect(rotated270.targetWidth, lessThanOrEqualTo(1600));

      final ultraWide = computeReceiptResizePlan(
        rawWidth: 4800,
        rawHeight: 1000,
        exifRotationDegrees: 0,
      );
      expect(ultraWide.inSampleSize, 2);
      expect(ultraWide.targetWidth, 1600);
      expect(ultraWide.targetHeight, 333);
    });

    test('bounding box mapping between upright original and resized bitmap round-trips accurately',
        () {
      final plan = computeReceiptResizePlan(
        rawWidth: 2400,
        rawHeight: 1800,
        exifRotationDegrees: 0,
      );
      const originalBox = (left: 300.0, top: 450.0, right: 1200.0, bottom: 525.0);
      final resized = mapBoxFromUprightToResized(originalBox, plan);
      expect(resized.left, closeTo(200.0, 0.5));
      expect(resized.top, closeTo(300.0, 0.5));
      expect(resized.right, closeTo(800.0, 0.5));
      expect(resized.bottom, closeTo(350.0, 0.5));

      final roundTrip = mapBoxFromResizedToUpright(resized, plan);
      expect(roundTrip.left, closeTo(originalBox.left, 1.0));
      expect(roundTrip.top, closeTo(originalBox.top, 1.0));
      expect(roundTrip.right, closeTo(originalBox.right, 1.0));
      expect(roundTrip.bottom, closeTo(originalBox.bottom, 1.0));
    });

    test('source file bytes/hash remain untouched and custom maxWidth forwards over MethodChannel',
        () async {
      final dir = await Directory.systemTemp.createTemp('exma_ai13_hash_');
      addTearDown(() => dir.delete(recursive: true));
      final sourceFile = File('${dir.path}/receipt_original.jpg');
      final originalBytes =
          Uint8List.fromList(List<int>.generate(4096, (i) => (i * 31 + 7) & 0xff));
      await sourceFile.writeAsBytes(originalBytes, flush: true);

      final calls = <MethodCall>[];
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        receiptMlKitChannel,
        (call) async {
          calls.add(call);
          return switch (call.method) {
            'retainOriginal' => sourceFile.path,
            'correctImage' => {
                'corrected': true,
                'path': '${dir.path}/corrected_1600.jpg',
                'reason': 'accepted',
              },
            'recognizeLatin' => {
                'text': 'Cà phê 1 x 25000',
                'lines': ['Cà phê 1 x 25000'],
              },
            _ => null,
          };
        },
      );
      addTearDown(() => binding.defaultBinaryMessenger
          .setMockMethodCallHandler(receiptMlKitChannel, null));

      final picker = CorrectingReceiptImagePicker(
        sourcePicker: _FilePicker(sourceFile.path),
        maxWidth: 1280,
      );
      final ocrPath = await picker.pickImage(ImageSource.camera);
      expect(ocrPath, '${dir.path}/corrected_1600.jpg');
      expect(picker.lastSelection?.originalPath, sourceFile.path);
      expect(calls[1].method, 'correctImage');
      expect(calls[1].arguments, {'path': sourceFile.path, 'maxWidth': 1280});

      const engine = MlKitOcrEngine(maxWidth: 1280);
      final raw = await engine.recognizeImage(ocrPath!);
      expect(raw.success, isTrue);
      expect(calls[2].method, 'recognizeLatin');
      expect(calls[2].arguments, {'path': ocrPath, 'maxWidth': 1280});

      // Verify original file bytes & size are 100% preserved (hash invariant).
      expect(await sourceFile.readAsBytes(), orderedEquals(originalBytes));
    });
  });

  group('AI13 Item 2 — Best-effort obvious noise filter & non-regression', () {
    const textParser = VietnameseReceiptParser();
    const layoutParser = LayoutReceiptParser();

    test('filters unmistakable SĐT, MST, Wi-Fi, Website and change lines without dropping valid items',
        () {
      expect(isObviousReceiptNoiseLine('SĐT: 0909123456'), isTrue);
      expect(isObviousReceiptNoiseLine('SĐT: 028 3812 3456'), isTrue);
      expect(isObviousReceiptNoiseLine('ĐT: 02838123456'), isTrue);
      expect(isObviousReceiptNoiseLine('Điện thoại: 0909 123 456'), isTrue);
      expect(isObviousReceiptNoiseLine('Hotline 1900 1234'), isTrue);
      expect(isObviousReceiptNoiseLine('MST: 0312345678'), isTrue);
      expect(isObviousReceiptNoiseLine('MST 0312345678'), isTrue);
      expect(isObviousReceiptNoiseLine('Pass wifi: 88888888'), isTrue);
      expect(isObviousReceiptNoiseLine('Wi-Fi: QuanCafe'), isTrue);
      expect(isObviousReceiptNoiseLine('Website: www.cafe.vn'), isTrue);
      expect(isObviousReceiptNoiseLine('Xin cảm ơn quý khách'), isTrue);

      // Safety guard: valid items with similar keywords must NEVER be treated as noise.
      expect(
        isObviousReceiptNoiseLine('Dây sạc điện thoại 1 x 150000 150000'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Điện thoại đồ chơi 1 120000 120000'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Phone case 2 50000 100000'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Điện thoại bàn'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Bộ phát wifi 1 x 350000 350000'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Wifi Router 1 350000 350000'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Wifi Repeater'),
        isFalse,
      );
      expect(
        isObviousReceiptNoiseLine('Wifi Router | 1 | 350,000 | 350,000'),
        isFalse,
      );

      const receiptText = '''
Quán Cà Phê Sáng
SĐT: 028 3812 3456
ĐT: 02838123456
Điện thoại: 0909 123 456
Hotline 1900 1234
MST 0312345678
Pass wifi: 88888888
Wi-Fi: QuanCafe
Website: www.cafe.vn
Cà phê sữa 2 x 29000 58000
Dây sạc điện thoại 1 x 150000 150000
Điện thoại đồ chơi 1 120000 120000
Phone case 2 50000 100000
Điện thoại bàn
1 x 350000 350000
Wifi Router 1 350000 350000
Wifi Repeater
1 x 250000 250000
Bộ phát wifi 1 x 350000 350000
Tổng cộng 1728000
Tiền khách đưa 1800000
Tiền thối: 72,000
Tiền trả lại 72000
Xin cảm ơn quý khách
''';
      final parsed = textParser.parse(OcrRawResult(
        success: true,
        fullText: receiptText,
        lines: receiptText.trim().split('\n'),
        elapsedMs: 1,
      ));
      expect(parsed.items.map((e) => e.name), [
        'Cà phê sữa',
        'Dây sạc điện thoại',
        'Điện thoại đồ chơi',
        'Phone case',
        'Điện thoại bàn',
        'Wifi Router',
        'Wifi Repeater',
        'Bộ phát wifi',
      ]);
      expect(parsed.printedTotalVnd, 1728000);
      expect(parsed.computedTotalVnd, 1728000);
      expect(parsed.discrepancyVnd, 0);
    });

    test('LayoutReceiptParser filters auxiliary noise while keeping valid priced items', () {
      final raw = _positionedRows([
        [
          ('Món', 24, 90),
          ('SL', 280, 310),
          ('Đơn giá', 380, 460),
          ('Thành tiền', 540, 640),
        ],
        [('SĐT:', 24, 70), ('0909123456', 80, 190)],
        [('Pass', 24, 70), ('wifi:', 80, 130), ('88888888', 140, 230)],
        [
          ('Cà phê sữa', 24, 150),
          ('2', 280, 295),
          ('29,000', 380, 445),
          ('58,000', 540, 605),
        ],
        [
          ('Dây sạc điện thoại', 24, 210),
          ('1', 280, 295),
          ('150,000', 380, 455),
          ('150,000', 540, 615),
        ],
        [('Tiền thối:', 24, 120), ('17,000', 540, 605)],
        [('Tổng cộng', 24, 130), ('208,000', 540, 615)],
      ]);
      final parsed = layoutParser.parse(raw);
      expect(parsed.items.map((e) => e.name), [
        'Cà phê sữa',
        'Dây sạc điện thoại',
      ]);
      expect(parsed.printedTotalVnd, 208000);
      expect(parsed.computedTotalVnd, 208000);
    });
  });

  group('AI13 Item 3 — Undo SnackBar on line deletion', () {
    test('controller remove and restore preserve exact index, provenance, and totals', () {
      final source = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.readyForReview,
        printedTotalVnd: 100000,
        computedTotalVnd: 100000,
        discrepancyVnd: 0,
        items: [
          _item(name: 'Cà phê', unitPriceVnd: 20000, lineTotalVnd: 20000),
          _item(name: 'Phở bò', unitPriceVnd: 50000, lineTotalVnd: 50000),
          _item(name: 'Trà đá', unitPriceVnd: 30000, lineTotalVnd: 30000),
        ],
      );
      final c = OcrReviewController(source, initialScope: 'DIRECT');
      c.update(
        1,
        BillItemInput(
          name: 'Phở bò tái',
          unit: 'tô',
          unitPriceVnd: 50000,
          quantity: ExactQuantity.parse('1'),
          categoryCode: ItemCategory.groceries,
        ),
      );
      final removed = c.remove(1);
      expect(c.items.map((e) => e.name), ['Cà phê', 'Trà đá']);
      expect(c.computedTotalVnd, 50000);
      expect(c.discrepancyVnd, 50000);

      c.restore(removed);
      expect(c.items.map((e) => e.name), ['Cà phê', 'Phở bò tái', 'Trà đá']);
      expect(c.computedTotalVnd, 100000);
      expect(c.discrepancyVnd, 0);
      final payload = c.toApplyPayload();
      expect(payload.edits[1]?.ocrName, 'Phở bò');
      expect(payload.edits[1]?.categoryEdited, isTrue);

      c.dispose();
      // Restoring after dispose is a safe no-op.
      c.restore(removed);
    });

    testWidgets('tapping Hoàn tác in SnackBar restores deleted row at exact index and order',
        (t) async {
      final source = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.readyForReview,
        printedTotalVnd: 100000,
        computedTotalVnd: 100000,
        discrepancyVnd: 0,
        items: [
          _item(name: 'Món A', unitPriceVnd: 20000, lineTotalVnd: 20000),
          _item(name: 'Món B', unitPriceVnd: 50000, lineTotalVnd: 50000),
          _item(name: 'Món C', unitPriceVnd: 30000, lineTotalVnd: 30000),
        ],
      );
      final c = OcrReviewController(source);
      addTearDown(c.dispose);

      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      await t.tap(find.byTooltip('Xóa dòng OCR 2'));
      await t.pumpAndSettle();
      expect(c.items.map((e) => e.name), ['Món A', 'Món C']);
      expect(find.text('Đã xóa "Món B"'), findsOneWidget);
      expect(find.text('Hoàn tác'), findsOneWidget);

      await t.tap(find.text('Hoàn tác'));
      await t.pumpAndSettle();
      expect(c.items.map((e) => e.name), ['Món A', 'Món B', 'Món C']);
      expect(c.computedTotalVnd, 100000);
    });
  });

  group('AI13 Item 4 — Correction Memory suggestion chips (explicit tap only)', () {
    testWidgets('shows ActionChip suggestions and applies only on explicit tap without touching money',
        (t) async {
      const scope = (namespace: 'user:u1', context: 'PERSONAL');
      final fakeMemory = _FakeCorrectionMemory({
        ('PERSONAL', 'Ca phe sua'): (
          name: 'Cà phê sữa đá',
          category: ItemCategory.groceries,
        ),
        ('PERSONAL', 'Cà phê sữa đá'): (
          name: null,
          category: ItemCategory.groceries,
        ),
      });
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.readyForReview,
          printedTotalVnd: 58000,
          computedTotalVnd: 58000,
          discrepancyVnd: 0,
          items: [
            _item(
              name: 'Ca phe sua',
              quantity: '2',
              unitPriceVnd: 29000,
              lineTotalVnd: 58000,
              categoryCode: 'FOOD_DRINK',
              rawLine: 'Ca phe sua 2 x 29000',
            ),
          ],
        ),
        initialScope: 'PERSONAL',
      );
      addTearDown(c.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: 'u1',
                displayName: 'An',
              ),
            ),
            correctionMemoryProvider.overrideWithValue(fakeMemory),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              memoryScope: scope,
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();

      // Must NOT auto-apply before explicit user tap.
      expect(c.items.single.name, 'Ca phe sua');
      expect(c.items.single.suggestedCategoryCode, 'FOOD_DRINK');
      expect(
        find.byKey(const Key('ocr-line-0-correction-chip-name')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ocr-line-0-correction-chip-category')),
        findsOneWidget,
      );

      await t.tap(find.byKey(const Key('ocr-line-0-correction-chip-name')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();

      expect(c.items.single.name, 'Cà phê sữa đá');
      expect(c.items.single.unitPriceVnd, 29000);
      expect(c.items.single.quantity, '2');
      expect(c.items.single.lineTotalVnd, 58000);

      await t.tap(find.byKey(const Key('ocr-line-0-correction-chip-category')));
      await t.pumpAndSettle();
      expect(c.items.single.suggestedCategoryCode, 'GROCERIES');
      expect(c.items.single.lineTotalVnd, 58000);

      final payload = c.toApplyPayload();
      expect(payload.edits[0]?.ocrName, 'Ca phe sua');
      expect(payload.edits[0]?.categoryEdited, isTrue);
    });

    test('applying memory chips never bypasses ambiguous currency verification', () {
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.readyForReview,
          printedTotalVnd: 20000,
          computedTotalVnd: 20000,
          discrepancyVnd: 0,
          items: [
            _item(
              name: 'Coffee',
              unitPriceVnd: 20000,
              lineTotalVnd: 20000,
              rawLine: 'Coffee \$20',
            ),
          ],
        ),
        ambiguousCurrency: true,
      );
      addTearDown(c.dispose);
      expect(c.canApply, isFalse);

      c.applyMemoryName(0, 'Cà phê');
      c.applyMemoryCategory(0, ItemCategory.groceries);
      expect(c.items.single.name, 'Cà phê');
      expect(c.canApply, isFalse);
      expect(c.canQuickTotal, isFalse);
    });

    test(
        'applyMemoryName preserves needsReview when reviewReasons is empty and undo preserves provenance',
        () {
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.partialReviewRequired,
          printedTotalVnd: 50000,
          computedTotalVnd: 50000,
          discrepancyVnd: 0,
          items: [
            _item(
              name: 'Ca phe',
              unitPriceVnd: 20000,
              lineTotalVnd: 20000,
              needsReview: true,
              reviewReasons: const [],
              rawLine: 'Ca phe \$20',
            ),
            _item(
              name: 'Tra sua',
              unitPriceVnd: 30000,
              lineTotalVnd: 30000,
              needsReview: false,
              rawLine: 'Tra sua 1 x 30000',
            ),
          ],
        ),
        ambiguousCurrency: true,
      );
      addTearDown(c.dispose);

      c.applyMemoryName(0, 'Cà phê');
      c.applyMemoryCategory(0, ItemCategory.groceries);
      expect(c.items[0].needsReview, isTrue);
      expect(c.items[0].unitPriceVnd, 20000);
      expect(c.items[0].lineTotalVnd, 20000);
      expect(c.canApply, isFalse);

      final removed = c.remove(0);
      expect(c.canApply, isTrue);

      c.restore(removed);
      expect(c.items[0].name, 'Cà phê');
      expect(c.items[0].suggestedCategoryCode, 'GROCERIES');
      expect(c.items[0].needsReview, isTrue);
      expect(c.canApply, isFalse);

      // Clear ambiguous currency + needsReview via explicit edit -> provenance intact.
      c.update(
        0,
        BillItemInput(
          name: 'Cà phê',
          unit: 'ly',
          unitPriceVnd: 20000,
          quantity: ExactQuantity.parse('1'),
          categoryCode: ItemCategory.groceries,
        ),
      );
      expect(c.canApply, isTrue);
      final payload = c.toApplyPayload();
      expect(payload.edits[0]?.ocrName, 'Ca phe');
      expect(payload.edits[0]?.categoryEdited, isTrue);
    });
  });

  group('AI13 Item 5 — Scope selection & OcrApplyPayload v2.1 contract', () {
    test('toQuickTotalPayload works even when line items need review', () {
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.partialReviewRequired,
          merchantGuess: 'Lẩu Phố',
          purchaseDateGuess: '2026-12-16',
          printedTotalVnd: 360000,
          computedTotalVnd: 0,
          discrepancyVnd: 360000,
          items: [
            _item(
              name: null,
              quantity: null,
              unitPriceVnd: null,
              lineTotalVnd: null,
              needsReview: true,
              reviewReasons: const [
                ReviewReason.missingName,
                ReviewReason.missingQuantity,
                ReviewReason.missingUnitPrice,
              ],
              rawLine: 'Mờ ???',
            ),
          ],
        ),
        imagePath: 'private/original_lau.jpg',
        initialScope: 'GROUP',
        initialGroupId: 'g1',
      );
      addTearDown(c.dispose);

      expect(c.canApply, isFalse);
      expect(c.canQuickTotal, isTrue);
      final quick = c.toQuickTotalPayload();
      expect(quick.quickTotalOnly, isTrue);
      expect(quick.printedTotalVnd, 360000);
      expect(quick.merchantGuess, 'Lẩu Phố');
      expect(quick.purchaseDateGuess, '2026-12-16');
      expect(quick.imagePath, 'private/original_lau.jpg');
      expect(quick.preferredScope, 'GROUP');
      expect(quick.preferredGroupId, 'g1');
      expect(quick.items, isEmpty);
    });

    testWidgets('scope chips + group dropdown populate OcrApplyPayload and quick-total hook fires',
        (t) async {
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.readyForReview,
          merchantGuess: 'Quán Nhà',
          printedTotalVnd: 50000,
          computedTotalVnd: 50000,
          discrepancyVnd: 0,
          items: [_item(name: 'Bún bò', unitPriceVnd: 50000, lineTotalVnd: 50000)],
        ),
        initialScope: 'PERSONAL',
      );
      addTearDown(c.dispose);

      OcrApplyPayload? poppedPayload;
      OcrApplyPayload? quickPayload;
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    poppedPayload = await context.push<OcrApplyPayload>('/ocr');
                  },
                  child: const Text('Open OCR'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/ocr',
            builder: (_, __) => OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm A', [BillParticipant('u1', 'An')]),
                BillGroup('g2', 'Nhóm B', [BillParticipant('u1', 'An')]),
              ],
              onQuickTotal: (p) => quickPayload = p,
              onCancel: () {},
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Open OCR'));
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('ocr-scope-direct')));
      await t.pumpAndSettle();
      expect(c.preferredScope, 'DIRECT');

      await t.tap(find.byKey(const Key('ocr-scope-group')));
      await t.pumpAndSettle();
      expect(c.preferredScope, 'GROUP');
      expect(c.preferredGroupId, 'g1');

      await t.tap(find.byKey(const Key('ocr-scope-group-dropdown')));
      await t.pumpAndSettle();
      await t.tap(find.text('Nhóm B').last);
      await t.pumpAndSettle();
      expect(c.preferredGroupId, 'g2');

      await t.tap(find.byKey(const Key('ocr-quick-total')));
      await t.pumpAndSettle();
      expect(quickPayload?.quickTotalOnly, isTrue);
      expect(quickPayload?.printedTotalVnd, 50000);
      expect(quickPayload?.preferredScope, 'GROUP');
      expect(quickPayload?.preferredGroupId, 'g2');

      await t.tap(find.byKey(const Key('ocr-apply')));
      await t.pumpAndSettle();
      expect(poppedPayload?.quickTotalOnly, isFalse);
      expect(poppedPayload?.preferredScope, 'GROUP');
      expect(poppedPayload?.preferredGroupId, 'g2');
      expect(poppedPayload?.printedTotalVnd, 50000);
      expect(poppedPayload?.items.single.name, 'Bún bò');
    });

    testWidgets('renders cleanly at 360x800 with TextScaler 1.2x without overflow',
        (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      const scope = (namespace: 'user:u1', context: 'GROUP:g1');
      final fakeMemory = _FakeCorrectionMemory({
        ('GROUP:g1', 'Ca phe sua'): (
          name: 'Cà phê sữa đặc biệt ít đường',
          category: ItemCategory.groceries,
        ),
      });
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: OcrParseStatus.readyForReview,
          merchantGuess: 'Quán Cà Phê',
          printedTotalVnd: 58000,
          computedTotalVnd: 58000,
          discrepancyVnd: 0,
          items: [
            _item(
              name: 'Ca phe sua',
              quantity: '2',
              unitPriceVnd: 29000,
              lineTotalVnd: 58000,
              categoryCode: 'FOOD_DRINK',
            ),
          ],
        ),
        initialScope: 'GROUP',
        initialGroupId: 'g1',
      );
      addTearDown(c.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: 'u1',
                displayName: 'An',
              ),
            ),
            correctionMemoryProvider.overrideWithValue(fakeMemory),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.2)),
              child: child!,
            ),
            home: OcrReviewScreen(
              controller: c,
              memoryScope: scope,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm Ăn Trưa', [BillParticipant('u1', 'An')]),
              ],
              onQuickTotal: (_) {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
