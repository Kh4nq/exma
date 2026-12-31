import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'local_bill_image_store.dart';

/// Manages `exma_local.db` with 4 isolated table groups (HD02 §6):
/// 1. `guest_*` (offline guest bills, items, allocations, participants)
/// 2. `local_bill_images` (local photo paths keyed by `scope_namespace`)
/// 3. `account_read_cache` (offline read-only cache keyed by `user_id`)
/// 4. `ai_corrections` (private edit history per namespace and context)
class ExmaLocalDb {
  static const dbName = 'exma_local.db';
  static const defaultGuestId = 'guest_0001';
  static const schemaVersion = 6;

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _db;

  ExmaLocalDb({DatabaseFactory? factory, String? customPath})
      : _factory = factory,
        _customPath = customPath;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final factory = _factory ?? databaseFactory;
    final path = _customPath ?? p.join(await factory.getDatabasesPath(), dbName);
    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _db!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE guest_bills ADD COLUMN currency_code TEXT NOT NULL DEFAULT 'VND'",
      );
      await db.execute(
        'ALTER TABLE guest_bills ADD COLUMN exchange_rate_to_vnd INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        "ALTER TABLE guest_bill_items ADD COLUMN split_mode TEXT NOT NULL DEFAULT 'EQUAL'",
      );
      await db.execute(
        'ALTER TABLE guest_item_allocations ADD COLUMN split_weight INTEGER',
      );
    }
    if (oldVersion < 3) await _createCorrections(db);
    if (oldVersion < 4) await _createGuestLocalSettlements(db);
    if (oldVersion < 5) {
      await db.execute(
          'ALTER TABLE guest_bills ADD COLUMN discount_vnd INTEGER NOT NULL DEFAULT 0');
      await db.execute(
          'ALTER TABLE guest_bills ADD COLUMN extra_fee_vnd INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 6) await _createGuestSyncTables(db);
  }

  Future<void> _createGuestSyncTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS guest_sync_records (
        guest_bill_id TEXT NOT NULL REFERENCES guest_bills(id) ON DELETE CASCADE,
        target_user_id TEXT NOT NULL,
        create_idempotency_key TEXT NOT NULL,
        confirm_idempotency_key TEXT NOT NULL,
        remote_bill_id TEXT,
        remote_version INTEGER,
        status TEXT NOT NULL,
        last_error TEXT,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (guest_bill_id, target_user_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_guest_sync_records_user_status
      ON guest_sync_records(target_user_id, status)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS guest_sync_prompt_state (
        target_user_id TEXT PRIMARY KEY,
        status TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createGuestLocalSettlements(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS guest_local_settlements (
        bill_id TEXT NOT NULL REFERENCES guest_bills(id) ON DELETE CASCADE,
        counterparty_id TEXT NOT NULL,
        settled_amount_vnd INTEGER NOT NULL,
        settled_at TEXT NOT NULL,
        note TEXT,
        PRIMARY KEY (bill_id, counterparty_id)
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_guest_local_settlements_peer
      ON guest_local_settlements(counterparty_id)
    ''');
  }

  Future<void> _createCorrections(Database db) async {
    await db.execute('''CREATE TABLE ai_corrections (
      id INTEGER PRIMARY KEY,
      namespace TEXT NOT NULL,
      context TEXT NOT NULL,
      bill_id TEXT NOT NULL,
      version INTEGER NOT NULL,
      line INTEGER NOT NULL,
      confirmed INTEGER NOT NULL,
      ocr_key TEXT,
      name TEXT NOT NULL,
      name_key TEXT NOT NULL,
      category TEXT,
      UNIQUE(namespace, bill_id, line)
    )''');
    await db.execute('''CREATE INDEX ai_correction_history
      ON ai_corrections(namespace, confirmed, id)''');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createCorrections(db);
    await db.execute('''
      CREATE TABLE guest_participants (
        id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE guest_bills (
        id TEXT PRIMARY KEY,
        owner_id TEXT NOT NULL,
        payer_id TEXT NOT NULL,
        discount_vnd INTEGER NOT NULL DEFAULT 0,
        extra_fee_vnd INTEGER NOT NULL DEFAULT 0,
        scope TEXT NOT NULL,
        title TEXT NOT NULL,
        merchant_name TEXT,
        purchase_date TEXT NOT NULL,
        total_amount_vnd INTEGER NOT NULL,
        currency_code TEXT NOT NULL DEFAULT 'VND',
        exchange_rate_to_vnd INTEGER NOT NULL DEFAULT 1,
        status TEXT NOT NULL,
        cancel_reason TEXT,
        cancelled_at TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        content_version INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        confirmed_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE guest_bill_items (
        id TEXT PRIMARY KEY,
        bill_id TEXT NOT NULL REFERENCES guest_bills(id) ON DELETE CASCADE,
        sort_order INTEGER NOT NULL,
        name TEXT NOT NULL,
        normalized_name TEXT NOT NULL,
        unit TEXT NOT NULL,
        unit_price_vnd INTEGER NOT NULL,
        quantity TEXT NOT NULL,
        line_total_vnd INTEGER NOT NULL,
        category_code TEXT NOT NULL,
        split_mode TEXT NOT NULL DEFAULT 'EQUAL'
      )
    ''');
    await db.execute('''
      CREATE TABLE guest_item_allocations (
        bill_item_id TEXT NOT NULL REFERENCES guest_bill_items(id) ON DELETE CASCADE,
        beneficiary_id TEXT NOT NULL,
        share_amount_vnd INTEGER NOT NULL,
        split_weight INTEGER,
        PRIMARY KEY (bill_item_id, beneficiary_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE local_bill_images (
        scope_namespace TEXT NOT NULL,
        bill_id TEXT NOT NULL,
        local_file_path TEXT NOT NULL,
        captured_at TEXT NOT NULL,
        PRIMARY KEY (scope_namespace, bill_id)
      )
    ''');
    await db.execute('''
      CREATE TABLE account_read_cache (
        user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        fetched_at TEXT NOT NULL,
        PRIMARY KEY (user_id, entity_type, entity_id)
      )
    ''');
    await _createGuestLocalSettlements(db);
    await _createGuestSyncTables(db);
    await db.insert('guest_participants', {
      'id': defaultGuestId,
      'display_name': 'Tôi (Khách)',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

/// SQLite-backed [LocalBillImageStore] isolated by `scopeNamespace` (HD02 §5).
class SqliteLocalBillImageStore implements LocalBillImageStore {
  final ExmaLocalDb _localDb;
  const SqliteLocalBillImageStore(this._localDb);

  @override
  Future<void> attachImage({
    required String scopeNamespace,
    required String billId,
    required String localFilePath,
  }) async {
    final db = await _localDb.database;
    await db.insert(
      'local_bill_images',
      {
        'scope_namespace': scopeNamespace,
        'bill_id': billId,
        'local_file_path': localFilePath,
        'captured_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<String?> getImagePath({
    required String scopeNamespace,
    required String billId,
  }) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'local_bill_images',
      columns: ['local_file_path'],
      where: 'scope_namespace = ? AND bill_id = ?',
      whereArgs: [scopeNamespace, billId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['local_file_path'] as String;
  }

  @override
  Future<void> removeImage({
    required String scopeNamespace,
    required String billId,
  }) async {
    final db = await _localDb.database;
    await db.delete(
      'local_bill_images',
      where: 'scope_namespace = ? AND bill_id = ?',
      whereArgs: [scopeNamespace, billId],
    );
  }
}

/// Offline read-only cache strictly isolated by `user_id` (HD02 §3 & §6).
class AccountReadCacheStore {
  final ExmaLocalDb _localDb;
  const AccountReadCacheStore(this._localDb);

  Future<void> put({
    required String userId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required int version,
    DateTime? fetchedAt,
  }) async {
    final db = await _localDb.database;
    final effectiveFetchedAt = (fetchedAt ?? DateTime.now().toUtc()).toUtc();
    await db.transaction((txn) async {
      final existing = await txn.query(
        'account_read_cache',
        columns: ['version', 'fetched_at', 'payload_json'],
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, entityType, entityId],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final existingVersion = (existing.first['version'] as int?) ?? 0;
        if (version < existingVersion) {
          return;
        }
        if (version == existingVersion) {
          if (entityType == 'BILL') {
            final existingPayload =
                _decodeJsonMap(existing.first['payload_json'] as String?);
            if (existingPayload != null &&
                _shouldKeepExistingBillAtSameVersion(
                    existingPayload, payload)) {
              return;
            }
          }
          final existingFetched = DateTime.tryParse(
            (existing.first['fetched_at'] as String?) ?? '',
          )?.toUtc();
          if (existingFetched != null &&
              effectiveFetchedAt.isBefore(existingFetched)) {
            return;
          }
        }
      }

      await txn.insert(
        'account_read_cache',
        {
          'user_id': userId,
          'entity_type': entityType,
          'entity_id': entityId,
          'payload_json': jsonEncode(payload),
          'version': version,
          'fetched_at': effectiveFetchedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<Map<String, dynamic>?> get({
    required String userId,
    required String entityType,
    required String entityId,
  }) async {
    final db = await _localDb.database;
    final rows = await db.query(
      'account_read_cache',
      where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
      whereArgs: [userId, entityType, entityId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return {
      'payload': jsonDecode(rows.first['payload_json'] as String),
      'version': rows.first['version'] as int,
      'fetched_at': DateTime.parse(rows.first['fetched_at'] as String),
    };
  }

  Future<void> delete({
    required String userId,
    required String entityType,
    required String entityId,
  }) async {
    final db = await _localDb.database;
    await db.delete(
      'account_read_cache',
      where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
      whereArgs: [userId, entityType, entityId],
    );
  }

  /// Clears only this user's read cache on logout; never touches `guest_*`.
  Future<void> clearForUser(String userId) async {
    final db = await _localDb.database;
    await db.delete(
      'account_read_cache',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}

/// Extension helpers so cache invalidation works without adding breaking
/// methods to [AccountReadCacheStore] implementers.
extension AccountReadCacheInvalidation on AccountReadCacheStore {
  static const _groupEpochEntityType = 'GROUP_LIST_EPOCH';
  static const _groupEpochEntityId = 'my_groups';

  /// Reads the monotonic epoch used to reject out-of-order group cache writes
  /// after joins or membership revocations.
  Future<int> readGroupCacheEpoch({required String userId}) async {
    if (runtimeType != AccountReadCacheStore) {
      final row = await get(
        userId: userId,
        entityType: _groupEpochEntityType,
        entityId: _groupEpochEntityId,
      );
      return (row?['version'] as int?) ?? 0;
    }
    final db = await _localDb.database;
    return _readGroupEpochInTxn(db, userId);
  }

  /// Atomically stores a `GROUP_LIST` snapshot and its `GROUP` rows if and only
  /// if [expectedEpoch] matches the current epoch and [fetchedAt] is not older
  /// than the existing `GROUP_LIST` timestamp. Never promotes timestamps.
  /// When [evictAbsentGroupId] is provided and absent from [groups], atomically
  /// removes its `GROUP` row (and optionally its cached bills) and bumps the
  /// group cache epoch in the same transaction.
  Future<bool> putGroupListSnapshot({
    required String userId,
    required List<Map<String, dynamic>> groups,
    required DateTime fetchedAt,
    required int expectedEpoch,
    String? evictAbsentGroupId,
    bool includeBillsOnEvict = false,
  }) async {
    final effectiveFetchedAt = fetchedAt.toUtc();
    final shouldEvictAbsent = evictAbsentGroupId != null &&
        evictAbsentGroupId.isNotEmpty &&
        !groups.any((g) => g['id'] == evictAbsentGroupId);
    if (runtimeType != AccountReadCacheStore) {
      final currentEpoch = await readGroupCacheEpoch(userId: userId);
      if (currentEpoch != expectedEpoch) return false;
      final existing = await get(
        userId: userId,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
      );
      final existingFetched = (existing?['fetched_at'] as DateTime?)?.toUtc();
      if (existingFetched != null &&
          effectiveFetchedAt.isBefore(existingFetched)) {
        return false;
      }
      await put(
        userId: userId,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
        payload: {'items': groups},
        version: (existing?['version'] as int?) ?? 1,
        fetchedAt: effectiveFetchedAt,
      );
      for (final g in groups) {
        final id = g['id'];
        if (id is String && id.isNotEmpty) {
          await put(
            userId: userId,
            entityType: 'GROUP',
            entityId: id,
            payload: g,
            version: (g['version'] as int?) ?? 1,
            fetchedAt: effectiveFetchedAt,
          );
        }
      }
      if (shouldEvictAbsent) {
        await delete(
          userId: userId,
          entityType: 'GROUP',
          entityId: evictAbsentGroupId,
        );
        if (includeBillsOnEvict) {
          await deleteBillsForScope(
            userId: userId,
            groupId: evictAbsentGroupId,
          );
        }
        await put(
          userId: userId,
          entityType: _groupEpochEntityType,
          entityId: _groupEpochEntityId,
          payload: const <String, dynamic>{},
          version: currentEpoch + 1,
          fetchedAt: effectiveFetchedAt,
        );
      }
      return true;
    }

    final db = await _localDb.database;
    return db.transaction((txn) async {
      final currentEpoch = await _readGroupEpochInTxn(txn, userId);
      if (currentEpoch != expectedEpoch) return false;

      final existing = await txn.query(
        'account_read_cache',
        columns: ['version', 'fetched_at'],
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, 'GROUP_LIST', 'my_groups'],
        limit: 1,
      );
      var listVersion = 1;
      if (existing.isNotEmpty) {
        listVersion = (existing.first['version'] as int?) ?? 1;
        final existingFetched = DateTime.tryParse(
          (existing.first['fetched_at'] as String?) ?? '',
        )?.toUtc();
        if (existingFetched != null &&
            effectiveFetchedAt.isBefore(existingFetched)) {
          return false;
        }
      }

      await txn.insert(
        'account_read_cache',
        {
          'user_id': userId,
          'entity_type': 'GROUP_LIST',
          'entity_id': 'my_groups',
          'payload_json': jsonEncode({'items': groups}),
          'version': listVersion,
          'fetched_at': effectiveFetchedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final g in groups) {
        await _putGroupRowInTxn(
          txn,
          userId: userId,
          groupJson: g,
          fetchedAt: effectiveFetchedAt,
        );
      }
      if (shouldEvictAbsent) {
        await txn.delete(
          'account_read_cache',
          where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
          whereArgs: [userId, 'GROUP', evictAbsentGroupId],
        );
        if (includeBillsOnEvict) {
          await _deleteBillsForScopeInTxn(
            txn,
            userId: userId,
            groupId: evictAbsentGroupId,
          );
        }
        await _bumpGroupEpochInTxn(txn, userId, effectiveFetchedAt);
      }
      return true;
    });
  }

  /// Atomically stores a single `GROUP` row if [expectedEpoch] still matches
  /// the current group cache epoch. Prevents a delayed 200 from resurrecting a
  /// revoked group.
  Future<bool> putGroupSnapshot({
    required String userId,
    required Map<String, dynamic> groupJson,
    required DateTime fetchedAt,
    required int expectedEpoch,
  }) async {
    final effectiveFetchedAt = fetchedAt.toUtc();
    if (runtimeType != AccountReadCacheStore) {
      final currentEpoch = await readGroupCacheEpoch(userId: userId);
      if (currentEpoch != expectedEpoch) return false;
      final id = groupJson['id'];
      if (id is! String || id.isEmpty) return false;
      await put(
        userId: userId,
        entityType: 'GROUP',
        entityId: id,
        payload: groupJson,
        version: (groupJson['version'] as int?) ?? 1,
        fetchedAt: effectiveFetchedAt,
      );
      return true;
    }

    final db = await _localDb.database;
    return db.transaction((txn) async {
      final currentEpoch = await _readGroupEpochInTxn(txn, userId);
      if (currentEpoch != expectedEpoch) return false;
      return _putGroupRowInTxn(
        txn,
        userId: userId,
        groupJson: groupJson,
        fetchedAt: effectiveFetchedAt,
      );
    });
  }

  /// Atomically upserts a newly joined group into `GROUP` and `GROUP_LIST`
  /// (cold or warm cache) and bumps the group cache epoch so earlier in-flight
  /// `listGroups()` responses cannot overwrite it. If [expectedEpoch] is given
  /// and the epoch drifted while the join was in flight, returns `false`
  /// without mutating cache so the caller can reconcile authoritatively.
  /// Never promotes timestamps.
  Future<bool> upsertJoinedGroupCache({
    required String userId,
    required Map<String, dynamic> groupJson,
    required DateTime fetchedAt,
    int? expectedEpoch,
  }) async {
    final groupId = groupJson['id'];
    if (groupId is! String || groupId.isEmpty) return false;
    final effectiveFetchedAt = fetchedAt.toUtc();

    if (runtimeType != AccountReadCacheStore) {
      final epoch = await readGroupCacheEpoch(userId: userId);
      if (expectedEpoch != null && epoch != expectedEpoch) return false;
      final existing = await get(
        userId: userId,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
      );
      final existingFetched = (existing?['fetched_at'] as DateTime?)?.toUtc();
      if (existingFetched != null &&
          effectiveFetchedAt.isBefore(existingFetched)) {
        return false;
      }
      await put(
        userId: userId,
        entityType: 'GROUP',
        entityId: groupId,
        payload: groupJson,
        version: (groupJson['version'] as int?) ?? 1,
        fetchedAt: effectiveFetchedAt,
      );
      final payload = existing?['payload'] as Map<String, dynamic>?;
      final rawItems = (payload?['items'] as List?) ?? const [];
      final kept = rawItems
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((g) => g['id'] != groupId && g['is_archived'] != true)
          .toList();
      await put(
        userId: userId,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
        payload: {
          'items': [groupJson, ...kept],
        },
        version: (existing?['version'] as int?) ?? 1,
        fetchedAt: effectiveFetchedAt,
      );
      await put(
        userId: userId,
        entityType: _groupEpochEntityType,
        entityId: _groupEpochEntityId,
        payload: const <String, dynamic>{},
        version: epoch + 1,
        fetchedAt: effectiveFetchedAt,
      );
      return true;
    }

    final db = await _localDb.database;
    return db.transaction((txn) async {
      if (expectedEpoch != null) {
        final currentEpoch = await _readGroupEpochInTxn(txn, userId);
        if (currentEpoch != expectedEpoch) return false;
      }
      final existing = await txn.query(
        'account_read_cache',
        columns: ['version', 'fetched_at', 'payload_json'],
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, 'GROUP_LIST', 'my_groups'],
        limit: 1,
      );
      var listVersion = 1;
      final kept = <Map<String, dynamic>>[];
      if (existing.isNotEmpty) {
        listVersion = (existing.first['version'] as int?) ?? 1;
        final existingFetched = DateTime.tryParse(
          (existing.first['fetched_at'] as String?) ?? '',
        )?.toUtc();
        if (existingFetched != null &&
            effectiveFetchedAt.isBefore(existingFetched)) {
          return false;
        }
        final payload =
            _decodeJsonMap(existing.first['payload_json'] as String?);
        final rawItems = payload?['items'];
        if (rawItems is List) {
          for (final entry in rawItems) {
            final map = entry is Map<String, dynamic>
                ? entry
                : (entry is Map ? Map<String, dynamic>.from(entry) : null);
            if (map != null &&
                map['id'] != groupId &&
                map['is_archived'] != true) {
              kept.add(map);
            }
          }
        }
      }

      await _putGroupRowInTxn(
        txn,
        userId: userId,
        groupJson: groupJson,
        fetchedAt: effectiveFetchedAt,
      );
      await txn.insert(
        'account_read_cache',
        {
          'user_id': userId,
          'entity_type': 'GROUP_LIST',
          'entity_id': 'my_groups',
          'payload_json': jsonEncode({
            'items': [groupJson, ...kept],
          }),
          'version': listVersion,
          'fetched_at': effectiveFetchedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _bumpGroupEpochInTxn(txn, userId, effectiveFetchedAt);
      return true;
    });
  }

  /// Atomically evicts [groupId] from `GROUP`, optionally prunes/deletes
  /// `GROUP_LIST` and its bills, and ALWAYS bumps the group cache epoch (even
  /// on cold cache) so earlier in-flight responses cannot restore it.
  /// If [expectedEpoch] is given and drifted while the request was in flight,
  /// returns `false` without mutating cache so the caller can reconcile.
  Future<bool> evictGroupMembershipCache({
    required String userId,
    required String groupId,
    bool invalidateGroupList = false,
    bool pruneGroupList = false,
    bool includeBills = false,
    int? expectedEpoch,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    if (runtimeType != AccountReadCacheStore) {
      final epoch = await readGroupCacheEpoch(userId: userId);
      if (expectedEpoch != null && epoch != expectedEpoch) return false;
      await delete(userId: userId, entityType: 'GROUP', entityId: groupId);
      if (invalidateGroupList) {
        await delete(
          userId: userId,
          entityType: 'GROUP_LIST',
          entityId: 'my_groups',
        );
      } else if (pruneGroupList) {
        final existing = await get(
          userId: userId,
          entityType: 'GROUP_LIST',
          entityId: 'my_groups',
        );
        if (existing != null) {
          final payload = existing['payload'] as Map<String, dynamic>;
          final rawItems = (payload['items'] as List?) ?? const [];
          final remaining = rawItems
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .where((item) => item['id'] != groupId)
              .toList();
          if (remaining.length != rawItems.length) {
            await put(
              userId: userId,
              entityType: 'GROUP_LIST',
              entityId: 'my_groups',
              payload: {'items': remaining},
              version: (existing['version'] as int?) ?? 1,
              fetchedAt: existing['fetched_at'] as DateTime?,
            );
          }
        }
      }
      if (includeBills) {
        await deleteBillsForScope(userId: userId, groupId: groupId);
      }
      await put(
        userId: userId,
        entityType: _groupEpochEntityType,
        entityId: _groupEpochEntityId,
        payload: const <String, dynamic>{},
        version: epoch + 1,
        fetchedAt: nowUtc,
      );
      return true;
    }

    final db = await _localDb.database;
    return db.transaction((txn) async {
      if (expectedEpoch != null) {
        final currentEpoch = await _readGroupEpochInTxn(txn, userId);
        if (currentEpoch != expectedEpoch) return false;
      }
      await txn.delete(
        'account_read_cache',
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, 'GROUP', groupId],
      );
      if (invalidateGroupList) {
        await txn.delete(
          'account_read_cache',
          where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
          whereArgs: [userId, 'GROUP_LIST', 'my_groups'],
        );
      } else if (pruneGroupList) {
        final listRows = await txn.query(
          'account_read_cache',
          columns: ['entity_id', 'payload_json'],
          where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
          whereArgs: [userId, 'GROUP_LIST', 'my_groups'],
          limit: 1,
        );
        if (listRows.isNotEmpty) {
          await _pruneItemsFromListRow(
            txn,
            userId: userId,
            entityId: 'my_groups',
            rawPayload: listRows.first['payload_json'] as String?,
            shouldRemove: (item) => item['id'] == groupId,
            entityType: 'GROUP_LIST',
          );
        }
      }
      if (includeBills) {
        await _deleteBillsForScopeInTxn(txn, userId: userId, groupId: groupId);
      }
      await _bumpGroupEpochInTxn(txn, userId, nowUtc);
      return true;
    });
  }

  /// Evicts cached bills and list entries for [groupId] (or all bills/lists
  /// when [groupId] is null) after 403/404 or group leave.
  Future<void> deleteBillsForScope({
    required String userId,
    String? groupId,
  }) async {
    if (runtimeType != AccountReadCacheStore) {
      await delete(
        userId: userId,
        entityType: 'BILL_LIST',
        entityId: groupId == null ? 'vault:default' : 'group:$groupId',
      );
      return;
    }
    final db = await _localDb.database;
    await db.transaction(
      (txn) => _deleteBillsForScopeInTxn(txn, userId: userId, groupId: groupId),
    );
  }

  /// Evicts [billId] from `BILL` cache and strips it from cached `BILL_LIST` rows.
  Future<void> deleteBillEverywhere({
    required String userId,
    required String billId,
  }) async {
    if (runtimeType != AccountReadCacheStore) {
      await delete(
        userId: userId,
        entityType: 'BILL',
        entityId: billId,
      );
      return;
    }
    final db = await _localDb.database;
    await db.transaction((txn) async {
      await txn.delete(
        'account_read_cache',
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, 'BILL', billId],
      );
      final listRows = await txn.query(
        'account_read_cache',
        columns: ['entity_id', 'payload_json'],
        where: 'user_id = ? AND entity_type = ?',
        whereArgs: [userId, 'BILL_LIST'],
      );
      for (final row in listRows) {
        await _pruneItemsFromListRow(
          txn,
          userId: userId,
          entityId: row['entity_id'] as String,
          rawPayload: row['payload_json'] as String?,
          shouldRemove: (item) => item['id'] == billId,
        );
      }
    });
  }
}

Map<String, dynamic>? _decodeJsonMap(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } catch (_) {}
  return null;
}

bool _shouldKeepExistingBillAtSameVersion(
  Map<String, dynamic> existing,
  Map<String, dynamic> incoming,
) {
  final existingStatus = (existing['status'] as String?)?.toUpperCase();
  final incomingStatus = (incoming['status'] as String?)?.toUpperCase();
  if (existingStatus == 'CANCELLED' && incomingStatus != 'CANCELLED') {
    return true;
  }
  final existingItems = existing['items'];
  final incomingItems = incoming['items'];
  if (existingItems is List &&
      existingItems.isNotEmpty &&
      (incomingItems is! List || incomingItems.isEmpty)) {
    return true;
  }
  return false;
}

Future<void> _deleteBillsForScopeInTxn(
  DatabaseExecutor txn, {
  required String userId,
  String? groupId,
}) async {
  if (groupId == null) {
    await txn.delete(
      'account_read_cache',
      where: "user_id = ? AND entity_type IN ('BILL', 'BILL_LIST')",
      whereArgs: [userId],
    );
    return;
  }

  final billRows = await txn.query(
    'account_read_cache',
    columns: ['entity_id', 'payload_json'],
    where: 'user_id = ? AND entity_type = ?',
    whereArgs: [userId, 'BILL'],
  );
  for (final row in billRows) {
    final payload = _decodeJsonMap(row['payload_json'] as String?);
    if (payload != null && payload['group_id'] == groupId) {
      await txn.delete(
        'account_read_cache',
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, 'BILL', row['entity_id'] as String],
      );
    }
  }

  final listRows = await txn.query(
    'account_read_cache',
    columns: ['entity_id', 'payload_json'],
    where: 'user_id = ? AND entity_type = ?',
    whereArgs: [userId, 'BILL_LIST'],
  );
  for (final row in listRows) {
    final entityId = row['entity_id'] as String;
    final keyMap = entityId.startsWith('{') ? _decodeJsonMap(entityId) : null;
    if (keyMap != null && keyMap['group_id'] == groupId) {
      await txn.delete(
        'account_read_cache',
        where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
        whereArgs: [userId, 'BILL_LIST', entityId],
      );
      continue;
    }
    await _pruneItemsFromListRow(
      txn,
      userId: userId,
      entityId: entityId,
      rawPayload: row['payload_json'] as String?,
      shouldRemove: (item) => item['group_id'] == groupId,
    );
  }
}

Future<int> _readGroupEpochInTxn(DatabaseExecutor txn, String userId) async {
  final rows = await txn.query(
    'account_read_cache',
    columns: ['version'],
    where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
    whereArgs: [
      userId,
      AccountReadCacheInvalidation._groupEpochEntityType,
      AccountReadCacheInvalidation._groupEpochEntityId,
    ],
    limit: 1,
  );
  if (rows.isEmpty) return 0;
  return (rows.first['version'] as int?) ?? 0;
}

Future<int> _bumpGroupEpochInTxn(
  DatabaseExecutor txn,
  String userId,
  DateTime at,
) async {
  final next = (await _readGroupEpochInTxn(txn, userId)) + 1;
  await txn.insert(
    'account_read_cache',
    {
      'user_id': userId,
      'entity_type': AccountReadCacheInvalidation._groupEpochEntityType,
      'entity_id': AccountReadCacheInvalidation._groupEpochEntityId,
      'payload_json': '{}',
      'version': next,
      'fetched_at': at.toUtc().toIso8601String(),
    },
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
  return next;
}

Future<bool> _putGroupRowInTxn(
  DatabaseExecutor txn, {
  required String userId,
  required Map<String, dynamic> groupJson,
  required DateTime fetchedAt,
}) async {
  final groupId = groupJson['id'];
  if (groupId is! String || groupId.isEmpty) return false;
  final version = (groupJson['version'] as int?) ?? 1;
  final effectiveFetchedAt = fetchedAt.toUtc();
  final existing = await txn.query(
    'account_read_cache',
    columns: ['version', 'fetched_at'],
    where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
    whereArgs: [userId, 'GROUP', groupId],
    limit: 1,
  );
  if (existing.isNotEmpty) {
    final existingVersion = (existing.first['version'] as int?) ?? 0;
    if (version < existingVersion) return false;
    if (version == existingVersion) {
      final existingFetched = DateTime.tryParse(
        (existing.first['fetched_at'] as String?) ?? '',
      )?.toUtc();
      if (existingFetched != null &&
          effectiveFetchedAt.isBefore(existingFetched)) {
        return false;
      }
    }
  }
  await txn.insert(
    'account_read_cache',
    {
      'user_id': userId,
      'entity_type': 'GROUP',
      'entity_id': groupId,
      'payload_json': jsonEncode(groupJson),
      'version': version,
      'fetched_at': effectiveFetchedAt.toIso8601String(),
    },
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
  return true;
}

Future<void> _pruneItemsFromListRow(
  DatabaseExecutor txn, {
  required String userId,
  required String entityId,
  required String? rawPayload,
  required bool Function(Map<String, dynamic> item) shouldRemove,
  String entityType = 'BILL_LIST',
}) async {
  final payload = _decodeJsonMap(rawPayload);
  final rawItems = payload?['items'];
  if (payload == null || rawItems is! List) return;

  final filtered = <dynamic>[];
  var changed = false;
  for (final entry in rawItems) {
    final item = entry is Map<String, dynamic>
        ? entry
        : (entry is Map ? Map<String, dynamic>.from(entry) : null);
    if (item != null && shouldRemove(item)) {
      changed = true;
      continue;
    }
    filtered.add(entry);
  }
  if (!changed) return;

  await txn.update(
    'account_read_cache',
    {'payload_json': jsonEncode({...payload, 'items': filtered})},
    where: 'user_id = ? AND entity_type = ? AND entity_id = ?',
    whereArgs: [userId, entityType, entityId],
  );
}
