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
        version: 3,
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
    await db.insert(
      'account_read_cache',
      {
        'user_id': userId,
        'entity_type': entityType,
        'entity_id': entityId,
        'payload_json': jsonEncode(payload),
        'version': version,
        'fetched_at': (fetchedAt ?? DateTime.now().toUtc()).toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
