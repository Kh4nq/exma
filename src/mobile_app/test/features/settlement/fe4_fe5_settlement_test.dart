import 'dart:io';
import 'package:exma_mobile/core/session/session_state.dart'
    show tokenStoreProvider;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart';
import 'package:exma_mobile/features/groups/data/mock_group_repository.dart';
import 'package:exma_mobile/features/groups/domain/group_repository.dart';
import 'package:exma_mobile/features/search_stats/application/search_stats_providers.dart';
import 'package:exma_mobile/features/search_stats/data/mock_search_stats_repository.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/data/remote_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_models.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_repository.dart';

class _SettlementApiCall {
  final String method;
  final String path;
  final Map<String, dynamic>? query;
  final Object? body;
  final String? idempotencyKey;
  final String? fileField;
  final String? filePath;
  final List<int>? fileBytes;
  final String? fileName;

  const _SettlementApiCall(
    this.method,
    this.path, {
    this.query,
    this.body,
    this.idempotencyKey,
    this.fileField,
    this.filePath,
    this.fileBytes,
    this.fileName,
  });
}

class _FakeSettlementApiClient implements ApiClient {
  final List<_SettlementApiCall> calls = [];
  bool offline = false;
  ApiError? forcedError;
  Map<String, dynamic> nextData = const {};
  List<int> nextBytes = kSampleQrPngBytes;
  final DateTime serverTime = DateTime.utc(2026, 11, 20, 10, 0);

  Future<ApiResponse<Map<String, dynamic>>> _handle(
    _SettlementApiCall call,
  ) async {
    calls.add(call);
    if (forcedError != null) throw forcedError!;
    if (offline) {
      throw const ApiError(
        code: 'NETWORK_ERROR',
        message: 'Mất kết nối mạng.',
      );
    }
    return ApiResponse(
      data: nextData,
      requestId: 'req_settle_test',
      serverTime: serverTime,
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) =>
      _handle(_SettlementApiCall('GET', path, query: queryParameters));

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(
        _SettlementApiCall(
          'POST',
          path,
          body: body,
          idempotencyKey: idempotencyKey,
        ),
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(
        _SettlementApiCall(
          'PUT',
          path,
          body: body,
          idempotencyKey: idempotencyKey,
        ),
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnsupportedError('Unexpected PATCH');

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(
        _SettlementApiCall(
          'DELETE',
          path,
          body: body,
          idempotencyKey: idempotencyKey,
        ),
      );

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
      _handle(
        _SettlementApiCall(
          'MULTIPART',
          path,
          fileField: fileField,
          filePath: filePath,
          fileBytes: fileBytes,
          fileName: fileName,
          idempotencyKey: idempotencyKey,
        ),
      );

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) async {
    calls.add(_SettlementApiCall('BYTES', path));
    if (forcedError != null) throw forcedError!;
    return nextBytes;
  }
}

class _FakeBankLauncher implements ExternalBankLauncher {
  final List<Uri> launchedUris = [];

  @override
  Future<bool> openBankApp(Uri uri) async {
    launchedUris.add(uri);
    return true;
  }
}

class _FakeQrPicker implements QrImagePicker {
  final String? pickedPath;
  const _FakeQrPicker(this.pickedPath);

  @override
  Future<String?> pickQrImagePath() async => pickedPath;
}

class _UncertainConfirmRepo extends MockSettlementRepository {
  bool timeoutNextConfirm = false;
  bool commitBeforeTimeout = true;
  final List<String> confirmKeys = [];
  VoidCallback? onDetailRead;

  @override
  Future<DataEnvelope<TransferDetailDto>> getTransferDetail(String id) async {
    final detail = await super.getTransferDetail(id);
    onDetailRead?.call();
    return detail;
  }

  _UncertainConfirmRepo({
    super.currentUserId,
    super.groupOwnerId,
  });

  @override
  Future<SettlementBatchDto> confirmReceived(
    String transferId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    confirmKeys.add(idempotencyKey);
    if (timeoutNextConfirm) {
      timeoutNextConfirm = false;
      if (commitBeforeTimeout) {
        await super.confirmReceived(
          transferId,
          expectedVersion: expectedVersion,
          idempotencyKey: idempotencyKey,
        );
      }
      throw NetworkUncertainException(
        idempotencyKey: idempotencyKey,
        endpoint: '/transfers/$transferId/confirm-received',
        message: 'timeout',
      );
    }
    return super.confirmReceived(
      transferId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }
}

class _UncertainIssueRepo extends MockSettlementRepository {
  bool timeoutNextIssue = false;
  bool throwSocketOnNextIssue = false;
  bool commitBeforeTimeout = true;
  final List<String> issueKeys = [];

  _UncertainIssueRepo({
    super.currentUserId,
    super.groupOwnerId,
  });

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
    issueKeys.add(idempotencyKey);
    if (throwSocketOnNextIssue) {
      throwSocketOnNextIssue = false;
      throw const SocketException('Offline during reconcile');
    }
    if (timeoutNextIssue) {
      timeoutNextIssue = false;
      if (commitBeforeTimeout) {
        await super.issueSettlement(
          scope: scope,
          groupId: groupId,
          counterpartyId: counterpartyId,
          sourceSnapshots: sourceSnapshots,
          billIds: billIds,
          obligationIds: obligationIds,
          idempotencyKey: idempotencyKey,
        );
      }
      throw NetworkUncertainException(
        idempotencyKey: idempotencyKey,
        endpoint: '/settlements',
        message: 'timeout',
      );
    }
    return super.issueSettlement(
      scope: scope,
      groupId: groupId,
      counterpartyId: counterpartyId,
      sourceSnapshots: sourceSnapshots,
      billIds: billIds,
      obligationIds: obligationIds,
      idempotencyKey: idempotencyKey,
    );
  }
}

const _participants = [
  BillParticipant(BillFixtures.an, 'An'),
  BillParticipant(BillFixtures.binh, 'Bình'),
  BillParticipant(BillFixtures.chi, 'Chi'),
];

Future<ProviderContainer> _pumpSettlementApp(
  WidgetTester t, {
  required BillRepository billRepo,
  required GroupRepository groupRepo,
  required SettlementRepository settlementRepo,
  required PaymentProfileRepository paymentRepo,
  required String location,
  String userId = BillFixtures.an,
  String displayName = 'An',
  ExternalBankLauncher? bankLauncher,
  QrImagePicker? qrPicker,
}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);
  final searchStatsRepo = MockSearchStatsRepository(billRepo, ownerId: userId);

  await t.pumpWidget(
    ProviderScope(
      overrides: [
        billRepositoryProvider.overrideWithValue(billRepo),
        groupRepositoryProvider.overrideWithValue(groupRepo),
        settlementRepositoryProvider.overrideWithValue(settlementRepo),
        paymentProfileRepositoryProvider.overrideWithValue(paymentRepo),
        searchRepositoryProvider.overrideWithValue(searchStatsRepo),
        statsRepositoryProvider.overrideWithValue(searchStatsRepo),
        if (bankLauncher != null)
          externalBankLauncherProvider.overrideWithValue(bankLauncher),
        if (qrPicker != null)
          qrImagePickerProvider.overrideWithValue(qrPicker),
        billRouterProvider.overrideWithValue(router),
        billSessionProvider.overrideWithValue(
          SessionState(
            mode: AppMode.authenticated,
            userId: userId,
            displayName: displayName,
          ),
        ),
        billParticipantsProvider.overrideWithValue(_participants),
      ],
      child: const BillsApp(),
    ),
  );
  await t.pumpAndSettle();
  return ProviderScope.containerOf(t.element(find.byType(BillsApp)));
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  sqfliteFfiInit();

  test(
    'RemoteSettlementRepository & RemotePaymentProfileRepository enforce HD06 endpoints, private QR safety, and per-user cache',
    () async {
      final localDb = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(localDb.close);
      final cache = AccountReadCacheStore(localDb);
      final api = _FakeSettlementApiClient();
      final settleAn = RemoteSettlementRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.an,
      );
      final settleBinh = RemoteSettlementRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.binh,
      );
      final payAn = RemotePaymentProfileRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.an,
      );

      api.nextData = {
        'scope': 'PERSONAL',
        'my_to_pay_vnd': 0,
        'my_to_receive_vnd': 270000,
        'member_balances': const <Map<String, dynamic>>[],
        'open_sources': const <Map<String, dynamic>>[],
        'active_batches': const <Map<String, dynamic>>[],
      };
      final onlineSummary = await settleAn.getDebtsSummary(scope: 'PERSONAL');
      expect(onlineSummary.isFromStaleCache, isFalse);
      expect(onlineSummary.data.myToReceiveVnd, 270000);

      // Offline read serves An's stale cache without leaking to Bình
      api.offline = true;
      final staleAn = await settleAn.getDebtsSummary(scope: 'PERSONAL');
      expect(staleAn.isFromStaleCache, isTrue);
      expect(staleAn.data.myToReceiveVnd, 270000);
      await expectLater(
        settleBinh.getDebtsSummary(scope: 'PERSONAL'),
        throwsA(isA<ApiError>()),
      );

      // PaymentProfile PUT never sends qr_storage_key (prevents Path Traversal & preserves QR)
      api.offline = false;
      api.calls.clear();
      api.nextData = {
        'id': 'pp_an',
        'user_id': BillFixtures.an,
        'display_name': 'An',
        'bank_name': 'VCB',
        'account_holder': 'NGUYEN VAN AN',
        'account_number': '0123456789',
        'has_qr': true,
        'version': 2,
      };
      final updatedProfile = await payAn.updateMyPaymentProfile(
        expectedVersion: 1,
        bankName: ' VCB ',
        accountHolder: ' NGUYEN VAN AN ',
        accountNumber: ' 0123456789 ',
        idempotencyKey: 'idem_pp_put',
      );
      expect(updatedProfile.hasQr, isTrue);
      final putBody = api.calls.last.body as Map<String, dynamic>;
      expect(putBody.containsKey('qr_storage_key'), isFalse);
      expect(putBody['account_number'], '0123456789');

      // Multipart upload, DELETE QR, and binary recipient QR bytes
      await payAn.uploadMyQrImage(filePath: '/tmp/qr.png');
      expect(api.calls.last.method, 'MULTIPART');
      expect(api.calls.last.path, '/users/me/payment-profile/qr');
      expect(api.calls.last.fileField, 'file');

      await payAn.deleteMyQrImage();
      expect(api.calls.last.method, 'DELETE');
      expect(api.calls.last.path, '/users/me/payment-profile/qr');

      final qrBytes = await payAn.getTransferRecipientQrBytes('tr_01');
      expect(api.calls.last.method, 'BYTES');
      expect(api.calls.last.path, '/transfers/tr_01/recipient-qr');
      expect(qrBytes, kSampleQrPngBytes);
    },
  );

  testWidgets(
    'DebtsScreen (UI-22) shows OfflineBanner and disables issuing when offline; MEMBER is blocked from issuing GROUP settlement (TC-23)',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.an,
        currentDisplayName: 'An',
      );
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.an,
        groupOwnerId: BillFixtures.chi,
        isOffline: true,
      );

      final container = await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/debts',
        userId: BillFixtures.an,
        displayName: 'An',
      );

      expect(find.byKey(const Key('debts-offline-banner')), findsOneWidget);
      final cta = t.widget<FilledButton>(
        find.byKey(const Key('open-new-settlement')),
      );
      expect(cta.onPressed, isNull);

      // Reconnect online as An (MEMBER of Nhà chung, Chi is OWNER) -> preview GROUP -> blocked from issuing
      settleRepo.isOffline = false;
      container
          .read(billRouterProvider)
          .go('/settlements/new?scope=GROUP&groupId=${BillFixtures.groupId}');
      await t.pumpAndSettle();

      await _tap(t, find.byKey(const Key('preview-settlement-cta')));
      expect(
        find.byKey(const Key('cannot-issue-group-banner')),
        findsOneWidget,
      );
      final issueBtn = t.widget<FilledButton>(
        find.byKey(const Key('issue-settlement-cta')),
      );
      expect(issueBtn.onPressed, isNull);
    },
  );

  testWidgets(
    'TC-22 & TC-23 (UI-23..UI-25, UI-51): Group OWNER Chi previews cross-debt netting, issues batch without premature deduction, and PAIR exact netting reaches COMPLETED_BY_NETTING',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.chi,
        groupOwnerId: BillFixtures.chi,
      );
      // Add cross-debt inside Nhà chung: An owes Bình 50.000đ -> Bình->An nets to 130k, Chi->An stays 90k (total transfer = 220.000đ)
      settleRepo.addOpenObligation(
        id: 'ob_cross_50k',
        billId: 'bill_cross_50k',
        groupId: BillFixtures.groupId,
        debtorId: BillFixtures.an,
        creditorId: BillFixtures.binh,
        amountVnd: 50000,
      );

      await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/settlements/new?scope=GROUP&groupId=${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      await _tap(t, find.byKey(const Key('preview-settlement-cta')));
      expect(
        find.byKey(const Key('preview-transfer-summary-card')),
        findsOneWidget,
      );
      expect(find.text('220.000 đ'), findsWidgets);

      await _tap(t, find.byKey(const Key('issue-settlement-cta')));
      expect(find.byKey(const Key('batch-progress-text')), findsOneWidget);
      expect(find.text('Tiến độ: Đã trả 0/2 khoản'), findsOneWidget);

      // Verify HD06 invariant: ISSUED batch reserves obligations (180k + 90k - 50k = 220k net receivable)
      // and does NOT prematurely deduct An's receivable balance before confirm-received!
      settleRepo.currentUserId = BillFixtures.an;
      final anSummaryAfterIssue =
          await settleRepo.getDebtsSummary(scope: 'PERSONAL');
      expect(anSummaryAfterIssue.data.myToReceiveVnd, 220000);
      expect(anSummaryAfterIssue.data.myToPayVnd, 0);

      // Verify PAIR exact cross-debt (An <-> Bình 100.000đ each) -> COMPLETED_BY_NETTING immediately
      final pairRepo = MockSettlementRepository(
        currentUserId: BillFixtures.an,
        seedH01: false,
      );
      pairRepo.addOpenObligation(
        id: 'pair_1',
        billId: 'bill_p1',
        debtorId: BillFixtures.an,
        creditorId: BillFixtures.binh,
        amountVnd: 100000,
      );
      pairRepo.addOpenObligation(
        id: 'pair_2',
        billId: 'bill_p2',
        debtorId: BillFixtures.binh,
        creditorId: BillFixtures.an,
        amountVnd: 100000,
      );
      final nettedBatch = await pairRepo.issueSettlement(
        scope: 'PAIR',
        counterpartyId: BillFixtures.binh,
        idempotencyKey: 'idem_pair_netting',
      );
      expect(nettedBatch.status, 'COMPLETED_BY_NETTING');
      expect(nettedBatch.transfers, isEmpty);
      final afterNetted = await pairRepo.getDebtsSummary(scope: 'PERSONAL');
      expect(afterNetted.data.myToPayVnd, 0);
      expect(afterNetted.data.myToReceiveVnd, 0);
    },
  );

  testWidgets(
    'TC-24 (UI-26..UI-28): PaymentProfileScreen saves bank info without wiping QR, deletes QR, and uploads new QR',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.an,
      );

      await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/payment-profile',
        userId: BillFixtures.an,
        displayName: 'An',
        qrPicker: const _FakeQrPicker('mock_picked_qr.png'),
      );

      expect(find.text('Thông tin nhận tiền'), findsOneWidget);
      await t.enterText(
        find.byKey(const Key('payment-account-number')),
        '9988776655',
      );
      await _tap(t, find.byKey(const Key('save-payment-profile')));
      expect(
        find.text('Đã lưu thông tin ngân hàng (giữ nguyên mã QR hiện có).'),
        findsOneWidget,
      );

      final afterSave = await settleRepo.getMyPaymentProfile();
      expect(afterSave.data.accountNumber, '9988776655');
      expect(afterSave.data.hasQr, isTrue);

      // Delete QR -> hasQr becomes false
      await t.scrollUntilVisible(
        find.byKey(const Key('delete-qr-button')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await _tap(t, find.byKey(const Key('delete-qr-button')));
      expect(find.text('Đã xóa ảnh QR nhận tiền.'), findsOneWidget);
      expect((await settleRepo.getMyPaymentProfile()).data.hasQr, isFalse);

      // Upload QR -> hasQr becomes true again
      await t.scrollUntilVisible(
        find.byKey(const Key('upload-qr-button')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await _tap(t, find.byKey(const Key('upload-qr-button')));
      expect(
        find.textContaining('Đã tải lên ảnh QR nhận tiền'),
        findsOneWidget,
      );
      expect((await settleRepo.getMyPaymentProfile()).data.hasQr, isTrue);
    },
  );

  testWidgets(
    'TC-25 (UI-29..UI-32): Payer Bình opens QR, launches bank app without status mutation, reports paid keeping balance unchanged, and sees zero MR-05 withdraw actions',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.chi,
        groupOwnerId: BillFixtures.chi,
      );
      final batch = await settleRepo.issueSettlement(
        scope: 'GROUP',
        groupId: BillFixtures.groupId,
        idempotencyKey: 'idem_issue_tc25',
      );
      final binhTransfer =
          batch.transfers.firstWhere((tr) => tr.fromUserId == BillFixtures.binh);
      // Use a supported bank code for the valid VietQR launch case.
      settleRepo.currentUserId = BillFixtures.an;
      await settleRepo.updateMyPaymentProfile(
        expectedVersion: 1,
        bankName: 'VCB',
        accountNumber: '000000002036',
        accountHolder: 'AN',
        idempotencyKey: 'valid-bank',
      );
      settleRepo.currentUserId = BillFixtures.binh;
      final fakeBank = _FakeBankLauncher();

      await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/transfers/${binhTransfer.id}',
        userId: BillFixtures.binh,
        displayName: 'Bình',
        bankLauncher: fakeBank,
      );

      expect(find.text('Chuyển cho An'), findsOneWidget);

      // Launching external bank app must NEVER auto-mutate transfer status
      await _tap(t, find.byKey(const Key('open-bank-app')));
      expect(fakeBank.launchedUris, hasLength(1));
      final unchanged = await settleRepo.getTransferDetail(binhTransfer.id);
      expect(unchanged.data.status, 'UNREPORTED');

      // Open private recipient QR screen (UI-31)
      await _tap(t, find.byKey(const Key('open-transfer-qr')));
      expect(find.byKey(const Key('recipient-qr-image')), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();

      // Report paid -> status becomes PENDING_CONFIRMATION, ledger balance stays 180.000đ, zero MR-05 withdraw button
      await t.enterText(
        find.byKey(const Key('report-paid-note-field')),
        'Bình chuyển tiền H01',
      );
      await _tap(t, find.byKey(const Key('report-paid-button')));
      expect(
        find.textContaining('Đã báo chuyển tiền. Số dư công nợ giữ nguyên'),
        findsOneWidget,
      );

      final afterReport = await settleRepo.getDebtsSummary(scope: 'PERSONAL');
      expect(afterReport.data.myToPayVnd, 180000);
      expect(find.textContaining('Rút lại'), findsNothing);
      expect(find.textContaining('Hủy báo'), findsNothing);
    },
  );

  for (final timing in ['before check', 'during check', 'unchanged']) {
    testWidgets('timed-out receipt confirmation, session: $timing', (t) async {
      final repo = _UncertainConfirmRepo(
        currentUserId: BillFixtures.chi,
        groupOwnerId: BillFixtures.chi,
      );
      final batch = await repo.issueSettlement(
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          idempotencyKey: 'review_batch');
      final transfer =
          batch.transfers.firstWhere((tr) => tr.fromUserId == BillFixtures.binh);
      repo.currentUserId = BillFixtures.binh;
      await repo.reportPaid(transfer.id,
          expectedVersion: 1, idempotencyKey: 'review_paid');
      repo.currentUserId = BillFixtures.an;
      final container = await _pumpSettlementApp(t,
          billRepo: MockBillRepository(),
          groupRepo: MockGroupRepository(),
          settlementRepo: repo,
          paymentRepo: repo,
          location: '/transfers/${transfer.id}');
      repo.timeoutNextConfirm = true;
      repo.commitBeforeTimeout = false;
      await _tap(t, find.byKey(const Key('confirm-received-button')));
      expect(repo.confirmKeys, hasLength(1));
      void invalidate() {
        container.read(tokenStoreProvider).invalidateSessionEpoch();
      }
      if (timing == 'before check') invalidate();
      if (timing == 'during check') repo.onDetailRead = invalidate;
      await _tap(t, find.byKey(const Key('transfer-check-status')));
      repo.onDetailRead = null;
      final replay = timing == 'unchanged';
      expect(repo.confirmKeys, hasLength(replay ? 2 : 1));
      expect(repo.confirmKeys.toSet(), hasLength(1));
      expect((await repo.getTransferDetail(transfer.id)).data.status,
          replay ? 'CONFIRMED' : 'PENDING_CONFIRMATION');
    });
  }

  testWidgets(
    'TC-26 (UI-33..UI-35) & UI-61: Payee An disputes transfer, reconciles timeout without duplicate key, and confirms 1/2 -> 2/2 COMPLETED',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();
      final settleRepo = _UncertainConfirmRepo(
        currentUserId: BillFixtures.chi,
        groupOwnerId: BillFixtures.chi,
      );
      final batch = await settleRepo.issueSettlement(
        scope: 'GROUP',
        groupId: BillFixtures.groupId,
        idempotencyKey: 'idem_issue_tc26',
      );
      final binhTransfer =
          batch.transfers.firstWhere((tr) => tr.fromUserId == BillFixtures.binh);
      final chiTransfer =
          batch.transfers.firstWhere((tr) => tr.fromUserId == BillFixtures.chi);

      // Both payers report paid
      settleRepo.currentUserId = BillFixtures.binh;
      await settleRepo.reportPaid(
        binhTransfer.id,
        expectedVersion: 1,
        idempotencyKey: 'idem_rep_binh',
      );
      settleRepo.currentUserId = BillFixtures.chi;
      await settleRepo.reportPaid(
        chiTransfer.id,
        expectedVersion: 1,
        idempotencyKey: 'idem_rep_chi',
      );

      // Payee An opens Chi's transfer -> disputes ("Chưa thấy tiền") -> Chi re-reports
      settleRepo.currentUserId = BillFixtures.an;
      final container = await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/transfers/${chiTransfer.id}',
        userId: BillFixtures.an,
        displayName: 'An',
      );

      await _tap(t, find.byKey(const Key('dispute-transfer-button')));
      await t.enterText(
        find.byKey(const Key('dispute-reason-field')),
        'Chưa thấy biến động số dư',
      );
      await _tap(t, find.byKey(const Key('submit-dispute-transfer')));
      expect(
        (await settleRepo.getTransferDetail(chiTransfer.id)).data.status,
        'DISPUTED',
      );

      settleRepo.currentUserId = BillFixtures.chi;
      await settleRepo.reportPaid(
        chiTransfer.id,
        expectedVersion: 3,
        idempotencyKey: 'idem_rep_chi_2',
      );
      settleRepo.currentUserId = BillFixtures.an;

      // Payee An confirms Bình's transfer -> triggers NetworkUncertainException (UI-61) after server commit
      settleRepo.timeoutNextConfirm = true;
      settleRepo.commitBeforeTimeout = true;
      container.read(billRouterProvider).go('/transfers/${binhTransfer.id}');
      await t.pumpAndSettle();

      await _tap(t, find.byKey(const Key('confirm-received-button')));
      expect(find.text('Chưa rõ kết quả giao dịch'), findsOneWidget);
      expect(settleRepo.confirmKeys, hasLength(1));

      // Reconcile via GET without sending a second mutation key!
      await _tap(t, find.byKey(const Key('transfer-check-status')));
      expect(settleRepo.confirmKeys, hasLength(1));

      // Immediate partial deduction: An's receivable dropped 270.000 -> 90.000, batch progress 1/2
      expect(
        (await settleRepo.getDebtsSummary(scope: 'PERSONAL'))
            .data
            .myToReceiveVnd,
        90000,
      );
      expect(
        (await settleRepo.getBatch(batch.id)).data.confirmedTransferCount,
        1,
      );

      // Confirm second transfer (Chi 90.000đ) -> batch COMPLETED (2/2) and receivable == 0
      container.read(billRouterProvider).go('/transfers/${chiTransfer.id}');
      await t.pumpAndSettle();
      container.invalidate(transferDetailProvider(chiTransfer.id));
      await t.pumpAndSettle();

      await _tap(t, find.byKey(const Key('confirm-received-button')));
      final finalBatch = (await settleRepo.getBatch(batch.id)).data;
      expect(finalBatch.status, 'COMPLETED');
      expect(finalBatch.confirmedTransferCount, 2);
      expect(
        (await settleRepo.getDebtsSummary(scope: 'PERSONAL'))
            .data
            .myToReceiveVnd,
        0,
      );
    },
  );

  testWidgets(
    'ProfileScreen (UI-64 & UI-76): renders 4-month spending chart, Cần trả/Cần nhận, payment status tiles, settings sheet, and top-level logout key',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.an,
      );

      await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/profile',
        userId: BillFixtures.an,
        displayName: 'An',
      );

      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      expect(find.byKey(const Key('profile-logout')), findsOneWidget);
      expect(find.byKey(const Key('profile-monthly-spend-card')), findsOneWidget);
      expect(find.text('CHI TIÊU CỦA BẠN'), findsOneWidget);
      expect(find.byKey(const Key('profile-to-pay-card')), findsOneWidget);
      expect(find.byKey(const Key('profile-to-receive-card')), findsOneWidget);
      expect(find.text('270.000 đ'), findsOneWidget);
      expect(
        find.byKey(const Key('profile-payment-count-UNPAID')),
        findsOneWidget,
      );

      // Settings gear opens modal sheet with payment-profile shortcut
      await _tap(t, find.byKey(const Key('profile-settings-action')));
      expect(find.byKey(const Key('settings-payment-profile')), findsOneWidget);
      await _tap(t, find.byKey(const Key('settings-payment-profile')));
      expect(find.text('Thông tin nhận tiền'), findsOneWidget);
    },
  );

  testWidgets(
    'UX P0-1/P0-2/P1-1: Back-stack preserved on issue, Step 1 back -> Step 0, MEMBER 1-tap switch to PAIR, and _reconcileIssue replays idempotencyKey without hijacking historical batches or hanging on SocketException',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.an,
        currentDisplayName: 'An',
      );
      final settleRepo = _UncertainIssueRepo(
        currentUserId: BillFixtures.an,
        groupOwnerId: BillFixtures.chi,
      );

      // Seed an unrelated historical batch so listBatches() is NOT empty!
      settleRepo.addOpenObligation(
        id: 'old_ob_pair',
        billId: BillFixtures.coffee.id,
        debtorId: BillFixtures.chi,
        creditorId: BillFixtures.binh,
        amountVnd: 40000,
      );
      settleRepo.currentUserId = BillFixtures.binh;
      final oldHistoricalBatch = await settleRepo.issueSettlement(
        scope: 'PAIR',
        counterpartyId: BillFixtures.chi,
        obligationIds: const ['old_ob_pair'],
        idempotencyKey: 'idem_old_hist_batch',
      );
      settleRepo.issueKeys.clear();
      settleRepo.currentUserId = BillFixtures.an;

      final container = await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/bills',
        userId: BillFixtures.an,
        displayName: 'An',
      );

      // Navigate /bills -> /profile -> /debts -> /settlements/new (GROUP)
      await _tap(t, find.byKey(const Key('nav-profile')));
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      await _tap(t, find.byKey(const Key('profile-to-receive-card')));
      expect(find.text('Công nợ'), findsOneWidget);
      final groupEntryFinder =
          find.byKey(Key('group-settlement-entry-${BillFixtures.groupId}'));
      await t.scrollUntilVisible(groupEntryFinder, 200);
      await _tap(t, groupEntryFinder);
      expect(find.text('Chọn hóa đơn'), findsOneWidget);
      expect(find.byKey(const Key('step0-non-owner-group-hint')), findsOneWidget);

      // Advance to Step 1 -> verify system/AppBar back returns to Step 0 instead of popping route
      await _tap(t, find.byKey(const Key('preview-settlement-cta')));
      expect(find.text('Cách thanh toán'), findsOneWidget);
      expect(find.byKey(const Key('cannot-issue-group-banner')), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Chọn hóa đơn'), findsOneWidget);

      // Preview again -> use 1-tap 'Chuyển sang Theo cặp trực tiếp' inside cannot-issue-group-banner
      await _tap(t, find.byKey(const Key('preview-settlement-cta')));
      await _tap(
        t,
        find.byKey(const Key('switch-to-pair-settlement-button')),
      );
      expect(find.text('Chọn hóa đơn'), findsOneWidget);

      // Preview PAIR settlement as An -> issue hits NetworkUncertainException
      await _tap(t, find.byKey(const Key('preview-settlement-cta')));
      expect(find.text('Cách thanh toán'), findsOneWidget);
      settleRepo.timeoutNextIssue = true;
      settleRepo.commitBeforeTimeout = false;
      await _tap(t, find.byKey(const Key('issue-settlement-cta')));

      expect(find.text('Chưa rõ kết quả tạo đợt'), findsOneWidget);
      expect(find.byKey(const Key('settlement-uncertain-exit')), findsOneWidget);
      expect(settleRepo.issueKeys, hasLength(1));
      final firstKey = settleRepo.issueKeys.single;

      // Offline SocketException during reconcile resets _busy and preserves idempotencyKey
      settleRepo.throwSocketOnNextIssue = true;
      await _tap(t, find.byKey(const Key('settlement-issue-check-status')));
      expect(find.text('Chưa rõ kết quả tạo đợt'), findsOneWidget);
      final retryBtn = t.widget<FilledButton>(
        find.byKey(const Key('settlement-issue-check-status')),
      );
      expect(retryBtn.onPressed, isNotNull);

      // Reconcile succeeds with exact same idempotencyKey and does NOT hijack oldHistoricalBatch!
      await _tap(t, find.byKey(const Key('settlement-issue-check-status')));
      expect(settleRepo.issueKeys.last, firstKey);
      expect(find.byKey(const Key('batch-progress-text')), findsOneWidget);
      final currentRoute = container
          .read(billRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .toString();
      expect(currentRoute, isNot('/settlements/${oldHistoricalBatch.id}'));

      // 'Về tổng hợp công nợ' lands on the /debts root tab, then bottom nav returns cleanly to /profile.
      await _tap(t, find.byKey(const Key('batch-go-debts')));
      expect(find.text('Công nợ'), findsOneWidget);
      expect(find.byKey(const Key('debts-go-bills-action')), findsOneWidget);
      expect(find.byKey(const Key('debts-go-profile-action')), findsOneWidget);
      await _tap(t, find.byKey(const Key('nav-profile')));
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    },
  );

  testWidgets(
    'UX P0-4 & P1-3: PaymentProfileScreen preserves dirty fields across QR upload/delete & strips STK spaces; TransferDetailScreen copies space-stripped STK, exact amount, and memo',
    (t) async {
      final copiedValues = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final map = call.arguments as Map<dynamic, dynamic>;
          copiedValues.add(map['text'] as String);
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.binh,
        groupOwnerId: BillFixtures.chi,
      );

      await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/payment-profile',
        userId: BillFixtures.binh,
        displayName: 'Bình',
        qrPicker: const _FakeQrPicker('binh_qr.png'),
      );

      // Type bank details WITHOUT saving first, then upload QR -> dirty fields stay intact!
      await t.enterText(
        find.byKey(const Key('payment-bank-name')),
        'Techcombank',
      );
      await t.enterText(
        find.byKey(const Key('payment-account-holder')),
        'TRAN VAN BINH',
      );
      await t.enterText(
        find.byKey(const Key('payment-account-number')),
        '1903 8888 9999',
      );
      await _tap(t, find.byKey(const Key('upload-qr-button')));

      expect(
        t
            .widget<TextField>(find.byKey(const Key('payment-bank-name')))
            .controller!
            .text,
        'Techcombank',
      );
      expect(
        t
            .widget<TextField>(find.byKey(const Key('payment-account-holder')))
            .controller!
            .text,
        'TRAN VAN BINH',
      );
      expect(
        t
            .widget<TextField>(find.byKey(const Key('payment-account-number')))
            .controller!
            .text,
        '1903 8888 9999',
      );

      // Save -> spaces stripped from STK, QR preserved with exact message
      await _tap(t, find.byKey(const Key('save-payment-profile')));
      expect(
        find.text('Đã lưu thông tin ngân hàng (giữ nguyên mã QR hiện có).'),
        findsOneWidget,
      );
      final savedBinh = await settleRepo.getMyPaymentProfile();
      expect(savedBinh.data.accountNumber, '190388889999');
      expect(savedBinh.data.hasQr, isTrue);

      // Create odd-amount transfer An -> Bình (33.334 đ) and verify 1-tap copy chips
      settleRepo.addOpenObligation(
        id: 'ob_odd_33334',
        billId: BillFixtures.coffee.id,
        debtorId: BillFixtures.an,
        creditorId: BillFixtures.binh,
        amountVnd: 33334,
      );
      settleRepo.currentUserId = BillFixtures.an;
      final oddBatch = await settleRepo.issueSettlement(
        scope: 'PAIR',
        counterpartyId: BillFixtures.binh,
        obligationIds: const ['ob_odd_33334'],
        idempotencyKey: 'idem_odd_33334',
      );
      final oddTransfer = oddBatch.transfers.single;

      // Mount fresh ProviderScope on /transfers/:id as An
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await _pumpSettlementApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        settlementRepo: settleRepo,
        paymentRepo: settleRepo,
        location: '/transfers/${oddTransfer.id}',
        userId: BillFixtures.an,
        displayName: 'An',
        qrPicker: const _FakeQrPicker('binh_qr.png'),
      );

      expect(
        find.byKey(const Key('transfer-inline-batch-link')),
        findsOneWidget,
      );
      await _tap(t, find.byKey(const Key('copy-account-number')));
      await _tap(t, find.byKey(const Key('copy-transfer-amount')));
      await _tap(t, find.byKey(const Key('copy-transfer-memo')));

      expect(copiedValues, contains('190388889999'));
      expect(copiedValues, contains('33334'));
      expect(
        copiedValues.any((v) => v.contains('ExMa An chuyen Bình')),
        isTrue,
      );
    },
  );

  testWidgets(
    'UX P0-3, P0-5 & P1-4: PERSONAL scope isolation, ProfileScreen filter isolation & enum status counts, creditor QR nudge, and 360x800 (1.2x) zero-overflow with P0 profile-logout at bottom',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();
      final settleRepo = MockSettlementRepository(
        currentUserId: BillFixtures.binh,
        groupOwnerId: BillFixtures.chi,
      );

      // P0-5: PERSONAL scope for Bình excludes Chi -> An obligation
      final binhPersonal =
          await settleRepo.getDebtsSummary(scope: 'PERSONAL');
      expect(binhPersonal.data.myToPayVnd, 180000);
      expect(binhPersonal.data.openSources, hasLength(1));
      expect(binhPersonal.data.openSources.single.debtorId, BillFixtures.binh);

      // Unrelated user Mai sees 0đ and 0 open sources in PERSONAL scope
      settleRepo.currentUserId = '01930000-0000-7000-8000-000000000004';
      final maiPersonal =
          await settleRepo.getDebtsSummary(scope: 'PERSONAL');
      expect(maiPersonal.data.myToPayVnd, 0);
      expect(maiPersonal.data.myToReceiveVnd, 0);
      expect(maiPersonal.data.openSources, isEmpty);

      // P1-3: Creditor Chi (without bank/QR) gets payment-profile setup nudge on DebtsScreen
      settleRepo.addOpenObligation(
        id: 'ob_an_owes_chi_200k',
        billId: BillFixtures.coffee.id,
        debtorId: BillFixtures.an,
        creditorId: BillFixtures.chi,
        amountVnd: 200000,
      );
      settleRepo.currentUserId = BillFixtures.chi;

      // Test on small phone 360x800 at 1.2x text scale!
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      final router = createBillRouter(initialLocation: '/debts');
      addTearDown(router.dispose);
      final searchStatsRepo =
          MockSearchStatsRepository(billRepo, ownerId: BillFixtures.chi);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            settlementRepositoryProvider.overrideWithValue(settleRepo),
            paymentProfileRepositoryProvider.overrideWithValue(settleRepo),
            searchRepositoryProvider.overrideWithValue(searchStatsRepo),
            statsRepositoryProvider.overrideWithValue(searchStatsRepo),
            billRouterProvider.overrideWithValue(router),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: BillFixtures.chi,
                displayName: 'Chi',
                email: 'chi@example.com',
              ),
            ),
            billParticipantsProvider.overrideWithValue(_participants),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(
        find.byKey(const Key('debts-payment-profile-nudge')),
        findsOneWidget,
      );
      await t.scrollUntilVisible(find.text('Chi (Bạn)'), 150);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Chi (Bạn)'), findsOneWidget);

      // Navigate to /profile on 360x800 @ 1.2x -> verify payment-profile >= 48dp, bottom logout >= 48dp, and filter isolation!
      await _tap(t, find.byKey(const Key('debts-go-profile-action')));
      expect(t.takeException(), isNull);
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      expect(
        t.getSize(find.byKey(const Key('profile-open-payment-info'))).height,
        greaterThanOrEqualTo(48),
      );
      await t.scrollUntilVisible(
        find.byKey(const Key('profile-logout')),
        150,
      );
      await t.pumpAndSettle();
      expect(
        t.getSize(find.byKey(const Key('profile-logout'))).height,
        greaterThanOrEqualTo(48),
      );

      await t.scrollUntilVisible(
        find.byKey(const Key('profile-payment-count-PAID')),
        -150,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      // Verify enum status counts: coffee is NOT_APPLICABLE (paidCount = 1), h01 is UNPAID (unpaidCount = 1)
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-payment-count-PAID')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-payment-count-UNPAID')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      // Tap PAID tile -> mutates billFilterProvider and switches to /bills tab -> return to /profile -> UNPAID count stays 1!
      await _tap(t, find.byKey(const Key('profile-payment-count-PAID')));
      expect(t.takeException(), isNull);
      await _tap(t, find.byKey(const Key('nav-profile')));
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const Key('profile-payment-count-UNPAID')),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-payment-count-UNPAID')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    },
  );
}
