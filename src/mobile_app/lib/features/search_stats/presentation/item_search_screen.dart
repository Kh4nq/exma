import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/search_stats_providers.dart';
import '../domain/search_stats_repository.dart';

/// `/search` screen (`UI-36`, `UI-44`, `UI-45`): fuzzy/unaccented Vietnamese item
/// search with 4-field filter sheet (`Ngày mua`, `Nơi mua`, `Phân loại`, `Khoảng đơn giá`).
class ItemSearchScreen extends ConsumerStatefulWidget {
  const ItemSearchScreen({super.key});

  @override
  ConsumerState<ItemSearchScreen> createState() => _ItemSearchScreenState();
}

class _ItemSearchScreenState extends ConsumerState<ItemSearchScreen> {
  final _queryCtrl = TextEditingController();

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  void _applyQueryText(String raw) {
    final prev = ref.read(itemSearchQueryProvider);
    ref.read(itemSearchQueryProvider.notifier).state = ItemSearchQuery(
      q: raw.trim().isEmpty ? null : raw.trim(),
      fromDate: prev.fromDate,
      toDate: prev.toDate,
      merchant: prev.merchant,
      categoryCode: prev.categoryCode,
      minUnitPriceVnd: prev.minUnitPriceVnd,
      maxUnitPriceVnd: prev.maxUnitPriceVnd,
    );
  }

  Future<void> _openFilterSheet(ItemSearchQuery current) async {
    final next = await showModalBottomSheet<ItemSearchQuery>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ExmaColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ItemSearchFilterSheet(initial: current),
    );
    if (next == null || !mounted) return;
    ref.read(itemSearchQueryProvider.notifier).state = ItemSearchQuery(
      q: _queryCtrl.text.trim().isEmpty ? null : _queryCtrl.text.trim(),
      fromDate: next.fromDate,
      toDate: next.toDate,
      merchant: next.merchant,
      categoryCode: next.categoryCode,
      minUnitPriceVnd: next.minUnitPriceVnd,
      maxUnitPriceVnd: next.maxUnitPriceVnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(itemSearchQueryProvider);
    final resultsAsync = ref.watch(itemSearchResultsProvider);
    final session = ref.watch(billSessionProvider);
    final isStale = resultsAsync.valueOrNull?.isFromStaleCache ?? false;

    return BillPage(
      title: 'Tra cứu',
      children: [
        OfflineBanner(
          isOffline: isStale || session.isOffline,
          message: isStale
              ? 'Đang ngoại tuyến — hiển thị kết quả tra cứu đã lưu'
              : 'Đang ngoại tuyến — tra cứu trên dữ liệu cục bộ',
        ),
        const Text('Tìm hóa đơn và giá món theo lần mua.'),
        const SizedBox(height: 12),
        TextField(
          key: const Key('search-query-field'),
          controller: _queryCtrl,
          textInputAction: TextInputAction.search,
          onChanged: _applyQueryText,
          onSubmitted: _applyQueryText,
          decoration: InputDecoration(
            labelText: 'Tìm món',
            hintText: 'Ví dụ: ca phe den, sữa tươi...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _queryCtrl.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa từ khóa',
                    onPressed: () {
                      _queryCtrl.clear();
                      _applyQueryText('');
                      setState(() {});
                    },
                    icon: const Icon(Icons.clear_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                query.hasActiveFilters
                    ? 'Đang áp dụng bộ lọc mặt hàng'
                    : 'Gõ có dấu hoặc không dấu đều khớp',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            FilledButton.icon(
              key: const Key('open-search-filter'),
              style: FilledButton.styleFrom(
                backgroundColor: ExmaColors.pastel,
                foregroundColor: ExmaColors.pastelInk,
                minimumSize: const Size(0, 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              onPressed: () => _openFilterSheet(query),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Lọc món đã mua'),
            ),
          ],
        ),
        if (query.hasActiveFilters) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (query.fromDate != null || query.toDate != null)
                Chip(
                  label: Text(
                    'Ngày: ${query.fromDate ?? '...'} → ${query.toDate ?? '...'}',
                  ),
                ),
              if (query.merchant != null && query.merchant!.isNotEmpty)
                Chip(label: Text('Nơi mua: ${query.merchant}')),
              if (query.categoryCode != null && query.categoryCode!.isNotEmpty)
                Chip(
                  label: Text(
                    categoryLabel(ItemCategory.fromJson(query.categoryCode!)),
                  ),
                ),
              if (query.minUnitPriceVnd != null ||
                  query.maxUnitPriceVnd != null)
                Chip(
                  label: Text(
                    'Giá: ${query.minUnitPriceVnd != null ? formatVnd(query.minUnitPriceVnd!) : '0 đ'} – ${query.maxUnitPriceVnd != null ? formatVnd(query.maxUnitPriceVnd!) : '...'}',
                  ),
                ),
              ActionChip(
                key: const Key('clear-active-search-filter'),
                label: const Text('Xóa bộ lọc'),
                onPressed: () {
                  ref.read(itemSearchQueryProvider.notifier).state =
                      ItemSearchQuery(
                    q: _queryCtrl.text.trim().isEmpty
                        ? null
                        : _queryCtrl.text.trim(),
                  );
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        ...resultsAsync.when(
          skipLoadingOnRefresh: false,
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            Text(
              e is ApiError ? e.message : 'Không thể tra cứu mặt hàng lúc này.',
              style: const TextStyle(color: ExmaColors.dangerInk),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref.invalidate(itemSearchResultsProvider),
              child: const Text('Thử lại'),
            ),
          ],
          data: (env) {
            if (env.data.isEmpty) {
              return const [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'Chưa có mặt hàng khớp điều kiện tìm kiếm trong các hóa đơn đã xác nhận.',
                  ),
                ),
              ];
            }
            return [
              for (final hit in env.data)
                Card(
                  key: Key('search-hit-${hit.billItemId}'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () {
                      final uri = Uri(
                        path: '/search/history',
                        queryParameters: {
                          'name': hit.normalizedName,
                          'display': hit.name,
                        },
                      );
                      context.push(uri.toString());
                    },
                    leading: const CircleAvatar(
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.restaurant_menu_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                    title: Text(
                      hit.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${hit.merchantName?.isNotEmpty == true ? hit.merchantName : hit.billTitle} · ${hit.purchaseDate}',
                    ),
                    trailing: Text(
                      '${formatVnd(hit.unitPriceVnd)}${hit.unit?.isNotEmpty == true ? '/${hit.unit}' : ''} ›',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
                ),
            ];
          },
        ),
      ],
    );
  }
}

class _ItemSearchFilterSheet extends StatefulWidget {
  final ItemSearchQuery initial;
  const _ItemSearchFilterSheet({required this.initial});

  @override
  State<_ItemSearchFilterSheet> createState() => _ItemSearchFilterSheetState();
}

class _ItemSearchFilterSheetState extends State<_ItemSearchFilterSheet> {
  late final TextEditingController _fromCtrl;
  late final TextEditingController _toCtrl;
  late final TextEditingController _merchantCtrl;
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _maxPriceCtrl;
  String? _categoryCode;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fromCtrl = TextEditingController(text: widget.initial.fromDate ?? '');
    _toCtrl = TextEditingController(text: widget.initial.toDate ?? '');
    _merchantCtrl = TextEditingController(text: widget.initial.merchant ?? '');
    _minPriceCtrl = TextEditingController(
      text: widget.initial.minUnitPriceVnd?.toString() ?? '',
    );
    _maxPriceCtrl = TextEditingController(
      text: widget.initial.maxUnitPriceVnd?.toString() ?? '',
    );
    _categoryCode = widget.initial.categoryCode;
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _merchantCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController target) async {
    final parsed = DateTime.tryParse(target.text.trim());
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    final yyyy = picked.year.toString().padLeft(4, '0');
    final mm = picked.month.toString().padLeft(2, '0');
    final dd = picked.day.toString().padLeft(2, '0');
    setState(() {
      target.text = '$yyyy-$mm-$dd';
      _error = null;
    });
  }

  bool _validDate(String s) =>
      s.isEmpty ||
      (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
          DateTime.tryParse(s)?.toIso8601String().substring(0, 10) == s);

  void _apply() {
    final from = _fromCtrl.text.trim();
    final to = _toCtrl.text.trim();
    if (!_validDate(from) ||
        !_validDate(to) ||
        (from.isNotEmpty && to.isNotEmpty && from.compareTo(to) > 0)) {
      setState(() => _error = 'Khoảng ngày mua không hợp lệ.');
      return;
    }

    final minStr = _minPriceCtrl.text.trim();
    final maxStr = _maxPriceCtrl.text.trim();
    final minPrice = minStr.isEmpty ? null : int.tryParse(minStr);
    final maxPrice = maxStr.isEmpty ? null : int.tryParse(maxStr);
    if ((minStr.isNotEmpty && (minPrice == null || minPrice < 0)) ||
        (maxStr.isNotEmpty && (maxPrice == null || maxPrice < 0)) ||
        (minPrice != null && maxPrice != null && minPrice > maxPrice)) {
      setState(() => _error = 'Khoảng đơn giá không hợp lệ.');
      return;
    }

    Navigator.pop(
      context,
      ItemSearchQuery(
        q: widget.initial.q,
        fromDate: from.isEmpty ? null : from,
        toDate: to.isEmpty ? null : to,
        merchant: _merchantCtrl.text.trim().isEmpty
            ? null
            : _merchantCtrl.text.trim(),
        categoryCode: _categoryCode,
        minUnitPriceVnd: minPrice,
        maxUnitPriceVnd: maxPrice,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Lọc món đã mua',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            const Text('Các điều kiện áp dụng cho kết quả tra cứu món.'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('search-filter-from-date'),
                    controller: _fromCtrl,
                    decoration: InputDecoration(
                      labelText: 'Từ ngày',
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: IconButton(
                        onPressed: () => _pickDate(_fromCtrl),
                        icon: const Icon(Icons.calendar_today_outlined),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('search-filter-to-date'),
                    controller: _toCtrl,
                    decoration: InputDecoration(
                      labelText: 'Đến ngày',
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: IconButton(
                        onPressed: () => _pickDate(_toCtrl),
                        icon: const Icon(Icons.calendar_today_outlined),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('search-filter-merchant'),
              controller: _merchantCtrl,
              decoration: const InputDecoration(
                labelText: 'Nơi mua',
                hintText: 'Ví dụ: Cà phê Sân',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('search-filter-category'),
              initialValue: _categoryCode ?? '',
              decoration: const InputDecoration(labelText: 'Phân loại'),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Tất cả phân loại'),
                ),
                for (final c in ItemCategory.values)
                  DropdownMenuItem(
                    value: c.jsonValue,
                    child: Text(categoryLabel(c)),
                  ),
              ],
              onChanged: (v) => _categoryCode = (v == null || v.isEmpty) ? null : v,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('search-filter-min-price'),
                    controller: _minPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Đơn giá từ (đ)',
                      hintText: '20000',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('search-filter-max-price'),
                    controller: _maxPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Đến đơn giá (đ)',
                      hintText: '40000',
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: ExmaColors.dangerInk),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('apply-search-filter'),
              onPressed: _apply,
              child: const Text('Áp dụng bộ lọc'),
            ),
            const SizedBox(height: 8),
            ExmaSecondaryPillButton(
              key: const Key('clear-search-filter'),
              onPressed: () => Navigator.pop(
                context,
                ItemSearchQuery(q: widget.initial.q),
              ),
              child: const Text('Xóa bộ lọc'),
            ),
          ],
        ),
      ),
    );
  }
}
