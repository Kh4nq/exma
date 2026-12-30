import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/widgets/offline_banner.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/domain/auth_models.dart';
import 'package:exma_mobile/features/auth/domain/auth_repository.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';

class _SwitchableApiClient implements ApiClient {
  bool offline = false;
  ApiError? forcedError;
  List<Map<String, dynamic>> remoteItems = [BillFixtures.h01.toJson()];

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    if (forcedError != null) throw forcedError!;
    if (offline) {
      throw const ApiError(
        code: 'NETWORK_ERROR',
        message: 'Không thể kết nối tới máy chủ.',
      );
    }
    if (path == '/bills') {
      return ApiResponse(
        data: {'items': remoteItems},
        requestId: 'req_list',
        serverTime: DateTime.utc(2026, 11, 30, 10, 0),
      );
    }
    if (path == '/bills/${BillFixtures.h01.id}') {
      return ApiResponse(
        data: BillFixtures.h01.toJson(),
        requestId: 'req_detail',
        serverTime: DateTime.utc(2026, 11, 30, 10, 0),
      );
    }
    throw UnimplementedError('GET $path');
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(String path,
          {required String fileField,
          required String filePath,
          List<int>? fileBytes,
          String? fileName,
          Map<String, String>? fields,
          String? idempotencyKey,
          bool includeAuth = true}) =>
      throw UnimplementedError();

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) =>
      throw UnimplementedError();
}

class _LookupOnlyAuthRepo implements AuthRepository {
  @override
  Future<AuthUserDto> lookupUserByEmail(String email) async {
    if (email == 'binh@example.com') {
      return const AuthUserDto(
        id: BillFixtures.binh,
        email: 'binh@example.com',
        displayName: 'Bình',
      );
    }
    throw const ApiError(
      statusCode: 404,
      code: 'NOT_FOUND',
      message: 'User not found',
    );
  }

  @override
  Future<AuthUserDto> getCurrentUser() => throw UnimplementedError();

  @override
  Future<LoginResultDto> login({
    required String email,
    required String password,
    String? deviceId,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout({String? refreshToken}) async {}

  @override
  Future<OtpChallengeDto> register(
          {required String displayName,
          required String email,
          required String password}) =>
      throw UnimplementedError();

  @override
  Future<OtpChallengeDto> resendOtp({required String challengeId}) =>
      throw UnimplementedError();

  @override
  Future<AuthSessionDto> verifyOtp({
    required String challengeId,
    required String purpose,
    required String code,
    String? deviceId,
  }) =>
      throw UnimplementedError();
}

void main() {
  sqfliteFfiInit();

  test(
      'RemoteBillRepository caches listBills & getBillDetail per userId and serves stale cache when offline',
      () async {
    final localDb = ExmaLocalDb(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    addTearDown(localDb.close);
    final cache = AccountReadCacheStore(localDb);
    final api = _SwitchableApiClient();
    final repoA = RemoteBillRepository(
      api,
      cacheStore: cache,
      userId: BillFixtures.an,
    );
    final repoB = RemoteBillRepository(
      api,
      cacheStore: cache,
      userId: BillFixtures.binh,
    );

    // Online fetch populates user A cache
    final onlineList = await repoA.listBills(const BillFilterQuery(limit: 100));
    expect(onlineList.isFromStaleCache, isFalse);
    expect(onlineList.data.single.title, 'Bữa tối nhà mình');

    // Switch network offline -> user A gets stale cache for list & detail
    api.offline = true;
    final cachedList = await repoA.listBills(const BillFilterQuery(limit: 100));
    expect(cachedList.isFromStaleCache, isTrue);
    expect(cachedList.data.single.id, BillFixtures.h01.id);

    final cachedDetail = await repoA.getBillDetail(BillFixtures.h01.id);
    expect(cachedDetail.isFromStaleCache, isTrue);
    expect(cachedDetail.data.totalAmountVnd, 360000);

    // User B has isolated empty cache -> offline error rethrows cleanly
    await expectLater(
      () => repoB.listBills(const BillFilterQuery(limit: 100)),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'NETWORK_ERROR')),
    );

    // Non-network 409 error is never masked by stale cache
    api.offline = false;
    api.forcedError = const ApiError(
      statusCode: 409,
      code: 'VERSION_CONFLICT',
      message: 'Conflict',
    );
    await expectLater(
      () => repoA.getBillDetail(BillFixtures.h01.id),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'VERSION_CONFLICT')),
    );
  });

  testWidgets(
      'BillVaultScreen renders OfflineBanner on stale cache, resolves payer name without UUID, and exposes AppBar actions',
      (t) async {
    final mockRepo = MockBillRepository(state: MockBillState.offline);
    final router = createBillRouter(initialLocation: '/bills');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billRepositoryProvider.overrideWithValue(mockRepo),
          billRouterProvider.overrideWithValue(router),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          // Deliberately leave billParticipantsProvider empty (real mode default)
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    // OfflineBanner is visible and payer name resolves to "An ứng" (never raw UUID)
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.textContaining('Đang ngoại tuyến'), findsOneWidget);
    expect(find.textContaining('An ứng'), findsWidgets);
    expect(find.textContaining('${BillFixtures.an} ứng'), findsNothing);
    expect(find.byKey(const Key('vault-search-action')), findsOneWidget);
    expect(find.byKey(const Key('vault-notifications-action')), findsNothing);
    expect(find.byKey(const Key('vault-profile-action')), findsNothing);
  });

  testWidgets(
      'BillDetailScreen shows /bills/:id/claims action button on GROUP DRAFT bills',
      (t) async {
    final router = createBillRouter(
      initialLocation: '/bills/${BillFixtures.h02.id}',
    );
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billRepositoryProvider.overrideWithValue(MockBillRepository()),
          billRouterProvider.overrideWithValue(router),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('open-bill-claims-button')), findsOneWidget);
    await t.tap(find.byKey(const Key('open-bill-claims-button')));
    await t.pumpAndSettle();
    expect(find.text('Khai phần'), findsOneWidget);
  });

  testWidgets(
      'BillEditorScreen & BillItemDialog add DIRECT participant via lookupUserByEmail without mock participant overrides',
      (t) async {
    t.view.physicalSize = const Size(480, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final router = createBillRouter(initialLocation: '/bills/new');
    addTearDown(router.dispose);
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billRepositoryProvider.overrideWithValue(repo),
          authRepositoryProvider.overrideWithValue(_LookupOnlyAuthRepo()),
          billRouterProvider.overrideWithValue(router),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    // Open showDatePicker via calendar suffix button and cancel cleanly
    await t.tap(find.byKey(const Key('pick-bill-date')));
    await t.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    Navigator.of(t.element(find.byType(DatePickerDialog))).pop();
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('bill-title')), 'Ăn trưa chia đôi');
    await t.enterText(find.byKey(const Key('bill-date')), '2026-11-07');
    await t.tap(find.text('Chia trực tiếp'));
    await t.pumpAndSettle();

    // Lookup Bình by email directly on Step 0
    await t.tap(find.byKey(const Key('toggle-add-participant')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('direct-participant-input')),
      'binh@example.com',
    );
    await t.tap(find.byKey(const Key('direct-participant-add')));
    await t.pumpAndSettle();

    final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    expect(
      container.read(billParticipantsProvider).any((p) => p.id == BillFixtures.binh),
      isTrue,
    );

    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('add-item')));
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('item-name')), 'Cơm tấm');
    await t.enterText(find.byKey(const Key('item-price')), '100000');
    await t.tap(find.widgetWithText(CheckboxListTile, 'An'));
    await t.pump();
    await t.tap(find.widgetWithText(CheckboxListTile, 'Bình'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('save-item')));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();
    expect(find.text('Bình trả An'), findsOneWidget);
    expect(find.text('50.000 đ'), findsWidgets);
  });
}
