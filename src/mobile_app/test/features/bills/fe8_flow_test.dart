import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';

const _participants = [
  BillParticipant(BillFixtures.an, 'An'),
  BillParticipant(BillFixtures.binh, 'Bình'),
  BillParticipant(BillFixtures.chi, 'Chi'),
];

Future<ProviderContainer> _startApp(
  WidgetTester t, {
  required BillRepository repo,
  String location = '/bills',
  bool guest = false,
  String? userId,
}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  final effectiveUserId = userId ?? (guest ? 'guest_0001' : BillFixtures.an);
  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);

  await t.pumpWidget(
    ProviderScope(
      overrides: [
        billRepositoryProvider.overrideWithValue(repo),
        billRouterProvider.overrideWithValue(router),
        billSessionProvider.overrideWithValue(
          SessionState(
            mode: guest ? AppMode.guestOffline : AppMode.authenticated,
            userId: effectiveUserId,
            displayName: 'An',
          ),
        ),
        billParticipantsProvider.overrideWithValue(
          guest ? const [BillParticipant('guest_0001', 'An')] : _participants,
        ),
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

class _CancelStubRepo extends MockBillRepository {
  final CancelPreviewDto? customPreview;
  final ApiError? previewError;
  final ApiError? cancelError;
  final bool timeoutOnCancel;
  final bool commitBeforeTimeout;
  final bool timeoutOnTrash;
  final bool timeoutOnRestore;
  final List<String> cancelKeys = [];
  final List<String> cancelReasons = [];
  final List<String> trashKeys = [];
  final List<String> restoreKeys = [];

  _CancelStubRepo({
    this.customPreview,
    this.previewError,
    this.cancelError,
    this.timeoutOnCancel = false,
    this.commitBeforeTimeout = false,
    this.timeoutOnTrash = false,
    this.timeoutOnRestore = false,
    super.fixtures,
  });

  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) async {
    if (previewError != null) throw previewError!;
    if (customPreview != null) return customPreview!;
    return super.getCancelPreview(billId);
  }

  @override
  Future<BillDetailDto> cancelBill(
    String billId, {
    required int expectedVersion,
    required String reason,
    required String idempotencyKey,
  }) async {
    cancelKeys.add(idempotencyKey);
    cancelReasons.add(reason);
    if (cancelError != null) throw cancelError!;
    if (timeoutOnCancel && cancelKeys.length == 1) {
      if (commitBeforeTimeout) {
        await super.cancelBill(
          billId,
          expectedVersion: expectedVersion,
          reason: reason,
          idempotencyKey: idempotencyKey,
        );
      }
      throw NetworkUncertainException(
        idempotencyKey: idempotencyKey,
        endpoint: '/bills/$billId/cancel',
        message: 'timeout',
      );
    }
    return super.cancelBill(
      billId,
      expectedVersion: expectedVersion,
      reason: reason,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<BillDetailDto> trashDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    trashKeys.add(idempotencyKey);
    if (timeoutOnTrash && trashKeys.length == 1) {
      throw NetworkUncertainException(
        idempotencyKey: idempotencyKey,
        endpoint: '/bills/$billId/trash',
        message: 'timeout',
      );
    }
    return super.trashDraft(
      billId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<BillDetailDto> restoreDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    restoreKeys.add(idempotencyKey);
    if (timeoutOnRestore && restoreKeys.length == 1) {
      if (commitBeforeTimeout) {
        await super.restoreDraft(
          billId,
          expectedVersion: expectedVersion,
          idempotencyKey: idempotencyKey,
        );
      }
      throw NetworkUncertainException(
        idempotencyKey: idempotencyKey,
        endpoint: '/bills/$billId/restore',
        message: 'timeout',
      );
    }
    return super.restoreDraft(
      billId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }
}

// Mutable server double: simulate a second device and a request still in flight.
class _RecoveryRepo extends MockBillRepository {
  final String action;
  final bool timeoutFirst, bumpOnTimeout, raceOnRetry, conflictFirst;
  final Completer<void>? firstGate;
  late Map<String, dynamic> current;
  final versions = <int>[], previewVersions = <int>[];
  final keys = <String>[];
  _RecoveryRepo(this.action,
      {this.timeoutFirst = false,
      this.bumpOnTimeout = false,
      this.raceOnRetry = false,
      this.conflictFirst = false,
      this.firstGate}) {
    current = action == 'cancel'
        ? BillFixtures.h01.toJson()
        : BillFixtures.h05.toJson();
    if (action == 'restore') {
      current['status'] = 'TRASHED';
      current['version'] = 2;
    }
  }
  String get id => current['id'] as String;
  int get version => current['version'] as int;
  @override
  Future<DataEnvelope<BillDetail>> getBillDetail(String billId) async =>
      DataEnvelope(data: BillDetail.fromJson(Map.of(current)));
  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(
          BillFilterQuery query) async =>
      DataEnvelope(
          data: (current['status'] == 'TRASHED') == (query.view == 'TRASH')
              ? [BillDetail.fromJson(Map.of(current))]
              : []);
  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) async {
    previewVersions.add(version);
    return CancelPreviewDto(
        billId: id,
        version: version,
        canCancel: true,
        ownerStatsReductionVnd: 90000,
        voidedObligations: []);
  }

  Future<BillDetail> mutate(int expectedVersion, String key) async {
    versions.add(expectedVersion);
    keys.add(key);
    if (keys.length == 1) {
      if (firstGate != null) await firstGate!.future;
      if (timeoutFirst) {
        if (bumpOnTimeout) current['version'] = version + 1;
        throw NetworkUncertainException(
            idempotencyKey: key,
            endpoint: '/bills/$id/$action',
            message: 'timeout');
      }
      if (conflictFirst) {
        current['version'] = version + 1;
        throw conflict;
      }
    }
    if (raceOnRetry && keys.length == 2) {
      current['version'] = version + 1;
      throw conflict;
    }
    if (expectedVersion != version) throw conflict;
    current['version'] = version + 1;
    current['status'] =
        {'cancel': 'CANCELLED', 'trash': 'TRASHED', 'restore': 'DRAFT'}[action];
    if (action == 'cancel') {
      current['cancel_reason'] = 'Hủy do trùng';
      current['cancelled_by'] = BillFixtures.an;
      current['cancelled_at'] = '2026-11-27T00:00:00Z';
    }
    return BillDetail.fromJson(Map.of(current));
  }

  static const conflict = ApiError(
      statusCode: 409, code: 'VERSION_CONFLICT', message: 'Version changed');
  @override
  Future<BillDetail> cancelBill(String id,
          {required int expectedVersion,
          required String reason,
          required String idempotencyKey}) =>
      mutate(expectedVersion, idempotencyKey);
  @override
  Future<BillDetail> trashDraft(String id,
          {required int expectedVersion, required String idempotencyKey}) =>
      mutate(expectedVersion, idempotencyKey);
  @override
  Future<BillDetail> restoreDraft(String id,
          {required int expectedVersion, required String idempotencyKey}) =>
      mutate(expectedVersion, idempotencyKey);
}

Future<void> _startMutation(WidgetTester t, String screen) async {
  if (screen == 'trash-list') {
    await _tap(t, find.byKey(Key('restore-bill-${BillFixtures.h05.id}')));
  } else if (screen == 'detail-trash') {
    await _tap(t, find.byKey(const Key('bill-detail-more-menu')));
    await _tap(t, find.byKey(const Key('trash-draft-button')));
    await _tap(t, find.byKey(const Key('confirm-trash-draft')));
  } else {
    await _tap(t, find.byKey(const Key('restore-draft-button')));
  }
}

Finder _statusButton(String screen) => find.byKey(
    Key(screen == 'trash-list' ? 'trash-check-status' : 'detail-check-status'));

void main() {
  testWidgets(
    'UC-20: trash draft H05, hide from vault, restore keeping ID and items',
    (t) async {
      final repo = MockBillRepository();
      await _startApp(
        t,
        repo: repo,
        location: '/bills/${BillFixtures.h05.id}',
      );

      expect(find.text('Nháp đi chợ'), findsOneWidget);
      await _tap(t, find.byKey(const Key('bill-detail-more-menu')));
      await _tap(t, find.byKey(const Key('trash-draft-button')));
      await _tap(t, find.byKey(const Key('confirm-trash-draft')));

      // Moved to /bills/trash and shows H05
      expect(find.text('Thùng rác'), findsOneWidget);
      expect(find.text('Nháp đi chợ'), findsOneWidget);

      // Vault no longer lists H05
      final trashedVault =
          await repo.listBills(const BillFilter(view: 'VAULT'));
      expect(
        trashedVault.data.any((b) => b.id == BillFixtures.h05.id),
        isFalse,
      );

      // Restore keeps ID, items and returns to BillDetailScreen in DRAFT
      await _tap(
        t,
        find.byKey(Key('restore-bill-${BillFixtures.h05.id}')),
      );
      expect(find.text('Chi tiết hóa đơn'), findsOneWidget);
      expect(find.text('Bản nháp'), findsOneWidget);
      expect(find.text('Đi chợ'), findsOneWidget);

      final restored = await repo.getBillDetail(BillFixtures.h05.id);
      expect(restored.data.id, BillFixtures.h05.id);
      expect(restored.data.status, BillStatus.draft);
      expect(restored.data.items.length, 1);
    },
  );

  testWidgets('UC-20 Guest offline: trash and restore local draft', (t) async {
    final guestDraft = BillDetail.fromJson({
      ...BillFixtures.h05.toJson(),
      'id': 'guest_bill_01',
      'owner_id': 'guest_0001',
      'payer_id': 'guest_0001',
      'items': [
        {
          ...BillFixtures.h05.items.first.toJson(),
          'allocations': [
            {
              'beneficiary_id': 'guest_0001',
              'display_name': 'An',
              'share_amount_vnd': 500000,
            }
          ],
        }
      ],
      'participant_summaries': [
        {
          'user_id': 'guest_0001',
          'display_name': 'An',
          'consumed_vnd': 500000,
          'paid_advance_vnd': 500000,
          'net_obligation_vnd': 0,
        }
      ],
    });
    final repo = MockBillRepository(
      ownerId: 'guest_0001',
      fixtures: [guestDraft],
    );
    await _startApp(
      t,
      repo: repo,
      location: '/bills/guest_bill_01',
      guest: true,
    );

    // Guest should NOT see account-only cancel on drafts anyway, can trash & restore
    await _tap(t, find.byKey(const Key('bill-detail-more-menu')));
    await _tap(t, find.byKey(const Key('trash-draft-button')));
    await _tap(t, find.byKey(const Key('confirm-trash-draft')));
    expect(find.text('Thùng rác'), findsOneWidget);
    expect(find.text('Nháp đi chợ'), findsOneWidget);

    await _tap(t, find.byKey(const Key('restore-bill-guest_bill_01')));
    expect(find.text('Bản nháp'), findsOneWidget);
  });

  testWidgets(
    'UC-21: cancel H01 requires reason, shows preview, voids obligations and preserves original total',
    (t) async {
      final repo = MockBillRepository();
      await _startApp(
        t,
        repo: repo,
        location: '/bills/${BillFixtures.h01.id}',
      );

      await _tap(t, find.byKey(const Key('bill-detail-more-menu')));
      await _tap(t, find.byKey(const Key('cancel-bill-button')));
      expect(find.text('Tác động khi hủy hóa đơn'), findsOneWidget);
      expect(find.text('90.000 đ'), findsOneWidget);
      expect(find.text('180.000 đ → 0 đ'), findsOneWidget);
      expect(find.text('90.000 đ → 0 đ'), findsOneWidget);

      // Empty reason rejected
      await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
      expect(find.text('Vui lòng nhập lý do hủy hóa đơn.'), findsOneWidget);

      // Valid reason cancels and shows audit trail on detail screen
      await t.enterText(
        find.byKey(const Key('cancel-reason-field')),
        'Hóa đơn nhập trùng',
      );
      await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
      await t.drag(find.byType(ListView), const Offset(0, 400));
      await t.pumpAndSettle();

      expect(find.text('Đã hủy'), findsOneWidget);
      expect(find.text('360.000 đ'), findsOneWidget);
      expect(find.text('Lý do: Hóa đơn nhập trùng'), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Bình trả An (Đã hủy)'),
        200,
        scrollable: find.byType(Scrollable),
      );
      await t.pumpAndSettle();
      expect(find.text('Bình trả An (Đã hủy)'), findsOneWidget);
      expect(find.text('Chi trả An (Đã hủy)'), findsOneWidget);
    },
  );

  testWidgets(
    'UC-21 blocked 2a (BILL_LOCKED_IN_SETTLEMENT) & 2b (BILL_HAS_PENDING_TRANSFER) & 2c (BILL_HAS_CONFIRMED_RECEIPT, no MR-01)',
    (t) async {
      // 2a via CancelPreviewDto(canCancel: false)
      final repo2a = _CancelStubRepo(
        customPreview: CancelPreviewDto(
          billId: BillFixtures.h01.id,
          version: 2,
          canCancel: false,
          blockCode: 'BILL_LOCKED_IN_SETTLEMENT',
          blockingBatchId: 'batch_001',
          ownerStatsReductionVnd: 0,
          voidedObligations: const [],
        ),
      );
      await _startApp(
        t,
        repo: repo2a,
        location: '/bills/${BillFixtures.h01.id}/cancel',
      );
      expect(find.text('Hóa đơn đã thuộc đợt tất toán'), findsOneWidget);
      expect(find.byKey(const Key('open-blocking-batch')), findsOneWidget);
      expect(find.byKey(const Key('confirm-cancel-bill')), findsNothing);

      // 2b via race-condition 409 on cancelBill
      final repo2b = _CancelStubRepo(
        cancelError: const ApiError(
          statusCode: 409,
          code: 'BILL_HAS_PENDING_TRANSFER',
          message: 'Pending transfer',
          details: {'blocking_transfer_id': 'tr_001'},
        ),
      );
      await _startApp(
        t,
        repo: repo2b,
        location: '/bills/${BillFixtures.h01.id}/cancel',
      );
      await t.enterText(
        find.byKey(const Key('cancel-reason-field')),
        'Nhập nhầm',
      );
      await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
      expect(find.text('Đang có khoản chuyển chờ đối chiếu'), findsOneWidget);
      expect(find.byKey(const Key('open-blocking-transfer')), findsOneWidget);

      // 2c via ApiError (no MR-01 refund preview/action)
      final repo2c = _CancelStubRepo(
        previewError: const ApiError(
          statusCode: 409,
          code: 'BILL_HAS_CONFIRMED_RECEIPT',
          message: 'Already received',
        ),
      );
      await _startApp(
        t,
        repo: repo2c,
        location: '/bills/${BillFixtures.h01.id}/cancel',
      );
      expect(find.text('Đã có khoản thực nhận tiền'), findsOneWidget);
      expect(find.textContaining('MR-01'), findsOneWidget);
      expect(find.textContaining('Hoàn tiền'), findsNothing);
      expect(find.byKey(const Key('confirm-cancel-bill')), findsNothing);
    },
  );

  testWidgets(
    'FR-043: timeout on cancelBill and restoreDraft retains Idempotency-Key across reconciliation',
    (t) async {
      // Cancel timeout before commit -> retries with same key & reason
      final cancelRepo = _CancelStubRepo(
        timeoutOnCancel: true,
        commitBeforeTimeout: false,
      );
      await _startApp(
        t,
        repo: cancelRepo,
        location: '/bills/${BillFixtures.h01.id}/cancel',
      );
      await t.enterText(
        find.byKey(const Key('cancel-reason-field')),
        'Hủy do trùng',
      );
      await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
      expect(find.text('Chưa rõ kết quả hủy'), findsOneWidget);

      await _tap(t, find.byKey(const Key('cancel-check-status')));
      expect(cancelRepo.cancelKeys.length, 2);
      expect(cancelRepo.cancelKeys[0], cancelRepo.cancelKeys[1]);
      expect(cancelRepo.cancelReasons, ['Hủy do trùng', 'Hủy do trùng']);
      expect(find.text('Đã hủy'), findsOneWidget);

      // Restore timeout after commit -> reconciles without re-submitting mutation
      final trashedH05 = BillDetail.fromJson({
        ...BillFixtures.h05.toJson(),
        'status': 'TRASHED',
        'version': 2,
      });
      final restoreRepo = _CancelStubRepo(
        timeoutOnRestore: true,
        commitBeforeTimeout: true,
        fixtures: [trashedH05],
      );
      await _startApp(t, repo: restoreRepo, location: '/bills/trash');
      await _tap(
        t,
        find.byKey(Key('restore-bill-${BillFixtures.h05.id}')),
      );
      expect(find.text('Chưa rõ kết quả khôi phục'), findsOneWidget);

      await _tap(t, find.byKey(const Key('trash-check-status')));
      expect(restoreRepo.restoreKeys.length, 1);
      expect(find.text('Bản nháp'), findsOneWidget);

      // Trash timeout before commit -> retries with same key
      final trashRepo = _CancelStubRepo(timeoutOnTrash: true);
      await _startApp(
        t,
        repo: trashRepo,
        location: '/bills/${BillFixtures.h05.id}',
      );
      await _tap(t, find.byKey(const Key('bill-detail-more-menu')));
      await _tap(t, find.byKey(const Key('trash-draft-button')));
      await _tap(t, find.byKey(const Key('confirm-trash-draft')));
      expect(find.text('Chưa rõ kết quả thao tác'), findsOneWidget);

      await _tap(t, find.byKey(const Key('detail-check-status')));
      expect(trashRepo.trashKeys.length, 2);
      expect(trashRepo.trashKeys[0], trashRepo.trashKeys[1]);
      expect(find.text('Thùng rác'), findsOneWidget);
    },
  );

  testWidgets('Trash empty state & error retry work cleanly', (t) async {
    final repo = MockBillRepository(state: MockBillState.error);
    await _startApp(t, repo: repo, location: '/bills/trash');
    expect(find.text('Không tải được danh sách thùng rác'), findsOneWidget);

    repo.state = MockBillState.empty;
    await _tap(t, find.text('Thử lại'));
    expect(
      find.text(
        'Thùng rác trống. Các bản nháp đã bỏ sẽ hiển thị tại đây.',
      ),
      findsOneWidget,
    );
  });
  for (final preflight in [true, false]) {
    testWidgets(
        'cancel timeout recovers version conflict (${preflight ? 'GET version changed' : '409 on replay'}) and permits version 3',
        (t) async {
      final repo = _RecoveryRepo('cancel',
          timeoutFirst: true,
          bumpOnTimeout: preflight,
          raceOnRetry: !preflight);
      await _startApp(t, repo: repo, location: '/bills/${repo.id}/cancel');
      await t.enterText(
          find.byKey(const Key('cancel-reason-field')), 'Hủy do trùng');
      await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
      expect(find.text('Chưa rõ kết quả hủy'), findsOneWidget);
      await _tap(t, find.byKey(const Key('cancel-check-status')));
      expect(find.text('Chưa rõ kết quả hủy'), findsNothing);
      expect(find.textContaining('đã được cập nhật'), findsOneWidget);
      expect(repo.previewVersions, [2, 3]);
      await t.enterText(
          find.byKey(const Key('cancel-reason-field')), 'Hủy do trùng');
      await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
      expect(find.text('Đã hủy'), findsOneWidget);
      expect(repo.versions, preflight ? [2, 3] : [2, 2, 3]);
      expect(repo.keys.last, isNot(repo.keys.first));
      if (!preflight) expect(repo.keys[0], repo.keys[1]);
    });
  }
  testWidgets(
      'ordinary cancel VERSION_CONFLICT reloads preview before next submit',
      (t) async {
    final repo = _RecoveryRepo('cancel', conflictFirst: true);
    await _startApp(t, repo: repo, location: '/bills/${repo.id}/cancel');
    await t.enterText(
        find.byKey(const Key('cancel-reason-field')), 'Hủy do trùng');
    await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
    expect(repo.previewVersions, [2, 3]);
    expect(find.textContaining('đã được cập nhật'), findsOneWidget);
    await t.enterText(
        find.byKey(const Key('cancel-reason-field')), 'Hủy do trùng');
    await _tap(t, find.byKey(const Key('confirm-cancel-bill')));
    expect(repo.versions, [2, 3]);
    expect(find.text('Đã hủy'), findsOneWidget);
  });
  for (final screen in ['trash-list', 'detail-trash', 'detail-restore']) {
    final action = screen == 'detail-trash' ? 'trash' : 'restore';
    for (final preflight in [true, false]) {
      testWidgets(
          '$screen exits uncertain and reloads after ${preflight ? 'changed GET version' : '409 on replay'}',
          (t) async {
        final repo = _RecoveryRepo(action,
            timeoutFirst: true,
            bumpOnTimeout: preflight,
            raceOnRetry: !preflight);
        final location =
            screen == 'trash-list' ? '/bills/trash' : '/bills/${repo.id}';
        final initialVersion = repo.version;
        final container = await _startApp(t, repo: repo, location: location);
        // Ensure cached detail/list providers also have their pre-conflict data.
        await container.read(billDetailProvider(repo.id).future);
        await container.read(billListProvider.future);
        await _startMutation(t, screen);
        expect(find.textContaining('Chưa rõ kết quả'), findsOneWidget);
        await _tap(t, _statusButton(screen));
        expect(find.textContaining('Chưa rõ kết quả'), findsNothing);
        expect(find.textContaining('đã được cập nhật'), findsOneWidget);
        expect(
            (await container.read(billDetailProvider(repo.id).future))
                .data
                .version,
            initialVersion + 1);
        final rows = (await container.read(
                (action == 'restore' ? billTrashListProvider : billListProvider)
                    .future))
            .data;
        expect(rows.single.version, initialVersion + 1);
        await _startMutation(t, screen);
        expect(repo.versions.last, initialVersion + 1);
        expect(repo.keys.last, isNot(repo.keys.first));
        expect(repo.current['status'], action == 'trash' ? 'TRASHED' : 'DRAFT');
      });
    }
    testWidgets(
        '$screen blocks Back and exit while busy/uncertain, then replays original key',
        (t) async {
      final gate = Completer<void>();
      final repo = _RecoveryRepo(action, timeoutFirst: true, firstGate: gate);
      final container = await _startApp(t, repo: repo);
      final router = container.read(billRouterProvider);
      final location =
          screen == 'trash-list' ? '/bills/trash' : '/bills/${repo.id}';
      unawaited(router.push<void>(location));
      await t.pumpAndSettle();
      if (screen == 'detail-trash') {
        await _tap(t, find.byKey(const Key('bill-detail-more-menu')));
        await _tap(t, find.byKey(const Key('trash-draft-button')));
        await t.tap(find.byKey(const Key('confirm-trash-draft')));
      } else {
        await t.tap(screen == 'trash-list'
            ? find.byKey(Key('restore-bill-${repo.id}'))
            : find.byKey(const Key('restore-draft-button')));
      }
      await t.pumpAndSettle();
      expect(repo.keys.length, 1);
      if (screen == 'trash-list') {
        expect(
            t
                .widget<OutlinedButton>(
                    find.widgetWithText(OutlinedButton, 'Về kho hóa đơn'))
                .onPressed,
            isNull);
      } else if (screen == 'detail-trash') {
        expect(
            t
                .widget<FilledButton>(
                    find.byKey(const Key('edit-draft-button')))
                .onPressed,
            isNull);
      } else {
        expect(
            t
                .widget<FilledButton>(
                    find.byKey(const Key('restore-draft-button')))
                .onPressed,
            isNull);
      }
      await Navigator.of(t.element(find
              .text(screen == 'trash-list' ? 'Thùng rác' : 'Chi tiết hóa đơn')
              .first))
          .maybePop();
      await t.pumpAndSettle();
      expect(
          find.text(screen == 'trash-list' ? 'Thùng rác' : 'Chi tiết hóa đơn'),
          findsOneWidget);
      expect(repo.keys.length, 1);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.textContaining('Chưa rõ kết quả'), findsOneWidget);
      await Navigator.of(
              t.element(find.textContaining('Chưa rõ kết quả').first))
          .maybePop();
      await t.pumpAndSettle();
      expect(find.textContaining('Chưa rõ kết quả'), findsOneWidget);
      expect(repo.keys.length, 1);
      await _tap(t, _statusButton(screen));
      expect(repo.keys.length, 2);
      expect(repo.keys[0], repo.keys[1]);
      expect(repo.versions[0], repo.versions[1]);
      expect(repo.current['status'], action == 'trash' ? 'TRASHED' : 'DRAFT');
    });
  }
}
