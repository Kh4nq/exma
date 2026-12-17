import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/guest_ledger_providers.dart';
import '../domain/guest_debt_models.dart';

/// Offline Guest 1-1 debt detail screen `/debts/pair/:userId` (`DP14`):
/// shows net balance with a local counterparty, contributing `DIRECT` bills,
/// and per-bill or full local settlement toggles.
class GuestPairDebtScreen extends ConsumerStatefulWidget {
  final String counterpartyId;
  final String? counterpartyName;

  const GuestPairDebtScreen({
    super.key,
    required this.counterpartyId,
    this.counterpartyName,
  });

  @override
  ConsumerState<GuestPairDebtScreen> createState() =>
      _GuestPairDebtScreenState();
}

class _GuestPairDebtScreenState extends ConsumerState<GuestPairDebtScreen> {
  bool _busy = false;

  Future<void> _runMutation(
    Future<void> Function() action, {
    String? snackMessage,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      ref.read(guestLedgerRevisionProvider.notifier).state++;
      if (mounted && snackMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(snackMessage)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không cập nhật được trạng thái tất toán cục bộ.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _resolveDisplayName(GuestDebtsOverview? overview) {
    final paramName = widget.counterpartyName?.trim();
    if (paramName != null && paramName.isNotEmpty) return paramName;
    if (overview != null) {
      for (final cp in overview.counterparties) {
        if (cp.userId == widget.counterpartyId &&
            cp.displayName.trim().isNotEmpty) {
          return cp.displayName.trim();
        }
      }
      for (final entry in overview.entries) {
        if (entry.counterpartyId == widget.counterpartyId &&
            entry.counterpartyName.trim().isNotEmpty) {
          return entry.counterpartyName.trim();
        }
      }
    }
    return widget.counterpartyId;
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(guestDebtsOverviewProvider);
    final overview = overviewAsync.valueOrNull;
    final displayName = _resolveDisplayName(overview);
    final entries = overview?.entries
            .where((e) => e.counterpartyId == widget.counterpartyId)
            .toList() ??
        const <GuestDebtBillEntry>[];

    final netBalance = entries.fold<int>(
      0,
      (sum, entry) => sum + entry.remainingSignedVnd,
    );
    final openCount = entries.where((e) => !e.isSettled).length;
    final amountText = netBalance > 0
        ? '+${formatVnd(netBalance)}'
        : netBalance < 0
            ? '-${formatVnd(-netBalance)}'
            : '0 đ';
    final statusText = netBalance > 0
        ? '$displayName đang nợ bạn'
        : netBalance < 0
            ? 'Bạn đang nợ $displayName'
            : 'Đã cân bằng với $displayName';
    final balanceColor = netBalance > 0
        ? ExmaColors.olive
        : netBalance < 0
            ? ExmaColors.dangerInk
            : ExmaColors.mutedInk;

    final newDirectUri = Uri(
      path: '/bills/new',
      queryParameters: {
        'scope': 'DIRECT',
        'participantId': widget.counterpartyId,
        if (displayName.trim().isNotEmpty) 'participantName': displayName.trim(),
      },
    ).toString();

    return BillPage(
      title: displayName,
      subtitle: 'Sổ nợ 1-1 ngoại tuyến trên thiết bị',
      fallbackRoute: '/debts',
      onRefresh: () async {
        ref.invalidate(guestDebtsOverviewProvider);
        try {
          await ref.read(guestDebtsOverviewProvider.future);
        } catch (_) {}
      },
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
            'Không tải được chi tiết công nợ ngoại tuyến.',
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
        data: (_) => [
          Card(
            key: const Key('guest-pair-summary-card'),
            color: netBalance < 0
                ? ExmaColors.warmPayBg
                : ExmaColors.mintReceiveBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: netBalance < 0
                    ? ExmaColors.warmPayBorder
                    : ExmaColors.mintReceiveBorder,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.pastelInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amountText,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: balanceColor,
                        fontFeatures: exmaTabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$openCount khoản đang mở · ${entries.length} hóa đơn chung',
                    style: const TextStyle(
                      fontSize: 13,
                      color: ExmaColors.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (openCount > 0) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('guest-pair-settle-all'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _busy
                  ? null
                  : () => _runMutation(
                        () => ref
                            .read(guestSettlementRepositoryProvider)
                            .markCounterpartySettled(
                              counterpartyId: widget.counterpartyId,
                            ),
                        snackMessage:
                            'Đã đánh dấu tất toán cục bộ với $displayName',
                      ),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Đánh dấu đã tất toán tất cả'),
            ),
          ],
          const ExmaSectionLabel('CÁC HÓA ĐƠN CHIA TRỰC TIẾP'),
          if (entries.isEmpty)
            ExmaCalloutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Chưa có hóa đơn chia trực tiếp đã chốt với $displayName.',
                    style: const TextStyle(color: ExmaColors.mutedInk),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => context.push(newDirectUri),
                    child: const Text('Tạo hóa đơn chia trực tiếp'),
                  ),
                ],
              ),
            )
          else
            for (final entry in entries)
              Card(
                key: Key('guest-pair-bill-${entry.billId}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context.push('/bills/${entry.billId}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.billTitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: ExmaColors.pastelInk,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      formatDateVi(entry.purchaseDate),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: ExmaColors.mutedInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  ExmaPillBadge(
                                    entry.isSettled ? 'Đã tất toán' : 'Đang mở',
                                    backgroundColor: entry.isSettled
                                        ? ExmaColors.mutedBg
                                        : ExmaColors.pastel,
                                    textColor: entry.isSettled
                                        ? ExmaColors.mutedInk
                                        : ExmaColors.olive,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    entry.grossSignedVnd > 0
                                        ? '+${formatVnd(entry.grossSignedVnd)}'
                                        : '-${formatVnd(-entry.grossSignedVnd)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: entry.isSettled
                                          ? ExmaColors.mutedInk
                                          : (entry.grossSignedVnd > 0
                                              ? ExmaColors.olive
                                              : ExmaColors.dangerInk),
                                      fontFeatures: exmaTabularFigures,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!entry.isSettled)
                        OutlinedButton(
                          key: Key('guest-settle-bill-${entry.billId}'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: _busy
                              ? null
                              : () => _runMutation(
                                    () => ref
                                        .read(guestSettlementRepositoryProvider)
                                        .markBillSettled(
                                          billId: entry.billId,
                                          counterpartyId: widget.counterpartyId,
                                        ),
                                  ),
                          child: const Text('Đánh dấu đã trả'),
                        )
                      else
                        TextButton(
                          key: Key('guest-unsettle-bill-${entry.billId}'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: _busy
                              ? null
                              : () => _runMutation(
                                    () => ref
                                        .read(guestSettlementRepositoryProvider)
                                        .unmarkBillSettled(
                                          billId: entry.billId,
                                          counterpartyId: widget.counterpartyId,
                                        ),
                                  ),
                          child: const Text('Hoàn tác tất toán'),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
