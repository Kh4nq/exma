import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:exma_mobile/features/smart_ai/receipt/receipt_layout.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Word = (String, double, double);

PositionedOcrResult page(List<List<Word>> rows) {
  final all = [
    <Word>[
      ('Item', 100, 180),
      ('Qty', 300, 340),
      ('Unit price', 430, 510),
      ('Amount', 620, 680)
    ],
    ...rows,
  ];
  final lines = [
    for (final (i, words) in all.indexed)
      OcrTextRegion(text: words.map((w) => w.$1).join(' '), children: [
        for (final w in words)
          OcrTextRegion(text: w.$1, box: (
            left: w.$2,
            top: 30 + i * 32.0,
            right: w.$3,
            bottom: 50 + i * 32.0
          )),
      ])
  ];
  return PositionedOcrResult(
      fullText: lines.map((l) => l.text).join('\n'),
      lines: lines.map((l) => l.text).toList(),
      elapsedMs: 0,
      geometry: OcrPageGeometry(width: 800, height: 1200, blocks: [
        OcrTextRegion(
            text: lines.map((l) => l.text).join('\n'), children: lines)
      ]));
}

void main() {
  const parser = LayoutReceiptParser();
  test('a payable label split across bands cannot borrow the item count', () {
    final input = page([
      [
        ('Tea', 100, 200),
        ('1', 300, 320),
        ('10,000', 450, 510),
        ('10,000', 620, 680)
      ],
    ]);
    final lines = [
      ...input.geometry.blocks.single.children,
      const OcrTextRegion(text: 'Tong tien thanh toan:', children: [
        OcrTextRegion(
            text: 'Tong', box: (left: 100, top: 200, right: 145, bottom: 220)),
        OcrTextRegion(
            text: 'tien thanh toan:',
            box: (left: 180, top: 240, right: 320, bottom: 260)),
      ]),
      const OcrTextRegion(text: '18', children: [
        OcrTextRegion(
            text: '18', box: (left: 620, top: 240, right: 650, bottom: 260)),
      ]),
    ];
    final d = parser.analyze(PositionedOcrResult(
        fullText: lines.map((l) => l.text).join('\n'),
        lines: const [],
        elapsedMs: 0,
        geometry: OcrPageGeometry(
            width: 800,
            height: 1200,
            blocks: [OcrTextRegion(text: '', children: lines)])));
    expect(d.result.printedTotalVnd, isNull);
    expect(d.result.status.name, 'partialReviewRequired');
    expect(d.notes.any((n) => n.kind == ReceiptNoteKind.conflictingMetadata),
        isTrue);
  });
  test('joins close separator fragments without changing observed digits', () {
    final d = parser.analyze(page([
      [
        ('Amber Tea', 100, 200),
        ('2', 300, 320),
        ('7,', 430, 445),
        ('250.00', 465, 525),
        ('14,500', 620, 680)
      ],
    ]));
    final i = d.result.items.single;
    expect((i.quantity, i.unitPriceVnd, i.lineTotalVnd), ('2', 7250, 14500));
    expect(d.evidence.single.observedTotal, 14500);
    expect(i.rawLine, contains('7, 250.00'));
  });
  test(
      'filters observed standalone barcode and VAT while preserving name order',
      () {
    final d = parser.analyze(page([
      [
        ('Amber', 100, 140),
        ('1234567890123', 145, 230),
        ('VAT', 235, 255),
        ('7%', 260, 278),
        ('1', 300, 320),
        ('10,000', 450, 510),
        ('10,000', 620, 680)
      ],
    ]));
    expect(d.result.items.single.name, 'Amber');
    expect(d.result.items.single.rawLine, contains('1234567890123 VAT 7%'));
  });
  test('model codes and repeated priced toppings keep separate ownership', () {
    final d = parser.analyze(page([
      [
        ('Bolt AB-12345678', 100, 260),
        ('1', 300, 320),
        ('10,000', 450, 510),
        ('10,000', 620, 680)
      ],
      [
        ('+ Pearls', 100, 200),
        ('1', 300, 320),
        ('2,000', 450, 510),
        ('2,000', 620, 680)
      ],
      [
        ('+ Pearls', 100, 200),
        ('1', 300, 320),
        ('2,000', 450, 510),
        ('2,000', 620, 680)
      ],
    ]));
    expect(d.result.items.map((i) => i.name),
        ['Bolt AB-12345678', '+ Pearls', '+ Pearls']);
    final owners = <OcrRegionId>{};
    for (final row in d.evidence) {
      final ids =
          row.bands.expand((b) => b.tokens).map((t) => t.source).toSet();
      expect(owners.intersection(ids), isEmpty);
      owners.addAll(ids);
    }
  });
  test(
      'missing quantity and price remain null; one price is not observed total',
      () {
    var d = parser.analyze(page([
      [('Tea', 100, 200), ('10,000', 450, 510), ('10,000', 620, 680)]
    ]));
    expect(d.result.items.single.quantity, isNull);
    expect(d.result.items.single.needsReview, isTrue);
    d = parser.analyze(page([
      [('Tea', 100, 200), ('2', 300, 320), ('20,000', 620, 680)]
    ]));
    expect(d.result.items.single.unitPriceVnd, isNull);
    d = parser.analyze(page([
      [('Tea', 100, 200), ('1', 300, 320), ('10,000', 450, 510)]
    ]));
    expect(d.evidence.single.observedTotal, isNull);
    expect(d.evidence.single.calculatedTotal, 10000);
  });
  test('does not join two prices, repair glyphs, or bridge distant fragments',
      () {
    for (final (a, b, left) in [
      ('7,000', '250.00', 490.0),
      ('7,', '25O.00', 465.0),
      ('7,', '250.00', 550.0)
    ]) {
      final d = parser.analyze(page([
        [
          ('Tea', 100, 200),
          ('2', 300, 320),
          (a, 430, 445),
          (b, left, left + 60),
          ('14,500', 680, 740)
        ]
      ]));
      expect(d.result.items.every((i) => i.unitPriceVnd != 7250), isTrue);
    }
  });
}
