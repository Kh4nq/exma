import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/core/domain/vi_text_normalizer.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/domain/auth_repository.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/application/guest_ledger_providers.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_search_stats_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_settlement_repository.dart';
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

  test(
      'DP14 SQLite offline ledger aggregates DIRECT CONFIRMED bills, settles/un-settles locally, and isolates cache',
      () async {
    await guestRepo.upsertParticipant('peer_binh', 'Bình');
    await guestRepo.upsertParticipant('peer_chi', 'Chi');

    // Confirmed DIRECT #1: 300k shared equally between Guest, Bình, Chi -> Bình 100k, Chi 100k
    final direct1 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Lẩu tối',
        purchaseDate: '2026-12-16',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Lẩu',
            unit: 'nồi',
            unitPriceVnd: 300000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const [
              ExmaLocalDb.defaultGuestId,
              'peer_binh',
              'peer_chi',
            ],
          ),
        ],
      ),
      idempotencyKey: 'g_led_1',
    );
    await guestRepo.confirmBill(
      direct1.id,
      expectedVersion: 1,
      idempotencyKey: 'g_led_1c',
    );

    // Confirmed DIRECT #2: 120k split equally Guest & Bình -> Bình +60k (total Bình = 160k)
    final direct2 = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Cà phê',
        purchaseDate: '2026-12-17',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Cà phê',
            unit: 'ly',
            unitPriceVnd: 60000,
            quantity: ExactQuantity.parse('2'),
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId, 'peer_binh'],
          ),
        ],
      ),
      idempotencyKey: 'g_led_2',
    );
    await guestRepo.confirmBill(
      direct2.id,
      expectedVersion: 1,
      idempotencyKey: 'g_led_2c',
    );

    // PERSONAL, DRAFT, and CANCELLED DIRECT bills must NEVER add open debts
    final personal = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Ăn trưa',
        purchaseDate: '2026-12-17',
        scope: 'PERSONAL',
        items: [
          BillItemInput(
            name: 'Cơm',
            unit: 'phần',
            unitPriceVnd: 50000,
            quantity: ExactQuantity.parse('1'),
          ),
        ],
      ),
      idempotencyKey: 'g_led_p',
    );
    await guestRepo.confirmBill(
      personal.id,
      expectedVersion: 1,
      idempotencyKey: 'g_led_pc',
    );
    await guestRepo.createDraft(
      CreateBillInput(
        title: 'Nháp với Chi',
        purchaseDate: '2026-12-17',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Trà',
            unit: 'ly',
            unitPriceVnd: 40000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const ['peer_chi'],
          ),
        ],
      ),
      idempotencyKey: 'g_led_d',
    );
    final toCancel = await guestRepo.createDraft(
      CreateBillInput(
        title: 'Đã hủy với Chi',
        purchaseDate: '2026-12-17',
        scope: 'DIRECT',
        items: [
          BillItemInput(
            name: 'Bánh',
            unit: 'cái',
            unitPriceVnd: 80000,
            quantity: ExactQuantity.parse('1'),
            beneficiaryIds: const ['peer_chi'],
          ),
        ],
      ),
      idempotencyKey: 'g_led_x',
    );
    await guestRepo.confirmBill(
      toCancel.id,
      expectedVersion: 1,
      idempotencyKey: 'g_led_xc',
    );
    await guestRepo.cancelBill(
      toCancel.id,
      expectedVersion: 2,
      reason: 'Nhập nhầm',
      idempotencyKey: 'g_led_cancel',
    );

    final settleRepo = SqliteGuestSettlementRepository(
      localDb,
      billRepository: guestRepo,
    );
    final initial = await settleRepo.getOverview();
    expect(initial.myToReceiveVnd, 260000);
    expect(initial.myToPayVnd, 0);
    expect(initial.counterparties.map((c) => c.userId), ['peer_binh', 'peer_chi']);
    expect(initial.counterparties[0].netBalanceVnd, 160000);
    expect(initial.counterparties[0].sharedBillCount, 2);
    expect(initial.counterparties[0].openBillCount, 2);
    expect(initial.counterparties[1].netBalanceVnd, 100000);

    // Mark single bill settled for Bình -> Bình drops 160k -> 100k
    await settleRepo.markBillSettled(
      billId: direct2.id,
      counterpartyId: 'peer_binh',
      note: 'Đã đưa tiền mặt',
    );
    final afterSingle = await settleRepo.getOverview();
    expect(afterSingle.myToReceiveVnd, 200000);
    expect(
      afterSingle.counterparties.firstWhere((c) => c.userId == 'peer_binh').netBalanceVnd,
      100000,
    );
    final binhEntries = await settleRepo.getPairEntries('peer_binh');
    expect(binhEntries.where((e) => e.isSettled).single.billId, direct2.id);

    // AccountReadCacheStore.clearForUser must never wipe guest_local_settlements
    await cacheStore.put(
      userId: 'u_acc',
      entityType: 'DEBTS_SUMMARY',
      entityId: 'PERSONAL',
      payload: {'my_to_receive_vnd': 999},
      version: 1,
    );
    await cacheStore.clearForUser('u_acc');

    // Unmark restores Bình back to 160k; then markCounterpartySettled settles all open bills for Bình
    await settleRepo.unmarkBillSettled(
      billId: direct2.id,
      counterpartyId: 'peer_binh',
    );
    expect((await settleRepo.getOverview()).myToReceiveVnd, 260000);

    await settleRepo.markCounterpartySettled(counterpartyId: 'peer_binh');
    // Idempotent repeat call keeps 0 open balance for Bình
    await settleRepo.markCounterpartySettled(counterpartyId: 'peer_binh');
    final afterAllBinh = await settleRepo.getOverview();
    expect(afterAllBinh.myToReceiveVnd, 100000);
    final finalBinh =
        afterAllBinh.counterparties.firstWhere((c) => c.userId == 'peer_binh');
    expect(finalBinh.netBalanceVnd, 0);
    expect(finalBinh.openBillCount, 0);
    expect(finalBinh.sharedBillCount, 2);

    // Riverpod provider wiring computes the exact same SQLite ledger for Guest session
    final container = ProviderContainer(overrides: [
      exmaLocalDbProvider.overrideWithValue(localDb),
      billSessionProvider.overrideWithValue(
        const SessionState(
          mode: AppMode.guestOffline,
          userId: ExmaLocalDb.defaultGuestId,
        ),
      ),
    ]);
    addTearDown(container.dispose);
    final overviewViaProvider =
        await container.read(guestDebtsOverviewProvider.future);
    expect(overviewViaProvider.myToReceiveVnd, 100000);
  });

  test('ExmaLocalDb upgrades cleanly from schema v3 to v4 preserving guest bills',
      () async {
    final tmpDir = Directory.systemTemp.createTempSync('exma_v3_upgrade_');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    final dbPath = p.join(tmpDir.path, 'exma_v3.db');

    final v3Db = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE guest_participants (
              id TEXT PRIMARY KEY,
              display_name TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE guest_bills (
              id TEXT PRIMARY KEY,
              owner_id TEXT NOT NULL,
              payer_id TEXT NOT NULL,
              scope TEXT NOT NULL,
              title TEXT NOT NULL,
              merchant_name TEXT,
              purchase_date TEXT NOT NULL,
              total_amount_vnd INTEGER NOT NULL,
              currency_code TEXT NOT NULL DEFAULT 'VND',
              exchange_rate_to_vnd INTEGER NOT NULL DEFAULT 1,
              status TEXT NOT NULL,
              cancel_reason TEXT,
              cancelled_at TEXT,
              version INTEGER NOT NULL DEFAULT 1,
              content_version INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL,
              confirmed_at TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE guest_bill_items (
              id TEXT PRIMARY KEY,
              bill_id TEXT NOT NULL REFERENCES guest_bills(id) ON DELETE CASCADE,
              sort_order INTEGER NOT NULL,
              name TEXT NOT NULL,
              normalized_name TEXT NOT NULL,
              unit TEXT NOT NULL,
              unit_price_vnd INTEGER NOT NULL,
              quantity TEXT NOT NULL,
              line_total_vnd INTEGER NOT NULL,
              category_code TEXT NOT NULL,
              split_mode TEXT NOT NULL DEFAULT 'EQUAL'
            )
          ''');
          await db.execute('''
            CREATE TABLE guest_item_allocations (
              bill_item_id TEXT NOT NULL REFERENCES guest_bill_items(id) ON DELETE CASCADE,
              beneficiary_id TEXT NOT NULL,
              share_amount_vnd INTEGER NOT NULL,
              split_weight INTEGER,
              PRIMARY KEY (bill_item_id, beneficiary_id)
            )
          ''');
          await db.insert('guest_participants', {
            'id': 'peer_a',
            'display_name': 'An',
            'created_at': '2026-12-01T00:00:00Z',
          });
          await db.insert('guest_bills', {
            'id': 'b_v3',
            'owner_id': ExmaLocalDb.defaultGuestId,
            'payer_id': ExmaLocalDb.defaultGuestId,
            'scope': 'DIRECT',
            'title': 'Cà phê v3',
            'purchase_date': '2026-12-01',
            'total_amount_vnd': 50000,
            'status': 'CONFIRMED',
            'created_at': '2026-12-01T00:00:00Z',
          });
          await db.insert('guest_bill_items', {
            'id': 'i_v3',
            'bill_id': 'b_v3',
            'sort_order': 0,
            'name': 'Cà phê',
            'normalized_name': 'ca phe',
            'unit': 'ly',
            'unit_price_vnd': 50000,
            'quantity': '1',
            'line_total_vnd': 50000,
            'category_code': 'FOOD_DRINK',
          });
          await db.insert('guest_item_allocations', {
            'bill_item_id': 'i_v3',
            'beneficiary_id': 'peer_a',
            'share_amount_vnd': 50000,
          });
        },
      ),
    );
    await v3Db.close();

    final upgradedDb = ExmaLocalDb(
      factory: databaseFactoryFfi,
      customPath: dbPath,
    );
    addTearDown(upgradedDb.close);

    final settleRepo = SqliteGuestSettlementRepository(upgradedDb);
    final beforeSettle = await settleRepo.getOverview();
    expect(beforeSettle.myToReceiveVnd, 50000);

    await settleRepo.markCounterpartySettled(counterpartyId: 'peer_a');
    final afterSettle = await settleRepo.getOverview();
    expect(afterSettle.myToReceiveVnd, 0);
  });
}

class _NoopAuthRepository implements AuthRepository {
  @override
  Future<void> logout({String? refreshToken}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
