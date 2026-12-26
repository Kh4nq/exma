import '../../../core/domain/bill_splitter.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../../shared/data_envelope.dart';
import '../../../shared/enums.dart';
import '../../bills/presentation/bill_widgets.dart' show categoryLabel;
import '../../search_stats/domain/search_stats_repository.dart';

/// Offline Guest [SearchRepository] & [StatsRepository] backed by SQLite (HD07).
class GuestSearchStatsRepository implements SearchRepository, StatsRepository {
  final ExmaLocalDb _localDb;
  final String _guestOwnerId;

  const GuestSearchStatsRepository(
    this._localDb, {
    String guestOwnerId = ExmaLocalDb.defaultGuestId,
  }) : _guestOwnerId = guestOwnerId;

  @override
  Future<DataEnvelope<List<ItemSearchHitDto>>> searchItems(
    ItemSearchQuery query,
  ) async {
    if (query.fromDate != null &&
        query.toDate != null &&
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

    final db = await _localDb.database;
    final where = <String>["b.status = 'CONFIRMED'"];
    final args = <Object?>[];

    if (query.fromDate != null) {
      where.add('b.purchase_date >= ?');
      args.add(query.fromDate);
    }
    if (query.toDate != null) {
      where.add('b.purchase_date <= ?');
      args.add(query.toDate);
    }
    final merchantFilter = query.merchant?.trim();
    final normalizedMerchantFilter =
        merchantFilter == null || merchantFilter.isEmpty
            ? null
            : normalizeVietnameseText(merchantFilter);
    if (query.categoryCode != null) {
      where.add('i.category_code = ?');
      args.add(query.categoryCode);
    }
    if (query.minUnitPriceVnd != null) {
      where.add('i.unit_price_vnd >= ?');
      args.add(query.minUnitPriceVnd);
    }
    if (query.maxUnitPriceVnd != null) {
      where.add('i.unit_price_vnd <= ?');
      args.add(query.maxUnitPriceVnd);
    }

    final rows = await db.rawQuery('''
      SELECT i.id AS bill_item_id, b.id AS bill_id, b.title AS bill_title,
             i.name, i.normalized_name, i.unit, i.unit_price_vnd, i.quantity,
             i.line_total_vnd, i.category_code, b.merchant_name, b.purchase_date
      FROM guest_bill_items i
      JOIN guest_bills b ON b.id = i.bill_id
      WHERE ${where.join(' AND ')}
    ''', args);

    final q = normalizeVietnameseText(query.q ?? '');
    final hits = <ItemSearchHitDto>[];

    for (final r in rows) {
      final merchantName = r['merchant_name'] as String?;
      if (normalizedMerchantFilter != null) {
        if (merchantName == null) continue;
        final matchesMerchant = merchantName
                .toLowerCase()
                .contains(merchantFilter!.toLowerCase()) ||
            normalizeVietnameseText(merchantName)
                .contains(normalizedMerchantFilter);
        if (!matchesMerchant) continue;
      }
      final target = r['normalized_name'] as String;
      final match = _scoreMatch(q, target);
      if (match == null) continue;
      hits.add(ItemSearchHitDto(
        billItemId: r['bill_item_id'] as String,
        billId: r['bill_id'] as String,
        billTitle: r['bill_title'] as String,
        name: r['name'] as String,
        normalizedName: target,
        unit: r['unit'] as String?,
        unitPriceVnd: r['unit_price_vnd'] as int,
        quantity: r['quantity'] as String,
        lineTotalVnd: r['line_total_vnd'] as int,
        categoryCode: r['category_code'] as String,
        merchantName: r['merchant_name'] as String?,
        purchaseDate: r['purchase_date'] as String,
        matchTier: match.$1,
        similarityScore: match.$2,
      ));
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

    final paged = hits.skip(query.offset).take(query.limit).toList();
    return DataEnvelope(data: paged, fetchedAt: DateTime.now().toUtc());
  }

  (int, double)? _scoreMatch(String q, String target) {
    if (q.isEmpty) return (1, 1.0);
    if (target == q) return (1, 1.0);
    if (target.startsWith(q)) return (2, 0.95);
    if (target.contains(q)) return (3, 0.85);
    final sim = trigramSimilarity(q, target);
    if (sim >= fuzzyMatchThreshold) return (4, sim);
    return null;
  }

  @override
  Future<DataEnvelope<PriceHistoryDto>> getPriceHistory({
    required String normalizedName,
    String? unit,
  }) async {
    final db = await _localDb.database;
    final where = <String>["b.status = 'CONFIRMED'", 'i.normalized_name = ?'];
    final args = <Object?>[normalizeVietnameseText(normalizedName)];
    if (unit != null && unit.trim().isNotEmpty) {
      where.add('LOWER(TRIM(i.unit)) = ?');
      args.add(unit.trim().toLowerCase());
    }

    final rows = await db.rawQuery('''
      SELECT i.id AS bill_item_id, b.id AS bill_id, b.title AS bill_title,
             b.purchase_date, b.merchant_name, i.name, i.quantity, i.unit,
             i.unit_price_vnd, i.line_total_vnd
      FROM guest_bill_items i
      JOIN guest_bills b ON b.id = i.bill_id
      WHERE ${where.join(' AND ')}
      ORDER BY b.purchase_date DESC, i.id ASC
    ''', args);

    final byUnit = <String, List<PriceHistoryEntryDto>>{};
    final unitLabels = <String, String>{};
    final displayName =
        rows.isNotEmpty ? (rows.first['name'] as String) : normalizedName;
    for (final r in rows) {
      final rawUnit = (r['unit'] as String? ?? '').trim();
      final key = rawUnit.toLowerCase();
      final label = unitLabels.putIfAbsent(
        key,
        () => rawUnit.isEmpty ? 'phần' : rawUnit,
      );
      byUnit.putIfAbsent(key, () => []).add(PriceHistoryEntryDto(
            billItemId: r['bill_item_id'] as String,
            billId: r['bill_id'] as String,
            billTitle: r['bill_title'] as String,
            purchaseDate: r['purchase_date'] as String,
            merchantName: r['merchant_name'] as String?,
            quantity: r['quantity'] as String,
            unit: label,
            unitPriceVnd: r['unit_price_vnd'] as int,
            lineTotalVnd: r['line_total_vnd'] as int,
          ));
    }

    final unitGroups = byUnit.entries.map((e) {
      final latest = e.value.first;
      return PriceHistoryUnitGroupDto(
        unit: unitLabels[e.key] ?? e.key,
        latestUnitPriceVnd: latest.unitPriceVnd,
        latestPurchaseDate: latest.purchaseDate,
        latestMerchantName: latest.merchantName,
        occurrencesCount: e.value.length,
        history: e.value,
      );
    }).toList();

    return DataEnvelope(
      data: PriceHistoryDto(
        normalizedName: normalizeVietnameseText(normalizedName),
        displayName: displayName,
        unitGroups: unitGroups,
      ),
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  static (String start, String end) _monthPeriod(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return ('$yearMonth-01', '$yearMonth-30');
    final y = int.tryParse(parts[0]) ?? 2026;
    final m = int.tryParse(parts[1]) ?? 1;
    if (y < 1970 || m < 1 || m > 12) {
      throw const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Tháng thống kê không hợp lệ.',
      );
    }
    final lastDay = DateTime(y, m + 1, 0).day.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    final yyyy = y.toString().padLeft(4, '0');
    return ('$yyyy-$mm-01', '$yyyy-$mm-$lastDay');
  }

  static List<String> _trailing4Months(String yearMonth) {
    final parts = yearMonth.split('-');
    final y = int.tryParse(parts.firstOrNull ?? '') ?? 2026;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 11;
    final out = <String>[];
    for (var delta = 3; delta >= 0; delta--) {
      final d = DateTime(y, m - delta, 1);
      out.add(
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}',
      );
    }
    return out;
  }

  @override
  Future<DataEnvelope<MonthlyStatsDto>> getMonthlyStats(
    String yearMonth,
  ) async {
    final (periodStart, periodEnd) = _monthPeriod(yearMonth);
    final db = await _localDb.database;

    // Keep item prices gross. Apply the same two-stage rounding as monthly
    // stats on the server, including the three preceding months.
    final months = _trailing4Months(yearMonth);
    final adjustedRows = await db.rawQuery('''
      SELECT b.id, substr(b.purchase_date,1,7) AS month, b.discount_vnd, b.extra_fee_vnd,
             a.beneficiary_id, i.category_code, SUM(a.share_amount_vnd) AS amount
      FROM guest_bills b JOIN guest_bill_items i ON i.bill_id=b.id
      JOIN guest_item_allocations a ON a.bill_item_id=i.id
      WHERE b.status='CONFIRMED' AND b.discount_vnd != b.extra_fee_vnd
        AND substr(b.purchase_date,1,7) BETWEEN ? AND ?
      GROUP BY b.id, a.beneficiary_id, i.category_code
    ''', [months.first, yearMonth]);
    final byBill = <String, List<Map<String, Object?>>>{};
    for (final row in adjustedRows) {
      (byBill[row['id'] as String] ??= []).add(row);
    }
    final monthDelta = <String, int>{},
        billDelta = <String, int>{},
        catDelta = <String, int>{};
    for (final entry in byBill.entries) {
      final first = entry.value.first;
      final month = first['month'] as String;
      final users = <String, int>{}, categories = <String, int>{};
      for (final row in entry.value) {
        final id = row['beneficiary_id'] as String;
        final amount = row['amount'] as int;
        users[id] = (users[id] ?? 0) + amount;
        if (id == _guestOwnerId)
          categories[row['category_code'] as String] = amount;
      }
      final changes = categoryDeltas(users, categories, _guestOwnerId,
          discountVnd: first['discount_vnd'] as int,
          extraFeeVnd: first['extra_fee_vnd'] as int);
      final delta = changes.values.fold<int>(0, (a, b) => a + b);
      monthDelta[month] = (monthDelta[month] ?? 0) + delta;
      billDelta[entry.key] = delta;
      if (month == yearMonth) {
        for (final e in changes.entries) {
          catDelta[e.key] = (catDelta[e.key] ?? 0) + e.value;
        }
      }
    }

    final advRows = await db.rawQuery('''
      SELECT COALESCE(SUM(total_amount_vnd), 0) AS total_advanced
      FROM guest_bills
      WHERE status = 'CONFIRMED'
        AND substr(purchase_date, 1, 7) = ?
        AND payer_id = ?
    ''', [yearMonth, _guestOwnerId]);

    final totalAdvanced = (advRows.first['total_advanced'] as int?) ?? 0;

    final catRows = await db.rawQuery('''
      SELECT i.category_code AS category_code,
             COALESCE(SUM(a.share_amount_vnd), 0) AS spent_vnd,
             COUNT(DISTINCT i.id) AS item_count
      FROM guest_item_allocations a
      JOIN guest_bill_items i ON i.id = a.bill_item_id
      JOIN guest_bills b ON b.id = i.bill_id
      WHERE b.status = 'CONFIRMED'
        AND substr(b.purchase_date, 1, 7) = ?
        AND a.beneficiary_id = ?
      GROUP BY i.category_code
      ORDER BY spent_vnd DESC, i.category_code ASC
    ''', [yearMonth, _guestOwnerId]);

    final netRows = [
      for (final row in catRows)
        {
          ...row,
          'spent_vnd':
              (row['spent_vnd'] as int) + (catDelta[row['category_code']] ?? 0)
        }
    ];
    final totalSpent =
        netRows.fold<int>(0, (s, row) => s + (row['spent_vnd'] as int));
    final byCategory = [
      for (final row in netRows)
        if (((row['spent_vnd'] as int?) ?? 0) > 0)
          CategorySpendDto(
            categoryCode: row['category_code'] as String,
            displayName: categoryLabel(
              ItemCategory.fromJson(row['category_code'] as String),
            ),
            spentVnd: row['spent_vnd'] as int,
            percentage: totalSpent > 0
                ? double.parse(
                    (((row['spent_vnd'] as int) * 100.0) / totalSpent)
                        .toStringAsFixed(1),
                  )
                : 0,
            itemCount: (row['item_count'] as int?) ?? 0,
          ),
    ]..sort((a, b) => b.spentVnd.compareTo(a.spentVnd));

    final billRows = await db.rawQuery('''
      SELECT b.id AS bill_id, b.title, b.purchase_date, b.total_amount_vnd,
             b.payer_id,
             COALESCE(SUM(CASE WHEN a.beneficiary_id = ? THEN a.share_amount_vnd ELSE 0 END), 0) AS user_consumed_vnd,
             GROUP_CONCAT(DISTINCT CASE WHEN a.beneficiary_id = ? THEN i.category_code END) AS cat_csv
      FROM guest_bills b
      LEFT JOIN guest_bill_items i ON i.bill_id = b.id
      LEFT JOIN guest_item_allocations a ON a.bill_item_id = i.id
      WHERE b.status = 'CONFIRMED'
        AND substr(b.purchase_date, 1, 7) = ?
      GROUP BY b.id
      ORDER BY b.purchase_date DESC, b.id ASC
    ''', [_guestOwnerId, _guestOwnerId, yearMonth]);

    final sourceBills = <SourceBillStatsDto>[];
    for (final r in billRows) {
      final consumed =
          (r['user_consumed_vnd'] as int) + (billDelta[r['bill_id']] ?? 0);
      final adv = (r['payer_id'] as String?) == _guestOwnerId
          ? (r['total_amount_vnd'] as int)
          : 0;
      if (consumed == 0 && adv == 0) continue;
      final csv = (r['cat_csv'] as String?) ?? '';
      sourceBills.add(
        SourceBillStatsDto(
          billId: r['bill_id'] as String,
          title: r['title'] as String,
          purchaseDate: r['purchase_date'] as String,
          categoryCodes:
              csv.isEmpty ? const [] : csv.split(',').where((s) => s.isNotEmpty).toList(),
          billTotalVnd: r['total_amount_vnd'] as int,
          userAdvancedVnd: adv,
          userConsumedVnd: consumed,
        ),
      );
    }

    final recentMonths = <RecentMonthSpendDto>[];
    for (final m in months) {
      final mSpent = await db.rawQuery('''
        SELECT COUNT(DISTINCT b.id) AS bill_cnt,
               COALESCE(SUM(CASE WHEN a.beneficiary_id = ? THEN a.share_amount_vnd ELSE 0 END), 0) AS spent_vnd
        FROM guest_bills b
        LEFT JOIN guest_bill_items i ON i.bill_id = b.id
        LEFT JOIN guest_item_allocations a ON a.bill_item_id = i.id
        WHERE b.status = 'CONFIRMED'
          AND substr(b.purchase_date, 1, 7) = ?
      ''', [_guestOwnerId, m]);
      final cnt = (mSpent.first['bill_cnt'] as int?) ?? 0;
      final s = (mSpent.first['spent_vnd'] as int?) ?? 0;
      recentMonths.add(
        RecentMonthSpendDto(
            month: m,
            totalSpentVnd: s + (monthDelta[m] ?? 0),
            hasData: cnt > 0),
      );
    }

    return DataEnvelope(
      data: MonthlyStatsDto(
        month: yearMonth,
        periodStart: periodStart,
        periodEnd: periodEnd,
        totalSpentVnd: totalSpent,
        totalAdvancedVnd: totalAdvanced,
        recentMonths: recentMonths,
        byCategory: byCategory,
        sourceBills: sourceBills,
      ),
      fetchedAt: DateTime.now().toUtc(),
    );
  }
}
