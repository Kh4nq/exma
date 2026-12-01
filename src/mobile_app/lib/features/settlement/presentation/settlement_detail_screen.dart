import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';

/// `/settlements/:id` screen (`UI-25`, `UI-49`–`UI-51`): tracks `m/n` transfer
/// progress and shows completion state (`COMPLETED` / `COMPLETED_BY_NETTING`).
class SettlementDetailScreen extends ConsumerWidget {
  final String batchId;
  const SettlementDetailScreen({super.key, required this.batchId});

  String _transferStatusLabel(String status) => switch (status) {
        'UNREPORTED' => 'Chờ báo chuyển',
        'PENDING_CONFIRMATION' => 'Chờ người nhận xác nhận',
        'DISPUTED' => 'Cần đối chiếu lại',
        'CONFIRMED' => 'Đã nhận đủ',
        _ => status,
      };

  void _backToDebts(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/debts');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batchAsync = ref.watch(settlementBatchProvider(batchId));

    return batchAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => const BillPage(
        title: 'Chi tiết đợt thanh toán',
        children: [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: 'Chi tiết đợt thanh toán',
        bottom: ExmaSecondaryPillButton(
          onPressed: () => _backToDebts(context),
          child: const Text('Về tổng hợp công nợ'),
        ),
        children: [
          Text(
            e is ApiError
                ? e.message
                : 'Không tải được đợt thanh toán hoặc bạn không có quyền xem.',
            style: const TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(settlementBatchProvider(batchId)),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final batch = env.data;

        return BillPage(
          title: batch.scope == 'GROUP'
              ? 'Thanh toán nhóm'
              : 'Thanh toán trực tiếp',
          actions: [
            IconButton(
              key: const Key('batch-detail-go-bills-action'),
              tooltip: 'Kho hóa đơn',
              onPressed: () => context.go('/bills'),
              icon: const Icon(Icons.receipt_long_outlined),
            ),
          ],
          bottom: batch.isCompleted
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('batch-completed-go-profile'),
                      onPressed: () => context.go('/profile'),
                      child: const Text('Về cá nhân'),
                    ),
                    const SizedBox(height: 8),
                    ExmaSecondaryPillButton(
                      key: const Key('batch-go-debts'),
                      onPressed: () => _backToDebts(context),
                      child: const Text('Về tổng hợp công nợ'),
                    ),
                  ],
                )
              : ExmaSecondaryPillButton(
                  key: const Key('batch-go-debts'),
                  onPressed: () => _backToDebts(context),
                  child: const Text('Về tổng hợp công nợ'),
                ),
          children: [
            OfflineBanner(
              isOffline: env.isFromStaleCache,
              message: 'Đang ngoại tuyến — hiển thị đợt thanh toán đã lưu',
            ),
            Text(
              batch.status == 'COMPLETED_BY_NETTING'
                  ? 'Triệt tiêu bù trừ hoàn toàn (0/0 khoản chuyển)'
                  : 'Tiến độ: Đã trả ${batch.confirmedTransferCount}/${batch.totalTransferCount} khoản',
              key: const Key('batch-progress-text'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            if (batch.isCompleted)
              Container(
                key: const Key('batch-completed-banner'),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: ExmaColors.pastel,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      batch.status == 'COMPLETED_BY_NETTING'
                          ? 'Đã tất toán bằng bù trừ nợ chéo'
                          : 'Đã trả xong toàn bộ đợt thanh toán',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Các nghĩa vụ nguồn trong đợt đã được quyết toán về 0 đ.',
                      style: TextStyle(color: ExmaColors.pastelInk),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            for (final tr in batch.transfers)
              Card(
                key: Key('batch-transfer-${tr.id}'),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  onTap: () => context.push('/transfers/${tr.id}'),
                  leading: CircleAvatar(
                    backgroundColor: ExmaColors.pastel,
                    child: Icon(
                      tr.status == 'CONFIRMED'
                          ? Icons.check_circle_outline_rounded
                          : Icons.payments_outlined,
                      color: ExmaColors.olive,
                    ),
                  ),
                  title: Text(
                    'Khoản ${tr.fromDisplayName} trả ${tr.toDisplayName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(_transferStatusLabel(tr.status)),
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 132),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${formatVnd(tr.amountVnd)} ›',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: tr.status == 'DISPUTED'
                              ? ExmaColors.dangerInk
                              : ExmaColors.olive,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
