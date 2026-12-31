import 'package:uuid/uuid.dart';
import '../../bills/domain/bill_repository.dart';
import '../data/guest_sync_store.dart';
import '../domain/guest_sync_models.dart';

/// Exports local guest `PERSONAL` bills to an authenticated account with
/// persisted per-bill idempotency keys and resume checkpoints (`DP15C`).
///
/// Guarantees:
/// - Never exports `DIRECT`, `CANCELLED`, or `TRASHED` guest bills.
/// - Never modifies or deletes any `guest_*` local SQLite records.
/// - Isolates sync checkpoints and prompt decisions per `targetUserId`.
/// - Stops safely if the active session changes mid-sync.
class GuestSyncService {
  static const _pageSize = 200;

  final BillRepository _guestBillRepository;
  final GuestSyncStore _syncStore;
  final Uuid _uuid;

  const GuestSyncService({
    required BillRepository guestBillRepository,
    required GuestSyncStore syncStore,
    Uuid uuid = const Uuid(),
  })  : _guestBillRepository = guestBillRepository,
        _syncStore = syncStore,
        _uuid = uuid;

  Future<List<BillDetailDto>> _loadActiveGuestBills() async {
    final results = <BillDetailDto>[];
    var offset = 0;
    while (true) {
      final page = await _guestBillRepository.listBills(
        BillFilterQuery(
          view: 'VAULT',
          limit: _pageSize,
          offset: offset,
        ),
      );
      final items = page.data;
      if (items.isEmpty) break;
      results.addAll(items);
      if (items.length < _pageSize) break;
      offset += items.length;
    }
    return results;
  }

  Future<GuestSyncPlan> inspectForUser(String targetUserId) async {
    final activeBills = await _loadActiveGuestBills();
    final existingRecords = await _syncStore.listRecordsForUser(targetUserId);
    final promptDecision = await _syncStore.getPromptDecision(targetUserId);

    final pendingPersonal = <BillDetailDto>[];
    var alreadySyncedPersonal = 0;
    var localDirect = 0;

    for (final bill in activeBills) {
      if (bill.status != BillStatus.draft &&
          bill.status != BillStatus.confirmed) {
        continue;
      }
      if (bill.scope == BillScopeType.direct) {
        localDirect++;
        continue;
      }
      if (bill.scope != BillScopeType.personal) continue;

      final record = existingRecords[bill.id];
      if (record?.status == GuestSyncRecordStatus.synced) {
        alreadySyncedPersonal++;
      } else {
        pendingPersonal.add(bill);
      }
    }

    pendingPersonal.sort((a, b) {
      final byDate = a.purchaseDate.compareTo(b.purchaseDate);
      if (byDate != 0) return byDate;
      return a.id.compareTo(b.id);
    });

    return GuestSyncPlan(
      targetUserId: targetUserId,
      pendingPersonalBills: pendingPersonal,
      alreadySyncedPersonalCount: alreadySyncedPersonal,
      localDirectBillCount: localDirect,
      promptDecision: promptDecision,
    );
  }

  Future<void> declineForUser(String targetUserId) =>
      _syncStore.setPromptDecision(
        targetUserId,
        GuestSyncPromptDecision.declined,
      );

  CreateBillInput _toPersonalCreateInput(
    BillDetailDto bill,
    String targetUserId,
  ) =>
      CreateBillInput(
        title: bill.title,
        merchantName: bill.merchantName,
        purchaseDate: bill.purchaseDate,
        scope: BillScopeType.personal.toJson(),
        groupId: null,
        payerId: targetUserId,
        discountVnd: bill.discountVnd,
        extraFeeVnd: bill.extraFeeVnd,
        currencyCode: bill.currencyCode,
        exchangeRateToVnd: bill.exchangeRateToVnd,
        items: [
          for (final item in bill.items)
            BillItemInput(
              name: item.name,
              unit: item.unit,
              unitPriceVnd: item.unitPriceVnd,
              quantity: item.quantity,
              categoryCode: item.categoryCode,
              beneficiaryIds: [targetUserId],
              splitMode: 'EQUAL',
            ),
        ],
      );

  bool _isNetworkFailure(Object error) {
    if (error is NetworkUncertainException) return true;
    if (error is ApiError) {
      return error.code == 'NETWORK_ERROR' || error.code == 'OFFLINE';
    }
    return false;
  }

  bool _isSessionChanged(Object error) =>
      error is ApiError && error.code == 'SESSION_CHANGED';

  String _describeError(Object error) {
    if (error is ApiError) return error.message;
    if (error is NetworkUncertainException) return error.message;
    return 'Không thể đồng bộ hóa đơn khách lúc này. Vui lòng thử lại.';
  }

  Future<GuestSyncResult> syncPendingPersonalBills({
    required String targetUserId,
    required BillRepository remoteBillRepository,
    required bool Function() isSessionStillValid,
    void Function(int processed, int total)? onProgress,
  }) async {
    if (!isSessionStillValid()) {
      return GuestSyncResult(
        targetUserId: targetUserId,
        cancelledBySessionChange: true,
      );
    }

    final plan = await inspectForUser(targetUserId);
    if (!isSessionStillValid()) {
      return GuestSyncResult(
        targetUserId: targetUserId,
        alreadySyncedCount: plan.alreadySyncedPersonalCount,
        keptDirectCount: plan.localDirectBillCount,
        cancelledBySessionChange: true,
      );
    }

    final bills = plan.pendingPersonalBills;
    if (bills.isEmpty) {
      if (plan.alreadySyncedPersonalCount > 0) {
        await _syncStore.setPromptDecision(
          targetUserId,
          GuestSyncPromptDecision.completed,
        );
      }
      return GuestSyncResult(
        targetUserId: targetUserId,
        alreadySyncedCount: plan.alreadySyncedPersonalCount,
        keptDirectCount: plan.localDirectBillCount,
      );
    }

    final outcomes = <GuestSyncItemOutcome>[];
    var syncedCount = 0;
    var alreadySyncedCount = plan.alreadySyncedPersonalCount;
    var failedCount = 0;
    var cancelledBySessionChange = false;
    var stoppedEarlyByNetwork = false;
    String? firstErrorMessage;

    for (var i = 0; i < bills.length; i++) {
      if (!isSessionStillValid()) {
        cancelledBySessionChange = true;
        break;
      }

      final bill = bills[i];
      // Persist deterministic idempotency keys BEFORE sending any network request.
      final record = await _syncStore.ensurePendingRecord(
        guestBillId: bill.id,
        targetUserId: targetUserId,
        createIdempotencyKey: _uuid.v4(),
        confirmIdempotencyKey: _uuid.v4(),
      );
      if (!isSessionStillValid()) {
        cancelledBySessionChange = true;
        break;
      }

      if (record.status == GuestSyncRecordStatus.synced) {
        alreadySyncedCount++;
        outcomes.add(
          GuestSyncItemOutcome(
            guestBillId: bill.id,
            title: bill.title,
            remoteBillId: record.remoteBillId,
            succeeded: true,
            skippedBecauseAlreadySynced: true,
          ),
        );
        onProgress?.call(i + 1, bills.length);
        continue;
      }

      var currentRemoteBillId = record.remoteBillId;
      try {
        String remoteBillId;
        int remoteVersion;
        var remoteAlreadyConfirmed = false;

        if (record.status == GuestSyncRecordStatus.draftCreated &&
            record.remoteBillId != null &&
            record.remoteBillId!.isNotEmpty) {
          remoteBillId = record.remoteBillId!;
          remoteVersion = record.remoteVersion ?? 1;
        } else {
          final created = await remoteBillRepository.createDraft(
            _toPersonalCreateInput(bill, targetUserId),
            idempotencyKey: record.createIdempotencyKey,
          );
          currentRemoteBillId = created.id;
          if (!isSessionStillValid()) {
            // Still persist the remote state for targetUserId so a future
            // login into the same account avoids duplicates or phantom prompts.
            if (bill.status == BillStatus.draft ||
                created.status == BillStatus.confirmed) {
              await _syncStore.markSynced(
                guestBillId: bill.id,
                targetUserId: targetUserId,
                remoteBillId: created.id,
                remoteVersion: created.version,
              );
            } else {
              await _syncStore.markDraftCreated(
                guestBillId: bill.id,
                targetUserId: targetUserId,
                remoteBillId: created.id,
                remoteVersion: created.version,
              );
            }
            cancelledBySessionChange = true;
            break;
          }
          remoteBillId = created.id;
          remoteVersion = created.version;
          remoteAlreadyConfirmed = created.status == BillStatus.confirmed;

          if (bill.status == BillStatus.draft || remoteAlreadyConfirmed) {
            await _syncStore.markSynced(
              guestBillId: bill.id,
              targetUserId: targetUserId,
              remoteBillId: remoteBillId,
              remoteVersion: remoteVersion,
            );
            if (!isSessionStillValid()) {
              cancelledBySessionChange = true;
              break;
            }
            syncedCount++;
            outcomes.add(
              GuestSyncItemOutcome(
                guestBillId: bill.id,
                title: bill.title,
                remoteBillId: remoteBillId,
                succeeded: true,
              ),
            );
            onProgress?.call(i + 1, bills.length);
            continue;
          }

          await _syncStore.markDraftCreated(
            guestBillId: bill.id,
            targetUserId: targetUserId,
            remoteBillId: remoteBillId,
            remoteVersion: remoteVersion,
          );
          if (!isSessionStillValid()) {
            cancelledBySessionChange = true;
            break;
          }
        }

        if (bill.status == BillStatus.confirmed) {
          if (!isSessionStillValid()) {
            cancelledBySessionChange = true;
            break;
          }
          try {
            final confirmed = await remoteBillRepository.confirmBill(
              remoteBillId,
              expectedVersion: remoteVersion,
              idempotencyKey: record.confirmIdempotencyKey,
            );
            remoteVersion = confirmed.version;
          } on ApiError catch (e) {
            if (_isSessionChanged(e) || !isSessionStillValid()) {
              cancelledBySessionChange = true;
              break;
            }
            if (e.statusCode == 409 || e.code == 'BILL_ALREADY_CONFIRMED') {
              final remoteDetail =
                  await remoteBillRepository.getBillDetail(remoteBillId);
              if (remoteDetail.data.status != BillStatus.confirmed) {
                rethrow;
              }
              remoteVersion = remoteDetail.data.version;
            } else {
              rethrow;
            }
          }
        }

        await _syncStore.markSynced(
          guestBillId: bill.id,
          targetUserId: targetUserId,
          remoteBillId: remoteBillId,
          remoteVersion: remoteVersion,
        );
        if (!isSessionStillValid()) {
          cancelledBySessionChange = true;
          break;
        }
        syncedCount++;
        outcomes.add(
          GuestSyncItemOutcome(
            guestBillId: bill.id,
            title: bill.title,
            remoteBillId: remoteBillId,
            succeeded: true,
          ),
        );
        onProgress?.call(i + 1, bills.length);
      } catch (e) {
        if (_isSessionChanged(e) || !isSessionStillValid()) {
          cancelledBySessionChange = true;
          break;
        }
        final message = _describeError(e);
        firstErrorMessage ??= message;
        await _syncStore.markAttemptError(
          guestBillId: bill.id,
          targetUserId: targetUserId,
          errorMessage: message,
        );
        if (!isSessionStillValid()) {
          cancelledBySessionChange = true;
          break;
        }
        failedCount++;
        outcomes.add(
          GuestSyncItemOutcome(
            guestBillId: bill.id,
            title: bill.title,
            remoteBillId: currentRemoteBillId,
            succeeded: false,
            errorMessage: message,
          ),
        );
        onProgress?.call(i + 1, bills.length);
        if (_isNetworkFailure(e)) {
          stoppedEarlyByNetwork = true;
          break;
        }
      }
    }

    final processedAll = outcomes.length == bills.length;
    if (!cancelledBySessionChange &&
        !stoppedEarlyByNetwork &&
        failedCount == 0 &&
        processedAll &&
        isSessionStillValid()) {
      await _syncStore.setPromptDecision(
        targetUserId,
        GuestSyncPromptDecision.completed,
      );
    }

    return GuestSyncResult(
      targetUserId: targetUserId,
      syncedCount: syncedCount,
      alreadySyncedCount: alreadySyncedCount,
      failedCount: failedCount,
      keptDirectCount: plan.localDirectBillCount,
      cancelledBySessionChange: cancelledBySessionChange,
      outcomes: outcomes,
      errorMessage: firstErrorMessage,
    );
  }
}
