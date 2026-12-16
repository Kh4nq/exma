import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/groups/data/remote_group_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _StubApiClient implements ApiClient {
  Future<ApiResponse<Map<String, dynamic>>> Function(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
  }) handler = (_, __, {query, body}) async => ApiResponse(
        data: const {'items': []},
        requestId: 'req_stub',
        serverTime: DateTime.utc(2026, 12, 16, 10, 0),
      );

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) =>
      handler('GET', path, query: queryParameters);

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      handler('POST', path, body: body);

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      handler('PUT', path, body: body);

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      handler('PATCH', path, body: body);

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      handler('DELETE', path, body: body);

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

Map<String, dynamic> _billJson({
  required String id,
  required String scope,
  String? groupId,
  required String status,
  required int version,
  bool includeItems = true,
}) {
  final base = Map<String, dynamic>.from(BillFixtures.h01.toJson());
  base['id'] = id;
  base['scope'] = scope;
  base['group_id'] = groupId;
  base['group_name'] = groupId == null ? null : 'Group $groupId';
  base['status'] = status;
  base['version'] = version;
  if (!includeItems) {
    base['items'] = const <Map<String, dynamic>>[];
  }
  return base;
}

Map<String, dynamic> _groupJson(String id, {int version = 1}) => {
      'id': id,
      'name': 'Nhóm $id',
      'description': null,
      'owner_id': BillFixtures.an,
      'is_archived': false,
      'version': version,
      'created_at': '2026-12-01T00:00:00Z',
      'members': [
        {
          'user_id': BillFixtures.an,
          'display_name': 'An',
          'email': 'an@example.com',
          'role': 'OWNER',
          'joined_at': '2026-12-01T00:00:00Z',
        },
      ],
      'pending_invitations': const <Map<String, dynamic>>[],
    };

void main() {
  sqfliteFfiInit();

  const userA = BillFixtures.an;
  const userB = BillFixtures.binh;
  const g1 = '01930000-0000-7000-8100-000000000011';
  const g2 = '01930000-0000-7000-8100-000000000022';
  const bG1A = '01930000-0000-7000-8200-000000000011';
  const bG1B = '01930000-0000-7000-8200-000000000012';
  const bG2 = '01930000-0000-7000-8200-000000000021';
  const bPersonal = '01930000-0000-7000-8200-000000000031';

  late ExmaLocalDb localDb;
  late AccountReadCacheStore cache;

  setUp(() {
    localDb = ExmaLocalDb(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    cache = AccountReadCacheStore(localDb);
  });

  tearDown(() async {
    await localDb.close();
  });

  test('1. lower version response never overwrites newer version even with later fetchedAt',
      () async {
    final t1 = DateTime.utc(2026, 12, 16, 10, 0);
    final t2 = DateTime.utc(2026, 12, 16, 10, 5);

    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: _billJson(
        id: bG1A,
        scope: 'GROUP',
        groupId: g1,
        status: 'CANCELLED',
        version: 2,
      ),
      version: 2,
      fetchedAt: t1,
    );

    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: _billJson(
        id: bG1A,
        scope: 'GROUP',
        groupId: g1,
        status: 'CONFIRMED',
        version: 1,
      ),
      version: 1,
      fetchedAt: t2,
    );

    final row =
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A);
    expect(row, isNotNull);
    expect(row!['version'], 2);
    expect((row['payload'] as Map<String, dynamic>)['status'], 'CANCELLED');
  });

  test('2. higher version overwrites older version even with earlier fetchedAt',
      () async {
    final t1 = DateTime.utc(2026, 12, 16, 10, 0);
    final t2 = DateTime.utc(2026, 12, 16, 10, 5);

    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: _billJson(
        id: bG1A,
        scope: 'GROUP',
        groupId: g1,
        status: 'CONFIRMED',
        version: 1,
      ),
      version: 1,
      fetchedAt: t2,
    );

    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: _billJson(
        id: bG1A,
        scope: 'GROUP',
        groupId: g1,
        status: 'CANCELLED',
        version: 2,
      ),
      version: 2,
      fetchedAt: t1,
    );

    final row =
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A);
    expect(row!['version'], 2);
    expect((row['payload'] as Map<String, dynamic>)['status'], 'CANCELLED');
  });

  test('3. same-version list cache ignores older fetchedAt and accepts newer or equal fetchedAt',
      () async {
    final t1 = DateTime.utc(2026, 12, 16, 10, 0);
    final t2 = DateTime.utc(2026, 12, 16, 10, 5);
    final t3 = DateTime.utc(2026, 12, 16, 10, 10);

    await cache.put(
      userId: userA,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
      payload: {
        'items': [
          _billJson(
            id: bG1A,
            scope: 'GROUP',
            groupId: g1,
            status: 'CONFIRMED',
            version: 2,
          )
        ]
      },
      version: 1,
      fetchedAt: t2,
    );

    // Late older response must be ignored.
    await cache.put(
      userId: userA,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
      payload: {'items': const []},
      version: 1,
      fetchedAt: t1,
    );

    var row = await cache.get(
      userId: userA,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
    );
    expect((row!['payload']['items'] as List), hasLength(1));

    // Newer response updates list normally.
    await cache.put(
      userId: userA,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
      payload: {'items': const []},
      version: 1,
      fetchedAt: t3,
    );

    row = await cache.get(
      userId: userA,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
    );
    expect((row!['payload']['items'] as List), isEmpty);
  });

  test('4. same-version BILL does not revive CANCELLED or drop existing items',
      () async {
    final t1 = DateTime.utc(2026, 12, 16, 10, 0);
    final t2 = DateTime.utc(2026, 12, 16, 10, 5);

    // Cancelled v2 cannot be overwritten by Confirmed v2 with later fetchedAt.
    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: _billJson(
        id: bG1A,
        scope: 'GROUP',
        groupId: g1,
        status: 'CANCELLED',
        version: 2,
      ),
      version: 2,
      fetchedAt: t1,
    );
    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: _billJson(
        id: bG1A,
        scope: 'GROUP',
        groupId: g1,
        status: 'CONFIRMED',
        version: 2,
      ),
      version: 2,
      fetchedAt: t2,
    );
    final cancelled =
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A);
    expect((cancelled!['payload'] as Map)['status'], 'CANCELLED');

    // Empty-items summary at same version cannot wipe cached items.
    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG2,
      payload: _billJson(
        id: bG2,
        scope: 'GROUP',
        groupId: g2,
        status: 'CONFIRMED',
        version: 2,
        includeItems: true,
      ),
      version: 2,
      fetchedAt: t1,
    );
    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG2,
      payload: _billJson(
        id: bG2,
        scope: 'GROUP',
        groupId: g2,
        status: 'CONFIRMED',
        version: 2,
        includeItems: false,
      ),
      version: 2,
      fetchedAt: t2,
    );
    final withItems =
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG2);
    expect((withItems!['payload']['items'] as List), isNotEmpty);
  });

  test('5. listBills(groupId) 403/404 evicts that group bills & lists while preserving other groups and users',
      () async {
    final api = _StubApiClient();
    final repoA =
        RemoteBillRepository(api, cacheStore: cache, userId: userA);
    final repoB =
        RemoteBillRepository(api, cacheStore: cache, userId: userB);

    final billG1a = _billJson(
      id: bG1A,
      scope: 'GROUP',
      groupId: g1,
      status: 'CONFIRMED',
      version: 1,
    );
    final billG1b = _billJson(
      id: bG1B,
      scope: 'GROUP',
      groupId: g1,
      status: 'CONFIRMED',
      version: 1,
    );
    final billG2 = _billJson(
      id: bG2,
      scope: 'GROUP',
      groupId: g2,
      status: 'CONFIRMED',
      version: 1,
    );
    final billPersonal = _billJson(
      id: bPersonal,
      scope: 'PERSONAL',
      groupId: null,
      status: 'CONFIRMED',
      version: 1,
    );

    // Populate userA vault, group G1 list, and userB cache for G1.
    api.handler = (_, path, {query, body}) async {
      if (path == '/bills' && query?['group_id'] == g1) {
        return ApiResponse(
          data: {
            'items': [billG1a, billG1b]
          },
          requestId: 'req_g1',
          serverTime: DateTime.utc(2026, 12, 16, 10, 0),
        );
      }
      return ApiResponse(
        data: {
          'items': [billG1a, billG2, billPersonal]
        },
        requestId: 'req_vault',
        serverTime: DateTime.utc(2026, 12, 16, 10, 0),
      );
    };

    await repoA.listBills(const BillFilterQuery(limit: 100));
    await repoA.listBills(const BillFilterQuery(groupId: g1, limit: 100));
    await repoB.listBills(const BillFilterQuery(groupId: g1, limit: 100));

    // User A loses access to G1 (403, also verified for 404).
    for (final statusCode in [403, 404]) {
      if (statusCode == 404) {
        // Re-seed G1 for A before testing 404 path as well.
        await cache.put(
          userId: userA,
          entityType: 'BILL',
          entityId: bG1A,
          payload: billG1a,
          version: 1,
          fetchedAt: DateTime.utc(2026, 12, 16, 10, 1),
        );
      }
      api.handler = (_, __, {query, body}) async {
        throw ApiError(
          statusCode: statusCode,
          code: statusCode == 403 ? 'FORBIDDEN' : 'NOT_FOUND',
          message: 'denied',
        );
      };
      await expectLater(
        () => repoA.listBills(const BillFilterQuery(groupId: g1, limit: 100)),
        throwsA(isA<ApiError>()),
      );

      expect(
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A),
        isNull,
      );
      expect(
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG1B),
        isNull,
      );
      expect(
        await cache.get(userId: userA, entityType: 'BILL', entityId: bG2),
        isNotNull,
      );
      expect(
        await cache.get(userId: userA, entityType: 'BILL', entityId: bPersonal),
        isNotNull,
      );

      final vault = await cache.get(
        userId: userA,
        entityType: 'BILL_LIST',
        entityId: 'vault:default',
      );
      final vaultIds = (vault!['payload']['items'] as List)
          .map((e) => (e as Map)['id'])
          .toList();
      expect(vaultIds, unorderedEquals([bG2, bPersonal]));

      // User B cache remains untouched.
      expect(
        await cache.get(userId: userB, entityType: 'BILL', entityId: bG1A),
        isNotNull,
      );
    }
  });

  test('6. unfiltered listBills 403 clears all bills and lists for that user only',
      () async {
    final api = _StubApiClient();
    final repoA =
        RemoteBillRepository(api, cacheStore: cache, userId: userA);
    final repoB =
        RemoteBillRepository(api, cacheStore: cache, userId: userB);

    final billG1 = _billJson(
      id: bG1A,
      scope: 'GROUP',
      groupId: g1,
      status: 'CONFIRMED',
      version: 1,
    );
    api.handler = (_, __, {query, body}) async => ApiResponse(
          data: {
            'items': [billG1]
          },
          requestId: 'req_ok',
          serverTime: DateTime.utc(2026, 12, 16, 10, 0),
        );
    await repoA.listBills(const BillFilterQuery(limit: 100));
    await repoB.listBills(const BillFilterQuery(limit: 100));

    api.handler = (_, __, {query, body}) async => throw const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: 'denied',
        );
    await expectLater(
      () => repoA.listBills(const BillFilterQuery(limit: 100)),
      throwsA(isA<ApiError>()),
    );

    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A),
      isNull,
    );
    expect(
      await cache.get(
        userId: userA,
        entityType: 'BILL_LIST',
        entityId: 'vault:default',
      ),
      isNull,
    );
    expect(
      await cache.get(userId: userB, entityType: 'BILL', entityId: bG1A),
      isNotNull,
    );
  });

  test('7. getBillDetail 403 removes BILL and strips it from cached BILL_LIST rows',
      () async {
    final api = _StubApiClient();
    final repoA =
        RemoteBillRepository(api, cacheStore: cache, userId: userA);
    final billG1 = _billJson(
      id: bG1A,
      scope: 'GROUP',
      groupId: g1,
      status: 'CONFIRMED',
      version: 1,
    );
    final billG2 = _billJson(
      id: bG2,
      scope: 'GROUP',
      groupId: g2,
      status: 'CONFIRMED',
      version: 1,
    );

    api.handler = (_, __, {query, body}) async => ApiResponse(
          data: {
            'items': [billG1, billG2]
          },
          requestId: 'req_list',
          serverTime: DateTime.utc(2026, 12, 16, 10, 0),
        );
    await repoA.listBills(const BillFilterQuery(limit: 100));

    api.handler = (_, __, {query, body}) async => throw const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: 'denied',
        );
    await expectLater(
      () => repoA.getBillDetail(bG1A),
      throwsA(isA<ApiError>()),
    );

    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A),
      isNull,
    );
    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG2),
      isNotNull,
    );
    final vault = await cache.get(
      userId: userA,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
    );
    final vaultIds = (vault!['payload']['items'] as List)
        .map((e) => (e as Map)['id'])
        .toList();
    expect(vaultIds, [bG2]);
  });

  test('8. RemoteGroupRepository getGroup 403 and leaveGroup evict group & its bills while keeping other groups',
      () async {
    final api = _StubApiClient();
    final billRepoA =
        RemoteBillRepository(api, cacheStore: cache, userId: userA);
    final groupRepoA =
        RemoteGroupRepository(api, cacheStore: cache, userId: userA);

    final billG1 = _billJson(
      id: bG1A,
      scope: 'GROUP',
      groupId: g1,
      status: 'CONFIRMED',
      version: 1,
    );
    final billG2 = _billJson(
      id: bG2,
      scope: 'GROUP',
      groupId: g2,
      status: 'CONFIRMED',
      version: 1,
    );

    api.handler = (method, path, {query, body}) async {
      if (path == '/bills') {
        return ApiResponse(
          data: {
            'items': [billG1, billG2]
          },
          requestId: 'req_bills',
          serverTime: DateTime.utc(2026, 12, 16, 10, 0),
        );
      }
      if (path == '/groups/$g1') {
        return ApiResponse(
          data: _groupJson(g1),
          requestId: 'req_g1',
          serverTime: DateTime.utc(2026, 12, 16, 10, 0),
        );
      }
      return ApiResponse(
        data: const {'left': true},
        requestId: 'req_leave',
        serverTime: DateTime.utc(2026, 12, 16, 10, 0),
      );
    };

    await billRepoA.listBills(const BillFilterQuery(limit: 100));
    await groupRepoA.getGroup(g1);

    // 8a. getGroup 403 evicts GROUP and G1 bills, preserves G2.
    api.handler = (_, path, {query, body}) async {
      if (path == '/groups/$g1') {
        throw const ApiError(
          statusCode: 403,
          code: 'FORBIDDEN',
          message: 'removed',
        );
      }
      return ApiResponse(
        data: const {'items': []},
        requestId: 'req_ok',
        serverTime: DateTime.utc(2026, 12, 16, 10, 0),
      );
    };
    await expectLater(() => groupRepoA.getGroup(g1), throwsA(isA<ApiError>()));
    expect(
      await cache.get(userId: userA, entityType: 'GROUP', entityId: g1),
      isNull,
    );
    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A),
      isNull,
    );
    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG2),
      isNotNull,
    );

    // 8b. Re-seed G1 & leaveGroup(g1) also evicts GROUP and G1 bills, preserves G2.
    await cache.put(
      userId: userA,
      entityType: 'GROUP',
      entityId: g1,
      payload: _groupJson(g1),
      version: 1,
      fetchedAt: DateTime.utc(2026, 12, 16, 10, 1),
    );
    await cache.put(
      userId: userA,
      entityType: 'BILL',
      entityId: bG1A,
      payload: billG1,
      version: 1,
      fetchedAt: DateTime.utc(2026, 12, 16, 10, 1),
    );
    api.handler = (_, __, {query, body}) async => ApiResponse(
          data: const {'left': true},
          requestId: 'req_leave',
          serverTime: DateTime.utc(2026, 12, 16, 10, 2),
        );
    await groupRepoA.leaveGroup(g1, idempotencyKey: 'idem-leave-g1');
    expect(
      await cache.get(userId: userA, entityType: 'GROUP', entityId: g1),
      isNull,
    );
    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG1A),
      isNull,
    );
    expect(
      await cache.get(userId: userA, entityType: 'BILL', entityId: bG2),
      isNotNull,
    );
  });
}
