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
import 'package:exma_mobile/features/groups/data/remote_group_repository.dart';
import 'package:exma_mobile/features/groups/domain/group_models.dart';
import 'package:exma_mobile/features/groups/domain/group_repository.dart';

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
  final DateTime serverTime = DateTime.utc(2026, 12, 29, 10, 0);

  Future<ApiResponse<Map<String, dynamic>>> _handle(_Call call) async {
    calls.add(call);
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
    final err = nextGenerateError;
    if (err != null) {
      nextGenerateError = null;
      throw err;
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

      // Copy invite code to clipboard
      await _tap(t, find.byKey(const Key('copy-invite-code-button')));
      expect(copiedText, generatedCode);
      expect(
        find.text('Đã sao chép mã mời $generatedCode.'),
        findsWidgets,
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
}
