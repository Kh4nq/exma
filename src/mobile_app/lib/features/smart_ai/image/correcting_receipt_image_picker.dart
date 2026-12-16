import 'dart:async';

import 'package:flutter/services.dart';

import '../../ocr/data/receipt_image_picker.dart';
import 'receipt_image_sizing.dart';

const receiptMlKitChannel = MethodChannel('exma.ai/receipt');

typedef ReceiptImageSelection = ({
  String originalPath,
  String ocrPath,
  bool corrected,
});

class CorrectingReceiptImagePicker implements ReceiptImagePicker {
  CorrectingReceiptImagePicker({
    required this.sourcePicker,
    this.channel = receiptMlKitChannel,
    this.saveDebugOverlay = false,
    this.maxWidth = defaultReceiptOcrMaxWidth,
  }) : assert(maxWidth > 0);

  final ReceiptImagePicker sourcePicker;
  final MethodChannel channel;
  final bool saveDebugOverlay;
  final int maxWidth;

  /// Available for the AI harness and later DP local image persistence.
  ReceiptImageSelection? get lastSelection => _lastSelection;
  ReceiptImageSelection? _lastSelection;

  /// Native decision metadata from the latest acquisition, including any local overlay.
  Map<String, Object?>? get lastCorrection => _lastCorrection;
  Map<String, Object?>? _lastCorrection;

  @override
  Future<String?> pickImage(ImageSource source) async {
    _lastSelection = null;
    _lastCorrection = null;
    final pickedPath = await sourcePicker.pickImage(source);
    if (pickedPath == null) return null;
    return _prepare(pickedPath);
  }

  /// The queue uses a private picker instance. Never persist a transient source.
  Future<ReceiptImageSelection> prepareBatch(String path) async {
    _lastCorrection = null;
    _lastSelection = null;
    await _prepare(path);
    final image = lastSelection!;
    if (image.originalPath == path) {
      throw const FormatException('Could not retain a private original');
    }
    return image;
  }

  Future<void> discardCopy(String path) =>
      discard((originalPath: path, ocrPath: path, corrected: false));

  // A platform timeout does not cancel the native operation. Reclaim a copy
  // returned after the caller has already fallen back or cancelled.
  Future<T?> _nativeCopy<T>(String method, Map<String, Object> args) {
    var expired = false;
    return channel.invokeMethod<T>(method, args).then((value) {
      if (expired) {
        final path = value is Map ? value['path'] : value;
        if (path is String && path != args['path'])
          unawaited(discardCopy(path));
      }
      return value;
    }).timeout(const Duration(seconds: 15), onTimeout: () {
      expired = true;
      throw TimeoutException(method);
    });
  }

  Future<String> _prepare(String pickedPath) async {
    var originalPath = pickedPath;
    try {
      // The picker can return a short-lived cache path. Save a separate copy
      // without rewriting its encoding, extension or orientation metadata.
      originalPath =
          await _nativeCopy<String>('retainOriginal', {'path': pickedPath}) ??
              pickedPath;
      final reply = await _nativeCopy<Object?>(
        'correctImage',
        {
          'path': originalPath,
          if (saveDebugOverlay) 'debugOverlay': true,
          if (maxWidth != defaultReceiptOcrMaxWidth) 'maxWidth': maxWidth,
        },
      );
      final decision = reply is Map && reply.keys.every((key) => key is String)
          ? Map<String, Object?>.from(reply)
          : null;
      _lastCorrection = decision == null
          ? const {'corrected': false, 'reason': 'no_native_decision'}
          : Map.unmodifiable(decision);
      final jpeg = decision?['path'];
      if (decision?['corrected'] != true ||
          jpeg is! String ||
          jpeg.isEmpty ||
          jpeg == originalPath) {
        return _useOriginal(originalPath);
      }
      _lastSelection =
          (originalPath: originalPath, ocrPath: jpeg, corrected: true);
      return jpeg;
    } on TimeoutException {
      _lastCorrection = const {'corrected': false, 'reason': 'timeout'};
      return _useOriginal(originalPath);
    } on MissingPluginException {
      _lastCorrection = const {'corrected': false, 'reason': 'missing_plugin'};
      return _useOriginal(originalPath);
    } on PlatformException catch (error) {
      // Picker errors are outside this try block and still reach FE6.
      _lastCorrection = {'corrected': false, 'reason': error.code};
      return _useOriginal(originalPath);
    }
  }

  String _useOriginal(String path) {
    if (_lastCorrection?['corrected'] == true) {
      _lastCorrection = {
        ..._lastCorrection!,
        'corrected': false,
        'reason': 'invalid_native_path'
      };
    }
    _lastSelection = (originalPath: path, ocrPath: path, corrected: false);
    return path;
  }

  /// Drops a native cache copy if a caller no longer needs to review it.
  Future<void> discard(ReceiptImageSelection selection,
      {bool keepOriginal = false}) async {
    final isCurrent = _lastSelection == selection;
    final overlay = isCurrent ? (_lastCorrection?['overlay_path']) : null;
    try {
      await channel.invokeMethod<void>('discardImages', {
        'paths': [
          if (!keepOriginal) selection.originalPath,
          if (!keepOriginal || selection.ocrPath != selection.originalPath)
            selection.ocrPath,
          if (overlay is String) overlay
        ],
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      // Cache cleanup is best-effort.
    } on MissingPluginException {
      // The source picker owns its original in the fallback flow.
    } on PlatformException {
      // Cache cleanup is best-effort.
    }
    if (_lastSelection == selection) {
      _lastSelection = null;
      _lastCorrection = null;
    }
  }
}
