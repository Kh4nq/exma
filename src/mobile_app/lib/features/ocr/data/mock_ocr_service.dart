import 'dart:convert';
import 'package:flutter/services.dart';
import '../domain/ocr_contracts.dart';

enum MockOcrScenario {
  clear,
  totalMismatch,
  missingFields,
  noText,
  permissionDenied,
  imageUnreadable
}

/// Mock raw.fullText carries the fixture JSON, not actual recognized text.
class MockOcrService implements OcrEngine, ReceiptParser {
  final MockOcrScenario scenario;
  final AssetBundle bundle;
  MockOcrService({this.scenario = MockOcrScenario.clear, AssetBundle? bundle})
      : bundle = bundle ?? rootBundle;
  @override
  Future<OcrRawResult> recognizeImage(String localFilePath) async {
    if (scenario == MockOcrScenario.permissionDenied ||
        scenario == MockOcrScenario.imageUnreadable)
      return OcrRawResult(
          success: false,
          fullText: '',
          lines: const [],
          elapsedMs: 0,
          errorCode: scenario == MockOcrScenario.permissionDenied
              ? OcrErrorCode.permissionDenied
              : OcrErrorCode.imageUnreadable);
    final fixture =
        await bundle.loadString('assets/ocr/hd05_${scenario.index + 1}.json');
    final j = jsonDecode(fixture) as Map<String, dynamic>;
    return OcrRawResult(
        success: true,
        fullText: fixture,
        lines:
            (j['items'] as List).map((i) => i['raw_line'] as String).toList(),
        elapsedMs: 0);
  }

  @override
  OcrParseResult parse(OcrRawResult raw) {
    if (!raw.success) throw StateError('Cannot parse failed recognition');
    final j = jsonDecode(raw.fullText) as Map<String, dynamic>;
    return parseFixture(j);
  }

  static OcrParseResult parseFixture(Map<String, dynamic> j) => OcrParseResult(
      schemaVersion: j['schema_version'] as String,
      status: const {
        'READY_FOR_REVIEW': OcrParseStatus.readyForReview,
        'PARTIAL_REVIEW_REQUIRED': OcrParseStatus.partialReviewRequired,
        'FAILED_NO_ITEMS': OcrParseStatus.failedNoItems
      }[j['status']]!,
      merchantGuess: j['merchant_guess'] as String?,
      purchaseDateGuess: j['purchase_date_guess'] as String?,
      printedTotalVnd: j['printed_total_vnd'] as int?,
      computedTotalVnd: j['computed_total_vnd'] as int,
      discrepancyVnd: j['discrepancy_vnd'] as int?,
      items: (j['items'] as List).map((value) {
        final i = value as Map<String, dynamic>;
        return ParsedReceiptItem(
            name: i['name'] as String?,
            unit: i['unit'] as String,
            quantity: i['quantity'] as String?,
            unitPriceVnd: i['unit_price_vnd'] as int?,
            lineTotalVnd: i['line_total_vnd'] as int?,
            suggestedCategoryCode: i['suggested_category_code'] as String,
            needsReview: i['needs_review'] as bool,
            reviewReasons: (i['review_reasons'] as List)
                .map((v) => const {
                      'MISSING_NAME': ReviewReason.missingName,
                      'MISSING_QUANTITY': ReviewReason.missingQuantity,
                      'MISSING_UNIT_PRICE': ReviewReason.missingUnitPrice,
                      'NON_INTEGER_LINE_TOTAL':
                          ReviewReason.nonIntegerLineTotal,
                      'PRICE_LOW_CONFIDENCE': ReviewReason.priceLowConfidence,
                      'TOTAL_MISMATCH': ReviewReason.totalMismatch
                    }[v]!)
                .toList(),
            rawLine: i['raw_line'] as String);
      }).toList());
}
