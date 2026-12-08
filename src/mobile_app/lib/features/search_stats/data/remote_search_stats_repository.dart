import 'dart:convert';
import 'dart:io';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../../shared/data_envelope.dart';
import '../domain/search_stats_repository.dart';

/// Account REST implementation of [SearchRepository] and [StatsRepository]
/// with user-isolated [AccountReadCacheStore] offline fallback (FE7 / HD07).
class RemoteSearchStatsRepository implements SearchRepository, StatsRepository {
  final ApiClient _client;
  final AccountReadCacheStore? _cacheStore;
  final String? _userId;

  const RemoteSearchStatsRepository(
    this._client, {
    AccountReadCacheStore? cacheStore,
    String? userId,
  })  : _cacheStore = cacheStore,
        _userId = userId;

  bool get _canUseCache =>
      _cacheStore != null && _userId != null && _userId.isNotEmpty;

  bool _isOfflineError(Object error) {
    if (error is SocketException) return true;
    if (error is NetworkUncertainException) return true;
    if (error is ApiError) {
      return error.code == 'NETWORK_ERROR' || error.code == 'OFFLINE';
    }
    return false;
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

    final params = query.toQueryParameters();
    final cacheKey = jsonEncode(params);

    try {
      final res = await _client.get('/items/search', queryParameters: params);
      final rawItems = (res.data['items'] as List?) ?? const [];
      final items = rawItems
          .map((e) => ItemSearchHitDto.fromJson(e as Map<String, dynamic>))
          .toList();
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'ITEM_SEARCH',
            entityId: cacheKey,
            payload: {'items': items.map((e) => e.toJson()).toList()},
            version: 1,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: items, fetchedAt: res.serverTime);
    } on ApiError catch (error) {
      if (_canUseCache && (error.statusCode == 403 || error.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: 'ITEM_SEARCH',
            entityId: cacheKey,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedSearch(cacheKey);
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedSearch(cacheKey);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<List<ItemSearchHitDto>>?> _readCachedSearch(
    String cacheKey,
  ) async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'ITEM_SEARCH',
        entityId: cacheKey,
      );
      if (cached == null) return null;
      final payload = cached['payload'] as Map<String, dynamic>;
      final items = ((payload['items'] as List?) ?? const [])
          .map(
            (e) => ItemSearchHitDto.fromJson(e as Map<String, dynamic>),
          )
          .toList();
      return DataEnvelope(
        data: items,
        isFromStaleCache: true,
        fetchedAt: cached['fetched_at'] as DateTime?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DataEnvelope<PriceHistoryDto>> getPriceHistory({
    required String normalizedName,
    String? unit,
  }) async {
    final params = <String, dynamic>{
      'normalized_name': normalizedName,
      if (unit != null && unit.isNotEmpty) 'unit': unit,
    };
    final cacheKey = '$normalizedName|${unit ?? '*'}';

    try {
      final res =
          await _client.get('/items/price-history', queryParameters: params);
      final dto = PriceHistoryDto.fromJson(res.data);
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'PRICE_HISTORY',
            entityId: cacheKey,
            payload: dto.toJson(),
            version: 1,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: dto, fetchedAt: res.serverTime);
    } on ApiError catch (error) {
      if (_canUseCache && (error.statusCode == 403 || error.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: 'PRICE_HISTORY',
            entityId: cacheKey,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedPriceHistory(cacheKey);
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedPriceHistory(cacheKey);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<PriceHistoryDto>?> _readCachedPriceHistory(
    String cacheKey,
  ) async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'PRICE_HISTORY',
        entityId: cacheKey,
      );
      if (cached == null) return null;
      return DataEnvelope(
        data: PriceHistoryDto.fromJson(
          cached['payload'] as Map<String, dynamic>,
        ),
        isFromStaleCache: true,
        fetchedAt: cached['fetched_at'] as DateTime?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DataEnvelope<MonthlyStatsDto>> getMonthlyStats(
    String yearMonth,
  ) async {
    try {
      final res = await _client.get(
        '/stats/monthly',
        queryParameters: {'month': yearMonth},
      );
      final dto = MonthlyStatsDto.fromJson(res.data);
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'MONTHLY_STATS',
            entityId: yearMonth,
            payload: dto.toJson(),
            version: 1,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: dto, fetchedAt: res.serverTime);
    } on ApiError catch (error) {
      if (_canUseCache && (error.statusCode == 403 || error.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: 'MONTHLY_STATS',
            entityId: yearMonth,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedMonthlyStats(yearMonth);
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedMonthlyStats(yearMonth);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<MonthlyStatsDto>?> _readCachedMonthlyStats(
    String yearMonth,
  ) async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'MONTHLY_STATS',
        entityId: yearMonth,
      );
      if (cached == null) return null;
      return DataEnvelope(
        data: MonthlyStatsDto.fromJson(
          cached['payload'] as Map<String, dynamic>,
        ),
        isFromStaleCache: true,
        fetchedAt: cached['fetched_at'] as DateTime?,
      );
    } catch (_) {
      return null;
    }
  }
}
