import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/ocr_review_controller.dart';
import '../domain/ocr_contracts.dart';
import 'ocr_edit_line_screen.dart';
import 'ocr_image_preview_stub.dart'
    if (dart.library.io) 'ocr_image_preview_io.dart';

String _reviewReasonLabel(ReviewReason reason) => switch (reason) {
      ReviewReason.missingName => 'Thiếu tên món',
      ReviewReason.missingQuantity => 'Thiếu số lượng',
      ReviewReason.missingUnitPrice => 'Thiếu đơn giá',
      ReviewReason.nonIntegerLineTotal => 'Thành tiền chưa nguyên VND',
      ReviewReason.priceLowConfidence => 'Đơn giá mờ / độ tin cậy thấp',
      ReviewReason.totalMismatch => 'Chưa khớp tổng in trên hóa đơn',
    };

class OcrReviewScreen extends StatelessWidget {
  final OcrReviewController controller;
  final VoidCallback onCancel;
  final VoidCallback? onRescan;

  const OcrReviewScreen({
    super.key,
    required this.controller,
    required this.onCancel,
    this.onRescan,
  });

  Future<void> _editLine(BuildContext context, int index) async {
    final edited = await Navigator.push<BillItemInput>(
      context,
      MaterialPageRoute(
        builder: (_) => OcrEditLineScreen(item: controller.items[index]),
      ),
    );
    if (edited != null && context.mounted) {
      controller.update(index, edited);
    }
  }

  void _showReceiptImageDialog(BuildContext context, String imagePath) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: const Text('Ảnh hóa đơn gốc'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 520),
          child: buildOcrReceiptPreviewWidget(imagePath),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final c = controller;
          final discrepancy = c.discrepancyVnd;
          final hasImagePath =
              c.imagePath != null && c.imagePath!.trim().isNotEmpty;

          return BillPage(
            title: 'Kiểm tra hóa đơn',
            actions: [
              TextButton(onPressed: onCancel, child: const Text('Hủy OCR')),
            ],
            children: [
              Text(
                c.source.merchantGuess ?? 'Hóa đơn vừa quét',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (c.source.purchaseDateGuess != null)
                Text('Ngày hóa đơn: ${c.source.purchaseDateGuess}'),
              const Text(
                'Kiểm tra từng dòng trước khi đưa vào nháp. Hóa đơn chưa được chốt.',
              ),
              if (onRescan != null || hasImagePath) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onRescan != null)
                      OutlinedButton.icon(
                        key: const Key('ocr-rescan'),
                        onPressed: onRescan,
                        icon: const Icon(Icons.cameraswitch_outlined, size: 18),
                        label: const Text('Chụp / chọn ảnh khác'),
                      ),
                    if (hasImagePath)
                      OutlinedButton.icon(
                        key: const Key('ocr-preview-image'),
                        onPressed: () =>
                            _showReceiptImageDialog(context, c.imagePath!),
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: const Text('Xem ảnh hóa đơn gốc'),
                      ),
                  ],
                ),
              ],
              if (discrepancy != null && discrepancy != 0)
                Container(
                  key: const Key('ocr-discrepancy'),
                  margin: const EdgeInsets.symmetric(vertical: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECF2C4),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'Lệch ${formatVnd(discrepancy.abs())} — Tổng in ${formatVnd(c.source.printedTotalVnd!)} · Dòng đọc được ${formatVnd(c.computedTotalVnd)}',
                  ),
                ),
              if (discrepancy == 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Tổng dòng đã khớp tổng in',
                    style: TextStyle(
                      color: Color(0xFF4A582C),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              for (var n = 0; n < c.items.length; n++)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _editLine(context, n),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.items[n].name ?? 'Thiếu tên món',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Sửa dòng OCR ${n + 1}',
                                onPressed: () => _editLine(context, n),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Xóa dòng OCR ${n + 1}',
                                onPressed: () => c.remove(n),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                          if (c.items[n].needsReview ||
                              c.validatedItem(c.items[n]) == null) ...[
                            const Text(
                              'Cần kiểm tra',
                              style: TextStyle(
                                color: Color(0xFF9C3F22),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (c.items[n].reviewReasons.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  'Lý do: ${c.items[n].reviewReasons.map(_reviewReasonLabel).join(', ')}',
                                  style: const TextStyle(
                                    color: Color(0xFF9C3F22),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            if (c.items[n].rawLine.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 2,
                                  bottom: 4,
                                ),
                                child: Text(
                                  'Dòng gốc: ${c.items[n].rawLine.trim()}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                          ],
                          Text(
                            'Số lượng: ${c.items[n].quantity ?? '—'} ${c.items[n].unit} · Đơn giá: ${c.items[n].unitPriceVnd == null ? '—' : formatVnd(c.items[n].unitPriceVnd!)}',
                          ),
                          Text(
                            'Phân loại đề xuất: ${categoryLabel(ItemCategory.fromJson(c.items[n].suggestedCategoryCode))}',
                          ),
                          if (c.totalFor(c.items[n]) != null)
                            amountRow('Thành tiền', c.totalFor(c.items[n])!),
                        ],
                      ),
                    ),
                  ),
                ),
              amountRow('Tổng dòng đã đọc', c.computedTotalVnd),
              if (c.items.isEmpty)
                const Text(
                  'Không còn dòng hàng. Quay lại để chọn ảnh khác hoặc nhập tay.',
                ),
              if (!c.canApply)
                const Text(
                  'Sửa hoặc xóa các dòng Cần kiểm tra trước khi áp dụng.',
                ),
            ],
            bottom: FilledButton(
              key: const Key('ocr-apply'),
              onPressed: c.canApply && context.canPop()
                  ? () => context.pop<OcrApplyPayload>(c.toApplyPayload())
                  : null,
              child: const Text('Đưa vào nháp & gán người hưởng'),
            ),
          );
        },
      );
}
