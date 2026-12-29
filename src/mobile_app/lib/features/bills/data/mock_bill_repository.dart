import 'dart:async';
import 'dart:convert';
import '../../../core/domain/bill_splitter.dart';
import '../domain/bill_repository.dart';
import 'bill_fixtures.dart';

enum MockBillState { success, loading, empty, error, uncertain, offline }

/// In-memory FE fixture double. No transport, persistence or background retry.
///
/// Standalone `MockBillRepository()` preserves exact unit-test fixture state,
/// while optional sync hooks ([onBillChanged], [applyClaimMutation],
/// [applySettlementState]) allow cross-feature demo repositories to stay in sync.
class MockBillRepository implements BillRepository {
  MockBillState state;
  String ownerId;
  final Duration delay;
  final DateTime Function() clock;
  final Map<String, BillDetail> _bills;
  final Map<String, ({String body, BillDetail result})> _replays = {};
  final Map<String, String> knownUserNames = {
    BillFixtures.an: 'An',
    BillFixtures.binh: 'Bình',
    BillFixtures.chi: 'Chi',
  };
  final Map<String, String> knownGroupNames = {
    BillFixtures.groupId: 'Nhà chung',
  };
  final Map<String, String> _pendingTransferByBillId = {};
  final Set<String> _everLockedInBatchBillIds = {};
  final Map<String, String> _lastBatchIdByBillId = {};
  final List<void Function(BillDetail bill)> _billChangedListeners = [];
  Set<String>? Function(String groupId)? resolveGroupMemberIds;
  bool Function(String billId)? hasPendingClaimSubmissions;
  void Function(BillDetail bill)? onBillChanged;

  Completer<void>? _loading;
  int _sequence = 100;

  MockBillRepository({
    this.state = MockBillState.success,
    this.ownerId = BillFixtures.an,
    this.delay = Duration.zero,
    DateTime Function()? clock,
    List<BillDetail>? fixtures,
    this.resolveGroupMemberIds,
    this.hasPendingClaimSubmissions,
    this.onBillChanged,
  })  : clock = clock ?? DateTime.now,
        _bills = {for (final b in fixtures ?? BillFixtures.all) b.id: b};

  List<BillDetail> get currentBills => List.unmodifiable(_bills.values);
  BillDetail? peekBill(String billId) => _bills[billId];

  void addBillChangedListener(void Function(BillDetail bill) listener) {
    if (!_billChangedListeners.contains(listener)) {
      _billChangedListeners.add(listener);
    }
  }

  void removeBillChangedListener(void Function(BillDetail bill) listener) {
    _billChangedListeners.remove(listener);
  }

  /// Stores a [BillDetail] already computed by cross-feature demo sync (e.g.
  /// approved group claim proposals or closed claim collection).
  void putSyncedBill(BillDetail bill) {
    _bills[bill.id] = bill;
  }

  /// Idempotently synchronizes full obligation ledger rows, active settlement
  /// batch lock (`2a`), and pending transfer lock (`2b`) onto [billId].
  BillDetail? syncObligationsFromLedger(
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
    String? activeSettlementBatchId,
    String? pendingTransferId,
  }) {
    final b = _bills[billId];
    if (b == null) return null;

    if (pendingTransferId == null) {
      _pendingTransferByBillId.remove(billId);
    } else {
      _pendingTransferByBillId[billId] = pendingTransferId;
    }

    final byId = {for (final o in obligations) o.obligationId: o};
    final byDebtor = {for (final o in obligations) o.debtorId: o};
    final nextObligations = <Map<String, dynamic>>[];

    for (final o in b.obligations) {
      final snap = byId[o.id] ?? byDebtor[o.debtorId];
      if (snap == null || o.status == ObligationStatus.voided) {
        nextObligations.add(o.toJson());
        continue;
      }
      nextObligations.add({
        ...o.toJson(),
        'paid_settled_vnd': snap.paidSettledVnd,
        'netted_settled_vnd': snap.nettedSettledVnd,
        'remaining_amount_vnd': snap.remainingAmountVnd,
        'status': snap.status,
        'version': o.version + 1,
      });
    }

    BillPaymentStatus resolvedPayment = b.paymentStatus;
    if (b.obligations.isNotEmpty) {
      final allSettled =
          nextObligations.every((o) => (o['remaining_amount_vnd'] as int) <= 0);
      final anyProgress = activeSettlementBatchId != null ||
          pendingTransferId != null ||
          nextObligations.any(
            (o) =>
                (o['paid_settled_vnd'] as int) > 0 ||
                (o['netted_settled_vnd'] as int) > 0,
          );
      resolvedPayment = allSettled
          ? BillPaymentStatus.paid
          : (anyProgress
              ? BillPaymentStatus.inProgress
              : BillPaymentStatus.unpaid);
    }

    if (activeSettlementBatchId != null) {
      _everLockedInBatchBillIds.add(billId);
      _lastBatchIdByBillId[billId] = activeSettlementBatchId;
    }

    final json = b.toJson()
      ..['active_settlement_batch_id'] =
          resolvedPayment == BillPaymentStatus.paid
              ? null
              : activeSettlementBatchId
      ..['payment_status'] = resolvedPayment.jsonValue
      ..['obligations'] = nextObligations
      ..['version'] = b.version + 1;

    final updated = BillDetail.fromJson(json);
    _bills[billId] = updated;
    return updated;
  }

  void completeLoading({MockBillState nextState = MockBillState.success}) {
    state = nextState;
    _loading?.complete();
    _loading = null;
  }

  /// Synchronizes group claim lifecycle & approved member item proposals onto
  /// the in-memory [BillDetail] without mutating `contentVersion`.
  BillDetail? applyClaimMutation(
    String billId, {
    BillClaimStatus? claimStatus,
    String? proposerUserId,
    String? proposerDisplayName,
    Set<String>? claimedItemIds,
    bool noneSelected = false,
    Map<String, List<String>>? itemBeneficiaryIds,
    bool bumpVersion = true,
  }) {
    final b = _bills[billId];
    if (b == null || b.status != BillStatus.draft) return b;

    if (proposerUserId != null &&
        proposerDisplayName != null &&
        proposerDisplayName.trim().isNotEmpty) {
      knownUserNames[proposerUserId] = proposerDisplayName.trim();
    }

    final updatedItems = <Map<String, dynamic>>[];
    for (final item in b.items) {
      List<String> nextIds;
      if (itemBeneficiaryIds != null &&
          itemBeneficiaryIds.containsKey(item.id)) {
        nextIds = itemBeneficiaryIds[item.id]!.toSet().toList();
      } else if (proposerUserId != null) {
        final idSet = item.allocations.map((a) => a.beneficiaryId).toSet();
        if (!noneSelected && (claimedItemIds?.contains(item.id) ?? false)) {
          idSet.add(proposerUserId);
        } else {
          idSet.remove(proposerUserId);
        }
        nextIds = idSet.toList();
      } else {
        nextIds = item.allocations.map((a) => a.beneficiaryId).toList();
      }

      final shares = nextIds.isEmpty
          ? <String, int>{}
          : splitAmountVnd(
              lineTotalVnd: item.lineTotalVnd,
              beneficiaryIds: nextIds,
            );
      updatedItems.add({
        ...item.toJson(),
        'split_mode': 'EQUAL',
        'allocations': [
          for (final entry in shares.entries)
            {
              'beneficiary_id': entry.key,
              'display_name': _name(entry.key),
              'share_amount_vnd': entry.value,
            },
        ],
      });
    }

    var consumed = <String, int>{};
    for (final itemMap in updatedItems) {
      final allocations = itemMap['allocations'] as List;
      for (final rawAlloc in allocations) {
        final alloc = rawAlloc as Map<String, dynamic>;
        final uid = alloc['beneficiary_id'] as String;
        final share = alloc['share_amount_vnd'] as int;
        consumed.update(uid, (v) => v + share, ifAbsent: () => share);
      }
    }
    if (consumed.isNotEmpty &&
        updatedItems.every((i) => (i['allocations'] as List).isNotEmpty))
      consumed = allocateBillAdjustments(consumed,
          discountVnd: b.discountVnd, extraFeeVnd: b.extraFeeVnd);
    consumed.putIfAbsent(b.payerId, () => 0);

    final json = b.toJson()
      ..['items'] = updatedItems
      ..['claim_status'] = (claimStatus ?? b.claimStatus).jsonValue
      ..['version'] = bumpVersion ? b.version + 1 : b.version
      ..['participant_summaries'] = [
        for (final entry in consumed.entries)
          {
            'user_id': entry.key,
            'display_name': _name(entry.key),
            'consumed_vnd': entry.value,
            'paid_advance_vnd': entry.key == b.payerId ? b.totalAmountVnd : 0,
            'net_obligation_vnd':
                (entry.key == b.payerId ? b.totalAmountVnd : 0) - entry.value,
          },
      ];

    final updated = BillDetail.fromJson(json);
    _bills[billId] = updated;
    return updated;
  }

  /// Synchronizes settlement batch lock (`ISSUED`), pending transfer (`2b`),
  /// and settled obligation balances (`CONFIRMED` / `COMPLETED_BY_NETTING`) onto
  /// the in-memory [BillDetail].
  BillDetail? applySettlementState(
    String billId, {
    String? activeSettlementBatchId,
    bool clearActiveBatch = false,
    String? pendingTransferId,
    bool clearPendingTransfer = false,
    BillPaymentStatus? paymentStatus,
    Map<String, int>? paidSettledByDebtor,
    Map<String, int>? nettedSettledByDebtor,
    bool markAllPaid = false,
  }) {
    final b = _bills[billId];
    if (b == null) return null;

    if (clearPendingTransfer) {
      _pendingTransferByBillId.remove(billId);
    } else if (pendingTransferId != null) {
      _pendingTransferByBillId[billId] = pendingTransferId;
    }

    final nextBatchId = clearActiveBatch
        ? null
        : (activeSettlementBatchId ?? b.activeSettlementBatchId);

    final nextObligations = <Map<String, dynamic>>[];
    for (final o in b.obligations) {
      if (o.status == ObligationStatus.voided) {
        nextObligations.add(o.toJson());
        continue;
      }
      var paid = o.paidSettledVnd + (paidSettledByDebtor?[o.debtorId] ?? 0);
      var netted =
          o.nettedSettledVnd + (nettedSettledByDebtor?[o.debtorId] ?? 0);
      if (markAllPaid && paid + netted < o.originalAmountVnd) {
        paid = o.originalAmountVnd - netted;
      }
      if (paid + netted > o.originalAmountVnd) {
        paid = o.originalAmountVnd - netted;
        if (paid < 0) {
          paid = 0;
          netted = o.originalAmountVnd;
        }
      }
      final remaining = o.originalAmountVnd - paid - netted;
      final nextStatus = remaining <= 0
          ? 'SETTLED'
          : (nextBatchId != null ? 'RESERVED' : 'OPEN');
      nextObligations.add({
        ...o.toJson(),
        'paid_settled_vnd': paid,
        'netted_settled_vnd': netted,
        'remaining_amount_vnd': remaining,
        'status': nextStatus,
        'version': o.version + 1,
      });
    }

    BillPaymentStatus resolvedPayment = paymentStatus ?? b.paymentStatus;
    if (paymentStatus == null && b.obligations.isNotEmpty) {
      final allSettled =
          nextObligations.every((o) => (o['remaining_amount_vnd'] as int) <= 0);
      final anyProgress = nextBatchId != null ||
          _pendingTransferByBillId.containsKey(billId) ||
          nextObligations.any(
            (o) =>
                (o['paid_settled_vnd'] as int) > 0 ||
                (o['netted_settled_vnd'] as int) > 0,
          );
      resolvedPayment = allSettled
          ? BillPaymentStatus.paid
          : (anyProgress
              ? BillPaymentStatus.inProgress
              : BillPaymentStatus.unpaid);
    }

    if (activeSettlementBatchId != null) {
      _everLockedInBatchBillIds.add(billId);
      _lastBatchIdByBillId[billId] = activeSettlementBatchId;
    }

    final json = b.toJson()
      ..['active_settlement_batch_id'] =
          resolvedPayment == BillPaymentStatus.paid ? null : nextBatchId
      ..['payment_status'] = resolvedPayment.jsonValue
      ..['obligations'] = nextObligations
      ..['version'] = b.version + 1;

    final updated = BillDetail.fromJson(json);
    _bills[billId] = updated;
    return updated;
  }

  Future<void> _wait(String endpoint, [String? key]) async {
    if (state == MockBillState.loading) {
      _loading ??= Completer<void>();
      await _loading!.future;
    }
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    if (state == MockBillState.error) {
      throw const ApiError(
        statusCode: 500,
        code: 'INTERNAL_ERROR',
        message: 'Mock error',
      );
    }
    if (state == MockBillState.uncertain) {
      throw NetworkUncertainException(
        idempotencyKey: key ?? '',
        endpoint: endpoint,
        message: 'Chưa rõ kết quả; giữ nguyên key để kiểm tra hoặc thử lại.',
      );
    }
    if (state == MockBillState.offline && key != null) {
      throw const ApiError(
        code: 'OFFLINE',
        message: 'Không thể ghi khi offline',
      );
    }
  }

  BillDetail _get(String id) =>
      _bills[id] ??
      (throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Bill not found',
      ));

  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(
    BillFilterQuery query,
  ) async {
    await _wait('/bills');
    if (query.limit < 1 ||
        query.offset < 0 ||
        !['VAULT', 'TRASH'].contains(query.view)) {
      throw ArgumentError('Invalid filter');
    }
    final rows = _bills.values
        .where(
          (b) =>
              (query.view == 'TRASH'
                  ? b.status == BillStatus.trashed
                  : b.status != BillStatus.trashed) &&
              (query.scope == null || b.scope.jsonValue == query.scope) &&
              (query.groupId == null || b.groupId == query.groupId) &&
              (query.paymentStatus == null ||
                  (query.paymentStatus!.toUpperCase() == 'PAID'
                      ? b.status == BillStatus.confirmed &&
                          (b.paymentStatus == BillPaymentStatus.paid ||
                              b.paymentStatus ==
                                  BillPaymentStatus.notApplicable)
                      : b.paymentStatus.jsonValue ==
                          query.paymentStatus!.toUpperCase())) &&
              (query.fromDate == null ||
                  b.purchaseDate.compareTo(query.fromDate!) >= 0) &&
              (query.toDate == null ||
                  b.purchaseDate.compareTo(query.toDate!) <= 0) &&
              (query.participantId == null ||
                  b.items.any(
                    (i) => i.allocations.any(
                      (a) => a.beneficiaryId == query.participantId,
                    ),
                  )),
        )
        .skip(query.offset)
        .take(query.limit)
        .toList();
    return DataEnvelope(
      data: state == MockBillState.empty ? [] : rows,
      isFromStaleCache: state == MockBillState.offline,
      fetchedAt: clock().toUtc(),
    );
  }

  @override
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId) async {
    await _wait('/bills/$billId');
    if (state == MockBillState.empty) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Empty fixture',
      );
    }
    return DataEnvelope(
      data: _get(billId),
      isFromStaleCache: state == MockBillState.offline,
      fetchedAt: clock().toUtc(),
    );
  }

  Future<BillDetail> _write(
    String path,
    String key,
    Map<String, dynamic> payload,
    BillDetail Function() action,
  ) async {
    if (key.isEmpty) throw ArgumentError('Missing idempotency key');
    await _wait(path, key);
    final replayKey = '$path:$key',
        body = jsonEncode(payload),
        previous = _replays['$path:$key'];
    if (previous != null) {
      if (previous.body != body) {
        throw const ApiError(
          statusCode: 409,
          code: 'IDEMPOTENCY_PAYLOAD_MISMATCH',
          message: 'Key reused with different payload',
        );
      }
      return previous.result;
    }
    final result = action();
    _bills[result.id] = result;
    _replays[replayKey] = (body: body, result: result);
    onBillChanged?.call(result);
    for (final listener in List.of(_billChangedListeners)) {
      listener(result);
    }
    return result;
  }

  void _check(BillDetail b, int version, BillStatus status) {
    if (b.ownerId != ownerId) {
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Owner only',
      );
    }
    if (b.version != version) {
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Reload bill',
      );
    }
    if (b.status != status) {
      throw const ApiError(
        statusCode: 409,
        code: 'INVALID_STATE_TRANSITION',
        message: 'Invalid bill status',
      );
    }
  }

  Set<String> _allowedGroupMembersFor(CreateBillInput input) {
    final gId = input.groupId;
    if (gId != null && resolveGroupMemberIds != null) {
      final resolved = resolveGroupMemberIds!(gId);
      if (resolved != null && resolved.isNotEmpty) return resolved;
    }
    if (gId == null || gId == BillFixtures.groupId) {
      return {BillFixtures.an, BillFixtures.binh, BillFixtures.chi};
    }
    return {
      ownerId,
      for (final i in input.items) ...i.beneficiaryIds,
    };
  }

  BillDetail _apply(String id, CreateBillInput input, {BillDetail? old}) {
    input.validate(
      ownerId: ownerId,
      groupMemberIds: _allowedGroupMembersFor(input),
    );
    final items = <Map<String, dynamic>>[];
    for (var n = 0; n < input.items.length; n++) {
      final item = input.items[n];
      final ids = input.scope == 'PERSONAL' && item.beneficiaryIds.isEmpty
          ? [ownerId]
          : item.beneficiaryIds;
      final effectiveSplitMode =
          input.scope == 'PERSONAL' ? 'EQUAL' : item.splitMode;
      final effectiveWeights =
          input.scope == 'PERSONAL' || effectiveSplitMode == 'EQUAL'
              ? null
              : item.beneficiaryWeights;
      final shares = ids.isEmpty
          ? <String, int>{}
          : splitAmountVnd(
              lineTotalVnd: item.lineTotalVnd,
              beneficiaryIds: ids,
              splitMode: effectiveSplitMode,
              beneficiaryWeights: effectiveWeights,
            );
      items.add({
        ...item.toJson()
          ..remove('beneficiary_ids')
          ..remove('beneficiary_weights'),
        'id': old != null && n < old.items.length
            ? old.items[n].id
            : 'guest_item_${_sequence++}',
        'line_total_vnd': item.lineTotalVnd,
        if (effectiveSplitMode != 'EQUAL') 'split_mode': effectiveSplitMode,
        'allocations': [
          for (final e in shares.entries)
            {
              'beneficiary_id': e.key,
              'display_name': _name(e.key),
              'share_amount_vnd': e.value,
              if (effectiveWeights?[e.key] != null)
                'split_weight': effectiveWeights![e.key],
            },
        ],
      });
    }
    final j = old?.toJson() ?? BillFixtures.h05.toJson();
    final previousItems = old?.items
        .map(
          (i) => {
            'name': i.name.trim(),
            'unit': i.unit.trim(),
            'unit_price_vnd': i.unitPriceVnd,
            'quantity': i.quantity.toString(),
          },
        )
        .toList();
    final nextItems = input.items
        .map(
          (i) => {
            'name': i.name.trim(),
            'unit': i.unit.trim(),
            'unit_price_vnd': i.unitPriceVnd,
            'quantity': i.quantity.toString(),
          },
        )
        .toList();
    final contentChanged = old != null &&
        (old.scope.jsonValue != input.scope ||
            old.groupId != input.groupId ||
            jsonEncode(previousItems) != jsonEncode(nextItems));
    final resolvedGroupName = input.scope == 'GROUP'
        ? (knownGroupNames[input.groupId] ?? old?.groupName ?? 'Nhà chung')
        : null;
    j.addAll({
      ...input.toJson(),
      'currency_code': input.currencyCode,
      'exchange_rate_to_vnd':
          input.currencyCode == 'VND' ? 1 : input.exchangeRateToVnd,
      'id': id,
      'owner_id': ownerId,
      'payer_id': input.payerId ?? ownerId,
      'group_name': resolvedGroupName,
      'items': items,
      'total_amount_vnd': input.totalAmountVnd,
      'subtotal_vnd': input.subtotalVnd,
      'version': old == null ? 1 : old.version + 1,
      'content_version':
          old == null ? 1 : old.contentVersion + (contentChanged ? 1 : 0),
      'claim_status':
          (contentChanged && old.claimStatus == BillClaimStatus.collecting)
              ? 'CLOSED'
              : (old?.claimStatus.jsonValue ?? 'NONE'),
      'created_at': old?.createdAt ?? clock().toUtc().toIso8601String(),
      'participant_summaries': [],
      'obligations': [],
    });
    return BillDetail.fromJson(j);
  }

  String _name(String id) => knownUserNames[id] ?? id;

  @override
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  }) =>
      _write(
        '/bills',
        idempotencyKey,
        input.toJson(),
        () => _apply('guest_bill_${_sequence++}', input),
      );

  @override
  Future<BillDetailDto> updateDraft(
    String billId,
    UpdateBillInput input, {
    required String idempotencyKey,
  }) =>
      _write('/bills/$billId', idempotencyKey, input.toJson(), () {
        final b = _get(billId);
        _check(b, input.expectedVersion, BillStatus.draft);
        return _apply(billId, input, old: b);
      });

  Future<BillDetail> _transition(
    String id,
    int version,
    String key,
    BillStatus from,
    BillStatus to, {
    String? reason,
  }) =>
      _write(
        '/bills/$id/${{
          BillStatus.confirmed: 'confirm',
          BillStatus.trashed: 'trash',
          BillStatus.draft: 'restore',
          BillStatus.cancelled: 'cancel',
        }[to]}',
        key,
        {'expected_version': version, if (reason != null) 'reason': reason},
        () {
          final b = _get(id);
          _check(b, version, from);
          if (to == BillStatus.confirmed) {
            final input = CreateBillInput.fromJson({
              ...b.toJson(),
              'items': b.items
                  .map(
                    (i) => {
                      ...i.toJson(),
                      'beneficiary_ids':
                          i.allocations.map((a) => a.beneficiaryId).toList(),
                      if (i.splitMode != 'EQUAL')
                        'beneficiary_weights': {
                          for (final a in i.allocations)
                            if (a.splitWeight != null)
                              a.beneficiaryId: a.splitWeight!,
                        },
                    },
                  )
                  .toList(),
            });
            input.validate(ownerId: ownerId, forConfirmation: true);
            if (b.claimStatus == BillClaimStatus.collecting) {
              throw const ApiError(
                statusCode: 409,
                code: 'INVALID_STATE_TRANSITION',
                message: 'Claims still open',
              );
            }
            if (hasPendingClaimSubmissions?.call(id) ?? false) {
              throw const ApiError(
                statusCode: 409,
                code: 'INVALID_STATE_TRANSITION',
                message:
                    'Vẫn còn đề nghị khai phần đang chờ duyệt. Vui lòng duyệt hoặc từ chối trước khi chốt hóa đơn.',
              );
            }
          }
          final j = b.toJson()
            ..['status'] = to.jsonValue
            ..['version'] = version + 1;
          if (to == BillStatus.trashed &&
              b.claimStatus == BillClaimStatus.collecting) {
            j['claim_status'] = 'CLOSED';
          }
          if (to == BillStatus.confirmed) {
            j['confirmed_at'] = clock().toUtc().toIso8601String();
            var consumed = <String, int>{};
            for (final i in b.items) {
              for (final a in i.allocations) {
                consumed.update(
                  a.beneficiaryId,
                  (v) => v + a.shareAmountVnd,
                  ifAbsent: () => a.shareAmountVnd,
                );
              }
            }
            if (consumed.isNotEmpty)
              consumed = allocateBillAdjustments(consumed,
                  discountVnd: b.discountVnd, extraFeeVnd: b.extraFeeVnd);
            consumed.putIfAbsent(b.payerId, () => 0);
            j['participant_summaries'] = [
              for (final e in consumed.entries)
                {
                  'user_id': e.key,
                  'display_name': _name(e.key),
                  'consumed_vnd': e.value,
                  'paid_advance_vnd': e.key == b.payerId ? b.totalAmountVnd : 0,
                  'net_obligation_vnd':
                      (e.key == b.payerId ? b.totalAmountVnd : 0) - e.value,
                },
            ];
            j['obligations'] = [
              for (final e in consumed.entries.where(
                (e) => e.key != b.payerId && e.value > 0,
              ))
                {
                  'id': 'guest_obligation_${_sequence++}',
                  'bill_id': id,
                  'debtor_id': e.key,
                  'creditor_id': b.payerId,
                  'original_amount_vnd': e.value,
                  'paid_settled_vnd': 0,
                  'netted_settled_vnd': 0,
                  'remaining_amount_vnd': e.value,
                  'status': 'OPEN',
                  'version': 1,
                },
            ];
            j['payment_status'] = (j['obligations'] as List).isEmpty
                ? 'NOT_APPLICABLE'
                : 'UNPAID';
          }
          if (to == BillStatus.cancelled) {
            if (reason == null || reason.trim().isEmpty) {
              throw ArgumentError('Reason required');
            }
            _preview(b);
            j['cancel_reason'] = reason;
            j['cancelled_by'] = ownerId;
            j['cancelled_at'] = clock().toUtc().toIso8601String();
            j['obligations'] = b.obligations
                .map(
                  (o) => {
                    ...o.toJson(),
                    'status': 'VOIDED',
                    'version': o.version + 1,
                  },
                )
                .toList();
          }
          return BillDetail.fromJson(j);
        },
      );

  @override
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _transition(
        billId,
        expectedVersion,
        idempotencyKey,
        BillStatus.draft,
        BillStatus.confirmed,
      );

  @override
  Future<BillDetailDto> trashDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _transition(
        billId,
        expectedVersion,
        idempotencyKey,
        BillStatus.draft,
        BillStatus.trashed,
      );

  @override
  Future<BillDetailDto> restoreDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _transition(
        billId,
        expectedVersion,
        idempotencyKey,
        BillStatus.trashed,
        BillStatus.draft,
      );

  CancelPreviewDto _preview(BillDetail b) {
    _check(b, b.version, BillStatus.confirmed);
    if (b.obligations.any((o) => o.paidSettledVnd > 0)) {
      throw const ApiError(
        statusCode: 409,
        code: 'BILL_HAS_CONFIRMED_RECEIPT',
        message: 'Cannot cancel',
      );
    }
    final pendingTransferId = _pendingTransferByBillId[b.id];
    if (pendingTransferId != null) {
      throw ApiError(
        statusCode: 409,
        code: 'BILL_HAS_PENDING_TRANSFER',
        message: 'Pending transfer',
        details: {'blocking_transfer_id': pendingTransferId},
      );
    }
    if (b.activeSettlementBatchId != null ||
        _everLockedInBatchBillIds.contains(b.id) ||
        b.obligations.any((o) => o.nettedSettledVnd > 0)) {
      throw ApiError(
        statusCode: 409,
        code: 'BILL_LOCKED_IN_SETTLEMENT',
        message: 'Cannot cancel',
        details: {
          'blocking_batch_id':
              b.activeSettlementBatchId ?? _lastBatchIdByBillId[b.id],
        },
      );
    }
    return CancelPreviewDto(
      billId: b.id,
      version: b.version,
      canCancel: true,
      ownerStatsReductionVnd: b.participantSummaries
          .where((p) => p.userId == ownerId)
          .fold(0, (s, p) => s + p.consumedVnd),
      voidedObligations: b.obligations
          .map(
            (o) => VoidedObligation(
              debtorId: o.debtorId,
              displayName: _name(o.debtorId),
              beforeVnd: o.remainingAmountVnd,
              afterVnd: 0,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) async {
    await _wait('/bills/$billId/cancel-preview');
    return _preview(_get(billId));
  }

  @override
  Future<BillDetailDto> cancelBill(
    String billId, {
    required int expectedVersion,
    required String reason,
    required String idempotencyKey,
  }) =>
      _transition(
        billId,
        expectedVersion,
        idempotencyKey,
        BillStatus.confirmed,
        BillStatus.cancelled,
        reason: reason,
      );
}
