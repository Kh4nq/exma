import 'dart:io';

import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_platform_composition.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ml_kit_ocr_engine.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final classifier = KeywordCategoryClassifier.fromJson(
    File(categoryKeywordsAsset).readAsStringSync(),
  );

  test('Android production selects native OCR, P03 and the shared classifier',
      () {
    final container = ProviderContainer(
        overrides: aiPlatformOverrides(
      classifier: classifier,
      platform: TargetPlatform.android,
      web: false,
    ));
    addTearDown(container.dispose);
    expect(container.read(ocrEngineProvider), isA<MlKitOcrEngine>());
    expect(container.read(receiptParserProvider), isA<LayoutReceiptParser>());
    expect(container.read(categoryClassifierProvider), same(classifier));
    expect(container.read(isMockOcrProvider), isFalse);
    expect(container.read(receiptPhotoOcrSupportedProvider), isTrue);
  });

  test('Web and desktop report unavailable OCR without synthetic receipt data',
      () async {
    for (final (web, platform) in [
      (true, TargetPlatform.android),
      (true, TargetPlatform.windows),
      (false, TargetPlatform.windows),
      (false, TargetPlatform.iOS),
    ]) {
      final container = ProviderContainer(
          overrides: aiPlatformOverrides(
        classifier: classifier,
        platform: platform,
        web: web,
      ));
      addTearDown(container.dispose);
      final result = await container
          .read(ocrEngineProvider)
          .recognizeImage('selected-image');
      expect(result.success, isFalse);
      expect(result.errorCode, OcrErrorCode.engineUnavailable);
      expect(result.lines, isEmpty);
      expect(container.read(isMockOcrProvider), isFalse);
      expect(container.read(receiptPhotoOcrSupportedProvider), isFalse);
      expect(container.read(categoryClassifierProvider), same(classifier));
    }
  });
}
