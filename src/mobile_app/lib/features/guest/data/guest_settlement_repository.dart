import 'package:sqflite/sqflite.dart';
import '../../../core/storage/exma_local_db.dart';
import '../../bills/data/mock_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
import '../../home/domain/counterparty_debt.dart';
import '../domain/guest_debt_models.dart';
import 'guest_bill_repository.dart';

typedef _LocalSettlementRecord = ({int settledAmountVnd, String settledAt});

/// Computes offline Guest debt totals, counterparties, and per-bill obligations
/// strictly from confirmed `DIRECT` bills and recorded local settlements.
GuestDebtsOverview _computeGuestOverview({
  required String guestOwnerId,
  required List<BillDetail> vaultBills,
  required Map<String, String> participantNames,
  required Map<(String, String), _LocalSettlementRecord> settlements,
}) {
  final namesById = <String, String>{};
  void rememberName(String id, String? rawName) {
    final clean = rawName?.trim();
    if (id.isNotEmpty && clean != null && clean.isNotEmpty) {
      namesById.putIfAbsent(id, () => clean);
    }
  }

  for (final entry in participantNames.entries) {
    rememberName(entry.key, entry.value);
  }

  final netByPeer = <String, int>{};
  final sharedBillsByPeer = <String, Set<String>>{};
  final openBillsByPeer = <String, Set<String>>{};
  final entries = <GuestDebtBillEntry>[];

  for (final bill in vaultBills) {
    if (bill.scope != BillScopeType.direct ||
        bill.status != BillStatus.confirmed) {
      continue;
    }
    for (final summary in bill.participantSummaries) {
      rememberName(summary.userId, summary.displayName);
    }

    final shareByUser = <String, int>{};
    for (final item in bill.items) {
      for (final alloc in item.allocations) {
        rememberName(alloc.beneficiaryId, alloc.displayName);
        if (alloc.shareAmountVnd > 0) {
          shareByUser.update(
            alloc.beneficiaryId,
            (v) => v + alloc.shareAmountVnd,
            ifAbsent: () => alloc.shareAmountVnd,
          );
        }
      }
    }

    if (bill.discountVnd != 0 || bill.extraFeeVnd != 0) {
      for (final s in bill.participantSummaries) {
        shareByUser[s.userId] = s.consumedVnd;
      }
    }
    for (final entry in shareByUser.entries) {
      final beneficiaryId = entry.key;
      final shareAmount = entry.value;
      if (beneficiaryId == bill.payerId || shareAmount <= 0) continue;

      final String? peerId;
      final int grossSigned;
      if (bill.payerId == guestOwnerId) {
        peerId = beneficiaryId;
        grossSigned = shareAmount;
      } else if (beneficiaryId == guestOwnerId) {
        peerId = bill.payerId;
        grossSigned = -shareAmount;
      } else {
        peerId = null;
        grossSigned = 0;
      }
      if (peerId == null || peerId.isEmpty) continue;

      final record = settlements[(bill.id, peerId)];
      final grossAbs = grossSigned.abs();
      final settledAbs = (record?.settledAmountVnd ?? 0).clamp(0, grossAbs);
      final remainingAbs = grossAbs - settledAbs;
      final remainingSigned = grossSigned > 0 ? remainingAbs : -remainingAbs;
      final peerName = namesById[peerId] ?? peerId;

      entries.add(
        GuestDebtBillEntry(
          billId: bill.id,
          billTitle: bill.title,
          purchaseDate: bill.purchaseDate,
          counterpartyId: peerId,
          counterpartyName: peerName,
          grossSignedVnd: grossSigned,
          settledAmountVnd: settledAbs,
          remainingSignedVnd: remainingSigned,
          settledAt: settledAbs > 0 ? record?.settledAt : null,
        ),
      );

      netByPeer.update(
        peerId,
        (v) => v + remainingSigned,
        ifAbsent: () => remainingSigned,
      );
      sharedBillsByPeer.putIfAbsent(peerId, () => <String>{}).add(bill.id);
      if (remainingSigned != 0) {
        openBillsByPeer.putIfAbsent(peerId, () => <String>{}).add(bill.id);
      }
    }
  }

  final counterparties = <CounterpartyDebtDto>[
    for (final peerId in sharedBillsByPeer.keys)
      CounterpartyDebtDto(
        userId: peerId,
        displayName: namesById[peerId] ?? peerId,
        netBalanceVnd: netByPeer[peerId] ?? 0,
        sharedBillCount: sharedBillsByPeer[peerId]?.length ?? 0,
        openBillCount: openBillsByPeer[peerId]?.length ?? 0,
      ),
  ];

  counterparties.sort((a, b) {
    final absCmp = b.netBalanceVnd.abs().compareTo(a.netBalanceVnd.abs());
    if (absCmp != 0) return absCmp;
    final openCmp = b.openBillCount.compareTo(a.openBillCount);
    if (openCmp != 0) return openCmp;
    final sharedCmp = b.sharedBillCount.compareTo(a.sharedBillCount);
    if (sharedCmp != 0) return sharedCmp;
    final nameCmp = a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
    return nameCmp != 0 ? nameCmp : a.userId.compareTo(b.userId);
  });

  entries.sort((a, b) {
    if (a.isSettled != b.isSettled) return a.isSettled ? 1 : -1;
    final dateCmp = b.purchaseDate.compareTo(a.purchaseDate);
    return dateCmp != 0 ? dateCmp : b.billId.compareTo(a.billId);
  });

  var toReceive = 0;
  var toPay = 0;
  for (final cp in counterparties) {
    if (cp.netBalanceVnd > 0) {
      toReceive += cp.netBalanceVnd;
    } else if (cp.netBalanceVnd < 0) {
      toPay += -cp.netBalanceVnd;
    }
  }

  return GuestDebtsOverview(
    myToReceiveVnd: toReceive,
    myToPayVnd: toPay,
    counterparties: counterparties,
    entries: entries,
  );
}

/// Offline SQLite [GuestSettlementRepository] storing local settlement markers
/// in `guest_local_settlements` without touching server APIs or `account_read_cache`.
class SqliteGuestSettlementRepository implements GuestSettlementRepository {
  final ExmaLocalDb _localDb;
  final GuestBillRepository _billRepo;
  final String _guestOwnerId;

  SqliteGuestSettlementRepository(
    this._localDb, {
    GuestBillRepository? billRepository,
    String guestOwnerId = ExmaLocalDb.defaultGuestId,
  })  : _billRepo = billRepository ??
            GuestBillRepository(_localDb, guestOwnerId: guestOwnerId),
        _guestOwnerId = guestOwnerId;

  Future<Map<(String, String), _LocalSettlementRecord>> _loadSettlements() async {
    final db = await _localDb.database;
    final rows = await db.query('guest_local_settlements');
    return {
      for (final r in rows)
        (r['bill_id'] as String, r['counterparty_id'] as String): (
          settledAmountVnd: (r['settled_amount_vnd'] as int?) ?? 0,
          settledAt: (r['settled_at'] as String?) ?? '',
        ),
    };
  }

  @override
  Future<GuestDebtsOverview> getOverview() async {
    final billsEnv = await _billRepo.listBills(
      const BillFilterQuery(view: 'VAULT', scope: 'DIRECT', limit: 500),
    );
    final names = await _billRepo.listParticipantNames();
    final settlements = await _loadSettlements();
    return _computeGuestOverview(
      guestOwnerId: _guestOwnerId,
      vaultBills: billsEnv.data,
      participantNames: names,
      settlements: settlements,
    );
  }

  @override
  Future<List<GuestDebtBillEntry>> getPairEntries(String counterpartyId) async {
    final overview = await getOverview();
    return overview.entries
        .where((e) => e.counterpartyId == counterpartyId)
        .toList();
  }

  @override
  Future<void> markBillSettled({
    required String billId,
    required String counterpartyId,
    String? note,
  }) async {
    final entries = await getPairEntries(counterpartyId);
    final target = entries.where((e) => e.billId == billId).firstOrNull;
    if (target == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy khoản nợ cần tất toán.',
      );
    }

    final db = await _localDb.database;
    final cleanNote = note?.trim();
    await db.insert(
      'guest_local_settlements',
      {
        'bill_id': billId,
        'counterparty_id': counterpartyId,
        'settled_amount_vnd': target.grossSignedVnd.abs(),
        'settled_at': DateTime.now().toUtc().toIso8601String(),
        'note': (cleanNote != null && cleanNote.isNotEmpty) ? cleanNote : null,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> markCounterpartySettled({
    required String counterpartyId,
    String? note,
  }) async {
    final entries = await getPairEntries(counterpartyId);
    final openEntries = entries.where((e) => !e.isSettled).toList();
    if (openEntries.isEmpty) return;

    final db = await _localDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cleanNote = note?.trim();
    final storedNote =
        (cleanNote != null && cleanNote.isNotEmpty) ? cleanNote : null;
    await db.transaction((txn) async {
      for (final entry in openEntries) {
        await txn.insert(
          'guest_local_settlements',
          {
            'bill_id': entry.billId,
            'counterparty_id': counterpartyId,
            'settled_amount_vnd': entry.grossSignedVnd.abs(),
            'settled_at': nowIso,
            'note': storedNote,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> unmarkBillSettled({
    required String billId,
    required String counterpartyId,
  }) async {
    final db = await _localDb.database;
    await db.delete(
      'guest_local_settlements',
      where: 'bill_id = ? AND counterparty_id = ?',
      whereArgs: [billId, counterpartyId],
    );
  }
}

/// In-memory [GuestSettlementRepository] fallback used on Web where SQLite FFI
/// is unavailable (`kIsWeb`).
class MemoryGuestSettlementRepository implements GuestSettlementRepository {
  final MockBillRepository _billRepo;
  final String _guestOwnerId;
  final Map<(String, String), _LocalSettlementRecord> _settlements = {};

  MemoryGuestSettlementRepository(
    this._billRepo, {
    String guestOwnerId = ExmaLocalDb.defaultGuestId,
  }) : _guestOwnerId = guestOwnerId;

  @override
  Future<GuestDebtsOverview> getOverview() async {
    final billsEnv = await _billRepo.listBills(
      const BillFilterQuery(view: 'VAULT', scope: 'DIRECT', limit: 500),
    );
    return _computeGuestOverview(
      guestOwnerId: _guestOwnerId,
      vaultBills: billsEnv.data,
      participantNames: _billRepo.knownUserNames,
      settlements: _settlements,
    );
  }

  @override
  Future<List<GuestDebtBillEntry>> getPairEntries(String counterpartyId) async {
    final overview = await getOverview();
    return overview.entries
        .where((e) => e.counterpartyId == counterpartyId)
        .toList();
  }

  @override
  Future<void> markBillSettled({
    required String billId,
    required String counterpartyId,
    String? note,
  }) async {
    final entries = await getPairEntries(counterpartyId);
    final target = entries.where((e) => e.billId == billId).firstOrNull;
    if (target == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy khoản nợ cần tất toán.',
      );
    }
    _settlements[(billId, counterpartyId)] = (
      settledAmountVnd: target.grossSignedVnd.abs(),
      settledAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  @override
  Future<void> markCounterpartySettled({
    required String counterpartyId,
    String? note,
  }) async {
    final entries = await getPairEntries(counterpartyId);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    for (final entry in entries) {
      if (!entry.isSettled) {
        _settlements[(entry.billId, counterpartyId)] = (
          settledAmountVnd: entry.grossSignedVnd.abs(),
          settledAt: nowIso,
        );
      }
    }
  }

  @override
  Future<void> unmarkBillSettled({
    required String billId,
    required String counterpartyId,
  }) async {
    _settlements.remove((billId, counterpartyId));
  }
}
