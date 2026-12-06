import 'dart:convert';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/core/config/env.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/auth/application/auth_controller.dart';
import 'package:exma_mobile/features/auth/domain/auth_models.dart';
import 'package:exma_mobile/features/auth/domain/auth_repository.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_beneficiary_provider.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_classifier_provider.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ml_kit_ocr_engine.dart';
import 'package:exma_mobile/main.dart' as app;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyStartupAuthRepo implements AuthRepository {
  int getCurrentUserCalls = 0;

  @override
  Future<AuthUserDto> getCurrentUser() async {
    getCurrentUserCalls++;
    return const AuthUserDto(
      id: BillFixtures.an,
      email: 'an@example.com',
      displayName: 'An',
    );
  }

  @override
  Future<OtpChallengeDto> login({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<AuthUserDto> lookupUserByEmail(String email) =>
      throw UnimplementedError();

  @override
  Future<OtpChallengeDto> register({
    required String displayName,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<OtpChallengeDto> resendOtp({required String challengeId}) =>
      throw UnimplementedError();

  @override
  Future<AuthSessionDto> verifyOtp({
    required String challengeId,
    required String purpose,
    required String code,
  }) =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
      'production Android startup selects the registered native OCR pair',
      (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final classifier = await t.runAsync(() => loadAiCategoryClassifier());
    await t.pumpWidget(app.buildExmaAppScope(classifier: classifier!));
    await t.pumpAndSettle();
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    expect(container.read(isMockOcrProvider), isFalse);
    expect(container.read(ocrEngineProvider), isA<MlKitOcrEngine>());
    expect(container.read(demoModeProvider), isFalse);
  });
  testWidgets(
      'default main boots real mode (demoModeProvider = false), wires AI4/AI5, and routes unauthenticated users to /login',
      (t) async {
    expect(ExmaEnv.demoMockMode, isFalse);
    await t.runAsync(app.main);
    await t.pumpAndSettle();
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    expect(find.byType(ExmaApp), findsOneWidget);
    expect(container.read(demoModeProvider), isFalse);
    expect(container.read(billSessionProvider).mode, AppMode.unauthenticated);
    expect(container.read(categoryClassifierProvider),
        isA<KeywordCategoryClassifier>());
    expect(
        container
            .read(categoryClassifierProvider)
            .classify('nước rửa chén')
            .categoryCode,
        'UTILITIES');
    expect(find.text('Đăng nhập ExMa'), findsOneWidget);
    expect(find.byKey(const Key('login-to-register')), findsOneWidget);
    expect(find.byKey(const Key('login-guest-mode')), findsOneWidget);
  });

  testWidgets(
      'ExmaApp triggers restoreSession() once on boot and redirects valid JWT session to /bills',
      (t) async {
    final classifier = await t.runAsync(() => loadAiCategoryClassifier());
    final tokenStore = InMemoryTokenStore();
    await tokenStore.writeAccessToken('persisted_jwt');
    final authRepo = _SpyStartupAuthRepo();

    await t.pumpWidget(
      app.buildExmaAppScope(
        classifier: classifier!,
        extraOverrides: [
          tokenStoreProvider.overrideWithValue(tokenStore),
          authRepositoryProvider.overrideWithValue(authRepo),
          billRepositoryProvider.overrideWithValue(MockBillRepository()),
        ],
      ),
    );
    await t.pumpAndSettle();

    expect(authRepo.getCurrentUserCalls, 1);
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    expect(container.read(demoModeProvider), isFalse);
    expect(container.read(billSessionProvider).isAuthenticated, isTrue);
    expect(container.read(billSessionProvider).userId, BillFixtures.an);
    expect(find.text('Chia cùng nhau'), findsOneWidget);
  });

  testWidgets(
      'buildDemoMockOverrides / demoMock: true keeps opt-in demo fixtures and AI4/AI5',
      (t) async {
    final classifier = await t.runAsync(() => loadAiCategoryClassifier());
    await t.pumpWidget(
      ProviderScope(
        overrides: app.buildDemoMockOverrides(classifier: classifier!),
        child: const ExmaApp(),
      ),
    );
    await t.pumpAndSettle();
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    expect(container.read(demoModeProvider), isTrue);
    expect(container.read(billSessionProvider).userId, BillFixtures.an);
    final repo = container.read(billRepositoryProvider);
    expect(repo, isA<MockBillRepository>());
    expect(container.read(categoryClassifierProvider),
        isA<KeywordCategoryClassifier>());
    final source = container.read(aiBeneficiaryHistorySourceProvider)
        as BillRepositoryBeneficiaryHistorySource;
    expect(source.repository, same(repo));
    final result = await container.read(beneficiarySuggesterProvider).suggest(
      itemName: 'Pizza',
      scopeNamespace: 'user:${BillFixtures.an}',
      groupId: BillFixtures.groupId,
      allowedParticipantIds: [
        BillFixtures.an,
        BillFixtures.binh,
        BillFixtures.chi
      ],
    );
    expect(result!.beneficiaryIds,
        [BillFixtures.an, BillFixtures.binh, BillFixtures.chi]);
    expect(container.read(isMockOcrProvider), isTrue);
    expect(container.read(ocrEngineProvider),
        same(container.read(receiptParserProvider)));
  });

  testWidgets('invalid classifier asset reports startup failure without stubs',
      (t) async {
    rootBundle.evict(categoryKeywordsAsset);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      expect(utf8.decode(message!.buffer.asUint8List()), categoryKeywordsAsset);
      return ByteData.sublistView(Uint8List.fromList(utf8.encode('{}')));
    });
    addTearDown(() {
      messenger.setMockMessageHandler('flutter/assets', null);
      rootBundle.evict(categoryKeywordsAsset);
    });
    await t.runAsync(app.main);
    messenger.setMockMessageHandler('flutter/assets', null);
    expect(t.takeException(), isA<FormatException>());
    await t.pumpAndSettle();
    expect(
        find.text('Không thể khởi tạo gợi ý phân loại. '
            'Vui lòng mở lại ứng dụng.'),
        findsOneWidget);
    expect(find.byType(BillsApp), findsNothing);
  });
}
