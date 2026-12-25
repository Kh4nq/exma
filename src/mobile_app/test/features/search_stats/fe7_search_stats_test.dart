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
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_search_stats_repository.dart';
import 'package:exma_mobile/features/search_stats/application/search_stats_providers.dart';
import 'package:exma_mobile/features/search_stats/data/mock_search_stats_repository.dart';
import 'package:exma_mobile/features/search_stats/data/remote_search_stats_repository.dart';
import 'package:exma_mobile/features/search_stats/domain/search_stats_repository.dart';

class _SearchApiCall {
  final String method;
  final String path;
  final Map<String, dynamic>? query;
  const _SearchApiCall(this.method, this.path, {this.query});
}

class _FakeSearchStatsApiClient implements ApiClient {
  final List<_SearchApiCall> calls = [];
  bool offline = false;
  Map<String, dynamic> nextData = const {};
  final DateTime serverTime = DateTime.utc(2026, 11, 22, 8, 30);

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    calls.add(_SearchApiCall('GET', path, query: queryParameters));
    if (offline) {
      throw const ApiError(
        code: 'NETWORK_ERROR',
        message: 'Không có kết nối mạng.',
      );
    }
    return ApiResponse(
      data: nextData,
      requestId: 'req_search_stats_test',
      serverTime: serverTime,
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnsupportedError('Unexpected POST');

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnsupportedError('Unexpected PUT');

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnsupportedError('Unexpected PATCH');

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

BillDetail _coffeeBill({
  required String id,
  required String title,
  required String merchant,
  required String purchaseDate,
  required String itemId,
  required String itemName,
  required String unit,
  required int unitPriceVnd,
}) {
  return BillDetail.fromJson({
    'id': id,
    'owner_id': BillFixtures.an,
    'payer_id': BillFixtures.an,
    'scope': 'PERSONAL',
    'group_id': null,
    'group_name': null,
    'title': title,
    'merchant_name': merchant,
    'purchase_date': purchaseDate,
    'total_amount_vnd': unitPriceVnd,
    'status': 'CONFIRMED',
    'claim_status': 'NONE',
    'payment_status': 'NOT_APPLICABLE',
    'cancel_reason': null,
    'cancelled_by': null,
    'cancelled_at': null,
    'active_settlement_batch_id': null,
    'version': 2,
    'content_version': 1,
    'created_at': '${purchaseDate}T08:00:00Z',
    'confirmed_at': '${purchaseDate}T08:05:00Z',
    'items': [
      {
        'id': itemId,
        'name': itemName,
        'unit': unit,
        'unit_price_vnd': unitPriceVnd,
        'quantity': '1',
        'line_total_vnd': unitPriceVnd,
        'category_code': 'FOOD_DRINK',
        'allocations': [
          {
            'beneficiary_id': BillFixtures.an,
            'display_name': 'An',
            'share_amount_vnd': unitPriceVnd,
          },
        ],
      },
    ],
    'participant_summaries': [
      {
        'user_id': BillFixtures.an,
        'display_name': 'An',
        'consumed_vnd': unitPriceVnd,
        'paid_advance_vnd': unitPriceVnd,
        'net_obligation_vnd': 0,
      },
    ],
    'obligations': const <Map<String, dynamic>>[],
  });
}

Future<ProviderContainer> _pumpSearchStatsApp(
  WidgetTester t, {
  required BillRepository billRepo,
  required String location,
  String selectedMonth = '2026-11',
}) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  final router = createBillRouter(initialLocation: location);
  addTearDown(router.dispose);
  final searchStatsRepo =
      MockSearchStatsRepository(billRepo, ownerId: BillFixtures.an);

  await t.pumpWidget(
    ProviderScope(
      overrides: [
        billRepositoryProvider.overrideWithValue(billRepo),
        searchRepositoryProvider.overrideWithValue(searchStatsRepo),
        statsRepositoryProvider.overrideWithValue(searchStatsRepo),
        selectedStatsMonthProvider.overrideWith((ref) => selectedMonth),
        billRouterProvider.overrideWithValue(router),
        billSessionProvider.overrideWithValue(
          const SessionState(
            mode: AppMode.authenticated,
            userId: BillFixtures.an,
            displayName: 'An',
          ),
        ),
        billParticipantsProvider.overrideWithValue(const [
          BillParticipant(BillFixtures.an, 'An'),
          BillParticipant(BillFixtures.binh, 'Bình'),
          BillParticipant(BillFixtures.chi, 'Chi'),
        ]),
      ],
      child: const BillsApp(),
    ),
  );
  await t.pumpAndSettle();
  return ProviderScope.containerOf(t.element(find.byType(BillsApp)));
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  sqfliteFfiInit();

  test(
    'RemoteSearchStatsRepository validates 422 inverted filters, forwards HD07 query params, and isolates offline stale cache',
    () async {
      final localDb = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(localDb.close);
      final cache = AccountReadCacheStore(localDb);
      final api = _FakeSearchStatsApiClient();
      final repoAn = RemoteSearchStatsRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.an,
      );
      final repoBinh = RemoteSearchStatsRepository(
        api,
        cacheStore: cache,
        userId: BillFixtures.binh,
      );

      // 422 client guard on inverted date range and inverted unit price range
      await expectLater(
        repoAn.searchItems(
          const ItemSearchQuery(
            fromDate: '2026-11-20',
            toDate: '2026-11-01',
          ),
        ),
        throwsA(
          isA<ApiError>().having((e) => e.statusCode, 'statusCode', 422),
        ),
      );
      await expectLater(
        repoAn.searchItems(
          const ItemSearchQuery(
            minUnitPriceVnd: 100000,
            maxUnitPriceVnd: 20000,
          ),
        ),
        throwsA(
          isA<ApiError>().having((e) => e.statusCode, 'statusCode', 422),
        ),
      );
      expect(api.calls, isEmpty);

      // Online search, price-history, and monthly stats
      api.nextData = {
        'items': [
          {
            'bill_item_id': 'item_cf_1',
            'bill_id': 'bill_cf_1',
            'bill_title': 'Sáng thứ hai',
            'name': 'Cà phê đen',
            'normalized_name': 'ca phe den',
            'unit': 'ly',
            'unit_price_vnd': 30000,
            'quantity': '1',
            'line_total_vnd': 30000,
            'category_code': 'FOOD_DRINK',
            'merchant_name': 'Highlands',
            'purchase_date': '2026-11-10',
            'scope': 'PERSONAL',
            'match_tier': 1,
          },
        ],
      };
      const query = ItemSearchQuery(
        q: 'ca phe den',
        fromDate: '2026-11-01',
        toDate: '2026-11-30',
        merchant: 'Highlands',
        categoryCode: 'FOOD_DRINK',
        minUnitPriceVnd: 15000,
        maxUnitPriceVnd: 50000,
      );
      final hits = await repoAn.searchItems(query);
      expect(hits.isFromStaleCache, isFalse);
      expect(hits.data.single.name, 'Cà phê đen');
      expect(api.calls.last.path, '/items/search');
      expect(api.calls.last.query?['q'], 'ca phe den');
      expect(api.calls.last.query?['category_code'], 'FOOD_DRINK');

      api.nextData = {
        'month': '2026-11',
        'period_start': '2026-11-01',
        'period_end': '2026-11-30',
        'total_spent_vnd': 150000,
        'total_advanced_vnd': 420000,
        'confirmed_bills_count': 2,
        'recent_months': [
          {'month': '2026-11', 'total_spent_vnd': 150000},
        ],
        'by_category': [
          {
            'category_code': 'FOOD_DRINK',
            'display_name': 'Ăn uống',
            'spent_vnd': 150000,
            'percentage': 100,
            'item_count': 4,
          },
        ],
        'source_bills': [
          {
            'bill_id': BillFixtures.h01.id,
            'title': 'Bữa tối nhà mình',
            'purchase_date': '2026-11-07',
            'category_codes': ['FOOD_DRINK'],
            'bill_total_vnd': 360000,
            'user_consumed_vnd': 90000,
            'user_advanced_vnd': 360000,
          },
        ],
      };
      final stats = await repoAn.getMonthlyStats('2026-11');
      expect(stats.data.totalSpentVnd, 150000);
      expect(stats.data.totalAdvancedVnd, 420000);

      // Offline fallback serves An's stale cache without leaking to Bình
      api.offline = true;
      final cachedHits = await repoAn.searchItems(query);
      expect(cachedHits.isFromStaleCache, isTrue);
      expect(cachedHits.data.single.unitPriceVnd, 30000);

      final cachedStats = await repoAn.getMonthlyStats('2026-11');
      expect(cachedStats.isFromStaleCache, isTrue);
      expect(cachedStats.data.byCategory.single.spentVnd, 150000);

      await expectLater(
        repoBinh.getMonthlyStats('2026-11'),
        throwsA(isA<ApiError>()),
      );
    },
  );

  test(
    'GuestSearchStatsRepository (SQLite offline) separates unit_groups, keeps newest displayName, and excludes CANCELLED bills in stats',
    () async {
      final localDb = ExmaLocalDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(localDb.close);
      final guestBillRepo = GuestBillRepository(localDb);
      final guestSearchStats = GuestSearchStatsRepository(localDb);
      const guestOwner = 'guest_0001';

      Future<String> createAndConfirm({
        required String title,
        required String date,
        required String name,
        required String unit,
        required int price,
      }) async {
        final draft = await guestBillRepo.createDraft(
          CreateBillInput(
            title: title,
            merchantName: 'Quán Quen',
            purchaseDate: date,
            scope: 'PERSONAL',
            items: [
              BillItemInput(
                name: name,
                unit: unit,
                unitPriceVnd: price,
                quantity: ExactQuantity.parse('1'),
                categoryCode: ItemCategory.foodDrink,
                beneficiaryIds: const [guestOwner],
              ),
            ],
          ),
          idempotencyKey: 'idem_$title',
        );
        final confirmed = await guestBillRepo.confirmBill(
          draft.id,
          expectedVersion: draft.version,
          idempotencyKey: 'idem_conf_$title',
        );
        return confirmed.id;
      }

      await createAndConfirm(
        title: 'CF sáng 01/11',
        date: '2026-11-01',
        name: 'ca phe den',
        unit: 'ly',
        price: 20000,
      );
      await createAndConfirm(
        title: 'CF sáng 05/11',
        date: '2026-11-05',
        name: 'Cà phê đen',
        unit: 'ly',
        price: 30000,
      );
      await createAndConfirm(
        title: 'Mua hạt rang xay',
        date: '2026-11-08',
        name: 'Cà phê đen',
        unit: 'túi',
        price: 120000,
      );
      final toCancelId = await createAndConfirm(
        title: 'Đặt nhầm bánh',
        date: '2026-11-09',
        name: 'Bánh ngọt',
        unit: 'cái',
        price: 99000,
      );
      await guestBillRepo.cancelBill(
        toCancelId,
        expectedVersion: 2,
        reason: 'Nhập trùng',
        idempotencyKey: 'idem_cancel_guest',
      );

      final history = (await guestSearchStats.getPriceHistory(
        normalizedName: 'ca phe den',
      ))
          .data;
      expect(history.displayName, 'Cà phê đen');
      expect(history.unitGroups.map((g) => g.unit), containsAll(['ly', 'túi']));
      final lyGroup = history.unitGroups.firstWhere((g) => g.unit == 'ly');
      final tuiGroup = history.unitGroups.firstWhere((g) => g.unit == 'túi');
      expect(lyGroup.occurrencesCount, 2);
      expect(
        lyGroup.history.map((e) => e.unitPriceVnd),
        containsAll([20000, 30000]),
      );
      expect(lyGroup.latestUnitPriceVnd, 30000);
      expect(tuiGroup.occurrencesCount, 1);
      expect(tuiGroup.latestUnitPriceVnd, 120000);

      final stats = (await guestSearchStats.getMonthlyStats('2026-11')).data;
      // 20k + 30k + 120k = 170k (99k cancelled bill excluded!)
      expect(stats.totalSpentVnd, 170000);
      expect(stats.sourceBills, hasLength(3));
      expect(stats.byCategory.single.spentVnd, 170000);
      expect(stats.recentMonths, hasLength(4));
      expect(
        stats.sourceBills.any((sb) => sb.billId == toCancelId),
        isFalse,
      );
    },
  );

  testWidgets(
    'ItemSearchScreen (UI-36, UI-44, UI-45): unaccented "ca phe den" search and 4-field filter sheet apply & clear',
    (t) async {
      final billRepo = MockBillRepository(
        fixtures: [
          _coffeeBill(
            id: 'cf_ly_30',
            title: 'Cà phê sáng',
            merchant: 'Highlands',
            purchaseDate: '2026-11-05',
            itemId: 'item_ly_30',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 30000,
          ),
          _coffeeBill(
            id: 'cf_tui_120',
            title: 'Cà phê rang xay',
            merchant: 'Siêu thị Co.op',
            purchaseDate: '2026-11-10',
            itemId: 'item_tui_120',
            itemName: 'Cà phê đen',
            unit: 'túi',
            unitPriceVnd: 120000,
          ),
        ],
      );

      await _pumpSearchStatsApp(
        t,
        billRepo: billRepo,
        location: '/search',
      );

      await t.enterText(
        find.byKey(const Key('search-query-field')),
        'ca phe den',
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle();

      expect(find.byKey(const Key('search-hit-item_ly_30')), findsOneWidget);
      expect(find.byKey(const Key('search-hit-item_tui_120')), findsOneWidget);

      // Open 4-field filter sheet (UI-44) and filter max price <= 50.000đ + merchant Highlands
      await _tap(t, find.byKey(const Key('open-search-filter')));
      expect(find.text('Lọc món đã mua'), findsWidgets);
      await t.enterText(
        find.byKey(const Key('search-filter-merchant')),
        'Highlands',
      );
      await t.enterText(
        find.byKey(const Key('search-filter-max-price')),
        '50000',
      );
      await _tap(t, find.byKey(const Key('apply-search-filter')));

      expect(find.byKey(const Key('search-hit-item_ly_30')), findsOneWidget);
      expect(find.byKey(const Key('search-hit-item_tui_120')), findsNothing);

      // Clear active filter restores both items
      await _tap(t, find.byKey(const Key('clear-active-search-filter')));
      expect(find.byKey(const Key('search-hit-item_tui_120')), findsOneWidget);
    },
  );

  testWidgets(
    'TC-34 (PriceHistoryScreen UI-37): separates Đơn vị ly vs Đơn vị túi without cross-unit averaging and opens source bill',
    (t) async {
      final billRepo = MockBillRepository(
        fixtures: [
          _coffeeBill(
            id: 'cf_ly_20',
            title: 'Cà phê vỉa hè',
            merchant: 'Quán cóc',
            purchaseDate: '2026-11-01',
            itemId: 'item_ly_20',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 20000,
          ),
          _coffeeBill(
            id: 'cf_ly_30',
            title: 'Cà phê sáng',
            merchant: 'Highlands',
            purchaseDate: '2026-11-05',
            itemId: 'item_ly_30',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 30000,
          ),
          _coffeeBill(
            id: 'cf_tui_120',
            title: 'Cà phê gói',
            merchant: 'Co.opmart',
            purchaseDate: '2026-11-10',
            itemId: 'item_tui_120',
            itemName: 'Cà phê đen',
            unit: 'túi',
            unitPriceVnd: 120000,
          ),
        ],
      );

      await _pumpSearchStatsApp(
        t,
        billRepo: billRepo,
        location:
            '/search/history?name=ca%20phe%20den&display=C%C3%A0%20ph%C3%AA%20%C4%91en',
      );

      expect(find.byKey(const Key('unit-group-card-ly')), findsOneWidget);
      expect(find.byKey(const Key('unit-group-card-túi')), findsOneWidget);
      expect(find.text('Đơn vị ly'), findsOneWidget);
      expect(find.text('Đơn vị túi'), findsOneWidget);

      // Filter to unit 'ly' via chip -> 'túi' card disappears
      await _tap(t, find.byKey(const Key('unit-chip-ly')));
      expect(find.byKey(const Key('unit-group-card-ly')), findsOneWidget);
      expect(find.byKey(const Key('unit-group-card-túi')), findsNothing);

      // Tapping a purchase row opens the source BillDetailScreen (/bills/cf_ly_30)
      await _tap(t, find.byKey(const Key('history-entry-item_ly_30')));
      expect(find.text('Cà phê sáng'), findsWidgets);
    },
  );

  testWidgets(
    'TC-35 & TC-29 (MonthlyStatsScreen UI-39, UI-77): separates consumption share (150.000 đ) from advance (420.000 đ) and excludes cancelled bills',
    (t) async {
      final billRepo = MockBillRepository();

      final container = await _pumpSearchStatsApp(
        t,
        billRepo: billRepo,
        location: '/stats',
        selectedMonth: '2026-11',
      );

      // H01: An advanced 360.000đ, consumed 90.000đ; coffee: An advanced & consumed 60.000đ -> Spent = 150.000đ, Advanced = 420.000đ
      expect(find.byKey(const Key('stats-total-spent-card')), findsOneWidget);
      expect(find.text('150.000 đ'), findsWidgets);
      expect(
        find.text('Bạn đã ứng 420.000 đ · Phần bạn 150.000 đ'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('stats-category-FOOD_DRINK')),
        findsOneWidget,
      );
      expect(
        find.byKey(Key('stats-source-bill-${BillFixtures.h01.id}')),
        findsOneWidget,
      );

      // Cancel the 60.000đ personal coffee bill (TC-29 Case 2c) -> stats immediately drops to 90.000đ
      await billRepo.cancelBill(
        BillFixtures.coffee.id,
        expectedVersion: BillFixtures.coffee.version,
        reason: 'Nhập trùng hóa đơn',
        idempotencyKey: 'idem_cancel_coffee_stats',
      );
      container.invalidate(monthlyStatsProvider('2026-11'));
      await t.pumpAndSettle();

      expect(
        find.text('Bạn đã ứng 360.000 đ · Phần bạn 90.000 đ'),
        findsOneWidget,
      );
      expect(
        find.byKey(Key('stats-source-bill-${BillFixtures.coffee.id}')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'UX & 360x800 (1.2x scale): unfiltered selectedStatsMonthProvider, vertical filter sheet without date clipping, live VND helpers, empty-vault vs no-match, and source-bill shortcut',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.2;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      // 1) Provider isolation: vault filter returning 0 bills must NOT break selectedStatsMonthProvider
      final providerBillRepo = MockBillRepository(
        fixtures: [
          _coffeeBill(
            id: 'cf_2026_10',
            title: 'Cà phê tháng 10',
            merchant: 'Highlands',
            purchaseDate: '2026-10-18',
            itemId: 'item_2026_10',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 29000,
          ),
        ],
      );
      final isolatedContainer = ProviderContainer(
        overrides: [
          billRepositoryProvider.overrideWithValue(providerBillRepo),
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
        ],
      );
      addTearDown(isolatedContainer.dispose);
      await isolatedContainer.read(searchStatsVaultBillsProvider.future);
      isolatedContainer.read(billFilterProvider.notifier).state =
          const BillFilter(
        fromDate: '2026-12-01',
        toDate: '2026-12-31',
        scope: 'GROUP',
      );
      await isolatedContainer.read(billListProvider.future);
      expect(isolatedContainer.read(billListProvider).value?.data, isEmpty);
      expect(isolatedContainer.read(selectedStatsMonthProvider), '2026-10');

      // 2) Guest empty-vault copy & fallback back-button to /guest-home when !canPop
      final emptyRepo = MockBillRepository(fixtures: const []);
      final emptyStatsRepo =
          MockSearchStatsRepository(emptyRepo, ownerId: 'guest_0001');
      final guestRouter = createBillRouter(
        initialLocation: '/search',
        session: const SessionState(
          mode: AppMode.guestOffline,
          userId: 'guest_0001',
          displayName: 'Khách',
        ),
      );
      addTearDown(guestRouter.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            billRepositoryProvider.overrideWithValue(emptyRepo),
            searchRepositoryProvider.overrideWithValue(emptyStatsRepo),
            statsRepositoryProvider.overrideWithValue(emptyStatsRepo),
            billRouterProvider.overrideWithValue(guestRouter),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.guestOffline,
                userId: 'guest_0001',
                displayName: 'Khách',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('search-empty-vault-card')), findsOneWidget);
      expect(
        find.byKey(const Key('search-stats-fallback-back')),
        findsOneWidget,
      );
      await _tap(t, find.byKey(const Key('search-stats-fallback-back')));
      expect(guestRouter.state.matchedLocation, '/guest-home');

      // 3) Populated search on 360x800 @ 1.2x: query sync, vertical filter sheet, live VND helpers, no-match clear, direct source-bill open
      final billRepo = MockBillRepository(
        fixtures: [
          _coffeeBill(
            id: 'cf_ly_30',
            title: 'Cà phê sáng',
            merchant: 'Highlands',
            purchaseDate: '2026-11-05',
            itemId: 'item_ly_30',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 30000,
          ),
        ],
      );
      final searchStatsRepo =
          MockSearchStatsRepository(billRepo, ownerId: BillFixtures.an);
      final authRouter = createBillRouter(initialLocation: '/search');
      addTearDown(authRouter.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            searchRepositoryProvider.overrideWithValue(searchStatsRepo),
            statsRepositoryProvider.overrideWithValue(searchStatsRepo),
            itemSearchQueryProvider.overrideWith(
              (ref) => const ItemSearchQuery(q: 'ca phe'),
            ),
            billRouterProvider.overrideWithValue(authRouter),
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
      expect(t.takeException(), isNull);

      final queryField = t.widget<TextField>(
        find.byKey(const Key('search-query-field')),
      );
      expect(queryField.controller?.text, 'ca phe');
      expect(find.textContaining('Highlands · 05/11/2026'), findsOneWidget);

      await _tap(t, find.byKey(const Key('open-search-filter')));
      expect(t.takeException(), isNull);

      final fromRect = t.getRect(find.byKey(const Key('search-filter-from-date')));
      final toRect = t.getRect(find.byKey(const Key('search-filter-to-date')));
      // Stacked vertically with full width (> 280px on 360px screen, never clipped to 83px!)
      expect(fromRect.top, lessThan(toRect.top));
      expect(fromRect.width, greaterThan(280));
      expect(toRect.width, greaterThan(280));

      // Direct tester.enterText works on both date fields + live VND helperText on price fields
      await t.enterText(
        find.byKey(const Key('search-filter-from-date')),
        '2026-11-01',
      );
      await t.enterText(
        find.byKey(const Key('search-filter-to-date')),
        '2026-11-30',
      );
      await t.enterText(
        find.byKey(const Key('search-filter-min-price')),
        '25000',
      );
      await t.enterText(
        find.byKey(const Key('search-filter-max-price')),
        '50000',
      );
      await t.pump();
      expect(find.text('25.000 đ'), findsOneWidget);
      expect(find.text('50.000 đ'), findsOneWidget);

      // Apply non-matching merchant -> distinct no-match card + inline clear button
      await t.enterText(
        find.byKey(const Key('search-filter-merchant')),
        'Quán Không Có',
      );
      await _tap(t, find.byKey(const Key('apply-search-filter')));
      expect(find.byKey(const Key('search-no-match-card')), findsOneWidget);
      await _tap(t, find.byKey(const Key('empty-clear-search-filter')));
      expect(find.byKey(const Key('search-hit-item_ly_30')), findsOneWidget);

      // Secondary action opens source bill directly (/bills/cf_ly_30)
      await _tap(t, find.byKey(const Key('search-hit-open-bill-item_ly_30')));
      expect(authRouter.state.matchedLocation, '/bills/cf_ly_30');
    },
  );

  testWidgets(
    'UX & 360x800 (1.2x scale): PriceHistory min/max bounds, MonthlyStats unlocked month picker, category filter chip, non-payer bill total label, and error/guest exit safety',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.2;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      // Non-payer group bill where Bình advanced 200.000đ and An consumed 100.000đ (GROCERIES)
      final nonPayerGroceries = BillDetail.fromJson({
        'id': 'bill_groceries_np',
        'owner_id': BillFixtures.binh,
        'payer_id': BillFixtures.binh,
        'scope': 'GROUP',
        'group_id': 'grp_01',
        'group_name': 'Nhà chung',
        'title': 'Đi siêu thị cuối tuần',
        'merchant_name': 'Co.opmart',
        'purchase_date': '2026-11-12',
        'total_amount_vnd': 200000,
        'status': 'CONFIRMED',
        'claim_status': 'CLOSED',
        'payment_status': 'UNPAID',
        'version': 2,
        'content_version': 1,
        'created_at': '2026-11-12T09:00:00Z',
        'confirmed_at': '2026-11-12T09:05:00Z',
        'items': [
          {
            'id': 'item_rau_1',
            'name': 'Rau củ sạch',
            'unit': 'phần',
            'unit_price_vnd': 200000,
            'quantity': '1',
            'line_total_vnd': 200000,
            'category_code': 'GROCERIES',
            'allocations': [
              {
                'beneficiary_id': BillFixtures.an,
                'display_name': 'An',
                'share_amount_vnd': 100000,
              },
              {
                'beneficiary_id': BillFixtures.binh,
                'display_name': 'Bình',
                'share_amount_vnd': 100000,
              },
            ],
          },
        ],
        'participant_summaries': [
          {
            'user_id': BillFixtures.an,
            'display_name': 'An',
            'consumed_vnd': 100000,
            'paid_advance_vnd': 0,
            'net_obligation_vnd': -100000,
          },
          {
            'user_id': BillFixtures.binh,
            'display_name': 'Bình',
            'consumed_vnd': 100000,
            'paid_advance_vnd': 200000,
            'net_obligation_vnd': 100000,
          },
        ],
        'obligations': const <Map<String, dynamic>>[],
      });

      final billRepo = MockBillRepository(
        fixtures: [
          _coffeeBill(
            id: 'cf_ly_20',
            title: 'Cà phê vỉa hè',
            merchant: 'Quán cóc',
            purchaseDate: '2026-11-01',
            itemId: 'item_ly_20',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 20000,
          ),
          _coffeeBill(
            id: 'cf_ly_35',
            title: 'Cà phê chiều',
            merchant: 'Highlands',
            purchaseDate: '2026-11-08',
            itemId: 'item_ly_35',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 35000,
          ),
          _coffeeBill(
            id: 'cf_oct_25',
            title: 'Cà phê tháng 10',
            merchant: 'Highlands',
            purchaseDate: '2026-10-15',
            itemId: 'item_oct_25',
            itemName: 'Cà phê đen',
            unit: 'ly',
            unitPriceVnd: 25000,
          ),
          nonPayerGroceries,
        ],
      );
      final searchStatsRepo =
          MockSearchStatsRepository(billRepo, ownerId: BillFixtures.an);

      // 1) PriceHistoryScreen shows Thấp nhất (20.000 đ) & Cao nhất (35.000 đ) @ 360x800 1.2x
      final historyRouter = createBillRouter(
        initialLocation:
            '/search/history?name=ca%20phe%20den&display=C%C3%A0%20ph%C3%AA%20%C4%91en',
      );
      addTearDown(historyRouter.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            searchRepositoryProvider.overrideWithValue(searchStatsRepo),
            statsRepositoryProvider.overrideWithValue(searchStatsRepo),
            billRouterProvider.overrideWithValue(historyRouter),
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
      expect(t.takeException(), isNull);
      expect(find.text('Thấp nhất'), findsOneWidget);
      expect(find.text('Cao nhất'), findsOneWidget);
      expect(find.text('20.000 đ'), findsWidgets);
      expect(find.text('35.000 đ'), findsWidgets);

      // 2) MonthlyStatsScreen navigated via /stats?month=2026-11 unlocks month picker,
      //    replaces 'Bạn đã ứng 0 đ' with 'Tổng HĐ 200.000 đ', and filters sourceBills by category
      final statsRouter =
          createBillRouter(initialLocation: '/stats?month=2026-11');
      addTearDown(statsRouter.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            billRepositoryProvider.overrideWithValue(billRepo),
            searchRepositoryProvider.overrideWithValue(searchStatsRepo),
            statsRepositoryProvider.overrideWithValue(searchStatsRepo),
            billRouterProvider.overrideWithValue(statsRouter),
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
      expect(t.takeException(), isNull);

      // Summary card strictly preserves 'Bạn đã ứng ... · Phần bạn ...' (55k advanced, 155k consumed)
      expect(
        find.text('Bạn đã ứng 55.000 đ · Phần bạn 155.000 đ'),
        findsOneWidget,
      );

      // Scroll down on 360x800 small phone to verify sourceBills rows without overflow
      await t.scrollUntilVisible(
        find.byKey(const Key('stats-source-bill-bill_groceries_np')),
        180,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      // Non-payer sourceBill row shows 'Tổng HĐ 200.000 đ · 12/11/2026' instead of 'Bạn đã ứng 0 đ'
      expect(find.textContaining('Bạn đã ứng 0 đ'), findsNothing);
      expect(
        find.text('Tổng HĐ 200.000 đ · 12/11/2026'),
        findsOneWidget,
      );

      // Tapping GROCERIES category card filters sourceBills and shows clearable chip
      await t.scrollUntilVisible(
        find.byKey(const Key('stats-category-GROCERIES')),
        -180,
      );
      await t.pumpAndSettle();
      await _tap(t, find.byKey(const Key('stats-category-GROCERIES')));
      await t.scrollUntilVisible(
        find.byKey(const Key('clear-stats-category-filter')),
        180,
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('clear-stats-category-filter')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('stats-source-bill-bill_groceries_np')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('stats-source-bill-cf_ly_35')),
        findsNothing,
      );

      await _tap(t, find.byKey(const Key('clear-stats-category-filter')));
      await t.scrollUntilVisible(
        find.byKey(const Key('stats-source-bill-cf_ly_35')),
        180,
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('stats-source-bill-cf_ly_35')),
        findsOneWidget,
      );

      // Month picker ('Đổi ›') works even when initialMonth was supplied via query param!
      await t.scrollUntilVisible(
        find.byKey(const Key('change-stats-month')),
        -240,
      );
      await t.pumpAndSettle();
      expect(find.text('Đổi ›'), findsOneWidget);
      await _tap(t, find.byKey(const Key('change-stats-month')));
      await _tap(t, find.byKey(const Key('pick-stats-month-2026-10')));
      expect(find.text('Chi tiêu tháng 10'), findsOneWidget);
      expect(
        find.text('Bạn đã ứng 25.000 đ · Phần bạn 25.000 đ'),
        findsOneWidget,
      );

      // 3) Guest /stats error state has working exit to /guest-home (never trapped or sent to /profile)
      final emptyRepo = MockBillRepository(fixtures: const []);
      final offlineApi = _FakeSearchStatsApiClient()..offline = true;
      final failingStatsRepo = RemoteSearchStatsRepository(offlineApi);
      final guestErrRouter = createBillRouter(
        initialLocation: '/stats?month=2026-11',
        session: const SessionState(
          mode: AppMode.guestOffline,
          userId: 'guest_0001',
          displayName: 'Khách',
        ),
      );
      addTearDown(guestErrRouter.dispose);

      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            billRepositoryProvider.overrideWithValue(emptyRepo),
            searchRepositoryProvider.overrideWithValue(failingStatsRepo),
            statsRepositoryProvider.overrideWithValue(failingStatsRepo),
            billRouterProvider.overrideWithValue(guestErrRouter),
            billSessionProvider.overrideWithValue(
              const SessionState(
                mode: AppMode.guestOffline,
                userId: 'guest_0001',
                displayName: 'Khách',
              ),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('stats-back-overview')), findsNothing);
      expect(find.byKey(const Key('search-stats-fallback-back')), findsOneWidget);
      await _tap(t, find.byKey(const Key('search-stats-fallback-back')));
      expect(guestErrRouter.state.matchedLocation, '/guest-home');
    },
  );
}
