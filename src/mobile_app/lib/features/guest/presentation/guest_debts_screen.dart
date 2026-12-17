import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../home/domain/counterparty_debt.dart';
import '../application/guest_ledger_providers.dart';

/// Offline Guest `/debts` overview screen (`DP14`): aggregates `Cần nhận` / `Cần trả`
/// and per-counterparty balances from local `DIRECT` `CONFIRMED` guest bills.
class GuestDebtsScreen extends ConsumerWidget {
  const GuestDebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(guestDebtsOverviewProvider);

    return BillPage(
      title: 'Sổ nợ ngoại tuyến',
      subtitle: 'Tổng hợp từ hóa đơn chia trực tiếp đã chốt trên thiết bị',
      fallbackRoute: '/guest-home',
      onRefresh: () async {
        ref.invalidate(guestDebtsOverviewProvider);
        try {
          await ref.read(guestDebtsOverviewProvider.future);
        } catch (_) {}
      },
      bottom: FilledButton.icon(
        key: const Key('guest-debts-new-direct'),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
        ),
        onPressed: () => context.push('/bills/new?scope=DIRECT'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm hóa đơn chia trực tiếp'),
      ),
      children: overviewAsync.when(
        skipLoadingOnRefresh: false,
        loading: () => const [
          Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
        error: (_, __) => [
          const Text(
            'Không đọc được sổ nợ ngoại tuyến trên thiết bị.',
            style: TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
            ),
            onPressed: () => ref.invalidate(guestDebtsOverviewProvider),
            child: const Text('Thử lại'),
          ),
        ],
        data: (overview) => [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Card(
                    key: const Key('guest-debts-to-receive-card'),
                    color: ExmaColors.mintReceiveBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(
                        color: ExmaColors.mintReceiveBorder,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tổng cần nhận',
                            style: TextStyle(
                              color: ExmaColors.olive,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatVnd(overview.myToReceiveVnd),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                fontFeatures: exmaTabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    key: const Key('guest-debts-to-pay-card'),
                    color: ExmaColors.warmPayBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(
                        color: ExmaColors.warmPayBorder,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tổng cần trả',
                            style: TextStyle(
                              color: ExmaColors.dangerInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatVnd(overview.myToPayVnd),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                fontFeatures: exmaTabularFigures,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const ExmaSectionLabel('THEO NGƯỜI QUEN'),
          if (overview.counterparties.isEmpty)
            ExmaCalloutCard(
              key: const Key('guest-debts-empty'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Chưa có công nợ ngoại tuyến',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: ExmaColors.pastelInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tạo và chốt hóa đơn chia trực tiếp để theo dõi công nợ 1-1 trên thiết bị.',
                    style: TextStyle(color: ExmaColors.mutedInk),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('guest-debts-create-direct'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => context.push('/bills/new?scope=DIRECT'),
                    child: const Text('Tạo hóa đơn chia trực tiếp'),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ExmaColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < overview.counterparties.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: ExmaColors.divider,
                        indent: 14,
                        endIndent: 14,
                      ),
                    _GuestCounterpartyTile(
                      counterparty: overview.counterparties[i],
                      onTap: () {
                        final cp = overview.counterparties[i];
                        final cleanName = cp.displayName.trim();
                        context.push(
                          Uri(
                            path: '/debts/pair/${cp.userId}',
                            queryParameters: cleanName.isNotEmpty
                                ? {'name': cleanName}
                                : null,
                          ).toString(),
                        );
                      },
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

class _GuestCounterpartyTile extends StatelessWidget {
  final CounterpartyDebtDto counterparty;
  final VoidCallback onTap;

  const _GuestCounterpartyTile({
    required this.counterparty,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final balance = counterparty.netBalanceVnd;
    final statusText = balance > 0
        ? 'Họ nợ bạn'
        : balance < 0
            ? 'Bạn nợ họ'
            : 'Đã cân bằng';
    final countText = counterparty.openBillCount > 0
        ? '${counterparty.openBillCount} hóa đơn mở'
        : '${counterparty.sharedBillCount} hóa đơn chung';
    final amountText = balance > 0
        ? '+${formatVnd(balance)}'
        : balance < 0
            ? '-${formatVnd(-balance)}'
            : '0 đ';
    final amountColor = balance > 0
        ? ExmaColors.olive
        : balance < 0
            ? ExmaColors.dangerInk
            : ExmaColors.mutedInk;

    return InkWell(
      key: Key('guest-debt-peer-${counterparty.userId}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              ExmaAvatar(counterparty.displayName, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      counterparty.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    Text(
                      '$statusText · $countText',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ExmaColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 118),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: amountColor,
                      fontFeatures: exmaTabularFigures,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: ExmaColors.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
