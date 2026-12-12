import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../bills/application/bill_editor_controller.dart';
import '../../smart_ai/image/correcting_receipt_image_picker.dart';
import '../domain/ocr_contracts.dart';
import '../domain/receipt_currency.dart';
import 'ocr_review_controller.dart';

enum ScanStage {
  queued,
  scanning,
  ready,
  failed,
  cancelled,
  skipped,
  saving,
  saveFailed,
  saved
}

class BatchReceipt {
  BatchReceipt._(this.path);
  final String path;
  ScanStage stage = ScanStage.queued;
  String? message;
  String? draftId;
  OcrReviewController? review;
  String? _original;
  BillEditorController? _editor;
  final _key = const Uuid().v4();
}

/// The picker owns input paths. This queue owns only retained originals and
/// corrected copies, transferring the former to SQLite after a successful save.
class OcrBatchController extends ChangeNotifier {
  static const limit = 10;
  OcrBatchController({
    required Iterable<String> paths,
    required this.prepare,
    required this.discard,
    required this.engine,
    required this.parser,
    required this.newEditor,
  }) : entries = List.unmodifiable(paths
            .where((p) => p.trim().isNotEmpty)
            .toSet()
            .map(BatchReceipt._)) {
    if (entries.isEmpty || entries.length > limit)
      throw ArgumentError('Invalid batch size');
  }
  final List<BatchReceipt> entries;
  final Future<ReceiptImageSelection> Function(String) prepare;
  final Future<void> Function(String) discard;
  final OcrEngine engine;
  final ReceiptParser parser;
  final BillEditorController Function() newEditor;
  bool _disposed = false;
  bool _running = false;
  int _epoch = 0;
  bool get running => _running;
  bool get saving => entries.any((e) => e.stage == ScanStage.saving);
  int get completed => entries
      .where((e) =>
          e.stage != ScanStage.queued &&
          e.stage != ScanStage.scanning &&
          e.stage != ScanStage.cancelled)
      .length;

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  Future<void> run() async {
    if (_disposed || running) return;
    _running = true;
    final epoch = _epoch;
    try {
      for (final entry in entries) {
        if (_disposed || epoch != _epoch) break;
        if (entry.stage != ScanStage.queued) continue;
        entry.stage = ScanStage.scanning;
        _emit();
        await _scan(entry, epoch);
      }
    } finally {
      _running = false;
      _emit();
    }
  }

  Future<void> _drop(String path) async {
    try {
      await discard(path);
    } catch (_) {/* Best effort for private native copies. */}
  }

  Future<void> _scan(BatchReceipt entry, int epoch) async {
    ReceiptImageSelection? image;
    var retained = false;
    bool stale() => _disposed || epoch != _epoch;
    try {
      image = await prepare(entry.path);
      if (stale()) return;
      final raw = await engine.recognizeImage(image.ocrPath);
      if (stale()) return;
      if (!raw.success) throw const FormatException();
      final currency = receiptCurrency(raw.fullText);
      if (currency == ReceiptCurrency.foreign) {
        entry.message = foreignReceiptWarning;
        entry.stage = ScanStage.failed;
        return;
      }
      final result = parser.parse(raw);
      if (result.status == OcrParseStatus.failedNoItems || result.items.isEmpty)
        throw const FormatException();
      entry._original = image.originalPath;
      entry.review = OcrReviewController(result,
          ambiguousCurrency: currency == ReceiptCurrency.ambiguous,
          imagePath: image.originalPath);
      retained = true;
      entry.stage = ScanStage.ready;
    } catch (_) {
      if (!stale()) {
        entry.message = 'Không đọc được hóa đơn. Thử lại hoặc bỏ qua ảnh này.';
        entry.stage = ScanStage.failed;
      }
    } finally {
      if (image != null) {
        if (image.ocrPath != image.originalPath) await _drop(image.ocrPath);
        if (!retained) await _drop(image.originalPath);
      }
      _emit();
    }
  }

  /// Native work already dispatched drains once. Its late result is discarded.
  void cancel() {
    if (_disposed) return;
    _epoch++;
    for (final e in entries) {
      if (e.stage == ScanStage.queued || e.stage == ScanStage.scanning)
        e.stage = ScanStage.cancelled;
    }
    _emit();
  }

  Future<void> retry(BatchReceipt e) async {
    if (_disposed ||
        running ||
        !entries.contains(e) ||
        (e.stage != ScanStage.failed &&
            e.stage != ScanStage.cancelled &&
            e.stage != ScanStage.ready)) return;
    if (e.stage == ScanStage.ready) _release(e);
    e.message = null;
    e.stage = ScanStage.queued;
    await run();
  }

  void skip(BatchReceipt e) {
    if (_disposed ||
        !entries.contains(e) ||
        !const {
          ScanStage.ready,
          ScanStage.queued,
          ScanStage.saveFailed,
          ScanStage.failed,
          ScanStage.cancelled
        }.contains(e.stage)) return;
    e.stage = ScanStage.skipped;
    e.message = null;
    _release(e);
    _emit();
  }

  /// A retry uses the same editor, immutable reviewed lines and creation key.
  /// If only image attachment failed, never create or update the bill again.
  Future<void> save(BatchReceipt e) async {
    if (_disposed ||
        saving ||
        !entries.contains(e) ||
        (e.stage != ScanStage.ready && e.stage != ScanStage.saveFailed)) return;
    final review = e.review;
    if (review == null || !review.canApply) return;
    final editor = e._editor ??= newEditor();
    if (editor.items.isEmpty) {
      if (!editor.applyOcrPayload(review.toApplyPayload())) return;
      if (editor.merchantName.length > 300) editor.merchantName = '';
      editor.title = editor.merchantName.isEmpty
          ? 'Hóa đơn ${entries.indexOf(e) + 1}'
          : editor.merchantName;
    }
    e.stage = ScanStage.saving;
    e.message = null;
    _emit();
    try {
      if (editor.uncertain != null) {
        await editor.checkStatus();
      } else if (editor.saved != null) {
        await editor.retryPendingImage();
      } else {
        await editor.submit(confirm: false, draftKey: e._key);
      }
      final saved = editor.saved;
      if (saved != null &&
          editor.attachedImagePath == e._original &&
          editor.uncertain == null) {
        e.draftId = saved.id;
        e.stage = ScanStage.saved;
        e._original = null;
      } else {
        e.message = editor.uncertain != null
            ? 'Chưa rõ kết quả lưu. Thử lại để kiểm tra cùng yêu cầu.'
            : editor.imageError ??
                editor.error ??
                'Chưa lưu được ảnh. Hãy thử lại.';
        e.stage = ScanStage.saveFailed;
      }
    } catch (_) {
      e.stage = ScanStage.saveFailed;
      e.message = 'Không thể lưu bản nháp. Vui lòng thử lại.';
    } finally {
      if (_disposed || e.stage == ScanStage.saved) _release(e);
      _emit();
    }
  }

  void _release(BatchReceipt e) {
    final original = e._original;
    e._original = null;
    if (original != null) unawaited(_drop(original));
    e.review?.dispose();
    e.review = null;
    e._editor?.dispose();
    e._editor = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    for (final e in entries) {
      if (e.stage != ScanStage.saving) _release(e);
    }
    super.dispose();
  }
}
