import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/core/domain/vi_text_normalizer.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/domain/auth_repository.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_search_stats_repository.dart';
import 'package:exma_mobile/features/search_stats/domain/search_stats_repository.dart';

void main() {
  sqfliteFfiInit();

  late ExmaLocalDb localDb;
  late GuestBillRepository guestRepo;
  late GuestSearchStatsRepository searchStatsRepo;
  late AccountReadCacheStore cacheStore;
  late SqliteLocalBillImageStore imageStore;

  setUp(() {
    localDb = ExmaLocalDb(
      factory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );
    guestRepo = GuestBillRepository(localDb);
    searchStatsRepo = GuestSearchStatsRepository(localDb);
    cacheStore = AccountReadCacheStore(localDb);
    imageStore = SqliteLocalBillImageStore(localDb);
  });

  tearDown(() async => localDb.close());

  test('Case 1: 100.000d / 3 splits deterministically in SQLite', () async {
    await guestRepo.upsertParticipant('guest_01', 'An');
    await guestRepo.upsertParticipant('guest_02', 'Bình');
    await guestRepo.upsertParticipant('guest_03', 'Chi');

    final draft = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Chia ba',
        purchaseDate: '2026-11-07',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Lẩu',
            unit: 'nồi',
            unitPriceVnd: 100000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const ['guest_03', 'guest_01', 'guest_02'],
          ),
        ],
      ),
      idempotencyKey: 'k1',
    );

    final shares = draft.items.single.allocations;
    expect(shares.map((s) => '${s.beneficiaryId}:${s.shareAmountVnd}').toList(), [
      'guest_01:33334',
      'guest_02:33333',
      'guest_03:33333',
    ]);

    final confirmed = await guestRepo.confirmBill(
      draft.id,
      expectedVersion: 1,
      idempotencyKey: 'k1_confirm',
    );
    final preview = await guestRepo.getCancelPreview(confirmed.id);
    expect(preview.ownerStatsReductionVnd, 0);
  });

  test('Case 4: offline draft -> trash -> restore -> confirm & cache isolation',
      () async {
    final draft = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Đi chợ',
        purchaseDate: '2026-11-07',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Rau',
            unit: 'bó',
            unitPriceVnd: 25000,
            quantity: ExactQuantity.parse('2'),
          ),
        ],
      ),
      idempotencyKey: 'k_create',
    );
    expect(draft.totalAmountVnd, 50000);
    expect(draft.items.single.allocations.single.beneficiaryId,
        ExmaLocalDb.defaultGuestId);

    final trashed = await guestRepo.trashDraft(draft.id,
        expectedVersion: 1, idempotencyKey: 'k_trash');
    expect(trashed.status, BillStatus.trashed);

    final restored = await guestRepo.restoreDraft(draft.id,
        expectedVersion: 2, idempotencyKey: 'k_restore');
    expect(restored.status, BillStatus.draft);

    final confirmed = await guestRepo.confirmBill(draft.id,
        expectedVersion: 3, idempotencyKey: 'k_confirm');
    expect(confirmed.status, BillStatus.confirmed);

    // Account cache is isolated by user_id and clearing it never touches guest_*
    await cacheStore.put(
      userId: 'user_a',
      entityType: 'BILL',
      entityId: 'b1',
      payload: {'title': 'Account Bill'},
      version: 1,
    );
    await cacheStore.clearForUser('user_a');
    expect(
        await cacheStore.get(
            userId: 'user_a', entityType: 'BILL', entityId: 'b1'),
        isNull);
    expect((await guestRepo.listBills(const BillFilterQuery())).data.length, 1);
  });

  test('HD07 offline search, unit-separated price history & monthly stats',
      () async {
    expect(normalizeVietnameseText('Cà phê đen — 100%'), 'ca phe den 100');

    final b1 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Cà phê sáng',
        merchantName: 'Quán Sân',
        purchaseDate: '2026-11-07',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 30000,
            quantity: ExactQuantity.parse('2'),
            categoryCode: ItemCategory.foodDrink,
          ),
        ],
      ),
      idempotencyKey: 's1',
    );
    await guestRepo.confirmBill(b1.id, expectedVersion: 1, idempotencyKey: 'c1');

    final b2 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Mua hạt',
        purchaseDate: '2026-11-10',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Cà phê đen',
            unit: 'túi',
            unitPriceVnd: 120000,
            quantity: ExactQuantity.parse('1'),
            categoryCode: ItemCategory.groceries,
          ),
        ],
      ),
      idempotencyKey: 's2',
    );
    await guestRepo.confirmBill(b2.id, expectedVersion: 1, idempotencyKey: 'c2');

    final searchRes =
        await searchStatsRepo.searchItems(const ItemSearchQuery(q: 'ca phe'));
    expect(searchRes.data.length, 2);

    final historyRes =
        await searchStatsRepo.getPriceHistory(normalizedName: 'ca phe den');
    expect(historyRes.data.unitGroups.map((g) => g.unit).toSet(), {'ly', 'túi'});

    final statsRes = await searchStatsRepo.getMonthlyStats('2026-11');
    expect(statsRes.data.totalSpentVnd, 180000);

    await expectLater(
      () => searchStatsRepo.searchItems(
        const ItemSearchQuery(fromDate: '2026-12-01', toDate: '2026-11-01'),
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'VALIDATION_ERROR')),
    );
    await expectLater(
      () => searchStatsRepo.searchItems(
        const ItemSearchQuery(minUnitPriceVnd: 50000, maxUnitPriceVnd: 10000),
      ),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'VALIDATION_ERROR')),
    );
  });

  test('LocalBillImageStore & guestOffline provider selection', () async {
    await imageStore.attachImage(
      scopeNamespace: 'guest:local',
      billId: 'b1',
      localFilePath: '/tmp/bill1.jpg',
    );
    expect(
      await imageStore.getImagePath(scopeNamespace: 'guest:local', billId: 'b1'),
      '/tmp/bill1.jpg',
    );
    expect(
      await imageStore.getImagePath(scopeNamespace: 'user:u1', billId: 'b1'),
      isNull,
    );

    final container = ProviderContainer(overrides: [
      exmaLocalDbProvider.overrideWithValue(localDb),
      billSessionProvider.overrideWithValue(
        const SessionState(mode: AppMode.guestOffline, userId: 'guest_0001'),
      ),
    ]);
    addTearDown(container.dispose);
    expect(container.read(billRepositoryProvider), isA<GuestBillRepository>());
  });

  test('HD07 §1.1 normalizer handles NFD diacritics and non-alphanumeric punctuation',
      () {
    expect(
      normalizeVietnameseText('Ca\u0300-phê (sữa) — 100%!  Đậm_đà'),
      'ca phe sua 100 dam da',
    );
  });

  test(
      'TC-05: AuthController.logout clears account_read_cache and JWT while preserving guest SQLite bills and images',
      () async {
    final guestDraft = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Hóa đơn Khách',
        purchaseDate: '2026-11-08',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Bún bò',
            unit: 'tô',
            unitPriceVnd: 45000,
            quantity: ExactQuantity.parse('1'),
          ),
        ],
      ),
      idempotencyKey: 'g_tc05',
    );
    await guestRepo.confirmBill(
      guestDraft.id,
      expectedVersion: 1,
      idempotencyKey: 'g_tc05_confirm',
    );
    await imageStore.attachImage(
      scopeNamespace: 'guest:local',
      billId: guestDraft.id,
      localFilePath: '/tmp/guest_tc05.jpg',
    );

    await cacheStore.put(
      userId: 'u_tc05',
      entityType: 'BILL',
      entityId: 'b_acc',
      payload: {'title': 'Account Bill'},
      version: 1,
    );

    final tokenStore = InMemoryTokenStore();
    final container = ProviderContainer(overrides: [
      exmaLocalDbProvider.overrideWithValue(localDb),
      tokenStoreProvider.overrideWithValue(tokenStore),
      authRepositoryProvider.overrideWithValue(_NoopAuthRepository()),
    ]);
    addTearDown(container.dispose);

    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: 'u_tc05',
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_tc05',
        );
    await container.read(authControllerProvider.notifier).logout();

    expect(await tokenStore.readAccessToken(), isNull);
    expect(
      await cacheStore.get(
        userId: 'u_tc05',
        entityType: 'BILL',
        entityId: 'b_acc',
      ),
      isNull,
    );
    expect((await guestRepo.listBills(const BillFilterQuery())).data.length, 1);
    expect(
      await imageStore.getImagePath(
        scopeNamespace: 'guest:local',
        billId: guestDraft.id,
      ),
      '/tmp/guest_tc05.jpg',
    );
  });
}

class _NoopAuthRepository implements AuthRepository {
  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
