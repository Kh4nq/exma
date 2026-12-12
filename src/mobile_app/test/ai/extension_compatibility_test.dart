import 'package:exma_mobile/core/domain/bill_splitter.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/bill_item_dialog.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import 'package:exma_mobile/shared/currency_format.dart';
import 'package:exma_mobile/features/ocr/domain/receipt_currency.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const people = [BillParticipant('a', 'An'), BillParticipant('b', 'Bình')];
BillEditorController editor() => BillEditorController(
    MockBillRepository(ownerId: 'a', fixtures: const []),
    const SessionState(mode: AppMode.authenticated, userId: 'a'),
    people,
    const [BillGroup('g', 'Group', people)])
  ..setScope('GROUP', group: 'g');

BillItemInput line(String mode) => BillItemInput(
    name: 'Tea',
    unit: 'ly',
    quantity: ExactQuantity.parse('1'),
    unitPriceVnd: 10001,
    beneficiaryIds: const ['a', 'b'],
    splitMode: mode,
    beneficiaryWeights: mode == 'EQUAL' ? const {} : const {'a': 70, 'b': 30});

class _History extends StubBeneficiarySuggester {
  @override
  Future<BeneficiarySuggestion?> suggest(
          {required String itemName,
          required String scopeNamespace,
          String? groupId,
          required List<String> allowedParticipantIds}) async =>
      const BeneficiarySuggestion(
          beneficiaryIds: ['b', 'a'], matchCount: 2, reasonText: 'history');
}

Future<void> showItem(WidgetTester t, BillEditorController c) async {
  await t.pumpWidget(ProviderScope(
      overrides: [
        beneficiarySuggesterProvider.overrideWithValue(_History()),
      ],
      child: MaterialApp(
          home: Scaffold(body: BillItemDialog(editor: c, index: 0)))));
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  for (final mode in ['EQUAL', 'PERCENT', 'RATIO']) {
    test('AI5 learns confirmed $mode beneficiaries and rejects removed members',
        () async {
      final c = editor()
        ..title = 'Test'
        ..putItem(line(mode));
      final source = BillRepositoryBeneficiaryHistorySource(
          repository: c.repository, scopeNamespace: c.session.scopeNamespace);
      final ai = HistoryBeneficiarySuggester(source);
      Future<BeneficiarySuggestion?> suggest(List<String> allowed) =>
          ai.suggest(
              itemName: 'Tea',
              scopeNamespace: c.session.scopeNamespace,
              groupId: c.groupId,
              allowedParticipantIds: allowed);
      await c.submit(confirm: false);
      expect(c.saved?.status, BillStatus.draft, reason: c.error);
      expect(await suggest(['a', 'b']), isNull);
      await c.submit(confirm: true);
      expect(c.confirmed?.status, BillStatus.confirmed, reason: c.error);
      expect((await suggest(['a', 'b']))?.beneficiaryIds, ['a', 'b']);
      expect(await suggest(['a']), isNull);
      expect(c.confirmed!.items.single.splitMode, mode);
      expect(
          c.confirmed!.items.single.allocations
              .fold<int>(0, (total, row) => total + row.shareAmountVnd),
          10001);
    });
  }
  const highLine = ParsedReceiptItem(
      name: 'Bulk',
      unit: 'unit',
      quantity: '5000000',
      unitPriceVnd: 1000000000000,
      lineTotalVnd: 5000000000000000000,
      suggestedCategoryCode: 'SHOPPING',
      needsReview: false,
      reviewReasons: [],
      rawLine: 'bulk');
  test('OCR review refuses a sum exceeding SQLite integer range', () {
    final c = OcrReviewController(const OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.readyForReview,
        computedTotalVnd: 0,
        items: [highLine, highLine]));
    expect(c.canApply, isFalse);
    expect(c.toDraftItems, throwsStateError);
  });
  test('append cannot overflow a previous OCR draft', () {
    final c = editor();
    final item = BillItemInput(
        name: 'Bulk',
        unit: 'unit',
        quantity: ExactQuantity.parse('5000000'),
        unitPriceVnd: 1000000000000);
    expect(c.appendOcrItems([item]), isTrue);
    expect(c.appendOcrItems([item]), isFalse);
    expect(c.total, 5000000000000000000);
  });
  test('weighted VND shares do not overflow at intermediate multiplication',
      () {
    final shares = splitAmountVnd(
        lineTotalVnd: 5000000000000000000,
        beneficiaryIds: ['a', 'b'],
        splitMode: 'PERCENT',
        beneficiaryWeights: {'a': 70, 'b': 30});
    expect(shares, {'a': 3500000000000000000, 'b': 1500000000000000000});
  });

  test('currency markers block photos and paste, preserving VND', () {
    for (final raw in [
      r'Coffee $12.00',
      'JPY1200',
      '12 EUR',
      '₩12000',
      '10.90 USD'
    ]) {
      expect(hasForeignMoney(raw), isTrue);
    }
    expect(hasForeignMoney('Cà phê 25.000 ₫ - VND'), isFalse);
    expect(hasForeignMoney('DAK LAK\nCà phê 1 x 25000 25000\nTổng 25000 VND'),
        isFalse);
    expect(hasForeignMoney('20 LAK'), isTrue);
    expect(foreignPriceVnd('1.15', 90), 104);
    expect(foreignPriceVnd('1,500', 25500), isNull);
  });

  test('ambiguous currency does not block parsing', () {
    for (final raw in [
      r'Tea $0.000',
      'Tổng 25000 VND\nAccept USD, EUR',
      'www.example.org/shop.php'
    ]) {
      expect(hasForeignMoney(raw), isFalse, reason: raw);
    }
  });
  test('foreign amounts block even on a mixed receipt', () {
    for (final raw in [
      'Tea 25000 VND\nTotal: USD 12.00',
      'Tea 25000 ₫\nCoffee € 5',
      'Total: 35 PHP',
      'Total -£12.50',
      r'$0.99',
      r'$1,000',
      'Currency: EUR\nCoffee 25'
    ]) {
      expect(hasForeignMoney(raw), isTrue, reason: raw);
    }
  });

  test('suspect OCR digits require manual review, never restore a missing 5',
      () {
    const raw = r'Tea 1 x $0.000 0';
    expect(receiptCurrency(raw), ReceiptCurrency.ambiguous);
    expect(receiptCurrency('Tea 50.000 ₫ VND'), ReceiptCurrency.unmarked);
    final review = OcrReviewController(
        const OcrParseResult(
            schemaVersion: '1.0.0',
            status: OcrParseStatus.readyForReview,
            computedTotalVnd: 0,
            items: [
              ParsedReceiptItem(
                  name: 'Tea',
                  unit: 'ly',
                  quantity: '1',
                  unitPriceVnd: 0,
                  lineTotalVnd: 0,
                  suggestedCategoryCode: 'FOOD_DRINK',
                  needsReview: false,
                  reviewReasons: [],
                  rawLine: raw)
            ]),
        ambiguousCurrency: true);
    expect(review.canApply, isFalse);
    expect(review.toDraftItems, throwsStateError);
    review.update(0, line('EQUAL'));
    expect(review.toDraftItems().single.unitPriceVnd, 10001);
  });

  test('pending OCR cannot be applied to an automatically changed group', () {
    final c = editor();
    final scope = c.memoryScope;
    c.updateGroups(const [BillGroup('other', 'Other', people)]);
    expect(c.groupId, 'other');
    expect(
        c.applyOcrPayload(OcrApplyPayload(items: [line('EQUAL')]),
            expectedScope: scope),
        isFalse);
    expect(c.items, isEmpty);
  });

  test('manual splits survive PERSONAL edits, OCR append and deletion', () {
    final c = editor()
      ..putItem(line('RATIO'))
      ..putItem(line('PERCENT'));
    c.setScope('PERSONAL');
    c.removeItem(0);
    c.putItem(
        BillItemInput(
            name: 'Edited',
            unit: 'bag',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: 33333),
        index: 0);
    c.appendOcrItems([line('EQUAL')]);
    c.setScope('GROUP', group: 'g');
    expect(c.items.first.name, 'Edited');
    expect(c.items.first.unitPriceVnd, 33333);
    expect(c.items.first.beneficiaryWeights, {'a': 70, 'b': 30});
    expect(c.items.last.beneficiaryIds, isEmpty);
  });

  test('HD05 VND cannot be appended to foreign drafts', () {
    final c = editor()..setCurrency('USD', defaultRate: 25000);
    expect(
        c.applyOcrPayload(
            OcrApplyPayload(items: [line('EQUAL')], imagePath: 'x')),
        isFalse);
    expect(c.items, isEmpty);
    expect(c.pendingImagePath, isNull);
  });
  test('ambiguous grouping and exponent notation are rejected', () {
    for (final raw in ['1,500', '1.500', '1e2', '1,2.3', '-1']) {
      expect(parseForeignDecimal(raw), isNull, reason: raw);
    }
    expect(parseForeignDecimal('12,5'), 12.5);
  });
  for (final separator in ['.', ',']) {
    testWidgets('type, clear and save a foreign price with $separator',
        (t) async {
      final c = editor()
        ..setCurrency('USD', defaultRate: 25000)
        ..putItem(line('EQUAL'));
      await showItem(t, c);
      final price = find.byKey(const Key('item-foreign-price'));
      final save = find.byKey(const Key('save-item'));
      for (final input in [
        '1',
        '10',
        '10$separator',
        '10${separator}5',
        '10${separator}50',
        '',
        '10${separator}500',
        '10${separator}50'
      ]) {
        await t.enterText(price, input);
        await t.pump();
        final invalid = input.endsWith('500');
        final incomplete = input.isEmpty || input.endsWith(separator);
        expect(t.widget<TextField>(price).decoration!.errorText,
            invalid ? isNotNull : isNull,
            reason: input);
        expect(t.widget<FilledButton>(save).onPressed,
            incomplete || invalid ? isNull : isNotNull);
      }
      await tap(t, save);
      expect(c.items.single.unitPriceVnd, 262500);
    });
  }
  testWidgets('invalid foreign edit invalidates the previous VND amount',
      (t) async {
    final c = editor()
      ..setCurrency('USD', defaultRate: 25000)
      ..putItem(line('EQUAL'));
    await showItem(t, c);
    final price = find.byKey(const Key('item-foreign-price'));
    await t.enterText(price, '12.50');
    await t.pump();
    String value() => t
        .widget<TextField>(find.byKey(const Key('item-price')))
        .controller!
        .text;
    expect(value(), '312500');
    await t.enterText(price, '12..');
    await t.pump();
    expect(value(), isEmpty);
    expect(t.widget<FilledButton>(find.byKey(const Key('save-item'))).onPressed,
        isNull);
  });
  for (final mode in ['EQUAL', 'PERCENT', 'RATIO']) {
    test('scope round trip preserves $mode and existing allocations', () {
      final c = editor()..putItem(line(mode));
      final shares = c.consumed;
      c.setScope('PERSONAL');
      expect(c.items.single.splitMode, 'EQUAL');
      c.setScope('GROUP', group: 'g');
      expect(c.items.single.splitMode, mode);
      expect(c.consumed, shares);
    });
    testWidgets('AI5 does not reseed $mode weights', (t) async {
      final c = editor()..putItem(line(mode));
      await showItem(t, c);
      await tap(t, find.text('Gợi ý người hưởng'));
      await tap(t, find.text('Dùng gợi ý'));
      await tap(t, find.byKey(const Key('save-item')));
      expect(c.items.single.beneficiaryWeights, line(mode).beneficiaryWeights);
    });
  }
  testWidgets('group change invalidates the whole suggestion', (t) async {
    final c = editor()..putItem(line('EQUAL'));
    await showItem(t, c);
    await tap(t, find.text('Gợi ý người hưởng'));
    c.updateGroups(const [
      BillGroup('g', 'Group', [BillParticipant('a', 'An')])
    ]);
    await t.pumpAndSettle();
    expect(find.text('Dùng gợi ý'), findsNothing);
  });
}
