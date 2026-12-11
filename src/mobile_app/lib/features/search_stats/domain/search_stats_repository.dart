import '../../../shared/data_envelope.dart';

/// Query parameters for item search (HD07 §2.1).
class ItemSearchQuery {
  final String? q;
  final String? fromDate;
  final String? toDate;
  final String? merchant;
  final String? categoryCode;
  final int? minUnitPriceVnd;
  final int? maxUnitPriceVnd;
  final int limit;
  final int offset;

  const ItemSearchQuery({
    this.q,
    this.fromDate,
    this.toDate,
    this.merchant,
    this.categoryCode,
    this.minUnitPriceVnd,
    this.maxUnitPriceVnd,
    this.limit = 20,
    this.offset = 0,
  });

  bool get hasActiveFilters =>
      (fromDate != null && fromDate!.isNotEmpty) ||
      (toDate != null && toDate!.isNotEmpty) ||
      (merchant != null && merchant!.trim().isNotEmpty) ||
      (categoryCode != null && categoryCode!.isNotEmpty) ||
      minUnitPriceVnd != null ||
      maxUnitPriceVnd != null;

  Map<String, dynamic> toQueryParameters() => {
        if (q != null && q!.trim().isNotEmpty) 'q': q!.trim(),
        if (fromDate != null && fromDate!.isNotEmpty) 'from_date': fromDate,
        if (toDate != null && toDate!.isNotEmpty) 'to_date': toDate,
        if (merchant != null && merchant!.trim().isNotEmpty)
          'merchant': merchant!.trim(),
        if (categoryCode != null && categoryCode!.isNotEmpty)
          'category_code': categoryCode,
        if (minUnitPriceVnd != null) 'min_unit_price_vnd': minUnitPriceVnd,
        if (maxUnitPriceVnd != null) 'max_unit_price_vnd': maxUnitPriceVnd,
        'limit': limit,
        'offset': offset,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemSearchQuery &&
          q == other.q &&
          fromDate == other.fromDate &&
          toDate == other.toDate &&
          merchant == other.merchant &&
          categoryCode == other.categoryCode &&
          minUnitPriceVnd == other.minUnitPriceVnd &&
          maxUnitPriceVnd == other.maxUnitPriceVnd &&
          limit == other.limit &&
          offset == other.offset;

  @override
  int get hashCode => Object.hash(
        q,
        fromDate,
        toDate,
        merchant,
        categoryCode,
        minUnitPriceVnd,
        maxUnitPriceVnd,
        limit,
        offset,
      );
}

class ItemSearchHitDto {
  final String billItemId;
  final String billId;
  final String billTitle;
  final String name;
  final String normalizedName;
  final String? unit;
  final int unitPriceVnd;
  final String quantity;
  final int lineTotalVnd;
  final String categoryCode;
  final String? merchantName;
  final String purchaseDate;
  final int matchTier;
  final double similarityScore;

  const ItemSearchHitDto({
    required this.billItemId,
    required this.billId,
    required this.billTitle,
    required this.name,
    required this.normalizedName,
    this.unit,
    required this.unitPriceVnd,
    required this.quantity,
    required this.lineTotalVnd,
    required this.categoryCode,
    this.merchantName,
    required this.purchaseDate,
    required this.matchTier,
    required this.similarityScore,
  });

  factory ItemSearchHitDto.fromJson(Map<String, dynamic> json) =>
      ItemSearchHitDto(
        billItemId: json['bill_item_id'] as String,
        billId: json['bill_id'] as String,
        billTitle: (json['bill_title'] as String?) ?? '',
        name: json['name'] as String,
        normalizedName: json['normalized_name'] as String,
        unit: json['unit'] as String?,
        unitPriceVnd: json['unit_price_vnd'] as int,
        quantity: json['quantity'].toString(),
        lineTotalVnd: json['line_total_vnd'] as int,
        categoryCode: (json['category_code'] as String?) ?? 'UNCATEGORIZED',
        merchantName: json['merchant_name'] as String?,
        purchaseDate: json['purchase_date'] as String,
        matchTier: (json['match_tier'] as int?) ?? 1,
        similarityScore: ((json['similarity_score'] as num?) ?? 1.0).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'bill_item_id': billItemId,
        'bill_id': billId,
        'bill_title': billTitle,
        'name': name,
        'normalized_name': normalizedName,
        'unit': unit,
        'unit_price_vnd': unitPriceVnd,
        'quantity': quantity,
        'line_total_vnd': lineTotalVnd,
        'category_code': categoryCode,
        'merchant_name': merchantName,
        'purchase_date': purchaseDate,
        'match_tier': matchTier,
        'similarity_score': similarityScore,
      };
}

class PriceHistoryEntryDto {
  final String billItemId;
  final String billId;
  final String billTitle;
  final String purchaseDate;
  final String? merchantName;
  final String quantity;
  final String? unit;
  final int unitPriceVnd;
  final int lineTotalVnd;

  const PriceHistoryEntryDto({
    required this.billItemId,
    required this.billId,
    required this.billTitle,
    required this.purchaseDate,
    this.merchantName,
    required this.quantity,
    this.unit,
    required this.unitPriceVnd,
    required this.lineTotalVnd,
  });

  factory PriceHistoryEntryDto.fromJson(Map<String, dynamic> json) =>
      PriceHistoryEntryDto(
        billItemId: json['bill_item_id'] as String,
        billId: json['bill_id'] as String,
        billTitle: (json['bill_title'] as String?) ?? '',
        purchaseDate: json['purchase_date'] as String,
        merchantName: json['merchant_name'] as String?,
        quantity: json['quantity'].toString(),
        unit: json['unit'] as String?,
        unitPriceVnd: json['unit_price_vnd'] as int,
        lineTotalVnd: json['line_total_vnd'] as int,
      );

  Map<String, dynamic> toJson() => {
        'bill_item_id': billItemId,
        'bill_id': billId,
        'bill_title': billTitle,
        'purchase_date': purchaseDate,
        'merchant_name': merchantName,
        'quantity': quantity,
        'unit': unit,
        'unit_price_vnd': unitPriceVnd,
        'line_total_vnd': lineTotalVnd,
      };
}

class PriceHistoryUnitGroupDto {
  final String? unit;
  final int latestUnitPriceVnd;
  final String latestPurchaseDate;
  final String? latestMerchantName;
  final int occurrencesCount;
  final List<PriceHistoryEntryDto> history;

  const PriceHistoryUnitGroupDto({
    this.unit,
    required this.latestUnitPriceVnd,
    required this.latestPurchaseDate,
    this.latestMerchantName,
    required this.occurrencesCount,
    required this.history,
  });

  factory PriceHistoryUnitGroupDto.fromJson(Map<String, dynamic> json) =>
      PriceHistoryUnitGroupDto(
        unit: json['unit'] as String?,
        latestUnitPriceVnd: json['latest_unit_price_vnd'] as int,
        latestPurchaseDate: json['latest_purchase_date'] as String,
        latestMerchantName: json['latest_merchant_name'] as String?,
        occurrencesCount: (json['occurrences_count'] as int?) ?? 0,
        history: ((json['history'] as List?) ?? const [])
            .map((e) => PriceHistoryEntryDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'unit': unit,
        'latest_unit_price_vnd': latestUnitPriceVnd,
        'latest_purchase_date': latestPurchaseDate,
        'latest_merchant_name': latestMerchantName,
        'occurrences_count': occurrencesCount,
        'history': history.map((e) => e.toJson()).toList(),
      };
}

class PriceHistoryDto {
  final String normalizedName;
  final String displayName;
  final List<PriceHistoryUnitGroupDto> unitGroups;

  const PriceHistoryDto({
    required this.normalizedName,
    required this.displayName,
    required this.unitGroups,
  });

  factory PriceHistoryDto.fromJson(Map<String, dynamic> json) => PriceHistoryDto(
        normalizedName: json['normalized_name'] as String,
        displayName: (json['display_name'] as String?) ?? '',
        unitGroups: ((json['unit_groups'] as List?) ?? const [])
            .map((e) =>
                PriceHistoryUnitGroupDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'normalized_name': normalizedName,
        'display_name': displayName,
        'unit_groups': unitGroups.map((g) => g.toJson()).toList(),
      };
}

class RecentMonthSpendDto {
  final String month; // YYYY-MM
  final int totalSpentVnd;
  final bool hasData;

  const RecentMonthSpendDto({
    required this.month,
    required this.totalSpentVnd,
    required this.hasData,
  });

  factory RecentMonthSpendDto.fromJson(Map<String, dynamic> json) =>
      RecentMonthSpendDto(
        month: json['month'] as String,
        totalSpentVnd: (json['total_spent_vnd'] as int?) ?? 0,
        hasData: (json['has_data'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'month': month,
        'total_spent_vnd': totalSpentVnd,
        'has_data': hasData,
      };
}

class CategorySpendDto {
  final String categoryCode;
  final String displayName;
  final int spentVnd;
  final double percentage;
  final int itemCount;

  const CategorySpendDto({
    required this.categoryCode,
    required this.displayName,
    required this.spentVnd,
    required this.percentage,
    required this.itemCount,
  });

  factory CategorySpendDto.fromJson(Map<String, dynamic> json) =>
      CategorySpendDto(
        categoryCode: (json['category_code'] as String?) ?? 'UNCATEGORIZED',
        displayName: (json['display_name'] as String?) ?? 'Chưa phân loại',
        spentVnd: (json['spent_vnd'] as int?) ?? 0,
        percentage: ((json['percentage'] as num?) ?? 0).toDouble(),
        itemCount: (json['item_count'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'category_code': categoryCode,
        'display_name': displayName,
        'spent_vnd': spentVnd,
        'percentage': percentage,
        'item_count': itemCount,
      };
}

class SourceBillStatsDto {
  final String billId;
  final String title;
  final String purchaseDate;
  final List<String> categoryCodes;
  final int billTotalVnd;
  final int userAdvancedVnd;
  final int userConsumedVnd;

  const SourceBillStatsDto({
    required this.billId,
    required this.title,
    required this.purchaseDate,
    this.categoryCodes = const [],
    required this.billTotalVnd,
    required this.userAdvancedVnd,
    required this.userConsumedVnd,
  });

  factory SourceBillStatsDto.fromJson(Map<String, dynamic> json) =>
      SourceBillStatsDto(
        billId: json['bill_id'] as String,
        title: (json['title'] as String?) ?? '',
        purchaseDate: (json['purchase_date'] as String?) ?? '',
        categoryCodes: ((json['category_codes'] as List?) ?? const [])
            .map((e) => e as String)
            .toList(),
        billTotalVnd: (json['bill_total_vnd'] as int?) ?? 0,
        userAdvancedVnd: (json['user_advanced_vnd'] as int?) ?? 0,
        userConsumedVnd: (json['user_consumed_vnd'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'bill_id': billId,
        'title': title,
        'purchase_date': purchaseDate,
        'category_codes': categoryCodes,
        'bill_total_vnd': billTotalVnd,
        'user_advanced_vnd': userAdvancedVnd,
        'user_consumed_vnd': userConsumedVnd,
      };
}

class MonthlyStatsDto {
  final String month;
  final String? periodStart;
  final String? periodEnd;
  final String basisNote;
  final int totalSpentVnd;
  final int totalAdvancedVnd;
  final List<RecentMonthSpendDto> recentMonths;
  final List<CategorySpendDto> byCategory;
  final List<SourceBillStatsDto> sourceBills;

  const MonthlyStatsDto({
    required this.month,
    this.periodStart,
    this.periodEnd,
    this.basisNote = 'CONSUMED_SHARE_BY_PURCHASE_DATE',
    required this.totalSpentVnd,
    required this.totalAdvancedVnd,
    this.recentMonths = const [],
    this.byCategory = const [],
    this.sourceBills = const [],
  });

  factory MonthlyStatsDto.fromJson(Map<String, dynamic> json) =>
      MonthlyStatsDto(
        month: json['month'] as String,
        periodStart: json['period_start'] as String?,
        periodEnd: json['period_end'] as String?,
        basisNote: (json['basis_note'] as String?) ??
            'CONSUMED_SHARE_BY_PURCHASE_DATE',
        totalSpentVnd: (json['total_spent_vnd'] as int?) ?? 0,
        totalAdvancedVnd: (json['total_advanced_vnd'] as int?) ?? 0,
        recentMonths: ((json['recent_months'] as List?) ?? const [])
            .map((e) =>
                RecentMonthSpendDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        byCategory: ((json['by_category'] as List?) ?? const [])
            .map((e) => CategorySpendDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        sourceBills: ((json['source_bills'] as List?) ?? const [])
            .map((e) => SourceBillStatsDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'month': month,
        'period_start': periodStart,
        'period_end': periodEnd,
        'basis_note': basisNote,
        'total_spent_vnd': totalSpentVnd,
        'total_advanced_vnd': totalAdvancedVnd,
        'recent_months': recentMonths.map((e) => e.toJson()).toList(),
        'by_category': byCategory.map((e) => e.toJson()).toList(),
        'source_bills': sourceBills.map((e) => e.toJson()).toList(),
      };
}

abstract class SearchRepository {
  Future<DataEnvelope<List<ItemSearchHitDto>>> searchItems(
    ItemSearchQuery query,
  );

  /// `unit` is optional (HD07): null returns all `unit_groups` separated by unit.
  Future<DataEnvelope<PriceHistoryDto>> getPriceHistory({
    required String normalizedName,
    String? unit,
  });
}

abstract class StatsRepository {
  Future<DataEnvelope<MonthlyStatsDto>> getMonthlyStats(String yearMonth);
}
