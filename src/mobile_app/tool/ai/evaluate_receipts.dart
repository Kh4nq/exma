import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';

const dataDir = 'tool/ai/data';
const timingRepeats = 20;
const rowFields = [
  'name',
  'unit',
  'quantity',
  'unit_price_vnd',
  'line_total_vnd'
];
const headerFields = [
  'merchant_guess',
  'purchase_date_guess',
  'printed_total_vnd'
];

void main(List<String> args) {
  final split = args.firstOrNull ?? 'evaluation';
  if (!['development', 'evaluation', 'real'].contains(split) ||
      (split == 'real' ? args.length > 2 : args.length > 1)) {
    stderr.writeln(
        'Usage: dart run tool/ai/evaluate_receipts.dart [development|evaluation|real [predictions.json]]');
    exitCode = 64;
    return;
  }
  final classifier = KeywordCategoryClassifier.fromJson(
      File(categoryKeywordsAsset).readAsStringSync());
  final parser = VietnameseReceiptParser(classifier: classifier);
  final source = split == 'real'
      ? '$dataDir/real_receipts/manifest.json'
      : '$dataDir/receipt_$split.json';
  final entries = readRows(source);
  final predictions = <String, Map<String, dynamic>>{};
  if (args.length == 2) {
    for (final prediction in readRows(args[1])) {
      final id = prediction['id'] as String;
      if (predictions.containsKey(id)) {
        throw FormatException('Duplicate OCR prediction for $id');
      }
      predictions[id] = prediction;
    }
  }
  final fields = _ParserScores();
  final endToEnd = _ParserScores();
  final categories = _Score();
  final edits = _OcrScores();
  final classificationTimes = <int>[];
  final parserTimes = <int>[];
  final incorrect = <String>[];
  final ids = <String>{};
  final transcriptTiming = Stopwatch();

  for (final entry in entries) {
    final id = entry['id'] as String;
    if (!ids.add(id)) throw FormatException('Duplicate receipt ID: $id');
    if (entry['source'] != (split == 'real' ? 'real' : 'synthetic')) {
      throw FormatException('Invalid source label for $id');
    }
    final expected = entry['expected'] as Map<String, dynamic>;
    if (split == 'real') {
      final image = File('$dataDir/real_receipts/${entry['image']}');
      if (!image.existsSync() || image.lengthSync() == 0) {
        throw FormatException('Missing real image for $id: ${image.path}');
      }
    }
    final transcript = entry['raw_text'] as String;
    final raw = _raw(transcript);
    final parsed = parser.parse(raw); // Warm up before collecting timings.
    if (!fields.add(expected, parsed)) incorrect.add(id);
    for (var i = 0; i < timingRepeats; i++) {
      transcriptTiming
        ..reset()
        ..start();
      parser.parse(raw);
      parserTimes.add(transcriptTiming.elapsedMicroseconds);
    }
    for (final item in expected['items'] as List) {
      final name = item['name'] as String?;
      if (name == null) continue;
      final actual = classifier.classify(name);
      categories.add(item['category_code'], actual.categoryCode);
      for (var i = 0; i < timingRepeats; i++) {
        transcriptTiming
          ..reset()
          ..start();
        classifier.classify(name);
        classificationTimes.add(transcriptTiming.elapsedMicroseconds);
      }
    }
    final prediction = predictions[id];
    if (prediction != null) {
      final success = prediction['success'] as bool;
      final elapsed = prediction['elapsed_ms'] as int;
      if (elapsed < 0) throw FormatException('Negative OCR duration for $id');
      final text = success ? prediction['text'] as String : '';
      edits.add(transcript, text, elapsed, success);
      endToEnd.add(expected, parser.parse(_raw(text, success: success)));
    }
  }
  if (predictions.keys.any((id) => !ids.contains(id))) {
    throw const FormatException('OCR prediction without a reference image ID');
  }
  print(const JsonEncoder.withIndent('  ').convert({
    'split': split,
    'cases': entries.length,
    'real_images': split == 'real' ? entries.length : 0,
    'parser_on_reference_text': fields.report(),
    'parser_p95_us': _p95(parserTimes),
    'parser_case_ids_with_mismatch': incorrect,
    'classifier_on_gold_names': categories.report(),
    'classifier_p95_us': _p95(classificationTimes),
    'ocr': edits.report(),
    if (edits.latencies.isNotEmpty) 'parser_on_ocr_text': endToEnd.report(),
  }));
}

List<Map<String, dynamic>> readRows(String path) =>
    (jsonDecode(File(path).readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();

OcrRawResult _raw(String text, {bool success = true}) => OcrRawResult(
    success: success, fullText: text, lines: const [], elapsedMs: 0);

int? _p95(List<int> values) {
  if (values.isEmpty) return null;
  values.sort();
  return values[(values.length * 0.95).ceil() - 1];
}

class _Score {
  int correct = 0, total = 0, knownCorrect = 0, knownTotal = 0;

  bool add(Object? expected, Object? actual, {bool present = true}) {
    final equal = present && expected == actual;
    total++;
    if (equal) correct++;
    if (expected != null) {
      knownTotal++;
      if (equal) knownCorrect++;
    }
    return equal;
  }

  Map<String, Object?> report() => {
        'correct': correct,
        'total': total,
        'accuracy': total == 0 ? null : correct / total,
        'known_correct': knownCorrect,
        'known_total': knownTotal,
        'known_accuracy': knownTotal == 0 ? null : knownCorrect / knownTotal,
      };
}

class _ParserScores {
  int missingRows = 0, extraRows = 0;
  final rows = {for (final field in rowFields) field: _Score()};
  final header = {for (final field in headerFields) field: _Score()};

  bool add(Map<String, dynamic> expected, OcrParseResult parsed) {
    final expectedRows = expected['items'] as List;
    final delta = parsed.items.length - expectedRows.length;
    missingRows += max(0, -delta);
    extraRows += max(0, delta);
    var exact = delta == 0;
    final actualHeader = {
      'merchant_guess': parsed.merchantGuess,
      'purchase_date_guess': parsed.purchaseDateGuess,
      'printed_total_vnd': parsed.printedTotalVnd,
    };
    for (final field in headerFields) {
      exact = header[field]!.add(expected[field], actualHeader[field]) && exact;
    }
    for (var index = 0; index < expectedRows.length; index++) {
      final gold = expectedRows[index] as Map;
      final present = index < parsed.items.length;
      final item = present ? parsed.items[index] : null;
      final actual = {
        'name': item?.name,
        'unit': item?.unit,
        'quantity': item?.quantity,
        'unit_price_vnd': item?.unitPriceVnd,
        'line_total_vnd': item?.lineTotalVnd,
      };
      for (final field in rowFields) {
        exact =
            rows[field]!.add(gold[field], actual[field], present: present) &&
                exact;
      }
    }
    return exact;
  }

  Map<String, Object> report() => {
        'missing_rows': missingRows,
        'extra_rows': extraRows,
        'row_fields': rows.map((key, score) => MapEntry(key, score.report())),
        'header_fields':
            header.map((key, score) => MapEntry(key, score.report())),
      };
}

class _OcrScores {
  final latencies = <int>[];
  int successes = 0, chars = 0, charEdits = 0, words = 0, wordEdits = 0;
  void add(String gold, String text, int latency, bool success) {
    if (success) successes++;
    final whitespace = RegExp(r'\s+');
    final expected = gold.trim().replaceAll(whitespace, ' ');
    final actual = text.trim().replaceAll(whitespace, ' ');
    final expectedWords = expected.isEmpty ? <String>[] : expected.split(' ');
    final actualWords = actual.isEmpty ? <String>[] : actual.split(' ');
    final expectedChars = expected.runes.toList();
    chars += expectedChars.length;
    words += expectedWords.length;
    charEdits += _editDistance(expectedChars, actual.runes.toList());
    wordEdits += _editDistance(expectedWords, actualWords);
    latencies.add(latency);
  }

  Map<String, Object?> report() => {
        'runs': latencies.length,
        'successes': successes,
        'p95_ms': _p95(latencies),
        'cer': chars == 0 ? null : charEdits / chars,
        'wer': words == 0 ? null : wordEdits / words,
      };
}

int _editDistance<T>(List<T> expected, List<T> actual) {
  var previous = List.generate(actual.length + 1, (index) => index);
  for (var i = 0; i < expected.length; i++) {
    final next = List<int>.filled(actual.length + 1, 0)..[0] = i + 1;
    for (var j = 0; j < actual.length; j++) {
      next[j + 1] = min(
        min(next[j] + 1, previous[j + 1] + 1),
        previous[j] + (expected[i] == actual[j] ? 0 : 1),
      );
    }
    previous = next;
  }
  return previous.last;
}
