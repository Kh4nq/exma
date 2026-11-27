import '../../../core/network/api_client.dart';
import '../domain/bill_repository.dart';

/// Account repository. ApiClient owns envelopes, auth and transport errors.
class RemoteBillRepository implements BillRepository {
  final ApiClient _client;
  const RemoteBillRepository(this._client);

  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(
      BillFilterQuery query) async {
    final response =
        await _client.get('/bills', queryParameters: query.toJson());
    // HD03 list shape clarified with the API consumer: data.items.
    final items = response.data['items'] as List;
    return DataEnvelope(
      data: items
          .map((item) => BillSummaryDto.fromJson(item as Map<String, dynamic>))
          .toList(),
      fetchedAt: response.serverTime,
      isFromStaleCache: false,
    );
  }

  @override
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId) async {
    final response = await _client.get('/bills/$billId');
    return DataEnvelope(
        data: BillDetailDto.fromJson(response.data),
        fetchedAt: response.serverTime,
        isFromStaleCache: false);
  }

  @override
  Future<BillDetailDto> createDraft(CreateBillInput input,
      {required String idempotencyKey}) async {
    final response = await _client.post('/bills',
        body: input.toJson(), idempotencyKey: idempotencyKey);
    return BillDetailDto.fromJson(response.data);
  }

  @override
  Future<BillDetailDto> updateDraft(String billId, UpdateBillInput input,
      {required String idempotencyKey}) async {
    final response = await _client.put('/bills/$billId',
        body: input.toJson(), idempotencyKey: idempotencyKey);
    return BillDetailDto.fromJson(response.data);
  }

  Future<BillDetailDto> _postVersion(
      String path, int expectedVersion, String idempotencyKey,
      {String? reason}) async {
    final response = await _client.post(path,
        body: {
          'expected_version': expectedVersion,
          if (reason != null) 'reason': reason
        },
        idempotencyKey: idempotencyKey);
    return BillDetailDto.fromJson(response.data);
  }

  @override
  Future<BillDetailDto> confirmBill(String billId,
          {required int expectedVersion, required String idempotencyKey}) =>
      _postVersion('/bills/$billId/confirm', expectedVersion, idempotencyKey);

  @override
  Future<BillDetailDto> trashDraft(String billId,
          {required int expectedVersion, required String idempotencyKey}) =>
      _postVersion('/bills/$billId/trash', expectedVersion, idempotencyKey);

  @override
  Future<BillDetailDto> restoreDraft(String billId,
          {required int expectedVersion, required String idempotencyKey}) =>
      _postVersion('/bills/$billId/restore', expectedVersion, idempotencyKey);

  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) async {
    final response = await _client.get('/bills/$billId/cancel-preview');
    return CancelPreviewDto.fromJson(response.data);
  }

  @override
  Future<BillDetailDto> cancelBill(String billId,
          {required int expectedVersion,
          required String reason,
          required String idempotencyKey}) =>
      _postVersion('/bills/$billId/cancel', expectedVersion, idempotencyKey,
          reason: reason);
}
