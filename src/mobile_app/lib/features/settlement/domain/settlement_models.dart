/// Domain DTOs for Debts, Settlements, Transfers, and Payment Profiles (FE4/FE5 / HD06).
class MemberBalanceDto {
  final String userId;
  final String displayName;
  final int netBalanceVnd;

  const MemberBalanceDto({
    required this.userId,
    required this.displayName,
    required this.netBalanceVnd,
  });

  factory MemberBalanceDto.fromJson(Map<String, dynamic> json) =>
      MemberBalanceDto(
        userId: json['user_id'] as String,
        displayName: (json['display_name'] as String?) ?? '',
        netBalanceVnd: (json['net_balance_vnd'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'net_balance_vnd': netBalanceVnd,
      };
}

class OpenObligationSourceDto {
  final String obligationId;
  final String billId;
  final String debtorId;
  final String creditorId;
  final int remainingAmountVnd;
  final int version;

  const OpenObligationSourceDto({
    required this.obligationId,
    required this.billId,
    required this.debtorId,
    required this.creditorId,
    required this.remainingAmountVnd,
    required this.version,
  });

  factory OpenObligationSourceDto.fromJson(Map<String, dynamic> json) =>
      OpenObligationSourceDto(
        obligationId:
            (json['obligation_id'] ?? json['id']) as String,
        billId: json['bill_id'] as String,
        debtorId: json['debtor_id'] as String,
        creditorId: json['creditor_id'] as String,
        remainingAmountVnd: (json['remaining_amount_vnd'] as int?) ?? 0,
        version: (json['version'] as int?) ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'obligation_id': obligationId,
        'bill_id': billId,
        'debtor_id': debtorId,
        'creditor_id': creditorId,
        'remaining_amount_vnd': remainingAmountVnd,
        'version': version,
      };
}

class ActiveBatchSummaryDto {
  final String batchId;
  final String status;
  final int confirmedTransferCount;
  final int totalTransferCount;

  const ActiveBatchSummaryDto({
    required this.batchId,
    required this.status,
    required this.confirmedTransferCount,
    required this.totalTransferCount,
  });

  factory ActiveBatchSummaryDto.fromJson(Map<String, dynamic> json) =>
      ActiveBatchSummaryDto(
        batchId: json['batch_id'] as String,
        status: (json['status'] as String?) ?? 'ISSUED',
        confirmedTransferCount:
            (json['confirmed_transfer_count'] as int?) ?? 0,
        totalTransferCount: (json['total_transfer_count'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'batch_id': batchId,
        'status': status,
        'confirmed_transfer_count': confirmedTransferCount,
        'total_transfer_count': totalTransferCount,
      };
}

class DebtsSummaryDto {
  final String scope; // PERSONAL | PAIR | GROUP
  final String? groupId;
  final int myToPayVnd;
  final int myToReceiveVnd;
  final List<MemberBalanceDto> memberBalances;
  final List<OpenObligationSourceDto> openSources;
  final List<ActiveBatchSummaryDto> activeBatches;

  const DebtsSummaryDto({
    required this.scope,
    this.groupId,
    required this.myToPayVnd,
    required this.myToReceiveVnd,
    this.memberBalances = const [],
    this.openSources = const [],
    this.activeBatches = const [],
  });

  factory DebtsSummaryDto.fromJson(Map<String, dynamic> json) =>
      DebtsSummaryDto(
        scope: (json['scope'] as String?) ?? 'PERSONAL',
        groupId: json['group_id'] as String?,
        myToPayVnd: (json['my_to_pay_vnd'] as int?) ?? 0,
        myToReceiveVnd: (json['my_to_receive_vnd'] as int?) ?? 0,
        memberBalances: ((json['member_balances'] as List?) ?? const [])
            .map((e) => MemberBalanceDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        openSources: ((json['open_sources'] as List?) ?? const [])
            .map((e) =>
                OpenObligationSourceDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        activeBatches: ((json['active_batches'] as List?) ?? const [])
            .map((e) =>
                ActiveBatchSummaryDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'scope': scope,
        'group_id': groupId,
        'my_to_pay_vnd': myToPayVnd,
        'my_to_receive_vnd': myToReceiveVnd,
        'member_balances': memberBalances.map((m) => m.toJson()).toList(),
        'open_sources': openSources.map((s) => s.toJson()).toList(),
        'active_batches': activeBatches.map((b) => b.toJson()).toList(),
      };
}

class SourceSnapshotDto {
  final String obligationId;
  final int version;

  const SourceSnapshotDto({
    required this.obligationId,
    required this.version,
  });

  factory SourceSnapshotDto.fromJson(Map<String, dynamic> json) =>
      SourceSnapshotDto(
        obligationId: json['obligation_id'] as String,
        version: (json['version'] as int?) ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'obligation_id': obligationId,
        'version': version,
      };
}

class ProposedTransferDto {
  final String fromUserId;
  final String fromDisplayName;
  final String toUserId;
  final String toDisplayName;
  final int amountVnd;

  const ProposedTransferDto({
    required this.fromUserId,
    required this.fromDisplayName,
    required this.toUserId,
    required this.toDisplayName,
    required this.amountVnd,
  });

  factory ProposedTransferDto.fromJson(Map<String, dynamic> json) =>
      ProposedTransferDto(
        fromUserId: json['from_user_id'] as String,
        fromDisplayName: (json['from_display_name'] as String?) ?? '',
        toUserId: json['to_user_id'] as String,
        toDisplayName: (json['to_display_name'] as String?) ?? '',
        amountVnd: (json['amount_vnd'] as int?) ?? 0,
      );
}

class SettlementPreviewDto {
  final String scope;
  final String? groupId;
  final bool canIssue;
  final bool isZeroNetting;
  final int selectedBillsCount;
  final int selectedBillsTotalVnd;
  final int totalTransferAmountVnd;
  final int totalNettedVnd;
  final List<SourceSnapshotDto> sourceSnapshots;
  final List<ProposedTransferDto> proposedTransfers;

  const SettlementPreviewDto({
    required this.scope,
    this.groupId,
    required this.canIssue,
    required this.isZeroNetting,
    required this.selectedBillsCount,
    required this.selectedBillsTotalVnd,
    required this.totalTransferAmountVnd,
    this.totalNettedVnd = 0,
    required this.sourceSnapshots,
    required this.proposedTransfers,
  });

  factory SettlementPreviewDto.fromJson(Map<String, dynamic> json) =>
      SettlementPreviewDto(
        scope: (json['scope'] as String?) ?? 'GROUP',
        groupId: json['group_id'] as String?,
        canIssue: (json['can_issue'] as bool?) ?? false,
        isZeroNetting: (json['is_zero_netting'] as bool?) ?? false,
        selectedBillsCount: (json['selected_bills_count'] as int?) ?? 0,
        selectedBillsTotalVnd: (json['selected_bills_total_vnd'] as int?) ?? 0,
        totalTransferAmountVnd:
            (json['total_transfer_amount_vnd'] as int?) ?? 0,
        totalNettedVnd: (json['total_netted_vnd'] as int?) ?? 0,
        sourceSnapshots: ((json['source_snapshots'] as List?) ?? const [])
            .map((e) => SourceSnapshotDto.fromJson(e as Map<String, dynamic>))
            .toList(),
        proposedTransfers: ((json['proposed_transfers'] as List?) ?? const [])
            .map((e) => ProposedTransferDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class TransferItemDto {
  final String id;
  final String batchId;
  final String fromUserId;
  final String fromDisplayName;
  final String toUserId;
  final String toDisplayName;
  final int amountVnd;
  final String status; // UNREPORTED | PENDING_CONFIRMATION | DISPUTED | CONFIRMED
  final int version;
  final String? reportNote;
  final String? disputeReason;
  final String? reportedAt;
  final String? confirmedAt;

  const TransferItemDto({
    required this.id,
    required this.batchId,
    required this.fromUserId,
    required this.fromDisplayName,
    required this.toUserId,
    required this.toDisplayName,
    required this.amountVnd,
    required this.status,
    required this.version,
    this.reportNote,
    this.disputeReason,
    this.reportedAt,
    this.confirmedAt,
  });

  factory TransferItemDto.fromJson(Map<String, dynamic> json) =>
      TransferItemDto(
        id: json['id'] as String,
        batchId: json['batch_id'] as String,
        fromUserId: json['from_user_id'] as String,
        fromDisplayName: (json['from_display_name'] as String?) ?? '',
        toUserId: json['to_user_id'] as String,
        toDisplayName: (json['to_display_name'] as String?) ?? '',
        amountVnd: (json['amount_vnd'] as int?) ?? 0,
        status: (json['status'] as String?) ?? 'UNREPORTED',
        version: (json['version'] as int?) ?? 1,
        reportNote: json['report_note'] as String?,
        disputeReason: json['dispute_reason'] as String?,
        reportedAt: json['reported_at'] as String?,
        confirmedAt: json['confirmed_at'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'batch_id': batchId,
        'from_user_id': fromUserId,
        'from_display_name': fromDisplayName,
        'to_user_id': toUserId,
        'to_display_name': toDisplayName,
        'amount_vnd': amountVnd,
        'status': status,
        'version': version,
        'report_note': reportNote,
        'dispute_reason': disputeReason,
        'reported_at': reportedAt,
        'confirmed_at': confirmedAt,
      };
}

class TransferDetailDto extends TransferItemDto {
  final String batchStatus;
  final String scope;
  final String? groupId;
  final String recipientId;
  final String recipientName;
  final String? bankName;
  final String? accountHolder;
  final String? accountNumber;
  final bool hasQr;
  final bool qrUnavailable;

  const TransferDetailDto({
    required super.id,
    required super.batchId,
    required super.fromUserId,
    required super.fromDisplayName,
    required super.toUserId,
    required super.toDisplayName,
    required super.amountVnd,
    required super.status,
    required super.version,
    super.reportNote,
    super.disputeReason,
    super.reportedAt,
    super.confirmedAt,
    required this.batchStatus,
    required this.scope,
    this.groupId,
    required this.recipientId,
    required this.recipientName,
    this.bankName,
    this.accountHolder,
    this.accountNumber,
    this.hasQr = false,
    this.qrUnavailable = false,
  });

  factory TransferDetailDto.fromJson(Map<String, dynamic> json) =>
      TransferDetailDto(
        id: json['id'] as String,
        batchId: json['batch_id'] as String,
        fromUserId: json['from_user_id'] as String,
        fromDisplayName: (json['from_display_name'] as String?) ?? '',
        toUserId: json['to_user_id'] as String,
        toDisplayName: (json['to_display_name'] as String?) ?? '',
        amountVnd: (json['amount_vnd'] as int?) ?? 0,
        status: (json['status'] as String?) ?? 'UNREPORTED',
        version: (json['version'] as int?) ?? 1,
        reportNote: json['report_note'] as String?,
        disputeReason: json['dispute_reason'] as String?,
        reportedAt: json['reported_at'] as String?,
        confirmedAt: json['confirmed_at'] as String?,
        batchStatus: (json['batch_status'] as String?) ?? 'ISSUED',
        scope: (json['scope'] as String?) ?? 'PAIR',
        groupId: json['group_id'] as String?,
        recipientId:
            (json['recipient_id'] ?? json['to_user_id']) as String,
        recipientName:
            (json['recipient_name'] ?? json['to_display_name'] ?? '') as String,
        bankName: json['bank_name'] as String?,
        accountHolder: json['account_holder'] as String?,
        accountNumber: json['account_number'] as String?,
        hasQr: (json['has_qr'] as bool?) ?? false,
        qrUnavailable: (json['qr_unavailable'] as bool?) ?? false,
      );
}

class SettlementBatchDto {
  final String id;
  final String scope; // PAIR | GROUP
  final String? groupId;
  final String createdBy;
  final String status; // ISSUED | COMPLETED_BY_NETTING | COMPLETED
  final int totalTransferCount;
  final int confirmedTransferCount;
  final int version;
  final String createdAt;
  final String? completedAt;
  final List<TransferItemDto> transfers;

  const SettlementBatchDto({
    required this.id,
    required this.scope,
    this.groupId,
    required this.createdBy,
    required this.status,
    required this.totalTransferCount,
    required this.confirmedTransferCount,
    required this.version,
    required this.createdAt,
    this.completedAt,
    required this.transfers,
  });

  bool get isCompleted =>
      status == 'COMPLETED' || status == 'COMPLETED_BY_NETTING';

  factory SettlementBatchDto.fromJson(Map<String, dynamic> json) =>
      SettlementBatchDto(
        id: json['id'] as String,
        scope: (json['scope'] as String?) ?? 'GROUP',
        groupId: json['group_id'] as String?,
        createdBy: (json['created_by'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'ISSUED',
        totalTransferCount: (json['total_transfer_count'] as int?) ?? 0,
        confirmedTransferCount:
            (json['confirmed_transfer_count'] as int?) ?? 0,
        version: (json['version'] as int?) ?? 1,
        createdAt: (json['created_at'] as String?) ?? '',
        completedAt: json['completed_at'] as String?,
        transfers: ((json['transfers'] as List?) ?? const [])
            .map((e) => TransferItemDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'scope': scope,
        'group_id': groupId,
        'created_by': createdBy,
        'status': status,
        'total_transfer_count': totalTransferCount,
        'confirmed_transfer_count': confirmedTransferCount,
        'version': version,
        'created_at': createdAt,
        'completed_at': completedAt,
        'transfers': transfers.map((t) => t.toJson()).toList(),
      };
}

class PaymentProfileDto {
  final String? id;
  final String userId;
  final String displayName;
  final String? bankName;
  final String? accountNumber;
  final String? accountHolder;
  final bool hasQr;
  final bool qrUnavailable;
  final String? qrStorageKey;
  final int version;
  final String? updatedAt;

  const PaymentProfileDto({
    this.id,
    required this.userId,
    required this.displayName,
    this.bankName,
    this.accountNumber,
    this.accountHolder,
    this.hasQr = false,
    this.qrUnavailable = false,
    this.qrStorageKey,
    required this.version,
    this.updatedAt,
  });

  factory PaymentProfileDto.fromJson(Map<String, dynamic> json) =>
      PaymentProfileDto(
        id: json['id'] as String?,
        userId: json['user_id'] as String,
        displayName: (json['display_name'] as String?) ?? '',
        bankName: json['bank_name'] as String?,
        accountNumber: json['account_number'] as String?,
        accountHolder: json['account_holder'] as String?,
        hasQr: (json['has_qr'] as bool?) ?? false,
        qrUnavailable: (json['qr_unavailable'] as bool?) ?? false,
        qrStorageKey: json['qr_storage_key'] as String?,
        version: (json['version'] as int?) ?? 1,
        updatedAt: json['updated_at'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'display_name': displayName,
        'bank_name': bankName,
        'account_number': accountNumber,
        'account_holder': accountHolder,
        'has_qr': hasQr,
        'qr_unavailable': qrUnavailable,
        'qr_storage_key': qrStorageKey,
        'version': version,
        'updated_at': updatedAt,
      };
}
