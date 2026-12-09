import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/presentation/receipt_image_screen.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_receipt_providers.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/ocr/ocr_flow_test.dart' show FakePicker, SpyRepo, tap;
import 'receipt_scope_test.dart' show geometry;
import 'vietnamese_receipt_parser_test.dart' show rawText;

class _Engine implements OcrEngine {
  OcrRawResult raw = rawText('Store\nTea 1 x 20000 20000\nTotal 20000');
  Completer<OcrRawResult>? pending;
  final paths = <String>[];
  @override
  Future<OcrRawResult> recognizeImage(String path) async {
    paths.add(path);
    return pending?.future ?? raw;
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(receiptMlKitChannel,
        (call) async {
      calls.add(call);
      return switch (call.method) {
        'retainOriginal' => 'private/original.jpg',
        'correctImage' => {'corrected': true, 'path': 'cache/corrected.jpg'},
        _ => null,
      };
    });
  });
  tearDown(() => binding.defaultBinaryMessenger
      .setMockMethodCallHandler(receiptMlKitChannel, null));

  Future<({BillEditorController editor, SpyRepo repo})> start(
      WidgetTester t, _Engine engine,
      {bool photoSupported = true}) async {
    t.view.physicalSize = const Size(480, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final router = createBillRouter(initialLocation: '/bills/new');
    addTearDown(router.dispose);
    final repo = SpyRepo();
    await t.pumpWidget(ProviderScope(overrides: [
      ...aiReceiptOverrides(
        classifier: KeywordCategoryClassifier.fromJson(
            File(categoryKeywordsAsset).readAsStringSync()),
        engine: engine,
        picker: photoSupported
            ? CorrectingReceiptImagePicker(sourcePicker: FakePicker())
            : FakePicker(),
      ),
      billRouterProvider.overrideWithValue(router),
      billRepositoryProvider.overrideWithValue(repo),
      receiptPhotoOcrSupportedProvider.overrideWithValue(photoSupported),
      billSessionProvider.overrideWithValue(const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An')),
    ], child: const BillsApp()));
    await t.pumpAndSettle();
    final editor = ProviderScope.containerOf(t.element(find.byType(BillsApp)))
        .read(billEditorProvider('new'));
    editor.title = 'Existing draft';
    editor.step = 1;
    editor.changed();
    await t.pumpAndSettle();
    await tap(t, find.byKey(const Key('scan-receipt')));
    return (editor: editor, repo: repo);
  }

  testWidgets(
      'unsupported photo OCR picks a reference without calling the engine',
      (t) async {
    final engine = _Engine();
    await start(t, engine, photoSupported: false);
    expect(find.text('Chụp ảnh'), findsNothing);
    expect(find.textContaining('OCR ảnh chỉ hỗ trợ Android'), findsOneWidget);
    await tap(t, find.text('Chọn ảnh để đối chiếu'));
    expect(engine.paths, isEmpty);
    expect(calls, isEmpty);
    expect(find.text('Xem ảnh'), findsOneWidget);
    expect(find.byKey(const Key('ocr-paste-text-field')), findsOneWidget);
    expect(find.textContaining('Chưa thể mở công cụ quét'), findsNothing);
  });

  testWidgets(
      'corrected input keeps the original for preview/apply; no auto-confirm',
      (t) async {
    final engine = _Engine();
    final (:editor, :repo) = await start(t, engine);
    await tap(t, find.text('Chọn từ thư viện'));
    expect(engine.paths, ['cache/corrected.jpg']);
    final review =
        t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen)).controller;
    expect(review.imagePath, 'private/original.jpg');
    await tap(t, find.byKey(const Key('ocr-view-original')));
    expect(t.widget<ReceiptImageScreen>(find.byType(ReceiptImageScreen)).path,
        'private/original.jpg');
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
    expect(find.textContaining('Không mở được ảnh'), findsOneWidget);
    Navigator.of(t.element(find.byType(ReceiptImageScreen))).pop();
    await t.pumpAndSettle();
    // Explicitly review the line, irrespective of parser confidence.
    review.update(
        0,
        BillItemInput(
            name: 'Reviewed tea',
            unit: 'cup',
            unitPriceVnd: 20000,
            quantity: ExactQuantity.parse('1'),
            categoryCode: ItemCategory.foodDrink));
    await tap(t, find.byKey(const Key('ocr-apply')));
    expect(editor.pendingImagePath, 'private/original.jpg');
    expect(editor.items.single.name, 'Reviewed tea');
    expect(editor.confirmed, isNull);
    expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
    expect(calls.last.arguments, {
      'paths': ['cache/corrected.jpg']
    });
  });

  testWidgets('retake and cancel discard owned copies and preserve the draft',
      (t) async {
    final (:editor, :repo) = await start(t, _Engine());
    final before = jsonEncode(editor.input.toJson());
    await tap(t, find.text('Chọn từ thư viện'));
    await tap(t, find.byKey(const Key('ocr-retake')));
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
    expect(calls.last.arguments, {
      'paths': ['private/original.jpg', 'cache/corrected.jpg']
    });
    await tap(t, find.text('Chọn từ thư viện'));
    await tap(t, find.text('Hủy OCR'));
    expect(jsonEncode(editor.input.toJson()), before);
    expect(editor.pendingImagePath, isNull);
    expect(repo.confirms, 0);
    expect(calls.where((c) => c.method == 'discardImages'), hasLength(2));
  });

  testWidgets('P03 scope abstention never enters review or mutates the draft',
      (t) async {
    final engine = _Engine()
      ..raw = PositionedOcrResult(
        fullText: 'Cocoa 2 x 1350',
        lines: [],
        elapsedMs: 0,
        geometry: geometry([-.8, .1]),
      );
    final (:editor, :repo) = await start(t, engine);
    final before = jsonEncode(editor.input.toJson());
    await tap(t, find.text('Chọn từ thư viện'));
    expect(find.byType(OcrReviewScreen), findsNothing);
    expect(find.textContaining('chụp rõ một hóa đơn'), findsOneWidget);
    expect(jsonEncode(editor.input.toJson()), before);
    // Preserve the failed original for preview until cancellation/retry.
    expect(calls.where((c) => c.method == 'discardImages'), isEmpty);
    await tap(t, find.text('Hủy OCR'));
    expect(calls.last.method, 'discardImages');
    expect(repo.confirms, 0);
  });

  testWidgets('retake clears the original before a new pasted receipt',
      (t) async {
    await start(t, _Engine());
    await tap(t, find.text('Chọn từ thư viện'));
    await tap(t, find.byKey(const Key('ocr-retake')));
    expect(
        find.text('Đã giữ ảnh hóa đơn vừa chọn để đối chiếu.'), findsNothing);
    await tap(t, find.byKey(const Key('ocr-toggle-paste-text')));
    await t.enterText(find.byKey(const Key('ocr-paste-text-field')),
        'Store\nTea 1 x 20000 20000\nTotal 20000');
    await tap(t, find.byKey(const Key('ocr-parse-text-submit')));
    final review =
        t.widget<OcrReviewScreen>(find.byType(OcrReviewScreen)).controller;
    expect(review.imagePath, isNull);
    expect(find.byKey(const Key('ocr-view-original')), findsNothing);
  });

  testWidgets('leaving during native recognition ignores completion safely',
      (t) async {
    final engine = _Engine()..pending = Completer<OcrRawResult>();
    await start(t, engine);
    await t.tap(find.text('Chọn từ thư viện'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpWidget(const SizedBox());
    engine.pending!.complete(engine.raw);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(calls.last.method, 'discardImages');
  });
}
