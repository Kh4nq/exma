import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/ocr.dart';
import '../image/correcting_receipt_image_picker.dart' show receiptMlKitChannel;
import 'ocr_geometry.dart';

class MlKitOcrEngine implements OcrEngine {
  const MlKitOcrEngine({this.channel = receiptMlKitChannel});

  final MethodChannel channel;

  @override
  Future<OcrRawResult> recognizeImage(String localFilePath) async {
    final timer = Stopwatch()..start();
    OcrRawResult failure(OcrErrorCode code, [String? message]) => OcrRawResult(
          success: false,
          fullText: '',
          lines: const [],
          elapsedMs: timer.elapsedMilliseconds,
          errorCode: code,
          errorMessage: message,
        );
    if (localFilePath.trim().isEmpty)
      return failure(OcrErrorCode.imageUnreadable);
    try {
      final output = await channel.invokeMapMethod<String, Object?>(
        'recognizeLatin',
        {'path': localFilePath},
      ).timeout(const Duration(seconds: 30));
      final text = output?['text'];
      final lines = output?['lines'];
      if (text is! String ||
          lines is! List ||
          lines.any((line) => line is! String)) {
        return failure(OcrErrorCode.unknown);
      }
      if (text.trim().isEmpty) return failure(OcrErrorCode.noTextDetected);
      final rawLines = List<String>.unmodifiable(lines.cast<String>());
      final geometry = OcrPageGeometry.fromWire(output?['layout']);
      if (geometry != null) {
        return PositionedOcrResult(
          fullText: text,
          lines: rawLines,
          elapsedMs: timer.elapsedMilliseconds,
          geometry: geometry,
        );
      }
      return OcrRawResult(
        success: true,
        fullText: text,
        lines: rawLines,
        elapsedMs: timer.elapsedMilliseconds,
      );
    } on MissingPluginException {
      return failure(OcrErrorCode.engineUnavailable);
    } on TimeoutException {
      return failure(OcrErrorCode.engineUnavailable, 'OCR timed out');
    } on PlatformException catch (error) {
      final code = switch (error.code) {
        'permission_denied' => OcrErrorCode.permissionDenied,
        'invalid_image' => OcrErrorCode.imageUnreadable,
        'engine_unavailable' => OcrErrorCode.engineUnavailable,
        _ => OcrErrorCode.unknown,
      };
      return failure(code, error.message);
    }
  }
}
