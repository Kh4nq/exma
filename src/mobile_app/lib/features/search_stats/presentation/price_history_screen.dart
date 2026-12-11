import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/search_stats_providers.dart';

/// `/search/history` screen (`UI-37`): displays unit-separated price history
/// (`unit_groups`, e.g. `ly` vs `túi`) and opens source bills `/bills/:id`.
class PriceHistoryScreen extends ConsumerStatefulWidget {
  final String normalizedName;
  final String? initialDisplayName;
  final String? initialUnit;

  const PriceHistoryScreen({
    super.key,
    required this.normalizedName,
    this.initialDisplayName,
    this.initialUnit,
  });

  @override
  ConsumerState<PriceHistoryScreen> createState() => _PriceHistoryScreenState();
}

class _PriceHistoryScreenState extends ConsumerState<PriceHistoryScreen> {
  String? _selectedUnit;

  @override
  void initState() {
    super.initState();
    _selectedUnit = widget.initialUnit;
  }

  @override
  void didUpdateWidget(covariant PriceHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.normalizedName != widget.normalizedName ||
        oldWidget.initialUnit != widget.initialUnit) {
      _selectedUnit = widget.initialUnit;
    }
  }

  List<Widget>? _vaultShortcutAction(BuildContext context, SessionState session) {
    if (canPopRoute(context)) return null;
    final homeRoute = searchStatsHomeRoute(session);
    return [
      IconButton(
        key: const Key('history-open-vault'),
        tooltip: 'Về kho hóa đơn',
        onPressed: () => context.go(homeRoute),
        icon: const Icon(Icons.receipt_long_outlined),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final normalized = widget.normalizedName.trim();
    if (normalized.isEmpty) {
      return BillPage(
        title: 'Lịch sử giá',
        fallbackRoute: '/search',
        fallbackBackKey: const Key('search-stats-fallback-back'),
        actions: _vaultShortcutAction(context, session),
        bottom: FilledButton(
          key: const Key('back-to-search-results'),
          onPressed: () => popOrGo(context, '/search'),
          child: const Text('Về kết quả tìm kiếm'),
        ),
        children: const [
          Text('Hãy chọn một mặt hàng từ màn Tra cứu để đối chiếu lịch sử giá.'),
        ],
      );
    }

    // Fetch full unit_groups (unit: null) so user can switch between units cleanly.
    final providerKey = (normalizedName: normalized, unit: null as String?);
    final historyAsync = ref.watch(priceHistoryProvider(providerKey));

    return historyAsync.when(
      skipLoadingOnRefresh: true,
      loading: () => BillPage(
        title: widget.initialDisplayName ?? 'Lịch sử giá',
        fallbackRoute: '/search',
        fallbackBackKey: const Key('search-stats-fallback-back'),
        actions: _vaultShortcutAction(context, session),
        children: const [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: widget.initialDisplayName ?? 'Lịch sử giá',
        fallbackRoute: '/search',
        fallbackBackKey: const Key('search-stats-fallback-back'),
        actions: _vaultShortcutAction(context, session),
        onRefresh: () async {
          final _ = await ref.refresh(priceHistoryProvider(providerKey).future);
        },
        bottom: FilledButton(
          key: const Key('back-to-search-results'),
          onPressed: () => popOrGo(context, '/search'),
          child: const Text('Về kết quả tìm kiếm'),
        ),
        children: [
          Text(
            friendlySearchStatsError(
              e,
              fallback: 'Không tải được lịch sử giá mặt hàng.',
            ),
            style: const TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(priceHistoryProvider(providerKey)),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final dto = env.data;
        final allGroups = dto.unitGroups;
        final selectedNorm = _selectedUnit?.trim().toLowerCase();
        final visibleGroups = selectedNorm == null
            ? allGroups
            : allGroups
                .where(
                  (g) => (g.unit ?? '').trim().toLowerCase() == selectedNorm,
                )
                .toList();
        final singleUnit = allGroups.firstOrNull?.unit?.trim();

        return BillPage(
          title: dto.displayName.isNotEmpty
              ? dto.displayName
              : (widget.initialDisplayName ?? 'Lịch sử giá'),
          fallbackRoute: '/search',
          fallbackBackKey: const Key('search-stats-fallback-back'),
          actions: _vaultShortcutAction(context, session),
          onRefresh: () async {
            final _ = await ref.refresh(priceHistoryProvider(providerKey).future);
          },
          bottom: FilledButton(
            key: const Key('back-to-search-results'),
            onPressed: () => popOrGo(context, '/search'),
            child: const Text('Về kết quả tìm kiếm'),
          ),
          children: [
            OfflineBanner(
              isOffline: env.isFromStaleCache || session.isOffline,
              message: env.isFromStaleCache
                  ? 'Đang ngoại tuyến — hiển thị lịch sử giá đã lưu'
                  : 'Đang ngoại tuyến — đối chiếu lịch sử giá cục bộ',
            ),
            Text(
              allGroups.length > 1
                  ? 'Lịch sử giá · Tách riêng ${allGroups.length} đơn vị tính'
                  : 'Lịch sử giá · ${singleUnit != null && singleUnit.isNotEmpty ? 'Đơn vị $singleUnit' : 'Theo lần mua'}',
            ),
            if (allGroups.length > 1) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    key: const Key('unit-chip-all'),
                    label: const Text('Tất cả đơn vị'),
                    selected: _selectedUnit == null,
                    onSelected: (_) => setState(() => _selectedUnit = null),
                  ),
                  for (final g in allGroups)
                    ChoiceChip(
                      key: Key('unit-chip-${g.unit ?? 'none'}'),
                      label: Text(
                        g.unit != null && g.unit!.trim().isNotEmpty
                            ? 'Đơn vị ${g.unit!.trim()}'
                            : 'Đơn vị khác',
                      ),
                      selected: selectedNorm == (g.unit ?? '').trim().toLowerCase(),
                      onSelected: (_) =>
                          setState(() => _selectedUnit = g.unit ?? ''),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (visibleGroups.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('Chưa có lịch sử mua cho đơn vị này.'),
              ),
            for (final group in visibleGroups) ...[
              Builder(
                builder: (context) {
                  final prices = group.history.isEmpty
                      ? <int>[group.latestUnitPriceVnd]
                      : group.history.map((e) => e.unitPriceVnd).toList();
                  final minPrice = prices.reduce((a, b) => a < b ? a : b);
                  final maxPrice = prices.reduce((a, b) => a > b ? a : b);
                  final unitKey = group.unit ?? 'default';

                  return Card(
                    key: Key('unit-group-card-$unitKey'),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Giá gần nhất${group.unit != null ? ' · Đơn vị ${group.unit}' : ''}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: ExmaColors.olive,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Mỗi ${group.unit ?? 'đơn vị'} · ${formatDateVi(group.latestPurchaseDate)}${group.latestMerchantName?.isNotEmpty == true ? ' · ${group.latestMerchantName}' : ''} (${group.occurrencesCount} lần mua)',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 132),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    formatVnd(group.latestUnitPriceVnd),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: ExmaColors.cream,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ExmaColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  key: Key('unit-min-price-$unitKey'),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Thấp nhất',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: ExmaColors.olive,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          formatVnd(minPrice),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  key: Key('unit-max-price-$unitKey'),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Cao nhất',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: ExmaColors.olive,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          formatVnd(maxPrice),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              for (final entry in group.history)
                Card(
                  key: Key('history-entry-${entry.billItemId}'),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push('/bills/${entry.billId}'),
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
                                  formatDateVi(entry.purchaseDate),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${entry.quantity}${entry.unit?.isNotEmpty == true ? ' ${entry.unit}' : ''} · ${entry.billTitle}${entry.merchantName?.isNotEmpty == true ? ' (${entry.merchantName})' : ''}',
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
                              '${formatVnd(entry.unitPriceVnd)}${entry.unit?.isNotEmpty == true ? '/${entry.unit}' : ''} ›',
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
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
