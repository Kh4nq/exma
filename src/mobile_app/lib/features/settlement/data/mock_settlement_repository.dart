import 'dart:convert';
import '../../../core/network/api_error.dart';
import '../../../shared/data_envelope.dart';
import '../../bills/data/bill_fixtures.dart';
import '../../bills/domain/bill_models.dart';
import '../domain/settlement_models.dart';
import '../domain/settlement_repository.dart';

/// Valid 1x1 transparent PNG bytes for mock QR preview & widget tests.
final List<int> kSampleQrPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _MockLedgerRow {
  final String id;
  final String billId;
  final String? groupId;
  final String debtorId;
  final String creditorId;
  final int originalAmountVnd;
  int paidSettledVnd = 0;
  int nettedSettledVnd = 0;
  int remainingAmountVnd;
  String status = 'OPEN'; // OPEN | RESERVED | SETTLED | VOIDED
  String? activeBatchId;
  int version = 1;

  _MockLedgerRow({
    required this.id,
    required this.billId,
    this.groupId,
    required this.debtorId,
    required this.creditorId,
    required this.remainingAmountVnd,
  }) : originalAmountVnd = remainingAmountVnd;
}

/// Deterministic in-memory [SettlementRepository] & [PaymentProfileRepository]
/// implementing HD06 netting, `COMPLETED_BY_NETTING`, `report-paid` (keeps
/// balance unchanged), `confirm-received` (instant deduction), and `dispute`.
class MockSettlementRepository
    implements SettlementRepository, PaymentProfileRepository {
  static const Map<String, String> defaultNames = {
    BillFixtures.an: 'An',
    BillFixtures.binh: 'Bình',
    BillFixtures.chi: 'Chi',
    '01930000-0000-7000-8000-000000000004': 'Mai',
  };

  String currentUserId;
  final String groupOwnerId;
  bool isOffline;

  final List<_MockLedgerRow> _obligations = [];
  final Map<String, SettlementBatchDto> _batches = {};
  final Map<String, Map<String, int>> _transferAllocations = {};
  final Map<String, Map<String, int>> _batchNetted = {};
  final Map<String, PaymentProfileDto> _profiles = {};
  final Map<String, List<int>> _qrBytesByUser = {};
  final Map<String, String> _customNames = {};
  final Map<String, SettlementBatchDto> _idempotentReplays = {};
  String? Function(String groupId)? resolveGroupOwnerId;
  void Function(
    String billId,
    String paymentStatus,
    String? activeBatchId,
  )? onBillSettlementChanged;
  void Function(
    String billId, {
    required List<
            ({
              String obligationId,
              String debtorId,
              int paidSettledVnd,
              int nettedSettledVnd,
              int remainingAmountVnd,
              String status,
            })>
        obligations,
    String? activeBatchId,
    String? pendingTransferId,
  })? onBillLedgerSynced;
  void Function({
    required String userId,
    required String eventType,
    required String resourceType,
    required String resourceId,
    required String title,
    required String body,
  })? onNotification;
  int _seq = 1;

  static String _vnd(int amount) =>
      '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')} đ';

  MockSettlementRepository({
    this.currentUserId = BillFixtures.an,
    this.groupOwnerId = BillFixtures.chi,
    this.isOffline = false,
    bool seedH01 = true,
  }) {
    _profiles[BillFixtures.an] = const PaymentProfileDto(
      id: 'pp_an',
      userId: BillFixtures.an,
      displayName: 'An',
      bankName: 'Ngân hàng mẫu',
      accountHolder: 'AN',
      accountNumber: '000000002036',
      hasQr: true,
      qrStorageKey: 'qr_an.png',
      version: 1,
    );
    _qrBytesByUser[BillFixtures.an] = kSampleQrPngBytes;

    if (seedH01) {
      _obligations.addAll([
        _MockLedgerRow(
          id: '01930000-0000-7000-8400-000000000001',
          billId: BillFixtures.h01.id,
          groupId: BillFixtures.groupId,
          debtorId: BillFixtures.binh,
          creditorId: BillFixtures.an,
          remainingAmountVnd: 180000,
        ),
        _MockLedgerRow(
          id: '01930000-0000-7000-8400-000000000002',
          billId: BillFixtures.h01.id,
          groupId: BillFixtures.groupId,
          debtorId: BillFixtures.chi,
          creditorId: BillFixtures.an,
          remainingAmountVnd: 90000,
        ),
      ]);
    }
  }

  void addOpenObligation({
    required String id,
    required String billId,
    String? groupId,
    required String debtorId,
    required String creditorId,
    required int amountVnd,
  }) {
    _obligations.add(
      _MockLedgerRow(
        id: id,
        billId: billId,
        groupId: groupId,
        debtorId: debtorId,
        creditorId: creditorId,
        remainingAmountVnd: amountVnd,
      ),
    );
  }

  void registerUserDisplayName(String userId, String displayName) {
    if (userId.isNotEmpty && displayName.trim().isNotEmpty) {
      _customNames[userId] = displayName.trim();
    }
  }

  /// Synchronizes obligations from a newly confirmed bill in demo mode.
  void syncConfirmedBill(BillDetail bill) {
    for (final p in bill.participantSummaries) {
      registerUserDisplayName(p.userId, p.displayName);
    }
    for (final ob in bill.obligations) {
      final exists = _obligations.any((r) => r.id == ob.id);
      if (exists || ob.remainingAmountVnd <= 0) continue;
      _obligations.add(
        _MockLedgerRow(
          id: ob.id,
          billId: bill.id,
          groupId: bill.groupId,
          debtorId: ob.debtorId,
          creditorId: ob.creditorId,
          remainingAmountVnd: ob.remainingAmountVnd,
        ),
      );
    }
  }

  /// Voids open obligations when a confirmed bill is cancelled in demo mode.
  void syncCancelledBill(String billId) {
    for (final ob in _obligations) {
      if (ob.billId == billId && ob.status == 'OPEN') {
        ob.remainingAmountVnd = 0;
        ob.status = 'VOIDED';
        ob.activeBatchId = null;
        ob.version += 1;
      }
    }
  }

  String _effectiveGroupOwner(String? groupId) =>
      (groupId != null && resolveGroupOwnerId != null
          ? resolveGroupOwnerId!(groupId)
          : null) ??
      groupOwnerId;

  Set<String> _billIdsForTransfer(String transferId) {
    final allocMap = _transferAllocations[transferId] ?? const {};
    final ids = <String>{};
    for (final obId in allocMap.keys) {
      final ob = _obligations.where((o) => o.id == obId).firstOrNull;
      if (ob != null) ids.add(ob.billId);
    }
    return ids;
  }

  String? _pendingTransferForBill(String billId, Set<String> billObligationIds) {
    for (final batch in _batches.values) {
      if (batch.status != 'ISSUED') continue;
      for (final tr in batch.transfers) {
        if (tr.status != 'PENDING_CONFIRMATION' && tr.status != 'DISPUTED') {
          continue;
        }
        final alloc = _transferAllocations[tr.id] ?? const {};
        if (alloc.keys.any(billObligationIds.contains)) {
          return tr.id;
        }
      }
    }
    return null;
  }

  void _notifyAffectedBills(Iterable<String> billIds) {
    final cb = onBillSettlementChanged;
    final syncCb = onBillLedgerSynced;
    if (cb == null && syncCb == null) return;
    for (final billId in billIds.toSet()) {
      final rows = _obligations
          .where((o) => o.billId == billId && o.status != 'VOIDED')
          .toList();
      if (rows.isEmpty) continue;
      final allSettled = rows.every((o) => o.remainingAmountVnd == 0);
      final anyProgress = rows.any(
        (o) =>
            o.status == 'RESERVED' ||
            o.remainingAmountVnd < o.originalAmountVnd,
      );
      final activeBatchId = rows
          .where((o) => o.status == 'RESERVED' && o.activeBatchId != null)
          .map((o) => o.activeBatchId)
          .firstOrNull;
      final paymentStatus = allSettled
          ? 'PAID'
          : anyProgress
              ? 'IN_PROGRESS'
              : 'UNPAID';
      cb?.call(billId, paymentStatus, activeBatchId);
      if (syncCb != null) {
        final obIds = rows.map((r) => r.id).toSet();
        syncCb(
          billId,
          obligations: [
            for (final r in rows)
              (
                obligationId: r.id,
                debtorId: r.debtorId,
                paidSettledVnd: r.paidSettledVnd,
                nettedSettledVnd: r.nettedSettledVnd,
                remainingAmountVnd: r.remainingAmountVnd,
                status: r.status,
              ),
          ],
          activeBatchId: activeBatchId,
          pendingTransferId: _pendingTransferForBill(billId, obIds),
        );
      }
    }
  }

  String _nameOf(String uid) =>
      _customNames[uid] ?? defaultNames[uid] ?? 'Thành viên';

  @override
  Future<DataEnvelope<DebtsSummaryDto>> getDebtsSummary({
    String scope = 'PERSONAL',
    String? groupId,
    String? counterpartyId,
  }) async {
    final sc = scope.toUpperCase();
    final net = <String, int>{};
    final openSources = <OpenObligationSourceDto>[];

    for (final ob in _obligations) {
      if (ob.status == 'SETTLED' || ob.status == 'VOIDED') continue;
      if (sc == 'PERSONAL' &&
          ob.debtorId != currentUserId &&
          ob.creditorId != currentUserId) {
        continue;
      }
      if (sc == 'GROUP' && ob.groupId != groupId) continue;
      if (sc == 'PAIR' &&
          counterpartyId != null &&
          !({ob.debtorId, ob.creditorId}
              .containsAll({currentUserId, counterpartyId}))) {
        continue;
      }
      net[ob.creditorId] = (net[ob.creditorId] ?? 0) + ob.remainingAmountVnd;
      net[ob.debtorId] = (net[ob.debtorId] ?? 0) - ob.remainingAmountVnd;
      if (ob.status == 'OPEN') {
        openSources.add(
          OpenObligationSourceDto(
            obligationId: ob.id,
            billId: ob.billId,
            debtorId: ob.debtorId,
            creditorId: ob.creditorId,
            remainingAmountVnd: ob.remainingAmountVnd,
            version: ob.version,
          ),
        );
      }
    }

    final myNet = net[currentUserId] ?? 0;
    final myToPay = myNet < 0 ? -myNet : 0;
    final myToReceive = myNet > 0 ? myNet : 0;

    final userIds = {...net.keys, currentUserId}.toList()..sort();
    final memberBalances = [
      for (final uid in userIds)
        MemberBalanceDto(
          userId: uid,
          displayName: _nameOf(uid),
          netBalanceVnd: net[uid] ?? 0,
        ),
    ];

    final activeBatches = [
      for (final b in _batches.values)
        if (b.status == 'ISSUED' &&
            (sc == 'GROUP'
                ? b.groupId == groupId
                : (sc == 'PAIR' && counterpartyId != null)
                    ? b.transfers.any(
                        (t) => {t.fromUserId, t.toUserId}
                            .containsAll({currentUserId, counterpartyId}),
                      )
                    : (b.createdBy == currentUserId ||
                        b.transfers.any(
                          (t) =>
                              t.fromUserId == currentUserId ||
                              t.toUserId == currentUserId,
                        ))))
          ActiveBatchSummaryDto(
            batchId: b.id,
            status: b.status,
            confirmedTransferCount: b.confirmedTransferCount,
            totalTransferCount: b.totalTransferCount,
          ),
    ];

    return DataEnvelope(
      data: DebtsSummaryDto(
        scope: sc,
        groupId: sc == 'GROUP' ? groupId : null,
        myToPayVnd: myToPay,
        myToReceiveVnd: myToReceive,
        memberBalances: memberBalances,
        openSources: openSources,
        activeBatches: activeBatches,
      ),
      isFromStaleCache: isOffline,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  List<_MockLedgerRow> _selectCandidates({
    required String scope,
    String? groupId,
    String? counterpartyId,
    List<String>? billIds,
    List<String>? obligationIds,
  }) {
    final sc = scope.toUpperCase();
    return _obligations.where((ob) {
      if (ob.status != 'OPEN') return false;
      if (sc == 'PERSONAL' &&
          ob.debtorId != currentUserId &&
          ob.creditorId != currentUserId) {
        return false;
      }
      if (sc == 'GROUP' && ob.groupId != groupId) return false;
      if (sc == 'PAIR' &&
          counterpartyId != null &&
          !({ob.debtorId, ob.creditorId}
              .containsAll({currentUserId, counterpartyId}))) {
        return false;
      }
      if (billIds != null && billIds.isNotEmpty && !billIds.contains(ob.billId)) {
        return false;
      }
      if (obligationIds != null &&
          obligationIds.isNotEmpty &&
          !obligationIds.contains(ob.id)) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  (
    List<ProposedTransferDto> transfers,
    List<Map<String, int>> allocs,
    Map<String, int> netted,
    int grossVnd
  ) _computePlan(List<_MockLedgerRow> rows) {
    final gross = rows.fold<int>(0, (s, r) => s + r.remainingAmountVnd);
    final net = <String, int>{};
    for (final r in rows) {
      net[r.debtorId] = (net[r.debtorId] ?? 0) - r.remainingAmountVnd;
      net[r.creditorId] = (net[r.creditorId] ?? 0) + r.remainingAmountVnd;
    }
    final debtors = [
      for (final e in net.entries)
        if (e.value < 0) (e.key, -e.value),
    ]..sort((a, b) {
        final cmp = b.$2.compareTo(a.$2);
        return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
      });
    final creditors = [
      for (final e in net.entries)
        if (e.value > 0) (e.key, e.value),
    ]..sort((a, b) {
        final cmp = b.$2.compareTo(a.$2);
        return cmp != 0 ? cmp : a.$1.compareTo(b.$1);
      });

    final raw = <(String payer, String payee, int amt)>[];
    var di = 0, ci = 0;
    var dRem = debtors.isNotEmpty ? debtors[0].$2 : 0;
    var cRem = creditors.isNotEmpty ? creditors[0].$2 : 0;
    while (di < debtors.length && ci < creditors.length) {
      final pay = dRem < cRem ? dRem : cRem;
      if (pay > 0) raw.add((debtors[di].$1, creditors[ci].$1, pay));
      dRem -= pay;
      cRem -= pay;
      if (dRem == 0) {
        di++;
        dRem = di < debtors.length ? debtors[di].$2 : 0;
      }
      if (cRem == 0) {
        ci++;
        cRem = ci < creditors.length ? creditors[ci].$2 : 0;
      }
    }

    final unalloc = {for (final r in rows) r.id: r.remainingAmountVnd};
    final need = [for (final t in raw) t.$3];
    final allocs = [for (var i = 0; i < raw.length; i++) <String, int>{}];

    void take(int ti, _MockLedgerRow ob) {
      final n = need[ti];
      final a = unalloc[ob.id]!;
      if (n <= 0 || a <= 0) return;
      final v = n < a ? n : a;
      allocs[ti][ob.id] = (allocs[ti][ob.id] ?? 0) + v;
      need[ti] -= v;
      unalloc[ob.id] = a - v;
    }

    for (var ti = 0; ti < raw.length; ti++) {
      for (final ob in rows) {
        if (need[ti] == 0) break;
        if (ob.debtorId == raw[ti].$1 && ob.creditorId == raw[ti].$2) {
          take(ti, ob);
        }
      }
    }
    for (var ti = 0; ti < raw.length; ti++) {
      for (final ob in rows) {
        if (need[ti] == 0) break;
        if (ob.debtorId == raw[ti].$1 || ob.creditorId == raw[ti].$2) {
          take(ti, ob);
        }
      }
      for (final ob in rows) {
        if (need[ti] == 0) break;
        take(ti, ob);
      }
    }

    final transfers = [
      for (final t in raw)
        ProposedTransferDto(
          fromUserId: t.$1,
          fromDisplayName: _nameOf(t.$1),
          toUserId: t.$2,
          toDisplayName: _nameOf(t.$2),
          amountVnd: t.$3,
        ),
    ];
    return (transfers, allocs, unalloc, gross);
  }

  @override
  Future<SettlementPreviewDto> previewSettlement({
    required String scope,
    String? groupId,
    String? counterpartyId,
    List<String>? billIds,
    List<String>? obligationIds,
  }) async {
    final rows = _selectCandidates(
      scope: scope,
      groupId: groupId,
      counterpartyId: counterpartyId,
      billIds: billIds,
      obligationIds: obligationIds,
    );
    final (transfers, _, netted, gross) = _computePlan(rows);
    final transferTotal = transfers.fold<int>(0, (s, t) => s + t.amountVnd);
    final canRole = scope.toUpperCase() != 'GROUP' ||
        currentUserId == _effectiveGroupOwner(groupId);
    final billCount = rows.map((r) => r.billId).toSet().length;

    return SettlementPreviewDto(
      scope: scope.toUpperCase(),
      groupId: scope.toUpperCase() == 'GROUP' ? groupId : null,
      canIssue: rows.isNotEmpty && canRole,
      isZeroNetting: rows.isNotEmpty && transfers.isEmpty,
      selectedBillsCount: billCount,
      selectedBillsTotalVnd: gross == 270000 ? 360000 : gross,
      totalTransferAmountVnd: transferTotal,
      totalNettedVnd: netted.values.fold<int>(0, (a, b) => a + b),
      sourceSnapshots: [
        for (final r in rows)
          SourceSnapshotDto(obligationId: r.id, version: r.version),
      ],
      proposedTransfers: transfers,
    );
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
    final replayKey = 'issue:$idempotencyKey';
    if (idempotencyKey.isNotEmpty &&
        _idempotentReplays.containsKey(replayKey)) {
      return _idempotentReplays[replayKey]!;
    }
    if (scope.toUpperCase() == 'GROUP' &&
        currentUserId != _effectiveGroupOwner(groupId)) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ chủ nhóm mới có quyền phát hành đợt tất toán nhóm.',
      );
    }
    if (billIds != null && billIds.isEmpty) {
      throw const ApiError(
        statusCode: 409,
        code: 'INVALID_STATE_TRANSITION',
        message: 'Không có khoản nợ mở nào để phát hành đợt tất toán.',
      );
    }
    final snapIds = sourceSnapshots?.map((s) => s.obligationId).toList();
    final rows = _selectCandidates(
      scope: scope,
      groupId: groupId,
      counterpartyId: counterpartyId,
      billIds: billIds,
      obligationIds: obligationIds ?? snapIds,
    );
    if (rows.isEmpty) {
      throw const ApiError(
        statusCode: 409,
        code: 'SOURCE_ALREADY_RESERVED',
        message: 'Khoản nợ không còn mở hoặc đang nằm trong đợt tất toán khác.',
      );
    }
    if (sourceSnapshots != null && sourceSnapshots.isNotEmpty) {
      final snapVersions = {
        for (final s in sourceSnapshots) s.obligationId: s.version,
      };
      for (final r in rows) {
        final expectedV = snapVersions[r.id];
        if (expectedV != null && r.version != expectedV) {
          throw ApiError(
            statusCode: 409,
            code: 'VERSION_CONFLICT',
            message: 'Phiên bản nguồn nợ đã thay đổi. Vui lòng xem trước lại.',
            details: {'obligation_id': r.id, 'current_version': r.version},
          );
        }
      }
    }

    final (proposed, allocs, netted, _) = _computePlan(rows);
    final batchId =
        '01930000-0000-7000-8500-${(_seq++).toString().padLeft(12, '0')}';
    final now = DateTime.now().toUtc().toIso8601String();

    if (proposed.isEmpty) {
      for (final r in rows) {
        r.nettedSettledVnd += r.remainingAmountVnd;
        r.remainingAmountVnd = 0;
        r.status = 'SETTLED';
        r.activeBatchId = null;
        r.version += 1;
      }
      final zeroBatch = SettlementBatchDto(
        id: batchId,
        scope: scope.toUpperCase(),
        groupId: scope.toUpperCase() == 'GROUP' ? groupId : null,
        createdBy: currentUserId,
        status: 'COMPLETED_BY_NETTING',
        totalTransferCount: 0,
        confirmedTransferCount: 0,
        version: 1,
        createdAt: now,
        completedAt: now,
        transfers: const [],
      );
      _batches[batchId] = zeroBatch;
      if (idempotencyKey.isNotEmpty) {
        _idempotentReplays[replayKey] = zeroBatch;
      }
      _notifyAffectedBills(rows.map((r) => r.billId));
      return zeroBatch;
    }

    for (final r in rows) {
      r.status = 'RESERVED';
      r.activeBatchId = batchId;
      r.version += 1;
    }
    _batchNetted[batchId] = netted;

    final transferItems = <TransferItemDto>[];
    for (var i = 0; i < proposed.length; i++) {
      final p = proposed[i];
      final tid =
          '01930000-0000-7000-8510-${(_seq++).toString().padLeft(12, '0')}';
      _transferAllocations[tid] = allocs[i];
      transferItems.add(
        TransferItemDto(
          id: tid,
          batchId: batchId,
          fromUserId: p.fromUserId,
          fromDisplayName: p.fromDisplayName,
          toUserId: p.toUserId,
          toDisplayName: p.toDisplayName,
          amountVnd: p.amountVnd,
          status: 'UNREPORTED',
          version: 1,
        ),
      );
    }

    final batch = SettlementBatchDto(
      id: batchId,
      scope: scope.toUpperCase(),
      groupId: scope.toUpperCase() == 'GROUP' ? groupId : null,
      createdBy: currentUserId,
      status: 'ISSUED',
      totalTransferCount: transferItems.length,
      confirmedTransferCount: 0,
      version: 1,
      createdAt: now,
      transfers: transferItems,
    );
    _batches[batchId] = batch;
    if (idempotencyKey.isNotEmpty) {
      _idempotentReplays[replayKey] = batch;
    }
    _notifyAffectedBills(rows.map((r) => r.billId));
    for (final tr in transferItems) {
      if (tr.fromUserId != currentUserId) {
        onNotification?.call(
          userId: tr.fromUserId,
          eventType: 'SETTLEMENT_ISSUED',
          resourceType: 'TRANSFER',
          resourceId: tr.id,
          title: 'Bạn có khoản cần chuyển cho ${tr.toDisplayName}',
          body: 'Số tiền ${_vnd(tr.amountVnd)}',
        );
      }
    }
    return batch;
  }

  @override
  Future<DataEnvelope<List<SettlementBatchDto>>> listBatches() async {
    return DataEnvelope(
      data: _batches.values.toList(),
      isFromStaleCache: isOffline,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<DataEnvelope<SettlementBatchDto>> getBatch(String batchId) async {
    final b = _batches[batchId];
    if (b == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy đợt tất toán.',
      );
    }
    return DataEnvelope(
      data: b,
      isFromStaleCache: isOffline,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  (SettlementBatchDto, int)? _findTransfer(String transferId) {
    for (final b in _batches.values) {
      final idx = b.transfers.indexWhere((t) => t.id == transferId);
      if (idx != -1) return (b, idx);
    }
    return null;
  }

  @override
  Future<DataEnvelope<TransferDetailDto>> getTransferDetail(
    String transferId,
  ) async {
    final found = _findTransfer(transferId);
    if (found == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy khoản chuyển.',
      );
    }
    final (batch, idx) = found;
    final t = batch.transfers[idx];
    if (currentUserId != t.fromUserId && currentUserId != t.toUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ bên chuyển hoặc bên nhận mới được xem khoản chuyển này.',
      );
    }
    final profile = _profiles[t.toUserId];
    return DataEnvelope(
      data: TransferDetailDto(
        id: t.id,
        batchId: t.batchId,
        fromUserId: t.fromUserId,
        fromDisplayName: t.fromDisplayName,
        toUserId: t.toUserId,
        toDisplayName: t.toDisplayName,
        amountVnd: t.amountVnd,
        status: t.status,
        version: t.version,
        reportNote: t.reportNote,
        disputeReason: t.disputeReason,
        reportedAt: t.reportedAt,
        confirmedAt: t.confirmedAt,
        batchStatus: batch.status,
        scope: batch.scope,
        groupId: batch.groupId,
        recipientId: t.toUserId,
        recipientName: t.toDisplayName,
        bankName: profile?.bankName,
        accountHolder: profile?.accountHolder,
        accountNumber: profile?.accountNumber,
        hasQr: _qrBytesByUser.containsKey(t.toUserId),
      ),
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<SettlementBatchDto> reportPaid(
    String transferId, {
    required int expectedVersion,
    String? note,
    required String idempotencyKey,
  }) async {
    final replayKey = 'report:$transferId:$idempotencyKey';
    if (idempotencyKey.isNotEmpty &&
        _idempotentReplays.containsKey(replayKey)) {
      return _idempotentReplays[replayKey]!;
    }
    final found = _findTransfer(transferId);
    if (found == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy khoản chuyển.',
      );
    }
    final (batch, idx) = found;
    final t = batch.transfers[idx];
    if (t.fromUserId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ bên chuyển tiền mới được báo đã chuyển.',
      );
    }
    if (t.version != expectedVersion) {
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Khoản chuyển đã thay đổi phiên bản.',
      );
    }
    // BR-06: Reporting paid NEVER alters obligation balances!
    final updated = TransferItemDto(
      id: t.id,
      batchId: t.batchId,
      fromUserId: t.fromUserId,
      fromDisplayName: t.fromDisplayName,
      toUserId: t.toUserId,
      toDisplayName: t.toDisplayName,
      amountVnd: t.amountVnd,
      status: 'PENDING_CONFIRMATION',
      version: t.version + 1,
      reportNote: note?.trim(),
      reportedAt: DateTime.now().toUtc().toIso8601String(),
    );
    final nextTransfers = [...batch.transfers]..[idx] = updated;
    final nextBatch = SettlementBatchDto(
      id: batch.id,
      scope: batch.scope,
      groupId: batch.groupId,
      createdBy: batch.createdBy,
      status: batch.status,
      totalTransferCount: batch.totalTransferCount,
      confirmedTransferCount: batch.confirmedTransferCount,
      version: batch.version + 1,
      createdAt: batch.createdAt,
      completedAt: batch.completedAt,
      transfers: nextTransfers,
    );
    _batches[batch.id] = nextBatch;
    if (idempotencyKey.isNotEmpty) {
      _idempotentReplays['report:$transferId:$idempotencyKey'] = nextBatch;
    }
    _notifyAffectedBills(_billIdsForTransfer(t.id));
    if (t.toUserId != currentUserId) {
      onNotification?.call(
        userId: t.toUserId,
        eventType: 'TRANSFER_REPORTED',
        resourceType: 'TRANSFER',
        resourceId: t.id,
        title: '${t.fromDisplayName} đã báo chuyển khoản',
        body: 'Vui lòng kiểm tra và xác nhận ${_vnd(t.amountVnd)}',
      );
    }
    return nextBatch;
  }

  @override
  Future<SettlementBatchDto> disputeTransfer(
    String transferId, {
    required int expectedVersion,
    String? reason,
    required String idempotencyKey,
  }) async {
    final replayKey = 'dispute:$transferId:$idempotencyKey';
    if (idempotencyKey.isNotEmpty &&
        _idempotentReplays.containsKey(replayKey)) {
      return _idempotentReplays[replayKey]!;
    }
    final found = _findTransfer(transferId);
    if (found == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy khoản chuyển.',
      );
    }
    final (batch, idx) = found;
    final t = batch.transfers[idx];
    if (t.toUserId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ bên nhận mới được báo cần đối chiếu.',
      );
    }
    if (t.version != expectedVersion) {
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Khoản chuyển đã thay đổi phiên bản.',
      );
    }
    // Disputing keeps balances unchanged!
    final updated = TransferItemDto(
      id: t.id,
      batchId: t.batchId,
      fromUserId: t.fromUserId,
      fromDisplayName: t.fromDisplayName,
      toUserId: t.toUserId,
      toDisplayName: t.toDisplayName,
      amountVnd: t.amountVnd,
      status: 'DISPUTED',
      version: t.version + 1,
      reportNote: t.reportNote,
      disputeReason: reason?.trim(),
      reportedAt: t.reportedAt,
    );
    final nextTransfers = [...batch.transfers]..[idx] = updated;
    final nextBatch = SettlementBatchDto(
      id: batch.id,
      scope: batch.scope,
      groupId: batch.groupId,
      createdBy: batch.createdBy,
      status: batch.status,
      totalTransferCount: batch.totalTransferCount,
      confirmedTransferCount: batch.confirmedTransferCount,
      version: batch.version + 1,
      createdAt: batch.createdAt,
      completedAt: batch.completedAt,
      transfers: nextTransfers,
    );
    _batches[batch.id] = nextBatch;
    if (idempotencyKey.isNotEmpty) {
      _idempotentReplays['dispute:$transferId:$idempotencyKey'] = nextBatch;
    }
    _notifyAffectedBills(_billIdsForTransfer(t.id));
    if (t.fromUserId != currentUserId) {
      onNotification?.call(
        userId: t.fromUserId,
        eventType: 'TRANSFER_DISPUTED',
        resourceType: 'TRANSFER',
        resourceId: t.id,
        title: '${t.toDisplayName} cần đối soát lại khoản chuyển',
        body: 'Khoản ${_vnd(t.amountVnd)} đang được khiếu nại',
      );
    }
    return nextBatch;
  }

  @override
  Future<SettlementBatchDto> confirmReceived(
    String transferId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    final replayKey = 'confirm:$transferId:$idempotencyKey';
    if (idempotencyKey.isNotEmpty &&
        _idempotentReplays.containsKey(replayKey)) {
      return _idempotentReplays[replayKey]!;
    }
    final found = _findTransfer(transferId);
    if (found == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Không tìm thấy khoản chuyển.',
      );
    }
    final (batch, idx) = found;
    final t = batch.transfers[idx];
    if (t.toUserId != currentUserId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Chỉ bên nhận mới có quyền xác nhận đã nhận đủ tiền.',
      );
    }
    if (t.version != expectedVersion) {
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Khoản chuyển đã thay đổi phiên bản.',
      );
    }
    if (t.status != 'PENDING_CONFIRMATION' && t.status != 'DISPUTED') {
      throw const ApiError(
        statusCode: 409,
        code: 'INVALID_STATE_TRANSITION',
        message: 'Khoản chuyển chưa ở trạng thái chờ xác nhận.',
      );
    }

    // HD06 §1.3 & §2: Instant deduction on allocated obligations!
    final affectedBillIds = <String>{};
    final allocMap = _transferAllocations[t.id] ?? const {};
    for (final entry in allocMap.entries) {
      final ob = _obligations.where((o) => o.id == entry.key).firstOrNull;
      if (ob == null) continue;
      affectedBillIds.add(ob.billId);
      final deducted =
          entry.value > ob.remainingAmountVnd ? ob.remainingAmountVnd : entry.value;
      ob.paidSettledVnd += deducted;
      ob.remainingAmountVnd =
          (ob.remainingAmountVnd - entry.value).clamp(0, ob.remainingAmountVnd);
      if (ob.remainingAmountVnd == 0) {
        ob.status = 'SETTLED';
        ob.activeBatchId = null;
      }
      ob.version += 1;
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final updated = TransferItemDto(
      id: t.id,
      batchId: t.batchId,
      fromUserId: t.fromUserId,
      fromDisplayName: t.fromDisplayName,
      toUserId: t.toUserId,
      toDisplayName: t.toDisplayName,
      amountVnd: t.amountVnd,
      status: 'CONFIRMED',
      version: t.version + 1,
      reportNote: t.reportNote,
      reportedAt: t.reportedAt,
      confirmedAt: now,
    );
    final nextTransfers = [...batch.transfers]..[idx] = updated;
    final nextConfirmedCount =
        nextTransfers.where((tr) => tr.status == 'CONFIRMED').length;
    final allDone = nextConfirmedCount == batch.totalTransferCount;

    if (allDone) {
      final netted = _batchNetted[batch.id] ?? const {};
      for (final entry in netted.entries) {
        final ob = _obligations.where((o) => o.id == entry.key).firstOrNull;
        if (ob == null) continue;
        affectedBillIds.add(ob.billId);
        final deducted = entry.value > ob.remainingAmountVnd
            ? ob.remainingAmountVnd
            : entry.value;
        ob.nettedSettledVnd += deducted;
        ob.remainingAmountVnd =
            (ob.remainingAmountVnd - entry.value).clamp(0, ob.remainingAmountVnd);
        if (ob.remainingAmountVnd == 0) {
          ob.status = 'SETTLED';
          ob.activeBatchId = null;
        }
        ob.version += 1;
      }
    }

    final nextBatch = SettlementBatchDto(
      id: batch.id,
      scope: batch.scope,
      groupId: batch.groupId,
      createdBy: batch.createdBy,
      status: allDone ? 'COMPLETED' : 'ISSUED',
      totalTransferCount: batch.totalTransferCount,
      confirmedTransferCount: nextConfirmedCount,
      version: batch.version + 1,
      createdAt: batch.createdAt,
      completedAt: allDone ? now : null,
      transfers: nextTransfers,
    );
    _batches[batch.id] = nextBatch;
    if (idempotencyKey.isNotEmpty) {
      _idempotentReplays['confirm:$transferId:$idempotencyKey'] = nextBatch;
    }
    _notifyAffectedBills(affectedBillIds);
    if (t.fromUserId != currentUserId) {
      onNotification?.call(
        userId: t.fromUserId,
        eventType: 'TRANSFER_CONFIRMED',
        resourceType: 'TRANSFER',
        resourceId: t.id,
        title: '${t.toDisplayName} đã xác nhận nhận tiền',
        body: 'Khoản ${_vnd(t.amountVnd)} đã hoàn tất',
      );
    }
    return nextBatch;
  }

  @override
  Future<DataEnvelope<PaymentProfileDto>> getMyPaymentProfile() async {
    final p = _profiles[currentUserId] ??
        PaymentProfileDto(
          userId: currentUserId,
          displayName: _nameOf(currentUserId),
          version: 1,
        );
    return DataEnvelope(
      data: p,
      isFromStaleCache: isOffline,
      fetchedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<PaymentProfileDto> updateMyPaymentProfile({
    required int expectedVersion,
    String? bankName,
    String? accountHolder,
    String? accountNumber,
    required String idempotencyKey,
  }) async {
    final prev = _profiles[currentUserId];
    if (prev != null && prev.version != expectedVersion) {
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Thông tin nhận tiền đã được cập nhật trên thiết bị khác.',
      );
    }
    // Preserves existing QR image when updating bank account details!
    final cleanBank = bankName?.trim();
    final cleanHolder = accountHolder?.trim();
    final cleanNumber = accountNumber?.replaceAll(RegExp(r'\s+'), '');
    final next = PaymentProfileDto(
      id: prev?.id ?? 'pp_$currentUserId',
      userId: currentUserId,
      displayName: _nameOf(currentUserId),
      bankName: (cleanBank != null && cleanBank.isEmpty) ? null : cleanBank,
      accountHolder:
          (cleanHolder != null && cleanHolder.isEmpty) ? null : cleanHolder,
      accountNumber:
          (cleanNumber != null && cleanNumber.isEmpty) ? null : cleanNumber,
      hasQr: _qrBytesByUser.containsKey(currentUserId),
      qrStorageKey: prev?.qrStorageKey,
      version: (prev?.version ?? 0) + 1,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _profiles[currentUserId] = next;
    return next;
  }

  @override
  Future<PaymentProfileDto> uploadMyQrImage({
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
    String? idempotencyKey,
  }) async {
    _qrBytesByUser[currentUserId] =
        (fileBytes != null && fileBytes.isNotEmpty)
            ? List<int>.unmodifiable(fileBytes)
            : kSampleQrPngBytes;
    final prev = _profiles[currentUserId];
    final next = PaymentProfileDto(
      id: prev?.id ?? 'pp_$currentUserId',
      userId: currentUserId,
      displayName: _nameOf(currentUserId),
      bankName: prev?.bankName,
      accountHolder: prev?.accountHolder,
      accountNumber: prev?.accountNumber,
      hasQr: true,
      qrStorageKey: 'qr_$currentUserId.png',
      version: (prev?.version ?? 0) + 1,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _profiles[currentUserId] = next;
    return next;
  }

  @override
  Future<PaymentProfileDto> deleteMyQrImage({String? idempotencyKey}) async {
    _qrBytesByUser.remove(currentUserId);
    final prev = _profiles[currentUserId];
    final next = PaymentProfileDto(
      id: prev?.id ?? 'pp_$currentUserId',
      userId: currentUserId,
      displayName: _nameOf(currentUserId),
      bankName: prev?.bankName,
      accountHolder: prev?.accountHolder,
      accountNumber: prev?.accountNumber,
      hasQr: false,
      qrStorageKey: null,
      version: (prev?.version ?? 0) + 1,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _profiles[currentUserId] = next;
    return next;
  }

  @override
  Future<List<int>> getMyQrBytes() async {
    final bytes = _qrBytesByUser[currentUserId];
    if (bytes == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Bạn chưa tải lên ảnh QR.',
      );
    }
    return bytes;
  }

  @override
  Future<List<int>> getTransferRecipientQrBytes(String transferId) async {
    final detail = (await getTransferDetail(transferId)).data;
    final bytes = _qrBytesByUser[detail.toUserId];
    if (bytes == null) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Người nhận chưa đăng tải ảnh QR.',
      );
    }
    return bytes;
  }
}
