// Selectively adapted from the old receipt_layout_measurement.dart / ocrReplay.
// Only imports production classes at the pinned commit; no native OCR or candidates.
import 'dart:convert';
import 'dart:io';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';

OcrRawResult replayRaw(Map<String, dynamic> source) {
  final geometry = OcrPageGeometry.fromWire(source['geometry']);
  if (source['success'] != true || geometry == null) {
    throw FormatException('Expected successful captured geometry');
  }
  return PositionedOcrResult(
    fullText: source['text'] as String,
    lines: (source['lines'] as List).cast<String>(),
    elapsedMs: source['ocr_ms'] as int,
    geometry: geometry,
  );
}

Map<String, Object?> encode(LayoutParseDetails details) {
  final result = details.result, layout = details.layout;
  return {
    'schema_version': result.schemaVersion,
    'status': result.status.name,
    'merchant': result.merchantGuess,
    'purchase_date': result.purchaseDateGuess,
    'printed_vnd': result.printedTotalVnd,
    'computed_vnd': result.computedTotalVnd,
    'discrepancy_vnd': result.discrepancyVnd,
    'items': result.items.map((i) => {
      'name': i.name, 'unit': i.unit, 'quantity': i.quantity,
      'unit_price_vnd': i.unitPriceVnd, 'line_total_vnd': i.lineTotalVnd,
      'category': i.suggestedCategoryCode, 'needs_review': i.needsReview,
      'review_reasons': i.reviewReasons.map((r) => r.name).toList(),
      'raw_line': i.rawLine,
      'missing_fields': [if (i.name == null) 'name', if (i.quantity == null) 'quantity',
        if (i.unitPriceVnd == null) 'unit_price_vnd', if (i.lineTotalVnd == null) 'line_total_vnd'],
    }).toList(),
    'layout': layout == null ? null : {
      'width': layout.width, 'glyph_height': layout.glyphHeight,
      'bands': layout.bands.map((b) => {
        'text': b.text, 'y': b.y, 'height': b.height, 'ambiguous': b.ambiguous,
        'tokens': b.tokens.map((t) => {
          'text': t.text, 'box': [t.box.left, t.box.top, t.box.right, t.box.bottom],
          'y': t.y, 'source': [t.source.block, t.source.line, t.source.element],
        }).toList(),
      }).toList(),
    },
    'rows': details.evidence.map((row) => {
      'bands': row.bands.map((b) => layout!.bands.indexOf(b)).toList(),
      'observed_total_vnd': row.observedTotal, 'calculated_total_vnd': row.calculatedTotal,
      'issues': row.issues,
    }).toList(),
    'notes': details.notes.map((n) => {'kind': n.kind.name, 'raw_line': n.rawLine}).toList(),
    'balance': details.balance == null ? null : {
      'status': details.balance!.status,
      'line_amounts_vnd': details.balance!.lineAmountsVnd,
      'adjustments_vnd': details.balance!.adjustmentsVnd,
      'expected_vnd': details.balance!.expectedVnd,
      'difference_vnd': details.balance!.differenceVnd,
    },
    'trace_availability': {
      'row_evidence': details.evidence.isNotEmpty,
      'column_roles': 'not_exported', 'numeric_tracks': 'not_exported',
      'hypothesis_scores': 'not_exported',
      'fallback_branch': 'not_exported_explicitly; layout/evidence presence is reported without inferring the branch',
    },
  };
}

void main(List<String> args) {
  if (args.length != 4) throw ArgumentError('capture.json keywords.json NEW-output.json source-revision');
  final input = jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
  final classifier = KeywordCategoryClassifier.fromJson(File(args[1]).readAsStringSync());
  final parser = LayoutReceiptParser(classifier: classifier);
  final cases = <Map<String, Object?>>[];
  for (final row in input['cases'] as List) {
    for (final variant in ['before', 'after']) {
      final capture = row[variant];
      if (capture == null) continue;
      try {
        cases.add({'id': row['id'], 'variant': variant,
          'result': encode(parser.analyze(replayRaw(capture as Map<String, dynamic>))),
          'error': null});
      } catch (e, stack) {
        cases.add({'id': row['id'], 'variant': variant, 'result': null,
          'error': '$e', 'stack': '$stack'});
      }
    }
  }
  final output = File(args[2]);
  if (output.existsSync()) throw StateError('Refusing to overwrite replay output');
  output.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
    'source_commit': args[3],
    'parser': 'LayoutReceiptParser', 'classifier': 'KeywordCategoryClassifier (production asset)',
    'cases': cases,
  })}\n');
  if (cases.any((c) => c['error'] != null)) exitCode = 1;
}
