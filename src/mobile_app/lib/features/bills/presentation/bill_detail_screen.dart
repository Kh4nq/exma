import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

class BillDetailScreen extends ConsumerWidget {
  final String billId;
  const BillDetailScreen({super.key, required this.billId});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(billDetailProvider(billId)).when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (e, st) => BillPage(title: 'Chi tiết hóa đơn', children: [
                const Text('Không tải được hóa đơn'),
                TextButton(
                    onPressed: () => ref.invalidate(billDetailProvider(billId)),
                    child: const Text('Thử lại'))
              ]),
          data: (envelope) {
            final b = envelope.data;
            final names = {
              for (final p in b.participantSummaries) p.userId: p.displayName,
              for (final i in b.items)
                for (final a in i.allocations) a.beneficiaryId: a.displayName
            };
            final payer = names[b.payerId] ?? b.payerId;
            return BillPage(
                title: 'Chi tiết hóa đơn',
                bottom: OutlinedButton(
                    onPressed: () => context.go('/bills'),
                    child: const Text('Về kho hóa đơn')),
                children: [
                  if (envelope.isFromStaleCache)
                    const Text('Ngoại tuyến — dữ liệu lưu có thể đã cũ'),
                  billCard(Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(b.title,
                            style: Theme.of(context).textTheme.headlineSmall),
                        Text('${b.purchaseDate} • ${b.merchantName ?? ''}'),
                        amountRow('Tổng hóa đơn', b.totalAmountVnd),
                        Text(
                            'Người ứng: $payer • ${scopeLabel(b.scope.jsonValue)}'),
                        Text(statusLabel(b.status),
                            style: const TextStyle(
                                color: Color(0xFF4A582C),
                                fontWeight: FontWeight.bold))
                      ])),
                  if (b.status == BillStatus.draft &&
                      b.ownerId == ref.watch(billSessionProvider).userId &&
                      !envelope.isFromStaleCache)
                    FilledButton(
                        onPressed: () => context.push('/bills/${b.id}/edit'),
                        child: const Text('Sửa bản nháp')),
                  if (b.status == BillStatus.confirmed)
                    const ListTile(
                        leading: Icon(Icons.lock_outline),
                        title: Text('Đã khóa chỉnh sửa tài chính'),
                        subtitle: Text('Hóa đơn đã xác nhận được giữ nguyên.')),
                  for (final i in b.items)
                    billCard(Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(i.name,
                              style: Theme.of(context).textTheme.titleMedium),
                          Text(
                              '${i.quantity} ${i.unit} × ${formatVnd(i.unitPriceVnd)} • ${categoryLabel(i.categoryCode)}'),
                          amountRow('Thành tiền', i.lineTotalVnd),
                          for (final a in i.allocations)
                            amountRow(a.displayName, a.shareAmountVnd)
                        ])),
                  billCard(Column(children: [
                    const Text('Phần sử dụng'),
                    for (final p in b.participantSummaries)
                      amountRow(p.displayName, p.consumedVnd)
                  ])),
                  billCard(Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Nghĩa vụ phát sinh',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        if (b.obligations.isEmpty)
                          const Text('Không phát sinh nợ'),
                        for (final o in b.obligations)
                          amountRow(
                              '${names[o.debtorId] ?? o.debtorId} trả ${names[o.creditorId] ?? o.creditorId}',
                              o.remainingAmountVnd)
                      ])),
                ]);
          });
}
