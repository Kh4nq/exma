import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/domain/bill_repository.dart';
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
  Widget build(BuildContext context) {
    final normalized = widget.normalizedName.trim();
    if (normalized.isEmpty) {
      return BillPage(
        title: 'Lịch sử giá',
        bottom: FilledButton(
          onPressed: () => context.go('/search'),
          child: const Text('Về kết quả tìm kiếm'),
        ),
        children: const [
          Text('Hãy chọn một mặt hàng từ màn Tra cứu để đối chiếu lịch sử giá.'),
        ],
      );
    }

    // Fetch full unit_groups (unit: null) so user can switch between units cleanly,
    // or respect server-side unit filter if explicitly requested.
    final historyAsync = ref.watch(
      priceHistoryProvider((normalizedName: normalized, unit: null)),
    );

    return historyAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => Scaffold(
        appBar: AppBar(title: Text(widget.initialDisplayName ?? 'Lịch sử giá')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => BillPage(
        title: widget.initialDisplayName ?? 'Lịch sử giá',
        bottom: FilledButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/search'),
          child: const Text('Về kết quả tìm kiếm'),
        ),
        children: [
          Text(
            e is ApiError ? e.message : 'Không tải được lịch sử giá mặt hàng.',
            style: const TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(
              priceHistoryProvider((normalizedName: normalized, unit: null)),
            ),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final dto = env.data;
        final allGroups = dto.unitGroups;
        final visibleGroups = _selectedUnit == null
            ? allGroups
            : allGroups.where((g) => (g.unit ?? '') == _selectedUnit).toList();

        return BillPage(
          title: dto.displayName.isNotEmpty
              ? dto.displayName
              : (widget.initialDisplayName ?? 'Lịch sử giá'),
          bottom: FilledButton(
            key: const Key('back-to-search-results'),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/search'),
            child: const Text('Về kết quả tìm kiếm'),
          ),
          children: [
            OfflineBanner(
              isOffline: env.isFromStaleCache,
              message: 'Đang ngoại tuyến — hiển thị lịch sử giá đã lưu',
            ),
            Text(
              allGroups.length > 1
                  ? 'Lịch sử giá · Tách riêng ${allGroups.length} đơn vị tính'
                  : 'Lịch sử giá · ${allGroups.firstOrNull?.unit != null ? 'Đơn vị ${allGroups.first.unit}' : 'Theo lần mua'}',
            ),
            if (allGroups.length > 1) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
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
                      label: Text('Đơn vị ${g.unit ?? 'khác'}'),
                      selected: _selectedUnit == (g.unit ?? ''),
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
              Card(
                key: Key('unit-group-card-${group.unit ?? 'default'}'),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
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
                              'Mỗi ${group.unit ?? 'đơn vị'} · ${group.latestPurchaseDate}${group.latestMerchantName != null ? ' · ${group.latestMerchantName}' : ''} (${group.occurrencesCount} lần mua)',
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formatVnd(group.latestUnitPriceVnd),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final entry in group.history)
                Card(
                  key: Key('history-entry-${entry.billItemId}'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => context.push('/bills/${entry.billId}'),
                    leading: const CircleAvatar(
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.receipt_long_outlined,
                        color: ExmaColors.olive,
                      ),
                    ),
                    title: Text(
                      entry.purchaseDate,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${entry.quantity} ${entry.unit ?? ''} · ${entry.billTitle}${entry.merchantName != null ? ' (${entry.merchantName})' : ''}',
                    ),
                    trailing: Text(
                      '${formatVnd(entry.unitPriceVnd)}${entry.unit != null ? '/${entry.unit}' : ''} ›',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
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
