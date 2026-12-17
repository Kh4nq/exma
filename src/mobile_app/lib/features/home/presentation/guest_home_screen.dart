import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_state.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_models.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../guest/application/guest_ledger_providers.dart';
import '../../guest/domain/guest_debt_models.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../domain/counterparty_debt.dart';

/// Offline Guest home screen matching `DP14` (`UI-57` & `UI-58`):
/// surfaces monthly spend, offline `DIRECT` debt summary & counterparties,
/// separate vault/scan shortcuts, search button, and `/bills/quick?scope=DIRECT`.
class GuestHomeScreen extends ConsumerWidget {
  const GuestHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(billSessionProvider);
    final vaultBills =
        ref.watch(unfilteredBillListProvider).valueOrNull?.data ??
            const <BillSummaryDto>[];
    final confirmedBills =
        vaultBills.where((b) => b.status == BillStatus.confirmed).toList();
    final selectedMonth = ref.watch(selectedStatsMonthProvider);
    final monthlyStats = session.mode == AppMode.unauthenticated
        ? null
        : ref.watch(monthlyStatsProvider(selectedMonth)).valueOrNull?.data;
    final debtsOverview = session.isGuest
        ? (ref.watch(guestDebtsOverviewProvider).valueOrNull ??
            const GuestDebtsOverview())
        : const GuestDebtsOverview();
    final totalSpentVnd = monthlyStats?.totalSpentVnd ?? 0;
    final formattedMonth = selectedMonth.length >= 7
        ? '${selectedMonth.substring(5, 7)}/${selectedMonth.substring(0, 4)}'
        : selectedMonth;

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          const ExmaWaveBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Tooltip(
                                message: 'Đăng nhập',
                                child: InkWell(
                                  key: const Key('guest-home-back'),
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () async {
                                    ref.invalidate(billFilterProvider);
                                    await ref
                                        .read(sessionProvider.notifier)
                                        .logout();
                                    if (context.mounted) {
                                      context.go('/login');
                                    }
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 10),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: ExmaColors.pastel,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: ExmaColors.calloutBorder,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.login_rounded,
                                              size: 19,
                                              color: ExmaColors.olive,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'Đăng nhập',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: ExmaColors.olive,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Tooltip(
                                message: 'Tìm kiếm',
                                child: Material(
                                  color: Colors.white,
                                  shape: const CircleBorder(
                                    side: BorderSide(color: ExmaColors.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    key: const Key('guest-home-search'),
                                    customBorder: const CircleBorder(),
                                    onTap: () => context.push('/search'),
                                    child: const SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: Center(
                                        child: Icon(
                                          Icons.search_rounded,
                                          size: 22,
                                          color: ExmaColors.pastelInk,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Trang chủ của bạn',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: ExmaColors.pastelInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Chế độ Khách (Offline) · Dữ liệu lưu trên thiết bị',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: ExmaColors.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(unfilteredBillListProvider);
                          ref.invalidate(monthlyStatsProvider(selectedMonth));
                          ref.invalidate(guestDebtsOverviewProvider);
                          try {
                            await Future.wait([
                              ref.read(unfilteredBillListProvider.future),
                              ref.read(guestDebtsOverviewProvider.future),
                            ]);
                          } catch (_) {}
                        },
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                          children: [
                            // Hero pastel monthly spend card matching UI-57
                            Material(
                              color: ExmaColors.pastel,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                                side: const BorderSide(
                                  color: ExmaColors.calloutBorder,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                key: const Key('guest-home-stats'),
                                onTap: () => context.push('/stats'),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'CHI TIÊU THÁNG',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.6,
                                                color: ExmaColors.olive,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              formatVnd(totalSpentVnd),
                                              style: const TextStyle(
                                                fontSize: 26,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.4,
                                                color: ExmaColors.pastelInk,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              confirmedBills.isEmpty
                                                  ? 'Tháng $formattedMonth · Chưa có hóa đơn đã xác nhận · Chạm xem thống kê'
                                                  : 'Tháng $formattedMonth · ${confirmedBills.length} hóa đơn đã xác nhận · Chạm xem thống kê',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: ExmaColors.oliveSoft,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const ExmaGhostMascot(
                                        key: Key('guest-home-mascot'),
                                        size: 54,
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: ExmaColors.olive,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _GuestDebtSummaryCard(
                              toReceiveVnd: debtsOverview.myToReceiveVnd,
                              toPayVnd: debtsOverview.myToPayVnd,
                              onTap: () => context.push('/debts'),
                            ),
                            const SizedBox(height: 10),
                            _GuestActionCard(
                              cardKey: const Key('guest-home-bills'),
                              icon: Icons.receipt_long_outlined,
                              title: 'Kho hóa đơn',
                              subtitle:
                                  'Xem toàn bộ hóa đơn & bản nháp trên thiết bị',
                              onTap: () => context.push('/bills'),
                            ),
                            const SizedBox(height: 10),
                            _GuestActionCard(
                              cardKey: const Key('guest-home-scan-bill'),
                              icon: Icons.document_scanner_outlined,
                              title: 'Nhập / Quét hóa đơn',
                              subtitle: 'Tạo hóa đơn mới hoặc quét ảnh hóa đơn',
                              onTap: () => context.push('/bills/new'),
                            ),
                            const SizedBox(height: 10),
                            _GuestActionCard(
                              cardKey: const Key('guest-home-groups'),
                              icon: Icons.lock_outline_rounded,
                              badgeBg: ExmaColors.mutedBg,
                              badgeIconColor: ExmaColors.mutedInk,
                              title: 'Nhóm · Đăng nhập để dùng nhóm',
                              subtitle:
                                  'Tạo nhóm, khai phần và đồng bộ nhiều thiết bị',
                              onTap: () => context.push('/guest-require-login'),
                            ),
                            if (debtsOverview.counterparties.isNotEmpty) ...[
                              const ExmaSectionLabel(
                                'NGƯỜI QUEN (NGOẠI TUYẾN)',
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: ExmaColors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    for (var i = 0;
                                        i < debtsOverview.counterparties.length;
                                        i++) ...[
                                      if (i > 0)
                                        const Divider(
                                          height: 1,
                                          thickness: 1,
                                          color: ExmaColors.divider,
                                          indent: 14,
                                          endIndent: 14,
                                        ),
                                      _GuestHomeCounterpartyRow(
                                        counterparty:
                                            debtsOverview.counterparties[i],
                                        onTap: () {
                                          final cp =
                                              debtsOverview.counterparties[i];
                                          final name = cp.displayName.trim();
                                          context.push(
                                            Uri(
                                              path: '/debts/pair/${cp.userId}',
                                              queryParameters: name.isNotEmpty
                                                  ? {'name': name}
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
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: FilledButton.icon(
                        key: const Key('guest-home-new-bill'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () =>
                            context.push('/bills/quick?scope=DIRECT'),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Chia hóa đơn trực tiếp'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestDebtSummaryCard extends StatelessWidget {
  final int toReceiveVnd;
  final int toPayVnd;
  final VoidCallback onTap;

  const _GuestDebtSummaryCard({
    required this.toReceiveVnd,
    required this.toPayVnd,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSettled = toReceiveVnd == 0 && toPayVnd == 0;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ExmaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('guest-home-debts'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                const ExmaBadgeIcon(Icons.account_balance_wallet_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sổ nợ ngoại tuyến',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: ExmaColors.pastelInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (isSettled)
                        const Text(
                          'Đã cân bằng · 0 đ · Chạm xem sổ nợ',
                          style: TextStyle(
                            fontSize: 13,
                            color: ExmaColors.mutedInk,
                            fontFeatures: exmaTabularFigures,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          children: [
                            if (toReceiveVnd > 0)
                              Text(
                                'Nhận ${formatVnd(toReceiveVnd)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ExmaColors.olive,
                                  fontFeatures: exmaTabularFigures,
                                ),
                              ),
                            if (toPayVnd > 0)
                              Text(
                                'Trả ${formatVnd(toPayVnd)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ExmaColors.dangerInk,
                                  fontFeatures: exmaTabularFigures,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: ExmaColors.olive,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestActionCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final Color? badgeBg;
  final Color? badgeIconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GuestActionCard({
    required this.cardKey,
    required this.icon,
    this.badgeBg,
    this.badgeIconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ExmaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                ExmaBadgeIcon(
                  icon,
                  backgroundColor: badgeBg,
                  iconColor: badgeIconColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: ExmaColors.pastelInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: ExmaColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: ExmaColors.mutedInk,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestHomeCounterpartyRow extends StatelessWidget {
  final CounterpartyDebtDto counterparty;
  final VoidCallback onTap;

  const _GuestHomeCounterpartyRow({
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
      key: Key('guest-home-peer-${counterparty.userId}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              ExmaAvatar(counterparty.displayName, size: 36),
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
                      '$statusText · ${counterparty.sharedBillCount} hóa đơn chung',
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
