import 'dart:math' as math;

import '../receipt/ocr_geometry.dart';

/// Maximum image width fed into OpenCV perspective correction and ML Kit OCR.
const int defaultReceiptOcrMaxWidth = 1600;
const int defaultReceiptMaxPixels = 6000000;
const int defaultReceiptMaxSide = 6000;

/// Upright decode + downscale geometry used before OpenCV / ML Kit OCR.
class ReceiptResizePlan {
  const ReceiptResizePlan({
    required this.inSampleSize,
    required this.rawUprightWidth,
    required this.rawUprightHeight,
    required this.decodedUprightWidth,
    required this.decodedUprightHeight,
    required this.targetWidth,
    required this.targetHeight,
  });

  final int inSampleSize;
  final int rawUprightWidth;
  final int rawUprightHeight;
  final int decodedUprightWidth;
  final int decodedUprightHeight;
  final int targetWidth;
  final int targetHeight;

  bool get wasResized =>
      targetWidth != rawUprightWidth || targetHeight != rawUprightHeight;

  double get scaleX => targetWidth / rawUprightWidth;
  double get scaleY => targetHeight / rawUprightHeight;
}

/// Computes the upright decode + `maxWidth` resize plan matching
/// `ReceiptImageDecode.kt` (`computeReceiptDecodePlan`).
ReceiptResizePlan computeReceiptResizePlan({
  required int rawWidth,
  required int rawHeight,
  int exifRotationDegrees = 0,
  int maxWidth = defaultReceiptOcrMaxWidth,
  int maxPixels = defaultReceiptMaxPixels,
  int maxSide = defaultReceiptMaxSide,
}) {
  if (rawWidth <= 0 || rawHeight <= 0) {
    throw ArgumentError('Image dimensions must be positive');
  }
  final normalizedRotation = ((exifRotationDegrees % 360) + 360) % 360;
  final swapsAxes = normalizedRotation == 90 || normalizedRotation == 270;
  final rawUprightW = swapsAxes ? rawHeight : rawWidth;
  final rawUprightH = swapsAxes ? rawWidth : rawHeight;

  var sample = 1;
  int sampled(int side) => (side + sample - 1) ~/ sample;
  while (sampled(rawUprightW) * sampled(rawUprightH) > maxPixels ||
      math.max(sampled(rawUprightW), sampled(rawUprightH)) > maxSide) {
    sample *= 2;
  }
  if (maxWidth > 0) {
    while (rawUprightW ~/ (sample * 2) >= maxWidth) {
      sample *= 2;
    }
  }

  final decodedW = math.max(1, rawUprightW ~/ sample);
  final decodedH = math.max(1, rawUprightH ~/ sample);
  final targetW =
      maxWidth > 0 && decodedW > maxWidth ? maxWidth : decodedW;
  final targetH = maxWidth > 0 && decodedW > maxWidth
      ? math.max(1, (decodedH * maxWidth / decodedW).round())
      : decodedH;

  return ReceiptResizePlan(
    inSampleSize: sample,
    rawUprightWidth: rawUprightW,
    rawUprightHeight: rawUprightH,
    decodedUprightWidth: decodedW,
    decodedUprightHeight: decodedH,
    targetWidth: targetW,
    targetHeight: targetH,
  );
}

/// Maps a bounding box from the resized OCR bitmap space back to upright
/// original image coordinates.
OcrBox mapBoxFromResizedToUpright(OcrBox box, ReceiptResizePlan plan) => (
      left: box.left / plan.scaleX,
      top: box.top / plan.scaleY,
      right: box.right / plan.scaleX,
      bottom: box.bottom / plan.scaleY,
    );

/// Maps a bounding box from upright original image coordinates into the
/// resized OCR bitmap space.
OcrBox mapBoxFromUprightToResized(OcrBox box, ReceiptResizePlan plan) => (
      left: box.left * plan.scaleX,
      top: box.top * plan.scaleY,
      right: box.right * plan.scaleX,
      bottom: box.bottom * plan.scaleY,
    );
