import 'dart:async';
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
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/application/guest_ledger_providers.dart';
import 'package:exma_mobile/features/guest/application/guest_sync_providers.dart';
import 'package:exma_mobile/features/guest/application/guest_sync_service.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_search_stats_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_settlement_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_sync_store.dart';
import 'package:exma_mobile/features/guest/domain/guest_sync_models.dart';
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

  group('DP15C guest sync SQLite & service', () {
    Future<BillDetailDto> seedPersonalBill(
      GuestBillRepository repo, {
      required String title,
      required String purchaseDate,
      required String key,
      int unitPriceVnd = 50000,
      int discountVnd = 0,
      int extraFeeVnd = 0,
      String currencyCode = 'VND',
      int exchangeRateToVnd = 1,
      bool confirm = true,
      List<BillItemInput>? items,
    }) async {
      final draft = await repo.createDraft(
        CreateBillInput(
          title: title,
          merchantName: 'Cửa hàng $title',
          purchaseDate: purchaseDate,
          scope: 'PERSONAL',
          discountVnd: discountVnd,
          extraFeeVnd: extraFeeVnd,
          currencyCode: currencyCode,
          exchangeRateToVnd: exchangeRateToVnd,
          items: items ??
              [
                BillItemInput(
                  name: 'Mục $title',
                  unit: 'phần',
                  unitPriceVnd: unitPriceVnd,
                  quantity: ExactQuantity.parse('1'),
                  categoryCode: ItemCategory.foodDrink,
                  beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
                ),
              ],
        ),
        idempotencyKey: '${key}_create',
      );
      if (!confirm) return draft;
      return repo.confirmBill(
        draft.id,
        expectedVersion: draft.version,
        idempotencyKey: '${key}_confirm',
      );
    }

    test('schema v5 -> v6 migration preserves guest bills/settlements and enables sync tables',
        () async {
      final tmpDir = Directory.systemTemp.createTempSync('exma_v5_v6_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final dbPath = p.join(tmpDir.path, 'exma_local.db');

      final v5Db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 5,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE ai_corrections (
                id INTEGER PRIMARY KEY,
                namespace TEXT NOT NULL,
                context TEXT NOT NULL,
                bill_id TEXT NOT NULL,
                version INTEGER NOT NULL,
                line INTEGER NOT NULL,
                confirmed INTEGER NOT NULL,
                ocr_key TEXT,
                name TEXT NOT NULL,
                name_key TEXT NOT NULL,
                category TEXT,
                UNIQUE(namespace, bill_id, line)
              )
            ''');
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
                discount_vnd INTEGER NOT NULL DEFAULT 0,
                extra_fee_vnd INTEGER NOT NULL DEFAULT 0,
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
            await db.execute('''
              CREATE TABLE local_bill_images (
                scope_namespace TEXT NOT NULL,
                bill_id TEXT NOT NULL,
                local_file_path TEXT NOT NULL,
                captured_at TEXT NOT NULL,
                PRIMARY KEY (scope_namespace, bill_id)
              )
            ''');
            await db.execute('''
              CREATE TABLE account_read_cache (
                user_id TEXT NOT NULL,
                entity_type TEXT NOT NULL,
                entity_id TEXT NOT NULL,
                payload_json TEXT NOT NULL,
                version INTEGER NOT NULL DEFAULT 1,
                fetched_at TEXT NOT NULL,
                PRIMARY KEY (user_id, entity_type, entity_id)
              )
            ''');
            await db.execute('''
              CREATE TABLE guest_local_settlements (
                bill_id TEXT NOT NULL REFERENCES guest_bills(id) ON DELETE CASCADE,
                counterparty_id TEXT NOT NULL,
                settled_amount_vnd INTEGER NOT NULL,
                settled_at TEXT NOT NULL,
                note TEXT,
                PRIMARY KEY (bill_id, counterparty_id)
              )
            ''');
            await db.insert('guest_participants', {
              'id': ExmaLocalDb.defaultGuestId,
              'display_name': 'Tôi (Khách)',
              'created_at': '2026-12-01T00:00:00Z',
            });
            await db.insert('guest_participants', {
              'id': 'peer_binh',
              'display_name': 'Bình',
              'created_at': '2026-12-01T00:00:00Z',
            });
            await db.insert('guest_bills', {
              'id': 'b_personal_v5',
              'owner_id': ExmaLocalDb.defaultGuestId,
              'payer_id': ExmaLocalDb.defaultGuestId,
              'discount_vnd': 10000,
              'extra_fee_vnd': 5000,
              'scope': 'PERSONAL',
              'title': 'Ăn trưa cá nhân',
              'purchase_date': '2026-12-05',
              'total_amount_vnd': 95000,
              'currency_code': 'USD',
              'exchange_rate_to_vnd': 25000,
              'status': 'CONFIRMED',
              'created_at': '2026-12-05T00:00:00Z',
            });
            await db.insert('guest_bills', {
              'id': 'b_direct_v5',
              'owner_id': ExmaLocalDb.defaultGuestId,
              'payer_id': ExmaLocalDb.defaultGuestId,
              'discount_vnd': 0,
              'extra_fee_vnd': 0,
              'scope': 'DIRECT',
              'title': 'Cà phê cùng Bình',
              'purchase_date': '2026-12-06',
              'total_amount_vnd': 60000,
              'currency_code': 'VND',
              'exchange_rate_to_vnd': 1,
              'status': 'CONFIRMED',
              'created_at': '2026-12-06T00:00:00Z',
            });
            await db.insert('guest_local_settlements', {
              'bill_id': 'b_direct_v5',
              'counterparty_id': 'peer_binh',
              'settled_amount_vnd': 30000,
              'settled_at': '2026-12-07T00:00:00Z',
              'note': 'Đã trả tiền mặt',
            });
          },
        ),
      );
      await v5Db.close();

      final upgraded = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: dbPath,
      );
      addTearDown(upgraded.close);
      final db = await upgraded.database;

      final versionRows = await db.rawQuery('PRAGMA user_version');
      expect(versionRows.first['user_version'], 6);

      final personalRows = await db.query(
        'guest_bills',
        where: 'id = ?',
        whereArgs: ['b_personal_v5'],
      );
      expect(personalRows.single['scope'], 'PERSONAL');
      expect(personalRows.single['discount_vnd'], 10000);
      expect(personalRows.single['extra_fee_vnd'], 5000);
      expect(personalRows.single['currency_code'], 'USD');
      expect(personalRows.single['exchange_rate_to_vnd'], 25000);

      final directRows = await db.query(
        'guest_bills',
        where: 'id = ?',
        whereArgs: ['b_direct_v5'],
      );
      expect(directRows.single['scope'], 'DIRECT');

      final settlementRows = await db.query('guest_local_settlements');
      expect(settlementRows, hasLength(1));
      expect(settlementRows.single['settled_amount_vnd'], 30000);

      final syncStore = SqliteGuestSyncStore(upgraded);
      expect(await syncStore.getPromptDecision('u_an'),
          GuestSyncPromptDecision.none);
      final rec = await syncStore.ensurePendingRecord(
        guestBillId: 'b_personal_v5',
        targetUserId: 'u_an',
        createIdempotencyKey: 'k_create',
        confirmIdempotencyKey: 'k_confirm',
      );
      expect(rec.status, GuestSyncRecordStatus.pending);
      await syncStore.setPromptDecision(
        'u_an',
        GuestSyncPromptDecision.completed,
      );
      expect(await syncStore.getPromptDecision('u_an'),
          GuestSyncPromptDecision.completed);
    });

    test(
        'exports only active PERSONAL bills, preserves amounts/currency, excludes DIRECT/TRASHED/CANCELLED, and keeps guest data intact',
        () async {
      await guestRepo.upsertParticipant('peer_binh', 'Bình');

      final personalConfirmed = await seedPersonalBill(
        guestRepo,
        title: 'Siêu thị cá nhân',
        purchaseDate: '2026-12-10',
        key: 'p_conf',
        discountVnd: 10000,
        extraFeeVnd: 5000,
        currencyCode: 'USD',
        exchangeRateToVnd: 25000,
        items: [
          BillItemInput(
            name: 'Sữa tươi',
            unit: 'hộp',
            unitPriceVnd: 40000,
            quantity: ExactQuantity.parse('2'),
            categoryCode: ItemCategory.groceries,
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
          ),
          BillItemInput(
            name: 'Bánh mì',
            unit: 'ổ',
            unitPriceVnd: 20000,
            quantity: ExactQuantity.parse('1'),
            categoryCode: ItemCategory.foodDrink,
            beneficiaryIds: const [ExmaLocalDb.defaultGuestId],
          ),
        ],
      );
      final personalDraft = await seedPersonalBill(
        guestRepo,
        title: 'Nháp cá nhân',
        purchaseDate: '2026-12-11',
        key: 'p_draft',
        unitPriceVnd: 35000,
        confirm: false,
      );
      final toTrash = await seedPersonalBill(
        guestRepo,
        title: 'Nháp đã xóa',
        purchaseDate: '2026-12-12',
        key: 'p_trash',
        confirm: false,
      );
      await guestRepo.trashDraft(
        toTrash.id,
        expectedVersion: toTrash.version,
        idempotencyKey: 'p_trash_del',
      );
      final toCancel = await seedPersonalBill(
        guestRepo,
        title: 'Hóa đơn đã hủy',
        purchaseDate: '2026-12-13',
        key: 'p_cancel',
      );
      await guestRepo.cancelBill(
        toCancel.id,
        expectedVersion: toCancel.version,
        reason: 'Nhập nhầm',
        idempotencyKey: 'p_cancel_act',
      );
      final directDraft = await guestRepo.createDraft(
        CreateBillInput(
          title: 'Lẩu cùng Bình',
          purchaseDate: '2026-12-14',
          scope: 'DIRECT',
          items: [
            BillItemInput(
              name: 'Lẩu',
              unit: 'nồi',
              unitPriceVnd: 200000,
              quantity: ExactQuantity.parse('1'),
              beneficiaryIds: const [ExmaLocalDb.defaultGuestId, 'peer_binh'],
            ),
          ],
        ),
        idempotencyKey: 'd_create',
      );
      await guestRepo.confirmBill(
        directDraft.id,
        expectedVersion: directDraft.version,
        idempotencyKey: 'd_confirm',
      );
      final settleRepo = SqliteGuestSettlementRepository(localDb);
      await settleRepo.markCounterpartySettled(counterpartyId: 'peer_binh');

      final syncStore = SqliteGuestSyncStore(localDb);
      final service = GuestSyncService(
        guestBillRepository: guestRepo,
        syncStore: syncStore,
      );
      final remoteRepo = _RecordingSyncBillRepository();

      final result = await service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );

      expect(result.isComplete, isTrue);
      expect(result.syncedCount, 2);
      expect(result.alreadySyncedCount, 0);
      expect(result.failedCount, 0);
      expect(result.keptDirectCount, 1);

      expect(remoteRepo.createCalls, hasLength(2));
      expect(remoteRepo.confirmCalls, hasLength(1));

      final exportedTitles =
          remoteRepo.createCalls.map((c) => c.input.title).toList();
      expect(exportedTitles, [personalConfirmed.title, personalDraft.title]);

      final confirmedCall = remoteRepo.createCalls.first;
      expect(confirmedCall.input.scope, 'PERSONAL');
      expect(confirmedCall.input.payerId, 'u_an');
      expect(confirmedCall.input.discountVnd, 10000);
      expect(confirmedCall.input.extraFeeVnd, 5000);
      expect(confirmedCall.input.currencyCode, 'USD');
      expect(confirmedCall.input.exchangeRateToVnd, 25000);
      expect(confirmedCall.input.items, hasLength(2));
      for (final item in confirmedCall.input.items) {
        expect(item.beneficiaryIds, ['u_an']);
        expect(item.splitMode, 'EQUAL');
      }

      final draftCall = remoteRepo.createCalls.last;
      expect(draftCall.input.scope, 'PERSONAL');
      expect(draftCall.input.payerId, 'u_an');
      expect(
        remoteRepo.confirmCalls.single.billId,
        remoteRepo.createdRemoteIdByTitle[personalConfirmed.title],
      );

      // Guest SQLite records remain completely intact.
      final vaultAfter =
          await guestRepo.listBills(const BillFilterQuery(view: 'VAULT'));
      final trashAfter =
          await guestRepo.listBills(const BillFilterQuery(view: 'TRASH'));
      expect(vaultAfter.data, hasLength(4));
      expect(trashAfter.data, hasLength(1));
      final settlementsAfter = await (await localDb.database)
          .query('guest_local_settlements');
      expect(settlementsAfter, hasLength(1));

      final planAfter = await service.inspectForUser('u_an');
      expect(planAfter.promptDecision, GuestSyncPromptDecision.completed);
      expect(planAfter.shouldAutoPrompt, isFalse);

      // Re-running sync for the same user sends zero new requests.
      final secondRun = await service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );
      expect(secondRun.isComplete, isTrue);
      expect(secondRun.syncedCount, 0);
      expect(secondRun.alreadySyncedCount, 2);
      expect(remoteRepo.createCalls, hasLength(2));
      expect(remoteRepo.confirmCalls, hasLength(1));
    });

    test(
        'resumes after mid-sync network failures and cold DB restart with identical idempotency keys and 409 recovery',
        () async {
      final tmpDir = Directory.systemTemp.createTempSync('exma_sync_retry_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final dbPath = p.join(tmpDir.path, 'exma_local.db');

      ExmaLocalDb openDb() => ExmaLocalDb(
            factory: databaseFactoryFfi,
            customPath: dbPath,
          );

      var dbHandle = openDb();
      var gRepo = GuestBillRepository(dbHandle);
      final b1 = await seedPersonalBill(
        gRepo,
        title: 'Hóa đơn 1',
        purchaseDate: '2026-12-01',
        key: 'r1',
      );
      final b2 = await seedPersonalBill(
        gRepo,
        title: 'Hóa đơn 2',
        purchaseDate: '2026-12-02',
        key: 'r2',
      );
      final b3 = await seedPersonalBill(
        gRepo,
        title: 'Hóa đơn 3',
        purchaseDate: '2026-12-03',
        key: 'r3',
      );

      final remoteRepo = _RecordingSyncBillRepository();

      // Failure A: createDraft throws NetworkUncertainException on b1.
      remoteRepo.onCreateDraft = (input, idempotencyKey) async {
        if (input.title == b1.title) {
          throw NetworkUncertainException(
            idempotencyKey: idempotencyKey,
            endpoint: 'POST /bills',
            message: 'Mất mạng khi tạo nháp',
          );
        }
        return null;
      };
      var service = GuestSyncService(
        guestBillRepository: gRepo,
        syncStore: SqliteGuestSyncStore(dbHandle),
      );
      final attempt1 = await service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );
      expect(attempt1.isComplete, isFalse);
      expect(attempt1.failedCount, 1);
      expect(attempt1.syncedCount, 0);
      expect(remoteRepo.createCalls, hasLength(1));
      final b1CreateKeyAttempt1 = remoteRepo.createCalls.single.idempotencyKey;

      // Simulate cold restart by closing and reopening the same SQLite DB file.
      await dbHandle.close();
      dbHandle = openDb();
      gRepo = GuestBillRepository(dbHandle);
      service = GuestSyncService(
        guestBillRepository: gRepo,
        syncStore: SqliteGuestSyncStore(dbHandle),
      );

      // Failure B: b1 succeeds, b2 createDraft succeeds then confirmBill drops network.
      remoteRepo.onCreateDraft = null;
      remoteRepo.onConfirmBill = (billId, expectedVersion, idempotencyKey) async {
        if (billId == remoteRepo.createdRemoteIdByTitle[b2.title]) {
          throw NetworkUncertainException(
            idempotencyKey: idempotencyKey,
            endpoint: 'POST /bills/$billId/confirm',
            message: 'Mất mạng khi chốt hóa đơn',
          );
        }
        return null;
      };
      final attempt2 = await service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );
      expect(attempt2.isComplete, isFalse);
      expect(attempt2.syncedCount, 1);
      expect(attempt2.failedCount, 1);
      // b1 reused the exact same createIdempotencyKey from attempt 1.
      final b1CreateCalls =
          remoteRepo.createCalls.where((c) => c.input.title == b1.title).toList();
      expect(b1CreateCalls, hasLength(2));
      expect(b1CreateCalls.last.idempotencyKey, b1CreateKeyAttempt1);

      final b2RemoteId = remoteRepo.createdRemoteIdByTitle[b2.title]!;
      final b2ConfirmKeyAttempt2 = remoteRepo.confirmCalls
          .where((c) => c.billId == b2RemoteId)
          .single
          .idempotencyKey;

      // Simulate second cold restart.
      await dbHandle.close();
      dbHandle = openDb();
      addTearDown(dbHandle.close);
      gRepo = GuestBillRepository(dbHandle);
      service = GuestSyncService(
        guestBillRepository: gRepo,
        syncStore: SqliteGuestSyncStore(dbHandle),
      );

      // Recovery: b2 confirmBill returns 409 BILL_ALREADY_CONFIRMED and recovers via getBillDetail.
      remoteRepo.onConfirmBill = (billId, expectedVersion, idempotencyKey) async {
        if (billId == b2RemoteId) {
          throw const ApiError(
            code: 'BILL_ALREADY_CONFIRMED',
            statusCode: 409,
            message: 'Already confirmed',
          );
        }
        return null;
      };
      remoteRepo.overrideRemoteStatus(
        b2RemoteId,
        status: BillStatus.confirmed,
        version: 2,
      );

      final attempt3 = await service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );
      expect(attempt3.isComplete, isTrue);
      expect(attempt3.alreadySyncedCount, 1);
      expect(attempt3.syncedCount, 2);
      expect(attempt3.failedCount, 0);

      // b2 was NEVER created twice and reused its exact confirmIdempotencyKey.
      final b2CreateCalls =
          remoteRepo.createCalls.where((c) => c.input.title == b2.title).toList();
      expect(b2CreateCalls, hasLength(1));
      final b2ConfirmCalls =
          remoteRepo.confirmCalls.where((c) => c.billId == b2RemoteId).toList();
      expect(b2ConfirmCalls, hasLength(2));
      expect(b2ConfirmCalls.last.idempotencyKey, b2ConfirmKeyAttempt2);
      expect(remoteRepo.getDetailCalls, contains(b2RemoteId));

      // b3 was created & confirmed exactly once.
      expect(
        remoteRepo.createCalls.where((c) => c.input.title == b3.title),
        hasLength(1),
      );
      final planFinal = await service.inspectForUser('u_an');
      expect(planFinal.pendingPersonalBills, isEmpty);
      expect(planFinal.alreadySyncedPersonalCount, 3);
      expect(planFinal.promptDecision, GuestSyncPromptDecision.completed);
    });

    test(
        'cancels safely on mid-sync account switch without leaking bills across users',
        () async {
      final b1 = await seedPersonalBill(
        guestRepo,
        title: 'Bữa sáng',
        purchaseDate: '2026-12-01',
        key: 'sw1',
      );
      final b2 = await seedPersonalBill(
        guestRepo,
        title: 'Bữa trưa',
        purchaseDate: '2026-12-02',
        key: 'sw2',
      );

      final syncStore = SqliteGuestSyncStore(localDb);
      final service = GuestSyncService(
        guestBillRepository: guestRepo,
        syncStore: syncStore,
      );
      final remoteRepo = _RecordingSyncBillRepository();
      final inFlightCreate = Completer<void>();
      final createStarted = Completer<void>();
      var sessionValid = true;

      remoteRepo.onCreateDraft = (input, idempotencyKey) async {
        if (input.title == b1.title && !createStarted.isCompleted) {
          createStarted.complete();
          await inFlightCreate.future;
          return remoteRepo.storeCreatedBill(
            input,
            forcedId: 'remote_an_1',
          );
        }
        return null;
      };

      final anFuture = service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => sessionValid,
      );

      await createStarted.future;
      sessionValid = false; // Simulate switching from u_an to u_binh mid-request.
      inFlightCreate.complete();

      final anResult = await anFuture;
      expect(anResult.cancelledBySessionChange, isTrue);
      expect(remoteRepo.confirmCalls, isEmpty);
      expect(
        remoteRepo.createCalls.map((c) => c.input.title).toList(),
        [b1.title],
      );

      final anRecords = await syncStore.listRecordsForUser('u_an');
      expect(anRecords[b1.id]?.status, GuestSyncRecordStatus.draftCreated);
      expect(anRecords[b1.id]?.remoteBillId, 'remote_an_1');
      expect(anRecords.containsKey(b2.id), isFalse);
      expect(
        await syncStore.getPromptDecision('u_an'),
        GuestSyncPromptDecision.none,
      );

      // Now u_binh gets an independent sync plan and completes cleanly.
      remoteRepo.onCreateDraft = null;
      final binhPlan = await service.inspectForUser('u_binh');
      expect(binhPlan.shouldAutoPrompt, isTrue);
      expect(binhPlan.pendingPersonalBills.map((b) => b.id).toList(),
          [b1.id, b2.id]);

      final binhResult = await service.syncPendingPersonalBills(
        targetUserId: 'u_binh',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );
      expect(binhResult.isComplete, isTrue);
      expect(binhResult.syncedCount, 2);

      // u_an's checkpoint remains isolated and untouched.
      final anRecordsAfter = await syncStore.listRecordsForUser('u_an');
      expect(anRecordsAfter[b1.id]?.status, GuestSyncRecordStatus.draftCreated);
      expect(anRecordsAfter[b1.id]?.remoteBillId, 'remote_an_1');
      final binhRecords = await syncStore.listRecordsForUser('u_binh');
      expect(binhRecords[b1.id]?.status, GuestSyncRecordStatus.synced);
      expect(binhRecords[b2.id]?.status, GuestSyncRecordStatus.synced);
      expect(
        binhRecords[b1.id]?.createIdempotencyKey,
        isNot(anRecordsAfter[b1.id]?.createIdempotencyKey),
      );
    });

    test('decline persists across DB reopen and is isolated per account',
        () async {
      final tmpDir = Directory.systemTemp.createTempSync('exma_sync_decline_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final dbPath = p.join(tmpDir.path, 'exma_local.db');

      var dbHandle = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: dbPath,
      );
      var gRepo = GuestBillRepository(dbHandle);
      await seedPersonalBill(
        gRepo,
        title: 'Hóa đơn giữ cục bộ',
        purchaseDate: '2026-12-08',
        key: 'dec1',
      );
      var service = GuestSyncService(
        guestBillRepository: gRepo,
        syncStore: SqliteGuestSyncStore(dbHandle),
      );
      await service.declineForUser('u_an');

      await dbHandle.close();
      dbHandle = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: dbPath,
      );
      addTearDown(dbHandle.close);
      gRepo = GuestBillRepository(dbHandle);
      service = GuestSyncService(
        guestBillRepository: gRepo,
        syncStore: SqliteGuestSyncStore(dbHandle),
      );

      final anPlan = await service.inspectForUser('u_an');
      expect(anPlan.promptDecision, GuestSyncPromptDecision.declined);
      expect(anPlan.shouldAutoPrompt, isFalse);
      expect(anPlan.pendingPersonalBills, hasLength(1));

      final binhPlan = await service.inspectForUser('u_binh');
      expect(binhPlan.promptDecision, GuestSyncPromptDecision.none);
      expect(binhPlan.shouldAutoPrompt, isTrue);

      final guestBills =
          await gRepo.listBills(const BillFilterQuery(view: 'VAULT'));
      expect(guestBills.data, hasLength(1));
    });

    test(
        'records SYNCED on session change after DRAFT createDraft or last CONFIRMED confirmBill, and keeps remoteBillId on confirm failure',
        () async {
      final draftBill = await seedPersonalBill(
        guestRepo,
        title: 'Nháp hủy giữa chừng',
        purchaseDate: '2026-12-01',
        key: 'sc_draft',
        confirm: false,
      );
      final syncStore = SqliteGuestSyncStore(localDb);
      final service = GuestSyncService(
        guestBillRepository: guestRepo,
        syncStore: syncStore,
      );
      final remoteRepo = _RecordingSyncBillRepository();

      // 1. Session changes during DRAFT createDraft -> stored as SYNCED so re-login has no phantom prompt.
      final draftStarted = Completer<void>();
      final draftGate = Completer<void>();
      var valid = true;
      remoteRepo.onCreateDraft = (input, key) async {
        draftStarted.complete();
        await draftGate.future;
        return remoteRepo.storeCreatedBill(input, forcedId: 'remote_draft_1');
      };
      final draftFuture = service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => valid,
      );
      await draftStarted.future;
      valid = false;
      draftGate.complete();

      final draftResult = await draftFuture;
      expect(draftResult.cancelledBySessionChange, isTrue);
      final anAfterDraft = await syncStore.listRecordsForUser('u_an');
      expect(anAfterDraft[draftBill.id]?.status, GuestSyncRecordStatus.synced);
      expect(anAfterDraft[draftBill.id]?.remoteBillId, 'remote_draft_1');

      // 2. Last CONFIRMED bill: confirmBill fails once -> outcome records created remoteBillId;
      //    retry flips session invalid during last confirmBill -> marks SYNCED and cancelledBySessionChange == true.
      final confirmedBill = await seedPersonalBill(
        guestRepo,
        title: 'Đã chốt cuối cùng',
        purchaseDate: '2026-12-02',
        key: 'sc_conf_last',
      );
      remoteRepo.onCreateDraft = null;
      remoteRepo.onConfirmBill = (billId, expectedVersion, key) async {
        throw NetworkUncertainException(
          idempotencyKey: key,
          endpoint: 'POST /bills/$billId/confirm',
          message: 'Mất mạng',
        );
      };
      final failResult = await service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => true,
      );
      expect(failResult.failedCount, 1);
      final createdConfirmedRemoteId =
          remoteRepo.createdRemoteIdByTitle[confirmedBill.title]!;
      expect(
        failResult.outcomes.single.remoteBillId,
        createdConfirmedRemoteId,
      );

      final confirmStarted = Completer<void>();
      final confirmGate = Completer<void>();
      valid = true;
      remoteRepo.onConfirmBill = (billId, expectedVersion, key) async {
        confirmStarted.complete();
        await confirmGate.future;
        remoteRepo.overrideRemoteStatus(
          billId,
          status: BillStatus.confirmed,
          version: expectedVersion + 1,
        );
        return null;
      };
      final lastFuture = service.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => valid,
      );
      await confirmStarted.future;
      valid = false;
      confirmGate.complete();

      final lastResult = await lastFuture;
      expect(lastResult.cancelledBySessionChange, isTrue);
      final anAfterLast = await syncStore.listRecordsForUser('u_an');
      expect(
        anAfterLast[confirmedBill.id]?.status,
        GuestSyncRecordStatus.synced,
      );
      expect(
        await syncStore.getPromptDecision('u_an'),
        GuestSyncPromptDecision.none,
      );
    });

    test(
        'GuestSyncController ignores checkForPostLoginPrompt, declinePrompt, and dismissPrompt while syncNow is in flight',
        () async {
      await seedPersonalBill(
        guestRepo,
        title: 'Hóa đơn đang sync',
        purchaseDate: '2026-12-03',
        key: 'ctrl_sync',
      );
      final remoteRepo = _RecordingRemoteSyncBillRepository();
      final createStarted = Completer<void>();
      final createGate = Completer<void>();
      remoteRepo.onCreateDraft = (input, key) async {
        createStarted.complete();
        await createGate.future;
        return null;
      };

      final container = ProviderContainer(
        overrides: [
          demoModeProvider.overrideWithValue(false),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          exmaLocalDbProvider.overrideWithValue(localDb),
          remoteBillRepositoryProvider.overrideWithValue(remoteRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(sessionProvider.notifier).setAuthenticated(
            userId: 'u_an',
            displayName: 'An',
            email: 'an@example.com',
            accessToken: 'jwt_ctrl_guard',
          );
      final controller = container.read(guestSyncControllerProvider.notifier);
      await controller.checkForPostLoginPrompt();
      expect(container.read(guestSyncControllerProvider).promptVisible, isTrue);

      final syncFuture = controller.syncNow();
      await createStarted.future;
      expect(container.read(guestSyncControllerProvider).isSyncing, isTrue);

      // Re-entrant calls while syncing must not orphan _opId or hide the sheet.
      await controller.checkForPostLoginPrompt();
      await controller.checkForPostLoginPrompt(forcePrompt: true);
      await controller.declinePrompt();
      controller.dismissPrompt();
      expect(container.read(guestSyncControllerProvider).isSyncing, isTrue);
      expect(container.read(guestSyncControllerProvider).promptVisible, isTrue);

      createGate.complete();
      final res = await syncFuture;
      expect(res?.isComplete, isTrue);
      expect(container.read(guestSyncControllerProvider).isSyncing, isFalse);
      expect(
        container.read(guestSyncControllerProvider).lastResult?.syncedCount,
        1,
      );
      expect(
        await SqliteGuestSyncStore(localDb).getPromptDecision('u_an'),
        GuestSyncPromptDecision.completed,
      );
    });

    test(
        'cancels before createDraft if session changes during ensurePendingRecord, and cancels after DRAFT markSynced without completing prompt',
        () async {
      final baseStore = SqliteGuestSyncStore(localDb);

      // 1. Session changes while SQLite writes ensurePendingRecord -> createDraft is NEVER called.
      final confirmedBill = await seedPersonalBill(
        guestRepo,
        title: 'Hóa đơn dừng trước createDraft',
        purchaseDate: '2026-12-01',
        key: 'ensure_race',
      );
      final ensureStarted = Completer<void>();
      final ensureGate = Completer<void>();
      final pausingEnsureStore = _PausingGuestSyncStore(
        baseStore,
        onEnsurePendingRecord: () async {
          ensureStarted.complete();
          await ensureGate.future;
        },
      );
      final remoteRepo = _RecordingSyncBillRepository();
      var valid = true;
      final service1 = GuestSyncService(
        guestBillRepository: guestRepo,
        syncStore: pausingEnsureStore,
      );

      final ensureFuture = service1.syncPendingPersonalBills(
        targetUserId: 'u_an',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => valid,
      );
      await ensureStarted.future;
      valid = false;
      ensureGate.complete();

      final ensureResult = await ensureFuture;
      expect(ensureResult.cancelledBySessionChange, isTrue);
      expect(remoteRepo.createCalls, isEmpty);
      expect(remoteRepo.confirmCalls, isEmpty);
      expect(
        await baseStore.getPromptDecision('u_an'),
        GuestSyncPromptDecision.none,
      );
      final pendingRecords = await baseStore.listRecordsForUser('u_an');
      expect(
        pendingRecords[confirmedBill.id]?.status,
        GuestSyncRecordStatus.pending,
      );
      expect(
        pendingRecords[confirmedBill.id]?.createIdempotencyKey,
        isNotEmpty,
      );
      expect(
        pendingRecords[confirmedBill.id]?.confirmIdempotencyKey,
        isNotEmpty,
      );

      // 2. Session changes during markSynced of a PERSONAL DRAFT -> cancelledBySessionChange == true
      //    while record is preserved as SYNCED and prompt decision stays NONE.
      final tmpDir = Directory.systemTemp.createTempSync('exma_draft_mark_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final draftDb = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: p.join(tmpDir.path, 'exma_local.db'),
      );
      addTearDown(draftDb.close);
      final draftGuestRepo = GuestBillRepository(draftDb);
      final draftBaseStore = SqliteGuestSyncStore(draftDb);
      final draftBill = await seedPersonalBill(
        draftGuestRepo,
        title: 'Nháp dừng sau markSynced',
        purchaseDate: '2026-12-02',
        key: 'draft_mark_race',
        confirm: false,
      );
      final markStarted = Completer<void>();
      final markGate = Completer<void>();
      final pausingMarkStore = _PausingGuestSyncStore(
        draftBaseStore,
        onMarkSynced: () async {
          markStarted.complete();
          await markGate.future;
        },
      );
      valid = true;
      final service2 = GuestSyncService(
        guestBillRepository: draftGuestRepo,
        syncStore: pausingMarkStore,
      );
      final markFuture = service2.syncPendingPersonalBills(
        targetUserId: 'u_binh',
        remoteBillRepository: remoteRepo,
        isSessionStillValid: () => valid,
      );
      await markStarted.future;
      valid = false;
      markGate.complete();

      final markResult = await markFuture;
      expect(markResult.cancelledBySessionChange, isTrue);
      final binhRecords = await draftBaseStore.listRecordsForUser('u_binh');
      expect(
        binhRecords[draftBill.id]?.status,
        GuestSyncRecordStatus.synced,
      );
      expect(
        await draftBaseStore.getPromptDecision('u_binh'),
        GuestSyncPromptDecision.none,
      );
    });
  });
}

class _NoopAuthRepository implements AuthRepository {
  @override
  Future<void> logout({String? refreshToken}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordedCreateCall {
  final CreateBillInput input;
  final String idempotencyKey;
  const _RecordedCreateCall(this.input, this.idempotencyKey);
}

class _RecordedConfirmCall {
  final String billId;
  final int expectedVersion;
  final String idempotencyKey;
  const _RecordedConfirmCall(
    this.billId,
    this.expectedVersion,
    this.idempotencyKey,
  );
}

class _RecordingSyncBillRepository implements BillRepository {
  int _seq = 0;
  final Map<String, BillDetailDto> _billsById = {};
  final Map<String, String> createdRemoteIdByTitle = {};
  final List<_RecordedCreateCall> createCalls = [];
  final List<_RecordedConfirmCall> confirmCalls = [];
  final List<String> getDetailCalls = [];

  Future<BillDetailDto?> Function(CreateBillInput input, String idempotencyKey)?
      onCreateDraft;
  Future<BillDetailDto?> Function(
    String billId,
    int expectedVersion,
    String idempotencyKey,
  )? onConfirmBill;

  BillDetailDto storeCreatedBill(
    CreateBillInput input, {
    String? forcedId,
  }) {
    final id = forcedId ?? 'remote_${++_seq}';
    final total = input.items.fold<int>(
          0,
          (sum, item) => sum + item.quantity.lineTotalVnd(item.unitPriceVnd),
        ) -
        input.discountVnd +
        input.extraFeeVnd;
    final bill = BillDetailDto(
      id: id,
      ownerId: input.payerId ?? 'u_unknown',
      payerId: input.payerId ?? 'u_unknown',
      discountVnd: input.discountVnd,
      extraFeeVnd: input.extraFeeVnd,
      scope: BillScopeType.fromJson(input.scope),
      title: input.title,
      merchantName: input.merchantName,
      purchaseDate: input.purchaseDate,
      totalAmountVnd: total,
      currencyCode: input.currencyCode,
      exchangeRateToVnd: input.exchangeRateToVnd,
      status: BillStatus.draft,
      claimStatus: BillClaimStatus.none,
      paymentStatus: BillPaymentStatus.notApplicable,
      version: 1,
      contentVersion: 1,
      createdAt: '2026-12-20T00:00:00Z',
      items: const [],
      participantSummaries: const [],
      obligations: const [],
    );
    _billsById[id] = bill;
    createdRemoteIdByTitle[input.title] = id;
    return bill;
  }

  void overrideRemoteStatus(
    String billId, {
    required BillStatus status,
    required int version,
  }) {
    final existing = _billsById[billId]!;
    _billsById[billId] = BillDetailDto(
      id: existing.id,
      ownerId: existing.ownerId,
      payerId: existing.payerId,
      discountVnd: existing.discountVnd,
      extraFeeVnd: existing.extraFeeVnd,
      scope: existing.scope,
      title: existing.title,
      merchantName: existing.merchantName,
      purchaseDate: existing.purchaseDate,
      totalAmountVnd: existing.totalAmountVnd,
      currencyCode: existing.currencyCode,
      exchangeRateToVnd: existing.exchangeRateToVnd,
      status: status,
      claimStatus: existing.claimStatus,
      paymentStatus: existing.paymentStatus,
      version: version,
      contentVersion: existing.contentVersion,
      createdAt: existing.createdAt,
      confirmedAt: status == BillStatus.confirmed
          ? '2026-12-20T00:05:00Z'
          : existing.confirmedAt,
      items: existing.items,
      participantSummaries: existing.participantSummaries,
      obligations: existing.obligations,
    );
  }

  @override
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  }) async {
    createCalls.add(_RecordedCreateCall(input, idempotencyKey));
    final intercepted = await onCreateDraft?.call(input, idempotencyKey);
    if (intercepted != null) return intercepted;
    return storeCreatedBill(input);
  }

  @override
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    confirmCalls.add(
      _RecordedConfirmCall(billId, expectedVersion, idempotencyKey),
    );
    final intercepted =
        await onConfirmBill?.call(billId, expectedVersion, idempotencyKey);
    if (intercepted != null) return intercepted;
    overrideRemoteStatus(
      billId,
      status: BillStatus.confirmed,
      version: expectedVersion + 1,
    );
    return _billsById[billId]!;
  }

  @override
  Future<DataEnvelope<BillDetailDto>> getBillDetail(String billId) async {
    getDetailCalls.add(billId);
    return DataEnvelope(
      data: _billsById[billId]!,
      fetchedAt: DateTime.utc(2026, 12, 20),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingRemoteSyncBillRepository extends _RecordingSyncBillRepository
    implements RemoteBillRepository {}

class _PausingGuestSyncStore implements GuestSyncStore {
  final GuestSyncStore _delegate;
  final Future<void> Function()? onEnsurePendingRecord;
  final Future<void> Function()? onMarkSynced;

  const _PausingGuestSyncStore(
    this._delegate, {
    this.onEnsurePendingRecord,
    this.onMarkSynced,
  });

  @override
  Future<GuestSyncPromptDecision> getPromptDecision(String targetUserId) =>
      _delegate.getPromptDecision(targetUserId);

  @override
  Future<void> setPromptDecision(
    String targetUserId,
    GuestSyncPromptDecision decision,
  ) =>
      _delegate.setPromptDecision(targetUserId, decision);

  @override
  Future<Map<String, GuestSyncRecord>> listRecordsForUser(
    String targetUserId,
  ) =>
      _delegate.listRecordsForUser(targetUserId);

  @override
  Future<GuestSyncRecord> ensurePendingRecord({
    required String guestBillId,
    required String targetUserId,
    required String createIdempotencyKey,
    required String confirmIdempotencyKey,
  }) async {
    final record = await _delegate.ensurePendingRecord(
      guestBillId: guestBillId,
      targetUserId: targetUserId,
      createIdempotencyKey: createIdempotencyKey,
      confirmIdempotencyKey: confirmIdempotencyKey,
    );
    await onEnsurePendingRecord?.call();
    return record;
  }

  @override
  Future<void> markDraftCreated({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  }) =>
      _delegate.markDraftCreated(
        guestBillId: guestBillId,
        targetUserId: targetUserId,
        remoteBillId: remoteBillId,
        remoteVersion: remoteVersion,
      );

  @override
  Future<void> markSynced({
    required String guestBillId,
    required String targetUserId,
    required String remoteBillId,
    required int remoteVersion,
  }) async {
    await _delegate.markSynced(
      guestBillId: guestBillId,
      targetUserId: targetUserId,
      remoteBillId: remoteBillId,
      remoteVersion: remoteVersion,
    );
    await onMarkSynced?.call();
  }

  @override
  Future<void> markAttemptError({
    required String guestBillId,
    required String targetUserId,
    required String errorMessage,
  }) =>
      _delegate.markAttemptError(
        guestBillId: guestBillId,
        targetUserId: targetUserId,
        errorMessage: errorMessage,
      );
}
