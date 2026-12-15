import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage_providers.dart';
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
      localDb: kIsWeb ? null : ref.watch(exmaLocalDbProvider),
      cacheStore: kIsWeb ? null : ref.watch(accountReadCacheProvider),
      userId: session.userId,
    );
    ref.onDispose(source.dispose);
    return source;
  },
);

List<Override> aiRepositoryBeneficiaryOverrides() => [
      beneficiarySuggesterProvider.overrideWith(
        (ref) => HistoryBeneficiarySuggester(
          ref.watch(aiBeneficiaryHistorySourceProvider),
          categoryClassifier: ref.watch(categoryClassifierProvider),
        ),
      ),
    ];

List<Override> aiBeneficiaryOverrides(BeneficiaryHistorySource source) => [
      beneficiarySuggesterProvider.overrideWith(
        (ref) => HistoryBeneficiarySuggester(
          source,
          categoryClassifier: ref.watch(categoryClassifierProvider),
        ),
      ),
    ];
