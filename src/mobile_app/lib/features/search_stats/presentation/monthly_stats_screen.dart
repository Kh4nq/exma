import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/search_stats_providers.dart';

/// `/stats` screen (`UI-39`, `UI-77`): monthly consumed-share statistics by
/// `purchase_date` (`by_category` + `source_bills`, excluding `CANCELLED` bills
/// and separating `totalAdvancedVnd` from `totalSpentVnd`).
class MonthlyStatsScreen extends ConsumerStatefulWidget {
  final String? initialMonth;
  const MonthlyStatsScreen({super.key, this.initialMonth});

  @override
  ConsumerState<MonthlyStatsScreen> createState() => _MonthlyStatsScreenState();
}

class _MonthlyStatsScreenState extends ConsumerState<MonthlyStatsScreen> {
  String? _localSelectedMonth;
  String? _selectedCategoryCode;

  @override
  void initState() {
    super.initState();
    if (widget.initialMonth != null && widget.initialMonth!.isNotEmpty) {
      _localSelectedMonth = widget.initialMonth;
    }
  }

  @override
  void didUpdateWidget(covariant MonthlyStatsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMonth != oldWidget.initialMonth &&
        widget.initialMonth != null &&
        widget.initialMonth!.isNotEmpty) {
      _localSelectedMonth = widget.initialMonth;
      _selectedCategoryCode = null;
    }
  }

  List<String> _selectableMonths(String currentMonth) {
    final now = DateTime.now();
    final minMonth = DateTime(2000, 1, 1);
    final maxMonth = DateTime(now.year, now.month, 1);
    final seen = <String>{};

    void addWindowAround(int year, int month, {bool clampToNow = true}) {
      for (var delta = -5; delta <= 0; delta++) {
        final dt = DateTime(year, month + delta, 1);
        if (dt.isBefore(minMonth)) continue;
        if (clampToNow && dt.isAfter(maxMonth)) continue;
        seen.add(
          '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}',
        );
      }
    }

    addWindowAround(now.year, now.month, clampToNow: true);
    final parts = currentMonth.split('-');
    final y = int.tryParse(parts.firstOrNull ?? '');
    final m = int.tryParse(parts.length > 1 ? parts[1] : '');
    if (y != null && m != null) {
      addWindowAround(y, m, clampToNow: false);
      seen.add(currentMonth);
    }
    final sorted = seen.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  Future<void> _pickMonth(BuildContext context, String current) async {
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
                title:
                    Text('Tháng ${ym.substring(5, 7)}/${ym.substring(0, 4)}'),
                trailing: ym == current
                    ? const Icon(Icons.check_rounded, color: ExmaColors.olive)
                    : null,
                onTap: () => Navigator.pop(ctx, ym),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() {
        _localSelectedMonth = chosen;
        _selectedCategoryCode = null;
      });
      ref.read(selectedStatsMonthProvider.notifier).state = chosen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final homeRoute = searchStatsHomeRoute(session);
    final String selectedMonth =
        _localSelectedMonth ?? ref.watch(selectedStatsMonthProvider);
    final statsAsync = ref.watch(monthlyStatsProvider(selectedMonth));

    final monthLabel = selectedMonth.length >= 7
        ? '${int.tryParse(selectedMonth.substring(5, 7)) ?? selectedMonth}'
        : selectedMonth;
    final formattedPeriod = selectedMonth.length >= 7
        ? 'Tháng ${selectedMonth.substring(5, 7)}/${selectedMonth.substring(0, 4)}'
        : selectedMonth;

    return statsAsync.when(
      skipLoadingOnRefresh: true,
      loading: () => BillPage(
        title: 'Chi tiêu tháng $monthLabel',
        fallbackRoute: homeRoute,
        fallbackBackKey: const Key('search-stats-fallback-back'),
        children: const [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: 'Chi tiêu tháng $monthLabel',
        fallbackRoute: homeRoute,
        fallbackBackKey: const Key('search-stats-fallback-back'),
        onRefresh: () async {
          final _ =
              await ref.refresh(monthlyStatsProvider(selectedMonth).future);
        },
        bottom: FilledButton(
          key: const Key('stats-back-overview'),
          onPressed: () => popOrGo(context, homeRoute),
          child: const Text('Về tổng quan'),
        ),
        children: [
          Text(
            friendlySearchStatsError(
              e,
              fallback: 'Không tải được thống kê chi tiêu tháng.',
            ),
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
        final activeCategory = _selectedCategoryCode == null
            ? null
            : stats.byCategory
                .where((c) => c.categoryCode == _selectedCategoryCode)
                .firstOrNull;
        final visibleSourceBills = activeCategory == null
            ? stats.sourceBills
            : stats.sourceBills
                .where(
                  (sb) => sb.categoryCodes.contains(activeCategory.categoryCode),
                )
                .toList();

        final periodStartText =
            formatDateVi(stats.periodStart ?? '$selectedMonth-01');
        final periodEndText =
            formatDateVi(stats.periodEnd ?? '$selectedMonth-30');

        return BillPage(
          title: 'Chi tiêu tháng $monthLabel',
          fallbackRoute: homeRoute,
          fallbackBackKey: const Key('search-stats-fallback-back'),
          onRefresh: () async {
            final _ =
                await ref.refresh(monthlyStatsProvider(selectedMonth).future);
          },
          bottom: FilledButton(
            key: const Key('stats-back-overview'),
            onPressed: () => popOrGo(context, homeRoute),
            child: const Text('Về tổng quan'),
          ),
          children: [
            OfflineBanner(
              isOffline: env.isFromStaleCache || session.isOffline,
              message: env.isFromStaleCache
                  ? 'Đang ngoại tuyến — hiển thị thống kê tháng đã lưu'
                  : 'Đang ngoại tuyến — thống kê trên kho cục bộ',
            ),
            Text('$periodStartText – $periodEndText · Theo ngày mua'),
            const SizedBox(height: 12),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: const Key('change-stats-month'),
                contentPadding: const EdgeInsets.all(16),
                onTap: () => _pickMonth(context, selectedMonth),
                leading: const ExmaBadgeIcon(Icons.calendar_month_outlined),
                title: const Text(
                  'Kỳ thống kê',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(formattedPeriod),
                trailing: const ExmaPillBadge('Đổi ›'),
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
                        const SizedBox(width: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              formatVnd(stats.totalSpentVnd),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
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
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (stats.byCategory.isNotEmpty) ...[
              const ExmaSectionLabel('THEO PHÂN LOẠI'),
              for (final cat in stats.byCategory)
                Card(
                  key: Key('stats-category-${cat.categoryCode}'),
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: activeCategory?.categoryCode == cat.categoryCode
                          ? ExmaColors.olive
                          : ExmaColors.border,
                      width: activeCategory?.categoryCode == cat.categoryCode
                          ? 1.6
                          : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedCategoryCode =
                            _selectedCategoryCode == cat.categoryCode
                                ? null
                                : cat.categoryCode;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              ExmaBadgeIcon(
                                activeCategory?.categoryCode == cat.categoryCode
                                    ? Icons.filter_alt_rounded
                                    : Icons.pie_chart_outline_rounded,
                                size: 38,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.displayName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${cat.percentage.toStringAsFixed(1)}% · ${cat.itemCount} dòng hàng',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 118),
                                child: Text(
                                  formatVnd(cat.spentVnd),
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: ExmaColors.olive,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (cat.percentage / 100).clamp(0.04, 1.0),
                              minHeight: 5,
                              backgroundColor: ExmaColors.mutedBg,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                ExmaColors.olive,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            const ExmaSectionLabel('HÓA ĐƠN TRONG THÁNG'),
            if (activeCategory != null) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  key: const Key('clear-stats-category-filter'),
                  label: Text('Đang lọc: ${activeCategory.displayName}'),
                  onPressed: () => setState(() => _selectedCategoryCode = null),
                  onDeleted: () => setState(() => _selectedCategoryCode = null),
                ),
              ),
            ],
            if (visibleSourceBills.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  activeCategory != null
                      ? 'Không có hóa đơn nguồn nào thuộc phân loại ${activeCategory.displayName} trong tháng này.'
                      : 'Chưa có hóa đơn xác nhận nào phát sinh chi tiêu trong tháng này.',
                ),
              ),
            for (final sb in visibleSourceBills)
              Card(
                key: Key('stats-source-bill-${sb.billId}'),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.push('/bills/${sb.billId}'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const ExmaBadgeIcon(
                          Icons.receipt_long_outlined,
                          size: 38,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sb.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                sb.userAdvancedVnd > 0
                                    ? 'Bạn đã ứng ${formatVnd(sb.userAdvancedVnd)} · ${formatDateVi(sb.purchaseDate)}'
                                    : 'Tổng HĐ ${formatVnd(sb.billTotalVnd)} · ${formatDateVi(sb.purchaseDate)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 118),
                          child: Text(
                            'Phần bạn ${formatVnd(sb.userConsumedVnd)} ›',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: ExmaColors.olive,
                            ),
                          ),
                        ),
                      ],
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
