import 'package:flutter/material.dart';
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
import 'package:exma_mobile/features/groups/data/remote_group_repository.dart';
import 'package:exma_mobile/features/groups/domain/group_models.dart';
import 'package:exma_mobile/features/groups/domain/group_repository.dart';

class _RecordedCall {
  final String method;
  final String path;
  final Map<String, dynamic>? query;
  final Object? body;
  final String? idempotencyKey;

  const _RecordedCall(
    this.method,
    this.path, {
    this.query,
    this.body,
    this.idempotencyKey,
  });
}

class _FakeGroupApiClient implements ApiClient {
  final List<_RecordedCall> calls = [];
  bool offline = false;
  ApiError? forcedError;
  Map<String, dynamic> nextData = const {};
  final DateTime serverTime = DateTime.utc(2026, 11, 15, 9, 0);

  Future<ApiResponse<Map<String, dynamic>>> _handle(_RecordedCall call) async {
    calls.add(call);
    if (forcedError != null) throw forcedError!;
    if (offline) {
      throw const ApiError(
        code: 'NETWORK_ERROR',
        message: 'Không thể kết nối máy chủ.',
      );
    }
    return ApiResponse(
      data: nextData,
      requestId: 'req_group_test',
      serverTime: serverTime,
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) =>
      _handle(_RecordedCall('GET', path, query: queryParameters));

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(
        _RecordedCall('POST', path, body: body, idempotencyKey: idempotencyKey),
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(
        _RecordedCall('PATCH', path, body: body, idempotencyKey: idempotencyKey),
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnsupportedError('Unexpected PUT');

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnsupportedError('Unexpected DELETE');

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
      throw UnsupportedError('Unexpected postMultipart');

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) =>
      throw UnsupportedError('Unexpected getBytes');
}

const _participants = [
  BillParticipant(BillFixtures.an, 'An'),
  BillParticipant(BillFixtures.binh, 'Bình'),
  BillParticipant(BillFixtures.chi, 'Chi'),
];

Future<ProviderContainer> _pumpGroupsApp(
  WidgetTester t, {
  required BillRepository billRepo,
  required GroupRepository groupRepo,
  required String location,
  String userId = BillFixtures.an,
  String displayName = 'An',
}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);

  await t.pumpWidget(
    ProviderScope(
      overrides: [
        billRepositoryProvider.overrideWithValue(billRepo),
        groupRepositoryProvider.overrideWithValue(groupRepo),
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
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  sqfliteFfiInit();

  test(
    'RemoteGroupRepository sends HD04 endpoints/idempotency keys and isolates offline stale cache per user',
    () async {
      final localDb = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(localDb.close);
      final cache = AccountReadCacheStore(localDb);
      final api = _FakeGroupApiClient();
      final repoAn = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.an,
      );
      for (final finalize in [false, true]) {
        await repoAn.approveAllClaims('bill',
            expectedVersion: 5,
            expectedContentVersion: 3,
            expectedPendingIds: ['s1'],
            finalize: finalize,
            idempotencyKey: 'bulk-$finalize');
        final call = api.calls.last;
        expect(call.path, '/bills/bill/claims/approve-all');
        expect(call.idempotencyKey, 'bulk-$finalize');
        expect(call.body, {
          'expected_version': 5,
          'expected_content_version': 3,
          'expected_pending_ids': ['s1'],
          'close_collection': finalize,
          'confirm_bill': finalize
        });
      }
      api.calls.clear();
      final repoBinh = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.binh,
      );

      final groupJson = <String, dynamic>{
        'id': BillFixtures.groupId,
        'name': 'Nhà chung',
        'description': 'Căn hộ 402',
        'owner_id': BillFixtures.chi,
        'is_archived': false,
        'version': 2,
        'created_at': '2026-11-01T08:00:00Z',
        'members': [
          {
            'user_id': BillFixtures.chi,
            'display_name': 'Chi',
            'email': 'chi@example.com',
            'role': 'OWNER',
            'joined_at': '2026-11-01T08:00:00Z',
          },
          {
            'user_id': BillFixtures.an,
            'display_name': 'An',
            'email': 'an@example.com',
            'role': 'MEMBER',
            'joined_at': '2026-11-01T08:05:00Z',
          },
        ],
      };

      // 1) Online listGroups caches active groups and omits archived groups (MR-07 boundary)
      api.nextData = {
        'items': [
          groupJson,
          {...groupJson, 'id': 'grp_archived', 'is_archived': true},
        ],
      };
      final onlineList = await repoAn.listGroups();
      expect(onlineList.isFromStaleCache, isFalse);
      expect(onlineList.data.length, 1);
      expect(onlineList.data.single.name, 'Nhà chung');

      // 2) Offline fallback serves An's stale cache but does not leak to Bình
      api.offline = true;
      final cachedListAn = await repoAn.listGroups();
      expect(cachedListAn.isFromStaleCache, isTrue);
      expect(cachedListAn.data.single.id, BillFixtures.groupId);
      await expectLater(repoBinh.listGroups(), throwsA(isA<ApiError>()));

      // 3) 403 on getGroup purges cached group entry
      api.offline = false;
      api.forcedError = const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Forbidden',
      );
      await expectLater(
        repoAn.getGroup(BillFixtures.groupId),
        throwsA(isA<ApiError>()),
      );
      api.forcedError = null;
      api.offline = true;
      await expectLater(
        repoAn.getGroup(BillFixtures.groupId),
        throwsA(isA<ApiError>()),
      );

      // 4) Verify write endpoints & Idempotency-Key forwarding
      api.offline = false;
      api.calls.clear();
      api.nextData = groupJson;
      await repoAn.createGroup(
        name: '  Nhà chung  ',
        description: '  Căn hộ 402 ',
        idempotencyKey: 'idem_create_grp',
      );
      expect(api.calls.last.method, 'POST');
      expect(api.calls.last.path, '/groups');
      expect(api.calls.last.idempotencyKey, 'idem_create_grp');
      expect(api.calls.last.body, {
        'name': 'Nhà chung',
        'description': 'Căn hộ 402',
      });

      api.nextData = {...groupJson, 'version': 3};
      await repoAn.updateGroup(
        BillFixtures.groupId,
        expectedVersion: 2,
        name: 'Nhà chung mới',
        description: 'Tầng 4',
        idempotencyKey: 'idem_patch_grp',
      );
      expect(api.calls.last.method, 'PATCH');
      expect(api.calls.last.path, '/groups/${BillFixtures.groupId}');
      expect(api.calls.last.idempotencyKey, 'idem_patch_grp');
      expect(api.calls.last.body, {
        'expected_version': 2,
        'name': 'Nhà chung mới',
        'description': 'Tầng 4',
      });

      api.nextData = {
        'id': 'inv_01',
        'group_id': BillFixtures.groupId,
        'group_name': 'Nhà chung',
        'inviter_id': BillFixtures.chi,
        'inviter_name': 'Chi',
        'invitee_user_id': MockGroupRepository.maiId,
        'status': 'PENDING',
        'created_at': '2026-11-15T09:00:00Z',
      };
      await repoAn.inviteMember(
        BillFixtures.groupId,
        email: '  MAI@Example.com ',
        idempotencyKey: 'idem_inv',
      );
      expect(api.calls.last.path, '/groups/${BillFixtures.groupId}/invitations');
      expect(api.calls.last.body, {'email': 'mai@example.com'});

      await repoAn.respondInvitation(
        'inv_01',
        action: 'accept',
        idempotencyKey: 'idem_resp',
      );
      expect(api.calls.last.path, '/invitations/inv_01/respond');
      expect(api.calls.last.body, {'action': 'ACCEPT'});

      // 404 on getBillClaims returns null cleanly (no claim request opened yet)
      api.forcedError = const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'No claims yet',
      );
      expect(await repoAn.getBillClaims(BillFixtures.h02.id), isNull);
      api.forcedError = null;

      api.nextData = {
        'id': 'cr_01',
        'bill_id': BillFixtures.h02.id,
        'bill_version': 2,
        'bill_content_version': 1,
        'status': 'OPEN',
        'created_at': '2026-11-15T09:00:00Z',
        'submissions': <Map<String, dynamic>>[],
      };
      await repoAn.submitClaimByRequestId(
        'cr_01',
        expectedContentVersion: 1,
        selectedItemIds: const ['item_1'],
        notUsed: true,
        idempotencyKey: 'idem_sub',
      );
      expect(api.calls.last.path, '/claim-requests/cr_01/proposals');
      expect(api.calls.last.body, {
        'expected_content_version': 1,
        'selected_item_ids': const <String>[],
        'not_used': true,
      });

      api.nextData = {
        'proposal_id': 'prop_01',
        'bill_id': BillFixtures.h02.id,
        'status': 'REJECTED',
        'reject_reason': 'Sai món',
        'bill_version': 3,
        'bill_content_version': 1,
      };
      final reviewOut = await repoAn.reviewProposal(
        'prop_01',
        action: 'reject',
        expectedVersion: 2,
        expectedContentVersion: 1,
        rejectReason: 'Sai món',
        idempotencyKey: 'idem_rev',
      );
      expect(api.calls.last.path, '/claim-proposals/prop_01/review');
      expect(reviewOut.status, 'REJECTED');
      expect(reviewOut.billContentVersion, 1);
    },
  );

  testWidgets(
    'TC-17 (UI-18..UI-21, UI-53): Owner creates group, edits info, invites Mai by email, and sees zero MR-07 controls',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );

      await _pumpGroupsApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      expect(find.text('Nhóm của bạn'), findsOneWidget);
      expect(find.text('Nhà chung'), findsOneWidget);

      await _tap(t, find.byKey(const Key('open-create-group')));
      expect(find.text('Tạo nhóm'), findsNWidgets(2));

      await t.enterText(
        find.byKey(const Key('group-name-field')),
        'Nhóm đi Đà Lạt',
      );
      await t.enterText(
        find.byKey(const Key('group-description-field')),
        'Chuyến đi cuối tuần tháng 12',
      );
      await _tap(t, find.byKey(const Key('submit-create-group')));

      // Landed on GroupDetailScreen as OWNER (default tab: Chi tiêu & Công nợ)
      expect(find.text('Nhóm đi Đà Lạt'), findsOneWidget);
      expect(find.byKey(const Key('group-tab-activity')), findsOneWidget);
      expect(find.byKey(const Key('group-tab-members')), findsOneWidget);
      expect(find.text('Tạo hóa đơn nhóm'), findsOneWidget);
      expect(find.text('Công nợ nhóm'), findsOneWidget);

      // Switch to Thành viên tab for owner controls
      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(find.text('Chủ nhóm'), findsWidgets);

      // Edit group description via PATCH
      await _tap(t, find.byKey(const Key('toggle-edit-group')));
      await t.enterText(
        find.byKey(const Key('edit-group-description')),
        'Chuyến đi Đà Lạt 3N2Đ',
      );
      await _tap(t, find.byKey(const Key('save-group-info')));
      expect(find.text('Đã cập nhật thông tin nhóm.'), findsOneWidget);

      // Invite Mai via email
      await t.enterText(
        find.byKey(const Key('invite-member-email')),
        'mai@example.com',
      );
      await _tap(t, find.byKey(const Key('send-group-invitation')));
      expect(find.textContaining('Đã gửi lời mời'), findsOneWidget);

      // Pending invitation shows invitee email (never raw UUID)
      expect(find.text('Lời mời đang chờ phản hồi'), findsOneWidget);
      expect(find.text('mai@example.com'), findsAtLeastNWidgets(2));
      expect(find.textContaining(MockGroupRepository.maiId), findsNothing);
      expect(find.textContaining(BillFixtures.chi), findsNothing);
      expect(find.textContaining('Mã lời mời'), findsNothing);

      // MR-07 out-of-scope actions must never appear in MVP UI
      expect(find.textContaining('Lưu trữ nhóm'), findsNothing);
      expect(find.textContaining('Rời nhóm'), findsNothing);
      expect(find.textContaining('Xóa thành viên'), findsNothing);

      // Group creation used pushReplacement -> AppBar back returns cleanly to /groups!
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Nhóm của bạn'), findsOneWidget);
      expect(find.text('Nhóm đi Đà Lạt'), findsOneWidget);
    },
  );

  testWidgets(
    'TC-17 (UI-18, UI-52, UI-65): Mai accepts one invitation to join group and declines another cleanly',
    (t) async {
      final billRepo = MockBillRepository();
      const secondGroup = GroupDetailDto(
        id: '01930000-0000-7000-8100-000000000002',
        name: 'Nhóm cà phê sáng',
        description: 'Uống cà phê sáng',
        ownerId: BillFixtures.an,
        version: 1,
        createdAt: '2026-11-02T08:00:00Z',
        members: [
          GroupMemberDto(
            userId: BillFixtures.an,
            displayName: 'An',
            email: 'an@example.com',
            role: 'OWNER',
            joinedAt: '2026-11-02T08:00:00Z',
          ),
        ],
      );
      final groupRepo = MockGroupRepository(
        currentUserId: MockGroupRepository.maiId,
        currentDisplayName: 'Mai',
        initialGroups: [
          const GroupDetailDto(
            id: BillFixtures.groupId,
            name: 'Nhà chung',
            description: 'Chi tiêu sinh hoạt chung',
            ownerId: BillFixtures.chi,
            version: 1,
            createdAt: '2026-11-01T08:00:00Z',
            members: [
              GroupMemberDto(
                userId: BillFixtures.chi,
                displayName: 'Chi',
                email: 'chi@example.com',
                role: 'OWNER',
                joinedAt: '2026-11-01T08:00:00Z',
              ),
            ],
          ),
          secondGroup,
        ],
        initialInvitations: const [
          GroupInvitationDto(
            id: 'inv_nha_chung',
            groupId: BillFixtures.groupId,
            groupName: 'Nhà chung',
            inviterId: BillFixtures.chi,
            inviterName: 'Chi',
            inviteeUserId: MockGroupRepository.maiId,
            status: 'PENDING',
            createdAt: '2026-11-10T10:00:00Z',
          ),
          GroupInvitationDto(
            id: 'inv_ca_phe',
            groupId: '01930000-0000-7000-8100-000000000002',
            groupName: 'Nhóm cà phê sáng',
            inviterId: BillFixtures.an,
            inviterName: 'An',
            inviteeUserId: MockGroupRepository.maiId,
            status: 'PENDING',
            createdAt: '2026-11-10T10:05:00Z',
          ),
        ],
      );

      await _pumpGroupsApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups',
        userId: MockGroupRepository.maiId,
        displayName: 'Mai',
      );

      expect(
        find.byKey(const Key('incoming-invitation-inv_nha_chung')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('incoming-invitation-inv_ca_phe')),
        findsOneWidget,
      );

      await _tap(t, find.byKey(const Key('accept-invitation-inv_nha_chung')));
      // Accepting navigates to GroupDetailScreen (/groups/:id) where Mai is now a MEMBER
      expect(find.text('Nhà chung'), findsOneWidget);
      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(
        find.byKey(const Key('group-member-${MockGroupRepository.maiId}')),
        findsOneWidget,
      );

      await t.pageBack();
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('group-card-${BillFixtures.groupId}')),
        findsOneWidget,
      );

      await _tap(t, find.byKey(const Key('decline-invitation-inv_ca_phe')));
      expect(
        find.byKey(const Key('incoming-invitation-inv_ca_phe')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('group-card-01930000-0000-7000-8100-000000000002')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'TC-19 (UI-16..UI-17, UI-42..UI-43): Owner opens claims on H02 and approves parallel member proposals without content_version conflict or premature debt',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.an,
        currentDisplayName: 'An',
      );

      final container = await _pumpGroupsApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/bills/${BillFixtures.h02.id}/claims',
        userId: BillFixtures.an,
        displayName: 'An',
      );

      // Initially no ClaimRequest opened -> owner opens claim request
      await _tap(t, find.byKey(const Key('open-claim-request-cta')));
      expect(
        find.textContaining('Đã gửi yêu cầu chọn món tới các thành viên nhóm'),
        findsOneWidget,
      );

      // Parallel submissions from Bình and Chi at content_version == 1
      final opened = await groupRepo.getBillClaims(BillFixtures.h02.id);
      expect(opened, isNotNull);
      groupRepo.currentUserId = BillFixtures.binh;
      groupRepo.currentDisplayName = 'Bình';
      await groupRepo.submitClaimByRequestId(
        opened!.id,
        expectedContentVersion: 1,
        selectedItemIds: [
          BillFixtures.h02.items[0].id, // Pizza
          BillFixtures.h02.items[1].id, // Mì
        ],
        idempotencyKey: 'idem_binh_parallel',
      );
      groupRepo.currentUserId = BillFixtures.chi;
      groupRepo.currentDisplayName = 'Chi';
      await groupRepo.submitClaimByRequestId(
        opened.id,
        expectedContentVersion: 1,
        selectedItemIds: [
          BillFixtures.h02.items[0].id, // Pizza
          BillFixtures.h02.items[2].id, // Nước
        ],
        idempotencyKey: 'idem_chi_parallel',
      );
      groupRepo.currentUserId = BillFixtures.an;
      groupRepo.currentDisplayName = 'An';

      container.invalidate(billClaimsContextProvider(BillFixtures.h02.id));
      await t.pumpAndSettle();

      final withSubs = (await groupRepo.getBillClaims(BillFixtures.h02.id))!;
      final binhSub =
          withSubs.submissions.firstWhere((s) => s.memberId == BillFixtures.binh);
      final chiSub =
          withSubs.submissions.firstWhere((s) => s.memberId == BillFixtures.chi);

      // Owner selects Bình's row and approves -> content_version stays 1 so Chi's parallel proposal remains valid!
      await _tap(t, find.byKey(Key('claim-member-row-${BillFixtures.binh}')));
      await _tap(t, find.byKey(Key('approve-proposal-${binhSub.id}')));
      expect(find.text('Đã duyệt phần của Bình.'), findsOneWidget);

      final afterBinh = (await groupRepo.getBillClaims(BillFixtures.h02.id))!;
      expect(afterBinh.billContentVersion, 1);

      // Now approve Chi's concurrent submission without 409 CONTENT_VERSION_CONFLICT
      await _tap(t, find.byKey(Key('claim-member-row-${BillFixtures.chi}')));
      await _tap(t, find.byKey(Key('approve-proposal-${chiSub.id}')));
      expect(find.text('Đã duyệt phần của Chi.'), findsOneWidget);

      // H02 is still DRAFT -> zero obligation_ledger rows created prematurely
      final h02Detail = await billRepo.getBillDetail(BillFixtures.h02.id);
      expect(h02Detail.data.status, BillStatus.draft);
      expect(h02Detail.data.obligations, isEmpty);
    },
  );

  testWidgets(
    'TC-21 (UI-14..UI-15, UI-66..UI-67): Reject requires mandatory reason; member sees reason on /claims/:requestId and resubmits Không sử dụng (0 đ)',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.an,
        currentDisplayName: 'An',
      );
      final opened = await groupRepo.openClaimRequest(
        BillFixtures.h02.id,
        expectedVersion: 1,
        idempotencyKey: 'idem_open_tc21',
      );
      groupRepo.currentUserId = BillFixtures.chi;
      groupRepo.currentDisplayName = 'Chi';
      final withChi = await groupRepo.submitClaimByRequestId(
        opened.id,
        expectedContentVersion: 1,
        selectedItemIds: [BillFixtures.h02.items[2].id],
        idempotencyKey: 'idem_chi_first',
      );
      final chiPropId = withChi.submissions.first.id;
      groupRepo.currentUserId = BillFixtures.an;
      groupRepo.currentDisplayName = 'An';

      await _pumpGroupsApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/bills/${BillFixtures.h02.id}/claims',
        userId: BillFixtures.an,
        displayName: 'An',
      );

      // Enter reject mode for Chi without typing a reason -> blocked by validation
      await _tap(t, find.byKey(Key('claim-member-row-${BillFixtures.chi}')));
      await _tap(t, find.byKey(Key('reject-proposal-$chiPropId')));
      await _tap(t, find.byKey(const Key('confirm-reject-proposal')));
      expect(
        find.text('Vui lòng nhập lý do yêu cầu chọn lại phần dùng.'),
        findsOneWidget,
      );

      // Enter mandatory reason and confirm rejection
      await t.enterText(
        find.byKey(const Key('reject-proposal-reason')),
        'Chi không dùng món Nước tối qua',
      );
      await _tap(t, find.byKey(const Key('confirm-reject-proposal')));
      expect(
        find.text('Đã gửi yêu cầu Chi chọn lại kèm lý do.'),
        findsOneWidget,
      );

      // Switch to Chi opening deep-linked /claims/:requestId
      groupRepo.currentUserId = BillFixtures.chi;
      groupRepo.currentDisplayName = 'Chi';
      await _pumpGroupsApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/claims/${opened.id}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      expect(find.byKey(const Key('claim-rejected-banner')), findsOneWidget);
      expect(find.text('Chi không dùng món Nước tối qua'), findsOneWidget);

      // Non-owner Chi has zero approve/reject buttons; toggles Không sử dụng and resubmits
      expect(find.byKey(Key('approve-proposal-$chiPropId')), findsNothing);
      await _tap(t, find.byKey(const Key('claim-not-used-toggle')));
      await _tap(t, find.byKey(const Key('submit-my-claim')));

      expect(find.byKey(const Key('claim-pending-banner')), findsOneWidget);
      final latestCr = (await groupRepo.getBillClaims(BillFixtures.h02.id))!;
      final latestChi = latestCr.submissions.first;
      expect(latestChi.memberId, BillFixtures.chi);
      expect(latestChi.notUsed, isTrue);
      expect(latestChi.selectedItemIds, isEmpty);
      expect(latestChi.status, 'PENDING');
    },
  );

  testWidgets(
    'FE9 integration: Vault <-> Trash segmented toggle, billGroupsProvider wiring, and Step 2 editor-open-claims shortcut',
    (t) async {
      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository();

      final container = await _pumpGroupsApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/bills',
      );

      // Verify billGroupsProvider resolves groups from GroupRepository
      await container.read(groupsListProvider.future);
      await t.pump();
      final groups = container.read(billGroupsProvider);
      expect(groups.map((g) => g.name), contains('Nhà chung'));

      // Segmented toggle switches /bills -> /bills/trash -> /bills
      expect(find.byKey(const Key('segment-vault-tab')), findsOneWidget);
      expect(find.byKey(const Key('segment-trash-tab')), findsOneWidget);
      await _tap(t, find.byKey(const Key('segment-trash-tab')));
      expect(find.text('Thùng rác'), findsWidgets);

      await _tap(t, find.byKey(const Key('segment-vault-tab')));
      expect(find.text('Kho hóa đơn'), findsWidgets);

      // Open H02 draft in BillEditorScreen -> Step 2 exposes Key('editor-open-claims') -> /bills/:id/claims
      container
          .read(billRouterProvider)
          .go('/bills/${BillFixtures.h02.id}/edit');
      await t.pumpAndSettle();

      await _tap(t, find.byKey(const Key('next-step')));
      expect(find.byKey(const Key('editor-open-claims')), findsOneWidget);

      await _tap(t, find.byKey(const Key('editor-open-claims')));
      expect(find.text('Khai phần'), findsOneWidget);
    },
  );

  testWidgets(
    'UX fixes: _mockGroupSingletonProvider persists across user switches, Claims -> Confirm closes open collection & pops back to single editor',
    (t) async {
      final sessionProvider = StateProvider<SessionState>(
        (_) => const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.chi,
          displayName: 'Chi',
        ),
      );
      var currentBills = <String, BillDetail>{
        for (final b in BillFixtures.all) b.id: b,
      };
      final billRepo = MockBillRepository();

      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final router = createBillRouter(initialLocation: '/groups');
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            billRouterProvider.overrideWithValue(router),
            billSessionProvider.overrideWith((ref) => ref.watch(sessionProvider)),
            billParticipantsProvider.overrideWithValue(_participants),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final singletonGroupRepo = container.read(mockGroupSingletonProvider);
      singletonGroupRepo.readBillDetail = (id) => currentBills[id];
      singletonGroupRepo.onBillSynced = (updated) {
        currentBills = {...currentBills, updated.id: updated};
      };

      // Chi creates group and invites Mai using default singleton MockGroupRepository
      await _tap(t, find.byKey(const Key('open-create-group')));
      await t.enterText(
        find.byKey(const Key('group-name-field')),
        'Nhóm chạy bộ',
      );
      await _tap(t, find.byKey(const Key('submit-create-group')));
      await _tap(t, find.byKey(const Key('group-tab-members')));
      await t.enterText(
        find.byKey(const Key('invite-member-email')),
        'mai@example.com',
      );
      await _tap(t, find.byKey(const Key('send-group-invitation')));
      expect(find.text('Lời mời đang chờ phản hồi'), findsOneWidget);
      expect(find.text('mai@example.com'), findsAtLeastNWidgets(2));

      // Switch session to Mai -> invitation & group persist in _mockGroupSingletonProvider!
      container.read(sessionProvider.notifier).state = const SessionState(
        mode: AppMode.authenticated,
        userId: MockGroupRepository.maiId,
        displayName: 'Mai',
      );
      container.invalidate(groupsListProvider);
      container.invalidate(incomingInvitationsProvider);
      router.go('/groups');
      await t.pumpAndSettle();
      expect(find.text('Nhóm chạy bộ'), findsWidgets);

      // Switch session to An -> open H02 editor -> Step 2 -> open claims -> close & return to single editor
      container.read(sessionProvider.notifier).state = const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An',
      );
      router.go('/bills/${BillFixtures.h02.id}/edit');
      await t.pumpAndSettle();
      await _tap(t, find.byKey(const Key('next-step')));
      await _tap(t, find.byKey(const Key('editor-open-claims')));
      expect(find.text('Khai phần'), findsOneWidget);

      await _tap(t, find.byKey(const Key('open-claim-request-cta')));
      expect(
        find.byKey(const Key('claims-open-before-confirm-banner')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('close-and-go-edit-bill')), findsOneWidget);
      expect(find.byKey(const Key('claims-go-edit-bill')), findsOneWidget);
      expect(
        find.byKey(const Key('close-claim-request-button')),
        findsOneWidget,
      );

      // 1-tap close & return to editor pops back to existing BillEditorScreen (no duplicate stack!)
      await _tap(t, find.byKey(const Key('close-and-go-edit-bill')));
      expect(find.text('Sửa bản nháp'), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.matches.length,
        1,
      );
      expect(
        currentBills[BillFixtures.h02.id]?.claimStatus,
        BillClaimStatus.closed,
      );
    },
  );

  testWidgets(
    'Small-screen 360x800 (1.2x text scale) layout safety & ClaimSubmissionScreen offline/closed clarity',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final billRepo = MockBillRepository();
      final groupRepo = MockGroupRepository(
        currentUserId: BillFixtures.an,
        currentDisplayName: 'An',
      );
      final opened = await groupRepo.openClaimRequest(
        BillFixtures.h02.id,
        expectedVersion: 1,
        idempotencyKey: 'idem_360_open',
      );
      groupRepo.currentUserId = BillFixtures.binh;
      groupRepo.currentDisplayName = 'Bình';

      final router = createBillRouter(initialLocation: '/claims/${opened.id}');
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            billRouterProvider.overrideWithValue(router),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: BillFixtures.binh,
                displayName: 'Bình',
              ),
            ),
            billParticipantsProvider.overrideWithValue(_participants),
          ],
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.2),
            ),
            child: const BillsApp(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      // Line totals and co-sharers are shown clearly on item cards
      expect(find.textContaining('= 180.000 đ'), findsOneWidget);
      expect(find.textContaining('Đang chia cùng: An, Chi'), findsWidgets);

      // Close collection -> member sees CLOSED banner + Xem hóa đơn escape button without overflow
      await groupRepo.closeClaimRequest(
        BillFixtures.h02.id,
        expectedVersion: 2,
        idempotencyKey: 'idem_360_close',
      );
      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      container.invalidate(memberClaimRequestContextProvider(opened.id));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('claim-closed-banner')), findsOneWidget);
      expect(find.byKey(const Key('claim-open-bill-button')), findsOneWidget);

      // Navigate across /groups and /groups/:id at 360x800 (1.2x) -> zero overflow & fallback exit buttons
      router.go('/groups');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      router.go('/groups/${BillFixtures.groupId}');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('back-to-groups-button')), findsOneWidget);

      // Offline /claims/:requestId surfaces network/offline error rather than fake 404
      billRepo.state = MockBillState.offline;
      container.invalidate(memberClaimRequestContextProvider(opened.id));
      router.go('/claims/${opened.id}');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.textContaining('mạng'), findsOneWidget);
      expect(find.textContaining('không còn quyền truy cập'), findsNothing);
    },
  );
}
