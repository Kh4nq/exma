import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/notifications/domain/notification_models.dart';
import 'package:exma_mobile/features/notifications/domain/notification_repository.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/receipt_image_screen.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/data/remote_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/presentation/payment_profile_screen.dart';
import 'package:exma_mobile/main.dart' as app;

void main() {
  sqfliteFfiInit();

  tearDown(() {
    ReceiptImageMemoryStore.clearForTest();
  });

  testWidgets(
      'HomeScreen shows counterparty net debt and friend tap opens /debts/pair/:userId',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(true),
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_home_direct_test',
        );
    await t.pumpAndSettle();

    final binhCard = find.byKey(const Key('home-person-${BillFixtures.binh}'));
    await t.scrollUntilVisible(
      binhCard,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();

    expect(find.textContaining('hóa đơn chung'), findsWidgets);
    expect(find.text('+180.000 đ'), findsOneWidget);
    await t.tap(binhCard);
    await t.pumpAndSettle();

    expect(find.byKey(const Key('pair-debt-placeholder')), findsOneWidget);
    expect(find.textContaining('Bình'), findsOneWidget);
  });

  testWidgets(
      'OcrScanScreen hides HD05 debug jargon and parses pasted Vietnamese receipt text',
      (t) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const OcrScanScreen(),
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await t.pumpAndSettle();

    expect(find.textContaining('HD05'), findsNothing);
    expect(find.textContaining('Kịch bản mẫu'), findsNothing);

    final toggleBtn = find.byKey(const Key('ocr-toggle-paste-text'));
    await t.scrollUntilVisible(
      toggleBtn,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(toggleBtn);
    await t.pumpAndSettle();

    final pasteField = find.byKey(const Key('ocr-paste-text-field'));
    await t.scrollUntilVisible(
      pasteField,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.enterText(
      pasteField,
      'Cà phê sữa 2 x 25000 50000\nTổng cộng 50000',
    );
    final parseBtn = find.byKey(const Key('ocr-parse-text-submit'));
    await t.scrollUntilVisible(
      parseBtn,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(parseBtn);
    await t.pumpAndSettle();

    expect(find.byType(OcrReviewScreen), findsOneWidget);
    expect(find.textContaining('Cà phê sữa'), findsWidgets);
  });

  testWidgets(
      'ReceiptImageScreen renders memory-cached image bytes cleanly without local error',
      (t) async {
    const mockPath = 'mock-web/receipt-1.png';
    ReceiptImageMemoryStore.registerPickedBytes(
      mockPath,
      Uint8List.fromList(kSampleQrPngBytes),
    );

    await t.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ReceiptImageScreen(path: mockPath)),
      ),
    );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('ocr-original-image')), findsOneWidget);
    expect(find.textContaining('Không mở được ảnh'), findsNothing);
  });

  testWidgets(
      'ItemSearchScreen finds matching bills by title/merchant alongside items',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(true),
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_search_bill_hit_test',
        );
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('home-search')));
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('search-query-field')), 'Bữa tối');
    await t.pumpAndSettle();

    expect(find.text('HÓA ĐƠN KHỚP TỪ KHÓA'), findsOneWidget);
    expect(find.byKey(Key('search-bill-hit-${BillFixtures.h01.id}')),
        findsOneWidget);
  });

  testWidgets(
      'ProfileScreen demo account switcher changes perspective cleanly in EXMA_DEMO_MOCK',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final repo = MockBillRepository();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          demoModeProvider.overrideWithValue(true),
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(repo),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_demo_switch_test',
        );
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('nav-profile')));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('profile-settings-action')));
    await t.pumpAndSettle();

    expect(find.text('Chuyển nhanh góc nhìn thành viên'), findsOneWidget);

    await t.tap(find.byKey(const Key('demo-switch-chi')));
    await t.pumpAndSettle();

    final session = container.read(billSessionProvider);
    expect(session.userId, equals(BillFixtures.chi));
    expect(session.displayName, equals('Chi'));

    final chiNotifs = container.read(notificationControllerProvider).items;
    expect(chiNotifs, isNotEmpty);
    expect(chiNotifs.any((n) => n.resourceId == 'inv_demo_01'), isFalse);
  });

  testWidgets(
      'Demo mock confirms PERSONAL bill after Guest -> Register new account flow',
      (t) async {
    final repo = MockBillRepository();
    await t.pumpWidget(
      ProviderScope(
        overrides: app.buildDemoMockOverrides(repository: repo),
        child: const app.ExmaApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));

    // 1) Simulate visiting Guest Mode first (which used to freeze ownerId lookup),
    //    then tapping back to /login and registering a new user.
    container.read(authControllerProvider.notifier).continueAsGuest();
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('guest-home-back')));
    await t.pumpAndSettle();

    final toRegister = find.byKey(const Key('login-to-register'));
    await t.scrollUntilVisible(
      toRegister,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(toRegister);
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('register-name')), 'An');
    await t.enterText(
      find.byKey(const Key('register-email')),
      'an.real@gmail.com',
    );
    await t.enterText(
      find.byKey(const Key('register-password')),
      'Password123!',
    );
    await t.enterText(
      find.byKey(const Key('register-confirm-password')),
      'Password123!',
    );
    final registerBtn = find.byKey(const Key('register-submit'));
    await t.scrollUntilVisible(
      registerBtn,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(registerBtn);
    await t.pumpAndSettle();

    await t.enterText(find.byKey(const Key('otp-code')), '123456');
    await t.tap(find.byKey(const Key('otp-submit')));
    await t.pumpAndSettle();

    expect(
      container.read(billSessionProvider).userId,
      startsWith('01930000-0000-7000-8099-'),
    );

    // 2) Create a PERSONAL manual bill and confirm it through Step 3.
    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill-manual')));
    await t.pumpAndSettle();

    await t.enterText(
      find.byKey(const Key('bill-title')),
      'Hóa đơn Quán Nhà',
    );
    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('add-item')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('item-name')), 'Combo tối');
    await t.enterText(find.byKey(const Key('item-price')), '360000');
    await t.enterText(find.byKey(const Key('item-quantity')), '1');
    await t.pump();
    await t.tap(find.byKey(const Key('save-item')));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();

    final editor = container.read(billEditorProvider('new'));
    expect(editor.canConfirm, isTrue);

    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();

    expect(find.textContaining('Không thể hoàn tất'), findsNothing);
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsNothing);
  });

  testWidgets(
      'Home + OCR sample flow advances to Step 3 and confirms bill without CircularDependencyError',
      (t) async {
    final repo = MockBillRepository();
    await t.pumpWidget(
      ProviderScope(
        overrides: app.buildDemoMockOverrides(repository: repo),
        child: const app.ExmaApp(),
      ),
    );
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('nav-add-bill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('nav-add-bill-ocr')));
    await t.pumpAndSettle();

    await t.tap(find.text('Dùng ảnh mẫu'));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('ocr-apply')));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('next-step')));
    await t.pumpAndSettle();

    expect(find.textContaining('Không thể hoàn tất'), findsNothing);
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsNothing);
  });

  testWidgets(
      'PaymentProfileScreen uploads Web blob QR image via fileBytes and fileName without dart:io',
      (t) async {
    t.view.physicalSize = const Size(480, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final fakeApi = _QrUploadApiClient();
    final paymentRepo = RemotePaymentProfileRepository(fakeApi);
    final picker = _BytesOnlyQrPicker(
      PickedQrImage(
        path: 'blob:http://localhost:8080/qr-blob',
        bytes: Uint8List.fromList(kSampleQrPngBytes),
        fileName: 'my_qr.png',
      ),
    );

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
          paymentProfileRepositoryProvider.overrideWithValue(paymentRepo),
          qrImagePickerProvider.overrideWithValue(picker),
        ],
        child: const MaterialApp(home: PaymentProfileScreen()),
      ),
    );
    await t.pumpAndSettle();

    final uploadBtn = find.byKey(const Key('upload-qr-button'));
    await t.ensureVisible(uploadBtn);
    await t.tap(uploadBtn);
    await t.pumpAndSettle();

    expect(fakeApi.lastFilePath, 'blob:http://localhost:8080/qr-blob');
    expect(fakeApi.lastFileBytes, kSampleQrPngBytes);
    expect(fakeApi.lastFileName, 'my_qr.png');
    expect(find.textContaining('Đã tải lên ảnh QR nhận tiền'), findsOneWidget);
    expect(find.byKey(const Key('local-qr-preview-image')), findsOneWidget);

    // A refresh must fetch the current server image, even with unchanged metadata.
    await t.enterText(find.byKey(const Key('payment-bank-name')), 'Unsaved bank');
    await t.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('local-qr-preview-image')), findsNothing);
    expect(find.byKey(const Key('server-qr-preview-image')), findsOneWidget);
    expect(find.text('Unsaved bank'), findsOneWidget);

    // A profile update from another device must evict a local preview too.
    await t.ensureVisible(uploadBtn);
    await t.tap(uploadBtn);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('local-qr-preview-image')), findsOneWidget);
    fakeApi.version++;
    ProviderScope.containerOf(t.element(uploadBtn), listen: false)
        .invalidate(myPaymentProfileProvider);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('server-qr-preview-image')), findsOneWidget);
    expect(find.text('Unsaved bank'), findsOneWidget);
  });

  testWidgets(
      'MainShell silently refreshes unread badge when switching tabs without opening /notifications',
      (t) async {
    final tokenStore = InMemoryTokenStore();
    final billRepo = MockBillRepository();
    final notifRepo = _LiveUnreadNotifRepo();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          billRepositoryProvider.overrideWithValue(billRepo),
          notificationRepositoryProvider.overrideWithValue(notifRepo),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    await container.read(sessionProvider.notifier).setAuthenticated(
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
          accessToken: 'jwt_shell_silent_refresh',
        );
    await t.pumpAndSettle();
    expect(container.read(unreadNotificationCountProvider), 0);

    // Server receives a new notification while user stays on Home, then user switches to Bills tab.
    notifRepo.addUnread('n_new_1', 'Có lời mời nhóm mới');
    await t.tap(find.byKey(const Key('nav-bills')));
    await t.pumpAndSettle();

    expect(container.read(unreadNotificationCountProvider), 1);

    await t.tap(find.byKey(const Key('nav-home')));
    await t.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-notifications')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  test('buildVietQrQuickLinkUri produces valid Napas247 VietQR QuickLink URL',
      () {
    final uri = buildVietQrQuickLinkUri(
      bankName: 'Vietcombank',
      accountNumber: '0123 456 789',
      amountVnd: 180000,
      accountHolder: 'NGUYEN VAN AN',
      memo: 'ExMa Binh chuyen An',
    );
    expect(uri.scheme, 'https');
    expect(uri.host, 'img.vietqr.io');
    expect(uri.path, '/image/VCB-0123456789-compact2.png');
    expect(uri.queryParameters['amount'], '180000');
    expect(uri.queryParameters['addInfo'], 'ExMa Binh chuyen An');
    expect(uri.queryParameters['accountName'], 'NGUYEN VAN AN');

    final fallback = buildVietQrQuickLinkUri(
      bankName: null,
      accountNumber: '987654321',
      amountVnd: 90000,
      memo: 'Tra tien',
    );
    expect(fallback.host, 'dl.vietqr.io');
    expect(fallback.path, '/pay');
    expect(fallback.queryParameters['account'], '987654321');
  });
}

class _BytesOnlyQrPicker implements BytesQrImagePicker {
  final PickedQrImage picked;
  const _BytesOnlyQrPicker(this.picked);

  @override
  Future<String?> pickQrImagePath() async => picked.path;

  @override
  Future<PickedQrImage?> pickQrImageWithBytes() async => picked;
}

class _QrUploadApiClient implements ApiClient {
  bool _hasQr = false;
  int version = 2;
  String? lastFilePath;
  List<int>? lastFileBytes;
  String? lastFileName;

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
        'has_qr': _hasQr,
        'version': _hasQr ? version : 1,
      },
      requestId: 'req_pp_get',
      serverTime: DateTime.utc(2026, 12, 8),
    );
  }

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
  }) async {
    lastFilePath = filePath;
    lastFileBytes = fileBytes;
    lastFileName = fileName;
    _hasQr = true;
    return ApiResponse(
      data: {
        'id': 'pp_an',
        'user_id': BillFixtures.an,
        'display_name': 'An',
        'bank_name': 'Vietcombank',
        'account_holder': 'NGUYEN VAN AN',
        'account_number': '0123456789',
        'has_qr': true,
        'version': 2,
      },
      requestId: 'req_pp_up',
      serverTime: DateTime.utc(2026, 12, 8),
    );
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
  Future<List<int>> getBytes(String path, {bool includeAuth = true}) async {
    if (path == '/users/me/payment-profile/qr') {
      if (!_hasQr) {
        throw const ApiError(
          statusCode: 404,
          code: 'NOT_FOUND',
          message: 'Bạn chưa tải lên ảnh QR.',
        );
      }
      return lastFileBytes ?? kSampleQrPngBytes;
    }
    throw UnimplementedError();
  }
}

class _LiveUnreadNotifRepo implements NotificationRepository {
  final List<NotificationItemDto> _items = [];

  void addUnread(String id, String title) {
    _items.add(
      NotificationItemDto(
        id: id,
        eventType: 'GROUP_INVITATION_RECEIVED',
        resourceType: 'INVITATION',
        resourceId: 'inv_1',
        title: title,
        body: 'Chi tiết $title',
        isRead: false,
        createdAt: DateTime.utc(2026, 12, 8, 12),
      ),
    );
  }

  @override
  Future<NotificationListPage> listNotifications({
    bool unreadOnly = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final filtered =
        unreadOnly ? _items.where((i) => !i.isRead).toList() : List.of(_items);
    return NotificationListPage(
      items: filtered,
      unreadCount: _items.where((i) => !i.isRead).length,
    );
  }

  @override
  Future<NotificationItemDto> markRead(String notificationId) async =>
      _items.firstWhere((i) => i.id == notificationId).copyWith(isRead: true);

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
