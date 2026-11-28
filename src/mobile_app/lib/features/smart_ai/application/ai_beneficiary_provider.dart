import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bills/application/bill_providers.dart';
import '../beneficiaries/bill_repository_beneficiary_history.dart';
import '../beneficiaries/history_beneficiary_suggester.dart';

final aiBeneficiaryHistorySourceProvider = Provider<BeneficiaryHistorySource>(
  (ref) {
    final session = ref.watch(billSessionProvider);
    if ((!session.isAuthenticated && !session.isGuest) ||
        session.userId == null ||
        session.userId!.trim().isEmpty) {
      throw StateError(
          'Bill history requires an active account or guest session');
    }
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: ref.watch(billRepositoryProvider),
      scopeNamespace: session.scopeNamespace,
    );
    ref.onDispose(source.dispose);
    return source;
  },
);

List<Override> aiRepositoryBeneficiaryOverrides() => [
      beneficiarySuggesterProvider.overrideWith(
        (ref) => HistoryBeneficiarySuggester(
          ref.watch(aiBeneficiaryHistorySourceProvider),
        ),
      ),
    ];

List<Override> aiBeneficiaryOverrides(BeneficiaryHistorySource source) => [
      beneficiarySuggesterProvider.overrideWithValue(
        HistoryBeneficiarySuggester(source),
      ),
    ];
