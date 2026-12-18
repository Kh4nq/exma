import '../../../shared/data_envelope.dart';
import 'settlement_models.dart';

/// Repository contracts for Debts/Settlements/Transfers (`FE4`/`FE5`) and
/// Payment Profiles + Private QR (`FE5`, `HD06`).
abstract class SettlementRepository {
  Future<DataEnvelope<DebtsSummaryDto>> getDebtsSummary({
    String scope = 'PERSONAL',
    String? groupId,
    String? counterpartyId,
  });

  Future<SettlementPreviewDto> previewSettlement({
    required String scope,
    String? groupId,
    String? counterpartyId,
    List<String>? billIds,
    List<String>? obligationIds,
  });

  Future<SettlementBatchDto> issueSettlement({
    required String scope,
    String? groupId,
    String? counterpartyId,
    List<SourceSnapshotDto>? sourceSnapshots,
    List<String>? billIds,
    List<String>? obligationIds,
    required String idempotencyKey,
  });

  Future<DataEnvelope<List<SettlementBatchDto>>> listBatches();

  Future<DataEnvelope<SettlementBatchDto>> getBatch(String batchId);

  Future<DataEnvelope<TransferDetailDto>> getTransferDetail(String transferId);

  Future<SettlementBatchDto> reportPaid(
    String transferId, {
    required int expectedVersion,
    String? note,
    required String idempotencyKey,
  });

  Future<SettlementBatchDto> disputeTransfer(
    String transferId, {
    required int expectedVersion,
    String? reason,
    required String idempotencyKey,
  });

  Future<SettlementBatchDto> confirmReceived(
    String transferId, {
    required int expectedVersion,
    required String idempotencyKey,
  });
}

abstract class PaymentProfileRepository {
  Future<DataEnvelope<PaymentProfileDto>> getMyPaymentProfile();

  Future<PaymentProfileDto> updateMyPaymentProfile({
    required int expectedVersion,
    String? bankName,
    String? accountHolder,
    String? accountNumber,
    required String idempotencyKey,
  });

  Future<PaymentProfileDto> uploadMyQrImage({
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
    String? idempotencyKey,
  });

  Future<PaymentProfileDto> deleteMyQrImage({String? idempotencyKey});

  Future<List<int>> getMyQrBytes();

  Future<List<int>> getTransferRecipientQrBytes(String transferId);
}
