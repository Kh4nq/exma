import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ocr/data/receipt_image_picker.dart';
import '../../ocr/application/ocr_providers.dart';
import '../category/keyword_category_classifier.dart';
import '../domain/ocr.dart';
import 'ai_receipt_providers.dart';

/// Native receipt OCR is available only in the Android runner. Other platforms
/// keep AI4/AI5 and report an unavailable engine instead of recognizing fixtures.
List<Override> aiPlatformOverrides({
  required KeywordCategoryClassifier classifier,
  TargetPlatform? platform,
  bool? web,
}) =>
    [
      ...aiReceiptOverrides(
        classifier: classifier,
        engine: !(web ?? kIsWeb) &&
                (platform ?? defaultTargetPlatform) == TargetPlatform.android
            ? null
            : const UnavailableOcrEngine(),
        picker: (web ?? kIsWeb) ||
                (platform ?? defaultTargetPlatform) != TargetPlatform.android
            ? DeviceReceiptImagePicker()
            : null,
      ),
      receiptPhotoOcrSupportedProvider.overrideWithValue(!(web ?? kIsWeb) &&
          (platform ?? defaultTargetPlatform) == TargetPlatform.android),
    ];

class UnavailableOcrEngine implements OcrEngine {
  const UnavailableOcrEngine();

  @override
  Future<OcrRawResult> recognizeImage(String localFilePath) async =>
      const OcrRawResult(
        success: false,
        fullText: '',
        lines: [],
        elapsedMs: 0,
        errorCode: OcrErrorCode.engineUnavailable,
      );
}
