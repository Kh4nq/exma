// Invented controls, independent of real receipt values/identities.
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'layout_receipt_parser_test.dart' as f;
import 'package:exma_mobile/features/smart_ai/receipt/receipt_scope.dart';

void main() {
  const parser = LayoutReceiptParser();
  test('synthetic: observed money with zero fraction remains exact VND', () {
    final result = parser.parse(f.receipt([
      [('Item', 40, 60), ('Cocoa', 40, 120), ('Lemon', 40, 180)],
      [('Qty', 330, 60), ('2', 330, 120), ('3', 330, 180)],
      [('Unit price', 460, 60), ('1,350.00', 460, 120), ('2,700.00', 460, 180)],
      [('Amount', 650, 60), ('2,700.00', 650, 120), ('8,100.00', 650, 180)],
    ]));
    {
      expect(result.items.map((x) => x.unitPriceVnd), [1350, 2700]);
      expect(result.items.map((x) => x.lineTotalVnd), [2700, 8100]);
    }
  });
  test('synthetic: no repair of noisy glyph or nonzero fractional VND', () {
    final result = parser.parse(f.receipt([
      [('Item', 40, 60), ('Cocoa', 40, 120), ('Lemon', 40, 180)],
      [('Qty', 330, 60), ('2', 330, 120), ('3', 330, 180)],
      [('Unit price', 460, 60), ('1,35O.00', 460, 120), ('2,700.25', 460, 180)],
      [('Amount', 650, 60), ('2,700.00', 650, 120), ('8,100.75', 650, 180)],
    ]));
    expect(result.items.every((x) => x.unitPriceVnd == null && x.needsReview),
        true);
  });
  test(
      'synthetic: paid toppings and identical purchases retain source identity',
      () {
    final detail = parser.analyze(f.receipt([
      [
        ('Item', 40, 60),
        ('Cocoa', 40, 120),
        ('+ Pearl', 40, 180),
        ('Cocoa', 40, 240)
      ],
      [('Qty', 330, 60), ('2', 330, 120), ('1', 330, 180), ('2', 330, 240)],
      [
        ('Unit price', 460, 60),
        ('1350', 460, 120),
        ('650', 460, 180),
        ('1350', 460, 240)
      ],
      [
        ('Amount', 650, 60),
        ('2700', 650, 120),
        ('650', 650, 180),
        ('2700', 650, 240)
      ],
    ]));
    expect(
        detail.result.items.map((x) => x.name), ['Cocoa', '+ Pearl', 'Cocoa']);
    final seen = <Object>{};
    for (final r in detail.evidence) {
      for (final token in r.bands.expand((b) => b.tokens)) {
        expect(seen.add(token.source), true);
      }
    }
  });
  test(
      'synthetic: missing quantity never becomes one or total divided by price',
      () {
    final r = parser.parse(f.receipt([
      [('Item', 40, 60), ('Cocoa', 40, 120)],
      [('Unit price', 460, 60), ('1350', 460, 120)],
      [('Amount', 650, 60), ('2700', 650, 120)],
    ]));
    expect(r.items.single.quantity, null);
  });
  test('synthetic: two equally plausible rotated receipts require SAFE-ABSTAIN',
      () {
    OcrTextRegion line(String text, double x, double y, double angle) {
      final w = text.length * 8.0,
          h = 18.0,
          c = math.cos(angle),
          s = math.sin(angle);
      final points = [
        (x: x, y: y),
        (x: x + w * c, y: y + w * s),
        (x: x + w * c - h * s, y: y + w * s + h * c),
        (x: x - h * s, y: y + h * c)
      ];
      final box = (
        left: points.map((p) => p.x).reduce(math.min),
        top: points.map((p) => p.y).reduce(math.min),
        right: points.map((p) => p.x).reduce(math.max),
        bottom: points.map((p) => p.y).reduce(math.max)
      );
      final element = OcrTextRegion(text: text, box: box, corners: points);
      return OcrTextRegion(
          text: text, box: box, corners: points, children: [element]);
    }

    final blocks = <OcrTextRegion>[];
    for (final (x, y, a) in [(80.0, 380.0, -.8), (450.0, 100.0, .1)]) {
      blocks.add(OcrTextRegion(text: '', children: [
        line('Receipt Item Qty Price Amount', x, y, a),
        line('Cocoa 2 11,000 22,000', x, y + 60, a),
        line('Lemon 3 12,000 36,000', x, y + 120, a),
      ]));
    }
    final r = parser.analyze(PositionedOcrResult(
        fullText: '',
        lines: [],
        elapsedMs: 0,
        geometry: OcrPageGeometry(width: 1000, height: 1000, blocks: blocks)));
    expect(
        assessReceiptScope(
                OcrPageGeometry(width: 1000, height: 1000, blocks: blocks))
            .ambiguous,
        true);
    expect(r.result.items, isEmpty);
    expect(r.result.merchantGuess, null);
    expect(r.result.printedTotalVnd, null);
  });
}
