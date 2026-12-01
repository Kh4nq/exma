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
}
