import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/bills_app.dart';
import 'core/config/env.dart';
import 'core/session/session_state.dart';
import 'features/bills/application/bill_providers.dart';
import 'features/bills/data/bill_fixtures.dart';
import 'features/bills/data/mock_bill_repository.dart';
import 'features/bills/domain/bill_repository.dart';
import 'features/notifications/application/notification_controller.dart';
import 'features/smart_ai/application/ai_classifier_provider.dart';
import 'features/smart_ai/application/ai_receipt_providers.dart';
import 'features/smart_ai/application/ai_platform_composition.dart';
import 'features/smart_ai/category/keyword_category_classifier.dart';

export 'app/bills_app.dart' show BillsApp, ExmaApp;

/// Opt-in mock overrides used only when `--dart-define=EXMA_DEMO_MOCK=true`
/// or explicitly injected in tests.
///
/// Note: `billGroupsProvider` and `billParticipantsProvider` are intentionally
/// NOT statically overridden so newly created groups and added participants
/// propagate live across `BillVaultScreen` and `BillEditorScreen`.
List<Override> buildDemoMockOverrides({
  KeywordCategoryClassifier? classifier,
  BillRepository? repository,
}) {
  final repo = repository ?? MockBillRepository();
  return [
    if (classifier != null) ...aiManualEntryOverrides(classifier: classifier),
    tokenStoreProvider.overrideWith((ref) => InMemoryTokenStore()),
    sessionProvider.overrideWith(
      (ref) => SessionNotifier(
        ref.watch(tokenStoreProvider),
        initialState: const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An',
          email: 'an@example.com',
        ),
      ),
    ),
    billRepositoryProvider.overrideWith((ref) {
      final session = ref.watch(billSessionProvider);
      if (session.isGuest) {
        return kIsWeb || repository != null
            ? ref.watch(webGuestBillRepositoryProvider)
            : ref.watch(guestBillRepositoryProvider);
      }
      if (repo is MockBillRepository &&
          session.userId != null &&
          session.userId!.isNotEmpty) {
        repo.ownerId = session.userId!;
        final cleanName = session.displayName?.trim();
        if (cleanName != null && cleanName.isNotEmpty) {
          repo.knownUserNames[session.userId!] = cleanName;
        }
      }
      return repo;
    }),
    demoModeProvider.overrideWithValue(true),
  ];
}

/// Builds the root [ProviderScope] + [ExmaApp] widget tree.
Widget buildExmaAppScope({
  required KeywordCategoryClassifier classifier,
  bool demoMock = ExmaEnv.demoMockMode,
  bool useNativeAndroidAiInDemo = false,
  List<Override> extraOverrides = const [],
}) {
  final overrides = <Override>[
    if (demoMock) ...[
      ...buildDemoMockOverrides(
        classifier: useNativeAndroidAiInDemo ? null : classifier,
      ),
      if (useNativeAndroidAiInDemo)
        ...aiPlatformOverrides(classifier: classifier),
    ] else ...[
      ...aiPlatformOverrides(classifier: classifier),
      ...pushPlatformOverrides(),
      demoModeProvider.overrideWithValue(false),
    ],
    ...extraOverrides,
  ];
  return ProviderScope(
    overrides: overrides,
    child: const ExmaApp(),
  );
}

/// Starts ExMa in real mode by default (`demoModeProvider = false`, session
/// restore + `/login` guard + AI4/AI5), or in mock mode when [demoMock] is true.
Future<void> runExmaApp({
  bool demoMock = ExmaEnv.demoMockMode,
  List<Override> extraOverrides = const [],
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final KeywordCategoryClassifier classifier;
  try {
    classifier = await loadAiCategoryClassifier();
  } catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'ExMa AI startup',
      context: ErrorDescription('while loading the category keyword asset'),
    ));
    runApp(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Không thể khởi tạo gợi ý phân loại. '
              'Vui lòng mở lại ứng dụng.'),
        ),
      ),
    ));
    return;
  }

  final useNativeAndroidAi =
      demoMock && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  runApp(
    buildExmaAppScope(
      classifier: classifier,
      demoMock: demoMock,
      useNativeAndroidAiInDemo: useNativeAndroidAi,
      extraOverrides: extraOverrides,
    ),
  );
}

Future<void> main() => runExmaApp();
