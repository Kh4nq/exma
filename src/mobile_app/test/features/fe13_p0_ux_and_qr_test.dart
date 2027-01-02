import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/app/theme.dart' show ExmaSecondaryPillButton;
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/bill_widgets.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/notification_repository.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/data/remote_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/presentation/payment_profile_screen.dart';
import 'package:exma_mobile/main.dart' as app;

class _FakeMyQrApiClient implements ApiClient {
  bool hasQr;
  bool qrUnavailable = false;
  bool return404OnQrBytes;
  List<int> qrBytes;
  final List<String> getBytesPaths = [];

  _FakeMyQrApiClient({
    this.hasQr = true,
    this.return404OnQrBytes = false,
    List<int>? qrBytes,
  }) : qrBytes = qrBytes ?? List<int>.from(kSampleQrPngBytes);

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool includeAuth = true,
  }) async {
    return ApiResponse(
      data: {
        'id': 'pp_an',
        'user_id': BillFixtures.an,
        'display_name': 'An',
        'bank_name': 'Vietcombank',
        'account_holder': 'NGUYEN VAN AN',
        'account_number': '0123456789',
        'has_qr': hasQr,
        'qr_unavailable': qrUnavailable,
        'version': hasQr ? 2 : 1,
      },
      requestId: 'req_get_pp',
      serverTime: DateTime.utc(2026, 12, 17),
    );
  }

  @override
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) async {
    getBytesPaths.add(path);
    if (!hasQr || return404OnQrBytes) {
      throw const ApiError(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Bạn chưa tải lên ảnh QR.',
      );
    }
    return qrBytes;
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> delete(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) async {
    hasQr = false;
    return ApiResponse(
      data: {
        'id': 'pp_an',
        'user_id': BillFixtures.an,
        'display_name': 'An',
        'bank_name': 'Vietcombank',
        'account_holder': 'NGUYEN VAN AN',
        'account_number': '0123456789',
        'has_qr': false,
        'version': 3,
      },
      requestId: 'req_del_qr',
      serverTime: DateTime.utc(2026, 12, 17),
    );
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> put(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse<Map<String, dynamic>>> patch(
    String path, {
    Object? body,
    String? idempotencyKey,
    bool includeAuth = true,
  }) =>
      throw UnimplementedError();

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
}

class _NullNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async =>
      const NotificationListPage(items: [], unreadCount: 0);

  @override
  Future<NotificationItemDto> markRead(String notificationId) =>
      throw UnimplementedError();

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> registerFcmToken({
    required String fcmToken,
    String platform = 'ANDROID',
  }) async {}

  @override
  Future<void> unregisterFcmToken(String fcmToken) async {}
}

void main() {
  sqfliteFfiInit();

  test('dd/MM/yyyy date helpers format and validate Vietnamese and ISO dates',
      () {
    expect(formatDateInputVi(DateTime(2026, 12, 7)), '07/12/2026');
    expect(parseFlexibleDateToIso('07/11/2026'), '2026-11-07');
    expect(parseFlexibleDateToIso('7/1/2026'), '2026-01-07');
    expect(parseFlexibleDateToIso('07-11-2026'), '2026-11-07');
    expect(parseFlexibleDateToIso('2026-11-07'), '2026-11-07');
    expect(parseFlexibleDateToIso('31/12/1999'), '1999-12-31');
    expect(parseFlexibleDateToIso('2101-01-01'), '2101-01-01');
    expect(parseFlexibleDateToIso('29/02/2024'), '2024-02-29');
    expect(parseFlexibleDateToIso('29/02/2025'), isNull);
    expect(parseFlexibleDateToIso('0000-01-01'), isNull);
    // Rejects impossible calendar dates like 31/02/2026
    expect(parseFlexibleDateToIso('31/02/2026'), isNull);
    expect(parseFlexibleDateToIso('not-a-date'), isNull);
    expect(tryParseFlexibleDate('17/12/2026'), DateTime(2026, 12, 17));
  });

  testWidgets('QR outage keeps profile editing and replacement available',
      (t) async {
    final api = _FakeMyQrApiClient()..qrUnavailable = true;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          paymentProfileRepositoryProvider.overrideWithValue(
            RemotePaymentProfileRepository(api),
          ),
        ],
        child: const MaterialApp(home: PaymentProfileScreen()),
      ),
    );
    await t.pumpAndSettle();
    final bank =
        t.widget<TextField>(find.byKey(const Key('payment-bank-name')));
    expect(bank.controller!.text, 'Vietcombank');
    expect(bank.enabled, isTrue);
    expect(find.textContaining('Tạm thời chưa kiểm tra được mã QR'),
        findsOneWidget);
    expect(api.getBytesPaths, isEmpty);
    expect(
        t
            .widget<FilledButton>(find.byKey(const Key('save-payment-profile')))
            .onPressed,
        isNotNull);
    final upload = t.widget<ExmaSecondaryPillButton>(
      find.byKey(const Key('upload-qr-button')),
    );
    expect(upload.onPressed, isNotNull);
  });

  testWidgets(
      'PaymentProfileScreen fetches and renders owner QR via GET /users/me/payment-profile/qr and handles 404/delete',
      (t) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final fakeApi = _FakeMyQrApiClient(hasQr: true);
    final payRepo = RemotePaymentProfileRepository(fakeApi);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          paymentProfileRepositoryProvider.overrideWithValue(payRepo),
        ],
        child: const MaterialApp(home: PaymentProfileScreen()),
      ),
    );
    await t.pumpAndSettle();

    expect(fakeApi.getBytesPaths, ['/users/me/payment-profile/qr']);
    expect(find.byKey(const Key('server-qr-preview-image')), findsOneWidget);
    expect(find.textContaining('vùng private'), findsNothing);
    expect(
      find.text('Đã lưu ảnh QR — chỉ hiển thị cho người cần chuyển tiền cho bạn'),
      findsOneWidget,
    );

    final delBtn = find.byKey(const Key('delete-qr-button'));
    await t.scrollUntilVisible(
      delBtn,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(delBtn);
    await t.pumpAndSettle();

    expect(find.byKey(const Key('server-qr-preview-image')), findsNothing);
    expect(find.text('Đã xóa ảnh QR nhận tiền.'), findsOneWidget);

    // When backend metadata says hasQr=true but QR endpoint returns 404, fallback status card is shown safely
    final api404 = _FakeMyQrApiClient(hasQr: true, return404OnQrBytes: true);
    await t.pumpWidget(
      ProviderScope(
        key: const ValueKey('qr-404-scope'),
        overrides: [
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          paymentProfileRepositoryProvider
              .overrideWithValue(RemotePaymentProfileRepository(api404)),
        ],
        child: const MaterialApp(home: PaymentProfileScreen()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('server-qr-preview-image')), findsNothing);
    expect(find.byKey(const Key('active-qr-status-card')), findsOneWidget);
  });

  testWidgets(
      'FE13 P0 audit across ProfileScreen, BillVaultScreen, BillDetailScreen, MonthlyStatsScreen, and PriceHistoryScreen at 360x800 @ 1.2x',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final repo = MockBillRepository();
    final router = createBillRouter(initialLocation: '/profile');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.buildDemoMockOverrides(repository: repo),
          notificationRepositoryProvider
              .overrideWithValue(_NullNotificationRepository()),
          billRouterProvider.overrideWithValue(router),
        ],
        child: const MediaQuery(
          data: MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.2),
          ),
          child: BillsApp(),
        ),
      ),
    );
    await t.pumpAndSettle();

    // 1) ProfileScreen: payment-info >= 48dp near top, logout at bottom + settings sheet, go('/bills')
    final payInfoFinder = find.byKey(const Key('profile-open-payment-info'));
    expect(payInfoFinder, findsOneWidget);
    expect(t.getSize(payInfoFinder).height, greaterThanOrEqualTo(48));
    expect(t.getRect(payInfoFinder).top, lessThan(260));
    expect(
      t.getSize(find.byKey(const Key('profile-search-action'))),
      const Size(48, 48),
    );
    expect(
      t.getSize(find.byKey(const Key('profile-settings-action'))),
      const Size(48, 48),
    );

    await t.scrollUntilVisible(
      find.byKey(const Key('profile-logout')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    final logoutFinder = find.byKey(const Key('profile-logout'));
    expect(t.getSize(logoutFinder).height, greaterThanOrEqualTo(48));
    expect(t.getRect(logoutFinder).top, greaterThan(250));

    // context.go('/bills') navigates cleanly without pushing a stacked back arrow
    await t.scrollUntilVisible(
      find.byKey(const Key('profile-payment-count-PAID')),
      -160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('profile-payment-count-PAID')));
    await t.pumpAndSettle();
    expect(router.state.matchedLocation, '/bills');
    expect(router.canPop(), isFalse);
    expect(t.takeException(), isNull);

    // 2) BillVaultScreen: clean AppBar, no quick nav chips, dd/MM/yyyy date filter, >= 48dp buttons
    expect(find.byKey(const Key('vault-search-action')), findsOneWidget);
    expect(find.byKey(const Key('vault-notifications-action')), findsNothing);
    expect(find.byKey(const Key('vault-profile-action')), findsNothing);
    expect(find.byKey(const Key('vault-quick-groups')), findsNothing);
    expect(find.byKey(const Key('vault-quick-debts')), findsNothing);
    expect(find.byKey(const Key('vault-quick-stats')), findsNothing);
    expect(
      t.getSize(find.byKey(const Key('vault-filter-pill'))).height,
      greaterThanOrEqualTo(48),
    );

    await t.tap(find.byKey(const Key('vault-filter-pill')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final fromField = t.widget<TextField>(find.widgetWithText(TextField, 'Từ ngày'));
    expect(fromField.decoration?.hintText, '01/11/2026');
    await t.enterText(
      find.widgetWithText(TextField, 'Từ ngày'),
      '07/11/2026',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Đến ngày'),
      '07/11/2026',
    );
    await t.tap(find.text('Áp dụng'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Ngày: 07/11/2026 → 07/11/2026'), findsOneWidget);
    await t.tap(find.byKey(const Key('clear-active-vault-filter')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);

    // 3) BillDetailScreen (CONFIRMED H01): bottom CTA, overflow ⋮ menu, no locked card, no bottom 'Về kho hóa đơn'
    final detailErrors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = detailErrors.add;
    try {
      router.go('/bills/${BillFixtures.h01.id}');
      await t.pumpAndSettle();
    } finally {
      FlutterError.onError = prevOnError;
    }
    expect(detailErrors, isEmpty, reason: detailErrors.map((e) => e.toString()).join('\n---\n'));
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsNothing);
    expect(find.text('Về kho hóa đơn'), findsNothing);
    expect(find.byKey(const Key('detail-settle-cta')), findsOneWidget);
    expect(find.byKey(const Key('bill-detail-more-menu')), findsOneWidget);
    expect(
      t.getSize(find.byKey(const Key('bill-detail-more-menu'))),
      const Size(48, 48),
    );
    expect(t.takeException(), isNull);

    await t.tap(find.byKey(const Key('bill-detail-more-menu')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cancel-bill-button')), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();

    // 4) BillDetailScreen (DRAFT H05): bottom 'Sửa bản nháp', 'Bỏ vào thùng rác' inside ⋮ menu
    router.go('/bills/${BillFixtures.h05.id}');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('edit-draft-button')), findsOneWidget);
    await t.tap(find.byKey(const Key('bill-detail-more-menu')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('trash-draft-button')), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();

    // 5) MonthlyStatsScreen & PriceHistoryScreen: no redundant bottom back buttons
    router.go('/stats?month=2026-11');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('stats-back-overview')), findsNothing);
    expect(find.text('Về tổng quan'), findsNothing);
    expect(t.takeException(), isNull);

    router.go('/search/history?name=pizza&display=Pizza');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('back-to-search-results')), findsNothing);
    expect(find.text('Về kết quả tìm kiếm'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
