import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/dio_api_client.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/groups/data/mock_group_repository.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_models.dart';

class _InMemoryCacheStore extends AccountReadCacheStore {
  final Map<String, Map<String, dynamic>> _store = {};

  _InMemoryCacheStore() : super(ExmaLocalDb());

  String _key(String userId, String entityType, String entityId) =>
      '$userId|$entityType|$entityId';

  @override
  Future<void> put({
    required String userId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required int version,
    DateTime? fetchedAt,
  }) async {
    _store[_key(userId, entityType, entityId)] = {
      'payload': payload,
      'version': version,
      'fetched_at': fetchedAt ?? DateTime.now().toUtc(),
    };
  }

  @override
  Future<Map<String, dynamic>?> get({
    required String userId,
    required String entityType,
    required String entityId,
  }) async {
    return _store[_key(userId, entityType, entityId)];
  }

  @override
  Future<void> delete({
    required String userId,
    required String entityType,
    required String entityId,
  }) async {
    _store.remove(_key(userId, entityType, entityId));
  }

  @override
  Future<void> clearForUser(String userId) async {
    _store.removeWhere((k, _) => k.startsWith('$userId|'));
  }
}

class _StubApiClient implements ApiClient {
  Future<ApiResponse<Map<String, dynamic>>> Function(String path)? onGet;

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    if (onGet != null) return onGet!(path);
    throw UnimplementedError();
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(
    String path, {
    required String fileField,
    required String filePath,
    List<int>? fileBytes,
    String? fileName,
    Map<String, String>? fields,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) =>
      throw UnimplementedError();
}

typedef _TimeoutHandler = Future<ResponseBody> Function(RequestOptions options);

class _TimeoutAdapter implements HttpClientAdapter {
  final _TimeoutHandler handler;
  final List<RequestOptions> requests = [];

  _TimeoutAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await requestStream?.drain<void>();
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Group claims + dual-version concurrency guards', () {
    late MockBillRepository billRepo;
    late MockGroupRepository groupRepo;

    setUp(() {
      billRepo = MockBillRepository(ownerId: BillFixtures.an);
      groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.an,
        currentDisplayName: 'An',
      );
      groupRepo.readBillDetail = (id) => billRepo.peekBill(id);
      groupRepo.onBillSynced = (bill) => billRepo.putSyncedBill(bill);
      billRepo.hasPendingClaimSubmissions =
          groupRepo.hasPendingSubmissionsForBill;
      billRepo.addBillChangedListener(groupRepo.syncFromBillMutation);
    });

    var draftCounter = 0;
    Future<BillDetail> createGroupDraft({String title = 'Ăn trưa nhóm'}) {
      draftCounter++;
      return billRepo.createDraft(
        CreateBillInput(
          title: title,
          purchaseDate: '2026-11-10',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Lẩu bò',
              unit: 'nồi',
              unitPriceVnd: 200000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: [BillFixtures.an, BillFixtures.binh],
            ),
            BillItemInput(
              name: 'Trà đá',
              unit: 'ly',
              unitPriceVnd: 20000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: [BillFixtures.binh],
            ),
          ],
        ),
        idempotencyKey: 'k-create-$draftCounter',
      );
    }

    test(
        'closeClaimRequest with PENDING proposal still blocks confirmBill with 409',
        () async {
      final draft = await createGroupDraft();
      final cr = await groupRepo.openClaimRequest(
        draft.id,
        expectedVersion: draft.version,
        idempotencyKey: 'k-open-1',
      );

      // Member Binh submits proposal
      groupRepo.currentUserId = BillFixtures.binh;
      groupRepo.currentDisplayName = 'Bình';
      await groupRepo.submitClaimByRequestId(
        cr.id,
        expectedContentVersion: draft.contentVersion,
        selectedItemIds: [draft.items.first.id],
        idempotencyKey: 'k-sub-1',
      );

      // Owner closes claim collection without reviewing PENDING proposal
      groupRepo.currentUserId = BillFixtures.an;
      groupRepo.currentDisplayName = 'An';
      final closed = await groupRepo.closeClaimRequest(
        draft.id,
        expectedVersion: billRepo.peekBill(draft.id)!.version,
        idempotencyKey: 'k-close-1',
      );
      expect(closed.isOpen, isFalse);
      expect(groupRepo.hasPendingSubmissionsForBill(draft.id), isTrue);

      await expectLater(
        () => billRepo.confirmBill(
          draft.id,
          expectedVersion: billRepo.peekBill(draft.id)!.version,
          idempotencyKey: 'k-confirm-1',
        ),
        throwsA(
          isA<ApiError>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', 'INVALID_STATE_TRANSITION'),
        ),
      );
    });

    test(
        'content_version edit and trashDraft supersede PENDING claims while preserving billContentVersion',
        () async {
      final d1 = await createGroupDraft(title: 'Bản 1');
      final cr1 = await groupRepo.openClaimRequest(
        d1.id,
        expectedVersion: d1.version,
        idempotencyKey: 'k-open-2',
      );

      groupRepo.currentUserId = BillFixtures.binh;
      groupRepo.currentDisplayName = 'Bình';
      await groupRepo.submitClaimByRequestId(
        cr1.id,
        expectedContentVersion: d1.contentVersion,
        selectedItemIds: [d1.items.first.id],
        idempotencyKey: 'k-sub-2',
      );

      // Item price change bumps content_version -> auto-closes & supersedes PENDING
      groupRepo.currentUserId = BillFixtures.an;
      groupRepo.currentDisplayName = 'An';
      final currentV = billRepo.peekBill(d1.id)!.version;
      final edited = await billRepo.updateDraft(
        d1.id,
        UpdateBillInput(
          expectedVersion: currentV,
          title: 'Bản 1',
          purchaseDate: '2026-11-10',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Lẩu bò',
              unit: 'nồi',
              unitPriceVnd: 250000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: [BillFixtures.an, BillFixtures.binh],
            ),
          ],
        ),
        idempotencyKey: 'k-upd-2',
      );
      expect(edited.contentVersion, d1.contentVersion + 1);
      final syncedCr = await groupRepo.getBillClaims(d1.id);
      expect(syncedCr, isNotNull);
      expect(syncedCr!.submissions.first.status, 'SUPERSEDED');
      expect(syncedCr.submissions.first.billContentVersion, d1.contentVersion);
      expect(groupRepo.hasPendingSubmissionsForBill(d1.id), isFalse);

      // Trash flow also supersedes PENDING submissions cleanly
      final d2 = await createGroupDraft(title: 'Bản 2');
      final cr2 = await groupRepo.openClaimRequest(
        d2.id,
        expectedVersion: d2.version,
        idempotencyKey: 'k-open-3',
      );
      groupRepo.currentUserId = BillFixtures.binh;
      await groupRepo.submitClaimByRequestId(
        cr2.id,
        expectedContentVersion: d2.contentVersion,
        selectedItemIds: [d2.items.first.id],
        idempotencyKey: 'k-sub-3',
      );
      groupRepo.currentUserId = BillFixtures.an;
      await billRepo.trashDraft(
        d2.id,
        expectedVersion: billRepo.peekBill(d2.id)!.version,
        idempotencyKey: 'k-trash-3',
      );
      final trashedCr = await groupRepo.getBillClaims(d2.id);
      expect(trashedCr!.submissions.first.status, 'SUPERSEDED');
      expect(trashedCr.submissions.first.billContentVersion, d2.contentVersion);
    });

    test(
        'reviewProposal APPROVE with notUsed removes member from items & enforces version locks',
        () async {
      final draft = await createGroupDraft(title: 'Duyệt không dùng');
      final cr = await groupRepo.openClaimRequest(
        draft.id,
        expectedVersion: draft.version,
        idempotencyKey: 'k-open-4',
      );

      groupRepo.currentUserId = BillFixtures.binh;
      groupRepo.currentDisplayName = 'Bình';
      final updatedCr = await groupRepo.submitClaimByRequestId(
        cr.id,
        expectedContentVersion: draft.contentVersion,
        selectedItemIds: const [],
        notUsed: true,
        idempotencyKey: 'k-sub-4',
      );
      final propId = updatedCr.submissions.first.id;

      // Stale version check
      groupRepo.currentUserId = BillFixtures.an;
      groupRepo.currentDisplayName = 'An';
      await expectLater(
        () => groupRepo.reviewProposal(
          propId,
          action: 'APPROVE',
          expectedVersion: 1, // stale
          expectedContentVersion: draft.contentVersion,
          idempotencyKey: 'k-rev-stale',
        ),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'VERSION_CONFLICT'),
        ),
      );

      // Valid approve removes Binh from both Lẩu bò & Trà đá
      final latestVersion = billRepo.peekBill(draft.id)!.version;
      await groupRepo.reviewProposal(
        propId,
        action: 'APPROVE',
        expectedVersion: latestVersion,
        expectedContentVersion: draft.contentVersion,
        idempotencyKey: 'k-rev-ok',
      );
      final after = billRepo.peekBill(draft.id)!;
      expect(
        after.items.every(
          (item) =>
              !item.allocations.any((a) => a.beneficiaryId == BillFixtures.binh),
        ),
        isTrue,
      );
    });
  });

  group('Settlement netting & conditional cancellation 2c > 2b > 2a', () {
    test(
        'COMPLETED_BY_NETTING blocks cancel (2a), DISPUTED blocks cancel (2b), and stale/empty settle rejects with 409',
        () async {
      final billRepo = MockBillRepository(ownerId: BillFixtures.an);
      final settlementRepo = MockSettlementRepository(
        currentUserId: BillFixtures.chi,
        groupOwnerId: BillFixtures.chi,
        seedH01: false,
      );
      settlementRepo.onBillLedgerSynced = (
        billId, {
        required obligations,
        activeBatchId,
        pendingTransferId,
      }) {
        billRepo.syncObligationsFromLedger(
          billId,
          obligations: obligations,
          activeSettlementBatchId: activeBatchId,
          pendingTransferId: pendingTransferId,
        );
      };

      // Bill 1: An pays 200k for An & Binh (Binh owes An 100k)
      final b1Draft = await billRepo.createDraft(
        CreateBillInput(
          title: 'Bữa 1',
          purchaseDate: '2026-11-11',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Cơm',
              unit: 'phần',
              unitPriceVnd: 200000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: [BillFixtures.an, BillFixtures.binh],
            ),
          ],
        ),
        idempotencyKey: 'k-b1-c',
      );
      final b1 = await billRepo.confirmBill(
        b1Draft.id,
        expectedVersion: b1Draft.version,
        idempotencyKey: 'k-b1-ok',
      );
      settlementRepo.syncConfirmedBill(b1);

      // Bill 2: Binh pays 200k for An & Binh (An owes Binh 100k)
      billRepo.ownerId = BillFixtures.binh;
      final b2Draft = await billRepo.createDraft(
        CreateBillInput(
          title: 'Bữa 2',
          purchaseDate: '2026-11-11',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Nước',
              unit: 'phần',
              unitPriceVnd: 200000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: [BillFixtures.an, BillFixtures.binh],
            ),
          ],
        ),
        idempotencyKey: 'k-b2-c',
      );
      final b2 = await billRepo.confirmBill(
        b2Draft.id,
        expectedVersion: b2Draft.version,
        idempotencyKey: 'k-b2-ok',
      );
      settlementRepo.syncConfirmedBill(b2);

      // Empty billIds rejected
      await expectLater(
        () => settlementRepo.issueSettlement(
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          billIds: const [],
          idempotencyKey: 'k-empty-bills',
        ),
        throwsA(
          isA<ApiError>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', 'INVALID_STATE_TRANSITION'),
        ),
      );

      // Stale sourceSnapshots rejected
      await expectLater(
        () => settlementRepo.issueSettlement(
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          sourceSnapshots: [
            SourceSnapshotDto(
              obligationId: b1.obligations.single.id,
              version: 999,
            ),
          ],
          billIds: [b1.id, b2.id],
          idempotencyKey: 'k-stale-snap',
        ),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'VERSION_CONFLICT'),
        ),
      );

      // Zero-netting COMPLETED_BY_NETTING batch
      final nettedBatch = await settlementRepo.issueSettlement(
        scope: 'GROUP',
        groupId: BillFixtures.groupId,
        billIds: [b1.id, b2.id],
        idempotencyKey: 'k-net-ok',
      );
      expect(nettedBatch.status, 'COMPLETED_BY_NETTING');
      billRepo.ownerId = BillFixtures.an;
      await expectLater(
        () => billRepo.getCancelPreview(b1.id),
        throwsA(
          isA<ApiError>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', 'BILL_LOCKED_IN_SETTLEMENT'),
        ),
      );

      // Bill 3: DISPUTED transfer still triggers 2b BILL_HAS_PENDING_TRANSFER
      final b3Draft = await billRepo.createDraft(
        CreateBillInput(
          title: 'Bữa 3',
          purchaseDate: '2026-11-12',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Cafe',
              unit: 'ly',
              unitPriceVnd: 100000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: [BillFixtures.an, BillFixtures.binh],
            ),
          ],
        ),
        idempotencyKey: 'k-b3-c',
      );
      final b3 = await billRepo.confirmBill(
        b3Draft.id,
        expectedVersion: b3Draft.version,
        idempotencyKey: 'k-b3-ok',
      );
      settlementRepo.syncConfirmedBill(b3);

      final batch3 = await settlementRepo.issueSettlement(
        scope: 'GROUP',
        groupId: BillFixtures.groupId,
        billIds: [b3.id],
        idempotencyKey: 'k-b3-issue',
      );
      final tr = batch3.transfers.single;
      settlementRepo.currentUserId = tr.fromUserId;
      await settlementRepo.reportPaid(
        tr.id,
        expectedVersion: tr.version,
        idempotencyKey: 'k-rp-3',
      );
      settlementRepo.currentUserId = tr.toUserId;
      await settlementRepo.disputeTransfer(
        tr.id,
        expectedVersion: tr.version + 1,
        reason: 'Chưa thấy tiền vào tài khoản',
        idempotencyKey: 'k-disp-3',
      );

      await expectLater(
        () => billRepo.getCancelPreview(b3.id),
        throwsA(
          isA<ApiError>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', 'BILL_HAS_PENDING_TRANSFER'),
        ),
      );
    });
  });

  group('Transport, 403/404 cache eviction & CLAIM_REQUEST route', () {
    test(
        'DioApiClient skips Idempotency-Key on /auth/login & /settlements/preview and throws NETWORK_ERROR on timeout',
        () async {
      final tokenStore = InMemoryTokenStore();
      await tokenStore.writeAccessToken('jwt');
      final adapter = _TimeoutAdapter((options) async {
        throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 5),
          requestOptions: options,
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'))
        ..httpClientAdapter = adapter;
      final client = DioApiClient(dio: dio, tokenStore: tokenStore);

      await expectLater(
        () => client.post('/auth/login', body: {'email': 'a@b.com'}),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
        ),
      );
      expect(
        adapter.requests.last.headers.containsKey('Idempotency-Key'),
        isFalse,
      );

      await expectLater(
        () => client.post(
          '/settlements/preview',
          body: {'scope': 'PERSONAL'},
        ),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
        ),
      );
      expect(
        adapter.requests.last.headers.containsKey('Idempotency-Key'),
        isFalse,
      );
    });

    test(
        'RemoteBillRepository evicts cached BILL on 403/404 so subsequent offline read cannot leak stale data',
        () async {
      final cache = _InMemoryCacheStore();
      final client = _StubApiClient();
      final repo = RemoteBillRepository(
        client,
        cacheStore: cache,
        userId: BillFixtures.an,
      );

      // 1st GET succeeds and caches bill
      var callCount = 0;
      client.onGet = (_) async {
        callCount++;
        if (callCount == 1) {
          return ApiResponse(
            data: BillFixtures.h01.toJson(),
            requestId: 'r1',
            serverTime: DateTime.now().toUtc(),
          );
        }
        if (callCount == 2) {
          throw const ApiError(
            statusCode: 403,
            code: 'FORBIDDEN',
            message: 'Access revoked',
          );
        }
        throw const SocketException('Offline');
      };

      final first = await repo.getBillDetail(BillFixtures.h01.id);
      expect(first.data.id, BillFixtures.h01.id);
      expect(first.isFromStaleCache, isFalse);

      // 2nd GET returns 403 -> evicts cache & rethrows
      await expectLater(
        () => repo.getBillDetail(BillFixtures.h01.id),
        throwsA(isA<ApiError>().having((e) => e.statusCode, 'statusCode', 403)),
      );

      // 3rd GET goes offline -> must NOT serve revoked cache!
      await expectLater(
        () => repo.getBillDetail(BillFixtures.h01.id),
        throwsA(isA<SocketException>()),
      );
    });

    test('CLAIM_REQUEST notification resolves to /claims/:id & verificationEndpoint',
        () {
      final target = resolveNotificationTargetRoute('CLAIM_REQUEST', 'cr_123');
      expect(target, isNotNull);
      expect(target!.path, '/claims/cr_123');
      expect(target.verificationEndpoint, '/claim-requests/cr_123');
    });
  });
}
