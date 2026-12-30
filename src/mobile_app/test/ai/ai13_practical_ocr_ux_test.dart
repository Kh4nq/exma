import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart' show apiClientProvider;
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/bill_editor_screen.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart' show groupsListProvider;
import 'package:exma_mobile/features/groups/domain/group_models.dart' show GroupDetailDto;
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/data/mock_ocr_service.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_picker.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_beneficiary_provider.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_hints.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_memory.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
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
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../features/bills/remote_bill_repository_test.dart'
    show FakeApiClient;
import '../features/ocr/ocr_flow_test.dart'
    show FakePicker, FixtureBundle, SpyRepo, tap;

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
          overrides: [
            billSessionProvider.overrideWithValue(const SessionState(
              mode: AppMode.authenticated, userId: 'u1',
            )),
          ],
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
        // Mirror billEditorProvider's existing subscription before opening review.
        ProviderScope.containerOf(t.element(find.byType(OcrScanScreen)), listen: false)
            .read(billGroupsProvider);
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

    test(
        'contact anchors do not change which standalone item names survive layout grouping',
        () {
      // A short OCR prefix prevents header recognition but the tax ID still
      // contributes layout context until the final metadata filter.
      final raw = _positionedRows([
        [
          ('Item', 40, 100),
          ('SL', 400, 420),
          ('Don gia', 520, 575),
          ('Thanh tien', 650, 730)
        ],
        [('42MST:', 300, 330), ('1234567890', 800, 880)],
        [
          ('Coffee', 40, 100),
          ('1', 400, 410),
          ('25000', 520, 570),
          ('25000', 650, 700)
        ],
        [
          ('Tea', 160, 220),
          ('1', 400, 410),
          ('15000', 520, 570),
          ('15000', 650, 700)
        ],
        [('Unpriced snack', 185, 280)],
        [('Tong cong', 40, 120), ('40000', 650, 700)],
      ], width: 1000);
      final details = const LayoutReceiptParser().analyze(raw);
      expect(details.result.items.map((item) => item.name),
          ['Coffee', 'Tea', 'Unpriced snack']);
      expect(details.result.items.last.unitPriceVnd, isNull);
      expect(details.result.items.last.needsReview, isTrue);
      expect(
          details.notes.any((note) => note.rawLine.contains('MST:')), isTrue);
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

  group('AI13 Phase B — AI11 batch beneficiary suggestions & scope safety', () {
    setUpAll(() {
      sqfliteFfiInit();
    });

    void setTallViewport(WidgetTester t, [Size size = const Size(800, 1400)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
    }

    Future<void> scrollUntilFound(WidgetTester t, Finder finder) async {
      if (finder.evaluate().isEmpty &&
          find.byType(Scrollable).evaluate().isNotEmpty) {
        await t.scrollUntilVisible(
          finder,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
      }
    }

    Future<void> scrollAndTap(WidgetTester t, Finder finder) async {
      await scrollUntilFound(t, finder);
      await t.ensureVisible(finder);
      await t.pumpAndSettle();
      await t.tap(finder);
      await t.pumpAndSettle();
    }

    BillDetail cachedBill(
      String id, {
      String ownerId = 'u1',
      String? groupId,
      BillStatus status = BillStatus.confirmed,
      int version = 1,
      String confirmedAt = '2026-12-16T09:00:00Z',
      required List<({String name, List<String> ids, String category})> items,
    }) {
      return BillDetail.fromJson({
        ...BillFixtures.h01.toJson(),
        'id': id,
        'owner_id': ownerId,
        'payer_id': ownerId,
        'scope': groupId == null ? 'DIRECT' : 'GROUP',
        'group_id': groupId,
        'status': status.jsonValue,
        'version': version,
        'confirmed_at': confirmedAt,
        'items': [
          for (var i = 0; i < items.length; i++)
            {
              'id': '$id-item-$i',
              'name': items[i].name,
              'unit': 'phần',
              'quantity': '1',
              'unit_price_vnd': 10000 * items[i].ids.length,
              'line_total_vnd': 10000 * items[i].ids.length,
              'category_code': items[i].category,
              'allocations': [
                for (final idVal in items[i].ids)
                  {
                    'beneficiary_id': idVal,
                    'display_name': idVal,
                    'share_amount_vnd': 10000,
                  },
              ],
            },
        ],
      });
    }

    OcrReviewController multiLineReview({
      String? initialScope = 'GROUP',
      String? initialGroupId = 'g1',
      bool ambiguousCurrency = false,
      List<ParsedReceiptItem>? items,
    }) {
      final list = items ??
          [
            _item(name: 'Cà phê sữa đá', unitPriceVnd: 29000, lineTotalVnd: 29000),
            _item(name: 'Bánh mì thịt', unitPriceVnd: 25000, lineTotalVnd: 25000),
          ];
      final sum = list.fold<int>(0, (acc, i) => acc + (i.lineTotalVnd ?? 0));
      final c = OcrReviewController(
        OcrParseResult(
          schemaVersion: '1.0.0',
          status: list.any((i) => i.needsReview)
              ? OcrParseStatus.partialReviewRequired
              : OcrParseStatus.readyForReview,
          printedTotalVnd: sum,
          computedTotalVnd: sum,
          discrepancyVnd: 0,
          items: list,
        ),
        ambiguousCurrency: ambiguousCurrency,
        initialScope: initialScope,
        initialGroupId: initialGroupId,
      );
      addTearDown(c.dispose);
      return c;
    }

    test('line edits cannot replace the confirmed beneficiaries', () {
      final c = multiLineReview();
      c.applyBeneficiarySuggestion(0, ['u1'], allowedParticipantIds: {'u1'});
      c.update(
          0,
          BillItemInput(
            name: 'Tea',
            unit: 'cup',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: 25000,
            categoryCode: ItemCategory.groceries,
            beneficiaryIds: const ['u3'],
          ));
      expect(c.toApplyPayload().items.first.beneficiaryIds, ['u1']);
    });

    test('Undo keeps valid choices but never restores a revoked member', () {
      final c = multiLineReview();
      const ids = {'u1', 'u2', 'u3'};
      c.reconcileBeneficiaries('user:u1', ids);
      c.applyBeneficiarySuggestion(0, ['u1'], allowedParticipantIds: ids);
      c.applyBeneficiarySuggestion(1, ['u1', 'u2'], allowedParticipantIds: ids);
      final second = c.remove(1);
      final first = c.remove(0);
      c.reconcileBeneficiaries('user:u1', {'u1', 'u3'});
      c.reconcileBeneficiaries('user:u1', ids);
      c.restore(first);
      c.restore(second);
      expect(c.beneficiaryIdsFor(0), ['u1']);
      expect(c.beneficiaryIdsFor(1), isEmpty);
    });

    test('Undo after a scope round trip cannot revive a selection', () {
      final c = multiLineReview();
      c.applyBeneficiarySuggestion(0, ['u1'], allowedParticipantIds: {'u1'});
      final removed = c.remove(0);
      c.setPreferredScope('DIRECT');
      c.setPreferredScope('GROUP', groupId: 'g1');
      c.restore(removed);
      expect(c.toApplyPayload().items.first.beneficiaryIds, isEmpty);
    });

    testWidgets('account changes while the scan batch is pending', (t) async {
      setTallViewport(t);
      final pending = Completer<Map<int, BeneficiarySuggestion>>();
      final spy = _SpyBatchSuggester((_) => pending.future);
      final session = StateProvider((_) => const SessionState(
            mode: AppMode.authenticated,
            userId: 'u1',
          ));
      await t.pumpWidget(ProviderScope(
        overrides: [
          billSessionProvider.overrideWith((ref) => ref.watch(session)),
          beneficiarySuggesterProvider.overrideWithValue(spy),
        ],
        child: const MaterialApp(
            home: OcrScanScreen(
          memoryScope: (namespace: 'user:u1', context: 'DIRECT'),
        )),
      ));
      await t.tap(find.byKey(const Key('ocr-toggle-paste-text')));
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const Key('ocr-paste-text-field')), 'Tea 1 x 25000');
      await scrollAndTap(t, find.byKey(const Key('ocr-parse-text-submit')));
      expect(spy.calls.single.scopeNamespace, 'user:u1');
      final container = ProviderScope.containerOf(
          t.element(find.byType(OcrScanScreen)),
          listen: false);
      container.read(session.notifier).state = const SessionState(
        mode: AppMode.authenticated,
        userId: 'u2',
      );
      pending.complete(const {
        0: BeneficiarySuggestion(
            beneficiaryIds: ['u1'], matchCount: 1, reasonText: 'old'),
      });
      await t.pumpAndSettle();
      expect(find.byType(OcrReviewScreen), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('a failed group reload cannot reuse previous membership',
        (t) async {
      setTallViewport(t);
      final pending = Completer<Map<int, BeneficiarySuggestion>>();
      final spy = _SpyBatchSuggester((_) => pending.future);
      var revoked = false;
      var removed = false;
      Completer<void>? refreshGate;
      await t.pumpWidget(ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(const SessionState(
            mode: AppMode.authenticated,
            userId: 'u1',
          )),
          beneficiarySuggesterProvider.overrideWithValue(spy),
          groupsListProvider.overrideWith((ref) async {
            await refreshGate?.future;
            if (revoked) throw StateError('access revoked');
            return DataEnvelope(data: [
              if (!removed) GroupDetailDto.fromJson({
                'id': 'g1',
                'name': 'Group',
                'owner_id': 'u1',
                'members': [
                  {'user_id': 'u1', 'display_name': 'An'}
                ],
              }),
            ]);
          }),
        ],
        child: const MaterialApp(
            home: OcrScanScreen(
          memoryScope: (namespace: 'user:u1', context: 'GROUP:g1'),
        )),
      ));
      final container = ProviderScope.containerOf(
          t.element(find.byType(OcrScanScreen)),
          listen: false);
      container.read(billGroupsProvider);
      await t.tap(find.byKey(const Key('ocr-toggle-paste-text')));
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const Key('ocr-paste-text-field')), 'Tea 1 x 25000');
      await scrollAndTap(t, find.byKey(const Key('ocr-parse-text-submit')));
      expect(spy.calls.single.groupId, 'g1');
      final controller = t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen)).controller;
      controller.applyBeneficiarySuggestion(0, ['u1'], allowedParticipantIds: {'u1'});
      revoked = true;
      refreshGate = Completer<void>();
      container.invalidate(groupsListProvider);
      await t.pump();
      expect(t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen))
          .beneficiaryAccessPending, isTrue);
      expect(controller.beneficiaryIdsFor(0), ['u1']);
      refreshGate.complete();
      refreshGate = null;
      await t.pumpAndSettle();
      expect(container.read(groupsListProvider).hasError, isTrue);
      pending.complete(const {
        0: BeneficiarySuggestion(
            beneficiaryIds: ['u1'], matchCount: 1, reasonText: 'old'),
      });
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')),
          findsNothing);
      expect(
          t
              .widget<OcrReviewScreen>(find.byType(OcrReviewScreen))
              .availableGroups,
          isEmpty);
      expect(controller.beneficiaryIdsFor(0), ['u1']);
      revoked = false;
      container.invalidate(groupsListProvider);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsOneWidget);
      expect(controller.toApplyPayload().items.first.beneficiaryIds, ['u1']);
      removed = true;
      container.invalidate(groupsListProvider);
      await t.pumpAndSettle();
      expect(controller.beneficiaryIdsFor(0), isEmpty);
      removed = false;
      container.invalidate(groupsListProvider);
      await t.pumpAndSettle();
      expect(controller.beneficiaryIdsFor(0), isEmpty);
    });

    testWidgets('suggester provider error and recovery keep confirmed choices',
        (t) async {
      setTallViewport(t);
      final failed = StateProvider((_) => false);
      final spy = _SpyBatchSuggester((_) async => const {
            0: BeneficiarySuggestion(
                beneficiaryIds: ['u1', 'u2'],
                matchCount: 1,
                reasonText: 'history'),
          });
      final c = multiLineReview(initialScope: 'DIRECT', initialGroupId: null);
      await t.pumpWidget(ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(
              const SessionState(mode: AppMode.authenticated, userId: 'u1')),
          beneficiarySuggesterProvider.overrideWith((ref) {
            if (ref.watch(failed)) throw StateError('temporarily unavailable');
            return spy;
          }),
        ],
        child: MaterialApp(
            home: OcrReviewScreen(
          controller: c,
          allowScopeSelection: true,
          availableParticipants: const [
            BillParticipant('u1', 'An'),
            BillParticipant('u2', 'Other')
          ],
          beneficiaryScopeNamespace: 'user:u1',
          onCancel: () {},
        )),
      ));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.pumpAndSettle();
      final container = ProviderScope.containerOf(
          t.element(find.byType(OcrReviewScreen)),
          listen: false);
      container.read(failed.notifier).state = true;
      await t.pumpAndSettle();
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);
      container.read(failed.notifier).state = false;
      await t.pumpAndSettle();
      expect(c.toApplyPayload().items.first.beneficiaryIds, ['u1', 'u2']);
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')),
          findsOneWidget);
    });

    testWidgets('cold OCR review does not start group or vault HTTP',
        (t) async {
      setTallViewport(t);
      final api = _EmptyApiClient();
      await t.pumpWidget(ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(const SessionState(
            mode: AppMode.authenticated,
            userId: 'u1',
          )),
          apiClientProvider.overrideWithValue(api),
        ],
        child: MaterialApp(initialRoute: '/ocr', routes: {
          '/': (_) => const Scaffold(body: Text('Draft')),
          '/ocr': (_) => const OcrScanScreen(
            memoryScope: (namespace: 'user:u1', context: 'DIRECT'),
          ),
        }),
      ));
      await t.tap(find.byKey(const Key('ocr-toggle-paste-text')));
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const Key('ocr-paste-text-field')), 'Tea 1 x 25000');
      await scrollAndTap(t, find.byKey(const Key('ocr-parse-text-submit')));
      expect(find.byType(OcrReviewScreen), findsOneWidget);
      expect(api.calls.map((call) => call.path), isEmpty);
      expect(t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen))
          .availableParticipants.map((p) => p.id), ['u1']);
      expect(t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed, isNotNull);
      await t.tap(find.byKey(const Key('ocr-apply')));
      await t.pumpAndSettle();
      expect(find.byType(OcrScanScreen), findsNothing);
      expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('eviction during an active cache read rejects the late batch',
        (t) async {
      setTallViewport(t);
      final db = ExmaLocalDb(
          factory: databaseFactoryFfiNoIsolate,
          customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _EmptyApiClient();
      final source = _EvictingHistory(
        repository: RemoteBillRepository(api, cacheStore: cache, userId: 'u1'),
        localDb: db,
        cacheStore: cache,
      );
      addTearDown(source.dispose);
      await t.runAsync(() => cache.put(
            userId: 'u1',
            entityType: 'BILL',
            entityId: 'fresh',
            version: 1,
            fetchedAt: DateTime.now().toUtc(),
            payload: cachedBill('fresh', groupId: 'g1', items: const [
              (name: 'Tea', ids: ['u1'], category: 'FOOD_DRINK'),
            ]).toJson(),
          ));
      final c = multiLineReview(items: [_item(name: 'Tea')]);
      await t.pumpWidget(ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(const SessionState(
            mode: AppMode.authenticated,
            userId: 'u1',
          )),
          ...aiBeneficiaryOverrides(source),
        ],
        child: MaterialApp(
            home: OcrReviewScreen(
          controller: c,
          allowScopeSelection: true,
          availableGroups: const [
            BillGroup('g1', 'Group', [BillParticipant('u1', 'An')])
          ],
          beneficiaryScopeNamespace: 'user:u1',
          onCancel: () {},
        )),
      ));
      await t.runAsync(
          () => source.evicted.future.timeout(const Duration(seconds: 3)));
      await t.pumpAndSettle();
      expect(source.hadRows, isTrue);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')),
          findsNothing);
      expect(api.calls, isEmpty);
    });

    testWidgets('PERSONAL and batch mode never invoke suggestBatch or render beneficiary chips',
        (t) async {
      final spy = _SpyBatchSuggester((_) async => const {});
      final personal = multiLineReview(initialScope: 'PERSONAL', initialGroupId: null);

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
            beneficiarySuggesterProvider.overrideWithValue(spy),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: personal,
              allowScopeSelection: true,
              availableParticipants: const [
                BillParticipant('u1', 'An'),
                BillParticipant('u2', 'Bình'),
              ],
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(spy.calls, isEmpty);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);

      final batchCtrl = multiLineReview(initialScope: 'GROUP', initialGroupId: 'g1');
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
            beneficiarySuggesterProvider.overrideWithValue(spy),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: batchCtrl,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onSaveDraft: () {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(spy.calls, isEmpty);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
    });

    testWidgets(
        'GROUP runs AI11 suggestBatch once from SQLite cache with 0 HTTP, applies only on tap, and supports clear',
        (t) async {
      setTallViewport(t);
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _EmptyApiClient();
      final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'u1');
      final now = DateTime.now().toUtc();
      await t.runAsync(() async {
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_g1_1',
          version: 1,
          fetchedAt: now,
          payload: cachedBill(
            'b_g1_1',
            groupId: 'g1',
            items: const [
              (name: 'Cà phê sữa', ids: ['u1', 'u2'], category: 'FOOD_DRINK'),
              (name: 'Bánh mì thịt', ids: ['u2'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
      });
      final source = BillRepositoryBeneficiaryHistorySource(
        repository: repo,
        scopeNamespace: 'user:u1',
        localDb: db,
        cacheStore: cache,
        userId: 'u1',
      );
      addTearDown(source.dispose);
      final countingSuggester = _CountingBatchSuggester(
        HistoryBeneficiarySuggester(source),
      );

      final c = multiLineReview(
        initialScope: 'GROUP',
        initialGroupId: 'g1',
        items: [
          // Fuzzy Vietnamese match against "Cà phê sữa" + exact match "Bánh mì thịt".
          _item(name: 'Ca phe sua da', unitPriceVnd: 29000, lineTotalVnd: 29000),
          _item(name: 'Bánh mì thịt', unitPriceVnd: 25000, lineTotalVnd: 25000),
        ],
      );
      OcrApplyPayload? popped;
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, _) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  popped = await context.push<OcrApplyPayload>('/ocr');
                },
                child: const Text('Open'),
              ),
            ),
          ),
          GoRoute(
            path: '/ocr',
            builder: (_, __) => OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                  BillParticipant('u3', 'Chi'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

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
            beneficiarySuggesterProvider.overrideWithValue(countingSuggester),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();

      expect(api.calls, isEmpty);
      expect(countingSuggester.batchCalls, 1);
      // Must NOT auto-apply before explicit user tap.
      expect(c.beneficiaryIdsFor(0), isEmpty);
      expect(c.beneficiaryIdsFor(1), isEmpty);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsOneWidget);
      expect(find.byKey(const Key('ocr-line-1-beneficiary-suggestion')), findsOneWidget);
      expect(find.text('Gợi ý: An, Bình'), findsOneWidget);
      expect(find.text('Gợi ý: Bình'), findsOneWidget);

      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.pumpAndSettle();
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);
      expect(c.items[0].unitPriceVnd, 29000);
      expect(c.items[0].lineTotalVnd, 29000);
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsOneWidget);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);

      // Select line 1 then clear it via InputChip delete button.
      await scrollAndTap(t, find.byKey(const Key('ocr-line-1-beneficiary-suggestion')));
      expect(c.beneficiaryIdsFor(1), ['u2']);
      await scrollAndTap(
        t,
        find.descendant(
          of: find.byKey(const Key('ocr-line-1-selected-beneficiaries')),
          matching: find.byTooltip('Bỏ chọn người hưởng'),
        ),
      );
      expect(c.beneficiaryIdsFor(1), isEmpty);

      await t.tap(find.byKey(const Key('ocr-apply')));
      await t.pumpAndSettle();
      expect(popped?.items[0].beneficiaryIds, ['u1', 'u2']);
      expect(popped?.items[1].beneficiaryIds, isEmpty);
      expect(api.calls, isEmpty);
    });

    testWidgets(
        'applying beneficiary suggestion never bypasses ambiguousCurrency or needsReview guards',
        (t) async {
      setTallViewport(t);
      final spy = _SpyBatchSuggester((_) async => const {
            0: BeneficiarySuggestion(
              beneficiaryIds: ['u1', 'u2'],
              matchCount: 2,
              reasonText: '2 lần trước',
            ),
          });
      final c = multiLineReview(
        initialScope: 'DIRECT',
        initialGroupId: null,
        ambiguousCurrency: true,
        items: [
          _item(
            name: 'Cà phê',
            unitPriceVnd: 20000,
            lineTotalVnd: 20000,
            needsReview: true,
            rawLine: 'Cà phê \$20',
          ),
        ],
      );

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
            beneficiarySuggesterProvider.overrideWithValue(spy),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableParticipants: const [
                BillParticipant('u1', 'An'),
                BillParticipant('u2', 'Bình'),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.pumpAndSettle();

      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);
      expect(c.items.single.needsReview, isTrue);
      expect(c.canApply, isFalse);
      expect(c.canQuickTotal, isFalse);
    });

    testWidgets('DIRECT isolates from GROUP history and works in guestOffline SQLite mode',
        (t) async {
      setTallViewport(t);
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _EmptyApiClient();
      final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'u1');
      final now = DateTime.now().toUtc();
      await t.runAsync(() async {
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_group_only',
          version: 1,
          fetchedAt: now,
          payload: cachedBill(
            'b_group_only',
            groupId: 'g1',
            items: const [
              (name: 'Cà phê sữa đá', ids: ['u2'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_direct_only',
          version: 1,
          fetchedAt: now,
          payload: cachedBill(
            'b_direct_only',
            groupId: null,
            items: const [
              (name: 'Bánh mì thịt', ids: ['u1', 'u3'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
      });
      final accountSource = BillRepositoryBeneficiaryHistorySource(
        repository: repo,
        scopeNamespace: 'user:u1',
        localDb: db,
        cacheStore: cache,
        userId: 'u1',
      );
      addTearDown(accountSource.dispose);

      final c = multiLineReview(initialScope: 'DIRECT', initialGroupId: null);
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
            beneficiarySuggesterProvider.overrideWithValue(
              HistoryBeneficiarySuggester(accountSource),
            ),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                  BillParticipant('u3', 'Chi'),
                ]),
              ],
              availableParticipants: const [
                BillParticipant('u1', 'An'),
                BillParticipant('u2', 'Bình'),
                BillParticipant('u3', 'Chi'),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();

      // In DIRECT: line 1 ("Bánh mì thịt") gets DIRECT history; line 0 ("Cà phê sữa đá") does NOT leak from GROUP:g1.
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
      expect(find.byKey(const Key('ocr-line-1-beneficiary-suggestion')), findsOneWidget);
      expect(find.text('Gợi ý: An, Chi'), findsOneWidget);

      // Switch to GROUP:g1 -> line 0 gets GROUP:g1 history; line 1 does NOT leak from DIRECT.
      await t.tap(find.byKey(const Key('ocr-scope-group')));
      await t.pumpAndSettle();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsOneWidget);
      expect(find.text('Gợi ý: Bình'), findsOneWidget);
      expect(find.byKey(const Key('ocr-line-1-beneficiary-suggestion')), findsNothing);

      // Guest offline SQLite history works for DIRECT with 0 HTTP.
      final guestDb = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(guestDb.close);
      final guestRepo = GuestBillRepository(guestDb);
      await t.runAsync(() async {
        await guestRepo.upsertParticipant('guest_02', 'Khách Bình');
        final draft = await guestRepo.createDraft(
          CreateBillInput(
            title: 'Khách test',
            purchaseDate: '2026-12-16',
            scope: 'DIRECT',
            items: [
              BillItemInput(
                name: 'Cà phê sữa đá',
                unit: 'ly',
                unitPriceVnd: 29000,
                quantity: ExactQuantity.parse('1'),
                beneficiaryIds: const ['guest_0001', 'guest_02'],
              ),
            ],
          ),
          idempotencyKey: 'ai13-guest-1',
        );
        await guestRepo.confirmBill(
          draft.id,
          expectedVersion: draft.version,
          idempotencyKey: 'ai13-guest-2',
        );
      });
      final guestSource = BillRepositoryBeneficiaryHistorySource(
        repository: guestRepo,
        scopeNamespace: 'guest:local',
        localDb: guestDb,
      );
      addTearDown(guestSource.dispose);
      final guestCtrl = multiLineReview(initialScope: 'DIRECT', initialGroupId: null);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
              const SessionState(mode: AppMode.guestOffline),
            ),
            beneficiarySuggesterProvider.overrideWithValue(
              HistoryBeneficiarySuggester(guestSource),
            ),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: guestCtrl,
              allowScopeSelection: true,
              availableParticipants: const [
                BillParticipant('guest_0001', 'Bạn'),
                BillParticipant('guest_02', 'Khách Bình'),
              ],
              beneficiaryScopeNamespace: 'guest:local',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsOneWidget);
      expect(find.text('Gợi ý: Bạn, Khách Bình'), findsOneWidget);
    });

    testWidgets(
        'slow in-flight suggestBatch is discarded on group/scope switch and clears prior selection',
        (t) async {
      setTallViewport(t);
      final g1Completer = Completer<Map<int, BeneficiarySuggestion>>();
      final g2Completer = Completer<Map<int, BeneficiarySuggestion>>();
      final spy = _SpyBatchSuggester((req) {
        if (req.groupId == 'g1') return g1Completer.future;
        if (req.groupId == 'g2') return g2Completer.future;
        return Future.value(const {});
      });

      final c = multiLineReview(initialScope: 'GROUP', initialGroupId: 'g1');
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
            beneficiarySuggesterProvider.overrideWithValue(spy),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm A', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                ]),
                BillGroup('g2', 'Nhóm B', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u3', 'Chi'),
                ]),
              ],
              availableParticipants: const [
                BillParticipant('u1', 'An'),
                BillParticipant('u2', 'Bình'),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pump();
      // Select manually on g1 before switching, then verify it clears on group change.
      c.applyBeneficiarySuggestion(0, const ['u1', 'u2'], allowedParticipantIds: const {'u1', 'u2'});
      await t.pump();
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsOneWidget);

      await t.tap(find.byKey(const Key('ocr-scope-group-dropdown')));
      await t.pumpAndSettle();
      await t.tap(find.text('Nhóm B').last);
      await t.pump();
      expect(c.beneficiaryIdsFor(0), isEmpty);

      // Complete stale g1 request AFTER moving to g2 -> must be ignored!
      g1Completer.complete(const {
        0: BeneficiarySuggestion(
          beneficiaryIds: ['u1', 'u2'],
          matchCount: 3,
          reasonText: 'stale g1',
        ),
      });
      await t.pump();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);

      // Complete valid g2 request -> g2 suggestion shows.
      g2Completer.complete(const {
        0: BeneficiarySuggestion(
          beneficiaryIds: ['u1', 'u3'],
          matchCount: 2,
          reasonText: 'valid g2',
        ),
      });
      await t.pump();
      expect(find.text('Gợi ý: An, Chi'), findsOneWidget);

      // Switch to PERSONAL -> selection & suggestion vanish immediately.
      await t.tap(find.byKey(const Key('ocr-scope-personal')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsNothing);
      expect(c.toApplyPayload().items.every((i) => i.beneficiaryIds.isEmpty), isTrue);
    });

    testWidgets(
        'revoked group, removed member, and expired session revoke suggestions and block partial subsets',
        (t) async {
      setTallViewport(t);
      final groups = ValueNotifier([
        const BillGroup('g1', 'Nhóm 1', [
          BillParticipant('u1', 'An'),
          BillParticipant('u2', 'Bình'),
          BillParticipant('u3', 'Chi'),
        ]),
      ]);
      final session = ValueNotifier(
        const SessionState(
          mode: AppMode.authenticated,
          userId: 'u1',
          displayName: 'An',
        ),
      );
      addTearDown(groups.dispose);
      addTearDown(session.dispose);

      final spy = _SpyBatchSuggester((req) async => const {
            0: BeneficiarySuggestion(
              beneficiaryIds: ['u1', 'u2'],
              matchCount: 2,
              reasonText: 'Nhóm 1',
            ),
          });
      final c = multiLineReview(initialScope: 'GROUP', initialGroupId: 'g1');

      await t.pumpWidget(
        ValueListenableBuilder(
          valueListenable: session,
          builder: (_, curSession, __) => ProviderScope(
            overrides: [
              billSessionProvider.overrideWithValue(curSession),
              beneficiarySuggesterProvider.overrideWithValue(spy),
            ],
            child: MaterialApp(
              home: ValueListenableBuilder(
                valueListenable: groups,
                builder: (_, curGroups, __) => OcrReviewScreen(
                  controller: c,
                  allowScopeSelection: true,
                  availableGroups: curGroups,
                  beneficiaryScopeNamespace: 'user:u1',
                  onQuickTotal: (_) {},
                  onCancel: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.pumpAndSettle();
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);

      // Member u2 is removed from g1 -> selected [u1, u2] must NOT render or emit partial [u1].
      groups.value = const [
        BillGroup('g1', 'Nhóm 1', [
          BillParticipant('u1', 'An'),
          BillParticipant('u3', 'Chi'),
        ]),
      ];
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsNothing);
      expect(
        c.toApplyPayload(allowedParticipantIds: const {'u1', 'u3'}).items[0].beneficiaryIds,
        isEmpty,
      );

      // Losing our own membership also invalidates the scope itself.
      groups.value = const [
        BillGroup('g1', 'Group', [BillParticipant('u2', 'Other')]),
      ];
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-quick-total')), findsNothing);

      // Entire group g1 is revoked -> blocks apply, hides quick total, clears chips.
      groups.value = const [];
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-quick-total')), findsNothing);
      expect(
        t.widget<FilledButton>(find.byKey(const Key('ocr-apply'))).onPressed,
        isNull,
      );
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);

      // Restore g1 without manually clearing the selection -> suggestion appears, then expire session -> fails closed immediately.
      expect(c.beneficiaryIdsFor(0), isEmpty);
      expect(c.toApplyPayload().items.first.beneficiaryIds, isEmpty);
      groups.value = const [
        BillGroup('g1', 'Nhóm 1', [
          BillParticipant('u1', 'An'),
          BillParticipant('u2', 'Bình'),
        ]),
      ];
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsOneWidget);

      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsOneWidget);

      session.value = const SessionState(
        mode: AppMode.authenticated,
        userId: 'u1',
        displayName: 'An',
        sessionExpired: true,
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
      expect(find.byKey(const Key('ocr-line-0-selected-beneficiaries')), findsNothing);
    });

    testWidgets(
        'stale cache (>7d), cancelled/evicted bills, StateError, and account switch fail closed',
        (t) async {
      setTallViewport(t);
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _EmptyApiClient();
      final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'u1');
      final now = DateTime.now().toUtc();
      await t.runAsync(() async {
        // Stale (> 7 days) + CANCELLED bill must produce 0 suggestions.
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_stale',
          version: 1,
          fetchedAt: now.subtract(const Duration(days: 8)),
          payload: cachedBill(
            'b_stale',
            groupId: 'g1',
            items: const [
              (name: 'Cà phê sữa đá', ids: ['u1', 'u2'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_cancelled',
          version: 2,
          fetchedAt: now,
          payload: cachedBill(
            'b_cancelled',
            groupId: 'g1',
            status: BillStatus.cancelled,
            items: const [
              (name: 'Bánh mì thịt', ids: ['u2'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
      });
      final source = BillRepositoryBeneficiaryHistorySource(
        repository: repo,
        scopeNamespace: 'user:u1',
        localDb: db,
        cacheStore: cache,
        userId: 'u1',
      );
      addTearDown(source.dispose);

      final c = multiLineReview(initialScope: 'GROUP', initialGroupId: 'g1');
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
            beneficiarySuggesterProvider.overrideWithValue(
              HistoryBeneficiarySuggester(source),
            ),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
      expect(find.byKey(const Key('ocr-line-1-beneficiary-suggestion')), findsNothing);

      // Fresh bill in u1, then evict group cache via deleteBillsForScope -> cleared.
      await t.runAsync(() async {
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_fresh',
          version: 1,
          fetchedAt: now,
          payload: cachedBill(
            'b_fresh',
            groupId: 'g1',
            items: const [
              (name: 'Cà phê sữa đá', ids: ['u1', 'u2'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
        await cache.deleteBillsForScope(userId: 'u1', groupId: 'g1');
        source.invalidateCache();
      });
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);

      // Suggester throwing StateError fails closed without crashing UI.
      final throwing = _SpyBatchSuggester((_) => Future.error(StateError('stale')));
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
            beneficiarySuggesterProvider.overrideWithValue(throwing),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);

      // Account switch u1 -> u2 must reject mismatched user:u1 suggestions.
      final u1OnlySuggester = _SpyBatchSuggester((_) async => const {
            0: BeneficiarySuggestion(
              beneficiaryIds: ['u1', 'u2'],
              matchCount: 2,
              reasonText: 'u1',
            ),
          });
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: 'u2',
                displayName: 'Bình',
              ),
            ),
            beneficiarySuggesterProvider.overrideWithValue(u1OnlySuggester),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(u1OnlySuggester.calls, isEmpty);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
    });

    testWidgets(
        'manual edit, CorrectionMemory tap, Undo restore, and delete-during-async preserve user intent without index shift',
        (t) async {
      setTallViewport(t);
      final line0Completer = Completer<Map<int, BeneficiarySuggestion>>();
      var callIndex = 0;
      final spy = _SpyBatchSuggester((req) {
        callIndex++;
        if (callIndex == 1) {
          return Future.value(const {
            0: BeneficiarySuggestion(
              beneficiaryIds: ['u1', 'u2'],
              matchCount: 2,
              reasonText: '2 lần',
            ),
            1: BeneficiarySuggestion(
              beneficiaryIds: ['u3'],
              matchCount: 2,
              reasonText: '2 lần',
            ),
          });
        }
        if (req.itemNames.length == 2 && req.itemNames[0] == 'Cà phê đặc biệt') {
          return Future.value(const {
            0: BeneficiarySuggestion(
              beneficiaryIds: ['u3'],
              matchCount: 3,
              reasonText: 'Gợi ý mới khác',
            ),
          });
        }
        return line0Completer.future;
      });
      final fakeMemory = _FakeCorrectionMemory({
        ('GROUP:g1', 'Cà phê đặc biệt'): (
          name: 'Cà phê đặc biệt VIP',
          category: ItemCategory.groceries,
        ),
      });
      final c = multiLineReview(initialScope: 'GROUP', initialGroupId: 'g1');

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
            beneficiarySuggesterProvider.overrideWithValue(spy),
          ],
          child: MaterialApp(
            home: OcrReviewScreen(
              controller: c,
              memoryScope: const (namespace: 'user:u1', context: 'GROUP:g1'),
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm 1', [
                  BillParticipant('u1', 'An'),
                  BillParticipant('u2', 'Bình'),
                  BillParticipant('u3', 'Chi'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();

      // User confirms [u1, u2] on line 0.
      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.pumpAndSettle();
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);

      // Edit line 0 in OcrEditLineScreen -> user choice [u1, u2] MUST NOT be overwritten by new suggestion [u3].
      await t.tap(find.byTooltip('Sửa dòng OCR 1'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('ocr-name')), 'Cà phê đặc biệt');
      await t.enterText(find.byKey(const Key('ocr-price')), '35000');
      await t.tap(find.byKey(const Key('ocr-save-line')));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);
      expect(c.items[0].unitPriceVnd, 35000);

      // Apply CorrectionMemory chip -> user choice [u1, u2] remains untouched.
      await t.tap(find.byKey(const Key('ocr-line-0-correction-chip-name')));
      await t.pumpAndSettle();
      expect(c.items[0].name, 'Cà phê đặc biệt VIP');
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);

      // Delete line 0 and Undo in the same group -> restores [u1, u2].
      await t.tap(find.byTooltip('Xóa dòng OCR 1'));
      await t.pumpAndSettle();
      expect(c.items.single.name, 'Bánh mì thịt');
      expect(c.beneficiaryIdsFor(0), isEmpty);

      // Completing an earlier in-flight request after delete must NOT shift index.
      line0Completer.complete(const {
        0: BeneficiarySuggestion(
          beneficiaryIds: ['u2'],
          matchCount: 9,
          reasonText: 'should be cancelled',
        ),
      });
      await t.pump();
      expect(find.text('Gợi ý: Bình'), findsNothing);

      await t.tap(find.text('Hoàn tác'));
      await t.pumpAndSettle();
      expect(c.items[0].name, 'Cà phê đặc biệt VIP');
      expect(c.beneficiaryIdsFor(0), ['u1', 'u2']);

      // Cross-group undo guard: remove in g1, switch to g2, restore -> empty beneficiaries.
      final removedFromG1 = c.remove(0);
      c.setPreferredScope('GROUP', groupId: 'g2');
      c.restore(removedFromG1);
      expect(c.beneficiaryIdsFor(0), isEmpty);
    });

    testWidgets(
        'renders CorrectionHints and 4-member beneficiary chips cleanly at 360x800 TextScaler 1.2x',
        (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final spy = _SpyBatchSuggester((_) async => const {
            0: BeneficiarySuggestion(
              beneficiaryIds: ['u1', 'u2', 'u3', 'u4'],
              matchCount: 3,
              reasonText: 'Cả nhóm 4 người',
            ),
          });
      final fakeMemory = _FakeCorrectionMemory({
        ('GROUP:g1', 'Ca phe sua'): (
          name: 'Cà phê sữa đặc biệt ít đường',
          category: ItemCategory.groceries,
        ),
      });
      final c = multiLineReview(
        initialScope: 'GROUP',
        initialGroupId: 'g1',
        items: [
          _item(name: 'Ca phe sua', unitPriceVnd: 29000, lineTotalVnd: 29000),
        ],
      );
      c.applyBeneficiarySuggestion(
        0,
        const ['u1', 'u2', 'u3', 'u4'],
        allowedParticipantIds: const {'u1', 'u2', 'u3', 'u4'},
      );

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: 'u1',
                displayName: 'Nguyễn An',
              ),
            ),
            correctionMemoryProvider.overrideWithValue(fakeMemory),
            beneficiarySuggesterProvider.overrideWithValue(spy),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.2)),
              child: child!,
            ),
            home: OcrReviewScreen(
              controller: c,
              memoryScope: const (namespace: 'user:u1', context: 'GROUP:g1'),
              allowScopeSelection: true,
              availableGroups: const [
                BillGroup('g1', 'Nhóm Ăn Trưa', [
                  BillParticipant('u1', 'Nguyễn An'),
                  BillParticipant('u2', 'Trần Bình'),
                  BillParticipant('u3', 'Lê Minh Chi'),
                  BillParticipant('u4', 'Phạm Quốc Huy'),
                ]),
              ],
              beneficiaryScopeNamespace: 'user:u1',
              onQuickTotal: (_) {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();

      await scrollUntilFound(
        t,
        find.text('Người hưởng: Nguyễn An, Trần Bình +2'),
      );
      expect(find.text('Người hưởng: Nguyễn An, Trần Bình +2'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets(
        'OcrScanScreen wires aiBeneficiaryOverrides for DIRECT scope without extra HTTP',
        (t) async {
      setTallViewport(t);
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _EmptyApiClient();
      final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'u1');
      await t.runAsync(() async {
        await cache.put(
          userId: 'u1',
          entityType: 'BILL',
          entityId: 'b_scan_direct',
          version: 1,
          fetchedAt: DateTime.now().toUtc(),
          payload: cachedBill(
            'b_scan_direct',
            groupId: null,
            items: const [
              (name: 'Trà sữa', ids: ['u1', 'u2'], category: 'FOOD_DRINK'),
            ],
          ).toJson(),
        );
      });
      final source = _ControlledHistory(
        repository: repo, localDb: db, cacheStore: cache,
      );
      addTearDown(source.dispose);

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
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant('u1', 'An'),
              BillParticipant('u2', 'Bình'),
            ]),
            ...aiBeneficiaryOverrides(source),
          ],
          child: const MaterialApp(
            home: OcrScanScreen(
              memoryScope: (namespace: 'user:u1', context: 'DIRECT'),
            ),
          ),
        ),
      );

      ProviderScope.containerOf(t.element(find.byType(OcrScanScreen)), listen: false)
          .read(billParticipantsProvider);
      await t.tap(find.byKey(const Key('ocr-toggle-paste-text')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('ocr-paste-text-field')),
        'Trà sữa 1 x 30000 30000',
      );
      await scrollAndTap(t, find.byKey(const Key('ocr-parse-text-submit')));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();

      await scrollUntilFound(
        t,
        find.byKey(const Key('ocr-line-0-beneficiary-suggestion')),
      );
      expect(find.text('Gợi ý: An, Bình'), findsOneWidget);
      final controller = t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen)).controller;
      expect(source.reads, 2);
      source.invalidateCache();
      source.gate = Completer<void>();
      final beforeTap = source.reads;
      final chip = find.byKey(const Key('ocr-line-0-beneficiary-suggestion'));
      await t.tap(chip);
      await t.tap(chip);
      await t.pump();
      expect(source.reads, beforeTap + 1);
      // A new explicit choice wins over both pending chip taps.
      controller.applyBeneficiarySuggestion(0, ['u1'], allowedParticipantIds: {'u1', 'u2'});
      controller.clearBeneficiaries(0);
      source.gate!.complete();
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(controller.beneficiaryIdsFor(0), isEmpty);
      expect(chip, findsOneWidget);
      source.gate = Completer<void>();
      await t.tap(chip);
      controller.setPreferredScope('PERSONAL');
      controller.setPreferredScope('DIRECT');
      await t.pump();
      source.gate!.complete();
      source.gate = null;
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(controller.beneficiaryIdsFor(0), isEmpty);
      await t.runAsync(() => cache.clearForUser('u1'));
      await t.tap(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(controller.beneficiaryIdsFor(0), isEmpty);
      expect(find.byKey(const Key('ocr-line-0-beneficiary-suggestion')), findsNothing);
      expect(api.calls, isEmpty);
    });
  });

  group('AI13 — OCR to BillEditorController & BillEditorScreen integration', () {
    setUpAll(() {
      sqfliteFfiInit();
    });

    const an = BillParticipant(BillFixtures.an, 'An');
    const binh = BillParticipant(BillFixtures.binh, 'Bình');
    const chi = BillParticipant(BillFixtures.chi, 'Chi');
    const g1 = BillGroup(BillFixtures.groupId, 'Nhà chung', [an, binh]);
    const g2 = BillGroup('group_other', 'Nhóm khác', [an, chi]);
    const authSession = SessionState(
      mode: AppMode.authenticated,
      userId: BillFixtures.an,
      displayName: 'An',
    );

    BillItemInput itemInput(
      String name, {
      int price = 50000,
      List<String> beneficiaryIds = const [],
    }) =>
        BillItemInput(
          name: name,
          unit: 'phần',
          unitPriceVnd: price,
          quantity: ExactQuantity.parse('1'),
          categoryCode: ItemCategory.foodDrink,
          beneficiaryIds: beneficiaryIds,
        );

    BillDetail editorHistoryBill(
      String id, {
      String? groupId,
      required List<({String name, List<String> ids})> items,
    }) {
      return BillDetail.fromJson({
        ...BillFixtures.h01.toJson(),
        'id': id,
        'owner_id': BillFixtures.an,
        'payer_id': BillFixtures.an,
        'scope': groupId == null ? 'DIRECT' : 'GROUP',
        'group_id': groupId,
        'status': BillStatus.confirmed.jsonValue,
        'version': 1,
        'confirmed_at': '2026-12-16T09:00:00Z',
        'items': [
          for (var i = 0; i < items.length; i++)
            {
              'id': '$id-item-$i',
              'name': items[i].name,
              'unit': 'phần',
              'quantity': '1',
              'unit_price_vnd': 10000 * items[i].ids.length,
              'line_total_vnd': 10000 * items[i].ids.length,
              'category_code': 'FOOD_DRINK',
              'allocations': [
                for (final idVal in items[i].ids)
                  {
                    'beneficiary_id': idVal,
                    'display_name': idVal,
                    'share_amount_vnd': 10000,
                  },
              ],
            },
        ],
      });
    }

    Future<({BillEditorController editor, SpyRepo repo, _EmptyApiClient api})>
        pumpEditorWithOcr(
      WidgetTester t, {
      required ExmaLocalDb db,
      required AccountReadCacheStore cache,
      List<BillGroup> groups = const [g1, g2],
      List<BillParticipant> participants = const [an, binh, chi],
      String? draftId,
      ReceiptImagePicker? picker,
    }) async {
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final api = _EmptyApiClient();
      final remoteRepo = RemoteBillRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.an,
      );
      final historySource = BillRepositoryBeneficiaryHistorySource(
        repository: remoteRepo,
        scopeNamespace: 'user:${BillFixtures.an}',
        localDb: db,
        cacheStore: cache,
        userId: BillFixtures.an,
      );
      addTearDown(historySource.dispose);

      final repo = SpyRepo();
      final router = createBillRouter(initialLocation: draftId == null
          ? '/bills/new' : '/bills/$draftId/edit');
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(authSession),
            billParticipantsProvider.overrideWithValue(participants),
            billGroupsProvider.overrideWithValue(groups),
            mockOcrScenarioProvider.overrideWith((_) => MockOcrScenario.clear),
            mockOcrServiceProvider.overrideWith(
              (ref) => MockOcrService(
                scenario: ref.watch(mockOcrScenarioProvider),
                bundle: FixtureBundle(),
              ),
            ),
            receiptImagePickerProvider.overrideWithValue(picker ?? FakePicker()),
            ...aiBeneficiaryOverrides(historySource),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      final container =
          ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      return (
        editor: container.read(billEditorProvider(draftId ?? 'new')),
        repo: repo,
        api: api,
      );
    }

    testWidgets(
        'E2E PERSONAL -> GROUP from Step 0 preserves preferredGroupId, tapped AI11 beneficiaries, and unchosen rows without auto-confirm',
        (t) async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      await t.runAsync(() async {
        await cache.put(
          userId: BillFixtures.an,
          entityType: 'BILL',
          entityId: 'b_hist_g1',
          version: 1,
          fetchedAt: DateTime.now().toUtc(),
          payload: editorHistoryBill(
            'b_hist_g1',
            groupId: BillFixtures.groupId,
            items: const [
              (name: 'Pizza', ids: [BillFixtures.an, BillFixtures.binh]),
            ],
          ).toJson(),
        );
      });

      final (:editor, :repo, :api) = await pumpEditorWithOcr(
        t,
        db: db,
        cache: cache,
      );
      expect(editor.scope, 'PERSONAL');

      await tap(t, find.byKey(const Key('step0-scan-receipt')));
      await tap(t, find.text('Chọn từ thư viện'));
      expect(find.text('Kiểm tra hóa đơn'), findsOneWidget);

      await tap(t, find.byKey(const Key('ocr-scope-group')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();

      expect(
        find.byKey(const Key('ocr-line-0-beneficiary-suggestion')),
        findsOneWidget,
      );
      expect(find.text('Gợi ý: An, Bình'), findsOneWidget);
      // Do not infer beneficiaries for items without history or tap.
      expect(
        find.byKey(const Key('ocr-line-1-beneficiary-suggestion')),
        findsNothing,
      );

      await tap(t, find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('ocr-line-0-selected-beneficiaries')),
        findsOneWidget,
      );

      await tap(t, find.byKey(const Key('ocr-apply')));

      expect(find.textContaining('Bước 2/3'), findsOneWidget);
      expect(editor.scope, 'GROUP');
      expect(editor.groupId, BillFixtures.groupId);
      expect(editor.items.map((i) => i.name), ['Pizza', 'Mì', 'Nước']);
      expect(
        editor.items[0].beneficiaryIds,
        [BillFixtures.an, BillFixtures.binh],
      );
      expect(editor.items[1].beneficiaryIds, isEmpty);
      expect(editor.items[2].beneficiaryIds, isEmpty);
      expect(find.text('An, Bình'), findsOneWidget);
      expect(find.text('Chưa gán người hưởng'), findsNWidgets(2));
      expect(editor.canConfirm, isFalse);
      expect(editor.confirmed, isNull);
      expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
      expect(api.calls, isEmpty);
    });

    testWidgets(
        'E2E PERSONAL -> DIRECT preserves DIRECT scope and tapped AI11 beneficiaries in BillEditorScreen',
        (t) async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      await t.runAsync(() async {
        await cache.put(
          userId: BillFixtures.an,
          entityType: 'BILL',
          entityId: 'b_hist_direct',
          version: 1,
          fetchedAt: DateTime.now().toUtc(),
          payload: editorHistoryBill(
            'b_hist_direct',
            groupId: null,
            items: const [
              (name: 'Pizza', ids: [BillFixtures.an, BillFixtures.chi]),
            ],
          ).toJson(),
        );
      });

      final (:editor, :repo, :api) = await pumpEditorWithOcr(
        t,
        db: db,
        cache: cache,
      );

      await tap(t, find.byKey(const Key('step0-scan-receipt')));
      await tap(t, find.text('Chọn từ thư viện'));
      await tap(t, find.byKey(const Key('ocr-scope-direct')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();

      expect(find.text('Gợi ý: An, Chi'), findsOneWidget);
      await tap(t, find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpAndSettle();

      await tap(t, find.byKey(const Key('ocr-apply')));

      expect(find.textContaining('Bước 2/3'), findsOneWidget);
      expect(editor.scope, 'DIRECT');
      expect(editor.groupId, isNull);
      expect(
        editor.items[0].beneficiaryIds,
        [BillFixtures.an, BillFixtures.chi],
      );
      expect(editor.items[1].beneficiaryIds, isEmpty);
      expect(editor.items[2].beneficiaryIds, isEmpty);
      expect(find.text('An, Chi'), findsOneWidget);
      expect(find.byKey(const Key('toggle-add-participant')), findsOneWidget);
      expect(repo.confirms, 0);
      expect(api.calls, isEmpty);
    });

    testWidgets(
        'E2E GROUP -> PERSONAL switches editor to PERSONAL owner-only without leaking auto-owner back to GROUP',
        (t) async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final (:editor, :repo, :api) = await pumpEditorWithOcr(
        t,
        db: db,
        cache: cache,
      );

      editor.setScope('GROUP', group: BillFixtures.groupId);
      editor.step = 1;
      editor.changed();
      await t.pumpAndSettle();

      await tap(t, find.byKey(const Key('scan-receipt')));
      await tap(t, find.text('Chọn từ thư viện'));
      await tap(t, find.byKey(const Key('ocr-scope-personal')));
      await tap(t, find.byKey(const Key('ocr-apply')));

      expect(editor.scope, 'PERSONAL');
      expect(editor.groupId, isNull);
      expect(
        editor.items.every(
          (i) =>
              i.beneficiaryIds.length == 1 &&
              i.beneficiaryIds.single == BillFixtures.an,
        ),
        isTrue,
      );

      // Switching back to GROUP leaves newly applied OCR items unassigned.
      editor.setScope('GROUP', group: BillFixtures.groupId);
      expect(editor.items.every((i) => i.beneficiaryIds.isEmpty), isTrue);
      expect(repo.confirms, 0);
      expect(api.calls, isEmpty);
    });

    testWidgets(
        'BillEditorScreen rejects revoked group OcrApplyPayload and shows safe SnackBar',
        (t) async {
      final groupsState = StateProvider<List<BillGroup>>((_) => const [g1]);
      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final repo = SpyRepo();
      final router = GoRouter(
        initialLocation: '/bills/new',
        routes: [
          GoRoute(
            path: '/bills/new',
            builder: (_, __) => const BillEditorScreen(draftId: 'new'),
          ),
          GoRoute(
            path: '/bills/new/ocr',
            builder: (context, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  key: const Key('fake-ocr-pop-revoked-group'),
                  onPressed: () {
                    context.pop(
                      OcrApplyPayload(
                        items: [
                          itemInput(
                            'Pizza',
                            beneficiaryIds: const [
                              BillFixtures.an,
                              BillFixtures.binh,
                            ],
                          ),
                        ],
                        preferredScope: 'GROUP',
                        preferredGroupId: BillFixtures.groupId,
                      ),
                    );
                  },
                  child: const Text('Pop stale group payload'),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(authSession),
            billParticipantsProvider.overrideWithValue(const [an, binh]),
            billGroupsProvider.overrideWith((ref) => ref.watch(groupsState)),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      final container =
          ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final editor = container.read(billEditorProvider('new'));
      expect(editor.scope, 'PERSONAL');

      await tap(t, find.byKey(const Key('step0-scan-receipt')));
      expect(find.byKey(const Key('fake-ocr-pop-revoked-group')), findsOneWidget);
      // Group membership is revoked while user is reviewing OCR.
      container.read(groupsState.notifier).state = const [];
      await t.pump();
      await tap(t, find.byKey(const Key('fake-ocr-pop-revoked-group')));
      expect(t.takeException(), isNull);

      expect(editor.scope, 'PERSONAL');
      expect(editor.groupId, isNull);
      expect(editor.items, isEmpty);
      expect(editor.step, 0);
      expect(find.byKey(const Key('fake-ocr-pop-revoked-group')), findsNothing);
      expect(
        find.text('Nháp đã thay đổi trạng thái. Chưa áp dụng kết quả OCR.'),
        findsOneWidget,
      );
      expect(editor.scope, 'PERSONAL');
      expect(editor.groupId, isNull);
      expect(editor.items, isEmpty);
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
    });

    for (final imageCase in ['pending', 'attached', 'separate', 'revoked']) {
      testWidgets('declining OCR scope preserves draft image for $imageCase',
          (t) async {
        final db = ExmaLocalDb(
            factory: databaseFactoryFfiNoIsolate,
            customPath: inMemoryDatabasePath);
        addTearDown(db.close);
        addTearDown(ReceiptImageMemoryStore.clearForTest);
        final oldPath = 'old-receipt.png';
        final newPath = ['separate', 'revoked'].contains(imageCase)
            ? 'new-receipt.png'
            : oldPath;
        final picker = _TrackingOcrPicker(newPath);
        final (:editor, :repo, :api) = await pumpEditorWithOcr(t,
            db: db, cache: AccountReadCacheStore(db), picker: picker);
        ReceiptImageMemoryStore.activateSession(
            'authenticated:${BillFixtures.an}');
        final bytes = base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aFhQAAAAASUVORK5CYII=');
        ReceiptImageMemoryStore.registerPickedBytes(oldPath, bytes);
        editor.setScope('DIRECT');
        editor.putItem(itemInput('Old',
            beneficiaryIds: [BillFixtures.an, BillFixtures.binh]));
        if (imageCase == 'attached') {
          editor.attachedImagePath = oldPath;
        } else {
          editor.pendingImagePath = oldPath;
        }
        editor.merchantName = 'Original merchant';
        editor.purchaseDateEdited = true;
        editor.step = 1;
        editor.changed();
        editor.error = 'Original warning';
        final before = editor.input.toJson();
        final imageState = (
          editor.pendingImagePath,
          editor.attachedImagePath,
          editor.imageError
        );
        final otherState =
            (editor.step, editor.error, editor.purchaseDateEdited);
        var notifications = 0;
        editor.addListener(() => notifications++);
        await t.pumpAndSettle();
        await tap(t, find.byKey(const Key('scan-receipt')));
        ReceiptImageMemoryStore.registerPickedBytes(newPath, bytes);
        await tap(t, find.text('Chọn từ thư viện'));
        await tap(t, find.byKey(const Key('ocr-scope-group')));
        await tap(t, find.byKey(const Key('ocr-apply')));
        expect(
            find.textContaining(
                'Việc này có thể thay đổi tỷ lệ chia và phần tiền của các món đã có.'),
            findsOneWidget);
        if (imageCase == 'revoked') {
          editor.updateGroups([]);
          expect(notifications, 1);
          notifications = 0;
          await tap(t, find.byKey(const Key('ocr-change-draft-scope')));
        } else if (imageCase == 'separate') {
          Navigator.of(
                  t.element(find.byKey(const Key('ocr-existing-scope-dialog'))))
              .pop();
          await t.pumpAndSettle();
        } else {
          await tap(t, find.byKey(const Key('ocr-keep-draft')));
        }
        expect(editor.input.toJson(), before);
        expect((
          editor.pendingImagePath,
          editor.attachedImagePath,
          editor.imageError
        ), imageState);
        expect(
            (editor.step, editor.error, editor.purchaseDateEdited), otherState);
        expect(notifications, 0);
        expect(ReceiptImageMemoryStore.getBytes(oldPath), orderedEquals(bytes));
        expect(picker.discarded,
            ['separate', 'revoked'].contains(imageCase) ? [newPath] : isEmpty);
        if (newPath != oldPath)
          expect(ReceiptImageMemoryStore.getBytes(newPath), isNull);
        expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
        expect(api.calls, isEmpty);
      });
    }

    for (final initialScope in ['DIRECT', 'GROUP']) {
      testWidgets(
          'populated $initialScope draft requires consent before OCR changes its group',
          (t) async {
        final db = ExmaLocalDb(
            factory: databaseFactoryFfiNoIsolate,
            customPath: inMemoryDatabasePath);
        addTearDown(db.close);
        final cache = AccountReadCacheStore(db);
        await t.runAsync(() => cache.put(
              userId: BillFixtures.an,
              entityType: 'BILL',
              entityId: 'new_group_history',
              version: 1,
              fetchedAt: DateTime.now().toUtc(),
              payload: editorHistoryBill('new_group_history',
                  groupId: g2.id,
                  items: const [
                    (name: 'Pizza', ids: [BillFixtures.an, BillFixtures.chi])
                  ]).toJson(),
            ));
        final (:editor, :repo, :api) =
            await pumpEditorWithOcr(t, db: db, cache: cache);
        editor.setScope(initialScope,
            group: initialScope == 'GROUP' ? g1.id : null);
        final old = BillItemInput(
          name: 'Old split',
          unit: 'part',
          unitPriceVnd: 50000,
          quantity: ExactQuantity.parse('1'),
          beneficiaryIds: const [BillFixtures.an, BillFixtures.binh],
          splitMode: 'PERCENT',
          beneficiaryWeights: const {
            BillFixtures.an: 30,
            BillFixtures.binh: 70
          },
        );
        editor.putItem(old);
        editor
            .putItem(itemInput('Old valid', beneficiaryIds: [BillFixtures.an]));
        final before = editor.items.map((i) => i.toJson()).toList();
        editor.step = 1;
        editor.changed();
        await t.pumpAndSettle();
        await tap(t, find.byKey(const Key('scan-receipt')));
        await tap(t, find.text('Chọn từ thư viện'));
        await tap(t, find.byKey(const Key('ocr-scope-group')));
        await tap(t, find.byKey(const Key('ocr-scope-group-dropdown')));
        await tap(t, find.text(g2.name).last);
        await tap(t, find.byKey(const Key('ocr-apply')));
        expect(
            find.byKey(const Key('ocr-existing-scope-dialog')), findsOneWidget);
        expect(editor.items.map((i) => i.toJson()).toList(), before);
        expect(editor.scope, initialScope);
        await tap(t, find.byKey(const Key('ocr-keep-draft')));
        expect(editor.items.map((i) => i.toJson()).toList(), before);
        expect(editor.scope, initialScope);
        expect(editor.pendingImagePath, isNull);
        expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
        expect(api.calls, isEmpty);
        await tap(t, find.byKey(const Key('scan-receipt')));
        await tap(t, find.text('Chọn từ thư viện'));
        await tap(t, find.byKey(const Key('ocr-scope-group')));
        await tap(t, find.byKey(const Key('ocr-scope-group-dropdown')));
        await tap(t, find.text(g2.name).last);
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pumpAndSettle();
        await tap(
            t, find.byKey(const Key('ocr-line-0-beneficiary-suggestion')));
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pumpAndSettle();
        await tap(t, find.byKey(const Key('ocr-apply')));
        await tap(t, find.byKey(const Key('ocr-change-draft-scope')));
        expect(editor.scope, 'GROUP');
        expect(editor.groupId, g2.id);
        expect(editor.items.length, 5);
        // Compare old rows with the normal scope change after explicit consent.
        final normal = BillEditorController(
            SpyRepo(), authSession, [an, binh, chi], [g1, g2]);
        addTearDown(normal.dispose);
        normal.setScope(initialScope,
            group: initialScope == 'GROUP' ? g1.id : null);
        normal.putItem(old);
        normal
            .putItem(itemInput('Old valid', beneficiaryIds: [BillFixtures.an]));
        normal.setScope('GROUP', group: g2.id);
        expect(editor.items.take(2).map((i) => i.toJson()).toList(),
            normal.items.map((i) => i.toJson()).toList());
        expect(editor.items[0].beneficiaryIds, [BillFixtures.an]);
        expect(editor.items[0].splitMode, 'EQUAL');
        expect(editor.items[2].beneficiaryIds,
            [BillFixtures.an, BillFixtures.chi]);
        expect(editor.items.skip(3).every((i) => i.beneficiaryIds.isEmpty),
            isTrue);
        expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
      });
    }

    testWidgets('persisted draft keeps old rows when OCR uses the same scope',
        (t) async {
      final db = ExmaLocalDb(
          factory: databaseFactoryFfiNoIsolate,
          customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      final (:editor, :repo, :api) = await pumpEditorWithOcr(
        t,
        db: db,
        cache: AccountReadCacheStore(db),
        draftId: BillFixtures.h02.id,
        groups: const [
          BillGroup(BillFixtures.groupId, 'Home', [an, binh, chi]),
          g2
        ],
      );
      expect(editor.saved?.id, BillFixtures.h02.id);
      expect(editor.items.length, 3);
      final previous = editor.items.map((i) => i.toJson()).toList();
      editor.step = 1;
      editor.changed();
      await t.pumpAndSettle();
      await tap(t, find.byKey(const Key('scan-receipt')));
      await tap(t, find.text('Chọn từ thư viện'));
      await tap(t, find.byKey(const Key('ocr-apply')));
      expect(find.byKey(const Key('ocr-existing-scope-dialog')), findsNothing);
      expect(editor.items.length, 6);
      expect(editor.items.take(3).map((i) => i.toJson()).toList(), previous);
      expect(
          editor.items.skip(3).every((i) => i.beneficiaryIds.isEmpty), isTrue);
      expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
      expect(api.calls, isEmpty);
    });

    testWidgets(
        'populated shared draft restores old splits after OCR PERSONAL round trip',
        (t) async {
      final db = ExmaLocalDb(
          factory: databaseFactoryFfiNoIsolate,
          customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      final (:editor, :repo, :api) =
          await pumpEditorWithOcr(t, db: db, cache: AccountReadCacheStore(db));
      editor.setScope('GROUP', group: g1.id);
      editor.putItem(BillItemInput(
        name: 'Existing',
        unit: 'part',
        unitPriceVnd: 50000,
        quantity: ExactQuantity.parse('1'),
        beneficiaryIds: const [BillFixtures.an, BillFixtures.binh],
        splitMode: 'RATIO',
        beneficiaryWeights: const {BillFixtures.an: 2, BillFixtures.binh: 3},
      ));
      final original = editor.items.single.toJson();
      editor.step = 1;
      editor.changed();
      await t.pumpAndSettle();
      await tap(t, find.byKey(const Key('scan-receipt')));
      await tap(t, find.text('Chọn từ thư viện'));
      await tap(t, find.byKey(const Key('ocr-scope-personal')));
      await tap(t, find.byKey(const Key('ocr-apply')));
      expect(
          find.byKey(const Key('ocr-existing-scope-dialog')), findsOneWidget);
      await tap(t, find.byKey(const Key('ocr-change-draft-scope')));
      expect(editor.scope, 'PERSONAL');
      expect(editor.items.length, 4);
      expect(
          editor.items.every((i) =>
              i.beneficiaryIds.length == 1 &&
              i.beneficiaryIds.single == BillFixtures.an),
          isTrue);
      editor.setScope('GROUP', group: g1.id);
      expect(editor.items.first.toJson(), original);
      expect(
          editor.items.skip(1).every((i) => i.beneficiaryIds.isEmpty), isTrue);
      expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
      expect(api.calls, isEmpty);
    });

    test('Manual and OCR scope changes reset payer only on a real change', () {
      final e = BillEditorController(
          SpyRepo(), authSession, [an, binh, chi], [g1, g2]);
      addTearDown(e.dispose);
      e.setScope('GROUP', group: g1.id);
      e.payerId = BillFixtures.binh;
      e.setScope('GROUP', group: g1.id);
      expect(e.payerId, BillFixtures.binh);
      e.setScope('GROUP', group: g2.id);
      expect(e.payerId, isNull);
      e.payerId = BillFixtures.chi;
      e.discountVnd = 5000;
      e.extraFeeVnd = 2000;
      expect(e.applyOcrPayload(OcrApplyPayload(items: [itemInput('A')])), isTrue);
      expect(e.payerId, BillFixtures.chi);
      final payload = OcrApplyPayload(
          items: [itemInput('B')], preferredScope: 'PERSONAL');
      expect(e.applyOcrPayload(payload), isFalse);
      expect(e.payerId, BillFixtures.chi);
      expect(e.applyOcrPayload(payload, allowExistingScopeChange: true), isTrue);
      expect(e.payerId, isNull);
      expect(e.total, 97000);
    });

    test('An OCR discount cannot hide an overflowing subtotal', () {
      final e = BillEditorController(
          SpyRepo(), authSession, [an, binh, chi], [g1, g2]);
      addTearDown(e.dispose);
      e.putItem(itemInput('Existing'));
      e.discountVnd = 50000;
      final incoming = [itemInput('Overflow', price: 9223372036854775807)];
      expect(e.appendOcrItems(incoming), isFalse);
      expect(e.applyOcrPayload(OcrApplyPayload(items: incoming)), isFalse);
      expect(e.items.single.name, 'Existing');
      expect(e.discountVnd, 50000);
    });

    test(
        'OCR scope change publishes one complete state and rejects overflow unchanged',
        () {
      final e = BillEditorController(
          SpyRepo(), authSession, [an, binh, chi], [g1, g2]);
      addTearDown(e.dispose);
      e.setScope('DIRECT');
      e.putItem(itemInput('Old',
          beneficiaryIds: [BillFixtures.an, BillFixtures.binh]));
      final states = <(String, int)>[];
      final headers = <(String, String?, int, String, bool)>[];
      e.addListener(() {
        states.add((e.scope, e.items.length));
        headers.add((e.merchantName, e.pendingImagePath, e.step,
            e.purchaseDate, e.purchaseDateEdited));
      });
      final applied = e.applyOcrPayload(
          OcrApplyPayload(
            items: [
              itemInput('New',
                  beneficiaryIds: [BillFixtures.an, BillFixtures.chi])
            ],
            preferredScope: 'GROUP',
            preferredGroupId: g2.id,
            merchantGuess: 'New merchant',
            imagePath: 'new-picture',
            purchaseDateGuess: '2026-12-01',
          ),
          allowExistingScopeChange: true);
      expect(applied, isTrue);
      expect(states, [('GROUP', 2)]);
      expect(headers, [('New merchant', 'new-picture', 1, '2026-12-01', true)]);
      expect(e.items.first.beneficiaryIds, [BillFixtures.an]);
      expect(e.items.last.beneficiaryIds, [BillFixtures.an, BillFixtures.chi]);
      states.clear();
      headers.clear();
      final previousItems = e.items.map((i) => i.toJson()).toList();
      final previousContext = e.memoryScope;
      expect(
          e.applyOcrPayload(
              OcrApplyPayload(
                items: [itemInput('Overflow', price: 9223372036854775807)],
                preferredScope: 'PERSONAL',
                merchantGuess: 'Must not apply',
                imagePath: 'must-not-attach',
                purchaseDateGuess: '2026-12-01',
              ),
              allowExistingScopeChange: true),
          isFalse);
      expect(e.memoryScope, previousContext);
      expect(e.items.map((i) => i.toJson()).toList(), previousItems);
      expect(e.merchantName, 'New merchant');
      expect(e.pendingImagePath, 'new-picture');
      expect(e.purchaseDate, '2026-12-01');
      expect(states, isEmpty);
      expect(headers, isEmpty);
      // The default controller API also rejects an unconfirmed destructive change.
      expect(
          e.applyOcrPayload(OcrApplyPayload(
            items: [itemInput('Unconfirmed')],
            preferredScope: 'PERSONAL',
          )),
          isFalse);
      expect(e.items.map((i) => i.toJson()).toList(), previousItems);
      expect(states, isEmpty);
    });

    test(
        'BillEditorController.applyOcrPayload rejects invalid/unauthorized scopes atomically without mutating draft',
        () {
      BillEditorController makeEditor({
        SessionState session = authSession,
        List<BillGroup> groups = const [g1],
        List<BillParticipant> participants = const [an, binh],
        String initialScope = 'PERSONAL',
        String? initialGroupId,
      }) {
        final e = BillEditorController(
          SpyRepo(),
          session,
          participants,
          groups,
        )..title = 'Ban đầu';
        if (initialScope != 'PERSONAL') {
          e.setScope(initialScope, group: initialGroupId);
        }
        addTearDown(e.dispose);
        return e;
      }

      final baseItems = [
        itemInput('Phở', beneficiaryIds: const [BillFixtures.an]),
      ];

      // Unknown group ID.
      final e1 = makeEditor();
      expect(
        e1.applyOcrPayload(OcrApplyPayload(
          items: baseItems,
          preferredScope: 'GROUP',
          preferredGroupId: 'missing_group',
        )),
        isFalse,
      );
      expect(e1.scope, 'PERSONAL');
      expect(e1.items, isEmpty);

      // Group exists but user is not a member.
      final e2 = makeEditor(
        groups: const [
          BillGroup('stranger_group', 'Nhóm lạ', [binh, chi]),
        ],
      );
      expect(
        e2.applyOcrPayload(OcrApplyPayload(
          items: baseItems,
          preferredScope: 'GROUP',
          preferredGroupId: 'stranger_group',
        )),
        isFalse,
      );
      expect(e2.scope, 'PERSONAL');
      expect(e2.items, isEmpty);

      // Guest cannot apply GROUP payload.
      final eGuest = makeEditor(
        session: const SessionState(
          mode: AppMode.guestOffline,
          userId: ExmaLocalDb.defaultGuestId,
          displayName: 'Khách',
        ),
      );
      expect(
        eGuest.applyOcrPayload(OcrApplyPayload(
          items: baseItems,
          preferredScope: 'GROUP',
          preferredGroupId: BillFixtures.groupId,
        )),
        isFalse,
      );
      expect(eGuest.scope, 'PERSONAL');
      expect(eGuest.items, isEmpty);

      // Expired session rejected.
      final eExpired = makeEditor(
        session: const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An',
          sessionExpired: true,
        ),
      );
      expect(
        eExpired.applyOcrPayload(OcrApplyPayload(
          items: baseItems,
          preferredScope: 'DIRECT',
        )),
        isFalse,
      );
      expect(eExpired.items, isEmpty);

      // quickTotalOnly payload must never be applied as line items.
      final eQuick = makeEditor();
      expect(
        eQuick.applyOcrPayload(const OcrApplyPayload(
          items: [],
          preferredScope: 'DIRECT',
          quickTotalOnly: true,
          printedTotalVnd: 120000,
        )),
        isFalse,
      );
      expect(eQuick.scope, 'PERSONAL');

      // Conflicting scope/groupId pairs or unsupported scope.
      for (final bad in [
        OcrApplyPayload(
          items: baseItems,
          preferredScope: 'PERSONAL',
          preferredGroupId: BillFixtures.groupId,
        ),
        OcrApplyPayload(
          items: baseItems,
          preferredScope: 'DIRECT',
          preferredGroupId: BillFixtures.groupId,
        ),
        OcrApplyPayload(
          items: baseItems,
          preferredScope: null,
          preferredGroupId: BillFixtures.groupId,
        ),
        OcrApplyPayload(
          items: baseItems,
          preferredScope: 'PUBLIC',
        ),
      ]) {
        final e = makeEditor();
        expect(e.applyOcrPayload(bad), isFalse);
        expect(e.scope, 'PERSONAL');
        expect(e.groupId, isNull);
        expect(e.items, isEmpty);
      }

      // Legacy callers without preferredScope/beneficiaryIds remain compatible.
      final eLegacy = makeEditor(
        initialScope: 'GROUP',
        initialGroupId: BillFixtures.groupId,
      );
      expect(
        eLegacy.applyOcrPayload(
          OcrApplyPayload(
            items: [itemInput('Bún bò')],
            merchantGuess: 'Quán B',
          ),
          expectedScope: eLegacy.memoryScope,
        ),
        isTrue,
      );
      expect(eLegacy.scope, 'GROUP');
      expect(eLegacy.groupId, BillFixtures.groupId);
      expect(eLegacy.merchantName, 'Quán B');
      expect(eLegacy.items.single.beneficiaryIds, isEmpty);
    });

    test(
        'BillEditorController drops rows with partial/out-of-scope beneficiaries instead of shrinking split shares',
        () {
      final editor = BillEditorController(
        SpyRepo(),
        authSession,
        const [an, binh, chi],
        const [g1],
      )..title = 'Nhóm';
      addTearDown(editor.dispose);

      // g1 only allows [an, binh]; chi is out-of-group.
      final applied = editor.applyOcrPayload(
        OcrApplyPayload(
          items: [
            itemInput(
              'Món chứa người ngoài nhóm',
              beneficiaryIds: const [BillFixtures.an, BillFixtures.chi],
            ),
            itemInput(
              'Món hợp lệ',
              beneficiaryIds: const [BillFixtures.an, BillFixtures.binh],
            ),
          ],
          preferredScope: 'GROUP',
          preferredGroupId: BillFixtures.groupId,
        ),
      );

      expect(applied, isTrue);
      expect(editor.scope, 'GROUP');
      expect(editor.groupId, BillFixtures.groupId);
      expect(editor.items[0].beneficiaryIds, isEmpty);
      expect(
        editor.items[1].beneficiaryIds,
        [BillFixtures.an, BillFixtures.binh],
      );
    });
  });
}

class _TrackingOcrPicker extends CorrectingReceiptImagePicker {
  _TrackingOcrPicker(this.path) : super(sourcePicker: FakePicker());
  final String path;
  final discarded = <String>[];
  @override
  Future<String?> pickImage(ImageSource source) async => path;
  @override
  Future<void> discardCopy(String path) async {
    discarded.add(path);
  }
}

class _ControlledHistory extends BillRepositoryBeneficiaryHistorySource {
  _ControlledHistory(
      {required super.repository,
      required super.localDb,
      required super.cacheStore})
      : super(scopeNamespace: 'user:u1', userId: 'u1');
  int reads = 0;
  Completer<void>? gate;
  @override
  Future<List<BeneficiaryHistoryItem>> load(
      {required String scopeNamespace, required String? groupId}) async {
    reads++;
    await gate?.future;
    return super.load(scopeNamespace: scopeNamespace, groupId: groupId);
  }
}

class _EvictingHistory extends BillRepositoryBeneficiaryHistorySource {
  _EvictingHistory(
      {required super.repository,
      required super.localDb,
      required super.cacheStore})
      : super(scopeNamespace: 'user:u1', userId: 'u1');

  final evicted = Completer<void>();
  bool hadRows = false;

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async {
    final rows =
        await super.load(scopeNamespace: scopeNamespace, groupId: groupId);
    if (!evicted.isCompleted) {
      hadRows = rows.isNotEmpty;
      await cacheStore!.deleteBillsForScope(userId: 'u1', groupId: 'g1');
      evicted.complete();
    }
    return rows;
  }
}

class _BatchRequestRecord {
  const _BatchRequestRecord({
    required this.itemNames,
    required this.scopeNamespace,
    required this.groupId,
    required this.allowedParticipantIds,
  });

  final List<String> itemNames;
  final String scopeNamespace;
  final String? groupId;
  final List<String> allowedParticipantIds;
}

class _SpyBatchSuggester implements BatchBeneficiarySuggester {
  _SpyBatchSuggester(this._handler);

  final Future<Map<int, BeneficiarySuggestion>> Function(
      _BatchRequestRecord req) _handler;
  final calls = <_BatchRequestRecord>[];

  @override
  Future<BeneficiarySuggestion?> suggest({
    required String itemName,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
  }) async =>
      null;

  @override
  Future<Map<int, BeneficiarySuggestion>> suggestBatch({
    required List<String> itemNames,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
    List<String?>? categoryCodes,
  }) {
    final record = _BatchRequestRecord(
      itemNames: itemNames,
      scopeNamespace: scopeNamespace,
      groupId: groupId,
      allowedParticipantIds: allowedParticipantIds,
    );
    calls.add(record);
    return _handler(record);
  }
}

class _CountingBatchSuggester implements BatchBeneficiarySuggester {
  _CountingBatchSuggester(this._inner);
  final BatchBeneficiarySuggester _inner;
  int batchCalls = 0;

  @override
  Future<BeneficiarySuggestion?> suggest({
    required String itemName,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
  }) =>
      _inner.suggest(
        itemName: itemName,
        scopeNamespace: scopeNamespace,
        groupId: groupId,
        allowedParticipantIds: allowedParticipantIds,
      );

  @override
  Future<Map<int, BeneficiarySuggestion>> suggestBatch({
    required List<String> itemNames,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
    List<String?>? categoryCodes,
  }) {
    batchCalls++;
    return _inner.suggestBatch(
      itemNames: itemNames,
      scopeNamespace: scopeNamespace,
      groupId: groupId,
      allowedParticipantIds: allowedParticipantIds,
      categoryCodes: categoryCodes,
    );
  }
}

class _EmptyApiClient extends FakeApiClient {
  _EmptyApiClient()
      : super(
          ApiResponse(
            data: const <String, dynamic>{},
            requestId: 'ai13-phase-b-test',
            serverTime: DateTime.utc(2026, 12, 17, 10, 0),
          ),
        );
}
