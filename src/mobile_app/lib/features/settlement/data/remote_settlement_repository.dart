import 'dart:io';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../../shared/data_envelope.dart';
import '../domain/settlement_models.dart';
import '../domain/settlement_repository.dart';

/// Account REST implementation of [SettlementRepository] (FE4 / FE5 / HD06).
/// Offline read cache is read-only and never used to issue settlements.
class RemoteSettlementRepository implements SettlementRepository {
  final ApiClient _client;
  final AccountReadCacheStore? _cacheStore;
  final String? _userId;

  const RemoteSettlementRepository(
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
  Future<DataEnvelope<DebtsSummaryDto>> getDebtsSummary({
    String scope = 'PERSONAL',
    String? groupId,
    String? counterpartyId,
  }) async {
    final normalizedScope = scope.toUpperCase();
    final cacheKey =
        '$normalizedScope|${groupId ?? ''}|${counterpartyId ?? ''}';
    try {
      final res = await _client.get(
        '/debts/summary',
        queryParameters: {
          'scope': normalizedScope,
          if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
          if (counterpartyId != null && counterpartyId.isNotEmpty)
            'counterparty_id': counterpartyId,
        },
      );
      final dto = DebtsSummaryDto.fromJson(res.data);
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'DEBTS_SUMMARY',
            entityId: cacheKey,
            payload: dto.toJson(),
            version: 1,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: dto, fetchedAt: res.serverTime);
    } on ApiError catch (e) {
      if (_canUseCache && (e.statusCode == 403 || e.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: 'DEBTS_SUMMARY',
            entityId: cacheKey,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(e)) {
        final cached = await _readCachedSummary(cacheKey);
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedSummary(cacheKey);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<DebtsSummaryDto>?> _readCachedSummary(
    String cacheKey,
  ) async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'DEBTS_SUMMARY',
        entityId: cacheKey,
      );
      if (cached == null) return null;
      return DataEnvelope(
        data: DebtsSummaryDto.fromJson(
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
  Future<SettlementPreviewDto> previewSettlement({
    required String scope,
    String? groupId,
    String? counterpartyId,
    List<String>? billIds,
    List<String>? obligationIds,
  }) async {
    final res = await _client.post(
      '/settlements/preview',
      body: {
        'scope': scope.toUpperCase(),
        'group_id': groupId,
        'counterparty_id': counterpartyId,
        if (billIds != null) 'bill_ids': billIds,
        if (obligationIds != null) 'obligation_ids': obligationIds,
      },
    );
    return SettlementPreviewDto.fromJson(res.data);
  }

  @override
  Future<SettlementBatchDto> issueSettlement({
    required String scope,
    String? groupId,
    String? counterpartyId,
    List<SourceSnapshotDto>? sourceSnapshots,
    List<String>? billIds,
    List<String>? obligationIds,
    required String idempotencyKey,
  }) async {
    final res = await _client.post(
      '/settlements',
      idempotencyKey: idempotencyKey,
      body: {
        'scope': scope.toUpperCase(),
        'group_id': groupId,
        'counterparty_id': counterpartyId,
        if (sourceSnapshots != null)
          'source_snapshots': sourceSnapshots.map((s) => s.toJson()).toList(),
        if (billIds != null) 'bill_ids': billIds,
        if (obligationIds != null) 'obligation_ids': obligationIds,
      },
    );
    return SettlementBatchDto.fromJson(res.data);
  }

  @override
  Future<DataEnvelope<List<SettlementBatchDto>>> listBatches() async {
    final res = await _client.get('/settlements');
    final raw = (res.data['items'] as List?) ?? const [];
    final items = raw
        .map((e) => SettlementBatchDto.fromJson(e as Map<String, dynamic>))
        .toList();
    return DataEnvelope(data: items, fetchedAt: res.serverTime);
  }

  @override
  Future<DataEnvelope<SettlementBatchDto>> getBatch(String batchId) async {
    try {
      final res = await _client.get('/settlements/$batchId');
      final dto = SettlementBatchDto.fromJson(res.data);
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'SETTLEMENT_BATCH',
            entityId: batchId,
            payload: dto.toJson(),
            version: dto.version,
            fetchedAt: res.serverTime,
          );
        } catch (_) {}
      }
      return DataEnvelope(data: dto, fetchedAt: res.serverTime);
    } on ApiError catch (e) {
      if (_canUseCache && (e.statusCode == 403 || e.statusCode == 404)) {
        try {
          await _cacheStore!.delete(
            userId: _userId!,
            entityType: 'SETTLEMENT_BATCH',
            entityId: batchId,
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(e)) {
        final cached = await _readCachedBatch(batchId);
        if (cached != null) return cached;
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        final cached = await _readCachedBatch(batchId);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<DataEnvelope<SettlementBatchDto>?> _readCachedBatch(
    String batchId,
  ) async {
    try {
      final cached = await _cacheStore!.get(
        userId: _userId!,
        entityType: 'SETTLEMENT_BATCH',
        entityId: batchId,
      );
      if (cached == null) return null;
      return DataEnvelope(
        data: SettlementBatchDto.fromJson(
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
  Future<DataEnvelope<TransferDetailDto>> getTransferDetail(
    String transferId,
  ) async {
    final res = await _client.get('/transfers/$transferId');
    return DataEnvelope(
      data: TransferDetailDto.fromJson(res.data),
      fetchedAt: res.serverTime,
    );
  }

  @override
  Future<SettlementBatchDto> reportPaid(
    String transferId, {
    required int expectedVersion,
    String? note,
    required String idempotencyKey,
  }) async {
    final trimmed = note?.trim();
    final res = await _client.post(
      '/transfers/$transferId/report-paid',
      idempotencyKey: idempotencyKey,
      body: {
        'expected_version': expectedVersion,
        if (trimmed != null && trimmed.isNotEmpty) 'note': trimmed,
      },
    );
    return SettlementBatchDto.fromJson(res.data);
  }

  @override
  Future<SettlementBatchDto> disputeTransfer(
    String transferId, {
    required int expectedVersion,
    String? reason,
    required String idempotencyKey,
  }) async {
    final trimmed = reason?.trim();
    final res = await _client.post(
      '/transfers/$transferId/dispute',
      idempotencyKey: idempotencyKey,
      body: {
        'expected_version': expectedVersion,
        if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      },
    );
    return SettlementBatchDto.fromJson(res.data);
  }

  @override
  Future<SettlementBatchDto> confirmReceived(
    String transferId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    final res = await _client.post(
      '/transfers/$transferId/confirm-received',
      idempotencyKey: idempotencyKey,
      body: {'expected_version': expectedVersion},
    );
    return SettlementBatchDto.fromJson(res.data);
  }
}

/// Account REST implementation of [PaymentProfileRepository] (FE5 / HD06 §3.4).
/// `PUT /users/me/payment-profile` never sends `qr_storage_key` so updating
/// bank details preserves existing QR images and prevents Path Traversal.
class RemotePaymentProfileRepository implements PaymentProfileRepository {
  final ApiClient _client;
  final AccountReadCacheStore? _cacheStore;
  final String? _userId;

  const RemotePaymentProfileRepository(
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
  Future<DataEnvelope<PaymentProfileDto>> getMyPaymentProfile() async {
    try {
      final res = await _client.get('/users/me/payment-profile');
      final dto = PaymentProfileDto.fromJson(res.data);
      if (_canUseCache) {
        try {
          await _cacheStore!.put(
            userId: _userId!,
            entityType: 'PAYMENT_PROFILE',
            entityId: 'me',
            payload: dto.toJson(),
            version: dto.version,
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
            entityType: 'PAYMENT_PROFILE',
            entityId: 'me',
          );
        } catch (_) {}
      }
      if (_canUseCache && _isOfflineError(error)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'PAYMENT_PROFILE',
            entityId: 'me',
          );
          if (cached != null) {
            return DataEnvelope(
              data: PaymentProfileDto.fromJson(
                cached['payload'] as Map<String, dynamic>,
              ),
              isFromStaleCache: true,
              fetchedAt: cached['fetched_at'] as DateTime?,
            );
          }
        } catch (_) {}
      }
      rethrow;
    } catch (error) {
      if (_canUseCache && _isOfflineError(error)) {
        try {
          final cached = await _cacheStore!.get(
            userId: _userId!,
            entityType: 'PAYMENT_PROFILE',
            entityId: 'me',
          );
          if (cached != null) {
            return DataEnvelope(
              data: PaymentProfileDto.fromJson(
                cached['payload'] as Map<String, dynamic>,
              ),
              isFromStaleCache: true,
              fetchedAt: cached['fetched_at'] as DateTime?,
            );
          }
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<PaymentProfileDto> updateMyPaymentProfile({
    required int expectedVersion,
    String? bankName,
    String? accountHolder,
    String? accountNumber,
    required String idempotencyKey,
  }) async {
    final cleanNumber = accountNumber?.replaceAll(RegExp(r'\s+'), '');
    final res = await _client.put(
      '/users/me/payment-profile',
      idempotencyKey: idempotencyKey,
      body: {
        'expected_version': expectedVersion,
        'bank_name': bankName?.trim(),
        'account_holder': accountHolder?.trim(),
        'account_number':
            (cleanNumber != null && cleanNumber.isEmpty) ? null : cleanNumber,
      },
    );
    return PaymentProfileDto.fromJson(res.data);
  }

  @override
  Future<PaymentProfileDto> uploadMyQrImage({
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
    String? idempotencyKey,
  }) async {
    final res = await _client.postMultipart(
      '/users/me/payment-profile/qr',
      fileField: 'file',
      filePath: filePath,
      fileBytes: fileBytes,
      fileName: fileName,
      idempotencyKey: idempotencyKey,
    );
    return PaymentProfileDto.fromJson(res.data);
  }

  @override
  Future<PaymentProfileDto> deleteMyQrImage({String? idempotencyKey}) async {
    final res = await _client.delete(
      '/users/me/payment-profile/qr',
      idempotencyKey: idempotencyKey,
    );
    return PaymentProfileDto.fromJson(res.data);
  }

  @override
  Future<List<int>> getMyQrBytes() {
    return _client.getBytes('/users/me/payment-profile/qr');
  }

  @override
  Future<List<int>> getTransferRecipientQrBytes(String transferId) {
    return _client.getBytes('/transfers/$transferId/recipient-qr');
  }
}
