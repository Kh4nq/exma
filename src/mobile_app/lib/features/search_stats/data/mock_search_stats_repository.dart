import '../../../core/domain/bill_splitter.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../bills/data/bill_fixtures.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart' show categoryLabel;
import '../domain/search_stats_repository.dart';

/// Derives HD07 4-tier search, unit-separated price history (`ly` vs `túi`),
/// and monthly stats from [BillRepository] for Demo Mock & isolated widget tests.
class MockSearchStatsRepository implements SearchRepository, StatsRepository {
  final BillRepository _billRepository;
  final String ownerId;
  final List<BillDetail> extraConfirmedBills;

  const MockSearchStatsRepository(
    this._billRepository, {
    this.ownerId = BillFixtures.an,
    this.extraConfirmedBills = const [],
  });

  Future<(List<BillDetail>, bool)> _loadConfirmedBills() async {
    final env = await _billRepository.listBills(
      const BillFilterQuery(view: 'VAULT', limit: 100),
    );
    final byId = <String, BillDetail>{
      for (final b in extraConfirmedBills)
        if (b.status == BillStatus.confirmed) b.id: b,
      for (final b in env.data)
        if (b.status == BillStatus.confirmed) b.id: b,
    };
    return (byId.values.toList(), env.isFromStaleCache);
  }

  (int, double)? _score(String q, String target) {
    if (q.isEmpty) return (1, 1.0);
    if (target == q) return (1, 1.0);
    if (target.startsWith(q)) return (2, 0.95);
    if (target.contains(q)) return (3, 0.85);
    final sim = trigramSimilarity(q, target);
    if (sim >= fuzzyMatchThreshold) return (4, sim);
    return null;
  }

  @override
  Future<DataEnvelope<List<ItemSearchHitDto>>> searchItems(
    ItemSearchQuery query,
  ) async {
    if (query.fromDate != null &&
        query.toDate != null &&
        query.fromDate!.isNotEmpty &&
        query.toDate!.isNotEmpty &&
        query.fromDate!.compareTo(query.toDate!) > 0) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Khoảng ngày tìm kiếm không hợp lệ.',
      );
    }
    if (query.minUnitPriceVnd != null &&
        query.maxUnitPriceVnd != null &&
        query.minUnitPriceVnd! > query.maxUnitPriceVnd!) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Khoảng đơn giá tìm kiếm không hợp lệ.',
      );
    }

    final (bills, isStale) = await _loadConfirmedBills();
    final q = normalizeVietnameseText(query.q ?? '');
    final merchantNorm = query.merchant == null || query.merchant!.trim().isEmpty
        ? null
        : normalizeVietnameseText(query.merchant!);
    final hits = <ItemSearchHitDto>[];

    for (final b in bills) {
      if (query.fromDate != null &&
          query.fromDate!.isNotEmpty &&
          b.purchaseDate.compareTo(query.fromDate!) < 0) {
        continue;
      }
      if (query.toDate != null &&
          query.toDate!.isNotEmpty &&
          b.purchaseDate.compareTo(query.toDate!) > 0) {
        continue;
      }
      if (merchantNorm != null) {
        final m = b.merchantName;
        if (m == null || !normalizeVietnameseText(m).contains(merchantNorm)) {
          continue;
        }
      }
      for (final item in b.items) {
        if (query.categoryCode != null &&
            query.categoryCode!.isNotEmpty &&
            item.categoryCode.jsonValue != query.categoryCode) {
          continue;
        }
        if (query.minUnitPriceVnd != null &&
            item.unitPriceVnd < query.minUnitPriceVnd!) {
          continue;
        }
        if (query.maxUnitPriceVnd != null &&
            item.unitPriceVnd > query.maxUnitPriceVnd!) {
          continue;
        }
        final normName = normalizeVietnameseText(item.name);
        final match = _score(q, normName);
        if (match == null) continue;
        hits.add(
          ItemSearchHitDto(
            billItemId: item.id,
            billId: b.id,
            billTitle: b.title,
            name: item.name,
            normalizedName: normName,
            unit: item.unit,
            unitPriceVnd: item.unitPriceVnd,
            quantity: item.quantity.toString(),
            lineTotalVnd: item.lineTotalVnd,
            categoryCode: item.categoryCode.jsonValue,
            merchantName: b.merchantName,
            purchaseDate: b.purchaseDate,
            matchTier: match.$1,
            similarityScore: match.$2,
          ),
        );
      }
    }

    hits.sort((a, b) {
      final tier = a.matchTier.compareTo(b.matchTier);
      if (tier != 0) return tier;
      final sim = b.similarityScore.compareTo(a.similarityScore);
      if (sim != 0) return sim;
      final date = b.purchaseDate.compareTo(a.purchaseDate);
      if (date != 0) return date;
      return a.billItemId.compareTo(b.billItemId);
    });

    return DataEnvelope(
      data: hits.skip(query.offset).take(query.limit).toList(),
      isFromStaleCache: isStale,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<DataEnvelope<PriceHistoryDto>> getPriceHistory({
    required String normalizedName,
    String? unit,
  }) async {
    final (bills, isStale) = await _loadConfirmedBills();
    final targetNorm = normalizeVietnameseText(normalizedName);
    final entries = <(PriceHistoryEntryDto, String displayName)>[];

    for (final b in bills) {
      for (final item in b.items) {
        if (normalizeVietnameseText(item.name) != targetNorm) continue;
        if (unit != null && unit.isNotEmpty && item.unit != unit) continue;
        entries.add((
          PriceHistoryEntryDto(
            billItemId: item.id,
            billId: b.id,
            billTitle: b.title,
            purchaseDate: b.purchaseDate,
            merchantName: b.merchantName,
            quantity: item.quantity.toString(),
            unit: item.unit,
            unitPriceVnd: item.unitPriceVnd,
            lineTotalVnd: item.lineTotalVnd,
          ),
          item.name,
        ));
      }
    }

    entries.sort((a, b) {
      final d = b.$1.purchaseDate.compareTo(a.$1.purchaseDate);
      if (d != 0) return d;
      return a.$1.billItemId.compareTo(b.$1.billItemId);
    });

    final displayName =
        entries.isNotEmpty ? entries.first.$2 : normalizedName;
    final byUnit = <String, List<PriceHistoryEntryDto>>{};
    for (final (e, _) in entries) {
      final u = e.unit ?? '';
      byUnit.putIfAbsent(u, () => []).add(e);
    }

    final unitGroups = [
      for (final entry in byUnit.entries)
        PriceHistoryUnitGroupDto(
          unit: entry.key.isEmpty ? null : entry.key,
          latestUnitPriceVnd: entry.value.first.unitPriceVnd,
          latestPurchaseDate: entry.value.first.purchaseDate,
          latestMerchantName: entry.value.first.merchantName,
          occurrencesCount: entry.value.length,
          history: entry.value,
        ),
    ];

    return DataEnvelope(
      data: PriceHistoryDto(
        normalizedName: targetNorm,
        displayName: displayName,
        unitGroups: unitGroups,
      ),
      isFromStaleCache: isStale,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<DataEnvelope<MonthlyStatsDto>> getMonthlyStats(
    String yearMonth,
  ) async {
    final parts = yearMonth.split('-');
    final y = int.tryParse(parts.firstOrNull ?? '') ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
    if (parts.length != 2 || y < 1970 || m < 1 || m > 12) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Tháng thống kê không hợp lệ.',
      );
    }
    final (bills, isStale) = await _loadConfirmedBills();

    final adjustments = <String, Map<String, int>>{};
    for (final b in bills) {
      if (b.discountVnd == b.extraFeeVnd) continue;
      final users = <String, int>{}, categories = <String, int>{};
      for (final item in b.items) {
        final code = item.categoryCode.jsonValue;
        for (final a in item.allocations) {
          final id = a.beneficiaryId;
          users[id] = (users[id] ?? 0) + a.shareAmountVnd;
          if (id == ownerId)
            categories[code] = (categories[code] ?? 0) + a.shareAmountVnd;
        }
      }
      adjustments[b.id] = categoryDeltas(users, categories, ownerId,
          discountVnd: b.discountVnd, extraFeeVnd: b.extraFeeVnd);
    }
    var totalSpent = 0;
    var totalAdvanced = 0;
    final catMap = <String, (int spent, int count)>{};
    final sourceBills = <SourceBillStatsDto>[];

    final monthBills = bills
        .where((b) => b.purchaseDate.startsWith('$yearMonth-'))
        .toList()
      ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));

    for (final b in monthBills) {
      var userConsumed = 0;
      final cats = <String>{};
      for (final i in b.items) {
        cats.add(i.categoryCode.jsonValue);
        for (final a in i.allocations) {
          if (a.beneficiaryId == ownerId) {
            userConsumed += a.shareAmountVnd;
            final code = i.categoryCode.jsonValue;
            final prev = catMap[code] ?? (0, 0);
            catMap[code] = (prev.$1 + a.shareAmountVnd, prev.$2 + 1);
          }
        }
      }
      for (final e
          in adjustments[b.id]?.entries ?? const <MapEntry<String, int>>[]) {
        final prev = catMap[e.key]!;
        catMap[e.key] = (prev.$1 + e.value, prev.$2);
        userConsumed += e.value;
      }
      final userAdv = b.payerId == ownerId ? b.totalAmountVnd : 0;
      totalSpent += userConsumed;
      totalAdvanced += userAdv;
      if (userConsumed > 0 || userAdv > 0) {
        sourceBills.add(
          SourceBillStatsDto(
            billId: b.id,
            title: b.title,
            purchaseDate: b.purchaseDate,
            categoryCodes: cats.toList(),
            billTotalVnd: b.totalAmountVnd,
            userAdvancedVnd: userAdv,
            userConsumedVnd: userConsumed,
          ),
        );
      }
    }

    final byCategory = [
      for (final e in catMap.entries)
        if (e.value.$1 > 0)
          CategorySpendDto(
            categoryCode: e.key,
            displayName: categoryLabel(ItemCategory.fromJson(e.key)),
            spentVnd: e.value.$1,
            percentage: totalSpent > 0
                ? double.parse(
                    ((e.value.$1 * 100.0) / totalSpent).toStringAsFixed(1),
                  )
                : 0,
            itemCount: e.value.$2,
          ),
    ]..sort((a, b) => b.spentVnd.compareTo(a.spentVnd));

    final recentMonths = <RecentMonthSpendDto>[];
    for (var delta = 3; delta >= 0; delta--) {
      final dt = DateTime(y, m - delta, 1);
      final ym =
          '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
      var mSpent = 0;
      var hasAny = false;
      for (final b in bills) {
        if (!b.purchaseDate.startsWith('$ym-')) continue;
        hasAny = true;
        mSpent += adjustments[b.id]?.values.fold<int>(0, (a, b) => a + b) ?? 0;
        for (final i in b.items) {
          for (final a in i.allocations) {
            if (a.beneficiaryId == ownerId) mSpent += a.shareAmountVnd;
          }
        }
      }
      recentMonths.add(
        RecentMonthSpendDto(month: ym, totalSpentVnd: mSpent, hasData: hasAny),
      );
    }

    final lastDay = DateTime(y, m + 1, 0).day.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    final yyyy = y.toString().padLeft(4, '0');

    return DataEnvelope(
      data: MonthlyStatsDto(
        month: yearMonth,
        periodStart: '$yyyy-$mm-01',
        periodEnd: '$yyyy-$mm-$lastDay',
        totalSpentVnd: totalSpent,
        totalAdvancedVnd: totalAdvanced,
        recentMonths: recentMonths,
        byCategory: byCategory,
        sourceBills: sourceBills,
      ),
      isFromStaleCache: isStale,
      fetchedAt: DateTime.now().toUtc(),
    );
  }
}
