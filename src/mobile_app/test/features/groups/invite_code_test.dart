import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart';
import 'package:exma_mobile/features/groups/data/mock_group_repository.dart';
import 'package:exma_mobile/features/groups/data/remote_group_repository.dart';
import 'package:exma_mobile/features/groups/domain/group_models.dart';
import 'package:exma_mobile/features/groups/domain/group_repository.dart';
import 'package:exma_mobile/features/groups/presentation/group_detail_screen.dart';

class _Call {
  final String method;
  final String path;
  final Object? body;
  final String? idempotencyKey;

  const _Call(this.method, this.path, {this.body, this.idempotencyKey});
}

class _FakeInviteApiClient implements ApiClient {
  final List<_Call> calls = [];
  bool offline = false;
  Object? nextThrow;
  Map<String, dynamic> nextData = const {};
  DateTime serverTime = DateTime.utc(2026, 12, 29, 10, 0);
  Future<ApiResponse<Map<String, dynamic>>> Function(_Call call)? handler;

  Future<ApiResponse<Map<String, dynamic>>> _handle(_Call call) async {
    calls.add(call);
    final custom = handler;
    if (custom != null) return custom(call);
    final err = nextThrow;
    if (err != null) {
      nextThrow = null;
      throw err;
    }
    if (offline) {
      throw const ApiError(
        code: 'NETWORK_ERROR',
        message: 'Không thể kết nối máy chủ.',
      );
    }
    return ApiResponse(
      data: nextData,
      requestId: 'req_fe_k1',
      serverTime: serverTime,
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) =>
      _handle(_Call('GET', path));

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(_Call('POST', path, body: body, idempotencyKey: idempotencyKey));

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      _handle(_Call('PATCH', path, body: body, idempotencyKey: idempotencyKey));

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
      _handle(_Call('DELETE', path, body: body, idempotencyKey: idempotencyKey));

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

class _TrackingGroupRepository extends MockGroupRepository {
  _TrackingGroupRepository({
    super.currentUserId,
    super.currentDisplayName,
    super.initialGroups,
  });

  final List<({String code, String idempotencyKey})> joinCalls = [];
  final List<({String groupId, String idempotencyKey})> generateCalls = [];
  Object? nextJoinError;
  Object? nextGenerateError;
  GroupInviteCodeDto? nextGenerateOverride;
  Completer<GroupInviteCodeDto>? pendingGenerateCompleter;
  bool staleGetGroup = false;

  @override
  Future<DataEnvelope<GroupDetailDto>> getGroup(String groupId) async {
    final env = await super.getGroup(groupId);
    if (staleGetGroup) {
      return DataEnvelope(
        data: env.data,
        isFromStaleCache: true,
        fetchedAt: env.fetchedAt,
      );
    }
    return env;
  }

  @override
  Future<GroupInviteCodeDto> getOrCreateInviteCode(
    String groupId, {
    required String idempotencyKey,
  }) async {
    generateCalls.add((groupId: groupId, idempotencyKey: idempotencyKey));
    final completer = pendingGenerateCompleter;
    if (completer != null) {
      pendingGenerateCompleter = null;
      return completer.future;
    }
    final err = nextGenerateError;
    if (err != null) {
      nextGenerateError = null;
      throw err;
    }
    final override = nextGenerateOverride;
    if (override != null) {
      nextGenerateOverride = null;
      return override;
    }
    return super.getOrCreateInviteCode(
      groupId,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<JoinGroupByCodeResultDto> joinGroupByCode({
    required String code,
    required String idempotencyKey,
  }) async {
    joinCalls.add((code: code, idempotencyKey: idempotencyKey));
    final err = nextJoinError;
    if (err != null) {
      nextJoinError = null;
      throw err;
    }
    return super.joinGroupByCode(
      code: code,
      idempotencyKey: idempotencyKey,
    );
  }
}

Future<ProviderContainer> _pumpApp(
  WidgetTester t, {
  required BillRepository billRepo,
  required GroupRepository groupRepo,
  required String location,
  required String userId,
  required String displayName,
  Size viewport = const Size(480, 1100),
  double textScale = 1.0,
}) async {
  t.view.physicalSize = viewport;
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
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: viewport,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const BillsApp(),
      ),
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
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'RemoteGroupRepository calls BE-K2 invite-code & join-by-code endpoints, normalizes code, and preserves offline cache per user',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repoChi = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.chi,
      );
      final repoMai = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );

      // 1) Owner generates invite code
      api.nextData = {
        'code': 'EXMA7K9P',
        'expires_at': '2027-01-05T10:00:00Z',
        'group_id': BillFixtures.groupId,
      };
      final inviteCode = await repoChi.getOrCreateInviteCode(
        BillFixtures.groupId,
        idempotencyKey: 'idem-ic-1',
      );
      expect(api.calls.last.method, 'POST');
      expect(api.calls.last.path, '/groups/${BillFixtures.groupId}/invite-code');
      expect(api.calls.last.idempotencyKey, 'idem-ic-1');
      expect(inviteCode.code, 'EXMA7K9P');
      expect(inviteCode.groupId, BillFixtures.groupId);

      // Seed Mai's cached group list as empty first so we verify join updates GROUP_LIST cache too.
      api.nextData = {'items': <Map<String, dynamic>>[]};
      expect((await repoMai.listGroups()).data, isEmpty);

      // 2) Mai joins by lowercase + whitespace code
      final joinedGroupJson = <String, dynamic>{
        'id': BillFixtures.groupId,
        'name': 'Nhà chung',
        'description': 'Căn hộ 402',
        'owner_id': BillFixtures.chi,
        'is_archived': false,
        'version': 3,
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
            'user_id': MockGroupRepository.maiId,
            'display_name': 'Mai',
            'email': 'mai@example.com',
            'role': 'MEMBER',
            'joined_at': '2026-12-29T10:00:00Z',
          },
        ],
      };
      api.nextData = {
        'group_id': BillFixtures.groupId,
        'group_name': 'Nhà chung',
        'role': 'MEMBER',
        'already_member': false,
        'group': joinedGroupJson,
      };
      final joinRes = await repoMai.joinGroupByCode(
        code: '  exma 7k9p \n',
        idempotencyKey: 'idem-join-1',
      );
      expect(api.calls.last.method, 'POST');
      expect(api.calls.last.path, '/groups/join-by-code');
      expect(api.calls.last.idempotencyKey, 'idem-join-1');
      expect(api.calls.last.body, {'code': 'EXMA7K9P'});
      expect(joinRes.groupId, BillFixtures.groupId);
      expect(joinRes.alreadyMember, isFalse);

      // 3) Immediately going offline still serves the newly joined group from Mai's cache, never leaking to Chi
      api.offline = true;
      final offlineList = await repoMai.listGroups();
      expect(offlineList.isFromStaleCache, isTrue);
      expect(offlineList.data.single.id, BillFixtures.groupId);
      final offlineDetail = await repoMai.getGroup(BillFixtures.groupId);
      expect(offlineDetail.isFromStaleCache, isTrue);
      expect(offlineDetail.data.members.length, 2);
      await expectLater(repoChi.listGroups(), throwsA(isA<ApiError>()));
    },
  );

  testWidgets(
    'GroupCreateScreen uses concise Tạo nhóm CTA and GroupDetailScreen defaults to Chi tiêu & Công nợ tab',
    (t) async {
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );

      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups/new',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      final submitBtn = find.byKey(const Key('submit-create-group'));
      expect(submitBtn, findsOneWidget);
      expect(
        find.descendant(of: submitBtn, matching: find.text('Tạo nhóm')),
        findsOneWidget,
      );
      expect(find.text('Tạo nhóm và mời người'), findsNothing);

      await t.enterText(find.byKey(const Key('group-name-field')), 'Nhóm Bếp');
      await _tap(t, submitBtn);

      // Lands on GroupDetailScreen with Chi tiêu & Công nợ tab selected by default
      expect(find.text('Nhóm Bếp'), findsOneWidget);
      expect(find.byKey(const Key('group-tab-activity')), findsOneWidget);
      expect(find.byKey(const Key('group-tab-members')), findsOneWidget);
      expect(find.byKey(const Key('group-debts-overview-card')), findsOneWidget);
      expect(find.byKey(const Key('group-create-bill')), findsOneWidget);
      expect(find.byKey(const Key('group-open-debts')), findsOneWidget);
      // Member-only controls are not on the default Activity tab
      expect(find.byKey(const Key('group-invite-code-card')), findsNothing);
    },
  );

  testWidgets(
    'Owner generates & copies 8-char invite code; non-owner member never sees invite-code or remove-menu controls',
    (t) async {
      String? copiedText;
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );

      // 1) Owner opens GroupDetailScreen -> switches to Thành viên tab
      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );
      // Group bills (H01 confirmed bill in BillFixtures) appear on default Chi tiêu & Công nợ tab
      expect(
        find.byKey(Key('group-bill-card-${BillFixtures.h01.id}')),
        findsOneWidget,
      );

      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(find.byKey(const Key('group-invite-code-card')), findsOneWidget);
      // Remove button is hidden inside ⋮ menu, not exposed directly
      expect(
        find.byKey(const Key('member-menu-${BillFixtures.an}')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('remove-member-${BillFixtures.an}')),
        findsNothing,
      );

      // Generate invite code
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      final codeWidget = t.widget<SelectableText>(
        find.byKey(const Key('group-invite-code-value')),
      );
      final generatedCode = codeWidget.data!;
      expect(generatedCode.length, 8);
      expect(RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$').hasMatch(generatedCode), isTrue);

      // Copy invite code to clipboard — status banner and SnackBar do NOT leak raw code
      await _tap(t, find.byKey(const Key('copy-invite-code-button')));
      expect(copiedText, generatedCode);
      expect(
        find.text('Đã sao chép mã mời nhóm.'),
        findsWidgets,
      );
      // Only the dedicated owner SelectableText shows the raw code — never status banner or SnackBar.
      expect(find.textContaining(generatedCode), findsOneWidget);
      expect(
        find.byKey(const Key('group-invite-code-value')),
        findsOneWidget,
      );

      // Re-requesting while active returns the same code
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(groupRepo.generateCalls.length, 2);
      final secondCode = t
          .widget<SelectableText>(
            find.byKey(const Key('group-invite-code-value')),
          )
          .data!;
      expect(secondCode, generatedCode);

      // Error handling on invite-code generation (503 / 409 / NetworkUncertain retains key)
      groupRepo.nextGenerateError = const NetworkUncertainException(
        endpoint: '/groups/${BillFixtures.groupId}/invite-code',
        idempotencyKey: 'pending-ic',
        message: 'Mất kết nối khi lấy mã mời.',
      );
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(groupRepo.generateCalls.length, 3);
      expect(
        t
            .widget<Text>(find.byKey(const Key('group-invite-code-error')))
            .data,
        'Mất kết nối khi lấy mã mời.',
      );
      final retainedIcKey = groupRepo.generateCalls.last.idempotencyKey;
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(groupRepo.generateCalls.last.idempotencyKey, retainedIcKey);
      expect(find.byKey(const Key('group-invite-code-error')), findsNothing);

      groupRepo.nextGenerateError = const ApiError(
        statusCode: 409,
        code: 'GROUP_ARCHIVED',
        message: 'Nhóm đã được lưu trữ, không thể tạo mã mời.',
      );
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(
        t
            .widget<Text>(find.byKey(const Key('group-invite-code-error')))
            .data,
        'Nhóm đã được lưu trữ, không thể tạo mã mời.',
      );

      // 2) Non-owner member (An) opens same group -> Thành viên tab shows ZERO invite-code or remove-menu controls
      groupRepo.currentUserId = BillFixtures.an;
      groupRepo.currentDisplayName = 'An';
      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.an,
        displayName: 'An',
      );
      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(find.byKey(const Key('group-invite-code-card')), findsNothing);
      expect(find.byKey(const Key('generate-invite-code-button')), findsNothing);
      expect(find.byKey(const Key('copy-invite-code-button')), findsNothing);
      expect(
        find.byKey(const Key('member-menu-${BillFixtures.binh}')),
        findsNothing,
      );
      expect(find.byKey(const Key('leave-group-button')), findsOneWidget);
    },
  );

  testWidgets(
    'Join-by-code works from empty groups list, handles invalid/expired/normalized input, refreshes FE14 selectors, and is idempotent on rejoin',
    (t) async {
      final billRepo = MockBillRepository(ownerId: MockGroupRepository.maiId);
      const targetGroup = GroupDetailDto(
        id: BillFixtures.groupId,
        name: 'Nhà chung',
        description: 'Chi tiêu căn hộ',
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
          GroupMemberDto(
            userId: BillFixtures.binh,
            displayName: 'Bình',
            email: 'binh@example.com',
            role: 'MEMBER',
            joinedAt: '2026-11-01T08:05:00Z',
          ),
        ],
      );
      const expiredGroup = GroupDetailDto(
        id: '01930000-0000-7000-8100-000000000099',
        name: 'Nhóm Hết Hạn',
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
      );
      final groupRepo = _TrackingGroupRepository(
        currentUserId: MockGroupRepository.maiId,
        currentDisplayName: 'Mai',
        initialGroups: const [targetGroup, expiredGroup],
      )
        ..seedInviteCode(BillFixtures.groupId, code: 'EXMA7K9P')
        ..seedInviteCode(
          expiredGroup.id,
          code: 'EXPD9999',
          expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
        );

      final container = await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups',
        userId: MockGroupRepository.maiId,
        displayName: 'Mai',
      );

      // Mai initially has 0 groups (empty state), yet Join-by-Code is available
      expect(find.textContaining('Bạn chưa tham gia nhóm nào'), findsOneWidget);
      expect(container.read(billGroupsProvider), isEmpty);
      expect(
        find.byKey(const Key('open-join-group-by-code')),
        findsOneWidget,
      );

      await _tap(t, find.byKey(const Key('open-join-group-by-code')));

      // Empty/whitespace input rejected locally with 0 API calls
      await t.enterText(find.byKey(const Key('join-group-code-input')), '   ');
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(
        find.text('Vui lòng nhập mã mời nhóm.'),
        findsOneWidget,
      );
      expect(groupRepo.joinCalls, isEmpty);

      // Invalid code returns 404 message cleanly
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        'UNKNOWN8',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(
        find.text('Mã mời nhóm không hợp lệ hoặc đã hết hạn.'),
        findsOneWidget,
      );

      // Expired code returns 404 message cleanly
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        'expd9999',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(
        find.text('Mã mời nhóm không hợp lệ hoặc đã hết hạn.'),
        findsOneWidget,
      );

      // NetworkUncertainException keeps the SAME Idempotency-Key on retry
      groupRepo.nextJoinError = const NetworkUncertainException(
        endpoint: '/groups/join-by-code',
        idempotencyKey: 'pending',
        message: 'Kết nối gián đoạn khi gửi yêu cầu tham gia nhóm.',
      );
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        '  exma 7k9p ',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(find.byKey(const Key('join-group-code-error')), findsOneWidget);
      final uncertainKey = groupRepo.joinCalls.last.idempotencyKey;
      expect(groupRepo.joinCalls.last.code, 'EXMA7K9P');

      // Retry without changing input reuses exact Idempotency-Key and succeeds!
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(groupRepo.joinCalls.last.idempotencyKey, uncertainKey);
      expect(groupRepo.joinCalls.last.code, 'EXMA7K9P');

      // Opened target GroupDetailScreen and refreshed members + FE14 selectors
      expect(find.text('Nhà chung'), findsOneWidget);
      await container.read(groupsListProvider.future);
      await t.pumpAndSettle();
      final fe14Groups = container.read(billGroupsProvider);
      expect(fe14Groups.map((g) => g.id), contains(BillFixtures.groupId));
      final fe14Participants = container.read(billParticipantsProvider);
      expect(
        fe14Participants.map((p) => p.id),
        containsAll([BillFixtures.chi, BillFixtures.binh, MockGroupRepository.maiId]),
      );

      // Verify Mai is now in the Thành viên tab
      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(
        find.byKey(const Key('group-member-${MockGroupRepository.maiId}')),
        findsOneWidget,
      );

      // Return to /groups and rejoin using the same code (lowercase + spaces) -> idempotent!
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Đã tham gia nhóm Nhà chung.'), findsOneWidget);
      expect(
        find.byKey(const Key('group-card-${BillFixtures.groupId}')),
        findsOneWidget,
      );

      await _tap(t, find.byKey(const Key('open-join-group-by-code')));
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        '  exma7k9p  ',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(find.text('Nhà chung'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(
        find.text('Bạn đã là thành viên của nhóm Nhà chung.'),
        findsOneWidget,
      );
      final groupAfterRejoin =
          (await groupRepo.getGroup(BillFixtures.groupId)).data;
      expect(
        groupAfterRejoin.members
            .where((m) => m.userId == MockGroupRepository.maiId)
            .length,
        1,
      );
    },
  );

  testWidgets(
    'Small screen 360x800 (1.2x text scale) renders GroupsListScreen, Join-by-Code dialog, and GroupDetailScreen tabs with zero overflow',
    (t) async {
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      )..seedInviteCode(BillFixtures.groupId, code: 'EXMA7K9P');

      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups',
        userId: BillFixtures.chi,
        displayName: 'Chi',
        viewport: const Size(360, 800),
        textScale: 1.2,
      );
      expect(t.takeException(), isNull);

      await _tap(t, find.byKey(const Key('open-join-group-by-code')));
      expect(t.takeException(), isNull);
      await _tap(t, find.byKey(const Key('cancel-join-group-by-code')));
      expect(t.takeException(), isNull);

      await _tap(t, find.byKey(const Key('group-card-${BillFixtures.groupId}')));
      expect(t.takeException(), isNull);

      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(t.takeException(), isNull);
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(t.takeException(), isNull);
      expect(find.text('EXMA7K9P'), findsOneWidget);
    },
  );

  testWidgets(
    'Offline stale cache on GroupDetailScreen keeps members/bills readable and disables invite-code generation & mutations',
    (t) async {
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      )..staleGetGroup = true;

      await _pumpApp(
        t,
        billRepo: MockBillRepository(ownerId: BillFixtures.chi),
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      expect(find.textContaining('Đang ngoại tuyến'), findsOneWidget);
      final createBillBtn = t.widget<FilledButton>(
        find.byKey(const Key('group-create-bill')),
      );
      expect(createBillBtn.onPressed, isNull);

      await _tap(t, find.byKey(const Key('group-tab-members')));
      expect(
        find.byKey(const Key('group-member-${BillFixtures.an}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('group-invite-code-card')), findsOneWidget);
      expect(
        find.text('Cần kết nối mạng để tạo hoặc lấy mã mời nhóm.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('generate-invite-code-button')), findsNothing);
      expect(
        find.byKey(const Key('member-menu-${BillFixtures.an}')),
        findsNothing,
      );
    },
  );

  // --- Audit remediation regression tests (P1 & P2) ---

  testWidgets(
    'P1-1: account switch from owner to non-owner clears invite-code state, status banner, SnackBar, and ignores stale async responses',
    (t) async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => null,
      );
      addTearDown(() {
        binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final actorProvider = StateProvider<String>((ref) => BillFixtures.chi);
      t.view.physicalSize = const Size(480, 1150);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final router =
          createBillRouter(initialLocation: '/groups/${BillFixtures.groupId}');
      addTearDown(router.dispose);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      )..seedInviteCode(BillFixtures.groupId, code: 'EXMA7K9P');
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            billRouterProvider.overrideWithValue(router),
            billSessionProvider.overrideWith(
              (ref) => SessionState(
                mode: AppMode.authenticated,
                userId: ref.watch(actorProvider),
                displayName: 'Test',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));

      // Generate & copy as owner Chi
      await _tap(t, find.byKey(const Key('group-tab-members')));
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(find.text('EXMA7K9P'), findsOneWidget);
      await _tap(t, find.byKey(const Key('copy-invite-code-button')));

      // Switch to non-owner An: card, banner, SnackBar, and raw code must all vanish
      groupRepo.currentUserId = BillFixtures.an;
      container.read(actorProvider.notifier).state = BillFixtures.an;
      await t.pumpAndSettle();

      expect(find.byKey(const Key('group-invite-code-card')), findsNothing);
      expect(find.byKey(const Key('group-detail-status-banner')), findsNothing);
      expect(find.textContaining('EXMA7K9P'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);

      // Switch back to Chi, trigger in-flight invite-code fetch, then switch to An before response completes
      groupRepo.currentUserId = BillFixtures.chi;
      container.read(actorProvider.notifier).state = BillFixtures.chi;
      await t.pumpAndSettle();

      final completer = Completer<GroupInviteCodeDto>();
      groupRepo.pendingGenerateCompleter = completer;
      await t.ensureVisible(find.byKey(const Key('generate-invite-code-button')));
      await t.pump();
      await t.tap(find.byKey(const Key('generate-invite-code-button')));
      await t.pump();

      groupRepo.currentUserId = BillFixtures.an;
      container.read(actorProvider.notifier).state = BillFixtures.an;
      await t.pumpAndSettle();

      completer.complete(
        GroupInviteCodeDto(
          code: 'LATE8888',
          expiresAt: DateTime.now()
              .toUtc()
              .add(const Duration(days: 7))
              .toIso8601String(),
          groupId: BillFixtures.groupId,
        ),
      );
      await t.pumpAndSettle();

      expect(find.byKey(const Key('group-invite-code-card')), findsNothing);
      expect(find.byKey(const Key('group-detail-status-banner')), findsNothing);
      expect(find.textContaining('LATE8888'), findsNothing);
    },
  );

  testWidgets(
    'P1-2: join-by-code dialog opened by account A auto-dismisses on account switch and never enrolls account B',
    (t) async {
      final actorProvider = StateProvider<String>((ref) => BillFixtures.chi);
      t.view.physicalSize = const Size(480, 1150);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final router = createBillRouter(initialLocation: '/groups');
      addTearDown(router.dispose);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      )..seedInviteCode(BillFixtures.groupId, code: 'EXMA7K9P');
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            billRouterProvider.overrideWithValue(router),
            billSessionProvider.overrideWith(
              (ref) => SessionState(
                mode: AppMode.authenticated,
                userId: ref.watch(actorProvider),
                displayName: 'Test',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));

      await _tap(t, find.byKey(const Key('open-join-group-by-code')));
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        'EXMA7K9P',
      );
      await t.pumpAndSettle();

      // Switch session from Chi to Mai while dialog is open
      groupRepo.currentUserId = MockGroupRepository.maiId;
      container.read(actorProvider.notifier).state = MockGroupRepository.maiId;
      await t.pumpAndSettle();

      // Dialog must be dismissed and Mai must NOT be enrolled
      expect(find.byKey(const Key('join-group-by-code-dialog')), findsNothing);
      expect(groupRepo.joinCalls, isEmpty);
      expect((await groupRepo.listGroups()).data, isEmpty);
    },
  );

  test(
    'P1-2 & P1-3 & P2-1 & P2-4: RemoteGroupRepository guards active session, caches cold-cache joins, prunes revoked groups on 403/404, and rejects mismatched group responses',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      String? activeUser = MockGroupRepository.maiId;
      final repoMai = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
        activeUserId: () => activeUser,
      );

      final group1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      const group2 = GroupDetailDto(
        id: '01930000-0000-7000-8100-000000000088',
        name: 'Nhóm Du Lịch',
        ownerId: BillFixtures.chi,
        version: 1,
        createdAt: '2026-12-01T08:00:00Z',
        members: [
          GroupMemberDto(
            userId: BillFixtures.chi,
            displayName: 'Chi',
            email: 'chi@example.com',
            role: 'OWNER',
            joinedAt: '2026-12-01T08:00:00Z',
          ),
          GroupMemberDto(
            userId: MockGroupRepository.maiId,
            displayName: 'Mai',
            email: 'mai@example.com',
            role: 'MEMBER',
            joinedAt: '2026-12-02T08:00:00Z',
          ),
        ],
      );

      // P2-1: Cold-cache join (no prior listGroups call) persists to GROUP_LIST for offline selectors
      api.nextData = JoinGroupByCodeResultDto(
        groupId: group1.id,
        groupName: group1.name,
        role: 'MEMBER',
        alreadyMember: false,
        group: group1,
      ).toJson();
      await repoMai.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'cold-1');
      api.offline = true;
      final offlineAfterColdJoin = await repoMai.listGroups();
      expect(offlineAfterColdJoin.isFromStaleCache, isTrue);
      expect(offlineAfterColdJoin.data.map((g) => g.id), [group1.id]);

      // Add a second group online, then revoke group1 via 403 -> group1 pruned, group2 kept
      api.offline = false;
      api.nextData = {
        'items': [group1.toJson(), group2.toJson()],
      };
      expect((await repoMai.listGroups()).data.length, 2);

      api.nextThrow = const ApiError(
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'revoked',
      );
      await expectLater(repoMai.getGroup(group1.id), throwsA(isA<ApiError>()));
      api.offline = true;
      final offlineAfter403 = await repoMai.listGroups();
      expect(offlineAfter403.data.map((g) => g.id), [group2.id]);
      await expectLater(repoMai.getGroup(group1.id), throwsA(isA<ApiError>()));

      // Revoke remaining group2 via 404 -> offline GROUP_LIST becomes empty []
      api.offline = false;
      api.nextThrow = const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'not found',
      );
      await expectLater(repoMai.getGroup(group2.id), throwsA(isA<ApiError>()));
      api.offline = true;
      final offlineAfter404 = await repoMai.listGroups();
      expect(offlineAfter404.data, isEmpty);

      // P2-4: Reject mismatched groupId on getGroup, getOrCreateInviteCode, and joinGroupByCode
      api.offline = false;
      api.nextData = group2.toJson();
      await expectLater(
        repoMai.getGroup(group1.id),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
        ),
      );
      api.nextData = {
        'code': 'EXMA7K9P',
        'expires_at': '2027-01-05T10:00:00Z',
        'group_id': group2.id,
      };
      await expectLater(
        repoMai.getOrCreateInviteCode(group1.id, idempotencyKey: 'ic-bad'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
        ),
      );
      api.nextData = {
        'group_id': group1.id,
        'group_name': group1.name,
        'role': 'MEMBER',
        'already_member': false,
        'group': group2.toJson(),
      };
      await expectLater(
        repoMai.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'join-bad'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
        ),
      );

      // P1-2: Repository bound to Mai refuses mutations once active session switches to Chi (0 API calls)
      activeUser = BillFixtures.chi;
      final callsBefore = api.calls.length;
      await expectLater(
        repoMai.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'stale-sess'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
        ),
      );
      await expectLater(
        repoMai.getOrCreateInviteCode(group1.id, idempotencyKey: 'stale-ic'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
        ),
      );
      expect(api.calls.length, callsBefore);
    },
  );

  testWidgets(
    'P2-2: GroupDetailScreen loads group bills directly beyond 100 global bills and labels offline stale empty state accurately',
    (t) async {
      // Build 105 personal bills BEFORE the single group bill so an unfiltered limit=100 query would drop the group bill!
      final personalBills = List<BillDetail>.generate(105, (i) {
        final suffix = (i + 1).toString().padLeft(12, '0');
        final json = BillFixtures.h01.toJson()
          ..['id'] = '01930000-0000-7000-8999-$suffix'
          ..['title'] = 'Personal Bill #$i'
          ..['scope'] = 'PERSONAL'
          ..['group_id'] = null;
        return BillDetail.fromJson(json);
      });
      final billRepo = MockBillRepository(
        ownerId: BillFixtures.chi,
        fixtures: [...personalBills, BillFixtures.h01],
      );
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );

      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      // Group bill H01 MUST be visible even though >100 personal bills precede it
      expect(
        find.byKey(Key('group-bill-card-${BillFixtures.h01.id}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('group-bills-empty')), findsNothing);

      // Offline stale empty group bills must NOT claim the group has no bills
      final emptyOfflineBillRepo = MockBillRepository(
        ownerId: BillFixtures.chi,
        fixtures: const [],
        state: MockBillState.offline,
      );
      groupRepo.staleGetGroup = true;
      await _pumpApp(
        t,
        billRepo: emptyOfflineBillRepo,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );
      expect(
        find.text('Chưa có hóa đơn nhóm nào được lưu tạm ngoại tuyến.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Chưa có hóa đơn nào trong nhóm này'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'P2-3: Join-by-code preserves Idempotency-Key across equivalent normalized input and 503/408 errors, and resets on different code',
    (t) async {
      final billRepo = MockBillRepository(ownerId: MockGroupRepository.maiId);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: MockGroupRepository.maiId,
        currentDisplayName: 'Mai',
      )..seedInviteCode(BillFixtures.groupId, code: 'EXMA7K9P');

      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups',
        userId: MockGroupRepository.maiId,
        displayName: 'Mai',
      );

      await _tap(t, find.byKey(const Key('open-join-group-by-code')));

      // First attempt fails with gateway 503 -> key retained
      groupRepo.nextJoinError = const ApiError(
        statusCode: 503,
        code: 'SERVICE_UNAVAILABLE',
        message: 'Gateway timeout',
      );
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        'exma7k9p',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(groupRepo.joinCalls.length, 1);
      final firstKey = groupRepo.joinCalls.last.idempotencyKey;

      // Equivalent normalized edit (spaces + uppercase) followed by 408 -> SAME key retained
      groupRepo.nextJoinError = const ApiError(
        statusCode: 408,
        code: 'REQUEST_TIMEOUT',
        message: 'Timeout',
      );
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        '  EXMA 7k9p  ',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(groupRepo.joinCalls.length, 2);
      expect(groupRepo.joinCalls.last.idempotencyKey, firstKey);

      // Retry with same normalized code succeeds using SAME key
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(groupRepo.joinCalls.length, 3);
      expect(groupRepo.joinCalls.last.idempotencyKey, firstKey);

      // Returning and changing to a DIFFERENT code uses a NEW key
      await t.pageBack();
      await t.pumpAndSettle();
      await _tap(t, find.byKey(const Key('open-join-group-by-code')));
      groupRepo.nextJoinError = const ApiError(
        statusCode: 503,
        code: 'SERVICE_UNAVAILABLE',
        message: 'Retry',
      );
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        'EXMA7K9P',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      final secondSessionKey = groupRepo.joinCalls.last.idempotencyKey;
      await t.enterText(
        find.byKey(const Key('join-group-code-input')),
        'DIFF9999',
      );
      await _tap(t, find.byKey(const Key('submit-join-group-by-code')));
      expect(groupRepo.joinCalls.last.idempotencyKey, isNot(secondSessionKey));
    },
  );

  testWidgets(
    'P2-4: GroupDetailScreen rejects expired invite codes and prevents displaying or copying codes after expiry',
    (t) async {
      String? copiedText;
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      var fakeNow = DateTime.utc(2026, 12, 29, 10, 0);
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );

      t.view.physicalSize = const Size(480, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.authenticated,
                userId: BillFixtures.chi,
                displayName: 'Chi',
              ),
            ),
          ],
          child: MaterialApp(
            home: GroupDetailScreen(
              groupId: BillFixtures.groupId,
              nowProvider: () => fakeNow,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      await _tap(t, find.byKey(const Key('group-tab-members')));

      // 1) Already-expired code returned by backend is rejected and never rendered
      groupRepo.nextGenerateOverride = GroupInviteCodeDto(
        code: 'OLD12345',
        expiresAt:
            fakeNow.subtract(const Duration(seconds: 1)).toIso8601String(),
        groupId: BillFixtures.groupId,
      );
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(find.byKey(const Key('group-invite-code-value')), findsNothing);
      expect(find.byKey(const Key('copy-invite-code-button')), findsNothing);
      expect(find.textContaining('OLD12345'), findsNothing);

      // 2) Valid code is shown, then expires right before tapping copy -> clipboard NOT written and code hidden
      groupRepo.nextGenerateOverride = GroupInviteCodeDto(
        code: 'LIVE7788',
        expiresAt: fakeNow.add(const Duration(minutes: 5)).toIso8601String(),
        groupId: BillFixtures.groupId,
      );
      await _tap(t, find.byKey(const Key('generate-invite-code-button')));
      expect(find.text('LIVE7788'), findsOneWidget);

      // Advance clock past expiry without rebuilding yet, then tap copy
      fakeNow = fakeNow.add(const Duration(minutes: 6));
      await _tap(t, find.byKey(const Key('copy-invite-code-button')));

      expect(copiedText, isNull);
      expect(find.byKey(const Key('group-invite-code-value')), findsNothing);
      expect(find.byKey(const Key('copy-invite-code-button')), findsNothing);
      expect(find.textContaining('LIVE7788'), findsNothing);
    },
  );

  // --- Deterministic cache ordering & revocation provider refresh regressions ---

  test(
    'P1 Cache Ordering: delayed listGroups (older OR equal serverTime) after join never wipes newly joined group',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;

      for (final staleListTime in [
        DateTime.utc(2026, 12, 29, 10, 0), // T1 < T2
        DateTime.utc(2026, 12, 29, 10, 5), // T1 == T2 (protected by epoch)
      ]) {
        await cache.clearForUser(MockGroupRepository.maiId);
        final api = _FakeInviteApiClient();
        final repo = RemoteGroupRepository(
          api,
          cacheStore: cache,
          userId: MockGroupRepository.maiId,
        );
        final listCompleter = Completer<ApiResponse<Map<String, dynamic>>>();
        api.handler = (call) async {
          if (call.method == 'GET' && call.path == '/groups') {
            return listCompleter.future;
          }
          if (call.method == 'POST' && call.path == '/groups/join-by-code') {
            return ApiResponse(
              data: JoinGroupByCodeResultDto(
                groupId: g1.id,
                groupName: g1.name,
                role: 'MEMBER',
                alreadyMember: false,
                group: g1,
              ).toJson(),
              requestId: 'req_join',
              serverTime: DateTime.utc(2026, 12, 29, 10, 5),
            );
          }
          throw StateError('Unexpected ${call.method} ${call.path}');
        };

        final delayedList = repo.listGroups();
        await repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'k1');
        listCompleter.complete(
          ApiResponse(
            data: const {'items': []},
            requestId: 'req_old_list',
            serverTime: staleListTime,
          ),
        );
        await delayedList;

        api.handler = null;
        api.offline = true;
        final cached = await repo.listGroups();
        expect(cached.isFromStaleCache, isTrue);
        expect(cached.data.map((g) => g.id).toList(), [g1.id]);
      }
    },
  );

  test(
    'P1 Cache Ordering: delayed listGroups or getGroup(200) started before 403/404 revocation never restores revoked group (warm & cold cache), while post-revocation listGroups succeeds',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      const g2 = GroupDetailDto(
        id: '01930000-0000-7000-8100-000000000088',
        name: 'Nhóm Du Lịch',
        ownerId: BillFixtures.chi,
        version: 1,
        createdAt: '2026-12-01T08:00:00Z',
        members: [
          GroupMemberDto(
            userId: BillFixtures.chi,
            displayName: 'Chi',
            email: 'chi@example.com',
            role: 'OWNER',
            joinedAt: '2026-12-01T08:00:00Z',
          ),
        ],
      );

      for (final warmCache in [false, true]) {
        for (final status in [403, 404]) {
          await cache.clearForUser(BillFixtures.an);
          final api = _FakeInviteApiClient();
          final repo = RemoteGroupRepository(
            api,
            cacheStore: cache,
            userId: BillFixtures.an,
          );
          if (warmCache) {
            api.serverTime = DateTime.utc(2026, 12, 29, 9, 55);
            api.nextData = {
              'items': [g1.toJson(), g2.toJson()],
            };
            expect((await repo.listGroups()).data.length, 2);
          }

          final staleList = Completer<ApiResponse<Map<String, dynamic>>>();
          final staleDetail = Completer<ApiResponse<Map<String, dynamic>>>();
          var detailCallCount = 0;
          api.handler = (call) async {
            if (call.method == 'GET' && call.path == '/groups') {
              return staleList.future;
            }
            if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
              detailCallCount++;
              if (detailCallCount == 1) return staleDetail.future;
              throw ApiError(
                statusCode: status,
                code: status == 403 ? 'FORBIDDEN' : 'NOT_FOUND',
                message: 'revoked',
              );
            }
            throw StateError('Unexpected ${call.method} ${call.path}');
          };

          final inflightList = repo.listGroups();
          final inflightDetail = repo.getGroup(g1.id);
          await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));

          // Complete both stale responses AFTER revocation with newer serverTime
          staleList.complete(
            ApiResponse(
              data: {
                'items': [g1.toJson(), g2.toJson()],
              },
              requestId: 'stale_list',
              serverTime: DateTime.utc(2026, 12, 29, 10, 10),
            ),
          );
          staleDetail.complete(
            ApiResponse(
              data: g1.toJson(),
              requestId: 'stale_detail',
              serverTime: DateTime.utc(2026, 12, 29, 10, 10),
            ),
          );
          await inflightList;
          await inflightDetail;

          api.handler = null;
          api.offline = true;
          await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));
          if (warmCache) {
            expect(
              (await repo.listGroups()).data.map((g) => g.id).toList(),
              [g2.id],
            );
          } else {
            await expectLater(repo.listGroups(), throwsA(isA<ApiError>()));
          }

          // A fresh listGroups started AFTER revocation writes cleanly
          api.offline = false;
          api.serverTime = DateTime.utc(2026, 12, 29, 10, 15);
          api.nextData = {
            'items': [g2.toJson()],
          };
          expect((await repo.listGroups()).data.map((g) => g.id).toList(), [g2.id]);
        }
      }
    },
  );

  test(
    'P1 Cache Ordering: out-of-order listGroups and delayed join never overwrite newer cache or promote timestamps',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final t2 = DateTime.utc(2026, 12, 29, 10, 10);

      // 1) Overlapping listGroups: T2 completes first ([]), T1 completes second ([G1]) -> stays [] with fetched_at == T2
      final listT1 = Completer<ApiResponse<Map<String, dynamic>>>();
      final listT2 = Completer<ApiResponse<Map<String, dynamic>>>();
      var listCalls = 0;
      api.handler = (call) async {
        if (call.method == 'GET' && call.path == '/groups') {
          listCalls++;
          return listCalls == 1 ? listT1.future : listT2.future;
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };
      final f1 = repo.listGroups();
      final f2 = repo.listGroups();
      listT2.complete(
        ApiResponse(data: const {'items': []}, requestId: 't2', serverTime: t2),
      );
      await f2;
      listT1.complete(
        ApiResponse(
          data: {
            'items': [g1.toJson()],
          },
          requestId: 't1',
          serverTime: t1,
        ),
      );
      await f1;

      final rowAfterLists = await cache.get(
        userId: MockGroupRepository.maiId,
        entityType: 'GROUP_LIST',
        entityId: 'my_groups',
      );
      expect(rowAfterLists?['fetched_at'], t2);
      expect((rowAfterLists?['payload'] as Map)['items'], isEmpty);

      // 2) Delayed join with T1 < T2 does not resurrect G1 into newer GROUP_LIST(T2, [])
      api.handler = (call) async {
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return ApiResponse(
            data: JoinGroupByCodeResultDto(
              groupId: g1.id,
              groupName: g1.name,
              role: 'MEMBER',
              alreadyMember: false,
              group: g1,
            ).toJson(),
            requestId: 'old_join',
            serverTime: t1,
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };
      await repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'old-join');
      api.handler = null;
      api.offline = true;
      expect((await repo.listGroups()).data, isEmpty);
    },
  );

  test(
    'P1 Revocation Provider Refresh & Defense-in-depth: groupDetailProvider 403/404 invalidates groupsListProvider/billGroupsProvider/groupBillsProvider and stale repo rejects writes/reads',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      var revoked = false;
      var revokeStatus = 403;
      String? activeUser = BillFixtures.an;
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.an,
        activeUserId: () => activeUser,
      );
      api.handler = (call) async {
        if (call.method == 'GET' && call.path == '/groups') {
          return ApiResponse(
            data: {
              'items': revoked ? [] : [g1.toJson()],
            },
            requestId: 'req_list',
            serverTime: DateTime.utc(2026, 12, 29, 10, revoked ? 5 : 0),
          );
        }
        if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
          if (revoked) {
            throw ApiError(
              statusCode: revokeStatus,
              code: revokeStatus == 403 ? 'FORBIDDEN' : 'NOT_FOUND',
              message: 'revoked',
            );
          }
          return ApiResponse(
            data: g1.toJson(),
            requestId: 'req_detail',
            serverTime: DateTime.utc(2026, 12, 29, 10, 0),
          );
        }
        return ApiResponse(
          data: g1.toJson(),
          requestId: 'req_other',
          serverTime: DateTime.utc(2026, 12, 29, 10, 0),
        );
      };

      final container = ProviderContainer(
        overrides: [
          groupRepositoryProvider.overrideWithValue(repo),
          billRepositoryProvider
              .overrideWithValue(MockBillRepository(ownerId: BillFixtures.an)),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final subGroups = container.listen(groupsListProvider, (_, __) {});
      addTearDown(subGroups.close);
      expect((await container.read(groupsListProvider.future)).data.length, 1);
      expect(container.read(billGroupsProvider).length, 1);

      revoked = true;
      revokeStatus = 403;
      await expectLater(
        container.read(groupDetailProvider(g1.id).future),
        throwsA(isA<ApiError>()),
      );
      expect((await container.read(groupsListProvider.future)).data, isEmpty);
      expect(container.read(billGroupsProvider), isEmpty);

      // Re-seed and verify 404 also refreshes groupsListProvider
      revoked = false;
      container.invalidate(groupsListProvider);
      expect((await container.read(groupsListProvider.future)).data.length, 1);
      revoked = true;
      revokeStatus = 404;
      await expectLater(
        container.read(groupDetailProvider(g1.id).future),
        throwsA(isA<ApiError>()),
      );
      expect((await container.read(groupsListProvider.future)).data, isEmpty);

      // Defense-in-depth: stale repo refuses mutations & post-await read cache writes after session switch
      activeUser = BillFixtures.chi;
      final callsBefore = api.calls.length;
      await expectLater(
        repo.createGroup(name: 'Blocked', idempotencyKey: 'k1'),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED')),
      );
      await expectLater(
        repo.updateGroup(g1.id, expectedVersion: 1, name: 'X', idempotencyKey: 'k2'),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED')),
      );
      await expectLater(
        repo.inviteMember(g1.id, email: 'a@b.com', idempotencyKey: 'k3'),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED')),
      );
      await expectLater(
        repo.respondInvitation('inv-1', action: 'ACCEPT', idempotencyKey: 'k4'),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED')),
      );
      expect(api.calls.length, callsBefore);
    },
  );

  // --- P1 Bidirectional join/revocation cache race regressions ---

  test(
    'P1 Race 1: delayed GET /groups/:id 403 does not evict membership after a newer successful joinGroupByCode',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final t2 = DateTime.utc(2026, 12, 29, 10, 5);
      final delayedGet = Completer<ApiResponse<Map<String, dynamic>>>();
      api.handler = (call) async {
        if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
          return delayedGet.future;
        }
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return ApiResponse(
            data: JoinGroupByCodeResultDto(
              groupId: g1.id,
              groupName: g1.name,
              role: 'MEMBER',
              alreadyMember: false,
              group: g1,
            ).toJson(),
            requestId: 'join_ok',
            serverTime: t1,
          );
        }
        if (call.method == 'GET' && call.path == '/groups') {
          return ApiResponse(
            data: {
              'items': [g1.toJson()],
            },
            requestId: 'reconcile_groups',
            serverTime: t2,
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };

      final staleGetFuture = repo.getGroup(g1.id);
      await repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'race-1-join');

      delayedGet.completeError(
        const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: 'revoked earlier',
        ),
      );
      await expectLater(staleGetFuture, throwsA(isA<ApiError>()));

      api.handler = null;
      api.offline = true;
      final offlineList = await repo.listGroups();
      expect(offlineList.isFromStaleCache, isTrue);
      expect(offlineList.data.map((g) => g.id).toList(), [g1.id]);
      final offlineGroup = await repo.getGroup(g1.id);
      expect(offlineGroup.isFromStaleCache, isTrue);
      expect(offlineGroup.data.id, g1.id);
    },
  );

  test(
    'P1 Race 2: delayed successful joinGroupByCode does not restore membership after a newer authoritative 403 revocation',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t0 = DateTime.utc(2026, 12, 29, 9, 55);
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final t2 = DateTime.utc(2026, 12, 29, 10, 5);
      final delayedJoin = Completer<ApiResponse<Map<String, dynamic>>>();
      api.handler = (call) async {
        if (call.method == 'GET' && call.path == '/groups') {
          return ApiResponse(
            data: const {'items': []},
            requestId: 'reconcile_empty',
            serverTime: t2,
          );
        }
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return delayedJoin.future;
        }
        if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
          throw const ApiError(
            statusCode: 403,
            code: 'FORBIDDEN',
            message: 'revoked',
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };

      // Seed warm cache at T0 containing G1
      await cache.putGroupListSnapshot(
        userId: MockGroupRepository.maiId,
        groups: [g1.toJson()],
        fetchedAt: t0,
        expectedEpoch: 0,
      );

      final staleJoinFuture =
          repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'race-2-join');
      await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));

      // Delayed join resolves with T1 >= T0 after authoritative 403 revocation
      delayedJoin.complete(
        ApiResponse(
          data: JoinGroupByCodeResultDto(
            groupId: g1.id,
            groupName: g1.name,
            role: 'MEMBER',
            alreadyMember: false,
            group: g1,
          ).toJson(),
          requestId: 'stale_join_ok',
          serverTime: t1,
        ),
      );
      await staleJoinFuture;

      api.handler = null;
      api.offline = true;
      expect((await repo.listGroups()).data, isEmpty);
      await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));
    },
  );

  test(
    'P1 Race 1b: delayed GET /groups/:id 404 after newer join keeps group intact when reconciliation is offline',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final delayedGet = Completer<ApiResponse<Map<String, dynamic>>>();
      api.handler = (call) async {
        if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
          return delayedGet.future;
        }
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return ApiResponse(
            data: JoinGroupByCodeResultDto(
              groupId: g1.id,
              groupName: g1.name,
              role: 'MEMBER',
              alreadyMember: false,
              group: g1,
            ).toJson(),
            requestId: 'join_ok',
            serverTime: t1,
          );
        }
        if (call.method == 'GET' && call.path == '/groups') {
          throw const ApiError(
            code: 'NETWORK_ERROR',
            message: 'offline during reconcile',
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };

      final staleGetFuture = repo.getGroup(g1.id);
      await repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'race-1b');

      delayedGet.completeError(
        const ApiError(
          statusCode: 404,
          code: 'NOT_FOUND',
          message: 'stale not found',
        ),
      );
      await expectLater(staleGetFuture, throwsA(isA<ApiError>()));

      api.handler = null;
      api.offline = true;
      expect((await repo.listGroups()).data.map((g) => g.id).toList(), [g1.id]);
      expect((await repo.getGroup(g1.id)).data.id, g1.id);
    },
  );

  test(
    'P1 Race 1c: delayed GET /groups/:id 403 after newer join reconciles empty server list and atomically evicts GROUP and bills',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final t2 = DateTime.utc(2026, 12, 29, 10, 5);
      final delayedGet = Completer<ApiResponse<Map<String, dynamic>>>();
      api.handler = (call) async {
        if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
          return delayedGet.future;
        }
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return ApiResponse(
            data: JoinGroupByCodeResultDto(
              groupId: g1.id,
              groupName: g1.name,
              role: 'MEMBER',
              alreadyMember: false,
              group: g1,
            ).toJson(),
            requestId: 'join_ok',
            serverTime: t1,
          );
        }
        if (call.method == 'GET' && call.path == '/groups') {
          return ApiResponse(
            data: const {'items': []},
            requestId: 'reconcile_revoked',
            serverTime: t2,
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };

      final staleGetFuture = repo.getGroup(g1.id);
      await repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'race-1c');
      // Seed cached group bill to prove atomic bill eviction on reconciliation
      final scopedListKey = '{"group_id":"${g1.id}"}';
      await cache.put(
        userId: MockGroupRepository.maiId,
        entityType: 'BILL_LIST',
        entityId: scopedListKey,
        payload: {
          'items': [
            {'id': 'b-1', 'group_id': g1.id},
          ],
        },
        version: 1,
        fetchedAt: t1,
      );
      await cache.put(
        userId: MockGroupRepository.maiId,
        entityType: 'BILL_LIST',
        entityId: '{"scope":"ALL"}',
        payload: {
          'items': [
            {'id': 'b-1', 'group_id': g1.id},
            {'id': 'b-other', 'group_id': 'other-group'},
          ],
        },
        version: 1,
        fetchedAt: t1,
      );
      await cache.put(
        userId: MockGroupRepository.maiId,
        entityType: 'BILL',
        entityId: 'b-1',
        payload: {'id': 'b-1', 'group_id': g1.id},
        version: 1,
        fetchedAt: t1,
      );

      delayedGet.completeError(
        const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: 'stale forbidden',
        ),
      );
      await expectLater(staleGetFuture, throwsA(isA<ApiError>()));

      api.handler = null;
      api.offline = true;
      expect((await repo.listGroups()).data, isEmpty);
      await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));
      expect(
        await cache.get(
          userId: MockGroupRepository.maiId,
          entityType: 'BILL_LIST',
          entityId: scopedListKey,
        ),
        isNull,
      );
      final mixedList = await cache.get(
        userId: MockGroupRepository.maiId,
        entityType: 'BILL_LIST',
        entityId: '{"scope":"ALL"}',
      );
      expect(
        ((mixedList?['payload'] as Map)['items'] as List)
            .map((e) => (e as Map)['id'])
            .toList(),
        ['b-other'],
      );
      expect(
        await cache.get(
          userId: MockGroupRepository.maiId,
          entityType: 'BILL',
          entityId: 'b-1',
        ),
        isNull,
      );
    },
  );

  test(
    'P1 Race 2b: delayed joinGroupByCode after newer leaveGroup keeps membership evicted when reconciliation is offline',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t0 = DateTime.utc(2026, 12, 29, 9, 55);
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final delayedJoin = Completer<ApiResponse<Map<String, dynamic>>>();
      api.handler = (call) async {
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return delayedJoin.future;
        }
        if (call.method == 'POST' && call.path == '/groups/${g1.id}/leave') {
          return ApiResponse(
            data: const {'ok': true},
            requestId: 'leave_ok',
            serverTime: t1,
          );
        }
        if (call.method == 'GET' && call.path == '/groups') {
          throw const ApiError(
            code: 'NETWORK_ERROR',
            message: 'offline during reconcile',
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };

      await cache.putGroupListSnapshot(
        userId: MockGroupRepository.maiId,
        groups: [g1.toJson()],
        fetchedAt: t0,
        expectedEpoch: 0,
      );

      final staleJoinFuture =
          repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'race-2b');
      await repo.leaveGroup(g1.id, idempotencyKey: 'leave-2b');

      delayedJoin.complete(
        ApiResponse(
          data: JoinGroupByCodeResultDto(
            groupId: g1.id,
            groupName: g1.name,
            role: 'MEMBER',
            alreadyMember: false,
            group: g1,
          ).toJson(),
          requestId: 'stale_join_ok',
          serverTime: t1,
        ),
      );
      await staleJoinFuture;

      api.handler = null;
      api.offline = true;
      expect((await repo.listGroups()).data, isEmpty);
      await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));
    },
  );

  test(
    'P1 Race 2c: delayed joinGroupByCode after newer 404 reconciles authoritative server membership when user was re-enrolled',
    () async {
      final db = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _FakeInviteApiClient();
      final repo = RemoteGroupRepository(
        api,
        cacheStore: cache,
        userId: MockGroupRepository.maiId,
      );
      final g1 = (await MockGroupRepository().getGroup(BillFixtures.groupId)).data;
      final t1 = DateTime.utc(2026, 12, 29, 10, 0);
      final t2 = DateTime.utc(2026, 12, 29, 10, 5);
      final delayedJoin = Completer<ApiResponse<Map<String, dynamic>>>();
      api.handler = (call) async {
        if (call.method == 'POST' && call.path == '/groups/join-by-code') {
          return delayedJoin.future;
        }
        if (call.method == 'GET' && call.path == '/groups/${g1.id}') {
          throw const ApiError(
            statusCode: 404,
            code: 'NOT_FOUND',
            message: 'revoked',
          );
        }
        if (call.method == 'GET' && call.path == '/groups') {
          return ApiResponse(
            data: {
              'items': [g1.toJson()],
            },
            requestId: 'reconcile_reenrolled',
            serverTime: t2,
          );
        }
        throw StateError('Unexpected ${call.method} ${call.path}');
      };

      final staleJoinFuture =
          repo.joinGroupByCode(code: 'EXMA7K9P', idempotencyKey: 'race-2c');
      await expectLater(repo.getGroup(g1.id), throwsA(isA<ApiError>()));

      delayedJoin.complete(
        ApiResponse(
          data: JoinGroupByCodeResultDto(
            groupId: g1.id,
            groupName: g1.name,
            role: 'MEMBER',
            alreadyMember: false,
            group: g1,
          ).toJson(),
          requestId: 'stale_join_ok',
          serverTime: t1,
        ),
      );
      await staleJoinFuture;

      api.handler = null;
      api.offline = true;
      expect((await repo.listGroups()).data.map((g) => g.id).toList(), [g1.id]);
      expect((await repo.getGroup(g1.id)).data.id, g1.id);
    },
  );

  // --- P2 Group bills refresh regressions ---

  testWidgets(
    'P2 Group Bills Refresh: creating a group bill via group-create-bill refreshes groupBillsProvider on return',
    (t) async {
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );

      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      await _tap(t, find.byKey(const Key('group-create-bill')));
      await billRepo.createDraft(
        CreateBillInput(
          title: 'Trà sữa chiều',
          purchaseDate: '2026-12-29',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Trà sữa',
              unit: 'ly',
              unitPriceVnd: 35000,
              quantity: ExactQuantity.parse('2'),
              beneficiaryIds: const [BillFixtures.chi, BillFixtures.an],
            ),
          ],
        ),
        idempotencyKey: 'idem-p2-new-group-bill',
      );
      await t.pageBack();
      await t.pumpAndSettle();

      expect(find.text('Trà sữa chiều'), findsOneWidget);
    },
  );

  testWidgets(
    'P2 Group Bills Refresh: mutating/trashing a group bill and returning to GroupDetailScreen updates the list immediately',
    (t) async {
      final billRepo = MockBillRepository(ownerId: BillFixtures.chi);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      );
      final created = await billRepo.createDraft(
        CreateBillInput(
          title: 'Bánh mì sáng',
          purchaseDate: '2026-12-29',
          scope: 'GROUP',
          groupId: BillFixtures.groupId,
          items: [
            BillItemInput(
              name: 'Bánh mì',
              unit: 'ổ',
              unitPriceVnd: 25000,
              quantity: ExactQuantity.parse('2'),
              beneficiaryIds: const [BillFixtures.chi, BillFixtures.an],
            ),
          ],
        ),
        idempotencyKey: 'idem-p2-trash-bill',
      );

      await _pumpApp(
        t,
        billRepo: billRepo,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );
      expect(find.byKey(Key('group-bill-card-${created.id}')), findsOneWidget);

      await _tap(t, find.byKey(Key('group-bill-card-${created.id}')));
      await billRepo.trashDraft(
        created.id,
        expectedVersion: created.version,
        idempotencyKey: 'idem-p2-do-trash',
      );
      await t.pageBack();
      await t.pumpAndSettle();

      expect(find.byKey(Key('group-bill-card-${created.id}')), findsNothing);
    },
  );

  testWidgets(
    'P2 Group Bills Refresh: returning while offline preserves stale-cache notice and cached group bills',
    (t) async {
      final baseBills = MockBillRepository(ownerId: BillFixtures.chi);
      final staleBills = _StaleBillListWrapper(baseBills);
      final groupRepo = _TrackingGroupRepository(
        currentUserId: BillFixtures.chi,
        currentDisplayName: 'Chi',
      )..staleGetGroup = true;

      await _pumpApp(
        t,
        billRepo: staleBills,
        groupRepo: groupRepo,
        location: '/groups/${BillFixtures.groupId}',
        userId: BillFixtures.chi,
        displayName: 'Chi',
      );

      expect(find.byKey(const Key('group-bills-stale-notice')), findsOneWidget);
      expect(
        find.byKey(Key('group-bill-card-${BillFixtures.h01.id}')),
        findsOneWidget,
      );

      await _tap(t, find.byKey(Key('group-bill-card-${BillFixtures.h01.id}')));
      await t.pageBack();
      await t.pumpAndSettle();

      expect(find.byKey(const Key('group-bills-stale-notice')), findsOneWidget);
      expect(
        find.byKey(Key('group-bill-card-${BillFixtures.h01.id}')),
        findsOneWidget,
      );
    },
  );

  group('FE-K1 P0 post-await session guards', () {
    Map<String, dynamic> groupJson({
      String id = BillFixtures.groupId,
      String name = 'Nhà chung',
      String ownerId = BillFixtures.chi,
    }) =>
        <String, dynamic>{
          'id': id,
          'name': name,
          'description': 'Mô tả',
          'owner_id': ownerId,
          'is_archived': false,
          'version': 1,
          'members': [
            {
              'user_id': BillFixtures.chi,
              'display_name': 'Chi',
              'role': 'OWNER',
              'joined_at': '2026-12-01T00:00:00Z',
            },
            {
              'user_id': BillFixtures.an,
              'display_name': 'An',
              'role': 'MEMBER',
              'joined_at': '2026-12-01T00:00:00Z',
            },
          ],
          'pending_invitations': const <Map<String, dynamic>>[],
          'created_at': '2026-12-01T00:00:00Z',
          'updated_at': '2026-12-01T00:00:00Z',
        };

    test(
      'joinGroupByCode throws SESSION_CHANGED with 0 HTTP calls when account switches during readGroupCacheEpoch',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final epochStarted = Completer<void>();
        final epochGate = Completer<void>();
        final cache = _GatedCacheStore(
          db,
          onGet: (entityType, entityId) async {
            if (entityType == 'GROUP_LIST_EPOCH') {
              if (!epochStarted.isCompleted) epochStarted.complete();
              await epochGate.future;
            }
          },
        );
        var activeUser = BillFixtures.an;
        final api = _FakeInviteApiClient()
          ..nextData = {
            'group_id': BillFixtures.groupId,
            'already_member': false,
            'group': groupJson(),
          };
        final repo = RemoteGroupRepository(
          api,
          cacheStore: cache,
          userId: BillFixtures.an,
          activeUserId: () => activeUser,
        );

        final future = repo.joinGroupByCode(
          code: 'EXMA7K9P',
          idempotencyKey: 'idem-join-switch',
        );
        await epochStarted.future;
        activeUser = BillFixtures.binh;
        epochGate.complete();

        await expectLater(
          future,
          throwsA(
            isA<ApiError>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        expect(api.calls, isEmpty);
      },
    );

    test(
      'leaveGroup throws SESSION_CHANGED with 0 HTTP calls when account switches during readGroupCacheEpoch',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final epochStarted = Completer<void>();
        final epochGate = Completer<void>();
        final cache = _GatedCacheStore(
          db,
          onGet: (entityType, entityId) async {
            if (entityType == 'GROUP_LIST_EPOCH') {
              if (!epochStarted.isCompleted) epochStarted.complete();
              await epochGate.future;
            }
          },
        );
        var activeUser = BillFixtures.an;
        final api = _FakeInviteApiClient();
        final repo = RemoteGroupRepository(
          api,
          cacheStore: cache,
          userId: BillFixtures.an,
          activeUserId: () => activeUser,
        );

        final future = repo.leaveGroup(
          BillFixtures.groupId,
          idempotencyKey: 'idem-leave-switch',
        );
        await epochStarted.future;
        activeUser = BillFixtures.binh;
        epochGate.complete();

        await expectLater(
          future,
          throwsA(
            isA<ApiError>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        expect(api.calls, isEmpty);
      },
    );

    test(
      'removeMember throws SESSION_CHANGED with 0 HTTP calls when account switches during readGroupCacheEpoch',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final epochStarted = Completer<void>();
        final epochGate = Completer<void>();
        final cache = _GatedCacheStore(
          db,
          onGet: (entityType, entityId) async {
            if (entityType == 'GROUP_LIST_EPOCH') {
              if (!epochStarted.isCompleted) epochStarted.complete();
              await epochGate.future;
            }
          },
        );
        var activeUser = BillFixtures.chi;
        final api = _FakeInviteApiClient();
        final repo = RemoteGroupRepository(
          api,
          cacheStore: cache,
          userId: BillFixtures.chi,
          activeUserId: () => activeUser,
        );

        final future = repo.removeMember(
          BillFixtures.groupId,
          BillFixtures.an,
          idempotencyKey: 'idem-remove-switch',
        );
        await epochStarted.future;
        activeUser = BillFixtures.binh;
        epochGate.complete();

        await expectLater(
          future,
          throwsA(
            isA<ApiError>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        expect(api.calls, isEmpty);
      },
    );

    test(
      'getOrCreateInviteCode throws SESSION_CHANGED with 0 HTTP calls when account switches during readGroupCacheEpoch',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final epochStarted = Completer<void>();
        final epochGate = Completer<void>();
        final cache = _GatedCacheStore(
          db,
          onGet: (entityType, entityId) async {
            if (entityType == 'GROUP_LIST_EPOCH') {
              if (!epochStarted.isCompleted) epochStarted.complete();
              await epochGate.future;
            }
          },
        );
        var activeUser = BillFixtures.chi;
        final api = _FakeInviteApiClient()
          ..nextData = {
            'code': 'EXMA7K9P',
            'expires_at': '2027-01-05T10:00:00Z',
            'group_id': BillFixtures.groupId,
          };
        final repo = RemoteGroupRepository(
          api,
          cacheStore: cache,
          userId: BillFixtures.chi,
          activeUserId: () => activeUser,
        );

        final future = repo.getOrCreateInviteCode(
          BillFixtures.groupId,
          idempotencyKey: 'idem-ic-switch',
        );
        await epochStarted.future;
        activeUser = BillFixtures.binh;
        epochGate.complete();

        await expectLater(
          future,
          throwsA(
            isA<ApiError>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        expect(api.calls, isEmpty);
      },
    );

    test(
      'listGroups throws SESSION_CHANGED on account switch during readGroupCacheEpoch and offline cache read',
      () async {
        // (a) Suspend during readGroupCacheEpoch
        {
          final db = ExmaLocalDb(
            factory: databaseFactoryFfi,
            customPath: inMemoryDatabasePath,
          );
          addTearDown(db.close);
          final epochStarted = Completer<void>();
          final epochGate = Completer<void>();
          final cache = _GatedCacheStore(
            db,
            onGet: (entityType, entityId) async {
              if (entityType == 'GROUP_LIST_EPOCH') {
                if (!epochStarted.isCompleted) epochStarted.complete();
                await epochGate.future;
              }
            },
          );
          var activeUser = BillFixtures.an;
          final api = _FakeInviteApiClient()
            ..nextData = {'items': [groupJson()]};
          final repo = RemoteGroupRepository(
            api,
            cacheStore: cache,
            userId: BillFixtures.an,
            activeUserId: () => activeUser,
          );

          final future = repo.listGroups();
          await epochStarted.future;
          activeUser = BillFixtures.binh;
          epochGate.complete();

          await expectLater(
            future,
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
          expect(api.calls, isEmpty);
        }

        // (b) Suspend during offline fallback cache.get('GROUP_LIST')
        {
          final db = ExmaLocalDb(
            factory: databaseFactoryFfi,
            customPath: inMemoryDatabasePath,
          );
          addTearDown(db.close);
          final seedCache = AccountReadCacheStore(db);
          await seedCache.putGroupListSnapshot(
            userId: BillFixtures.an,
            groups: [groupJson()],
            fetchedAt: DateTime.utc(2026, 12, 29, 9, 0),
            expectedEpoch: 0,
          );
          final getStarted = Completer<void>();
          final getGate = Completer<void>();
          final cache = _GatedCacheStore(
            db,
            onGet: (entityType, entityId) async {
              if (entityType == 'GROUP_LIST') {
                if (!getStarted.isCompleted) getStarted.complete();
                await getGate.future;
              }
            },
          );
          var activeUser = BillFixtures.an;
          final api = _FakeInviteApiClient()..offline = true;
          final repo = RemoteGroupRepository(
            api,
            cacheStore: cache,
            userId: BillFixtures.an,
            activeUserId: () => activeUser,
          );

          final future = repo.listGroups();
          await getStarted.future;
          activeUser = BillFixtures.binh;
          getGate.complete();

          await expectLater(
            future,
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
        }
      },
    );

    test(
      'getGroup throws SESSION_CHANGED on account switch during readGroupCacheEpoch and offline cache read',
      () async {
        // (a) Suspend during readGroupCacheEpoch
        {
          final db = ExmaLocalDb(
            factory: databaseFactoryFfi,
            customPath: inMemoryDatabasePath,
          );
          addTearDown(db.close);
          final epochStarted = Completer<void>();
          final epochGate = Completer<void>();
          final cache = _GatedCacheStore(
            db,
            onGet: (entityType, entityId) async {
              if (entityType == 'GROUP_LIST_EPOCH') {
                if (!epochStarted.isCompleted) epochStarted.complete();
                await epochGate.future;
              }
            },
          );
          var activeUser = BillFixtures.an;
          final api = _FakeInviteApiClient()..nextData = groupJson();
          final repo = RemoteGroupRepository(
            api,
            cacheStore: cache,
            userId: BillFixtures.an,
            activeUserId: () => activeUser,
          );

          final future = repo.getGroup(BillFixtures.groupId);
          await epochStarted.future;
          activeUser = BillFixtures.binh;
          epochGate.complete();

          await expectLater(
            future,
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
          expect(api.calls, isEmpty);
        }

        // (b) Suspend during offline fallback cache.get('GROUP')
        {
          final db = ExmaLocalDb(
            factory: databaseFactoryFfi,
            customPath: inMemoryDatabasePath,
          );
          addTearDown(db.close);
          final seedCache = AccountReadCacheStore(db);
          await seedCache.putGroupSnapshot(
            userId: BillFixtures.an,
            groupJson: groupJson(),
            fetchedAt: DateTime.utc(2026, 12, 29, 9, 0),
            expectedEpoch: 0,
          );
          final getStarted = Completer<void>();
          final getGate = Completer<void>();
          final cache = _GatedCacheStore(
            db,
            onGet: (entityType, entityId) async {
              if (entityType == 'GROUP') {
                if (!getStarted.isCompleted) getStarted.complete();
                await getGate.future;
              }
            },
          );
          var activeUser = BillFixtures.an;
          final api = _FakeInviteApiClient()..offline = true;
          final repo = RemoteGroupRepository(
            api,
            cacheStore: cache,
            userId: BillFixtures.an,
            activeUserId: () => activeUser,
          );

          final future = repo.getGroup(BillFixtures.groupId);
          await getStarted.future;
          activeUser = BillFixtures.binh;
          getGate.complete();

          await expectLater(
            future,
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
        }
      },
    );

    test(
      'ambiguous-race reconciliation does not call GET /groups when account switches during readGroupCacheEpoch',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final rawCache = AccountReadCacheStore(db);
        var epochReadCount = 0;
        final reconcileEpochStarted = Completer<void>();
        final reconcileEpochGate = Completer<void>();
        final cache = _GatedCacheStore(
          db,
          onGet: (entityType, entityId) async {
            if (entityType == 'GROUP_LIST_EPOCH') {
              epochReadCount++;
              if (epochReadCount == 2) {
                if (!reconcileEpochStarted.isCompleted) {
                  reconcileEpochStarted.complete();
                }
                await reconcileEpochGate.future;
              }
            }
          },
        );
        var activeUser = BillFixtures.an;
        final api = _FakeInviteApiClient();
        api.handler = (call) async {
          if (call.method == 'POST' && call.path == '/groups/join-by-code') {
            // Simulate concurrent cache epoch bump before join completes so
            // upsertJoinedGroupCache returns false and triggers reconcile.
            await rawCache.evictGroupMembershipCache(
              userId: BillFixtures.an,
              groupId: BillFixtures.groupId,
              pruneGroupList: true,
              includeBills: true,
            );
            return ApiResponse(
              data: {
                'group_id': BillFixtures.groupId,
                'already_member': false,
                'group': groupJson(),
              },
              requestId: 'req_join',
              serverTime: DateTime.utc(2026, 12, 30, 9, 0),
            );
          }
          return ApiResponse(
            data: {'items': [groupJson()]},
            requestId: 'req_reconcile',
            serverTime: DateTime.utc(2026, 12, 30, 9, 1),
          );
        };
        final repo = RemoteGroupRepository(
          api,
          cacheStore: cache,
          userId: BillFixtures.an,
          activeUserId: () => activeUser,
        );

        final future = repo.joinGroupByCode(
          code: 'EXMA7K9P',
          idempotencyKey: 'idem-reconcile-switch',
        );
        await reconcileEpochStarted.future;
        activeUser = BillFixtures.binh;
        reconcileEpochGate.complete();

        await expectLater(
          future,
          throwsA(
            isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        expect(
          api.calls.where((c) => c.method == 'GET' && c.path == '/groups'),
          isEmpty,
        );
      },
    );

    test(
      'leaveGroup and removeMember throw SESSION_CHANGED when account switches during HTTP call without evicting cache',
      () async {
        for (final op in ['leave', 'remove']) {
          final db = ExmaLocalDb(
            factory: databaseFactoryFfi,
            customPath: inMemoryDatabasePath,
          );
          addTearDown(db.close);
          final cache = AccountReadCacheStore(db);
          await cache.putGroupListSnapshot(
            userId: BillFixtures.an,
            groups: [groupJson()],
            fetchedAt: DateTime.utc(2026, 12, 29, 9, 0),
            expectedEpoch: 0,
          );
          final httpStarted = Completer<void>();
          final httpGate = Completer<void>();
          var activeUser = BillFixtures.an;
          final api = _FakeInviteApiClient();
          api.handler = (call) async {
            if (!httpStarted.isCompleted) httpStarted.complete();
            await httpGate.future;
            return ApiResponse(
              data: const {},
              requestId: 'req_$op',
              serverTime: DateTime.utc(2026, 12, 30, 9, 2),
            );
          };
          final repo = RemoteGroupRepository(
            api,
            cacheStore: cache,
            userId: BillFixtures.an,
            activeUserId: () => activeUser,
          );

          final future = op == 'leave'
              ? repo.leaveGroup(
                  BillFixtures.groupId,
                  idempotencyKey: 'idem-$op-post-http',
                )
              : repo.removeMember(
                  BillFixtures.groupId,
                  BillFixtures.an,
                  idempotencyKey: 'idem-$op-post-http',
                );
          await httpStarted.future;
          activeUser = BillFixtures.binh;
          httpGate.complete();

          await expectLater(
            future,
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
          // Account A's cached list must remain untouched because mutation
          // completed after session switch.
          final cachedList = await cache.get(
            userId: BillFixtures.an,
            entityType: 'GROUP_LIST',
            entityId: 'my_groups',
          );
          expect(cachedList, isNotNull);
        }
      },
    );

    testWidgets(
      'GroupCreateScreen ignores delayed createGroup completion after account switch',
      (t) async {
        final createStarted = Completer<void>();
        final createGate = Completer<GroupDetailDto>();
        final groupRepo = _GatedCreateGroupRepository(
          currentUserId: BillFixtures.an,
          currentDisplayName: 'An',
          onCreate: () {
            if (!createStarted.isCompleted) createStarted.complete();
            return createGate.future;
          },
        );
        final billRepo = MockBillRepository(ownerId: BillFixtures.an);
        final router = createBillRouter(initialLocation: '/groups/new');
        addTearDown(router.dispose);
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );

        await t.pumpWidget(
          ProviderScope(
            overrides: [
              billRepositoryProvider.overrideWithValue(billRepo),
              groupRepositoryProvider.overrideWithValue(groupRepo),
              billRouterProvider.overrideWithValue(router),
              sessionProvider.overrideWith((_) => sessionNotifier),
            ],
            child: const BillsApp(),
          ),
        );
        await t.pumpAndSettle();

        await t.enterText(
          find.byKey(const Key('group-name-field')),
          'Nhóm của An',
        );
        await t.tap(find.byKey(const Key('submit-create-group')));
        await t.pump();
        await createStarted.future;

        // Switch session to Binh before An's createGroup finishes.
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.binh,
            displayName: 'Bình',
          ),
        );
        await t.pumpAndSettle();

        createGate.complete(
          GroupDetailDto.fromJson(
            groupJson(id: 'g_an_only', name: 'Nhóm của An', ownerId: BillFixtures.an),
          ),
        );
        await t.pumpAndSettle();

        // Must stay on /groups/new rather than navigating Binh into An's group.
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/groups/new',
        );
      },
    );

    test(
      'groupDetailProvider and groupBillsProvider do not invalidate B providers on stale A 403/404',
      () async {
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final detailStarted = Completer<void>();
        final detailGate = Completer<DataEnvelope<GroupDetailDto>>();
        final billsStarted = Completer<void>();
        final billsGate = Completer<DataEnvelope<List<BillSummaryDto>>>();
        final groupRepo = _GatedReadGroupRepository(
          onGetGroup: (id) {
            if (!detailStarted.isCompleted) detailStarted.complete();
            return detailGate.future;
          },
        );
        final billRepo = _GatedListBillsRepository(
          onListBills: (_) {
            if (!billsStarted.isCompleted) billsStarted.complete();
            return billsGate.future;
          },
        );
        var groupsListBuildCount = 0;
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith((_) => sessionNotifier),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            billRepositoryProvider.overrideWithValue(billRepo),
            groupsListProvider.overrideWith((ref) async {
              groupsListBuildCount++;
              return DataEnvelope(
                data: const <GroupDetailDto>[],
                fetchedAt: DateTime.utc(2026, 12, 30, 9, 0),
              );
            }),
          ],
        );
        addTearDown(container.dispose);

        await container.read(groupsListProvider.future);
        expect(groupsListBuildCount, 1);

        final detailSub = container.listen(
          groupDetailProvider(BillFixtures.groupId),
          (_, __) {},
        );
        final billsSub = container.listen(
          groupBillsProvider(BillFixtures.groupId),
          (_, __) {},
        );
        addTearDown(detailSub.close);
        addTearDown(billsSub.close);

        await detailStarted.future;
        await billsStarted.future;

        // Switch session to Binh while A's requests are in flight.
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.binh,
            displayName: 'Bình',
          ),
        );
        final countAfterSwitch = groupsListBuildCount;

        // A's requests fail with 403/404 after switch.
        detailGate.completeError(
          const ApiError(statusCode: 403, code: 'FORBIDDEN', message: 'Denied'),
        );
        billsGate.completeError(
          const ApiError(statusCode: 404, code: 'NOT_FOUND', message: 'Missing'),
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(groupsListBuildCount, countAfterSwitch);
      },
    );
  });

  group('FE-K1 F-01/F-02 session lifetime & pre-dispatch guards', () {
    Map<String, dynamic> groupJson({
      String id = BillFixtures.groupId,
      String name = 'Nhóm test',
      String ownerId = BillFixtures.an,
    }) =>
        {
          'id': id,
          'name': name,
          'owner_id': ownerId,
          'version': 1,
          'created_at': '2026-12-01T08:00:00Z',
          'is_archived': false,
          'members': [
            {
              'user_id': ownerId,
              'display_name': 'An',
              'email': 'an@example.com',
              'role': 'OWNER',
              'joined_at': '2026-12-01T08:00:00Z',
            },
          ],
        };

    test(
      'F-01: real logout and login rebuild the watched repository without '
      'reviving a pending mutation',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final started = Completer<void>();
        final resume = Completer<void>();
        final cache = _GatedCacheStore(db, onGet: (_, __) async {
          if (!started.isCompleted) started.complete();
          await resume.future;
        });
        final auth = SessionNotifier(
          InMemoryTokenStore(),
          initialState: const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
          ),
        );
        final api = _FakeInviteApiClient();
        final container = ProviderContainer(overrides: [
          sessionProvider.overrideWith((_) => auth),
          accountReadCacheProvider.overrideWithValue(cache),
          apiClientProvider.overrideWithValue(api),
        ]);
        addTearDown(container.dispose);
        final sub = container.listen(remoteGroupRepositoryProvider, (_, __) {});
        addTearDown(sub.close);
        final old = container.read(remoteGroupRepositoryProvider);
        final pending = old.leaveGroup(
          BillFixtures.groupId,
          idempotencyKey: 'before-logout',
        );
        await started.future;
        await auth.logout();
        // Force the intermediate signed-out build, even for the same user.
        container.read(remoteGroupRepositoryProvider);
        await auth.setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.invalid',
          accessToken: 'test',
        );
        final current = container.read(remoteGroupRepositoryProvider);
        expect(current, isNot(same(old)));
        resume.complete();
        await expectLater(
          pending,
          throwsA(isA<ApiError>().having(
            (e) => e.code, 'code', 'SESSION_CHANGED',
          )),
        );
        expect(api.calls, isEmpty);
        await current.leaveGroup(
          BillFixtures.groupId,
          idempotencyKey: 'after-login',
        );
        expect(api.calls.single.idempotencyKey, 'after-login');
      },
    );

    test(
      'F-01: old RemoteGroupRepository is permanently invalidated after A -> logout -> A while new instance works',
      () async {
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final api = _FakeInviteApiClient();
        api.handler = (call) async {
          if (call.path == '/groups/join-by-code') {
            return ApiResponse(
              data: {
                'group_id': BillFixtures.groupId,
                'group_name': 'Nhóm test',
                'role': 'MEMBER',
                'already_member': false,
                'group': groupJson(),
              },
              requestId: 'req_join',
              serverTime: DateTime.utc(2026, 12, 30, 10, 0),
            );
          }
          if (call.path.endsWith('/invite-code')) {
            return ApiResponse(
              data: {
                'code': 'EXMA7K9P',
                'expires_at': '2027-01-05T10:00:00Z',
                'group_id': BillFixtures.groupId,
              },
              requestId: 'req_ic',
              serverTime: DateTime.utc(2026, 12, 30, 10, 0),
            );
          }
          return ApiResponse(
            data: const {},
            requestId: 'req_ok',
            serverTime: DateTime.utc(2026, 12, 30, 10, 0),
          );
        };
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final cache = AccountReadCacheStore(db);
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith((_) => sessionNotifier),
            apiClientProvider.overrideWithValue(api),
            accountReadCacheProvider.overrideWithValue(cache),
          ],
        );
        addTearDown(container.dispose);

        final oldRepo = container.read(remoteGroupRepositoryProvider);
        // Logout A -> login A again with same userId
        sessionNotifier.set(
          const SessionState(mode: AppMode.unauthenticated),
        );
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final newRepo = container.read(remoteGroupRepositoryProvider);
        expect(identical(oldRepo, newRepo), isFalse);

        final callsBefore = api.calls.length;
        for (final op in [
          () => oldRepo.joinGroupByCode(
                code: 'EXMA7K9P',
                idempotencyKey: 'old-join',
              ),
          () => oldRepo.leaveGroup(
                BillFixtures.groupId,
                idempotencyKey: 'old-leave',
              ),
          () => oldRepo.removeMember(
                BillFixtures.groupId,
                BillFixtures.an,
                idempotencyKey: 'old-remove',
              ),
          () => oldRepo.getOrCreateInviteCode(
                BillFixtures.groupId,
                idempotencyKey: 'old-ic',
              ),
        ]) {
          await expectLater(
            op(),
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
        }
        expect(api.calls.length, callsBefore);

        // New repository for the fresh A session remains functional.
        final code = await newRepo.getOrCreateInviteCode(
          BillFixtures.groupId,
          idempotencyKey: 'new-ic',
        );
        expect(code.code, 'EXMA7K9P');
        expect(api.calls.length, callsBefore + 1);
      },
    );

    test(
      'F-01: old RemoteGroupRepository is permanently invalidated after A -> B -> A while new instance works',
      () async {
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final api = _FakeInviteApiClient();
        api.handler = (call) async => ApiResponse(
              data: {'items': [groupJson()]},
              requestId: 'req_list',
              serverTime: DateTime.utc(2026, 12, 30, 10, 1),
            );
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final cache = AccountReadCacheStore(db);
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith((_) => sessionNotifier),
            apiClientProvider.overrideWithValue(api),
            accountReadCacheProvider.overrideWithValue(cache),
          ],
        );
        addTearDown(container.dispose);

        final oldRepo = container.read(remoteGroupRepositoryProvider);
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.binh,
            displayName: 'Bình',
          ),
        );
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final newRepo = container.read(remoteGroupRepositoryProvider);
        expect(identical(oldRepo, newRepo), isFalse);

        final callsBefore = api.calls.length;
        await expectLater(
          oldRepo.leaveGroup(
            BillFixtures.groupId,
            idempotencyKey: 'aba-leave',
          ),
          throwsA(
            isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        expect(api.calls.length, callsBefore);

        final list = await newRepo.listGroups();
        expect(list.data.length, 1);
        expect(api.calls.length, callsBefore + 1);
      },
    );

    test(
      'F-01: old repository resumed after in-flight await during A -> logout -> A does not reconcile or evict cache',
      () async {
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final cache = AccountReadCacheStore(db);
        await cache.putGroupListSnapshot(
          userId: BillFixtures.an,
          groups: [groupJson()],
          fetchedAt: DateTime.utc(2026, 12, 29, 9, 0),
          expectedEpoch: 0,
        );
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final httpStarted = Completer<void>();
        final httpGate = Completer<void>();
        final api = _FakeInviteApiClient();
        api.handler = (call) async {
          if (call.path.endsWith('/leave')) {
            if (!httpStarted.isCompleted) httpStarted.complete();
            await httpGate.future;
          }
          return ApiResponse(
            data: call.path == '/groups' ? {'items': [groupJson()]} : const {},
            requestId: 'req_resume',
            serverTime: DateTime.utc(2026, 12, 30, 10, 2),
          );
        };
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith((_) => sessionNotifier),
            apiClientProvider.overrideWithValue(api),
            accountReadCacheProvider.overrideWithValue(cache),
          ],
        );
        addTearDown(container.dispose);

        final oldRepo = container.read(remoteGroupRepositoryProvider);
        final leaveFuture = oldRepo.leaveGroup(
          BillFixtures.groupId,
          idempotencyKey: 'resume-leave',
        );
        await httpStarted.future;

        // Replace session A -> logout -> A while oldRepo HTTP request is in flight.
        sessionNotifier.set(const SessionState(mode: AppMode.unauthenticated));
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        httpGate.complete();

        await expectLater(
          leaveFuture,
          throwsA(
            isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
          ),
        );
        final cachedList = await cache.get(
          userId: BillFixtures.an,
          entityType: 'GROUP_LIST',
          entityId: 'my_groups',
        );
        expect(cachedList, isNotNull);
        expect(
          api.calls.where((c) => c.method == 'GET' && c.path == '/groups'),
          isEmpty,
        );
      },
    );

    test(
      'F-01: connectivity-only changes within the same valid session preserve repository instance and keep it functional',
      () async {
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
            isNetworkOffline: false,
          ),
        );
        final api = _FakeInviteApiClient();
        api.handler = (call) async => ApiResponse(
              data: {'items': [groupJson()]},
              requestId: 'req_conn',
              serverTime: DateTime.utc(2026, 12, 30, 10, 3),
            );
        final db = ExmaLocalDb(
          factory: databaseFactoryFfi,
          customPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final cache = AccountReadCacheStore(db);
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith((_) => sessionNotifier),
            apiClientProvider.overrideWithValue(api),
            accountReadCacheProvider.overrideWithValue(cache),
          ],
        );
        addTearDown(container.dispose);

        final repoBefore = container.read(remoteGroupRepositoryProvider);
        sessionNotifier.set(
          sessionNotifier.current.copyWith(isNetworkOffline: true),
        );
        final repoOffline = container.read(remoteGroupRepositoryProvider);
        sessionNotifier.set(
          sessionNotifier.current.copyWith(isNetworkOffline: false),
        );
        final repoOnline = container.read(remoteGroupRepositoryProvider);

        expect(identical(repoBefore, repoOffline), isTrue);
        expect(identical(repoBefore, repoOnline), isTrue);
        final groups = await repoBefore.listGroups();
        expect(groups.data.length, 1);
        expect(api.calls.length, 1);
      },
    );

    test(
      'F-01: groupDetailProvider and groupBillsProvider do not invalidate after A -> logout -> A stale 403/404',
      () async {
        final sessionNotifier = _MutableSessionNotifier(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final detailStarted = Completer<void>();
        final detailGate = Completer<DataEnvelope<GroupDetailDto>>();
        final billsStarted = Completer<void>();
        final billsGate = Completer<DataEnvelope<List<BillSummaryDto>>>();
        final groupRepo = _GatedReadGroupRepository(
          onGetGroup: (_) {
            if (!detailStarted.isCompleted) detailStarted.complete();
            return detailGate.future;
          },
        );
        final billRepo = _GatedListBillsRepository(
          onListBills: (_) {
            if (!billsStarted.isCompleted) billsStarted.complete();
            return billsGate.future;
          },
        );
        var groupsListBuildCount = 0;
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith((_) => sessionNotifier),
            groupRepositoryProvider.overrideWithValue(groupRepo),
            billRepositoryProvider.overrideWithValue(billRepo),
            groupsListProvider.overrideWith((ref) async {
              groupsListBuildCount++;
              return DataEnvelope(
                data: const <GroupDetailDto>[],
                fetchedAt: DateTime.utc(2026, 12, 30, 10, 4),
              );
            }),
          ],
        );
        addTearDown(container.dispose);

        await container.read(groupsListProvider.future);
        final detailSub = container.listen(
          groupDetailProvider(BillFixtures.groupId),
          (_, __) {},
        );
        final billsSub = container.listen(
          groupBillsProvider(BillFixtures.groupId),
          (_, __) {},
        );
        addTearDown(detailSub.close);
        addTearDown(billsSub.close);

        await detailStarted.future;
        await billsStarted.future;

        sessionNotifier.set(const SessionState(mode: AppMode.unauthenticated));
        sessionNotifier.set(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        );
        final countAfterRelogin = groupsListBuildCount;

        detailGate.completeError(
          const ApiError(statusCode: 403, code: 'FORBIDDEN', message: 'Denied'),
        );
        billsGate.completeError(
          const ApiError(statusCode: 404, code: 'NOT_FOUND', message: 'Missing'),
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(groupsListBuildCount, countAfterRelogin);
      },
    );

    test(
      'F-02: cacheStore-null has zero pre-dispatch gap and blocks already-invalidated sessions across all guarded ops',
      () async {
        final ops = <String, Future<void> Function(RemoteGroupRepository)>{
          'joinGroupByCode': (r) => r.joinGroupByCode(
                code: 'EXMA7K9P',
                idempotencyKey: 'f02-join',
              ),
          'leaveGroup': (r) => r.leaveGroup(
                BillFixtures.groupId,
                idempotencyKey: 'f02-leave',
              ),
          'removeMember': (r) => r.removeMember(
                BillFixtures.groupId,
                BillFixtures.an,
                idempotencyKey: 'f02-remove',
              ),
          'getOrCreateInviteCode': (r) => r.getOrCreateInviteCode(
                BillFixtures.groupId,
                idempotencyKey: 'f02-ic',
              ),
          'listGroups': (r) => r.listGroups(),
          'getGroup': (r) => r.getGroup(BillFixtures.groupId),
        };
        for (final entry in ops.entries) {
          // Case 1: synchronous pre-dispatch with no hidden async hop when cacheStore == null.
          var activeUser = BillFixtures.an;
          var dispatchedUnderWrongSession = false;
          final api = _FakeInviteApiClient();
          api.handler = (call) async {
            if (activeUser != BillFixtures.an) {
              dispatchedUnderWrongSession = true;
            }
            return ApiResponse(
              data: const {},
              requestId: 'req_${entry.key}',
              serverTime: DateTime.utc(2026, 12, 30, 10, 5),
            );
          };
          final repo = RemoteGroupRepository(
            api,
            cacheStore: null,
            userId: BillFixtures.an,
            activeUserId: () => activeUser,
          );

          final future = entry.value(repo);
          final callsBeforeSwitch = api.calls.length;
          // Switch session immediately after invoking the method.
          activeUser = BillFixtures.binh;

          await expectLater(
            future,
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
            reason: '${entry.key} must throw SESSION_CHANGED after session switch',
          );
          expect(
            callsBeforeSwitch,
            1,
            reason: '${entry.key} must dispatch synchronously with no hidden pre-dispatch await when cacheStore is null',
          );
          expect(
            dispatchedUnderWrongSession,
            isFalse,
            reason: '${entry.key} dispatched under wrong session',
          );
          expect(
            api.calls.length,
            callsBeforeSwitch,
            reason: '${entry.key} dispatched HTTP call(s) after session switch',
          );

          // Case 2: already-invalidated session under cacheStore == null dispatches 0 HTTP calls.
          final staleApi = _FakeInviteApiClient();
          staleApi.handler = (call) async => ApiResponse(
                data: const {},
                requestId: 'req_stale_${entry.key}',
                serverTime: DateTime.utc(2026, 12, 30, 10, 6),
              );
          final staleRepo = RemoteGroupRepository(
            staleApi,
            cacheStore: null,
            userId: BillFixtures.an,
            activeUserId: () => BillFixtures.binh,
          );
          await expectLater(
            entry.value(staleRepo),
            throwsA(
              isA<ApiError>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
            ),
          );
          expect(staleApi.calls, isEmpty);
        }
      },
    );
  });
}

class _GatedCacheStore extends AccountReadCacheStore {
  final Future<void> Function(String entityType, String entityId)? onGet;

  const _GatedCacheStore(super.localDb, {this.onGet});

  @override
  Future<Map<String, dynamic>?> get({
    required String userId,
    required String entityType,
    required String entityId,
  }) async {
    await onGet?.call(entityType, entityId);
    return super.get(
      userId: userId,
      entityType: entityType,
      entityId: entityId,
    );
  }
}

class _GatedCreateGroupRepository extends MockGroupRepository {
  final Future<GroupDetailDto> Function() onCreate;

  _GatedCreateGroupRepository({
    super.currentUserId,
    super.currentDisplayName,
    required this.onCreate,
  });

  @override
  Future<GroupDetailDto> createGroup({
    required String name,
    String? description,
    required String idempotencyKey,
  }) =>
      onCreate();
}

class _GatedReadGroupRepository extends MockGroupRepository {
  final Future<DataEnvelope<GroupDetailDto>> Function(String groupId) onGetGroup;

  _GatedReadGroupRepository({required this.onGetGroup});

  @override
  Future<DataEnvelope<GroupDetailDto>> getGroup(String groupId) =>
      onGetGroup(groupId);
}

class _GatedListBillsRepository extends MockBillRepository {
  final Future<DataEnvelope<List<BillSummaryDto>>> Function(BillFilterQuery q)
      onListBills;

  _GatedListBillsRepository({required this.onListBills});

  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(BillFilterQuery query) =>
      onListBills(query);
}

class _MutableSessionNotifier extends SessionNotifier {
  _MutableSessionNotifier(SessionState initial)
      : super(InMemoryTokenStore(), initialState: initial);

  SessionState get current => state;

  void set(SessionState next) => state = next;
}

class _StaleBillListWrapper implements BillRepository {
  final MockBillRepository _inner;
  _StaleBillListWrapper(this._inner);

  @override
  Future<DataEnvelope<List<BillSummaryDto>>> listBills(
    BillFilterQuery query,
  ) async {
    final env = await _inner.listBills(query);
    return DataEnvelope(
      data: env.data,
      isFromStaleCache: true,
      fetchedAt: env.fetchedAt,
    );
  }

  @override
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId) async {
    final env = await _inner.getBillDetail(billId);
    return DataEnvelope(
      data: env.data,
      isFromStaleCache: true,
      fetchedAt: env.fetchedAt,
    );
  }

  @override
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  }) =>
      _inner.createDraft(input, idempotencyKey: idempotencyKey);

  @override
  Future<BillDetailDto> updateDraft(
    String billId,
    UpdateBillInput input, {
    required String idempotencyKey,
  }) =>
      _inner.updateDraft(billId, input, idempotencyKey: idempotencyKey);

  @override
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _inner.confirmBill(
        billId,
        expectedVersion: expectedVersion,
        idempotencyKey: idempotencyKey,
      );

  @override
  Future<BillDetailDto> trashDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _inner.trashDraft(
        billId,
        expectedVersion: expectedVersion,
        idempotencyKey: idempotencyKey,
      );

  @override
  Future<BillDetailDto> restoreDraft(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) =>
      _inner.restoreDraft(
        billId,
        expectedVersion: expectedVersion,
        idempotencyKey: idempotencyKey,
      );

  @override
  Future<CancelPreviewDto> getCancelPreview(String billId) =>
      _inner.getCancelPreview(billId);

  @override
  Future<BillDetailDto> cancelBill(
    String billId, {
    required int expectedVersion,
    required String reason,
    required String idempotencyKey,
  }) =>
      _inner.cancelBill(
        billId,
        expectedVersion: expectedVersion,
        reason: reason,
        idempotencyKey: idempotencyKey,
      );
}
