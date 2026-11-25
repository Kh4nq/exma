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
}

class MonthlyStatsDto {
  final String month;
  final int totalSpentVnd;
  final int totalAdvancedVnd;

  const MonthlyStatsDto({
    required this.month,
    required this.totalSpentVnd,
    required this.totalAdvancedVnd,
  });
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
