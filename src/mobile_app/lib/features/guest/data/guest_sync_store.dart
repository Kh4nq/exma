import 'package:sqflite/sqflite.dart';
import '../../../core/storage/exma_local_db.dart';
import '../domain/guest_sync_models.dart';

/// Persistence boundary for `DP15C` guest-to-account sync checkpoints and
/// per-account prompt decisions. Never modifies or deletes `guest_*` bill data.
abstract class GuestSyncStore {
  Future<GuestSyncPromptDecision> getPromptDecision(String targetUserId);

  Future<void> setPromptDecision(
    String targetUserId,
    GuestSyncPromptDecision decision,
  );

  Future<Map<String, GuestSyncRecord>> listRecordsForUser(String targetUserId);

  /// Inserts a new `PENDING` record with fixed idempotency keys ONLY if no
  /// record exists yet for `(guestBillId, targetUserId)`. Returns the existing
  /// record unchanged on retry so keys and remote checkpoints are never lost.
  Future<GuestSyncRecord> ensurePendingRecord({
    required String guestBillId,
    required String targetUserId,
    required String createIdempotencyKey,
    required String confirmIdempotencyKey,
  });

  Future<void> markDraftCreated({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  });

  Future<void> markSynced({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  });

  /// Stores the latest error message without altering status, remote bill ID,
  /// remote version, or idempotency keys.
  Future<void> markAttemptError({
    required String guestBillId,
    required String targetUserId,
    required String errorMessage,
  });
}

/// SQLite-backed [GuestSyncStore] using `guest_sync_records` and
/// `guest_sync_prompt_state` inside `exma_local.db` (schema v6).
class SqliteGuestSyncStore implements GuestSyncStore {
  final ExmaLocalDb _localDb;

  const SqliteGuestSyncStore(this._localDb);

  GuestSyncRecord _rowToRecord(Map<String, Object?> row) => GuestSyncRecord(
        guestBillId: row['guest_bill_id'] as String,
        targetUserId: row['target_user_id'] as String,
        createIdempotencyKey: row['create_idempotency_key'] as String,
        confirmIdempotencyKey: row['confirm_idempotency_key'] as String,
        remoteBillId: row['remote_bill_id'] as String?,
        remoteVersion: row['remote_version'] as int?,
        status: GuestSyncRecordStatus.fromWire(row['status'] as String),
        lastError: row['last_error'] as String?,
        updatedAt: DateTime.tryParse((row['updated_at'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );

  @override
  Future<GuestSyncPromptDecision> getPromptDecision(String targetUserId) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'guest_sync_prompt_state',
      columns: ['status'],
      where: 'target_user_id = ?',
      whereArgs: [targetUserId],
      limit: 1,
    );
    if (rows.isEmpty) return GuestSyncPromptDecision.none;
    return GuestSyncPromptDecision.fromWire(rows.first['status'] as String?);
  }

  @override
  Future<void> setPromptDecision(
    String targetUserId,
    GuestSyncPromptDecision decision,
  ) async {
    final db = await _localDb.database;
    await db.insert(
      'guest_sync_prompt_state',
      {
        'target_user_id': targetUserId,
        'status': decision.toWire(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Map<String, GuestSyncRecord>> listRecordsForUser(
    String targetUserId,
  ) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'guest_sync_records',
      where: 'target_user_id = ?',
      whereArgs: [targetUserId],
    );
    return {
      for (final row in rows)
        row['guest_bill_id'] as String: _rowToRecord(row),
    };
  }

  @override
  Future<GuestSyncRecord> ensurePendingRecord({
    required String guestBillId,
    required String targetUserId,
    required String createIdempotencyKey,
    required String confirmIdempotencyKey,
  }) async {
    final db = await _localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      'guest_sync_records',
      {
        'guest_bill_id': guestBillId,
        'target_user_id': targetUserId,
        'create_idempotency_key': createIdempotencyKey,
        'confirm_idempotency_key': confirmIdempotencyKey,
        'remote_bill_id': null,
        'remote_version': null,
        'status': GuestSyncRecordStatus.pending.toWire(),
        'last_error': null,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    final rows = await db.query(
      'guest_sync_records',
      where: 'guest_bill_id = ? AND target_user_id = ?',
      whereArgs: [guestBillId, targetUserId],
      limit: 1,
    );
    return _rowToRecord(rows.single);
  }

  @override
  Future<void> markDraftCreated({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  }) async {
    final db = await _localDb.database;
    await db.update(
      'guest_sync_records',
      {
        'remote_bill_id': remoteBillId,
        'remote_version': remoteVersion,
        'status': GuestSyncRecordStatus.draftCreated.toWire(),
        'last_error': null,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'guest_bill_id = ? AND target_user_id = ?',
      whereArgs: [guestBillId, targetUserId],
    );
  }

  @override
  Future<void> markSynced({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  }) async {
    final db = await _localDb.database;
    await db.update(
      'guest_sync_records',
      {
        'remote_bill_id': remoteBillId,
        'remote_version': remoteVersion,
        'status': GuestSyncRecordStatus.synced.toWire(),
        'last_error': null,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'guest_bill_id = ? AND target_user_id = ?',
      whereArgs: [guestBillId, targetUserId],
    );
  }

  @override
  Future<void> markAttemptError({
    required String guestBillId,
    required String targetUserId,
    required String errorMessage,
  }) async {
    final db = await _localDb.database;
    await db.update(
      'guest_sync_records',
      {
        'last_error': errorMessage,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'guest_bill_id = ? AND target_user_id = ?',
      whereArgs: [guestBillId, targetUserId],
    );
  }
}

/// In-memory [GuestSyncStore] used on Web or unit tests without SQLite FFI.
class InMemoryGuestSyncStore implements GuestSyncStore {
  final Map<String, GuestSyncPromptDecision> _decisions = {};
  final Map<String, Map<String, GuestSyncRecord>> _recordsByUser = {};

  @override
  Future<GuestSyncPromptDecision> getPromptDecision(
    String targetUserId,
  ) async =>
      _decisions[targetUserId] ?? GuestSyncPromptDecision.none;

  @override
  Future<void> setPromptDecision(
    String targetUserId,
    GuestSyncPromptDecision decision,
  ) async {
    _decisions[targetUserId] = decision;
  }

  @override
  Future<Map<String, GuestSyncRecord>> listRecordsForUser(
    String targetUserId,
  ) async =>
      Map<String, GuestSyncRecord>.from(
        _recordsByUser[targetUserId] ?? const {},
      );

  @override
  Future<GuestSyncRecord> ensurePendingRecord({
    required String guestBillId,
    required String targetUserId,
    required String createIdempotencyKey,
    required String confirmIdempotencyKey,
  }) async {
    final userRecords =
        _recordsByUser.putIfAbsent(targetUserId, () => <String, GuestSyncRecord>{});
    return userRecords.putIfAbsent(
      guestBillId,
      () => GuestSyncRecord(
        guestBillId: guestBillId,
        targetUserId: targetUserId,
        createIdempotencyKey: createIdempotencyKey,
        confirmIdempotencyKey: confirmIdempotencyKey,
        status: GuestSyncRecordStatus.pending,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<void> markDraftCreated({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  }) async {
    final userRecords = _recordsByUser[targetUserId];
    final existing = userRecords?[guestBillId];
    if (existing == null) return;
    userRecords![guestBillId] = existing.copyWith(
      remoteBillId: remoteBillId,
      remoteVersion: remoteVersion,
      status: GuestSyncRecordStatus.draftCreated,
      clearError: true,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<void> markSynced({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  }) async {
    final userRecords = _recordsByUser[targetUserId];
    final existing = userRecords?[guestBillId];
    if (existing == null) return;
    userRecords![guestBillId] = existing.copyWith(
      remoteBillId: remoteBillId,
      remoteVersion: remoteVersion,
      status: GuestSyncRecordStatus.synced,
      clearError: true,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<void> markAttemptError({
    required String guestBillId,
    required String targetUserId,
    required String errorMessage,
  }) async {
    final userRecords = _recordsByUser[targetUserId];
    final existing = userRecords?[guestBillId];
    if (existing == null) return;
    userRecords![guestBillId] = existing.copyWith(
      lastError: errorMessage,
      updatedAt: DateTime.now().toUtc(),
    );
  }
}
