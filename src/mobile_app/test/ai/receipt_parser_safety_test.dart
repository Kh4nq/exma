// Invented controls, independent of real receipt values/identities.
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'layout_receipt_parser_test.dart' as f;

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
}
