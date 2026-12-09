import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Word = (String, double, double);
PositionedOcrResult observed(List<List<Word>> rows, {double rowGap = 70}) {
  final lines = [
    for (final (i, row) in rows.indexed)
      OcrTextRegion(text: row.map((w) => w.$1).join(' '), children: [
        for (final w in row)
          OcrTextRegion(text: w.$1, box: (
            left: w.$2,
            top: 40 + i * rowGap,
            right: w.$3,
            bottom: 76 + i * rowGap
          ))
      ])
  ];
  return PositionedOcrResult(
      fullText: lines.map((l) => l.text).join('\n'),
      lines: const [],
      elapsedMs: 0,
      geometry: OcrPageGeometry(
          width: 800,
          height: 1600,
          blocks: [OcrTextRegion(text: '', children: lines)]));
}

List<Word> spaced(String name) => [
      (name, 20, 80),
      ('1', 150, 160),
      ('x', 180, 195),
      ('12,000', 220, 310),
      ('12,000', 380, 470)
    ];

void main() {
  const parser = LayoutReceiptParser();
  for (final (marker, q, total) in [
    ('1x', '1', 12000),
    ('3x', '3', 36000),
    ('1×', '1', 12000)
  ]) {
    test(
        'an observed $marker element starts arithmetic inside a tightly spaced name cell',
        () {
      final d = parser.analyze(observed([
        spaced('Rice'),
        [
          ('Tea', 60, 110),
          (marker, 130, 180),
          ('12,000', 193, 322),
          ('$total', 345, 476)
        ],
        spaced('Soup'),
      ]));
      final item = d.result.items.singleWhere((i) => i.name == 'Tea');
      expect((item.quantity, item.unitPriceVnd, item.lineTotalVnd),
          (q, 12000, total));
      expect(item.needsReview, isFalse);
      expect(item.rawLine, contains(marker));
    });
  }
  test('dimension/model text is preserved and illegible quantity stays null',
      () {
    final d = parser.analyze(observed([
      spaced('Rice'),
      [('Cable', 60, 110), ('3x4mm', 130, 210), ('AB-1X', 230, 300)],
      [
        ('Tea', 60, 110),
        ('Ix', 130, 180),
        ('12,000', 193, 322),
        ('12,000', 345, 476)
      ],
      spaced('Soup'),
    ]));
    expect(d.result.items.any((i) => (i.name ?? '').contains('3x4mm AB-1X')),
        isTrue);
    expect(
        d.result.items
            .where((i) => i.rawLine.contains('Ix'))
            .every((i) => i.quantity == null),
        isTrue);
  });
  test('explicit contact/tax labels do not become item names', () {
    final d = parser.analyze(observed([
      spaced('Rice'),
      [('DT:12345678', 20, 180)],
      [('Fax:87654321', 20, 180)],
      [('168so thue: 0123456789', 20, 310)],
      [('Email:', 20, 100), ('Hotline:', 120, 220), ('FAX:12345678', 240, 410)],
      [('Web', 20, 70), ('www.example.vn', 80, 280)],
      spaced('Soup'),
    ]));
    expect(d.result.items.map((i) => i.name), ['Rice', 'Soup']);
  });
  test('an unresolved product model stays in source evidence for manual review',
      () {
    final d = parser.analyze(observed([
      [('1', 30, 40), ('123456789012', 80, 250), ('AB1-CD2-E03', 300, 490)],
      [('1', 220, 235), ('21,000', 300, 390), ('21,000', 470, 560)],
    ], rowGap: 35));
    expect(d.result.items.single.rawLine, contains('AB1-CD2-E03'));
    expect(d.result.items.single.name, isNull);
    // One unlabeled row is insufficient evidence to infer numeric roles.
    expect(d.result.items.single.quantity, isNull);
    expect(d.result.items.single.unitPriceVnd, isNull);
    expect(d.result.items.single.needsReview, isTrue);
  });
}
