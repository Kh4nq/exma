import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_classifier_provider.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_receipt_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final classifier = await loadAiCategoryClassifier();
  runApp(
    ProviderScope(
      overrides: [
        ...aiReceiptOverrides(classifier: classifier),
        billRouterProvider.overrideWith((ref) {
          final router = createBillRouter(initialLocation: '/bills/new');
          ref.onDispose(router.dispose);
          return router;
        }),
        billSessionProvider.overrideWithValue(const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.an,
          displayName: 'An',
        )),
        billRepositoryProvider.overrideWithValue(MockBillRepository()),
      ],
      child: const BillsApp(),
    ),
  );
}
