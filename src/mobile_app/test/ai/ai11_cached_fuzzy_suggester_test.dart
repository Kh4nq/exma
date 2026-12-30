import 'dart:convert';
import 'dart:io';

import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../features/bills/remote_bill_repository_test.dart'
    show ApiCall, FakeApiClient;

class _SpyApiClient extends FakeApiClient {
  _SpyApiClient()
      : super(ApiResponse(
          data: const {},
          requestId: 'ai11-test',
          serverTime: DateTime.utc(2026, 12, 15, 10, 0),
        ));

  final Map<String, ApiResponse<Map<String, dynamic>> Function(String path)>
      postHandlers = {};

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    final handler = postHandlers[path];
    if (handler != null) {
      calls.add(ApiCall('POST', path, body: body, key: idempotencyKey));
      return handler(path);
    }
    return super.post(
      path,
      body: body,
      idempotencyKey: idempotencyKey,
      includeAuth: includeAuth,
    );
  }
}

class _CountingSource implements BeneficiaryHistorySource {
  _CountingSource(this.items);
  final List<BeneficiaryHistoryItem> items;
  int loadCalls = 0;

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async {
    loadCalls++;
    return items
        .where((item) =>
            item.scopeNamespace == scopeNamespace && item.groupId == groupId)
        .toList(growable: false);
  }
}

class _PlainSuggester implements BeneficiarySuggester {
  @override
  Future<BeneficiarySuggestion?> suggest({
    required String itemName,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
  }) async {
    if (itemName.contains('Phở')) {
      return const BeneficiarySuggestion(
        beneficiaryIds: ['an'],
        matchCount: 1,
        reasonText: 'plain',
      );
    }
    return null;
  }
}

BillDetail _makeBill(
  String id, {
  String ownerId = 'an',
  BillStatus status = BillStatus.confirmed,
  String? groupId,
  int version = 1,
  String? confirmedAt = '2026-12-15T09:00:00Z',
  required List<({String name, List<String> ids, String category})> items,
}) {
  return BillDetail.fromJson({
    ...BillFixtures.h01.toJson(),
    'id': id,
    'owner_id': ownerId,
    'payer_id': ownerId,
    'scope': groupId == null ? 'DIRECT' : 'GROUP',
    'group_id': groupId,
    'status': status.jsonValue,
    'version': version,
    'confirmed_at': confirmedAt,
    'items': [
      for (var i = 0; i < items.length; i++)
        {
          'id': '$id-item-$i',
          'name': items[i].name,
          'unit': 'phần',
          'quantity': '1',
          'unit_price_vnd': 10000 * items[i].ids.length,
          'line_total_vnd': 10000 * items[i].ids.length,
          'category_code': items[i].category,
          'allocations': [
            for (final idVal in items[i].ids)
              {
                'beneficiary_id': idVal,
                'display_name': idVal,
                'share_amount_vnd': 10000,
              },
          ],
        },
    ],
  });
}

Future<void> _seedAccountCache(
  AccountReadCacheStore cache, {
  required String userId,
  required List<BillDetail> bills,
  required DateTime fetchedAt,
  bool asVaultList = false,
}) async {
  if (asVaultList) {
    await cache.put(
      userId: userId,
      entityType: 'BILL_LIST',
      entityId: 'vault:default',
      payload: {'items': bills.map((b) => b.toJson()).toList()},
      version: 1,
      fetchedAt: fetchedAt,
    );
    return;
  }
  for (final bill in bills) {
    await cache.put(
      userId: userId,
      entityType: 'BILL',
      entityId: bill.id,
      payload: bill.toJson(),
      version: bill.version,
      fetchedAt: fetchedAt,
    );
  }
}

KeywordCategoryClassifier _loadClassifier() =>
    KeywordCategoryClassifier.fromJson(
      File(categoryKeywordsAsset).readAsStringSync(),
    );

void main() {
  sqfliteFfiInit();

  test('1. cold cache returns null/empty with 0 HTTP requests', () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final api = _SpyApiClient();
    final repo = RemoteBillRepository(
      api,
      cacheStore: AccountReadCacheStore(db),
      userId: 'an',
    );
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: AccountReadCacheStore(db),
      userId: 'an',
    );
    final suggester = HistoryBeneficiarySuggester(source);

    expect(
      await suggester.suggest(
        itemName: 'Phở bò',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh'],
      ),
      isNull,
    );
    expect(
      await suggester.suggestBatch(
        itemNames: const ['Phở bò', 'Bún chả'],
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh'],
      ),
      isEmpty,
    );
    expect(api.calls, isEmpty);
  });

  test('2. warm SQLite cache serves suggestions with 0 HTTP requests',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = AccountReadCacheStore(db);
    final api = _SpyApiClient();
    final now = DateTime.utc(2026, 12, 15, 10, 0);
    await _seedAccountCache(
      cache,
      userId: 'an',
      fetchedAt: now,
      bills: [
        _makeBill('b1', items: [
          (name: 'Cơm tấm sườn', ids: ['binh'], category: 'FOOD_DRINK'),
        ]),
      ],
    );
    final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'an');
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: cache,
      userId: 'an',
      now: () => now,
    );
    final suggester = HistoryBeneficiarySuggester(source);

    final res = await suggester.suggest(
      itemName: 'Cơm tấm sườn',
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh'],
    );
    expect(res!.beneficiaryIds, ['binh']);
    expect(res.confidence, 1.0);
    expect(api.calls, isEmpty);
  });

  test(
      '3. auto-refreshes local cache after RemoteBillRepository.confirmBill with 0 HTTP calls during suggestion',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = AccountReadCacheStore(db);
    final api = _SpyApiClient();
    final now = DateTime.utc(2026, 12, 15, 10, 0);
    final draft = _makeBill(
      'b-confirm',
      status: BillStatus.draft,
      version: 1,
      confirmedAt: null,
      items: [
        (name: 'Bánh cuốn nóng', ids: ['chi'], category: 'FOOD_DRINK')
      ],
    );
    final confirmed = _makeBill(
      'b-confirm',
      status: BillStatus.confirmed,
      version: 2,
      confirmedAt: '2026-12-15T10:05:00Z',
      items: [
        (name: 'Bánh cuốn nóng', ids: ['chi'], category: 'FOOD_DRINK')
      ],
    );
    await _seedAccountCache(cache,
        userId: 'an', bills: [draft], fetchedAt: now, asVaultList: true);
    api.postHandlers['/bills/b-confirm/confirm'] = (_) => ApiResponse(
          data: confirmed.toJson(),
          requestId: 'confirm-1',
          serverTime: now.add(const Duration(minutes: 5)),
        );

    final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'an');
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: cache,
      userId: 'an',
      now: () => now.add(const Duration(minutes: 6)),
    );
    final suggester = HistoryBeneficiarySuggester(source);

    expect(
      await suggester.suggest(
        itemName: 'Bánh cuốn nóng',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'chi'],
      ),
      isNull,
    );
    expect(api.calls, isEmpty);

    await repo.confirmBill('b-confirm',
        expectedVersion: 1, idempotencyKey: 'k1');
    expect(api.calls.length, 1);
    api.calls.clear();

    final afterConfirm = await suggester.suggest(
      itemName: 'Bánh cuốn nóng',
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'chi'],
    );
    expect(afterConfirm!.beneficiaryIds, ['chi']);
    expect(api.calls, isEmpty);
  });

  test(
      '4. auto-invalidates cancelled bill in cache after RemoteBillRepository.cancelBill',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = AccountReadCacheStore(db);
    final api = _SpyApiClient();
    final now = DateTime.utc(2026, 12, 15, 10, 0);
    final confirmed = _makeBill('b-cancel', version: 1, items: [
      (name: 'Trà đào cam sả', ids: ['binh'], category: 'FOOD_DRINK')
    ]);
    final cancelled =
        _makeBill('b-cancel', status: BillStatus.cancelled, version: 2, items: [
      (name: 'Trà đào cam sả', ids: ['binh'], category: 'FOOD_DRINK')
    ]);
    await _seedAccountCache(cache,
        userId: 'an', bills: [confirmed], fetchedAt: now);
    api.postHandlers['/bills/b-cancel/cancel'] = (_) => ApiResponse(
          data: cancelled.toJson(),
          requestId: 'cancel-1',
          serverTime: now.add(const Duration(minutes: 2)),
        );

    final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'an');
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: cache,
      userId: 'an',
      now: () => now.add(const Duration(minutes: 3)),
    );
    final suggester = HistoryBeneficiarySuggester(source);

    expect(
      (await suggester.suggest(
        itemName: 'Trà đào cam sả',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh'],
      ))!
          .beneficiaryIds,
      ['binh'],
    );

    await repo.cancelBill('b-cancel',
        expectedVersion: 1, reason: 'duplicate', idempotencyKey: 'k2');
    api.calls.clear();

    expect(
      await suggester.suggest(
        itemName: 'Trà đào cam sả',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh'],
      ),
      isNull,
    );
    expect(api.calls, isEmpty);
  });

  test('5. stale cache is rejected by default and readable only when allowed',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = AccountReadCacheStore(db);
    final api = _SpyApiClient();
    final now = DateTime.utc(2026, 12, 15, 10, 0);
    await _seedAccountCache(
      cache,
      userId: 'an',
      fetchedAt: now.subtract(const Duration(days: 9)),
      bills: [
        _makeBill('b-old', items: [
          (name: 'Bún riêu', ids: ['binh'], category: 'FOOD_DRINK'),
        ]),
      ],
    );
    await _seedAccountCache(
      cache,
      userId: 'an',
      fetchedAt: now.subtract(const Duration(hours: 2)),
      bills: [
        _makeBill('b-fresh', items: [
          (name: 'Hủ tiếu', ids: ['chi'], category: 'FOOD_DRINK'),
        ]),
      ],
    );

    final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'an');
    final strictSource = BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: cache,
      userId: 'an',
      maxCacheAge: const Duration(days: 7),
      now: () => now,
    );
    final strictSuggester = HistoryBeneficiarySuggester(strictSource);

    expect(
      await strictSuggester.suggest(
        itemName: 'Bún riêu',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );
    expect(strictSource.lastLoadSkippedStaleCache, isTrue);
    expect(
      (await strictSuggester.suggest(
        itemName: 'Hủ tiếu',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['chi'],
    );

    final permissiveSource = BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: cache,
      userId: 'an',
      maxCacheAge: const Duration(days: 7),
      allowStaleCache: true,
      now: () => now,
    );
    expect(
      (await HistoryBeneficiarySuggester(permissiveSource).suggest(
        itemName: 'Bún riêu',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['binh'],
    );
    expect(api.calls, isEmpty);
  });

  test('6. strict isolation across accounts, logout clear, and guest mode',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = AccountReadCacheStore(db);
    final api = _SpyApiClient();
    final now = DateTime.utc(2026, 12, 15, 10, 0);

    await _seedAccountCache(cache, userId: 'an', fetchedAt: now, bills: [
      _makeBill('b-an', items: [
        (name: 'Lẩu Thái', ids: ['binh'], category: 'FOOD_DRINK'),
      ]),
    ]);
    await _seedAccountCache(cache, userId: 'binh', fetchedAt: now, bills: [
      _makeBill('b-binh', ownerId: 'binh', items: [
        (name: 'Lẩu Thái', ids: ['chi'], category: 'FOOD_DRINK'),
      ]),
    ]);

    final sourceAn = BillRepositoryBeneficiaryHistorySource(
      repository: RemoteBillRepository(api, cacheStore: cache, userId: 'an'),
      scopeNamespace: 'user:an',
      localDb: db,
      cacheStore: cache,
      userId: 'an',
      now: () => now,
    );
    final sourceBinh = BillRepositoryBeneficiaryHistorySource(
      repository: RemoteBillRepository(api, cacheStore: cache, userId: 'binh'),
      scopeNamespace: 'user:binh',
      localDb: db,
      cacheStore: cache,
      userId: 'binh',
      now: () => now,
    );

    expect(
      await sourceAn.load(scopeNamespace: 'user:binh', groupId: null),
      isEmpty,
    );
    expect(
      (await HistoryBeneficiarySuggester(sourceAn).suggest(
        itemName: 'Lẩu Thái',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['binh'],
    );
    expect(
      (await HistoryBeneficiarySuggester(sourceBinh).suggest(
        itemName: 'Lẩu Thái',
        scopeNamespace: 'user:binh',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['chi'],
    );

    await cache.clearForUser('an');
    expect(
      await HistoryBeneficiarySuggester(sourceAn).suggest(
        itemName: 'Lẩu Thái',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );
    expect(
      (await HistoryBeneficiarySuggester(sourceBinh).suggest(
        itemName: 'Lẩu Thái',
        scopeNamespace: 'user:binh',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['chi'],
    );
    expect(api.calls, isEmpty);
  });

  test('7. guest SQLite cache auto-refreshes on confirmBill with 0 HTTP calls',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    addTearDown(db.close);
    final guestRepo = GuestBillRepository(db);
    await guestRepo.upsertParticipant('guest_02', 'Bình');
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: guestRepo,
      scopeNamespace: 'guest:local',
      localDb: db,
    );
    final suggester = HistoryBeneficiarySuggester(source);

    final draft = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Khách',
        purchaseDate: '2026-12-15',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Bún đậu mắm tôm',
            unit: 'suất',
            unitPriceVnd: 55000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const ['guest_02'],
          ),
        ],
      ),
      idempotencyKey: 'g1',
    );
    expect(
      await suggester.suggest(
        itemName: 'Bún đậu mắm tôm',
        scopeNamespace: 'guest:local',
        allowedParticipantIds: const ['guest_0001', 'guest_02'],
      ),
      isNull,
    );

    await guestRepo.confirmBill(draft.id,
        expectedVersion: draft.version, idempotencyKey: 'g2');
    final res = await suggester.suggest(
      itemName: 'Bún đậu',
      scopeNamespace: 'guest:local',
      allowedParticipantIds: const ['guest_0001', 'guest_02'],
    );
    expect(res!.beneficiaryIds, ['guest_02']);
    expect(res.confidence, greaterThanOrEqualTo(0.65));
  });

  test('8. Vietnamese Unicode NFC/NFD and Đ/đ normalize identically', () async {
    // NFD combining marks for "Cà phê đen đá"
    const nfd = 'Ca\u0300 phe\u0302 \u0111en \u0111a\u0301';
    final source = InMemoryBeneficiaryHistory([
      BeneficiaryHistoryItem(
        billId: 'b1',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'CÀ PHÊ ĐEN ĐÁ',
        beneficiaryIds: const ['binh'],
      ),
    ]);
    final res = await HistoryBeneficiarySuggester(source).suggest(
      itemName: nfd,
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh'],
    );
    expect(res!.beneficiaryIds, ['binh']);
    expect(res.confidence, 1.0);
  });

  test('9. Vietnamese fuzzy matching handles realistic phrase variants',
      () async {
    final source = InMemoryBeneficiaryHistory([
      BeneficiaryHistoryItem(
        billId: 'b1',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Cà phê sữa đá',
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b2',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Phở bò tái chín',
        beneficiaryIds: const ['chi'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b3',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Trà sữa trân châu đường đen',
        beneficiaryIds: const ['an', 'chi'],
      ),
    ]);
    final suggester = HistoryBeneficiarySuggester(source);

    final r1 = await suggester.suggest(
      itemName: 'Ca phe sua',
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh', 'chi'],
    );
    expect(r1!.beneficiaryIds, ['binh']);
    expect(r1.confidence, inInclusiveRange(0.65, 0.95));

    final r2 = await suggester.suggest(
      itemName: 'Phở bò',
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh', 'chi'],
    );
    expect(r2!.beneficiaryIds, ['chi']);

    final r3 = await suggester.suggest(
      itemName: 'Tra sua tran chau',
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh', 'chi'],
    );
    expect(r3!.beneficiaryIds, ['an', 'chi']);
  });

  test(
      '10. Vietnamese i/y orthography & typo match while distinct items stay null',
      () async {
    final source = InMemoryBeneficiaryHistory([
      BeneficiaryHistoryItem(
        billId: 'b1',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Bánh mì thịt',
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b2',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Cà phê đen',
        beneficiaryIds: const ['chi'],
      ),
    ]);
    final suggester = HistoryBeneficiarySuggester(source);

    expect(
      (await suggester.suggest(
        itemName: 'Bánh mỳ thịt',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['binh'],
    );
    expect(
      (await suggester.suggest(
        itemName: 'Cà phê denn',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ))!
          .beneficiaryIds,
      ['chi'],
    );
    expect(
      await suggester.suggest(
        itemName: 'Cà phê sữa',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );
    expect(
      await suggester.suggest(
        itemName: 'Bún bò Huế',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );
  });

  test('11. ambiguous fuzzy match abstains instead of guessing wrong person',
      () async {
    final source = InMemoryBeneficiaryHistory([
      BeneficiaryHistoryItem(
        billId: 'b1',
        scopeNamespace: 'user:an',
        groupId: 'g1',
        status: BillStatus.confirmed,
        itemName: 'Cà phê sữa đá',
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b2',
        scopeNamespace: 'user:an',
        groupId: 'g1',
        status: BillStatus.confirmed,
        itemName: 'Cà phê sữa nóng',
        beneficiaryIds: const ['chi'],
      ),
    ]);
    final res = await HistoryBeneficiarySuggester(source).suggest(
      itemName: 'Cà phê sữa',
      scopeNamespace: 'user:an',
      groupId: 'g1',
      allowedParticipantIds: const ['an', 'binh', 'chi'],
    );
    expect(res, isNull);
  });

  test(
      '12. category fallback requires >= 2 dominant bills and yields to exact/fuzzy',
      () async {
    final classifier = _loadClassifier();
    final baseItems = <BeneficiaryHistoryItem>[
      BeneficiaryHistoryItem(
        billId: 'b1',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Bún chả',
        categoryCode: 'FOOD_DRINK',
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b2',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Trà đá',
        categoryCode: 'FOOD_DRINK',
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b3',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Grab',
        categoryCode: 'TRANSPORT',
        beneficiaryIds: const ['chi'],
      ),
    ];
    final source = InMemoryBeneficiaryHistory(baseItems);
    final suggester =
        HistoryBeneficiarySuggester(source, categoryClassifier: classifier);

    final foodFallback = await suggester.suggest(
      itemName: 'Pizza hải sản',
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh', 'chi'],
    );
    expect(foodFallback!.beneficiaryIds, ['binh']);
    expect(foodFallback.confidence, inInclusiveRange(0.55, 0.72));

    // Only 1 TRANSPORT bill -> too weak -> null.
    expect(
      await suggester.suggest(
        itemName: 'BeBike',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );

    // Ambiguous 50/50 split in FOOD_DRINK -> abstains.
    final tiedSource = InMemoryBeneficiaryHistory([
      ...baseItems,
      BeneficiaryHistoryItem(
        billId: 'b4',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Hủ tiếu',
        categoryCode: 'FOOD_DRINK',
        beneficiaryIds: const ['chi'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b5',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Mì Quảng',
        categoryCode: 'FOOD_DRINK',
        beneficiaryIds: const ['chi'],
      ),
    ]);
    expect(
      await HistoryBeneficiarySuggester(tiedSource,
              categoryClassifier: classifier)
          .suggest(
        itemName: 'Pizza hải sản',
        scopeNamespace: 'user:an',
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );
  });

  test(
      '13. recent group fallback uses latest bills in group only and abstains on ties',
      () async {
    final source = InMemoryBeneficiaryHistory([
      BeneficiaryHistoryItem(
        billId: 'g-b1',
        scopeNamespace: 'user:an',
        groupId: 'grp-1',
        status: BillStatus.confirmed,
        itemName: 'Món lạ 1',
        categoryCode: 'UNCATEGORIZED',
        recordedAt: DateTime.utc(2026, 12, 14),
        beneficiaryIds: const ['an', 'binh', 'chi'],
      ),
      BeneficiaryHistoryItem(
        billId: 'g-b2',
        scopeNamespace: 'user:an',
        groupId: 'grp-1',
        status: BillStatus.confirmed,
        itemName: 'Món lạ 2',
        categoryCode: 'UNCATEGORIZED',
        recordedAt: DateTime.utc(2026, 12, 15),
        beneficiaryIds: const ['an', 'binh', 'chi'],
      ),
      BeneficiaryHistoryItem(
        billId: 'direct-1',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Món lạ 3',
        categoryCode: 'UNCATEGORIZED',
        recordedAt: DateTime.utc(2026, 12, 15),
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'direct-2',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Món lạ 4',
        categoryCode: 'UNCATEGORIZED',
        recordedAt: DateTime.utc(2026, 12, 15),
        beneficiaryIds: const ['binh'],
      ),
    ]);
    final suggester = HistoryBeneficiarySuggester(source);

    final groupRes = await suggester.suggest(
      itemName: 'Khoản chưa phân loại XYZ',
      scopeNamespace: 'user:an',
      groupId: 'grp-1',
      allowedParticipantIds: const ['an', 'binh', 'chi'],
    );
    expect(groupRes!.beneficiaryIds, ['an', 'binh', 'chi']);
    expect(groupRes.confidence, inInclusiveRange(0.50, 0.66));

    // groupId == null never triggers group fallback.
    expect(
      await suggester.suggest(
        itemName: 'Khoản chưa phân loại XYZ',
        scopeNamespace: 'user:an',
        groupId: null,
        allowedParticipantIds: const ['an', 'binh', 'chi'],
      ),
      isNull,
    );
  });

  test(
      '14. suggestBatch loads once, preserves indices, and extension fallback works on plain BeneficiarySuggester',
      () async {
    final counting = _CountingSource([
      BeneficiaryHistoryItem(
        billId: 'b1',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Cà phê đen',
        categoryCode: 'FOOD_DRINK',
        beneficiaryIds: const ['binh'],
      ),
      BeneficiaryHistoryItem(
        billId: 'b2',
        scopeNamespace: 'user:an',
        groupId: null,
        status: BillStatus.confirmed,
        itemName: 'Bánh mì thịt',
        categoryCode: 'FOOD_DRINK',
        beneficiaryIds: const ['binh'],
      ),
    ]);
    final suggester = HistoryBeneficiarySuggester(
      counting,
      categoryClassifier: _loadClassifier(),
    );
    final batch = await suggester.suggestBatch(
      itemNames: const ['Cà phê đen', '   ', 'Bánh mỳ thịt', 'Tiền nhà'],
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an', 'binh'],
      categoryCodes: const [null, null, null, 'UTILITIES'],
    );
    expect(counting.loadCalls, 1);
    expect(batch.keys.toSet(), {0, 2});
    expect(batch[0]!.confidence, 1.0);
    expect(batch[2]!.beneficiaryIds, ['binh']);
    expect(batch.containsKey(1), isFalse);
    expect(batch.containsKey(3), isFalse);

    final plain = _PlainSuggester();
    final plainBatch = await plain.suggestBatch(
      itemNames: const ['Phở bò', 'Nước suối'],
      scopeNamespace: 'user:an',
      allowedParticipantIds: const ['an'],
    );
    expect(plainBatch.keys.toSet(), {0});
    expect(plainBatch[0]!.beneficiaryIds, ['an']);
  });

  test(
      'FE14 edits during a pending batch preserve original indices and categories',
      () async {
    final names = [' ', 'Món mới'];
    final categories = <String?>[null, 'FOOD_DRINK'];
    final source = _CountingSource([
      for (final id in ['a', 'b'])
        BeneficiaryHistoryItem(
            billId: id,
            scopeNamespace: 'user:an',
            groupId: null,
            status: BillStatus.confirmed,
            itemName: 'Cơm gà',
            categoryCode: 'FOOD_DRINK',
            beneficiaryIds: ['an'])
    ]);
    final BeneficiarySuggester suggester = HistoryBeneficiarySuggester(source);
    final pending = suggester.suggestBatch(
        itemNames: names,
        categoryCodes: categories,
        scopeNamespace: 'user:an',
        allowedParticipantIds: ['an']);
    names.clear();
    categories.clear();
    final result = await pending;
    expect(result.keys, [1]);
    expect(result[1]!.beneficiaryIds, ['an']);
    expect(source.loadCalls, 1);
  });

  group('AI11 audit', () {
    final now = DateTime.utc(2026, 12, 15, 10);
    late ExmaLocalDb db;
    late AccountReadCacheStore cache;
    late _SpyApiClient api;
    late RemoteBillRepository repo;
    late BillRepositoryBeneficiaryHistorySource source;
    BillDetail bill(String id, String who,
            {int version = 1, BillStatus status = BillStatus.confirmed}) =>
        _makeBill(id, status: status, version: version, items: [
          (name: 'Cơm gà', ids: [who], category: 'FOOD_DRINK')
        ]);
    Future<void> seed(BillDetail b, {bool list = false, int days = 0}) =>
        _seedAccountCache(cache,
            userId: 'an',
            bills: [b],
            fetchedAt: now.subtract(Duration(days: days)),
            asVaultList: list);
    Future<List<BeneficiaryHistoryItem>> read() =>
        source.load(scopeNamespace: 'user:an', groupId: null);

    setUp(() {
      db = ExmaLocalDb(
          factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      cache = AccountReadCacheStore(db);
      api = _SpyApiClient();
      repo = RemoteBillRepository(api, cacheStore: cache, userId: 'an');
      source = BillRepositoryBeneficiaryHistorySource(
          repository: repo,
          scopeNamespace: 'user:an',
          localDb: db,
          cacheStore: cache,
          now: () => now);
    });

    for (final code in [403, 404]) {
      test('detail $code invalidates even a fresh vault copy on restart',
          () async {
        await seed(bill('x', 'an'), list: true);
        await seed(bill('x', 'an'));
        expect(await read(), hasLength(1));
        api.error =
            ApiError(statusCode: code, code: 'DENIED', message: 'denied');
        await expectLater(repo.getBillDetail('x'), throwsA(isA<ApiError>()));
        api.calls.clear();
        expect(await read(), isEmpty);
        source.invalidateCache();
        expect(await read(), isEmpty);
        expect(api.calls, isEmpty);
      });
    }

    test('version wins, cancellation vetoes ties and stale newer versions',
        () async {
      await seed(bill('x', 'an', version: 2), days: 1);
      await seed(bill('x', 'chi'), list: true);
      expect((await read()).single.beneficiaryIds, ['an']);
      await seed(bill('x', 'chi', version: 3), list: true);
      expect((await read()).single.beneficiaryIds, ['chi']);
      await seed(bill('x', 'an', version: 3, status: BillStatus.cancelled),
          days: 1);
      expect(await read(), isEmpty);
      await seed(bill('x', 'an', version: 4, status: BillStatus.cancelled),
          days: 9);
      expect(await read(), isEmpty);
      await seed(bill('x', 'an', version: 3));
      await seed(bill('x', 'chi', version: 3, status: BillStatus.cancelled),
          list: true);
      expect(await read(), isEmpty);
    });

    test(
        'same version detail wins over later list, mismatched cache key rejected',
        () async {
      await seed(bill('x', 'an'), days: 1);
      await seed(bill('x', 'chi'), list: true);
      expect((await read()).single.beneficiaryIds, ['an']);
      await cache.put(
          userId: 'an',
          entityType: 'BILL',
          entityId: 'x',
          payload: bill('wrong', 'chi').toJson(),
          version: 1,
          fetchedAt: now);
      expect(await read(), isEmpty);
    });

    test('offsetting negative shares and mismatched account scopes fail closed',
        () async {
      final payload = bill('x', 'an').toJson();
      payload['items'][0]['allocations'] = [
        {'beneficiary_id': 'an', 'share_amount_vnd': 10001},
        {'beneficiary_id': 'bo', 'share_amount_vnd': -1},
      ];
      await cache.put(
          userId: 'an',
          entityType: 'BILL',
          entityId: 'x',
          payload: payload,
          version: 1,
          fetchedAt: now);
      expect(await read(), isEmpty);
      await seed(bill('x', 'an'));
      final wrongScope = BillRepositoryBeneficiaryHistorySource(
          repository: repo,
          scopeNamespace: 'user:bo',
          userId: 'an',
          localDb: db,
          now: () => now);
      expect(await wrongScope.load(scopeNamespace: 'user:bo', groupId: null),
          isEmpty);
    });

    test('same-length in-place edit and clear/reseed cannot collide', () async {
      await seed(bill('x', 'an'));
      expect((await read()).single.beneficiaryIds, ['an']);
      await (await db.database).update('account_read_cache',
          {'payload_json': jsonEncode(bill('x', 'bo').toJson())});
      expect((await read()).single.beneficiaryIds, ['bo']);
      await cache.clearForUser('an');
      await seed(bill('y', 'an'));
      expect((await read()).single.billId, 'y');
    });

    test(
        'expiry is checked on a warm snapshot, stale cancellation blocks an older detail',
        () async {
      var clock = now;
      source = BillRepositoryBeneficiaryHistorySource(
          repository: repo,
          scopeNamespace: 'user:an',
          localDb: db,
          cacheStore: cache,
          now: () => clock);
      await seed(bill('x', 'an'));
      expect(await read(), hasLength(1));
      clock = now.add(const Duration(days: 8));
      expect(await read(), isEmpty);
      expect(source.lastLoadSkippedStaleCache, isTrue);
      clock = now;
      await seed(bill('x', 'an', version: 2, status: BillStatus.cancelled),
          days: 9, list: true);
      expect(await read(), isEmpty);
      expect(api.calls, isEmpty);
    });

    test('a repeated item on one bill cannot trigger category fallback',
        () async {
      final suggester = HistoryBeneficiarySuggester(InMemoryBeneficiaryHistory([
        for (final name in ['Cơm gà', 'Bún bò'])
          BeneficiaryHistoryItem(
              billId: 'x',
              scopeNamespace: 'user:an',
              groupId: 'g',
              status: BillStatus.confirmed,
              itemName: name,
              categoryCode: 'FOOD_DRINK',
              beneficiaryIds: ['an'])
      ]));
      expect(
          await suggester.suggestBatch(
              itemNames: ['Trà đào'],
              groupId: 'g',
              scopeNamespace: 'user:an',
              allowedParticipantIds: ['an'],
              categoryCodes: ['FOOD_DRINK']),
          isEmpty);
    });

    test('concurrent groups stay isolated and disposal rejects pending SQL',
        () async {
      await seed(bill('x', 'an'));
      final results = await Future.wait(
          [read(), source.load(scopeNamespace: 'user:an', groupId: 'other')]);
      expect(results.first.single.billId, 'x');
      expect(results.last, isEmpty);
      final pending = read();
      source.dispose();
      await expectLater(pending, throwsStateError);
    });

    test(
        'exact confidence reflects distinct bill votes, retaining ID tie break',
        () async {
      await seed(bill('x', 'an'));
      await seed(bill('y', 'bo'));
      final BeneficiarySuggester suggester =
          HistoryBeneficiarySuggester(source);
      Future<BeneficiarySuggestion?> pick() => suggester.suggest(
          itemName: 'Cơm gà',
          scopeNamespace: 'user:an',
          allowedParticipantIds: ['an', 'bo']);
      final tied = await pick();
      expect(tied!.beneficiaryIds, ['an']);
      expect(tied.confidence, 0.5);
      await seed(bill('z', 'bo'));
      expect((await pick())!.confidence, closeTo(2 / 3, 0.001));
    });

    test('fuzzy does not confuse changed ingredients, sizes or single tokens',
        () async {
      for (final pair in [
        ('Trà sữa trân châu đen', 'Trà sữa trân châu trắng'),
        ('Cơm rang tôm', 'Cơm rang cốm'),
        ('Cà phê sữa đá size 500', 'Cà phê sữa đá size 600'),
        ('Bánh', 'Bánh mì'),
      ]) {
        final suggester =
            HistoryBeneficiarySuggester(InMemoryBeneficiaryHistory([
          BeneficiaryHistoryItem(
              billId: 'x',
              scopeNamespace: 'user:an',
              groupId: null,
              status: BillStatus.confirmed,
              itemName: pair.$1,
              beneficiaryIds: ['an'])
        ]));
        expect(
            await suggester.suggest(
                itemName: pair.$2,
                scopeNamespace: 'user:an',
                allowedParticipantIds: ['an']),
            isNull,
            reason: pair.toString());
      }
    });
  });

  test('Repeated batches remap reordered rows and respect category edits', () async {
    final source = _CountingSource([
      for (final id in ['one','two'])
        BeneficiaryHistoryItem(
          billId: id,
          scopeNamespace: 'user:an',
          groupId: null,
          status: BillStatus.confirmed,
          itemName: 'Phở',
          categoryCode: 'FOOD_DRINK',
          beneficiaryIds: ['binh'],
        )
    ]);
    final suggester = HistoryBeneficiarySuggester(source);
    Future<Map<int, BeneficiarySuggestion>> run(List<String> names, List<String> categories) =>
        suggester.suggestBatch(
            itemNames: names,
            categoryCodes: categories,
            scopeNamespace: 'user:an',
            allowedParticipantIds: ['binh']);
    expect((await run(['Phở', 'Xe'], ['FOOD_DRINK', 'TRANSPORT'])).keys, [0]);
    expect((await run(['Xe', 'Phở'], ['TRANSPORT', 'FOOD_DRINK'])).keys, [1]);
    expect((await run(['Xe', 'Phở'], ['FOOD_DRINK', 'FOOD_DRINK'])).keys, [0,1]);
  });

  test('Repeated batch rechecks history, group and allowed people', () async {
    BeneficiaryHistoryItem row(String id) => BeneficiaryHistoryItem(
          billId: 'bill',
          scopeNamespace: 'user:an',
          groupId: 'group',
          status: BillStatus.confirmed,
          itemName: 'Phở',
          beneficiaryIds: [id],
        );
    final source = _CountingSource([row('binh')]);
    final suggester = HistoryBeneficiarySuggester(source);
    Future<List<String>?> read(
        {String group = 'group', List<String> ids = const ['binh', 'chi']}) async {
      final result = await suggester.suggestBatch(
          itemNames: ['Phở'],
          scopeNamespace: 'user:an',
          groupId: group,
          allowedParticipantIds: ids);
      return result[0]?.beneficiaryIds;
    }

    expect(await read(), ['binh']);
    expect(await read(), ['binh']);
    expect(await read(ids: ['chi']), isNull);
    expect(await read(), ['binh']);
    source.items[0] = row('chi');
    expect(await read(), ['chi']);
    expect(await read(group: 'other'), isNull);
    expect(source.loadCalls, 6);
  });

  for (final diverse in [false, true]) {
    final distinct = diverse ? 300 : 10;
    test('benchmark: 20 items, $distinct unique names, zero HTTP', () async {
      final db = ExmaLocalDb(
          factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      final cache = AccountReadCacheStore(db);
      final api = _SpyApiClient();
      final now = DateTime.utc(2026, 12, 15, 10, 0);

      final dishes = [
        ('Cà phê đen', ['binh'], 'FOOD_DRINK'),
        ('Cà phê sữa đá', ['chi'], 'FOOD_DRINK'),
        ('Phở bò tái chín', ['an', 'binh'], 'FOOD_DRINK'),
        ('Bánh mì thịt', ['binh'], 'FOOD_DRINK'),
        ('Trà sữa trân châu đường đen', ['an', 'chi'], 'FOOD_DRINK'),
        ('Bún đậu mắm tôm', ['an', 'binh', 'chi'], 'FOOD_DRINK'),
        ('Cơm tấm sườn bì', ['binh'], 'FOOD_DRINK'),
        ('Grab đi ăn', ['an', 'binh', 'chi'], 'TRANSPORT'),
        ('Nước suối Aquafina', ['an'], 'FOOD_DRINK'),
        ('Lẩu Thái hải sản', ['an', 'binh', 'chi'], 'FOOD_DRINK'),
      ];
      // Synthetic menu, fixed order. Keep shared prefixes but vary ingredients
      // and preparation instead of appending a unique id to the same few names.
      if (diverse) {
        const bases = [
          'Cơm',
          'Mì',
          'Bún',
          'Phở',
          'Bánh mì',
          'Cháo',
          'Miến',
          'Gỏi',
          'Hủ tiếu',
          'Bánh cuốn'
        ];
        const toppings = [
          'bò',
          'gà',
          'tôm',
          'cá',
          'mực',
          'thịt heo',
          'vịt',
          'nấm',
          'đậu hũ',
          'lươn'
        ];
        const styles = ['xào', 'nướng', 'sốt tiêu'];
        for (final base in bases) {
          for (final topping in toppings) {
            for (final style in styles) {
              if (dishes.length == distinct) break;
              dishes.add((
                '$base $topping $style',
                dishes[dishes.length % 10].$2,
                'FOOD_DRINK'
              ));
            }
          }
        }
      }
      int dishIndex(int b, int k) =>
          ((diverse ? 3 * b : b) + k) % dishes.length;
      final bills = <BillDetail>[
        for (var b = 0; b < 100; b++)
          _makeBill(
            'bench-bill-$b',
            groupId: 'grp-bench',
            confirmedAt: now.subtract(Duration(hours: b)).toIso8601String(),
            items: [
              for (var k = 0; k < 3; k++)
                (
                  name: dishes[dishIndex(b, k)].$1,
                  ids: dishes[dishIndex(b, k)].$2,
                  category: dishes[dishIndex(b, k)].$3,
                ),
            ],
          ),
      ];
      expect(bills.expand((bill) => bill.items).map((i) => i.name).toSet(),
          hasLength(distinct));
      await _seedAccountCache(cache,
          userId: 'an', bills: bills, fetchedAt: now);
      if (diverse) {
        // RemoteBillRepository writes both the page and per-bill entries.
        await _seedAccountCache(cache,
            userId: 'an', bills: bills, fetchedAt: now, asVaultList: true);
      }

      final repo = RemoteBillRepository(api, cacheStore: cache, userId: 'an');
      final source = BillRepositoryBeneficiaryHistorySource(
        repository: repo,
        scopeNamespace: 'user:an',
        localDb: db,
        cacheStore: cache,
        userId: 'an',
        now: () => now,
      );
      final suggester = HistoryBeneficiarySuggester(
        source,
        categoryClassifier: _loadClassifier(),
      );

      final query20 = diverse
          ? const [
              'Cơm bò xào',
              'Mì gà nướng',
              'Bún cá sốt tiêu',
              'Phở tôm xào',
              'Bánh mì thịt heo nướng',
              'Cháo vịt xào',
              'Miến nấm xào',
              'Bánh mỳ thịt',
              'Phở bò',
              'Tra sua tran chau',
              'Cà phê denn',
              'Bún đậu',
              'Hủ tiếu nấm',
              'Gỏi đậu hũ',
              'Cháo lươn',
              'Bánh cuốn nóng',
              'Trà đào cam sả',
              'Bún bò Huế',
              'Taxi sân bay',
              'Khoản chưa phân loại',
            ]
          : const [
              'Cà phê đen',
              'Ca phe sua',
              'Phở bò',
              'Bánh mỳ thịt',
              'Trà sữa trân châu',
              'Bún đậu',
              'Cơm tấm sườn',
              'Grab',
              'Nước suối',
              'Lẩu Thái',
              'Cà phê denn',
              'Bánh cuốn nóng',
              'Gà rán giòn',
              'Trà đào cam sả',
              'Hủ tiếu Nam Vang',
              'Bún bò Huế',
              'Bia Tiger',
              'Chè khúc bạch',
              'Mì Quảng',
              'Khoản chưa phân loại',
            ];

      // SQLite is open and seeded. Cold drops the source projection before
      // every call. Report first use separately from repeated cold and warm.
      final counts = <int>{};
      Future<List<double>> measure({required bool cold}) async {
        final timings = <double>[];
        for (var run = 0; run < 20; run++) {
          if (cold) source.invalidateCache();
          final sw = Stopwatch()..start();
          final res = await suggester.suggestBatch(
            itemNames: query20,
            scopeNamespace: 'user:an',
            groupId: 'grp-bench',
            allowedParticipantIds: const ['an', 'binh', 'chi'],
          );
          sw.stop();
          counts.add(res.length);
          timings.add(sw.elapsedMicroseconds / 1000.0);
        }
        return timings;
      }

      final cold = await measure(cold: true);
      final firstMs = cold.first;
      cold.sort();
      final warm = await measure(cold: false)
        ..sort();
      double median(List<double> values) => (values[9] + values[10]) / 2;
      expect(counts.single, greaterThan(0));

      // ignore: avoid_print
      print(
        'AI11_BENCHMARK_20_ITEMS: names=$distinct, first_ms=${firstMs.toStringAsFixed(2)}, '
        'cold_median_ms=${median(cold).toStringAsFixed(2)}, cold_p95_ms=${cold[18].toStringAsFixed(2)}, '
        'warm_median_ms=${median(warm).toStringAsFixed(2)}, '
        'warm_p95_ms=${warm[18].toStringAsFixed(2)}, '
        'cold_max_ms=${cold.last.toStringAsFixed(2)}, warm_max_ms=${warm.last.toStringAsFixed(2)}, '
        'http_calls=${api.calls.length}, '
        'matched_count=${counts.single}/20',
      );

      expect(api.calls, isEmpty);
      expect(warm[18], lessThan(20.0));
      // Run the cold gate separately to distinguish host contention during
      // parallel widget tests from latency measured in the isolated audit.
      if (const bool.fromEnvironment('AI11_LATENCY_GATE')) {
        expect(firstMs, lessThan(20.0));
        expect(cold[18], lessThan(20.0));
      }
    });
  }
}
