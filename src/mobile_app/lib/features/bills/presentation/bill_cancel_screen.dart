import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../groups/application/group_providers.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../../settlement/application/settlement_providers.dart';
import '../application/bill_cancel_controller.dart';
import '../application/bill_providers.dart';
import 'bill_widgets.dart';

/// Conditional bill cancellation screen with preview, blocked branches (2a/2b/2c),
/// and timeout reconciliation (UC-21, FR-046, FR-047).
class BillCancelScreen extends ConsumerStatefulWidget {
  final String billId;
  const BillCancelScreen({super.key, required this.billId});

  @override
  ConsumerState<BillCancelScreen> createState() => _BillCancelScreenState();
}

class _BillCancelScreenState extends ConsumerState<BillCancelScreen> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _returnToBillDetail() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/bills/${widget.billId}');
    }
  }

  Future<void> _submit(BillCancelController c) async {
    final ok = await c.submitCancel(_reasonController.text);
    if (!mounted) return;
    if (ok) {
      _afterCancelled();
    }
  }

  Future<void> _checkStatus(BillCancelController c) async {
    final ok = await c.checkStatus();
    if (!mounted) return;
    if (ok) {
      _afterCancelled();
    }
  }

  void _afterCancelled() {
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(groupBillsProvider);
    ref.invalidate(billDetailProvider(widget.billId));
    ref.invalidate(myPersonalDebtsProvider);
    ref.invalidate(debtsSummaryProvider);
    ref.invalidate(settlementAllBillsProvider);
    ref.invalidate(searchStatsVaultBillsProvider);
    ref.invalidate(monthlyStatsProvider);
    ref.invalidate(itemSearchResultsProvider);
    ref.invalidate(priceHistoryProvider);
    _returnToBillDetail();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(billCancelProvider(widget.billId));

    if (c.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (c.uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả hủy',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('cancel-check-status'),
                onPressed: c.busy ? null : () => _checkStatus(c),
                child: Text(
                  c.busy ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('cancel-dismiss-uncertain'),
                onPressed: c.busy ? null : c.dismissUncertain,
                child: const Text('Quay lại kiểm tra sau'),
              ),
            ],
          ),
          children: [
            billCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 48,
                    color: Color(0xFF4A582C),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Yêu cầu hủy có thể đã được ghi nhận. Hãy kiểm tra trạng thái trước khi thao tác lại.',
                  ),
                  if (c.error != null) ...[
                    const SizedBox(height: 8),
                    Text(c.error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (c.blocked != null) {
      final b = c.blocked!;
      return BillPage(
        title: 'Không thể hủy hóa đơn',
        fallbackRoute: '/bills/${widget.billId}',
        onRefresh: c.load,
        bottom: OutlinedButton(
          onPressed: _returnToBillDetail,
          child: const Text('Quay lại hóa đơn'),
        ),
        children: [
          billCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.block_outlined,
                  size: 44,
                  color: Color(0xFF8C2D19),
                ),
                const SizedBox(height: 12),
                Text(
                  b.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(b.description),
                if (b.blockingBatchId != null) ...[
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    key: const Key('open-blocking-batch'),
                    onPressed: () async {
                      await context.push('/settlements/${b.blockingBatchId}');
                      if (mounted) await c.load();
                    },
                    child: const Text('Mở đợt tất toán liên quan'),
                  ),
                ],
                if (b.blockingTransferId != null) ...[
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    key: const Key('open-blocking-transfer'),
                    onPressed: () async {
                      await context.push('/transfers/${b.blockingTransferId}');
                      if (mounted) await c.load();
                    },
                    child: const Text('Xem khoản chuyển cần đối chiếu'),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    final preview = c.preview;
    if (preview == null) {
      return BillPage(
        title: 'Hủy hóa đơn',
        fallbackRoute: '/bills/${widget.billId}',
        bottom: OutlinedButton(
          onPressed: _returnToBillDetail,
          child: const Text('Quay lại hóa đơn'),
        ),
        children: [
          billCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.error ?? 'Không thể tải xem trước hủy hóa đơn.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: c.load,
                  child: const Text('Tải lại'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !c.busy,
      child: BillPage(
        title: 'Hủy hóa đơn',
        fallbackRoute: '/bills/${widget.billId}',
        bottom: Row(
          children: [
            TextButton(
              onPressed: c.busy ? null : _returnToBillDetail,
              child: const Text('Giữ nguyên'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const Key('confirm-cancel-bill'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF8C2D19),
                ),
                onPressed: c.busy ? null : () => _submit(c),
                child: Text(
                  c.busy ? 'Đang hủy…' : 'Xác nhận hủy hóa đơn',
                ),
              ),
            ),
          ],
        ),
        children: [
          if (c.bill != null)
            billCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.bill!.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatDateVi(c.bill!.purchaseDate)} • Bản gốc được lưu lại để đối chiếu',
                  ),
                  amountRow('Tổng hóa đơn giữ nguyên', c.bill!.totalAmountVnd),
                ],
              ),
            ),
          const SizedBox(height: 12),
          billCard(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tác động khi hủy hóa đơn',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                amountRow(
                  'Giảm chi tiêu thống kê của bạn',
                  preview.ownerStatsReductionVnd,
                ),
                if (preview.voidedObligations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Không có khoản nợ nào bị ảnh hưởng.'),
                  )
                else
                  for (final o in preview.voidedObligations)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${o.displayName} (vô hiệu hóa)'),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${formatVnd(o.beforeVnd)} → ${formatVnd(o.afterVnd)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ExmaFieldCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('cancel-reason-field'),
                  controller: _reasonController,
                  enabled: !c.busy,
                  maxLines: 3,
                  maxLength: 500,
                  onChanged: (_) => c.clearError(),
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Lý do hủy hóa đơn (bắt buộc)',
                    hintText: 'Ví dụ: Hóa đơn nhập trùng',
                  ),
                ),
                if (c.error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    c.error!,
                    style: const TextStyle(color: ExmaColors.dangerInk),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
