import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../groups/application/group_providers.dart';
import '../../home/application/home_providers.dart';
import '../../guest/application/guest_ledger_providers.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../../settlement/application/settlement_providers.dart';
import 'bill_providers.dart';

void invalidateBillViews(
  WidgetRef ref, {
  required bool confirmed,
  String? billId,
}) {
  ref.invalidate(billListProvider);
  ref.invalidate(unfilteredBillListProvider);
  ref.invalidate(groupBillsProvider);
  ref.invalidate(searchStatsVaultBillsProvider);
  ref.invalidate(monthlyStatsProvider);
  ref.invalidate(itemSearchResultsProvider);
  ref.invalidate(priceHistoryProvider);
  if (billId != null && billId.isNotEmpty) {
    ref.invalidate(billDetailProvider(billId));
  }
  if (!confirmed) return;
  if (ref.read(billSessionProvider).mode == AppMode.guestOffline) {
    ref.read(guestLedgerRevisionProvider.notifier).state++;
  } else {
    ref.invalidate(debtCounterpartiesProvider);
    ref.invalidate(pairDebtProvider);
    ref.invalidate(myPersonalDebtsProvider);
    ref.invalidate(debtsSummaryProvider);
    ref.invalidate(settlementAllBillsProvider);
  }
}
