import 'dart:convert';

import '../../../core/storage/exma_local_db.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
import '../../guest/data/guest_bill_repository.dart';
import 'history_beneficiary_suggester.dart';

/// A read-only projection of locally cached / local SQLite bill history bound
/// to one session namespace. Real account and guest modes perform 0 HTTP calls.
class BillRepositoryBeneficiaryHistorySource
    implements BeneficiaryHistorySource {
  BillRepositoryBeneficiaryHistorySource({
    required this.repository,
    required this.scopeNamespace,
    this.localDb,
    this.cacheStore,
    this.userId,
    this.maxCacheAge = const Duration(days: 7),
    this.allowStaleCache = false,
    DateTime Function()? now,
  }) : _now = now ?? (() => DateTime.now().toUtc());

  final BillRepository repository;
  final String scopeNamespace;
  final ExmaLocalDb? localDb;
  final AccountReadCacheStore? cacheStore;
  final String? userId;
  final Duration maxCacheAge;
  final bool allowStaleCache;
  final DateTime Function() _now;

  static const _fallbackBatchLimit = 500;

  bool _active = true;
  bool _lastLoadSkippedStaleCache = false;
  String? _cachedAccountSignature;
  DateTime? _cachedMinFetchedAt;
  List<_CachedBill>? _cachedAccountConfirmedBills;
  final Map<String?, List<BeneficiaryHistoryItem>> _cachedAccountRowsByGroup =
      {};

  String? _cachedGuestSignature;
  List<BeneficiaryHistoryItem>? _cachedGuestRows;

  /// Whether the most recent cache load skipped one or more stale cache rows.
  bool get lastLoadSkippedStaleCache => _lastLoadSkippedStaleCache;

  /// Clears in-memory cached projections so the next load re-reads local storage.
  void invalidateCache() {
    _cachedAccountSignature = null;
    _cachedMinFetchedAt = null;
    _cachedAccountConfirmedBills = null;
    _cachedAccountRowsByGroup.clear();
    _cachedGuestSignature = null;
    _cachedGuestRows = null;
  }

  /// Reject in-flight reads as well as future calls after a provider change.
  void dispose() {
    _active = false;
    invalidateCache();
  }

  void _checkActive() {
    if (!_active) throw StateError('The history session has changed');
  }

  void _requireFresh<T>(DataEnvelope<T> envelope) {
    _checkActive();
    if (envelope.isFromStaleCache && !allowStaleCache) {
      throw StateError('Current repository history is unavailable');
    }
  }

  static bool _matches(BillDetail bill, String? groupId) =>
      bill.status == BillStatus.confirmed && bill.groupId == groupId;

  static bool _hasItemAllocations(BillDetail bill) =>
      bill.items.isNotEmpty &&
      bill.items.every((item) {
        final ids = item.allocations.map((a) => a.beneficiaryId).toList();
        return item.name.trim().isNotEmpty &&
            ids.isNotEmpty &&
            ids.every((id) => id.trim().isNotEmpty) &&
            ids.toSet().length == ids.length &&
            item.allocations.fold<BigInt>(
                  BigInt.zero,
                  (sum, allocation) =>
                      sum + BigInt.from(allocation.shareAmountVnd),
                ) ==
                BigInt.from(item.lineTotalVnd);
      });

  List<BeneficiaryHistoryItem> _projectCachedBills({
    required Iterable<_CachedBill> bills,
    required String scopeNamespace,
    required String? groupId,
  }) {
    final rows = <BeneficiaryHistoryItem>[];
    for (final bill in bills) {
      if (!bill.isConfirmed || bill.groupId != groupId || !bill.hasAllocations) {
        continue;
      }
      for (final item in bill.items) {
        rows.add(BeneficiaryHistoryItem(
          billId: bill.id,
          scopeNamespace: scopeNamespace,
          groupId: bill.groupId,
          status: BillStatus.confirmed,
          itemName: item.name,
          beneficiaryIds: item.beneficiaryIds,
          categoryCode: item.categoryCode,
          recordedAt: bill.recordedAt,
        ));
      }
    }
    return List.unmodifiable(rows);
  }

  static _CachedBill? _parseCachedBill(Map<String, dynamic> j) {
    final id = j['id'];
    final status = j['status'];
    final rawItems = j['items'];
    if (id is! String || status is! String || rawItems is! List) return null;
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) return null;
    final isConfirmed = status.toUpperCase() == 'CONFIRMED';
    final version = j['version'] is int ? j['version'] as int : 1;
    final groupId = j['group_id'] as String?;
    final recordedAt =
        DateTime.tryParse(j['confirmed_at'] as String? ?? '')?.toUtc() ??
            DateTime.tryParse(j['purchase_date'] as String? ?? '')?.toUtc() ??
            DateTime.tryParse(j['created_at'] as String? ?? '')?.toUtc();

    final parsedItems = <_CachedBillItem>[];
    var hasAllocations = rawItems.isNotEmpty;
    if (isConfirmed && hasAllocations) {
      for (final rawItem in rawItems) {
        if (rawItem is! Map<String, dynamic>) {
          hasAllocations = false;
          break;
        }
        final itemName = rawItem['name'];
        final lineTotal = rawItem['line_total_vnd'];
        final rawAllocs = rawItem['allocations'];
        if (itemName is! String ||
            itemName.trim().isEmpty ||
            lineTotal is! int ||
            rawAllocs is! List ||
            rawAllocs.isEmpty) {
          hasAllocations = false;
          break;
        }
        final ids = <String>[];
        final seenIds = <String>{};
        var shareSum = BigInt.zero;
        var validItem = true;
        for (final rawAlloc in rawAllocs) {
          if (rawAlloc is! Map<String, dynamic>) {
            validItem = false;
            break;
          }
          final bid = rawAlloc['beneficiary_id'];
          final share = rawAlloc['share_amount_vnd'];
          if (bid is! String ||
              bid.trim().isEmpty ||
              share is! int ||
              !seenIds.add(bid)) {
            validItem = false;
            break;
          }
          ids.add(bid);
          shareSum += BigInt.from(share);
        }
        if (!validItem || shareSum != BigInt.from(lineTotal)) {
          hasAllocations = false;
          break;
        }
        final rawCat = rawItem['category_code'];
        parsedItems.add(_CachedBillItem(
          name: itemName,
          categoryCode: rawCat is String ? rawCat : null,
          beneficiaryIds: ids,
        ));
      }
    } else {
      hasAllocations = false;
    }

    return _CachedBill(
      id: trimmedId,
      groupId: groupId,
      version: version,
      isConfirmed: isConfirmed,
      hasAllocations: hasAllocations,
      recordedAt: recordedAt,
      items: parsedItems,
    );
  }

  String? _resolveAccountUserId() {
    if (userId != null && userId!.trim().isNotEmpty) {
      return userId!.trim();
    }
    if (scopeNamespace.startsWith('user:')) {
      final extracted = scopeNamespace.substring(5).trim();
      if (extracted.isNotEmpty) return extracted;
    }
    return null;
  }

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async {
    _checkActive();
    if (scopeNamespace != this.scopeNamespace) return const [];

    if (repository is RemoteBillRepository) {
      return _loadFromAccountCache(
        scopeNamespace: scopeNamespace,
        groupId: groupId,
      );
    }

    if (repository is GuestBillRepository) {
      if (groupId != null) return const [];
      if (localDb != null) {
        return _loadFromGuestSqlite(scopeNamespace: scopeNamespace);
      }
    }

    return _loadFromRepositorySnapshot(
      scopeNamespace: scopeNamespace,
      groupId: groupId,
    );
  }

  Future<List<BeneficiaryHistoryItem>> _loadFromAccountCache({
    required String scopeNamespace,
    required String? groupId,
  }) async {
    final effectiveUserId = _resolveAccountUserId();
    if (effectiveUserId == null) return const [];

    final now = _now();
    if (localDb != null) {
      try {
        final db = await localDb!.database;
        _checkActive();
        final fpRows = await db.rawQuery(
          "SELECT COUNT(*) AS cnt, "
          "COALESCE(MAX(fetched_at), '') AS max_fetched, "
          "COALESCE(SUM(version), 0) AS sum_ver, "
          "COALESCE(MAX(rowid), 0) AS max_rid "
          "FROM account_read_cache "
          "WHERE user_id = ? AND entity_type IN ('BILL', 'BILL_LIST')",
          [effectiveUserId],
        );
        _checkActive();
        final fp = fpRows.first;
        final signature =
            '${fp['cnt']}|${fp['max_fetched']}|${fp['sum_ver']}|${fp['max_rid']}';
        final cacheNotExpired = allowStaleCache ||
            _cachedMinFetchedAt == null ||
            now.difference(_cachedMinFetchedAt!) <= maxCacheAge;

        if (_cachedAccountSignature == signature &&
            cacheNotExpired &&
            _cachedAccountConfirmedBills != null) {
          return _cachedAccountRowsByGroup.putIfAbsent(
            groupId,
            () => _projectCachedBills(
              bills: _cachedAccountConfirmedBills!,
              scopeNamespace: scopeNamespace,
              groupId: groupId,
            ),
          );
        }

        _lastLoadSkippedStaleCache = false;
        _cachedAccountRowsByGroup.clear();
        _cachedAccountConfirmedBills = null;
        _cachedMinFetchedAt = null;
        _cachedAccountSignature = null;

        final cacheRows = await db.query(
          'account_read_cache',
          columns: ['entity_type', 'payload_json', 'fetched_at'],
          where: "user_id = ? AND entity_type IN ('BILL', 'BILL_LIST')",
          whereArgs: [effectiveUserId],
        );
        _checkActive();

        if (cacheRows.isNotEmpty) {
          final merged =
              <String, ({_CachedBill bill, DateTime fetchedAt, bool isDetail})>{};
          DateTime? minIncludedFetchedAt;

          void absorbCandidate(
            _CachedBill? bill,
            DateTime fetchedAt,
            bool isDetail,
          ) {
            if (bill == null) return;
            final existing = merged[bill.id];
            if (existing == null) {
              merged[bill.id] =
                  (bill: bill, fetchedAt: fetchedAt, isDetail: isDetail);
              return;
            }
            final replace = bill.version > existing.bill.version ||
                (bill.version == existing.bill.version &&
                    ((isDetail && !existing.isDetail) ||
                        (bill.hasAllocations && !existing.bill.hasAllocations) ||
                        fetchedAt.isAfter(existing.fetchedAt)));
            if (replace) {
              merged[bill.id] =
                  (bill: bill, fetchedAt: fetchedAt, isDetail: isDetail);
            }
          }

          for (final row in cacheRows) {
            final fetchedAt =
                DateTime.tryParse(row['fetched_at'] as String? ?? '')?.toUtc();
            if (fetchedAt == null) continue;
            if (!allowStaleCache && now.difference(fetchedAt) > maxCacheAge) {
              _lastLoadSkippedStaleCache = true;
              continue;
            }
            if (minIncludedFetchedAt == null ||
                fetchedAt.isBefore(minIncludedFetchedAt)) {
              minIncludedFetchedAt = fetchedAt;
            }

            try {
              final decoded =
                  jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
              final entityType = row['entity_type'] as String;
              if (entityType == 'BILL') {
                absorbCandidate(_parseCachedBill(decoded), fetchedAt, true);
              } else if (entityType == 'BILL_LIST') {
                final items = decoded['items'];
                if (items is List) {
                  for (final raw in items) {
                    if (raw is Map<String, dynamic>) {
                      absorbCandidate(_parseCachedBill(raw), fetchedAt, false);
                    }
                  }
                }
              }
            } catch (_) {
              // Skip malformed cache payloads without blocking valid rows.
            }
          }

          final confirmed = merged.values
              .map((entry) => entry.bill)
              .where((bill) => bill.isConfirmed && bill.hasAllocations)
              .toList(growable: false);

          _cachedAccountSignature = signature;
          _cachedMinFetchedAt = minIncludedFetchedAt;
          _cachedAccountConfirmedBills = confirmed;
          return _cachedAccountRowsByGroup.putIfAbsent(
            groupId,
            () => _projectCachedBills(
              bills: confirmed,
              scopeNamespace: scopeNamespace,
              groupId: groupId,
            ),
          );
        }
      } on StateError {
        if (!_active) rethrow;
        // Fall through to cacheStore fallback if SQLite is uninitialized.
      } catch (_) {
        // Fall through to cacheStore fallback if SQLite is unavailable.
      }
    }

    if (cacheStore != null) {
      _lastLoadSkippedStaleCache = false;
      final cached = await cacheStore!.get(
        userId: effectiveUserId,
        entityType: 'BILL_LIST',
        entityId: 'vault:default',
      );
      _checkActive();
      if (cached == null) return const [];
      final fetchedAt = (cached['fetched_at'] as DateTime?)?.toUtc();
      if (!allowStaleCache &&
          fetchedAt != null &&
          now.difference(fetchedAt) > maxCacheAge) {
        _lastLoadSkippedStaleCache = true;
        return const [];
      }
      final payload = cached['payload'] as Map<String, dynamic>?;
      final rawItems = payload?['items'];
      if (rawItems is! List) return const [];
      final bills = <BillDetail>[];
      for (final raw in rawItems) {
        if (raw is Map<String, dynamic>) {
          try {
            bills.add(BillDetail.fromJson(raw));
          } catch (_) {}
        }
      }
      return _projectBills(
        bills: bills,
        scopeNamespace: scopeNamespace,
        groupId: groupId,
      );
    }

    return const [];
  }

  Future<List<BeneficiaryHistoryItem>> _loadFromGuestSqlite({
    required String scopeNamespace,
  }) async {
    final db = await localDb!.database;
    _checkActive();
    final fpRows = await db.rawQuery(
      "SELECT COUNT(*) AS cnt, "
      "COALESCE(MAX(confirmed_at), '') AS max_conf, "
      "COALESCE(SUM(version), 0) AS sum_ver, "
      "COALESCE(MAX(rowid), 0) AS max_rid "
      "FROM guest_bills WHERE status = 'CONFIRMED'",
    );
    _checkActive();
    final fp = fpRows.first;
    final signature =
        '${fp['cnt']}|${fp['max_conf']}|${fp['sum_ver']}|${fp['max_rid']}';
    if (_cachedGuestSignature == signature && _cachedGuestRows != null) {
      return _cachedGuestRows!;
    }

    final joined = await db.rawQuery('''
      SELECT b.id AS bill_id,
             b.confirmed_at,
             b.purchase_date,
             b.created_at,
             i.id AS item_id,
             i.name AS item_name,
             i.line_total_vnd,
             i.category_code,
             a.beneficiary_id,
             a.share_amount_vnd
      FROM guest_bills b
      JOIN guest_bill_items i ON i.bill_id = b.id
      JOIN guest_item_allocations a ON a.bill_item_id = i.id
      WHERE b.status = 'CONFIRMED'
      ORDER BY b.purchase_date DESC, b.created_at DESC, b.id ASC, i.sort_order ASC
    ''');
    _checkActive();

    final itemsByBill = <String,
        Map<
            String,
            ({
              String name,
              String? categoryCode,
              int lineTotalVnd,
              DateTime? recordedAt,
              List<String> beneficiaryIds,
              Set<String> uniqueBeneficiaries,
              BigInt shareSum,
            })>>{};
    final invalidBills = <String>{};

    for (final row in joined) {
      final billId = (row['bill_id'] as String?)?.trim() ?? '';
      final itemId = (row['item_id'] as String?)?.trim() ?? '';
      final itemName = row['item_name'] as String? ?? '';
      final beneficiaryId = row['beneficiary_id'] as String? ?? '';
      if (billId.isEmpty ||
          itemId.isEmpty ||
          itemName.trim().isEmpty ||
          beneficiaryId.trim().isEmpty) {
        if (billId.isNotEmpty) invalidBills.add(billId);
        continue;
      }
      if (invalidBills.contains(billId)) continue;

      final recordedAt =
          DateTime.tryParse(row['confirmed_at'] as String? ?? '')?.toUtc() ??
              DateTime.tryParse(row['purchase_date'] as String? ?? '')?.toUtc() ??
              DateTime.tryParse(row['created_at'] as String? ?? '')?.toUtc();

      final billItems = itemsByBill.putIfAbsent(billId, () => {});
      final current = billItems[itemId];
      final share = row['share_amount_vnd'] as int? ?? 0;
      if (current == null) {
        billItems[itemId] = (
          name: itemName,
          categoryCode: row['category_code'] as String?,
          lineTotalVnd: row['line_total_vnd'] as int? ?? 0,
          recordedAt: recordedAt,
          beneficiaryIds: [beneficiaryId],
          uniqueBeneficiaries: {beneficiaryId},
          shareSum: BigInt.from(share),
        );
      } else {
        if (!current.uniqueBeneficiaries.add(beneficiaryId)) {
          invalidBills.add(billId);
          continue;
        }
        current.beneficiaryIds.add(beneficiaryId);
        billItems[itemId] = (
          name: current.name,
          categoryCode: current.categoryCode,
          lineTotalVnd: current.lineTotalVnd,
          recordedAt: current.recordedAt,
          beneficiaryIds: current.beneficiaryIds,
          uniqueBeneficiaries: current.uniqueBeneficiaries,
          shareSum: current.shareSum + BigInt.from(share),
        );
      }
    }

    final rows = <BeneficiaryHistoryItem>[];
    for (final billEntry in itemsByBill.entries) {
      if (invalidBills.contains(billEntry.key) || billEntry.value.isEmpty) {
        continue;
      }
      final validBill = billEntry.value.values.every(
        (item) =>
            item.beneficiaryIds.isNotEmpty &&
            item.shareSum == BigInt.from(item.lineTotalVnd),
      );
      if (!validBill) continue;
      for (final item in billEntry.value.values) {
        rows.add(BeneficiaryHistoryItem(
          billId: billEntry.key,
          scopeNamespace: scopeNamespace,
          groupId: null,
          status: BillStatus.confirmed,
          itemName: item.name,
          beneficiaryIds: item.beneficiaryIds,
          categoryCode: item.categoryCode,
          recordedAt: item.recordedAt,
        ));
      }
    }

    final unmodifiable = List<BeneficiaryHistoryItem>.unmodifiable(rows);
    _cachedGuestSignature = signature;
    _cachedGuestRows = unmodifiable;
    return unmodifiable;
  }

  Future<List<BeneficiaryHistoryItem>> _loadFromRepositorySnapshot({
    required String scopeNamespace,
    required String? groupId,
  }) async {
    final page = await repository.listBills(
      BillFilter(groupId: groupId, limit: _fallbackBatchLimit, offset: 0),
    );
    _requireFresh(page);

    final seenBills = <String>{};
    final validBills = <BillDetail>[];
    for (final bill in page.data) {
      if (bill.id.trim().isEmpty || !seenBills.add(bill.id)) {
        throw StateError('History snapshot did not return unique bill IDs');
      }
      if (!_matches(bill, groupId) || !_hasItemAllocations(bill)) {
        continue;
      }
      validBills.add(bill);
    }
    _checkActive();
    return _projectBills(
      bills: validBills,
      scopeNamespace: scopeNamespace,
      groupId: groupId,
    );
  }

  List<BeneficiaryHistoryItem> _projectBills({
    required Iterable<BillDetail> bills,
    required String scopeNamespace,
    required String? groupId,
  }) {
    final rows = <BeneficiaryHistoryItem>[];
    for (final bill in bills) {
      if (!_matches(bill, groupId) || !_hasItemAllocations(bill)) continue;
      final recordedAt =
          DateTime.tryParse(bill.confirmedAt ?? '')?.toUtc() ??
              DateTime.tryParse(bill.purchaseDate)?.toUtc() ??
              DateTime.tryParse(bill.createdAt)?.toUtc();
      for (final item in bill.items) {
        rows.add(BeneficiaryHistoryItem(
          billId: bill.id,
          scopeNamespace: scopeNamespace,
          groupId: bill.groupId,
          status: bill.status,
          itemName: item.name,
          beneficiaryIds: item.allocations.map((a) => a.beneficiaryId),
          categoryCode: item.categoryCode.jsonValue,
          recordedAt: recordedAt,
        ));
      }
    }
    return List.unmodifiable(rows);
  }
}

class _CachedBillItem {
  const _CachedBillItem({
    required this.name,
    required this.categoryCode,
    required this.beneficiaryIds,
  });

  final String name;
  final String? categoryCode;
  final List<String> beneficiaryIds;
}

class _CachedBill {
  const _CachedBill({
    required this.id,
    required this.groupId,
    required this.version,
    required this.isConfirmed,
    required this.hasAllocations,
    required this.recordedAt,
    required this.items,
  });

  final String id;
  final String? groupId;
  final int version;
  final bool isConfirmed;
  final bool hasAllocations;
  final DateTime? recordedAt;
  final List<_CachedBillItem> items;
}
