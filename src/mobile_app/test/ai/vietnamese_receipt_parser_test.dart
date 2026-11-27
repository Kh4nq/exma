import 'dart:convert';
import 'dart:io';

import 'package:exma_mobile/features/ocr/data/mock_ocr_service.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

OcrRawResult rawText(String text) =>
    OcrRawResult(success: true, fullText: text, lines: const [], elapsedMs: 0);

void main() {
  const parser = VietnameseReceiptParser();

  test('plain text bridges preserve HD05 fields and totals', () {
    final bridges =
        jsonDecode(File('test/ai/fixtures/hd05_text.json').readAsStringSync())
            as List;
    for (final bridge in bridges.cast<Map<String, dynamic>>()) {
      final id = bridge['id'];
      final oracle = MockOcrService.parseFixture(
          jsonDecode(File('assets/ocr/$id.json').readAsStringSync())
              as Map<String, dynamic>);
      final actual = parser.parse(rawText(bridge['text'] as String));
      expect(actual.status, oracle.status, reason: '$id status');
      expect(actual.merchantGuess, oracle.merchantGuess,
          reason: '$id merchant');
      expect(actual.purchaseDateGuess, oracle.purchaseDateGuess,
          reason: '$id date');
      expect(actual.printedTotalVnd, oracle.printedTotalVnd,
          reason: '$id printed');
      expect(actual.computedTotalVnd, oracle.computedTotalVnd,
          reason: '$id computed');
      expect(actual.discrepancyVnd, oracle.discrepancyVnd,
          reason: '$id discrepancy');
      expect(actual.items.length, oracle.items.length, reason: '$id count');
      for (var index = 0; index < oracle.items.length; index++) {
        final actualItem = actual.items[index];
        final expected = oracle.items[index];
        expect((
          actualItem.name,
          actualItem.unit,
          actualItem.quantity,
          actualItem.unitPriceVnd,
          actualItem.lineTotalVnd
        ), (
          expected.name,
          expected.unit,
          expected.quantity,
          expected.unitPriceVnd,
          expected.lineTotalVnd
        ), reason: '$id row ${index + 1}');
      }
    }
  });

  test('accepts exact decimal quantities and integer VND with grouping', () {
    final result = parser.parse(rawText(
        'Ổi kg 0,125 x 40 000 đ\nTáo|kg|1.25|40,000|50.000\nTổng cộng 55.000 VNĐ'));
    expect(result.items.map((i) => i.quantity), ['0.125', '1.25']);
    expect(result.items.map((i) => i.lineTotalVnd), [5000, 50000]);
    expect(result.discrepancyVnd, 0);
  });

  test('preserves missing and noisy amounts, including absent columns', () {
    final result = parser.parse(rawText(
        'Sữa|hộp||4O.000|40.000\n|ly|1|15000|15000\nTrà 35.000\nBún 1 x 12.34'));
    expect(result.items, hasLength(4));
    expect(result.items.first.quantity, isNull);
    expect(result.items.first.unitPriceVnd, isNull);
    expect(result.items.first.lineTotalVnd, isNull);
    expect(
        result.items.first.reviewReasons,
        containsAll([
          ReviewReason.missingQuantity,
          ReviewReason.missingUnitPrice,
          ReviewReason.priceLowConfidence,
        ]));
    expect(result.items[1].reviewReasons, contains(ReviewReason.missingName));
    expect(result.items[2].unitPriceVnd, isNull);
    expect(result.items[3].unitPriceVnd, isNull);
  });

  test(
      'rejects fractional totals, overflow, malformed groups and negative prices',
      () {
    final result = parser.parse(rawText(
        'Bột kg 0.3333 x 10001\nTrà 1 x 1.000,000\nSữa 2 x 9223372036854775807\nĐá 1 x -1000\nMiễn phí 1 x 0'));
    expect(result.items.first.reviewReasons,
        contains(ReviewReason.nonIntegerLineTotal));
    expect(result.items[1].unitPriceVnd, isNull);
    expect(result.items[2].lineTotalVnd, isNull);
    expect(result.items[3].unitPriceVnd, isNull);
    expect(result.items.last.unitPriceVnd, 0);
    expect(result.computedTotalVnd, 0);
    final overflow =
        parser.parse(rawText('Món A 1 x 9223372036854775807\nMón B 1 x 1'));
    expect(overflow.computedTotalVnd, 9223372036854775807);
    expect(overflow.items.last.lineTotalVnd, isNull);
  });

  test(
      'retains payment and adjustments while reporting independent discrepancies',
      () {
    final (result, notes) = parser.parseWithDetails(rawText(
        'Cơm\n2 x 30000  55000\nTạm tính 60000\nGiảm giá -4000\nPhụ phí 1000\nTổng thanh toán\n57000\nThanh toán tiền mặt 60000\nKhách đưa 60000\nTiền thừa 3000'));
    expect(result.items.single.rawLine, 'Cơm\n2 x 30000  55000');
    expect(result.items.single.lineTotalVnd, 60000);
    expect(result.items.single.reviewReasons,
        contains(ReviewReason.totalMismatch));
    expect(result.computedTotalVnd, 60000);
    expect(result.discrepancyVnd, -3000);
    expect(
        notes.where((n) => n.kind == ReceiptNoteKind.adjustment), hasLength(3));
    expect(notes.where((n) => n.kind == ReceiptNoteKind.payment), hasLength(3));
  });

  test('conflicting totals and invalid dates stay unknown', () {
    final result = parser.parse(rawText(
        'Ngày: 31/02/2026\nCơm 1 20.000 20.000\nTổng cộng 20.000\nTổng thanh toán 21.000'));
    expect(result.purchaseDateGuess, isNull);
    expect(result.printedTotalVnd, isNull);
    expect(result.discrepancyVnd, isNull);
    expect(result.status, OcrParseStatus.partialReviewRequired);
  });

  test('a printed total label without its value stays available for review',
      () {
    final (result, notes) =
        parser.parseWithDetails(rawText('Cơm 1 x 20000\nTổng cộng\n'));
    expect(result.printedTotalVnd, isNull);
    expect(result.status, OcrParseStatus.partialReviewRequired);
    expect(notes.single.rawLine, 'Tổng cộng');
  });

  test(
      'rejects mock JSON as a receipt and propagates failed recognition as no items',
      () {
    final mockJson = File('assets/ocr/hd05_1.json').readAsStringSync();
    expect(parser.parse(rawText(mockJson)).items, isEmpty);
    expect(
        parser
            .parse(const OcrRawResult(
                success: false,
                fullText: 'Cơm 1 x 20.000',
                lines: [],
                elapsedMs: 1))
            .status,
        OcrParseStatus.failedNoItems);
  });
}
