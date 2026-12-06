import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/ocr_review_controller.dart';
import 'ocr_edit_line_screen.dart';
import 'receipt_image_screen.dart';

class OcrReviewScreen extends StatelessWidget {
  final OcrReviewController controller;
  final VoidCallback onCancel;
  final VoidCallback? onRetake;
  final VoidCallback? onApply;
  const OcrReviewScreen(
      {super.key,
      required this.controller,
      required this.onCancel,
      this.onRetake,
      this.onApply});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final discrepancy = c.discrepancyVnd;
        return BillPage(
            title: 'Kiểm tra hóa đơn',
            actions: [
              TextButton(onPressed: onCancel, child: const Text('Hủy OCR'))
            ],
            children: [
              Text(c.source.merchantGuess ?? 'Hóa đơn vừa quét',
                  style: Theme.of(context).textTheme.headlineSmall),
              if (c.source.purchaseDateGuess != null)
                Text('Ngày hóa đơn: ${c.source.purchaseDateGuess}'),
              const Text(
                  'Kiểm tra từng dòng trước khi đưa vào nháp. Hóa đơn chưa được chốt.'),
              if (c.imagePath != null)
                OutlinedButton.icon(
                  key: const Key('ocr-view-original'),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Xem ảnh hóa đơn gốc'),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                        builder: (_) => ReceiptImageScreen(path: c.imagePath!)),
                  ),
                ),
              if (onRetake != null)
                TextButton.icon(
                  key: const Key('ocr-retake'),
                  onPressed: onRetake,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Thử chụp lại hoặc chọn ảnh khác'),
                ),
              if (discrepancy != null && discrepancy != 0)
                Container(
                    key: const Key('ocr-discrepancy'),
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: const Color(0xFFECF2C4),
                        borderRadius: BorderRadius.circular(18)),
                    child: Text(
                        'Lệch ${formatVnd(discrepancy.abs())} — Tổng in ${formatVnd(c.source.printedTotalVnd!)} · Dòng đọc được ${formatVnd(c.computedTotalVnd)}')),
              if (discrepancy == 0)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Tổng dòng đã khớp tổng in',
                        style: TextStyle(
                            color: Color(0xFF4A582C),
                            fontWeight: FontWeight.bold))),
              for (var n = 0; n < c.items.length; n++)
                billCard(Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(c.items[n].name ?? 'Thiếu tên món',
                                style:
                                    Theme.of(context).textTheme.titleMedium)),
                        IconButton(
                            tooltip: 'Sửa dòng OCR ${n + 1}',
                            onPressed: () async {
                              final edited =
                                  await Navigator.push<BillItemInput>(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => OcrEditLineScreen(
                                              item: c.items[n])));
                              if (edited != null && context.mounted) {
                                c.update(n, edited);
                              }
                            },
                            icon: const Icon(Icons.edit_outlined)),
                        IconButton(
                            tooltip: 'Xóa dòng OCR ${n + 1}',
                            onPressed: () => c.remove(n),
                            icon: const Icon(Icons.delete_outline))
                      ]),
                      if (c.items[n].needsReview ||
                          c.validatedItem(c.items[n]) == null)
                        const Text('Cần kiểm tra',
                            style: TextStyle(
                                color: Color(0xFF9C3F22),
                                fontWeight: FontWeight.bold)),
                      Text(
                          'Số lượng: ${c.items[n].quantity ?? '—'} ${c.items[n].unit} · Đơn giá: ${c.items[n].unitPriceVnd == null ? '—' : formatVnd(c.items[n].unitPriceVnd!)}'),
                      Text(
                          'Phân loại đề xuất: ${categoryLabel(ItemCategory.fromJson(c.items[n].suggestedCategoryCode))}'),
                      if (c.totalFor(c.items[n]) != null)
                        amountRow('Thành tiền', c.totalFor(c.items[n])!),
                    ])),
              amountRow('Tổng dòng đã đọc', c.computedTotalVnd),
              if (c.items.isEmpty)
                const Text(
                    'Không còn dòng hàng. Quay lại để chọn ảnh khác hoặc nhập tay.'),
              if (!c.canApply)
                const Text(
                    'Sửa hoặc xóa các dòng Cần kiểm tra trước khi áp dụng.'),
            ],
            bottom: FilledButton(
                key: const Key('ocr-apply'),
                onPressed: c.canApply && context.canPop()
                    ? () {
                        final payload = c.toApplyPayload();
                        onApply?.call();
                        context.pop<OcrApplyPayload>(payload);
                      }
                    : null,
                child: const Text('Đưa vào nháp & gán người hưởng')));
      });
}
