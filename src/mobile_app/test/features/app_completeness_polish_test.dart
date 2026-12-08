import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/core/session/session_state.dart';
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
}
