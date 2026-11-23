import 'dart:async';
import 'dart:convert';
import '../../../core/domain/bill_splitter.dart';
import '../domain/bill_repository.dart';
import 'bill_fixtures.dart';

enum MockBillState { success, loading, empty, error, uncertain, offline }

/// In-memory FE fixture double. No transport, persistence or background retry.
class MockBillRepository implements BillRepository {
  MockBillState state;
  final String ownerId;
  final Duration delay;
  final DateTime Function() clock;
  final Map<String, BillDetail> _bills;
  final Map<String, ({String body, BillDetail result})> _replays = {};
  Completer<void>? _loading;
  int _sequence = 100;
  MockBillRepository({
    this.state = MockBillState.success,
    this.ownerId = BillFixtures.an,
    this.delay = Duration.zero,
    DateTime Function()? clock,
    List<BillDetail>? fixtures,
  })  : clock = clock ?? DateTime.now,
        _bills = {for (final b in fixtures ?? BillFixtures.all) b.id: b};
  void completeLoading({MockBillState nextState = MockBillState.success}) {
    state = nextState;
    _loading?.complete();
    _loading = null;
  }

  Future<void> _wait(String endpoint, [String? key]) async {
    if (state == MockBillState.loading) {
      _loading ??= Completer<void>();
      await _loading!.future;
    }
    if (delay != Duration.zero) await Future<void>.delayed(delay);
    if (state == MockBillState.error)
      throw const ApiError(
        statusCode: 500,
        code: 'INTERNAL_ERROR',
        message: 'Mock error',
      );
    if (state == MockBillState.uncertain)
      throw NetworkUncertainException(
        idempotencyKey: key ?? '',
        endpoint: endpoint,
        message: 'Chưa rõ kết quả; giữ nguyên key để kiểm tra hoặc thử lại.',
      );
    if (state == MockBillState.offline && key != null)
      throw const ApiError(
        code: 'OFFLINE',
        message: 'Không thể ghi khi offline',
      );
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
        !['VAULT', 'TRASH'].contains(query.view))
      throw ArgumentError('Invalid filter');
    final rows = _bills.values
        .where(
          (b) =>
              (query.view == 'TRASH'
                  ? b.status == BillStatus.trashed
                  : b.status != BillStatus.trashed) &&
              (query.scope == null || b.scope.jsonValue == query.scope) &&
              (query.groupId == null || b.groupId == query.groupId) &&
              (query.paymentStatus == null ||
                  b.paymentStatus.jsonValue == query.paymentStatus) &&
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
    if (state == MockBillState.empty)
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Empty fixture',
      );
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
      if (previous.body != body)
        throw const ApiError(
          statusCode: 409,
          code: 'IDEMPOTENCY_PAYLOAD_MISMATCH',
          message: 'Key reused with different payload',
        );
      return previous.result;
    }
    final result = action();
    _bills[result.id] = result;
    _replays[replayKey] = (body: body, result: result);
    return result;
  }

  void _check(BillDetail b, int version, BillStatus status) {
    if (b.ownerId != ownerId)
      throw const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Owner only',
      );
    if (b.version != version)
      throw const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Reload bill',
      );
    if (b.status != status)
      throw const ApiError(
        statusCode: 409,
        code: 'INVALID_STATE_TRANSITION',
        message: 'Invalid bill status',
      );
  }

  BillDetail _apply(String id, CreateBillInput input, {BillDetail? old}) {
    input.validate(
      ownerId: ownerId,
      groupMemberIds: {BillFixtures.an, BillFixtures.binh, BillFixtures.chi},
    );
    final items = <Map<String, dynamic>>[];
    for (var n = 0; n < input.items.length; n++) {
      final item = input.items[n];
      final ids = input.scope == 'PERSONAL' && item.beneficiaryIds.isEmpty
          ? [ownerId]
          : item.beneficiaryIds;
      final shares = ids.isEmpty
          ? <String, int>{}
          : splitAmountVnd(
              lineTotalVnd: item.lineTotalVnd,
              beneficiaryIds: ids,
            );
      items.add({
        ...item.toJson()..remove('beneficiary_ids'),
        'id': old != null && n < old.items.length
            ? old.items[n].id
            : 'guest_item_${_sequence++}',
        'line_total_vnd': item.lineTotalVnd,
        'allocations': [
          for (final e in shares.entries)
            {
              'beneficiary_id': e.key,
              'display_name': _name(e.key),
              'share_amount_vnd': e.value,
            },
        ],
      });
    }
    final j = old?.toJson() ?? BillFixtures.h05.toJson();
    final previousItems = old?.items
        .map(
          (i) => {
            'name': i.name,
            'unit': i.unit,
            'unit_price_vnd': i.unitPriceVnd,
            'quantity': i.quantity.toString(),
          },
        )
        .toList();
    final nextItems = input.items
        .map(
          (i) => {
            'name': i.name,
            'unit': i.unit,
            'unit_price_vnd': i.unitPriceVnd,
            'quantity': i.quantity.toString(),
          },
        )
        .toList();
    final contentChanged = old != null &&
        (old.scope.jsonValue != input.scope ||
            old.groupId != input.groupId ||
            jsonEncode(previousItems) != jsonEncode(nextItems));
    j.addAll({
      ...input.toJson(),
      'id': id,
      'owner_id': ownerId,
      'payer_id': ownerId,
      'group_name': input.scope == 'GROUP' ? 'Nhà chung' : null,
      'items': items,
      'total_amount_vnd': input.items.fold<int>(
        0,
        (sum, i) => sum + i.lineTotalVnd,
      ),
      'version': old == null ? 1 : old.version + 1,
      'content_version':
          old == null ? 1 : old.contentVersion + (contentChanged ? 1 : 0),
      'claim_status':
          contentChanged ? 'CLOSED' : old?.claimStatus.jsonValue ?? 'NONE',
      'created_at': old?.createdAt ?? clock().toUtc().toIso8601String(),
      'participant_summaries': [],
      'obligations': [],
    });
    return BillDetail.fromJson(j);
  }

  String _name(String id) =>
      {
        BillFixtures.an: 'An',
        BillFixtures.binh: 'Bình',
        BillFixtures.chi: 'Chi',
      }[id] ??
      id;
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
          BillStatus.cancelled: 'cancel'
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
                    },
                  )
                  .toList(),
            });
            input.validate(ownerId: ownerId, forConfirmation: true);
            if (b.claimStatus == BillClaimStatus.collecting)
              throw const ApiError(
                statusCode: 409,
                code: 'INVALID_STATE_TRANSITION',
                message: 'Claims still open',
              );
          }
          final j = b.toJson()
            ..['status'] = to.jsonValue
            ..['version'] = version + 1;
          if (to == BillStatus.trashed) j['claim_status'] = 'CLOSED';
          if (to == BillStatus.confirmed) {
            j['confirmed_at'] = clock().toUtc().toIso8601String();
            final consumed = <String, int>{};
            for (final i in b.items) {
              for (final a in i.allocations) {
                consumed.update(
                  a.beneficiaryId,
                  (v) => v + a.shareAmountVnd,
                  ifAbsent: () => a.shareAmountVnd,
                );
              }
            }
            consumed.putIfAbsent(ownerId, () => 0);
            j['participant_summaries'] = [
              for (final e in consumed.entries)
                {
                  'user_id': e.key,
                  'display_name': _name(e.key),
                  'consumed_vnd': e.value,
                  'paid_advance_vnd': e.key == ownerId ? b.totalAmountVnd : 0,
                  'net_obligation_vnd':
                      (e.key == ownerId ? b.totalAmountVnd : 0) - e.value,
                },
            ];
            j['obligations'] = [
              for (final e in consumed.entries.where(
                (e) => e.key != ownerId && e.value > 0,
              ))
                {
                  'id': 'guest_obligation_${_sequence++}',
                  'bill_id': id,
                  'debtor_id': e.key,
                  'creditor_id': ownerId,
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
            if (reason == null || reason.trim().isEmpty)
              throw ArgumentError('Reason required');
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
    if (b.obligations.any((o) => o.paidSettledVnd > 0))
      throw const ApiError(
        code: 'BILL_HAS_CONFIRMED_RECEIPT',
        message: 'Cannot cancel',
      );
    if (b.activeSettlementBatchId != null)
      throw const ApiError(
        code: 'BILL_LOCKED_IN_SETTLEMENT',
        message: 'Cannot cancel',
      );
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
