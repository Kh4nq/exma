import '../../bills/domain/bill_models.dart';

/// Persisted lifecycle status of exporting one guest `PERSONAL` bill to an
/// authenticated account (`DP15C`).
enum GuestSyncRecordStatus {
  pending,
  draftCreated,
  synced;

  String toWire() {
    switch (this) {
      case GuestSyncRecordStatus.pending:
        return 'PENDING';
      case GuestSyncRecordStatus.draftCreated:
        return 'DRAFT_CREATED';
      case GuestSyncRecordStatus.synced:
        return 'SYNCED';
    }
  }

  static GuestSyncRecordStatus fromWire(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'DRAFT_CREATED':
        return GuestSyncRecordStatus.draftCreated;
      case 'SYNCED':
        return GuestSyncRecordStatus.synced;
      default:
        return GuestSyncRecordStatus.pending;
    }
  }
}

/// Per-target-account decision for the one-time post-login guest sync prompt.
enum GuestSyncPromptDecision {
  none,
  declined,
  completed;

  String toWire() {
    switch (this) {
      case GuestSyncPromptDecision.none:
        return 'NONE';
      case GuestSyncPromptDecision.declined:
        return 'DECLINED';
      case GuestSyncPromptDecision.completed:
        return 'COMPLETED';
    }
  }

  static GuestSyncPromptDecision fromWire(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'DECLINED':
        return GuestSyncPromptDecision.declined;
      case 'COMPLETED':
        return GuestSyncPromptDecision.completed;
      default:
        return GuestSyncPromptDecision.none;
    }
  }
}

/// Persisted idempotency & resume checkpoint for exporting one guest bill to
/// one specific authenticated account (`(guest_bill_id, target_user_id)`).
class GuestSyncRecord {
  final String guestBillId;
  final String targetUserId;
  final String createIdempotencyKey;
  final String confirmIdempotencyKey;
  final String? remoteBillId;
  final int? remoteVersion;
  final GuestSyncRecordStatus status;
  final String? lastError;
  final DateTime updatedAt;

  const GuestSyncRecord({
    required this.guestBillId,
    required this.targetUserId,
    required this.createIdempotencyKey,
    required this.confirmIdempotencyKey,
    this.remoteBillId,
    this.remoteVersion,
    required this.status,
    this.lastError,
    required this.updatedAt,
  });

  GuestSyncRecord copyWith({
    String? remoteBillId,
    int? remoteVersion,
    GuestSyncRecordStatus? status,
    String? lastError,
    bool clearError = false,
    DateTime? updatedAt,
  }) =>
      GuestSyncRecord(
        guestBillId: guestBillId,
        targetUserId: targetUserId,
        createIdempotencyKey: createIdempotencyKey,
        confirmIdempotencyKey: confirmIdempotencyKey,
        remoteBillId: remoteBillId ?? this.remoteBillId,
        remoteVersion: remoteVersion ?? this.remoteVersion,
        status: status ?? this.status,
        lastError: clearError ? null : (lastError ?? this.lastError),
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// Summary of local guest bills eligible for export to [targetUserId].
class GuestSyncPlan {
  final String targetUserId;
  final List<BillDetailDto> pendingPersonalBills;
  final int alreadySyncedPersonalCount;
  final int localDirectBillCount;
  final GuestSyncPromptDecision promptDecision;

  const GuestSyncPlan({
    required this.targetUserId,
    this.pendingPersonalBills = const [],
    this.alreadySyncedPersonalCount = 0,
    this.localDirectBillCount = 0,
    this.promptDecision = GuestSyncPromptDecision.none,
  });

  bool get hasPendingPersonal => pendingPersonalBills.isNotEmpty;

  /// Only auto-prompt when there is at least one un-synced `PERSONAL` bill
  /// and this target account has not previously declined or completed sync.
  bool get shouldAutoPrompt =>
      hasPendingPersonal && promptDecision == GuestSyncPromptDecision.none;
}

/// Per-bill outcome reported by [GuestSyncService.syncPendingPersonalBills].
class GuestSyncItemOutcome {
  final String guestBillId;
  final String title;
  final String? remoteBillId;
  final bool succeeded;
  final String? errorMessage;
  final bool skippedBecauseAlreadySynced;

  const GuestSyncItemOutcome({
    required this.guestBillId,
    required this.title,
    this.remoteBillId,
    required this.succeeded,
    this.errorMessage,
    this.skippedBecauseAlreadySynced = false,
  });
}

/// Aggregate result returned after a guest sync run.
class GuestSyncResult {
  final String targetUserId;
  final int syncedCount;
  final int alreadySyncedCount;
  final int failedCount;
  final int keptDirectCount;
  final bool cancelledBySessionChange;
  final List<GuestSyncItemOutcome> outcomes;
  final String? errorMessage;

  const GuestSyncResult({
    required this.targetUserId,
    this.syncedCount = 0,
    this.alreadySyncedCount = 0,
    this.failedCount = 0,
    this.keptDirectCount = 0,
    this.cancelledBySessionChange = false,
    this.outcomes = const [],
    this.errorMessage,
  });

  bool get isComplete => failedCount == 0 && !cancelledBySessionChange;
}
