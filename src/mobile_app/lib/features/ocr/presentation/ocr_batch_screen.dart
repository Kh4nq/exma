import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_editor_controller.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../../smart_ai/image/correcting_receipt_image_picker.dart';
import '../application/ocr_batch_controller.dart';
import '../application/ocr_providers.dart';
import '../data/receipt_image_picker.dart';
import 'ocr_review_screen.dart';

final pickBatchProvider =
    Provider<Future<List<String>> Function()>((ref) => () async {
          final files = await ImagePicker().pickMultiImage(
              limit: OcrBatchController.limit, requestFullMetadata: false);
          return files.map((file) => file.path).toList();
        });

class OcrBatchScreen extends ConsumerStatefulWidget {
  const OcrBatchScreen({super.key, required this.paths, required this.onClose});
  final List<String> paths;
  final VoidCallback onClose;
  @override
  ConsumerState<OcrBatchScreen> createState() => _BatchState();
}

class _BatchState extends ConsumerState<OcrBatchScreen> {
  late final OcrBatchController batch;
  late final SessionState session;
  BatchReceipt? selected;
  bool closing = false;

  @override
  void initState() {
    super.initState();
    session = ref.read(billSessionProvider);
    final repo = ref.read(billRepositoryProvider);
    final store = ref.read(localBillImageStoreProvider);
    final memory = ref.read(correctionMemoryProvider);
    final picker =
        CorrectingReceiptImagePicker(sourcePicker: DeviceReceiptImagePicker());
    batch = OcrBatchController(
        paths: widget.paths,
        engine: ref.read(ocrEngineProvider),
        parser: ref.read(receiptParserProvider),
        prepare: picker.prepareBatch,
        discard: picker.discardCopy,
        newEditor: () => BillEditorController(repo, session, [], [],
            imageStore: store, memory: memory));
    unawaited(batch.run());
  }

  @override
  void dispose() {
    batch.dispose();
    super.dispose();
  }

  Future<void> _save(BatchReceipt entry) async {
    if (batch.saving || closing) return;
    setState(() => selected = null);
    await batch.save(entry);
    if (!mounted || closing || entry.draftId == null) return;
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(searchStatsVaultBillsProvider);
  }

  Future<void> _back({bool done = false}) async {
    if (batch.saving || closing) return;
    if (selected != null) {
      setState(() => selected = null);
      return;
    }
    if (batch.entries.any(
        (e) => e.stage != ScanStage.saved && e.stage != ScanStage.skipped)) {
      closing = true;
      final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('Đóng hàng đợi?'),
                  content: const Text(
                      'Các nháp đã lưu vẫn còn. Kết quả chưa lưu sẽ bị bỏ. Nếu mất kết nối khi lưu, kiểm tra kho trước khi quét lại.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Ở lại')),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Đóng')),
                  ]));
      if (!mounted) return;
      closing = false;
      if (leave != true) return;
    }
    if (done && batch.entries.any((e) => e.stage == ScanStage.saved)) {
      closing = true;
      context.go('/bills');
    } else {
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: batch,
      builder: (context, _) {
        final entry = selected;
        return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _back();
            },
            child: entry != null
                ? OcrReviewScreen(
                    controller: entry.review!,
                    memoryScope: correctionScope(session, 'PERSONAL', null),
                    onCancel: _back,
                    onSaveDraft: () => _save(entry))
                : BillPage(
                    title: 'Quét nhiều hóa đơn',
                    showBackLabel: false,
                    children: [
                      Text(
                          'Đã xử lý ${batch.completed}/${batch.entries.length} ảnh · ${batch.entries.where((e) => e.stage == ScanStage.saved).length} nháp đã lưu'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                          value: batch.completed / batch.entries.length),
                      const SizedBox(height: 10),
                      const Text(
                          'Mỗi ảnh tạo một nháp cá nhân riêng khi bạn lưu. Mở nháp trong Kho hóa đơn để sửa, chia tiền và chốt.'),
                      if (batch.running)
                        TextButton.icon(
                            onPressed: batch.cancel,
                            icon: const Icon(Icons.stop_circle_outlined),
                            label: const Text('Hủy quét còn lại')),
                      for (final (index, e) in batch.entries.indexed)
                        _row(index, e),
                    ],
                    bottom: FilledButton(
                        onPressed:
                            batch.saving ? null : () => _back(done: true),
                        child: const Text('Xong'))));
      });

  Future<void> _retry(BatchReceipt e) async {
    if (e.stage == ScanStage.ready) {
      final replace = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const Text('Quét lại ảnh này?'),
                content:
                    const Text('Các sửa đổi chưa lưu của ảnh này sẽ bị bỏ.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Giữ lại')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Quét lại')),
                ],
              ));
      if (!mounted || replace != true) return;
    }
    await batch.retry(e);
  }

  Widget _row(int index, BatchReceipt e) {
    final label = switch (e.stage) {
      ScanStage.queued => 'Đang chờ',
      ScanStage.scanning => 'Đang quét…',
      ScanStage.ready => 'Chờ rà soát',
      ScanStage.failed => 'Không đọc được',
      ScanStage.cancelled => 'Đã hủy',
      ScanStage.skipped => 'Đã bỏ qua',
      ScanStage.saving => 'Đang lưu…',
      ScanStage.saved => 'Đã lưu nháp',
      ScanStage.saveFailed => 'Cần kiểm tra lưu nháp',
    };
    final merchant = e.review?.source.merchantGuess;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ảnh ${index + 1} · $label',
                  style: Theme.of(context).textTheme.titleMedium),
              if (merchant != null)
                Text(merchant, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (e.message != null) Text(e.message!),
              Wrap(spacing: 8, children: [
                if (e.stage == ScanStage.ready)
                  FilledButton.tonal(
                      onPressed: batch.saving
                          ? null
                          : () => setState(() => selected = e),
                      child: const Text('Rà soát')),
                if (e.stage == ScanStage.ready ||
                    e.stage == ScanStage.failed ||
                    e.stage == ScanStage.cancelled)
                  TextButton(
                      onPressed: batch.running ? null : () => _retry(e),
                      child: const Text('Thử lại')),
                if (e.stage == ScanStage.saveFailed)
                  TextButton(
                      onPressed: batch.saving ? null : () => _save(e),
                      child: const Text('Thử lưu lại')),
                if (const {
                  ScanStage.ready,
                  ScanStage.failed,
                  ScanStage.saveFailed,
                  ScanStage.cancelled,
                  ScanStage.queued
                }.contains(e.stage))
                  TextButton(
                      onPressed: () => batch.skip(e),
                      child: const Text('Bỏ qua')),
              ]),
            ])));
  }
}
