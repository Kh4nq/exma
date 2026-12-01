import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/search_stats_providers.dart';

/// `/stats` screen (`UI-39`, `UI-77`): monthly consumed-share statistics by
/// `purchase_date` (`by_category` + `source_bills`, excluding `CANCELLED` bills
/// and separating `totalAdvancedVnd` from `totalSpentVnd`).
class MonthlyStatsScreen extends ConsumerWidget {
  final String? initialMonth;
  const MonthlyStatsScreen({super.key, this.initialMonth});

  List<String> _selectableMonths(String currentMonth) {
    final parts = currentMonth.split('-');
    final y = int.tryParse(parts.firstOrNull ?? '') ?? 2026;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 11;
    final out = <String>[];
    for (var delta = -5; delta <= 1; delta++) {
      final dt = DateTime(y, m + delta, 1);
      out.add(
        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}',
      );
    }
    return out.reversed.toList();
  }

  Future<void> _pickMonth(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final options = _selectableMonths(current);
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: ExmaColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Chọn kỳ thống kê',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final ym in options)
              ListTile(
                key: Key('pick-stats-month-$ym'),
                title: Text('Tháng ${ym.substring(5, 7)}/${ym.substring(0, 4)}'),
                trailing: ym == current
                    ? const Icon(Icons.check_rounded, color: ExmaColors.olive)
                    : null,
                onTap: () => Navigator.pop(ctx, ym),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      ref.read(selectedStatsMonthProvider.notifier).state = chosen;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(billSessionProvider);
    final selectedMonth = initialMonth != null && initialMonth!.isNotEmpty
        ? initialMonth!
        : ref.watch(selectedStatsMonthProvider);
    final statsAsync = ref.watch(monthlyStatsProvider(selectedMonth));

    final monthLabel = selectedMonth.length >= 7
        ? '${int.tryParse(selectedMonth.substring(5, 7)) ?? selectedMonth}'
        : selectedMonth;
    final formattedPeriod = selectedMonth.length >= 7
        ? 'Tháng ${selectedMonth.substring(5, 7)}/${selectedMonth.substring(0, 4)}'
        : selectedMonth;

    return statsAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => Scaffold(
        appBar: AppBar(title: Text('Chi tiêu tháng $monthLabel')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => BillPage(
        title: 'Chi tiêu tháng $monthLabel',
        children: [
          Text(
            e is ApiError
                ? e.message
                : 'Không tải được thống kê chi tiêu tháng.',
            style: const TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () =>
                ref.invalidate(monthlyStatsProvider(selectedMonth)),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final stats = env.data;

        return BillPage(
          title: 'Chi tiêu tháng $monthLabel',
          bottom: FilledButton(
            key: const Key('stats-back-overview'),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else if (session.isGuest) {
                context.go('/guest-home');
              } else {
                context.go('/profile');
              }
            },
            child: const Text('Về tổng quan'),
          ),
          children: [
            OfflineBanner(
              isOffline: env.isFromStaleCache || session.isOffline,
              message: env.isFromStaleCache
                  ? 'Đang ngoại tuyến — hiển thị thống kê tháng đã lưu'
                  : 'Đang ngoại tuyến — thống kê trên kho cục bộ',
            ),
            Text(
              '${stats.periodStart ?? '$selectedMonth-01'} – ${stats.periodEnd ?? '$selectedMonth-30'} · Theo ngày mua',
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                key: const Key('change-stats-month'),
                contentPadding: const EdgeInsets.all(16),
                onTap: initialMonth != null
                    ? null
                    : () => _pickMonth(context, ref, selectedMonth),
                leading: const CircleAvatar(
                  backgroundColor: ExmaColors.pastel,
                  child: Icon(
                    Icons.calendar_month_outlined,
                    color: ExmaColors.olive,
                  ),
                ),
                title: const Text(
                  'Kỳ thống kê',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(formattedPeriod),
                trailing: initialMonth != null
                    ? null
                    : const Text(
                        'Đổi ›',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ExmaColors.olive,
                        ),
                      ),
              ),
            ),
            Card(
              key: const Key('stats-total-spent-card'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Tổng phần chi của bạn',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: ExmaColors.olive,
                            ),
                          ),
                        ),
                        Text(
                          formatVnd(stats.totalSpentVnd),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Chỉ tính phần bạn dùng trong hóa đơn đã xác nhận (loại trừ hóa đơn đã hủy).',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bạn đã ứng ${formatVnd(stats.totalAdvancedVnd)} · Phần bạn ${formatVnd(stats.totalSpentVnd)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (stats.byCategory.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Theo phân loại',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              for (final cat in stats.byCategory)
                Card(
                  key: Key('stats-category-${cat.categoryCode}'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const CircleAvatar(
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.pie_chart_outline_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                    title: Text(
                      cat.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${cat.percentage.toStringAsFixed(1)}% · ${cat.itemCount} dòng hàng',
                    ),
                    trailing: Text(
                      formatVnd(cat.spentVnd),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 10),
            Text(
              'Hóa đơn nguồn trong tháng',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            if (stats.sourceBills.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Chưa có hóa đơn xác nhận nào phát sinh chi tiêu trong tháng này.',
                ),
              ),
            for (final sb in stats.sourceBills)
              Card(
                key: Key('stats-source-bill-${sb.billId}'),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  onTap: () => context.push('/bills/${sb.billId}'),
                  leading: const CircleAvatar(
                    backgroundColor: ExmaColors.pastel,
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: ExmaColors.olive,
                    ),
                  ),
                  title: Text(
                    sb.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Bạn đã ứng ${formatVnd(sb.userAdvancedVnd)} · ${sb.purchaseDate}',
                  ),
                  trailing: Text(
                    'Phần bạn ${formatVnd(sb.userConsumedVnd)} ›',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.olive,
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
