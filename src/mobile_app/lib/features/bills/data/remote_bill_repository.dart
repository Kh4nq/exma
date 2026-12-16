import 'dart:convert';
import 'dart:io';
import '../../../core/network/api_client.dart';
import '../../../core/storage/exma_local_db.dart';
import '../domain/bill_repository.dart';

/// Account repository. ApiClient owns envelopes, auth and transport errors;
/// [AccountReadCacheStore] serves user-isolated stale reads when offline (HT-02).
class RemoteBillRepository implements BillRepository {
  final ApiClient _client;
  final AccountReadCacheStore? _cacheStore;
  final String? _userId;

  const RemoteBillRepository(
    this._client, {
    AccountReadCacheStore? cacheStore,
    String? userId,
  })  : _cacheStore = cacheStore,
        _userId = userId;

  bool get _canUseCache =>
      _cacheStore != null && _userId != null && _userId.isNotEmpty;

  String _listCacheKey(BillFilterQuery query) {
    final isDefaultVault = query.view == 'VAULT' &&
        query.fromDate == null &&
        query.toDate == null &&
        query.scope == null &&
        query.groupId == null &&
        query.participantId == null &&
        query.paymentStatus == null &&
        query.offset == 0;
    if (isDefaultVault) return 'vault:default';
    return jsonEncode(query.toJson());
  }

  bool _isOfflineError(Object error) {
    if (error is SocketException) return true;
    if (error is NetworkUncertainException) return true;
    if (error is ApiError) {
      return error.code == 'NETWORK_ERROR' || error.code == 'OFFLINE';
    }
    return false;
  }

  Future<void> _cacheBill(BillDetailDto bill, {DateTime? fetchedAt}) async {
    if (!_canUseCache) return;
    try {
      await _cacheStore!.put(
        userId: _userId!,
        entityType: 'BILL',
        entityId: bill.id,
        payload: bill.toJson(),
        version: bill.version,
        fetchedAt: fetchedAt,
      );
    } catch (_) {
      // Non-fatal in unit/widget tests where sqflite is not initialized.
    }
  }

  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(
      BillFilterQuery query) async {
    final cacheKey = _listCacheKey(query);
    try {
      final response =
          await _client.get('/bills', queryParameters: query.toJson());
      // HD03 list shape clarified with the API consumer: data.items.
      final items = response.data['items'] as List;
      final bills = items
          .map((item) => BillSummaryDto.fromJson(item as Map<String, dynamic>))
          .toList();
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'BILL_LIST',
            entityId: cacheKey,
            payload: {
              'items': bills.map((b) => b.toJson()).toList(),
            },
            version: 1,
            fetchedAt: response.serverTime,
          );
          for (final bill in bills) {
            await _cacheBill(bill, fetchedAt: response.serverTime);
          }
        } catch (_) {
          // Non-fatal if SQLite is unavailable in pure mock tests.
        }
      }
      return DataEnvelope(
        data: bills,
        fetchedAt: response.serverTime,
        isFromStaleCache: false,
      );
    } on ApiError catch (e) {
      if (_canUseCache && (e.statusCode == 403 || e.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: 'BILL_LIST',
            entityId: cacheKey,
          );
          await _cacheStore.deleteBillsForScope(
            userId: _userId,
            groupId: query.groupId,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(e)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'BILL_LIST',
            entityId: cacheKey,
          );
          if (cached != null) {
            final payload = cached['payload'] as Map<String, dynamic>;
            final rawItems = payload['items'] as List;
            return DataEnvelope(
              data: rawItems
                  .map((i) =>
                      BillSummaryDto.fromJson(i as Map<String, dynamic>))
                  .toList(),
              fetchedAt: cached['fetched_at'] as DateTime?,
              isFromStaleCache: true,
            );
          }
        } catch (_) {
          // Fall through and rethrow original network error.
        }
      }
      rethrow;
    } catch (e) {
      if (_canUseCache && _isOfflineError(e)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'BILL_LIST',
            entityId: cacheKey,
          );
          if (cached != null) {
            final payload = cached['payload'] as Map<String, dynamic>;
            final rawItems = payload['items'] as List;
            return DataEnvelope(
              data: rawItems
                  .map((i) =>
                      BillSummaryDto.fromJson(i as Map<String, dynamic>))
                  .toList(),
              fetchedAt: cached['fetched_at'] as DateTime?,
              isFromStaleCache: true,
            );
          }
        } catch (_) {
          // Fall through and rethrow original network error.
        }
      }
      rethrow;
    }
  }

  @override
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId) async {
    try {
      final response = await _client.get('/bills/$billId');
      final detail = BillDetailDto.fromJson(response.data);
      await _cacheBill(detail, fetchedAt: response.serverTime);
      return DataEnvelope(
        data: detail,
        fetchedAt: response.serverTime,
        isFromStaleCache: false,
      );
    } on ApiError catch (e) {
      if (_canUseCache && (e.statusCode == 403 || e.statusCode == 404)) {
        try {
          await _cacheStore!.deleteBillEverywhere(
            userId: _userId!,
            billId: billId,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(e)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'BILL',
            entityId: billId,
          );
          if (cached != null) {
            final payload = cached['payload'] as Map<String, dynamic>;
            return DataEnvelope(
              data: BillDetailDto.fromJson(payload),
              fetchedAt: cached['fetched_at'] as DateTime?,
              isFromStaleCache: true,
            );
          }
        } catch (_) {}
      }
      rethrow;
    } catch (e) {
      if (_canUseCache && _isOfflineError(e)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'BILL',
            entityId: billId,
          );
          if (cached != null) {
            final payload = cached['payload'] as Map<String, dynamic>;
            return DataEnvelope(
              data: BillDetailDto.fromJson(payload),
              fetchedAt: cached['fetched_at'] as DateTime?,
              isFromStaleCache: true,
            );
          }
        } catch (_) {
          // Fall through and rethrow original network error.
        }
      }
      rethrow;
    }
  }

  @override
  Future<BillDetailDto> createDraft(CreateBillInput input,
      {required String idempotencyKey}) async {
    final response = await _client.post('/bills',
        body: input.toJson(), idempotencyKey: idempotencyKey);
    final detail = BillDetailDto.fromJson(response.data);
    await _cacheBill(detail, fetchedAt: response.serverTime);
    return detail;
  }

  @override
  Future<BillDetailDto> updateDraft(String billId, UpdateBillInput input,
      {required String idempotencyKey}) async {
    final response = await _client.put('/bills/$billId',
        body: input.toJson(), idempotencyKey: idempotencyKey);
    final detail = BillDetailDto.fromJson(response.data);
    await _cacheBill(detail, fetchedAt: response.serverTime);
    return detail;
  }

  Future<BillDetailDto> _postVersion(
      String path, int expectedVersion, String idempotencyKey,
      {String? reason}) async {
    final response = await _client.post(path,
        body: {
          'expected_version': expectedVersion,
          if (reason != null) 'reason': reason
        },
        idempotencyKey: idempotencyKey);
    final detail = BillDetailDto.fromJson(response.data);
    await _cacheBill(detail, fetchedAt: response.serverTime);
    return detail;
  }

  @override
  Future<BillDetailDto> confirmBill(String billId,
          {required int expectedVersion, required String idempotencyKey}) =>
      _postVersion('/bills/$billId/confirm', expectedVersion, idempotencyKey);

  @override
  Future<BillDetailDto> trashDraft(String billId,
          {required int expectedVersion, required String idempotencyKey}) =>
      _postVersion('/bills/$billId/trash', expectedVersion, idempotencyKey);

  @override
  Future<BillDetailDto> restoreDraft(String billId,
          {required int expectedVersion, required String idempotencyKey}) =>
      _postVersion('/bills/$billId/restore', expectedVersion, idempotencyKey);

  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) async {
    final response = await _client.get('/bills/$billId/cancel-preview');
    return CancelPreviewDto.fromJson(response.data);
  }

  @override
  Future<BillDetailDto> cancelBill(String billId,
          {required int expectedVersion,
          required String reason,
          required String idempotencyKey}) =>
      _postVersion('/bills/$billId/cancel', expectedVersion, idempotencyKey,
          reason: reason);
}
