import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/notifications/application/notification_controller.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/ocr/presentation/receipt_image_screen.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';
import 'package:exma_mobile/main.dart' as app;

void main() {
  sqfliteFfiInit();

  tearDown(() {
    ReceiptImageMemoryStore.clearForTest();
  });

  testWidgets(
      'HomeScreen shows shared bill count and friend tap prefills DIRECT bill editor',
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
    await t.tap(binhCard);
    await t.pumpAndSettle();

    expect(find.byKey(const Key('bill-title')), findsOneWidget);
    expect(find.text('Bình'), findsWidgets);
    expect(container.read(billEditorProvider('new')).scope, equals('DIRECT'));
    expect(
      container
          .read(billEditorProvider('new'))
          .participants
          .any((p) => p.id == BillFixtures.binh),
      isTrue,
    );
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
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsOneWidget);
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
    expect(find.text('Đã khóa chỉnh sửa tài chính'), findsOneWidget);
  });
}
