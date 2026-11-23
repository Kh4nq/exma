import '../../../shared/data_envelope.dart';
import 'bill_input.dart';
import 'bill_models.dart';
export '../../../shared/data_envelope.dart';
export '../../../core/network/api_error.dart';
export 'bill_input.dart';
export 'bill_models.dart';

abstract class BillRepository {
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(BillFilterQuery query);
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId);
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  });
  Future<BillDetailDto> updateDraft(
    String billId,
    UpdateBillInput input, {
    required String idempotencyKey,
  });
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  });
  Future<BillDetailDto> trashDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  });
  Future<BillDetailDto> restoreDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  });
  Future<CancelPreviewDto> getCancelPreview(String billId);
  Future<BillDetailDto> cancelBill(
    String billId, {
    required int expectedVersion,
    required String reason,
    required String idempotencyKey,
  });
}
