import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/bill_fixtures.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../../search_stats/domain/search_stats_repository.dart';
import '../../settlement/application/settlement_providers.dart';
import '../application/auth_controller.dart';

/// `/profile` dashboard (`UI-64` & `UI-76`):
/// - Search (`🔍` -> `/search`) & Settings (`⚙️` -> `/payment-profile` & Logout)
/// - Payment profile & QR button `>= 48dp` inside profile card; logout in `⚙️` and at bottom
/// - `CHI TIÊU CỦA BẠN` card with 4-month `recent_months` bar chart (-> `/stats`)
/// - `↗ Cần trả` & `↙ Cần nhận` cards (-> `/debts`)
/// - `TRẠNG THÁI THANH TOÁN` 3 count tiles (-> `/bills`, isolated from active vault filters).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _performLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) {
      context.go('/login');
    }
  }

  void _openSettingsSheet(BuildContext context, WidgetRef ref, bool busy) {
    final isDemo = ref.read(demoModeProvider);
    final currentUserId = ref.read(billSessionProvider).userId;
    const demoUsers = [
      (
        key: 'an',
        id: BillFixtures.an,
        name: 'An',
        email: 'an@example.com',
      ),
      (
        key: 'binh',
        id: BillFixtures.binh,
        name: 'Bình',
        email: 'binh@example.com',
      ),
      (
        key: 'chi',
        id: BillFixtures.chi,
        name: 'Chi',
        email: 'chi@example.com',
      ),
      (
        key: 'mai',
        id: '01930000-0000-7000-8000-000000000004',
        name: 'Mai',
        email: 'mai@example.com',
      ),
    ];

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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDemo) ...[
                Text(
                  'Chuyển nhanh góc nhìn thành viên',
                  style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                        color: ExmaColors.olive,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final u in demoUsers)
                      ChoiceChip(
                        key: Key('demo-switch-${u.key}'),
                        label: Text(u.name),
                        selected: currentUserId == u.id,
                        onSelected: busy
                            ? null
                            : (_) async {
                                Navigator.pop(ctx);
                                await ref
                                    .read(authControllerProvider.notifier)
                                    .switchDemoUser(
                                      userId: u.id,
                                      displayName: u.name,
                                      email: u.email,
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Đang xem dưới góc nhìn của ${u.name}',
                                      ),
                                    ),
                                  );
                                }
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: ExmaColors.divider),
                const SizedBox(height: 8),
              ],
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
    final bills = ref.watch(settlementAllBillsProvider).valueOrNull?.data ??
        const <BillSummaryDto>[];

    final confirmedBills =
        bills.where((b) => b.status == BillStatus.confirmed).toList();
    final paidCount = confirmedBills
        .where(
          (b) =>
              b.paymentStatus == BillPaymentStatus.paid ||
              b.paymentStatus == BillPaymentStatus.notApplicable,
        )
        .length;
    final inProgressCount = confirmedBills
        .where((b) => b.paymentStatus == BillPaymentStatus.inProgress)
        .length;
    final unpaidCount = confirmedBills
        .where((b) => b.paymentStatus == BillPaymentStatus.unpaid)
        .length;

    final recentMonths = stats?.recentMonths ?? const <RecentMonthSpendDto>[];
    final maxBar = recentMonths.fold<int>(
      1,
      (prev, e) => e.totalSpentVnd > prev ? e.totalSpentVnd : prev,
    );

    final hasEmail = session.email != null && session.email!.trim().isNotEmpty;

    return BillPage(
      title: 'Hồ sơ cá nhân',
      waveVariant: ExmaWaveVariant.bottomRings,
      onRefresh: () async {
        ref.invalidate(settlementAllBillsProvider);
        ref.invalidate(myPersonalDebtsProvider);
        ref.invalidate(monthlyStatsProvider(selectedMonth));
        ref.invalidate(searchStatsVaultBillsProvider);
        try {
          await Future.wait([
            ref.read(settlementAllBillsProvider.future),
            ref.read(monthlyStatsProvider(selectedMonth).future),
          ]);
        } catch (_) {}
      },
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
          margin: const EdgeInsets.only(bottom: 6),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ExmaAvatar(session.displayName ?? 'Người dùng', size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.displayName ?? 'Người dùng',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (hasEmail)
                            Text(
                              session.email!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ExmaColors.mutedInk,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('profile-open-payment-info'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: ExmaColors.pastel,
                    foregroundColor: ExmaColors.pastelInk,
                    side: const BorderSide(color: ExmaColors.calloutBorder),
                  ),
                  onPressed: () => context.push('/payment-profile'),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 19),
                  label: const Text('Thông tin nhận tiền & QR'),
                ),
              ],
            ),
          ),
        ),
        Card(
          key: const Key('profile-monthly-spend-card'),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push('/stats'),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'CHI TIÊU CỦA BẠN',
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 0.55,
                            fontWeight: FontWeight.w800,
                            color: ExmaColors.olive,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: ExmaColors.olive,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatVnd(stats?.totalSpentVnd ?? 0),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        fontFeatures: exmaTabularFigures,
                      ),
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
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      rm.hasData
                                          ? formatVnd(rm.totalSpentVnd)
                                          : 'Chưa có',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: rm.hasData
                                            ? ExmaColors.pastelInk
                                            : ExmaColors.mutedInk,
                                        fontWeight: rm.month == selectedMonth
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: rm.hasData
                                          ? ExmaColors.mutedBg
                                          : ExmaColors.cream,
                                      borderRadius: BorderRadius.circular(12),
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
                                                    : const Color(0xFF96A86C),
                                                borderRadius:
                                                    BorderRadius.circular(12),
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
        const ExmaSectionLabel('CẦN TRẢ VÀ CẦN NHẬN'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Card(
                  key: const Key('profile-to-pay-card'),
                  color: ExmaColors.warmPayBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: ExmaColors.warmPayBorder),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => context.go('/debts'),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: ExmaColors.pastel,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.north_east_rounded,
                                  size: 18,
                                  color: ExmaColors.dangerInk,
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.chevron_right_rounded, size: 18),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Cần trả',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatVnd(debts?.myToPayVnd ?? 0),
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
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  key: const Key('profile-to-receive-card'),
                  color: ExmaColors.mintReceiveBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: ExmaColors.mintReceiveBorder),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => context.go('/debts'),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: ExmaColors.pastel,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.south_west_rounded,
                                  size: 18,
                                  color: ExmaColors.olive,
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.chevron_right_rounded, size: 18),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Cần nhận',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatVnd(debts?.myToReceiveVnd ?? 0),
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
              ),
            ],
          ),
        ),
        const ExmaSectionLabel('TRẠNG THÁI THANH TOÁN'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          ref.read(billFilterProvider.notifier).state =
                              BillFilter(paymentStatus: statusKey, limit: 100);
                          context.go('/bills');
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '$count',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: ExmaColors.olive,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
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
        ),
        ExmaCalloutCard(
          accentBar: true,
          child: ListTile(
            key: const Key('profile-open-bills-by-status'),
            contentPadding: EdgeInsets.zero,
            onTap: () {
              ref.read(billFilterProvider.notifier).state =
                  const BillFilter(limit: 100);
              context.go('/bills');
            },
            leading: const ExmaBadgeIcon(
              Icons.receipt_long_outlined,
              backgroundColor: Colors.white,
              size: 38,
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
              style: TextStyle(color: ExmaColors.mutedInk),
            ),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: ExmaColors.olive,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            key: const Key('profile-logout'),
            style: TextButton.styleFrom(
              foregroundColor: ExmaColors.dangerInk,
              minimumSize: const Size(160, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: authState.isLoading
                ? null
                : () => _performLogout(context, ref),
            icon: const Icon(Icons.logout_rounded, size: 19),
            label: const Text('Đăng xuất'),
          ),
        ),
      ],
    );
  }
}
