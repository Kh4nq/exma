import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../beneficiaries/bill_repository_beneficiary_history.dart';
import '../beneficiaries/history_beneficiary_suggester.dart';

final _webHistoryProvider = Provider<WebBillHistoryCache?>((ref) => null);

final aiBeneficiaryHistorySourceProvider = Provider<BeneficiaryHistorySource>(
  (ref) {
    final session = ref.watch(billSessionProvider);
    if ((!session.isAuthenticated && !session.isGuest) ||
        session.userId == null ||
        session.userId!.trim().isEmpty) {
      throw StateError(
          'Bill history requires an active account or guest session');
    }
    final webCache = ref.watch(_webHistoryProvider);
    final source = BillRepositoryBeneficiaryHistorySource(
      repository: ref.watch(billRepositoryProvider),
      scopeNamespace: session.scopeNamespace,
      localDb:
          kIsWeb || webCache != null ? null : ref.watch(exmaLocalDbProvider),
      cacheStore:
          webCache ?? (kIsWeb ? null : ref.watch(accountReadCacheProvider)),
      userId: session.userId,
    );
    ref.onDispose(source.dispose);
    return source;
  },
);

List<Override> aiRepositoryBeneficiaryOverrides({bool web = kIsWeb}) => [
      if (web) ...[
        _webHistoryProvider.overrideWith((ref) {
          final userId = ref.watch(billSessionProvider.select(
            (session) => session.isAuthenticated ? session.userId : null,
          ));
          if (userId == null) return null;
          final cache = WebBillHistoryCache(userId);
          ref.onDispose(cache.dispose);
          return cache;
        }),
        remoteBillRepositoryProvider.overrideWith((ref) => RemoteBillRepository(
              ref.watch(apiClientProvider),
              cacheStore: ref.watch(_webHistoryProvider),
              userId: ref.watch(billSessionProvider).userId,
            )),
      ],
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
