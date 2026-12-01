import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../../search_stats/domain/search_stats_repository.dart';
import '../../settlement/application/settlement_providers.dart';
import '../application/auth_controller.dart';

/// `/profile` dashboard (`UI-64` & `UI-76`):
/// - Search (`🔍` -> `/search`) & Settings (`⚙️` -> `/payment-profile` & Logout)
/// - Preserves `'Hồ sơ cá nhân'` title and direct `Key('profile-logout')` button
/// - `CHI TIÊU CỦA BẠN` card with 4-month `recent_months` bar chart (-> `/stats`)
/// - `↗ Cần trả` & `↙ Cần nhận` cards (-> `/debts`)
/// - `TRẠNG THÁI THANH TOÁN` 3 count tiles (-> `/bills`).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _performLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) {
      context.go('/login');
    }
  }

  void _openSettingsSheet(BuildContext context, WidgetRef ref, bool busy) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: ExmaColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('settings-payment-profile'),
                leading: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: ExmaColors.olive,
                ),
                title: const Text('Thông tin nhận tiền & Mã QR'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/payment-profile');
                },
              ),
              ListTile(
                key: const Key('settings-logout-item'),
                leading: const Icon(
                  Icons.logout_rounded,
                  color: ExmaColors.dangerInk,
                ),
                title: const Text('Đăng xuất tài khoản'),
                enabled: !busy,
                onTap: busy
                    ? null
                    : () async {
                        Navigator.pop(ctx);
                        await _performLogout(context, ref);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortMonthLabel(String ym) {
    if (ym.length >= 7) {
      final m = int.tryParse(ym.substring(5, 7));
      if (m != null) return 'T$m';
    }
    return ym;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(billSessionProvider);
    final authState = ref.watch(authControllerProvider);
    final selectedMonth = ref.watch(selectedStatsMonthProvider);

    final stats =
        ref.watch(monthlyStatsProvider(selectedMonth)).valueOrNull?.data;
    final debts = ref.watch(myPersonalDebtsProvider).valueOrNull?.data;
    final bills =
        ref.watch(billListProvider).valueOrNull?.data ?? const <BillSummaryDto>[];

    final confirmedBills =
        bills.where((b) => b.status == BillStatus.confirmed).toList();
    final paidCount = confirmedBills
        .where((b) =>
            b.paymentStatus == 'PAID' || b.paymentStatus == 'NOT_APPLICABLE')
        .length;
    final inProgressCount =
        confirmedBills.where((b) => b.paymentStatus == 'IN_PROGRESS').length;
    final unpaidCount =
        confirmedBills.where((b) => b.paymentStatus == 'UNPAID').length;

    final recentMonths = stats?.recentMonths ?? const <RecentMonthSpendDto>[];
    final maxBar = recentMonths.fold<int>(
      1,
      (prev, e) => e.totalSpentVnd > prev ? e.totalSpentVnd : prev,
    );

    return BillPage(
      title: 'Hồ sơ cá nhân',
      actions: [
        IconButton(
          key: const Key('profile-search-action'),
          tooltip: 'Tìm kiếm mặt hàng',
          onPressed: () => context.push('/search'),
          icon: const Icon(Icons.search_rounded),
        ),
        IconButton(
          key: const Key('profile-settings-action'),
          tooltip: 'Cài đặt',
          onPressed: () =>
              _openSettingsSheet(context, ref, authState.isLoading),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.person_outline,
                        color: ExmaColors.olive,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.displayName ?? 'Người dùng',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(session.email ?? session.scopeNamespace),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('profile-open-payment-info'),
                      onPressed: () => context.push('/payment-profile'),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: const Text('Thông tin nhận tiền'),
                    ),
                    FilledButton.icon(
                      key: const Key('profile-logout'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      onPressed: authState.isLoading
                          ? null
                          : () => _performLogout(context, ref),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Đăng xuất'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Card(
          key: const Key('profile-monthly-spend-card'),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.push('/stats'),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CHI TIÊU CỦA BẠN',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.olive,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatVnd(stats?.totalSpentVnd ?? 0),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Tháng ${selectedMonth.length >= 7 ? '${selectedMonth.substring(5, 7)}/${selectedMonth.substring(0, 4)}' : selectedMonth} · Theo phần bạn sử dụng',
                  ),
                  if (recentMonths.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Theo tháng',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final rm in recentMonths)
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Column(
                                children: [
                                  Text(
                                    rm.hasData
                                        ? formatVnd(rm.totalSpentVnd)
                                        : 'Chưa có',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: rm.month == selectedMonth
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: rm.hasData
                                          ? ExmaColors.mutedBg
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                      border: rm.hasData
                                          ? null
                                          : Border.all(
                                              color: ExmaColors.border,
                                            ),
                                    ),
                                    alignment: Alignment.bottomCenter,
                                    child: rm.hasData
                                        ? FractionallySizedBox(
                                            heightFactor: rm.totalSpentVnd == 0
                                                ? 0.08
                                                : (rm.totalSpentVnd / maxBar)
                                                    .clamp(0.14, 1.0),
                                            widthFactor: 1,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: rm.month == selectedMonth
                                                    ? ExmaColors.olive
                                                    : const Color(0xFF8C9E5E),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _shortMonthLabel(rm.month),
                                    style: TextStyle(
                                      fontWeight: rm.month == selectedMonth
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'CẦN TRẢ VÀ CẦN NHẬN',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w700,
            color: ExmaColors.olive,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Card(
                key: const Key('profile-to-pay-card'),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push('/debts'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: ExmaColors.pastel,
                              child: Icon(
                                Icons.north_east_rounded,
                                size: 18,
                                color: ExmaColors.olive,
                              ),
                            ),
                            Spacer(),
                            Icon(Icons.chevron_right_rounded, size: 18),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Cần trả',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          formatVnd(debts?.myToPayVnd ?? 0),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                key: const Key('profile-to-receive-card'),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push('/debts'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: ExmaColors.pastel,
                              child: Icon(
                                Icons.south_west_rounded,
                                size: 18,
                                color: ExmaColors.olive,
                              ),
                            ),
                            Spacer(),
                            Icon(Icons.chevron_right_rounded, size: 18),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Cần nhận',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          formatVnd(debts?.myToReceiveVnd ?? 0),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'TRẠNG THÁI THANH TOÁN',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w700,
            color: ExmaColors.olive,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final (label, count, statusKey) in [
              ('Đã thanh toán', paidCount, 'PAID'),
              ('Đang thanh toán', inProgressCount, 'IN_PROGRESS'),
              ('Chưa thanh toán', unpaidCount, 'UNPAID'),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Card(
                    key: Key('profile-payment-count-$statusKey'),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        ref.read(billFilterProvider.notifier).state =
                            BillFilter(paymentStatus: statusKey, limit: 100);
                        context.go('/bills');
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$count',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              label,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Card(
          color: ExmaColors.pastel,
          margin: const EdgeInsets.only(top: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: ListTile(
            key: const Key('profile-open-bills-by-status'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onTap: () => context.go('/bills'),
            leading: const Icon(
              Icons.receipt_long_outlined,
              color: ExmaColors.olive,
            ),
            title: const Text(
              'Xem hóa đơn theo trạng thái',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: ExmaColors.pastelInk,
              ),
            ),
            subtitle: const Text(
              'Mở kho hóa đơn đã chốt và lọc theo tiến độ thanh toán',
              style: TextStyle(color: ExmaColors.pastelInk),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        ),
      ],
    );
  }
}
