import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/ocr_review_controller.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../domain/ocr_contracts.dart';
import 'ocr_edit_line_screen.dart';
import 'receipt_image_screen.dart';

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
  final CorrectionScope? memoryScope;
  final VoidCallback onCancel;
  final VoidCallback? onRetake;
  final VoidCallback? onApply;
  final VoidCallback? onSaveDraft;

  const OcrReviewScreen({
    super.key,
    required this.controller,
    this.memoryScope,
    required this.onCancel,
    this.onRetake,
    this.onApply,
    this.onSaveDraft,
  });

  Future<void> _editLine(BuildContext context, int index) async {
    final edited = await Navigator.push<BillItemInput>(
      context,
      MaterialPageRoute(
        builder: (_) => OcrEditLineScreen(
            item: controller.items[index], memoryScope: memoryScope),
      ),
    );
    if (edited != null && context.mounted) {
      controller.update(index, edited);
    }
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
              TextButton(
                  onPressed: onCancel,
                  child: Text(onSaveDraft == null ? 'Hủy OCR' : 'Hàng đợi')),
            ],
            children: [
              Text(
                c.source.merchantGuess ?? 'Hóa đơn vừa quét',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (c.source.purchaseDateGuess != null)
                Text('Ngày hóa đơn: ${c.source.purchaseDateGuess}'),
              if (c.ambiguousCurrency)
                const ExmaCalloutCard(
                  child: Text(
                    'Có ký hiệu chưa rõ loại tiền. Đối chiếu số tiền với bản gốc. Nếu là ngoại tệ, hãy hủy OCR và nhập tay.',
                  ),
                ),
              const Text(
                'Chỉ áp dụng nếu tiền trên hóa đơn là VND. Kiểm tra từng dòng trước khi đưa vào nháp. Hóa đơn chưa được chốt.',
              ),
              if (onRetake != null || hasImagePath) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (hasImagePath)
                      OutlinedButton.icon(
                        key: const Key('ocr-view-original'),
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) =>
                                ReceiptImageScreen(path: c.imagePath!),
                          ),
                        ),
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: const Text('Xem ảnh hóa đơn gốc'),
                      ),
                    if (onRetake != null)
                      OutlinedButton.icon(
                        key: const Key('ocr-retake'),
                        onPressed: onRetake,
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Thử chụp lại hoặc chọn ảnh khác'),
                      ),
                  ],
                ),
              ],
              if (discrepancy != null && discrepancy != 0)
                ExmaCalloutCard(
                  accentBar: true,
                  child: Text(
                    'Lệch ${formatVnd(discrepancy.abs())} — Tổng in ${formatVnd(c.source.printedTotalVnd!)} · Dòng đọc được ${formatVnd(c.computedTotalVnd)}',
                    key: const Key('ocr-discrepancy'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: ExmaColors.pastelInk,
                    ),
                  ),
                ),
              if (discrepancy == 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Tổng dòng đã khớp tổng in',
                    style: TextStyle(
                      color: ExmaColors.olive,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              for (var n = 0; n < c.items.length; n++)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _editLine(context, n),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const ExmaBadgeIcon(
                                Icons.receipt_long_outlined,
                                size: 38,
                              ),
                              const SizedBox(width: 10),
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
                            const SizedBox(height: 6),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: ExmaPillBadge(
                                'Cần kiểm tra',
                                backgroundColor: ExmaColors.dangerBg,
                                textColor: ExmaColors.dangerInk,
                              ),
                            ),
                            if (c.items[n].reviewReasons.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Lý do: ${c.items[n].reviewReasons.map(_reviewReasonLabel).join(', ')}',
                                  style: const TextStyle(
                                    color: ExmaColors.dangerInk,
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
                          const SizedBox(height: 4),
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
              if (c.checkedTotal == null)
                const Text(
                    'Tổng vượt giới hạn. Hãy kiểm tra lại số lượng và đơn giá.')
              else
                ExmaCalloutCard(
                  child: amountRow('Tổng dòng đã đọc', c.computedTotalVnd),
                ),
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
              onPressed: onSaveDraft != null
                  ? (c.canApply ? onSaveDraft : null)
                  : c.canApply && context.canPop()
                      ? () {
                          final payload = c.toApplyPayload();
                          onApply?.call();
                          context.pop<OcrApplyPayload>(payload);
                        }
                      : null,
              child: Text(onSaveDraft == null
                  ? 'Xác nhận tiền VND và đưa vào nháp'
                  : 'Xác nhận VND và lưu nháp cá nhân'),
            ),
          );
        },
      );
}
