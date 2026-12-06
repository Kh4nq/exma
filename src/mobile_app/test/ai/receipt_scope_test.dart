import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:exma_mobile/features/smart_ai/receipt/receipt_layout.dart';
import 'package:exma_mobile/features/smart_ai/receipt/receipt_scope.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'layout_receipt_parser_test.dart' as f;

OcrPageGeometry geometry(List<double> angles) =>
    OcrPageGeometry(width: 1200, height: 1200, blocks: [
      for (final (i, a) in angles.indexed)
        OcrTextRegion(text: 'Receipt', children: [
          for (var row = 0; row < 3; row++)
            OcrTextRegion(text: 'Item Qty Price Amount', corners: [
              (x: 100.0 + i * 400, y: 400.0 + row * 45),
              (
                x: 100.0 + i * 400 + 200 * math.cos(a),
                y: 400.0 + row * 45 + 200 * math.sin(a)
              ),
              (
                x: 100.0 + i * 400 + 200 * math.cos(a) - 15 * math.sin(a),
                y: 400.0 + row * 45 + 200 * math.sin(a) + 15 * math.cos(a)
              ),
              (
                x: 100.0 + i * 400 - 15 * math.sin(a),
                y: 400.0 + row * 45 + 15 * math.cos(a)
              ),
            ])
        ])
    ]);

class NeverReconstruct extends ReceiptLayoutReconstructor {
  int calls = 0;
  @override
  ReceiptLayout? reconstruct(OcrPageGeometry page) {
    calls++;
    return null;
  }
}

void main() {
  test('a tilted single receipt does not imply multiple documents', () {
    for (final a in [-1.55, -.9, -.3, 0.0, .7, 1.55]) {
      expect(assessReceiptScope(geometry([a])).ambiguous, false);
    }
    expect(assessReceiptScope(geometry([1.55, -1.55])).ambiguous, false);
  });
  test('same-orientation sheets remain a documented detection limitation', () {
    expect(assessReceiptScope(geometry([.1, .1])).ambiguous, false);
  });
  test(
      'ambiguous scope returns HD05 failure before reconstruction or text fallback',
      () {
    final spy = NeverReconstruct();
    final raw = PositionedOcrResult(
        fullText: 'Cocoa 2 x 1350',
        lines: [],
        elapsedMs: 0,
        geometry: geometry([-.8, .1]));
    expect(const VietnameseReceiptParser().parse(raw).items, isNotEmpty);
    final d = LayoutReceiptParser(reconstructor: spy).analyze(raw);
    expect(d.result.status.name, 'failedNoItems');
    expect(d.result.schemaVersion, '1.0.0');
    expect(d.result.items, isEmpty);
    expect(d.result.computedTotalVnd, 0);
    expect(d.result.printedTotalVnd, null);
    expect(d.result.merchantGuess, null);
    expect(d.result.purchaseDateGuess, null);
    expect(d.result.discrepancyVnd, null);
    expect(spy.calls, 0);
    expect(d.notes.single.rawLine, contains('scope ambiguous'));
  });
  test('metadata-like product names with sale cells are preserved', () {
    final r = const LayoutReceiptParser().parse(f.receipt([
      [
        ('Item', 40, 60),
        ('Gia ban dac biet', 40, 120),
        ('Ngan hang do choi', 40, 180)
      ],
      [('Qty', 330, 60), ('2', 330, 120), ('3', 330, 180)],
      [('Unit price', 460, 60), ('1350', 460, 120), ('2700', 460, 180)],
      [('Amount', 650, 60), ('2700', 650, 120), ('8100', 650, 180)],
    ]));
    expect(
        r.items.map((x) => x.name), ['Gia ban dac biet', 'Ngan hang do choi']);
  });
  test('a long numeric-only sale price is not automatically a barcode', () {
    final r = const LayoutReceiptParser().parse(f.receipt([
      [('Item', 40, 60), ('Cocoa', 40, 100)],
      [('Qty', 330, 60), ('2', 330, 125)],
      [('Unit price', 460, 60), ('100000000', 460, 125)],
      [('Amount', 650, 60), ('200000000', 650, 125)],
    ]));
    expect(r.items.single.name, 'Cocoa');
    expect(r.items.single.quantity, '2');
    expect(r.items.single.unitPriceVnd, 100000000);
  });
}
