import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/bills_app.dart';
import 'features/bills/application/bill_providers.dart';
import 'features/bills/data/bill_fixtures.dart';
import 'features/bills/data/mock_bill_repository.dart';
import 'features/smart_ai/application/ai_classifier_provider.dart';
import 'features/smart_ai/application/ai_receipt_providers.dart';
import 'features/smart_ai/category/keyword_category_classifier.dart';

/// Explicit demo composition root. DP replaces these overrides with real sessions/repos.
Future<void> main() async {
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
  runApp(ProviderScope(overrides: [
    ...aiManualEntryOverrides(classifier: classifier),
    billRepositoryProvider.overrideWithValue(MockBillRepository()),
    demoModeProvider.overrideWithValue(true),
    billSessionProvider.overrideWithValue(const SessionState(
        mode: AppMode.authenticated,
        userId: BillFixtures.an,
        displayName: 'An')),
    billParticipantsProvider.overrideWithValue(const [
      BillParticipant(BillFixtures.an, 'An'),
      BillParticipant(BillFixtures.binh, 'Bình'),
      BillParticipant(BillFixtures.chi, 'Chi')
    ]),
    billGroupsProvider.overrideWithValue(const [
      BillGroup(BillFixtures.groupId, 'Nhà chung', [
        BillParticipant(BillFixtures.an, 'An'),
        BillParticipant(BillFixtures.binh, 'Bình'),
        BillParticipant(BillFixtures.chi, 'Chi')
      ])
    ]),
  ], child: const BillsApp()));
}
