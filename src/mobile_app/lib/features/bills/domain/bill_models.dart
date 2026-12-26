import '../../../shared/enums.dart';
import '../../../shared/exact_quantity.dart';
export '../../../shared/enums.dart';
export '../../../shared/exact_quantity.dart';

class BillItemShare {
  final String beneficiaryId;
  final String displayName;
  final int shareAmountVnd;
  final int? splitWeight;
  BillItemShare({
    required this.beneficiaryId,
    required this.displayName,
    required this.shareAmountVnd,
    this.splitWeight,
  });
  factory BillItemShare.fromJson(Map<String, dynamic> j) => BillItemShare(
        beneficiaryId: j['beneficiary_id'] as String,
        displayName: j['display_name'] as String,
        shareAmountVnd: j['share_amount_vnd'] as int,
        splitWeight: j['split_weight'] as int?,
      );
  Map<String, dynamic> toJson() => {
        'beneficiary_id': beneficiaryId,
        'display_name': displayName,
        'share_amount_vnd': shareAmountVnd,
        if (splitWeight != null) 'split_weight': splitWeight,
      };
}

class ParticipantSummary {
  final String userId;
  final String displayName;
  final int consumedVnd;
  final int paidAdvanceVnd;
  final int netObligationVnd;
  ParticipantSummary({
    required this.userId,
    required this.displayName,
    required this.consumedVnd,
    required this.paidAdvanceVnd,
    required this.netObligationVnd,
  });
  factory ParticipantSummary.fromJson(Map<String, dynamic> j) =>
      ParticipantSummary(
        userId: j['user_id'] as String,
        displayName: j['display_name'] as String,
        consumedVnd: j['consumed_vnd'] as int,
        paidAdvanceVnd: j['paid_advance_vnd'] as int,
        netObligationVnd: j['net_obligation_vnd'] as int,
      );
  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'consumed_vnd': consumedVnd,
        'paid_advance_vnd': paidAdvanceVnd,
        'net_obligation_vnd': netObligationVnd,
      };
}

class Obligation {
  final String id;
  final String billId;
  final String debtorId;
  final String creditorId;
  final int originalAmountVnd;
  final int paidSettledVnd;
  final int nettedSettledVnd;
  final int remainingAmountVnd;
  final ObligationStatus status;
  final int version;
  Obligation({
    required this.id,
    required this.billId,
    required this.debtorId,
    required this.creditorId,
    required this.originalAmountVnd,
    required this.paidSettledVnd,
    required this.nettedSettledVnd,
    required this.remainingAmountVnd,
    required this.status,
    required this.version,
  });
  factory Obligation.fromJson(Map<String, dynamic> j) => Obligation(
        id: j['id'] as String,
        billId: j['bill_id'] as String,
        debtorId: j['debtor_id'] as String,
        creditorId: j['creditor_id'] as String,
        originalAmountVnd: j['original_amount_vnd'] as int,
        paidSettledVnd: j['paid_settled_vnd'] as int,
        nettedSettledVnd: j['netted_settled_vnd'] as int,
        remainingAmountVnd: j['remaining_amount_vnd'] as int,
        status: ObligationStatus.fromJson(j['status'] as String),
        version: j['version'] as int,
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'bill_id': billId,
        'debtor_id': debtorId,
        'creditor_id': creditorId,
        'original_amount_vnd': originalAmountVnd,
        'paid_settled_vnd': paidSettledVnd,
        'netted_settled_vnd': nettedSettledVnd,
        'remaining_amount_vnd': remainingAmountVnd,
        'status': status.toJson(),
        'version': version,
      };
}

class BillItem {
  final String id;
  final String name;
  final String unit;
  final int unitPriceVnd;
  final ExactQuantity quantity;
  final int lineTotalVnd;
  final ItemCategory categoryCode;
  final String splitMode;
  final List<BillItemShare> allocations;
  BillItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.unitPriceVnd,
    required this.quantity,
    required this.lineTotalVnd,
    required this.categoryCode,
    this.splitMode = 'EQUAL',
    required this.allocations,
  });
  factory BillItem.fromJson(Map<String, dynamic> j) => BillItem(
        id: j['id'] as String,
        name: j['name'] as String,
        unit: j['unit'] as String,
        unitPriceVnd: j['unit_price_vnd'] as int,
        quantity: ExactQuantity.parse(j['quantity'] as String),
        lineTotalVnd: j['line_total_vnd'] as int,
        categoryCode: ItemCategory.fromJson(j['category_code'] as String),
        splitMode: (j['split_mode'] as String? ?? 'EQUAL').toUpperCase(),
        allocations: (j['allocations'] as List)
            .map((e) => BillItemShare.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'unit': unit,
        'unit_price_vnd': unitPriceVnd,
        'quantity': quantity.toString(),
        'line_total_vnd': lineTotalVnd,
        'category_code': categoryCode.toJson(),
        if (splitMode != 'EQUAL') 'split_mode': splitMode,
        'allocations': allocations.map((e) => e.toJson()).toList(),
      };
}

class BillDetail {
  final String id;
  final String ownerId;
  final String payerId;
  final int subtotalVnd, discountVnd, extraFeeVnd;
  final BillScopeType scope;
  final String? groupId;
  final String? groupName;
  final String title;
  final String? merchantName;
  final String purchaseDate;
  final int totalAmountVnd;
  final String currencyCode;
  final int exchangeRateToVnd;
  final BillStatus status;
  final BillClaimStatus claimStatus;
  final BillPaymentStatus paymentStatus;
  final String? cancelReason;
  final String? cancelledBy;
  final String? cancelledAt;
  final String? activeSettlementBatchId;
  final int version;
  final int contentVersion;
  final String createdAt;
  final String? confirmedAt;
  final List<BillItem> items;
  final List<ParticipantSummary> participantSummaries;
  final List<Obligation> obligations;
  BillDetail({
    required this.id,
    required this.ownerId,
    required this.payerId,
    int? subtotalVnd,
    this.discountVnd = 0,
    this.extraFeeVnd = 0,
    required this.scope,
    this.groupId,
    this.groupName,
    required this.title,
    this.merchantName,
    required this.purchaseDate,
    required this.totalAmountVnd,
    this.currencyCode = 'VND',
    this.exchangeRateToVnd = 1,
    required this.status,
    required this.claimStatus,
    required this.paymentStatus,
    this.cancelReason,
    this.cancelledBy,
    this.cancelledAt,
    this.activeSettlementBatchId,
    required this.version,
    required this.contentVersion,
    required this.createdAt,
    this.confirmedAt,
    required this.items,
    required this.participantSummaries,
    required this.obligations,
  }) : subtotalVnd = subtotalVnd ?? totalAmountVnd + discountVnd - extraFeeVnd;
  factory BillDetail.fromJson(Map<String, dynamic> j) => BillDetail(
        id: j['id'] as String,
        ownerId: j['owner_id'] as String,
        payerId: j['payer_id'] as String,
        subtotalVnd: j['subtotal_vnd'] as int?,
        discountVnd: j['discount_vnd'] as int? ?? 0,
        extraFeeVnd: j['extra_fee_vnd'] as int? ?? 0,
        scope: BillScopeType.fromJson(j['scope'] as String),
        groupId: j['group_id'] as String?,
        groupName: j['group_name'] as String?,
        title: j['title'] as String,
        merchantName: j['merchant_name'] as String?,
        purchaseDate: j['purchase_date'] as String,
        totalAmountVnd: j['total_amount_vnd'] as int,
        currencyCode: (j['currency_code'] as String? ?? 'VND').toUpperCase(),
        exchangeRateToVnd: j['exchange_rate_to_vnd'] as int? ?? 1,
        status: BillStatus.fromJson(j['status'] as String),
        claimStatus: BillClaimStatus.fromJson(j['claim_status'] as String),
        paymentStatus:
            BillPaymentStatus.fromJson(j['payment_status'] as String),
        cancelReason: j['cancel_reason'] as String?,
        cancelledBy: j['cancelled_by'] as String?,
        cancelledAt: j['cancelled_at'] as String?,
        activeSettlementBatchId: j['active_settlement_batch_id'] as String?,
        version: j['version'] as int,
        contentVersion: j['content_version'] as int,
        createdAt: j['created_at'] as String,
        confirmedAt: j['confirmed_at'] as String?,
        items: (j['items'] as List)
            .map((e) => BillItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        participantSummaries: (j['participant_summaries'] as List)
            .map((e) => ParticipantSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        obligations: (j['obligations'] as List)
            .map((e) => Obligation.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'payer_id': payerId,
        'subtotal_vnd': subtotalVnd,
        'discount_vnd': discountVnd,
        'extra_fee_vnd': extraFeeVnd,
        'scope': scope.toJson(),
        'group_id': groupId,
        'group_name': groupName,
        'title': title,
        'merchant_name': merchantName,
        'purchase_date': purchaseDate,
        'total_amount_vnd': totalAmountVnd,
        if (currencyCode != 'VND' || exchangeRateToVnd != 1) ...{
          'currency_code': currencyCode,
          'exchange_rate_to_vnd': exchangeRateToVnd,
        },
        'status': status.toJson(),
        'claim_status': claimStatus.toJson(),
        'payment_status': paymentStatus.toJson(),
        'cancel_reason': cancelReason,
        'cancelled_by': cancelledBy,
        'cancelled_at': cancelledAt,
        'active_settlement_batch_id': activeSettlementBatchId,
        'version': version,
        'content_version': contentVersion,
        'created_at': createdAt,
        'confirmed_at': confirmedAt,
        'items': items.map((e) => e.toJson()).toList(),
        'participant_summaries':
            participantSummaries.map((e) => e.toJson()).toList(),
        'obligations': obligations.map((e) => e.toJson()).toList(),
      };
}

class VoidedObligation {
  final String debtorId;
  final String displayName;
  final int beforeVnd;
  final int afterVnd;
  VoidedObligation({
    required this.debtorId,
    required this.displayName,
    required this.beforeVnd,
    required this.afterVnd,
  });
  factory VoidedObligation.fromJson(Map<String, dynamic> j) => VoidedObligation(
        debtorId: j['debtor_id'] as String,
        displayName: j['display_name'] as String,
        beforeVnd: j['before_vnd'] as int,
        afterVnd: j['after_vnd'] as int,
      );
  Map<String, dynamic> toJson() => {
        'debtor_id': debtorId,
        'display_name': displayName,
        'before_vnd': beforeVnd,
        'after_vnd': afterVnd,
      };
}

class CancelPreviewDto {
  final String billId;
  final int version;
  final bool canCancel;
  final String? blockCode;
  final String? blockingBatchId;
  final String? blockingTransferId;
  final int ownerStatsReductionVnd;
  final List<VoidedObligation> voidedObligations;
  CancelPreviewDto({
    required this.billId,
    required this.version,
    required this.canCancel,
    this.blockCode,
    this.blockingBatchId,
    this.blockingTransferId,
    required this.ownerStatsReductionVnd,
    required this.voidedObligations,
  });
  factory CancelPreviewDto.fromJson(Map<String, dynamic> j) => CancelPreviewDto(
        billId: j['bill_id'] as String,
        version: j['version'] as int,
        canCancel: j['can_cancel'] as bool,
        blockCode: j['block_code'] as String?,
        blockingBatchId: j['blocking_batch_id'] as String?,
        blockingTransferId: j['blocking_transfer_id'] as String?,
        ownerStatsReductionVnd: j['owner_stats_reduction_vnd'] as int,
        voidedObligations: (j['voided_obligations'] as List)
            .map((e) => VoidedObligation.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  Map<String, dynamic> toJson() => {
        'bill_id': billId,
        'version': version,
        'can_cancel': canCancel,
        'block_code': blockCode,
        'blocking_batch_id': blockingBatchId,
        'blocking_transfer_id': blockingTransferId,
        'owner_stats_reduction_vnd': ownerStatsReductionVnd,
        'voided_obligations': voidedObligations.map((e) => e.toJson()).toList(),
      };
}

typedef BillDetailDto = BillDetail;
typedef BillSummaryDto = BillDetail;
