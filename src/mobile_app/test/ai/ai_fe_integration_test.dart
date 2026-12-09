import 'dart:convert';
import 'dart:io';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_classifier_provider.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_receipt_providers.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/ocr/ocr_flow_test.dart' show FakePicker, SpyRepo, tap;
import 'vietnamese_receipt_parser_test.dart' show rawText;

class _TextEngine implements OcrEngine {
  @override
  Future<OcrRawResult> recognizeImage(String path) async {
    expect(path, 'local-receipt.jpg');
    return rawText('Quán Nhà\nCơm 2 x 35000  65000\nTổng cộng 70000');
  }
}

class _KeywordBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    expect(key, categoryKeywordsAsset);
    return ByteData.sublistView(File(key).readAsBytesSync());
  }
}

Future<({BillEditorController editor, SpyRepo repo})> _start(
  WidgetTester t, {
  FakePicker? picker,
  BeneficiaryHistorySource? historySource,
}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router = createBillRouter(initialLocation: '/bills/new');
  addTearDown(router.dispose);
  final repo = SpyRepo();
  final classifier = await loadAiCategoryClassifier(bundle: _KeywordBundle());
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...aiReceiptOverrides(
          classifier: classifier,
          historySource: historySource,
          engine: _TextEngine(),
          picker: picker ?? FakePicker()),
      billRouterProvider.overrideWithValue(router),
      billRepositoryProvider.overrideWithValue(repo),
      receiptPhotoOcrSupportedProvider.overrideWithValue(true),
      billParticipantsProvider.overrideWithValue(
        const [BillParticipant(BillFixtures.binh, 'Bình')],
      ),
      billSessionProvider.overrideWithValue(const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An',
      )),
    ],
    child: const BillsApp(),
  ));
  await t.pumpAndSettle();
  final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
  expect(container.read(categoryClassifierProvider), same(classifier));
  final editor = container.read(billEditorProvider('new'));
  editor.title = 'Nháp cũ';
  editor.setScope('PERSONAL');
  editor.step = 1;
  editor.putItem(BillItemInput(
    name: 'Món cũ',
    unit: 'phần',
    unitPriceVnd: 10000,
    quantity: ExactQuantity.parse('1'),
    categoryCode: ItemCategory.shopping,
  ));
  await t.pumpAndSettle();
  return (editor: editor, repo: repo);
}

Future<void> _scan(WidgetTester t) async {
  await tap(t, find.byKey(const Key('scan-receipt')));
  expect(find.text('Dùng ảnh mẫu'), findsNothing);
  await tap(t, find.text('Chọn từ thư viện'));
}

void main() {
  testWidgets('keyword asset loads while the default OCR pair stays mock',
      (t) async {
    final classifier = await t.runAsync(() => loadAiCategoryClassifier());
    final container = ProviderContainer(
      overrides: aiManualEntryOverrides(classifier: classifier!),
    );
    addTearDown(container.dispose);
    expect(
        container.read(categoryClassifierProvider).classify('Pizza').isFallback,
        isFalse);
    expect(container.read(isMockOcrProvider), isTrue);
    expect(container.read(ocrEngineProvider),
        same(container.read(receiptParserProvider)));
  });

  testWidgets('real rules fill FE review, edits survive and apply only appends',
      (t) async {
    final (:editor, :repo) = await _start(t);
    final original = editor.items.single;
    await _scan(t);
    expect(find.text('Phân loại đề xuất: Ăn uống'), findsOneWidget);
    expect(find.text('Cần kiểm tra'), findsOneWidget);
    await tap(t, find.byTooltip('Sửa dòng OCR 1'));
    await tap(t, find.text('Ăn uống'));
    await tap(t, find.text('Đi chợ').last);
    await t.enterText(find.byKey(const Key('ocr-name')), 'Cơm hộp');
    await tap(t, find.byKey(const Key('ocr-save-line')));
    await tap(t, find.byKey(const Key('ocr-apply')));
    expect(editor.items.first, same(original));
    expect(editor.items.map((i) => i.name), ['Món cũ', 'Cơm hộp']);
    expect(editor.items.last.categoryCode, ItemCategory.groceries);
    expect(editor.items.last.beneficiaryIds, [BillFixtures.an]);
    expect(editor.total, 80000);
    expect(editor.confirmed, isNull);
    expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
  });

  testWidgets('cancel from FE review leaves the previous draft intact',
      (t) async {
    final (:editor, :repo) = await _start(t);
    final before = jsonEncode(editor.input.toJson());
    await _scan(t);
    expect(find.text('Kiểm tra hóa đơn'), findsOneWidget);
    await tap(t, find.text('Hủy OCR'));
    expect(jsonEncode(editor.input.toJson()), before);
    expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
  });

  testWidgets(
      'native picker cancellation keeps draft available for manual entry',
      (t) async {
    final (:editor, :repo) = await _start(t, picker: FakePicker(path: null));
    final before = jsonEncode(editor.input.toJson());
    await _scan(t);
    expect(find.text('Kiểm tra hóa đơn'), findsNothing);
    await tap(t, find.text('Chuyển sang nhập tay'));
    expect(jsonEncode(editor.input.toJson()), before);
    expect((repo.creates, repo.updates, repo.confirms), (0, 0, 0));
  });

  testWidgets(
      'FE manual entry uses the real classifier and keeps manual choice',
      (t) async {
    final (:editor, :repo) = await _start(t);
    await tap(t, find.byKey(const Key('add-item')));
    await t.enterText(find.byKey(const Key('item-name')), 'nuoc rua chen');
    await t.enterText(find.byKey(const Key('item-price')), '42000');
    await t.pump();
    expect(find.text('Sinh hoạt'), findsOneWidget);
    await tap(t, find.text('Sinh hoạt'));
    await tap(t, find.text('Mua sắm').last);
    await t.enterText(find.byKey(const Key('item-name')), 'Phở');
    await tap(t, find.byKey(const Key('save-item')));
    expect(editor.items.last.categoryCode, ItemCategory.shopping);
    expect(repo.confirms, 0);
  });

  testWidgets('FE2 preserves a manual allocation when AI5 returns a suggestion',
      (t) async {
    final history = InMemoryBeneficiaryHistory([
      BeneficiaryHistoryItem(
        billId: 'past-bill',
        scopeNamespace: 'user:${BillFixtures.an}',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Cà phê đen',
        beneficiaryIds: [BillFixtures.binh],
      ),
    ]);
    final (:editor, :repo) = await _start(t, historySource: history);
    editor.setScope('DIRECT');
    await t.pumpAndSettle();
    await tap(t, find.byKey(const Key('add-item')));
    await t.enterText(find.byKey(const Key('item-name')), 'Ca phe den');
    await t.enterText(find.byKey(const Key('item-price')), '20000');
    await tap(t, find.text('An').last);
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Dùng gợi ý'), findsOneWidget);
    await tap(t, find.byKey(const Key('save-item')));
    expect(editor.items.last.beneficiaryIds, [BillFixtures.an]);
    expect(repo.confirms, 0);
  });
}
