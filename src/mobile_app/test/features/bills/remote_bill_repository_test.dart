import 'dart:convert';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';

class ApiCall {
  final String method, path;
  final Map<String, dynamic>? query;
  final Object? body;
  final String? key;
  ApiCall(this.method, this.path, {this.query, this.body, this.key});
}

class FakeApiClient implements ApiClient {
  final calls = <ApiCall>[];
  ApiResponse<Map<String, dynamic>> response;
  Object? error;
  FakeApiClient(this.response);
  Future<ApiResponse<Map<String, dynamic>>> _record(ApiCall call) async {
    calls.add(call);
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(String path,
          {Map<String, dynamic>? queryParameters, bool includeAuth = true}) =>
      _record(ApiCall('GET', path, query: queryParameters));
  @override
  Future<ApiResponse<Map<String, dynamic>>> post(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      _record(ApiCall('POST', path, body: body, key: idempotencyKey));
  @override
  Future<ApiResponse<Map<String, dynamic>>> put(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      _record(ApiCall('PUT', path, body: body, key: idempotencyKey));
  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnsupportedError('Unexpected PATCH');
  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(String path,
          {Object? body, String? idempotencyKey, bool includeAuth = true}) =>
      throw UnsupportedError('Unexpected DELETE');
  @override
  Future<ApiResponse<Map<String, dynamic>>> postMultipart(String path,
          {required String fileField,
          required String filePath,
          List<int>? fileBytes,
          String? fileName,
          Map<String, String>? fields,
          String? idempotencyKey,
          bool includeAuth = true}) =>
      throw UnsupportedError('Unexpected multipart');
  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) =>
      throw UnsupportedError('Unexpected bytes');
}

void main() {
  const billId = '01930000-0000-7000-8200-000000000001';
  const key = '2ed3b701-a2c7-43b6-99b3-924382f01a31';
  final serverTime = DateTime.utc(2026, 11, 7, 12, 10);
  late Map<String, dynamic> h01;
  late FakeApiClient client;
  late RemoteBillRepository repository;
  late CreateBillInput create;
  late UpdateBillInput update;
  ApiResponse<Map<String, dynamic>> response(Map<String, dynamic> data) =>
      ApiResponse(
          data: data, requestId: 'req_remote_test', serverTime: serverTime);
  void request(String method, String path,
      {Map<String, dynamic>? query, Object? body, String? idempotencyKey}) {
    expect(client.calls.length, 1,
        reason: 'Repository must not retry or make extra requests');
    final actual = client.calls.single;
    expect(actual.method, method);
    expect(actual.path, path);
    expect(actual.query, query);
    expect(actual.body, body);
    expect(actual.key, idempotencyKey);
  }

  void decoded(BillDetailDto bill) {
    expect(bill.toJson(), h01);
    expect(bill.totalAmountVnd, 360000);
    expect(bill.items.map((i) => i.name), ['Pizza', 'Mì', 'Nước']);
    expect(bill.participantSummaries.map((p) => p.consumedVnd),
        [90000, 180000, 90000]);
  }

  setUp(() {
    final envelope = jsonDecode(
            File('test/features/bills/fixtures/h01.json').readAsStringSync())
        as Map<String, dynamic>;
    h01 = envelope['data'] as Map<String, dynamic>;
    client = FakeApiClient(ApiResponse.fromJson(envelope, (data) => data));
    repository = RemoteBillRepository(client);
    create = CreateBillInput(
        title: 'Bữa tối nhà mình',
        merchantName: 'Quán Nhà',
        purchaseDate: '2026-11-07',
        scope: 'GROUP',
        groupId: '01930000-0000-7000-8100-000000000001',
        items: [
          BillItemInput(
              name: 'Pizza',
              unit: 'phần',
              unitPriceVnd: 180000,
              quantity: ExactQuantity.parse('1'),
              categoryCode: ItemCategory.foodDrink,
              beneficiaryIds: const ['01930000-0000-7000-8000-000000000001'])
        ]);
    update = UpdateBillInput(
        expectedVersion: 7,
        title: create.title,
        merchantName: create.merchantName,
        purchaseDate: create.purchaseDate,
        scope: create.scope,
        groupId: create.groupId,
        items: create.items);
  });
  test(
      'listBills GET /bills sends every filter and decodes data.items with serverTime',
      () async {
    client.response = response({
      'items': [h01],
      'total': 1
    });
    const filter = BillFilterQuery(
        view: 'TRASH',
        fromDate: '2026-11-01',
        toDate: '2026-11-30',
        scope: 'GROUP',
        groupId: 'group_1',
        participantId: 'user_1',
        paymentStatus: 'UNPAID',
        limit: 15,
        offset: 30);
    final result = await repository.listBills(filter);
    request('GET', '/bills', query: {
      'view': 'TRASH',
      'from_date': '2026-11-01',
      'to_date': '2026-11-30',
      'scope': 'GROUP',
      'group_id': 'group_1',
      'participant_id': 'user_1',
      'payment_status': 'UNPAID',
      'limit': 15,
      'offset': 30
    });
    decoded(result.data.single);
    expect(result.fetchedAt, same(client.response.serverTime));
    expect(result.isFromStaleCache, false);
  });
  test(
      'listBills accepts empty items and omits unset optional query parameters',
      () async {
    client.response = response({'items': []});
    final result = await repository.listBills(const BillFilterQuery());
    request('GET', '/bills',
        query: {'view': 'VAULT', 'limit': 50, 'offset': 0});
    expect(result.data, isEmpty);
    expect(result.fetchedAt, serverTime);
    expect(result.isFromStaleCache, false);
  });
  test(
      'listBills fails on missing items instead of hiding a malformed response as empty',
      () async {
    client.response = response({
      'bills': [h01]
    });
    await expectLater(repository.listBills(const BillFilterQuery()),
        throwsA(isA<TypeError>()));
    expect(client.calls.length, 1);
  });
  test(
      'getBillDetail GET uses billId and preserves server timestamp and complete H01',
      () async {
    final result = await repository.getBillDetail(billId);
    request('GET', '/bills/$billId');
    decoded(result.data);
    expect(result.fetchedAt, serverTime);
    expect(result.isFromStaleCache, false);
  });
  test(
      'createDraft POST serializes only create input and passes original idempotency key',
      () async {
    final result = await repository.createDraft(create, idempotencyKey: key);
    request('POST', '/bills', body: create.toJson(), idempotencyKey: key);
    decoded(result);
    expect((client.calls.single.body as Map).containsKey('expected_version'),
        false);
    expect((client.calls.single.body as Map)['items'], [
      {
        'name': 'Pizza',
        'unit': 'phần',
        'unit_price_vnd': 180000,
        'quantity': '1',
        'category_code': 'FOOD_DRINK',
        'beneficiary_ids': ['01930000-0000-7000-8000-000000000001']
      }
    ]);
  });
  test('updateDraft PUT preserves input expected_version and idempotency key',
      () async {
    final result =
        await repository.updateDraft(billId, update, idempotencyKey: key);
    request('PUT', '/bills/$billId',
        body: {...create.toJson(), 'expected_version': 7}, idempotencyKey: key);
    decoded(result);
  });
  test(
      'BE14 forwards explicit adjustments and caches the returned draft offline',
      () async {
    sqfliteFfiInit();
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final repo = RemoteBillRepository(client,
        cacheStore: AccountReadCacheStore(db),
        userId: h01['owner_id'] as String);
    const payer = '01930000-0000-7000-8000-000000000002';
    const fields = {
      'payer_id': payer,
      'discount_vnd': 2000,
      'extra_fee_vnd': 500
    };
    client.response = response(
        {...h01, ...fields, 'status': 'DRAFT', 'total_amount_vnd': 358500});
    final input = CreateBillInput.fromJson({...create.toJson(), ...fields});
    final draft = await repo.createDraft(input, idempotencyKey: key);
    request('POST', '/bills',
        body: {...create.toJson(), ...fields}, idempotencyKey: key);
    client.calls.clear();
    await repo.updateDraft(
        draft.id, UpdateBillInput.fromJson({...update.toJson(), ...fields}),
        idempotencyKey: 'edit');
    request('PUT', '/bills/${draft.id}',
        body: {...update.toJson(), ...fields}, idempotencyKey: 'edit');
    client.error = const SocketException('offline');
    final cached = await repo.getBillDetail(draft.id);
    expect(cached.isFromStaleCache, isTrue);
    expect(cached.data.payerId, payer);
    expect(cached.data.subtotalVnd, 360000);
    expect(cached.data.discountVnd, 2000);
    expect(cached.data.extraFeeVnd, 500);
  });
  test('confirmBill POST sends expected_version and caller key', () async {
    decoded(await repository.confirmBill(billId,
        expectedVersion: 8, idempotencyKey: key));
    request('POST', '/bills/$billId/confirm',
        body: {'expected_version': 8}, idempotencyKey: key);
  });
  test('trashDraft POST sends expected_version and caller key', () async {
    decoded(await repository.trashDraft(billId,
        expectedVersion: 9, idempotencyKey: key));
    request('POST', '/bills/$billId/trash',
        body: {'expected_version': 9}, idempotencyKey: key);
  });
  test('restoreDraft POST sends expected_version and caller key', () async {
    decoded(await repository.restoreDraft(billId,
        expectedVersion: 10, idempotencyKey: key));
    request('POST', '/bills/$billId/restore',
        body: {'expected_version': 10}, idempotencyKey: key);
  });
  test('getCancelPreview GET decodes preview with nullable blocking fields',
      () async {
    final preview = {
      'bill_id': billId,
      'version': 2,
      'can_cancel': true,
      'block_code': null,
      'blocking_batch_id': null,
      'blocking_transfer_id': null,
      'owner_stats_reduction_vnd': 90000,
      'voided_obligations': [
        {
          'debtor_id': '01930000-0000-7000-8000-000000000002',
          'display_name': 'Bình',
          'before_vnd': 180000,
          'after_vnd': 0
        }
      ]
    };
    client.response = response(preview);
    final result = await repository.getCancelPreview(billId);
    request('GET', '/bills/$billId/cancel-preview');
    expect(result.toJson(), preview);
  });
  test('cancelBill POST sends expected_version, exact reason and caller key',
      () async {
    decoded(await repository.cancelBill(billId,
        expectedVersion: 11,
        reason: 'Hóa đơn nhập trùng',
        idempotencyKey: key));
    request('POST', '/bills/$billId/cancel',
        body: {'expected_version': 11, 'reason': 'Hóa đơn nhập trùng'},
        idempotencyKey: key);
  });
  final operations = <String, Future<Object?> Function()>{
    'listBills': () => repository.listBills(const BillFilterQuery()),
    'getBillDetail': () => repository.getBillDetail(billId),
    'createDraft': () => repository.createDraft(create, idempotencyKey: key),
    'updateDraft': () =>
        repository.updateDraft(billId, update, idempotencyKey: key),
    'confirmBill': () =>
        repository.confirmBill(billId, expectedVersion: 2, idempotencyKey: key),
    'trashDraft': () =>
        repository.trashDraft(billId, expectedVersion: 2, idempotencyKey: key),
    'restoreDraft': () => repository.restoreDraft(billId,
        expectedVersion: 2, idempotencyKey: key),
    'getCancelPreview': () => repository.getCancelPreview(billId),
    'cancelBill': () => repository.cancelBill(billId,
        expectedVersion: 2, reason: 'Trùng', idempotencyKey: key),
  };
  final errors = <Object>[
    const NetworkUncertainException(
        idempotencyKey: key,
        endpoint: '/bills/$billId/confirm',
        message: 'Unknown outcome'),
    const ApiError(
        statusCode: 409,
        code: 'VERSION_CONFLICT',
        message: 'Reload',
        details: {'expected_version': 2, 'current_version': 3},
        requestId: 'req_conflict'),
    const ApiError(
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        message: 'Invalid item',
        fieldErrors: {'items.0.quantity': 'NON_INTEGER_LINE_TOTAL'},
        requestId: 'req_validation'),
  ];
  for (final entry in operations.entries) {
    for (final error in errors) {
      test(
          '${entry.key} propagates identical ${error is ApiError ? error.code : 'NetworkUncertainException'} without retry',
          () async {
        client.error = error;
        await expectLater(entry.value(), throwsA(same(error)));
        expect(client.calls.length, 1);
      });
    }
  }
  group('repository provider selection', () {
    test('authenticated non-demo selects remote using apiClientProvider',
        () async {
      final container = ProviderContainer(overrides: [
        apiClientProvider.overrideWithValue(client),
        billSessionProvider.overrideWithValue(const SessionState(
            mode: AppMode.authenticated, userId: 'account_1'))
      ]);
      addTearDown(container.dispose);
      final repo = container.read(billRepositoryProvider);
      expect(repo, same(container.read(remoteBillRepositoryProvider)));
      decoded((await repo.getBillDetail(billId)).data);
      request('GET', '/bills/$billId');
    });
    test(
        'AppMode.guestOffline selects GuestBillRepository without instantiating the account client',
        () {
      final container = ProviderContainer(overrides: [
        billSessionProvider
            .overrideWithValue(const SessionState(mode: AppMode.guestOffline)),
        apiClientProvider.overrideWith(
            (ref) => throw StateError('Account client must not be read'))
      ]);
      addTearDown(container.dispose);
      expect(container.read(billRepositoryProvider), isA<GuestBillRepository>());
    });
    test(
        'AppMode.unauthenticated requires explicit repository without instantiating the account client',
        () {
      final container = ProviderContainer(overrides: [
        billSessionProvider.overrideWithValue(
            const SessionState(mode: AppMode.unauthenticated)),
        apiClientProvider.overrideWith(
            (ref) => throw StateError('Account client must not be read'))
      ]);
      addTearDown(container.dispose);
      expect(
          () => container.read(billRepositoryProvider),
          throwsA(isA<StateError>().having((e) => e.message, 'message',
              contains('Inject account or guest BillRepository'))));
    });
    test('demo needs explicit injection, even for an authenticated session',
        () {
      final container = ProviderContainer(overrides: [
        demoModeProvider.overrideWithValue(true),
        billSessionProvider.overrideWithValue(const SessionState(
            mode: AppMode.authenticated, userId: 'account_1')),
        apiClientProvider
            .overrideWith((ref) => throw StateError('Demo must not use remote'))
      ]);
      addTearDown(container.dispose);
      expect(() => container.read(billRepositoryProvider), throwsStateError);
    });
    test('explicit mock override stays compatible with all session/demo modes',
        () {
      final mock = MockBillRepository();
      for (final mode in AppMode.values) {
        for (final demo in [true, false]) {
          final container = ProviderContainer(overrides: [
            billRepositoryProvider.overrideWithValue(mock),
            billSessionProvider.overrideWithValue(SessionState(mode: mode)),
            demoModeProvider.overrideWithValue(demo),
            apiClientProvider.overrideWith((ref) =>
                throw StateError('Explicit override must not use remote'))
          ]);
          expect(container.read(billRepositoryProvider), same(mock));
          container.dispose();
        }
      }
    });
    test('switching from account to guest or logged-out never reuses remote',
        () {
      final session = StateProvider<SessionState>((ref) =>
          const SessionState(mode: AppMode.authenticated, userId: 'account_1'));
      final container = ProviderContainer(overrides: [
        billSessionProvider.overrideWith((ref) => ref.watch(session)),
        apiClientProvider.overrideWithValue(client)
      ]);
      addTearDown(container.dispose);
      expect(
          container.read(billRepositoryProvider), isA<RemoteBillRepository>());
      container.read(session.notifier).state =
          const SessionState(mode: AppMode.guestOffline);
      expect(container.read(billRepositoryProvider), isA<GuestBillRepository>());
      container.read(session.notifier).state =
          const SessionState(mode: AppMode.unauthenticated);
      expect(() => container.read(billRepositoryProvider), throwsStateError);
    });
  });
}
