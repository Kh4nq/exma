import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Ink = (String, int, int);

PositionedOcrResult receipt(List<List<Ink>> columns, {int scale = 1}) {
  OcrTextRegion ink(Ink cell) {
    final (text, x, y) = cell;
    return OcrTextRegion(text: text, box: (
      left: x * scale.toDouble(),
      top: y * scale.toDouble(),
      right: (x + text.length * 7) * scale.toDouble(),
      bottom: (y + 20) * scale.toDouble(),
    ));
  }

  final blocks = [
    for (final column in columns)
      OcrTextRegion(
        text: column.map((cell) => cell.$1).join('\n'),
        children: [
          for (final cell in column)
            OcrTextRegion(text: cell.$1, children: [ink(cell)])
        ],
      ),
  ];
  return PositionedOcrResult(
    fullText: blocks.map((block) => block.text).join('\n'),
    lines: const [],
    elapsedMs: 1,
    geometry: OcrPageGeometry(
        width: 800 * scale, height: 600 * scale, blocks: blocks),
  );
}

void main() {
  const parser = LayoutReceiptParser();

  test('two money cells cannot fill a missing quantity slot', () {
    for (final heading in ['Thành tiều', 'T.T?n']) {
      final detail = parser.analyze(receipt([
        [('Tên hàng', 65, 65), ('Bánh', 65, 123)],
        [('SL', 320, 65)],
        [('Đơn giá', 425, 65), ('14,000', 441, 123)],
        [(heading, 570, 65), ('14 000', 582, 123)],
        [('Tổng số:', 65, 163)],
        [('Tổng cộng:', 65, 198), ('14,000', 582, 198)],
      ]));
      final item = detail.result.items.single;
      expect(item.quantity, isNull);
      expect(item.unitPriceVnd, 14000);
      expect(item.needsReview, isTrue);
      final evidence = detail.evidence.single;
      expect(evidence.calculatedTotal, isNull);
      expect(evidence.observedTotal, heading == 'Thành tiều' ? 14000 : null);
      expect(item.rawLine, contains('14,000 14 000'));
    }
  });

  test('accepts a three-place decimal only with independent quantity evidence',
      () {
    final detail = parser.analyze(receipt([
      [('Tên hàng', 55, 65), ('Mít', 55, 123)],
      [('SL', 315, 65), ('1,250', 307, 123)],
      [('Giá', 435, 65), ('12,000', 428, 123)],
      [('T.Tiền', 583, 65), ('15,000', 585, 123)],
    ]));
    final row = detail.result.items.single;
    expect((row.quantity, row.unitPriceVnd, row.lineTotalVnd),
        ('1.250', 12000, 15000));
    expect(row.needsReview, isFalse);
    expect(detail.evidence.single.observedTotal, 15000);
  });

  test('reconciles explicit adjustments and keeps residual at receipt scope',
      () {
    for (final (total, residual) in [('24000', 0), ('25000', 1000)]) {
      final detail = parser.analyze(receipt([
        [('Tên hàng', 55, 65), ('Trà', 55, 123)],
        [('SL', 315, 65), ('2', 316, 123)],
        [('Giá', 435, 65), ('10000', 433, 123)],
        [('T.Tiền', 583, 65), ('20000', 585, 123)],
        [('Tiền chiết khấu', 55, 170), ('3000', 585, 170)],
        [('Phụ thu', 55, 205), ('5000', 585, 205)],
        [('Cộng thuế', 55, 240), ('2000', 585, 240)],
        [('Tổng thanh toán', 55, 275), (total, 585, 275)],
      ]));
      expect(detail.balance?.status, residual == 0 ? 'matches' : 'mismatch');
      expect(detail.balance?.expectedVnd, 24000);
      expect(detail.balance?.differenceVnd, residual);
      expect(detail.result.items.single.needsReview, isFalse);
      expect(detail.result.items.single.lineTotalVnd, 20000);
    }
  });

  test('maps grouped money by table roles when the header is offset', () {
    final detail = parser.analyze(receipt([
      [('Sản phẩm', 52, 70), ('KHOAI CHIÊN', 52, 130)],
      [('Giá', 240, 70), ('27,000', 303, 130)],
      [('SL', 322, 70), ('1', 430, 130)],
      [('T.Tiền', 420, 70), ('27,000', 590, 130)],
      [('Tổng cộng (+VAT)', 110, 220), ('27,000', 590, 220)],
    ]));
    final row = detail.result.items.single;
    expect((row.name, row.quantity, row.unitPriceVnd, row.lineTotalVnd),
        ('KHOAI CHIÊN', '1', 27000, 27000));
    expect(detail.result.printedTotalVnd, 27000);
    expect(detail.evidence.single.observedTotal, 27000);
  });

  test('wraps a parenthetical item name before a separate receipt total', () {
    final detail = parser.analyze(receipt([
      [('TT', 24, 55), ('1', 24, 130)],
      [('Tên món', 112, 55), ('Trà đen', 77, 110), ('(Nhỏ)', 76, 150)],
      [('SL', 328, 55), ('1', 332, 130)],
      [('Đ.Giá', 459, 55), ('18 000', 459, 130)],
      [('T.Tiền', 642, 55), ('18 000', 642, 130)],
      [('Thành tiên:', 76, 175), ('18 000', 642, 175)],
      [('Tiền khách đưa', 75, 210), ('50 000', 644, 210)],
    ]));
    expect(detail.result.items.single.name, 'Trà đen (Nhỏ)');
    expect(detail.result.printedTotalVnd, 18000);
    expect(detail.evidence.single.bands.map((band) => band.text),
        ['Trà đen', '1 1 18 000 18 000', '(Nhỏ)']);
    expect(detail.notes.single.kind, ReceiptNoteKind.payment);
  });

  test('joins numeric tax-rate continuations without including tax in names',
      () {
    final detail = parser.analyze(receipt([
      [('Tên hàng', 32, 55), ('001234567 Bánh', 34, 110), ('Mì', 34, 176)],
      [('Đơn giá', 285, 55), ('12.000', 288, 136), ('7.000', 288, 202)],
      [('SL', 445, 55), ('2', 445, 136), ('1', 444, 202)],
      [('Thành tiền', 620, 55), ('24.000', 632, 136), ('7.000', 632, 202)],
      [('VAT 8%', 70, 136), ('VAT 8%', 70, 202)],
      [('Tổng cộng', 40, 255), ('31.000', 632, 255)],
    ]));
    expect(
        detail.result.items
            .map((i) => (i.quantity, i.unitPriceVnd, i.lineTotalVnd)),
        [('2', 12000, 24000), ('1', 7000, 7000)]);
    expect(detail.result.items.last.name, 'Mì');
    expect(detail.result.printedTotalVnd, 31000);
    expect(detail.notes.where((n) => n.kind == ReceiptNoteKind.adjustment),
        hasLength(2));
  });

  test('preserves surcharges as notes in both OCR paths', () {
    for (final label in ['Phụ thu', 'PHU THU']) {
      final raw = receipt([
        [('Tên hàng', 42, 55), ('Trà', 42, 120)],
        [('SL', 242, 55), ('2', 242, 120)],
        [('Đơn giá', 370, 55), ('20000', 370, 120)],
        [('Thành tiền', 565, 55), ('40000', 565, 120)],
        [(label, 360, 175), ('5000', 565, 175)],
        [('Tổng cộng', 360, 220), ('45000', 565, 220)],
      ]);
      final spatial = parser.analyze(raw);
      final plain = parser.analyze(OcrRawResult(
        success: true,
        fullText: 'Trà 2 x 20000 40000\n$label 5000\nTổng cộng 45000',
        lines: const [],
        elapsedMs: 1,
      ));
      for (final detail in [spatial, plain]) {
        expect(detail.result.items.single.name, 'Trà');
        expect(detail.result.printedTotalVnd, 45000);
        expect(detail.result.computedTotalVnd, 40000);
        expect(detail.notes.single,
            (kind: ReceiptNoteKind.adjustment, rawLine: '$label 5000'));
      }
    }
  });

  test(
      'joins columns by baseline rather than block index, at multiple resolutions',
      () {
    for (final scale in [1, 3]) {
      final raw = receipt([
        [('Cơm 2 vị', 40, 100), ('Phở', 40, 155), ('Trà', 40, 210)],
        [
          ('2x 35000', 320, 100),
          ('3x 5000', 320, 210)
        ], // Middle OCR region missing.
        [('70000', 630, 101), ('15000', 630, 208)],
        [('Tổng cộng', 380, 280), ('85000', 630, 280)],
      ], scale: scale);
      final details = parser.analyze(raw);
      expect(
          details.result.items.map((i) => i.name), ['Cơm 2 vị', 'Phở', 'Trà']);
      expect(details.result.items.map((i) => i.quantity), ['2', null, '3']);
      expect(details.result.items.map((i) => i.lineTotalVnd),
          [70000, null, 15000]);
      expect(details.result.items[1].needsReview, isTrue);
      expect(details.result.printedTotalVnd, 85000);
      expect(
          details.evidence.first.bands.single.tokens.map((t) => t.source.block),
          [0, 1, 2]);
      expect(raw.fullText, startsWith('Cơm 2 vị\nPhở\nTrà\n2x 35000'));
    }
  });

  test(
      'honors titled columns in different order, decimal SL and money grouping',
      () {
    final raw = receipt([
      [('Đơn giá', 50, 65), ('30 000', 50, 120), ('30.000', 50, 168)],
      [('Tên hàng', 180, 65), ('Cà phê số 7', 185, 120), ('Chè', 185, 168)],
      [('Thành tiền', 438, 65), ('45.000', 446, 120), ('30,000', 446, 168)],
      [('SL', 625, 65), ('1,5', 623, 120), ('1', 626, 168)],
      [
        ('VAT', 430, 220),
        ('5000', 525, 220),
        ('Giảm giá', 408, 252),
        ('3.000', 525, 252)
      ],
      [
        ('Tổng cộng', 430, 285),
        ('77000', 630, 285),
        ('Khách đưa', 430, 323),
        ('100000', 630, 323)
      ],
    ]);
    final detail = parser.analyze(raw);
    expect(
        detail.result.items
            .map((i) => (i.name, i.quantity, i.unitPriceVnd, i.lineTotalVnd)),
        [('Cà phê số 7', '1.5', 30000, 45000), ('Chè', '1', 30000, 30000)]);
    expect(detail.result.computedTotalVnd, 75000);
    expect(detail.result.printedTotalVnd, 77000);
    expect(detail.notes.map((note) => note.kind), [
      ReceiptNoteKind.adjustment,
      ReceiptNoteKind.adjustment,
      ReceiptNoteKind.payment
    ]);
  });

  test(
      'infers reversed numeric roles from exact products across unlabeled rows',
      () {
    final raw = receipt([
      [('Cam', 40, 120), ('Ổi', 40, 168), ('Táo', 40, 210)],
      [('30000', 322, 120), ('60000', 322, 168)],
      [('3', 500, 120), ('2', 500, 168), ('1', 500, 210)],
      [('10000', 645, 120), ('30000', 645, 168), ('30000', 645, 210)],
    ]);
    expect(
        parser
            .parse(raw)
            .items
            .map((i) => (i.quantity, i.unitPriceVnd, i.lineTotalVnd)),
        [('3', 10000, 30000), ('2', 30000, 60000), ('1', 30000, 30000)]);
  });

  test('leaves repeated equal columns unresolved when all quantities are one',
      () {
    final raw = receipt([
      [('Cam', 40, 120), ('Ổi', 40, 168)],
      [('1', 322, 120), ('1', 322, 168)],
      [('10000', 490, 120), ('20000', 490, 168)],
      [('10000', 645, 120), ('20000', 645, 168)],
    ]);
    final result = parser.parse(raw);
    expect(result.items.map((i) => i.name), ['Cam', 'Ổi']);
    expect(
        result.items.every((i) =>
            i.needsReview && i.unitPriceVnd == null && i.quantity == null),
        isTrue);
  });

  test(
      'retains printed line total on a total-only receipt without inventing fields',
      () {
    final raw = receipt([
      [('Mặt hàng', 42, 55), ('Bánh ngọt', 42, 110), ('Trà cam', 42, 165)],
      [('Thành tiền', 545, 55), ('25000', 550, 110), ('15000', 550, 165)],
      [('Tổng cộng', 260, 230), ('40000', 550, 230)],
    ]);
    final detail = parser.analyze(raw);
    expect(detail.result.items.map((i) => i.lineTotalVnd), [25000, 15000]);
    expect(
        detail.result.items.every((i) =>
            i.quantity == null && i.unitPriceVnd == null && i.needsReview),
        isTrue);
    expect(detail.result.computedTotalVnd, 0);
    expect(detail.evidence.map((ev) => ev.observedTotal), [25000, 15000]);
    final review = OcrReviewController(detail.result);
    addTearDown(review.dispose);
    expect(review.canApply, isFalse);
  });

  test('joins separated multiplication sign and marks unreadable OCR digits',
      () {
    final parsed = parser.parse(receipt([
      [('Pizza', 42, 120), ('Phở', 42, 170)],
      [('2', 320, 120), ('1', 320, 170)],
      [('x 35000', 350, 120), ('x42O00', 350, 170)],
      [('70000', 630, 120), ('42000', 630, 170)],
    ]));
    expect(
        parsed.items
            .map((i) => (i.name, i.quantity, i.unitPriceVnd, i.lineTotalVnd)),
        [('Pizza', '2', 35000, 70000), ('Phở', '1', null, 42000)]);
    expect(parsed.items.last.needsReview, isTrue);
  });

  test('maps an unreadable header using two observed rows and exact products',
      () {
    final parsed = parser.parse(receipt([
      [('Đơn g?á', 56, 60), ('20000', 60, 120), ('17000', 60, 170)],
      [('Tên hàng', 200, 60), ('Bánh mì', 200, 120), ('Sữa', 200, 170)],
      [('Thành tiền', 438, 60), ('60000', 444, 120), ('34000', 444, 170)],
      [('SL', 625, 60), ('3', 625, 120), ('2', 625, 170)],
    ]));
    expect(parsed.items.map((i) => i.unitPriceVnd), [20000, 17000]);
  });

  test('wraps a nearby indented name and records both source bands', () {
    final raw = receipt([
      [('Bún chả', 42, 100), ('đặc biệt', 54, 128), ('Chè', 42, 190)],
      [('1x 45000', 345, 100), ('2x 20000', 345, 190)],
      [('45000', 645, 100), ('40000', 645, 190)],
    ]);
    final detail = parser.analyze(raw);
    expect(detail.result.items.map((i) => i.name), ['Bún chả đặc biệt', 'Chè']);
    expect(detail.evidence.first.bands, hasLength(2));
  });

  test('flags equidistant wrapped name and keeps raw evidence independent', () {
    final raw = receipt([
      [('Bún', 42, 100), ('đặc biệt', 54, 128), ('Chè', 42, 156)],
      [('1x 45000', 345, 100), ('2x 20000', 345, 156)],
      [('45000', 645, 100), ('40000', 645, 156)],
    ]);
    final detail = parser.analyze(raw);
    expect(detail.result.items.map((i) => i.name), ['Bún', 'đặc biệt', 'Chè']);
    expect(detail.result.items.every((i) => i.needsReview), isTrue);
    expect(detail.evidence.first.issues, contains('wrapped_name_ambiguous'));
    expect(detail.evidence.last.issues, contains('wrapped_name_ambiguous'));
  });

  test('flags an inconsistent line total without changing quantity or price',
      () {
    final detail = parser.analyze(receipt([
      [('Cơm', 45, 100)],
      [('2x 35000', 320, 100)],
      [('65000', 630, 100)],
    ]));
    final row = detail.result.items.single;
    expect((row.quantity, row.unitPriceVnd, row.lineTotalVnd),
        ('2', 35000, 70000));
    expect(row.reviewReasons, contains(ReviewReason.totalMismatch));
    expect(detail.evidence.single.observedTotal, 65000);
  });

  test('a number between two baselines does not produce a ready item', () {
    final raw = receipt([
      [('Tên hàng', 42, 52), ('Cơm', 42, 100), ('Phở', 42, 122)],
      [('SL', 320, 52), ('1', 325, 111)],
      [('Đơn giá', 470, 52), ('30000', 474, 100), ('25000', 474, 122)],
    ]);
    final detail = parser.analyze(raw);
    expect(detail.result.items.map((i) => i.name), ['Cơm', 'Phở']);
    expect(detail.result.items.every((i) => i.needsReview), isTrue);
    expect(
        detail.evidence
            .every((row) => row.issues.contains('row_alignment_ambiguous')),
        isTrue);
  });

  test('legacy text-only input preserves the old parser path', () {
    const raw = OcrRawResult(
        success: true,
        fullText: 'Cơm 2 x 35000 70000',
        lines: [],
        elapsedMs: 1);
    final detail = parser.analyze(raw);
    expect(detail.layout, isNull);
    expect(detail.result.items.single.lineTotalVnd, 70000);
  });
}
