import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/domain/vi_text_normalizer.dart';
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
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final initialQ = ref.read(itemSearchQueryProvider).q;
    if (initialQ != null && initialQ.isNotEmpty) {
      _queryCtrl.text = initialQ;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String raw) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 200),
      () => _applyQueryText(raw),
    );
  }

  void _applyQueryText(String raw) {
    _debounce?.cancel();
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
    if (mounted) setState(() {});
  }

  void _clearFiltersOnly() {
    ref.read(itemSearchQueryProvider.notifier).state = ItemSearchQuery(
      q: _queryCtrl.text.trim().isEmpty ? null : _queryCtrl.text.trim(),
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
    final vaultBills = ref.watch(searchStatsVaultBillsProvider).valueOrNull?.data;
    final session = ref.watch(billSessionProvider);
    final isStale = resultsAsync.valueOrNull?.isFromStaleCache ?? false;
    final homeRoute = searchStatsHomeRoute(session);
    final hasKeyword = query.q != null && query.q!.trim().isNotEmpty;

    return BillPage(
      title: 'Tra cứu',
      fallbackRoute: homeRoute,
      fallbackBackKey: const Key('search-stats-fallback-back'),
      onRefresh: () async {
        ref.invalidate(searchStatsVaultBillsProvider);
        final _ = await ref.refresh(itemSearchResultsProvider.future);
      },
      children: [
        OfflineBanner(
          isOffline: isStale || session.isOffline,
          message: isStale
              ? 'Đang ngoại tuyến — hiển thị kết quả tra cứu đã lưu'
              : 'Đang ngoại tuyến — tra cứu trên dữ liệu cục bộ',
        ),
        const Text('Tìm hóa đơn và giá món theo lần mua.'),
        const SizedBox(height: 8),
        ExmaFieldCard(
          child: TextField(
            key: const Key('search-query-field'),
            controller: _queryCtrl,
            textInputAction: TextInputAction.search,
            onChanged: _onQueryChanged,
            onSubmitted: _applyQueryText,
            decoration: exmaEmbeddedDecoration(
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
                      },
                      icon: const Icon(Icons.clear_rounded),
                    ),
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              key: const Key('open-search-filter'),
              style: FilledButton.styleFrom(
                backgroundColor: ExmaColors.pastel,
                foregroundColor: ExmaColors.pastelInk,
                minimumSize: const Size(0, 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                    'Ngày: ${query.fromDate != null ? formatDateVi(query.fromDate!) : '...'} → ${query.toDate != null ? formatDateVi(query.toDate!) : '...'}',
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
                onPressed: _clearFiltersOnly,
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        ...resultsAsync.when(
          skipLoadingOnRefresh: true,
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            Text(
              friendlySearchStatsError(
                e,
                fallback: 'Không thể tra cứu mặt hàng lúc này.',
              ),
              style: const TextStyle(color: ExmaColors.dangerInk),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref.invalidate(itemSearchResultsProvider),
              child: const Text('Thử lại'),
            ),
          ],
          data: (env) {
            final normalizedQ =
                hasKeyword ? normalizeVietnameseText(query.q!) : '';
            final matchingBills = (hasKeyword &&
                    !query.hasActiveFilters &&
                    normalizedQ.isNotEmpty)
                ? (vaultBills ?? const <BillSummaryDto>[])
                    .where((b) =>
                        b.status != BillStatus.trashed &&
                        (normalizeVietnameseText(b.title)
                                .contains(normalizedQ) ||
                            (b.merchantName != null &&
                                normalizeVietnameseText(b.merchantName!)
                                    .contains(normalizedQ))))
                    .take(5)
                    .toList()
                : const <BillSummaryDto>[];

            if (env.data.isEmpty && matchingBills.isEmpty) {
              final hasConfirmedInVault = vaultBills == null
                  ? (hasKeyword || query.hasActiveFilters)
                  : vaultBills.any((b) => b.status == BillStatus.confirmed);

              if (!hasKeyword && !query.hasActiveFilters ||
                  !hasConfirmedInVault) {
                return [
                  Card(
                    key: const Key('search-empty-vault-card'),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              ExmaGhostMascot(size: 44),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Kho hóa đơn chưa có món để tra cứu',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: ExmaColors.olive,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Chưa có hóa đơn đã xác nhận nào trong kho. Hãy tạo và chốt hóa đơn trước để tra cứu đơn giá theo từng lần mua.',
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: const Key('search-empty-open-vault'),
                            onPressed: () => popOrGo(context, homeRoute),
                            icon: const Icon(
                              Icons.receipt_long_outlined,
                              size: 18,
                            ),
                            label: const Text('Về kho hóa đơn'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ];
              }

              return [
                Card(
                  key: const Key('search-no-match-card'),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            ExmaGhostMascot(size: 44),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Không tìm thấy mặt hàng phù hợp',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: ExmaColors.olive,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Chưa có mặt hàng khớp từ khóa hoặc bộ lọc đang chọn trong các hóa đơn đã xác nhận.',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (query.hasActiveFilters)
                              OutlinedButton.icon(
                                key: const Key('empty-clear-search-filter'),
                                onPressed: _clearFiltersOnly,
                                icon: const Icon(
                                  Icons.filter_alt_off_outlined,
                                  size: 18,
                                ),
                                label: const Text('Xóa bộ lọc'),
                              ),
                            if (hasKeyword)
                              TextButton.icon(
                                key: const Key('empty-clear-search-query'),
                                onPressed: () {
                                  _queryCtrl.clear();
                                  _applyQueryText('');
                                },
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                label: const Text('Xóa từ khóa'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ];
            }

            return [
              if (matchingBills.isNotEmpty) ...[
                const ExmaSectionLabel('HÓA ĐƠN KHỚP TỪ KHÓA'),
                for (final b in matchingBills)
                  Card(
                    key: Key('search-bill-hit-${b.id}'),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/bills/${b.id}'),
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
                                    b.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${formatDateVi(b.purchaseDate)} · ${scopeLabel(b.scope.jsonValue)}${b.merchantName?.isNotEmpty == true ? ' · ${b.merchantName}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${formatVnd(b.totalAmountVnd)} ›',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: ExmaColors.olive,
                                fontFeatures: exmaTabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
              if (env.data.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 6),
                  child: Text(
                    !hasKeyword && !query.hasActiveFilters
                        ? 'Món đã mua gần đây (${env.data.length})'
                        : 'Mặt hàng phù hợp (${env.data.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.olive,
                    ),
                  ),
                ),
                for (final hit in env.data)
                  Card(
                    key: Key('search-hit-${hit.billItemId}'),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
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
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
                        child: Row(
                          children: [
                            const ExmaBadgeIcon(
                              Icons.restaurant_menu_rounded,
                              size: 38,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hit.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${hit.merchantName?.isNotEmpty == true ? hit.merchantName : hit.billTitle} · ${formatDateVi(hit.purchaseDate)}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 104),
                              child: Text(
                                '${formatVnd(hit.unitPriceVnd)}${hit.unit?.isNotEmpty == true ? '/${hit.unit}' : ''} ›',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: ExmaColors.olive,
                                  fontFeatures: exmaTabularFigures,
                                ),
                              ),
                            ),
                            IconButton(
                              key: Key(
                                  'search-hit-open-bill-${hit.billItemId}'),
                              tooltip: 'Mở hóa đơn nguồn',
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  context.push('/bills/${hit.billId}'),
                              icon: const Icon(
                                Icons.receipt_long_outlined,
                                size: 20,
                                color: ExmaColors.olive,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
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
    _fromCtrl = TextEditingController(
      text: (widget.initial.fromDate != null &&
              widget.initial.fromDate!.isNotEmpty)
          ? formatDateVi(widget.initial.fromDate!)
          : '',
    );
    _toCtrl = TextEditingController(
      text:
          (widget.initial.toDate != null && widget.initial.toDate!.isNotEmpty)
              ? formatDateVi(widget.initial.toDate!)
              : '',
    );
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

  void _setQuickRange(DateTime from, DateTime to) {
    setState(() {
      _fromCtrl.text = formatDateInputVi(from);
      _toCtrl.text = formatDateInputVi(to);
      _error = null;
    });
  }

  Future<void> _pickDate(TextEditingController target) async {
    final minDate = DateTime(2000);
    final maxDate = DateTime(2100, 12, 31);
    final rawInitial = tryParseFlexibleDate(target.text) ?? DateTime.now();
    final initialDate = rawInitial.isBefore(minDate)
        ? minDate
        : (rawInitial.isAfter(maxDate) ? maxDate : rawInitial);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      target.text = formatDateInputVi(picked);
      _error = null;
    });
  }

  String? _dateHelperText(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = parseFlexibleDateToIso(s);
    if (iso == null) return 'Định dạng dd/MM/yyyy';
    return 'Ngày chọn: ${formatDateVi(iso)}';
  }

  String? _priceHelperText(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final parsed = parseVndInput(s);
    if (parsed == null || parsed < 0) return 'Nhập số nguyên ≥ 0';
    return formatVnd(parsed);
  }

  void _apply() {
    final fromText = _fromCtrl.text.trim();
    final toText = _toCtrl.text.trim();
    final fromIso = fromText.isEmpty ? null : parseFlexibleDateToIso(fromText);
    final toIso = toText.isEmpty ? null : parseFlexibleDateToIso(toText);
    if ((fromText.isNotEmpty && fromIso == null) ||
        (toText.isNotEmpty && toIso == null) ||
        (fromIso != null && toIso != null && fromIso.compareTo(toIso) > 0)) {
      setState(() => _error = 'Khoảng ngày mua không hợp lệ.');
      return;
    }

    final minStr = _minPriceCtrl.text.trim();
    final maxStr = _maxPriceCtrl.text.trim();
    final minPrice = minStr.isEmpty ? null : parseVndInput(minStr);
    final maxPrice = maxStr.isEmpty ? null : parseVndInput(maxStr);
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
        fromDate: fromIso,
        toDate: toIso,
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
    final today = DateTime.now();

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Lọc món đã mua',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text('Các điều kiện áp dụng cho kết quả tra cứu món.'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ActionChip(
                  key: const Key('search-filter-quick-7d'),
                  visualDensity: VisualDensity.compact,
                  label: const Text('7 ngày qua'),
                  onPressed: () => _setQuickRange(
                    today.subtract(const Duration(days: 6)),
                    today,
                  ),
                ),
                ActionChip(
                  key: const Key('search-filter-quick-30d'),
                  visualDensity: VisualDensity.compact,
                  label: const Text('30 ngày qua'),
                  onPressed: () => _setQuickRange(
                    today.subtract(const Duration(days: 29)),
                    today,
                  ),
                ),
                ActionChip(
                  key: const Key('search-filter-quick-this-month'),
                  visualDensity: VisualDensity.compact,
                  label: const Text('Tháng này'),
                  onPressed: () => _setQuickRange(
                    DateTime(today.year, today.month, 1),
                    DateTime(today.year, today.month + 1, 0),
                  ),
                ),
                if (_fromCtrl.text.isNotEmpty || _toCtrl.text.isNotEmpty)
                  ActionChip(
                    key: const Key('search-filter-clear-dates'),
                    visualDensity: VisualDensity.compact,
                    label: const Text('Xóa ngày'),
                    onPressed: () => setState(() {
                      _fromCtrl.clear();
                      _toCtrl.clear();
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ExmaFieldCard(
              child: TextField(
                key: const Key('search-filter-from-date'),
                controller: _fromCtrl,
                onChanged: (_) => setState(() => _error = null),
                decoration: exmaEmbeddedDecoration(
                  isDense: true,
                  labelText: 'Từ ngày',
                  hintText: '01/11/2026',
                  helperText: _dateHelperText(_fromCtrl.text),
                  suffixIcon: IconButton(
                    key: const Key('pick-search-filter-from-date'),
                    tooltip: 'Chọn từ ngày',
                    onPressed: () => _pickDate(_fromCtrl),
                    icon: const Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                ),
              ),
            ),
            ExmaFieldCard(
              child: TextField(
                key: const Key('search-filter-to-date'),
                controller: _toCtrl,
                onChanged: (_) => setState(() => _error = null),
                decoration: exmaEmbeddedDecoration(
                  isDense: true,
                  labelText: 'Đến ngày',
                  hintText: '30/11/2026',
                  helperText: _dateHelperText(_toCtrl.text),
                  suffixIcon: IconButton(
                    key: const Key('pick-search-filter-to-date'),
                    tooltip: 'Chọn đến ngày',
                    onPressed: () => _pickDate(_toCtrl),
                    icon: const Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                ),
              ),
            ),
            ExmaFieldCard(
              child: TextField(
                key: const Key('search-filter-merchant'),
                controller: _merchantCtrl,
                decoration: exmaEmbeddedDecoration(
                  isDense: true,
                  labelText: 'Nơi mua',
                  hintText: 'Ví dụ: Cà phê Sân',
                ),
              ),
            ),
            ExmaFieldCard(
              child: DropdownButtonFormField<String>(
                key: const Key('search-filter-category'),
                isExpanded: true,
                initialValue: _categoryCode ?? '',
                decoration: exmaEmbeddedDecoration(
                  isDense: true,
                  labelText: 'Phân loại',
                ),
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
                onChanged: (v) => setState(() {
                  _categoryCode = (v == null || v.isEmpty) ? null : v;
                  _error = null;
                }),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ExmaFieldCard(
                    child: TextField(
                      key: const Key('search-filter-min-price'),
                      controller: _minPriceCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _error = null),
                      decoration: exmaEmbeddedDecoration(
                        isDense: true,
                        labelText: 'Giá từ (đ)',
                        hintText: '20000',
                        helperText: _priceHelperText(_minPriceCtrl.text),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ExmaFieldCard(
                    child: TextField(
                      key: const Key('search-filter-max-price'),
                      controller: _maxPriceCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _error = null),
                      decoration: exmaEmbeddedDecoration(
                        isDense: true,
                        labelText: 'Giá đến (đ)',
                        hintText: '40000',
                        helperText: _priceHelperText(_maxPriceCtrl.text),
                      ),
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
            const SizedBox(height: 14),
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
