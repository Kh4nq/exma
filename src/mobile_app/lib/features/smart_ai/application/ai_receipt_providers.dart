import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ocr/application/ocr_providers.dart';
import '../../ocr/data/receipt_image_picker.dart';
import '../beneficiaries/history_beneficiary_suggester.dart';
import '../domain/ocr.dart';
import '../domain/suggestions.dart';
import '../image/correcting_receipt_image_picker.dart';
import '../receipt/ml_kit_ocr_engine.dart';
import '../receipt/vietnamese_receipt_parser.dart';
import 'ai_beneficiary_provider.dart';
import 'ai_classifier_provider.dart';

final aiReceiptParserProvider = Provider<ReceiptParser>(
  (ref) =>
      LayoutReceiptParser(classifier: ref.watch(aiCategoryClassifierProvider)),
);
final aiOcrEngineProvider =
    Provider<OcrEngine>((ref) => const MlKitOcrEngine());
final aiReceiptImagePickerProvider = Provider<ReceiptImagePicker>(
  (ref) =>
      CorrectingReceiptImagePicker(sourcePicker: DeviceReceiptImagePicker()),
);

/// Composition for manual entry and the existing paired FE6 mock.
List<Override> aiManualEntryOverrides({
  required CategoryClassifier classifier,
  BeneficiaryHistorySource? historySource,
}) =>
    [
      ...aiCategoryOverrides(classifier),
      if (historySource != null)
        ...aiBeneficiaryOverrides(historySource)
      else
        ...aiRepositoryBeneficiaryOverrides(),
    ];

/// Real/text OCR composition. Supply an engine that returns OCR text and geometry.
List<Override> aiReceiptOverrides({
  required CategoryClassifier classifier,
  BeneficiaryHistorySource? historySource,
  OcrEngine? engine,
  ReceiptImagePicker? picker,
}) =>
    [
      ...aiManualEntryOverrides(
        classifier: classifier,
        historySource: historySource,
      ),
      if (engine != null) aiOcrEngineProvider.overrideWithValue(engine),
      if (picker != null)
        aiReceiptImagePickerProvider.overrideWithValue(picker),
      ocrEngineProvider.overrideWith((ref) => ref.watch(aiOcrEngineProvider)),
      receiptParserProvider
          .overrideWith((ref) => ref.watch(aiReceiptParserProvider)),
      receiptImagePickerProvider
          .overrideWith((ref) => ref.watch(aiReceiptImagePickerProvider)),
      isMockOcrProvider.overrideWithValue(false),
    ];
