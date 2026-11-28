import 'dart:convert';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_beneficiary_provider.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/main.dart' as app;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'main loads real AI4/AI5 but keeps the existing demo and mock OCR',
      (t) async {
    await t.runAsync(app.main);
    await t.pumpAndSettle();
    final container =
        ProviderScope.containerOf(t.element(find.byType(BillsApp)));
    expect(container.read(demoModeProvider), isTrue);
    expect(container.read(billSessionProvider).userId, BillFixtures.an);
    final repo = container.read(billRepositoryProvider);
    expect(repo, isA<MockBillRepository>());
    expect(container.read(categoryClassifierProvider),
        isA<KeywordCategoryClassifier>());
    expect(
        container
            .read(categoryClassifierProvider)
            .classify('nước rửa chén')
            .categoryCode,
        'UTILITIES');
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
