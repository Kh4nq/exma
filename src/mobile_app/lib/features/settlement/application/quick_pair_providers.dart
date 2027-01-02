import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/network_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../home/application/home_providers.dart';
import '../data/quick_pair_repository.dart';
import 'settlement_providers.dart';

final quickPairRepositoryProvider = Provider((ref) {
  ref.watch(billSessionProvider.select((s) => s.scopeNamespace));
  return QuickPairRepository(ref.watch(apiClientProvider));
});

bool canSendFor(WidgetRef ref, String owner) {
  final session = ref.read(billSessionProvider);
  return session.isAuthenticated &&
      !session.isOffline &&
      !session.sessionExpired &&
      session.userId == owner &&
      !ref.read(demoModeProvider);
}

void refreshSettlementViews(WidgetRef ref) {
  ref.invalidate(debtCounterpartiesProvider);
  ref.invalidate(pairDebtProvider);
  ref.invalidate(myPersonalDebtsProvider);
  ref.invalidate(debtsSummaryProvider);
  ref.invalidate(billDetailProvider);
  ref.invalidate(billListProvider);
  ref.invalidate(unfilteredBillListProvider);
  ref.invalidate(settlementAllBillsProvider);
  ref.invalidate(transferDetailProvider);
  ref.invalidate(settlementBatchProvider);
}
