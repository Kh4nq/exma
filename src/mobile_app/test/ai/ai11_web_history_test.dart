import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_beneficiary_provider.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/bills/remote_bill_repository_test.dart' show FakeApiClient;
import 'bill_repository_beneficiary_history_test.dart';

const _anSession = SessionState(
  mode: AppMode.authenticated,
  userId: BillFixtures.an,
  displayName: 'An',
);

void main() {
  test('authenticated Web batch uses only session-local repository writes',
      () async {
    final api = FakeApiClient(ApiResponse(
      data: {
        'items': [historyBill('web').toJson()]
      },
      requestId: 'web-history',
      serverTime: DateTime.now().toUtc(),
    ));
    final session = StateProvider<SessionState>((ref) => _anSession);
    final container = ProviderContainer(overrides: [
      ...aiRepositoryBeneficiaryOverrides(web: true),
      billSessionProvider.overrideWith((ref) => ref.watch(session)),
      apiClientProvider.overrideWithValue(api),
      exmaLocalDbProvider
          .overrideWith((ref) => throw StateError('No Web SQLite')),
    ]);
    addTearDown(container.dispose);
    Future<Map<int, BeneficiarySuggestion>> batch() =>
        container.read(beneficiarySuggesterProvider).suggestBatch(
              itemNames: const [' ', 'Ca phe den', 'Cà phê đen'],
              scopeNamespace: historyNamespace,
              allowedParticipantIds: const [BillFixtures.binh],
            );
    expect(await batch(), isEmpty);
    expect(api.calls, isEmpty);
    final repo = container.read(billRepositoryProvider);
    await repo.listBills(const BillFilter(limit: 100));
    expect(api.calls, hasLength(1));
    api.calls.clear();
    final results = await batch();
    expect(results.keys, [1, 2]);
    expect(results[1]!.beneficiaryIds, [BillFixtures.binh]);
    expect(api.calls, isEmpty);
    container.read(session.notifier).state =
        _anSession.copyWith(isNetworkOffline: true);
    await container.pump();
    expect((await batch()).keys, [1, 2]);
    expect(api.calls, isEmpty);
    api.error =
        const ApiError(statusCode: 403, code: 'DENIED', message: 'denied');
    await expectLater(repo.getBillDetail('web'), throwsA(isA<ApiError>()));
    api.calls.clear();
    expect(await batch(), isEmpty);
    api.error = null;
    await container
        .read(billRepositoryProvider)
        .listBills(const BillFilter(limit: 100));
    api.calls.clear();
    expect((await batch()).keys, [1, 2]);
    final old = container.read(aiBeneficiaryHistorySourceProvider);
    container.read(session.notifier).state =
        const SessionState(mode: AppMode.unauthenticated);
    await container.pump();
    container.read(session.notifier).state = _anSession;
    await container.pump();
    await expectLater(loadHistory(old), throwsStateError);
    expect(await batch(), isEmpty);
    expect(api.calls, isEmpty);
  });
}
