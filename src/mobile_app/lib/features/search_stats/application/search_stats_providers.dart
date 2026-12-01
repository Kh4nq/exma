import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../bills/domain/bill_repository.dart';
import '../../guest/data/guest_bill_repository.dart';
import '../../guest/data/guest_search_stats_repository.dart';
import '../data/mock_search_stats_repository.dart';
import '../data/remote_search_stats_repository.dart';
import '../domain/search_stats_repository.dart';

final remoteSearchStatsRepositoryProvider =
    Provider<RemoteSearchStatsRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  return RemoteSearchStatsRepository(
    ref.watch(apiClientProvider),
    cacheStore: ref.watch(accountReadCacheProvider),
    userId: session.userId,
  );
});

final guestSearchStatsRepositoryProvider =
    Provider<GuestSearchStatsRepository>((ref) {
  return GuestSearchStatsRepository(ref.watch(exmaLocalDbProvider));
});

SearchRepository _selectSearchStatsImpl(Ref ref) {
  final demo = ref.watch(demoModeProvider);
  final session = ref.watch(billSessionProvider);
  if (!demo && session.mode == AppMode.guestOffline) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (billRepo is! GuestBillRepository) {
      return MockSearchStatsRepository(
        billRepo,
        ownerId: session.userId ?? 'guest_0001',
      );
    }
    return ref.watch(guestSearchStatsRepositoryProvider);
  }
  if (!demo && session.mode == AppMode.authenticated) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (billRepo is RemoteBillRepository) {
      return ref.watch(remoteSearchStatsRepositoryProvider);
    }
    return MockSearchStatsRepository(
      billRepo,
      ownerId: session.userId ?? '01930000-0000-7000-8000-000000000001',
    );
  }
  if (demo) {
    return MockSearchStatsRepository(
      ref.watch(billRepositoryProvider),
      ownerId: session.userId ?? '01930000-0000-7000-8000-000000000001',
    );
  }
  return RemoteSearchStatsRepository(ref.watch(apiClientProvider));
}

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => _selectSearchStatsImpl(ref),
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => _selectSearchStatsImpl(ref) as StatsRepository,
);

String defaultStatsYearMonth([DateTime? now]) {
  final dt = now ?? DateTime.now();
  return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
}

/// Unfiltered vault bills list used to derive default stats month and empty-vault
/// state without breaking when [billFilterProvider] filters `/bills`.
final searchStatsVaultBillsProvider =
    FutureProvider<DataEnvelope<List<BillSummaryDto>>>((ref) async {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (!demo && session.mode == AppMode.unauthenticated) {
    return DataEnvelope(
      data: const <BillSummaryDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
  try {
    return await ref
        .watch(billRepositoryProvider)
        .listBills(const BillFilterQuery(view: 'VAULT', limit: 100));
  } catch (_) {
    return DataEnvelope(
      data: const <BillSummaryDto>[],
      fetchedAt: DateTime.now().toUtc(),
    );
  }
});

final selectedStatsMonthProvider = StateProvider<String>((ref) {
  // Default to the latest confirmed bill month from unfiltered vault bills if loaded,
  // else current month (or 2026-11 in demo).
  final demo = ref.watch(demoModeProvider);
  if (demo) return '2026-11';
  final bills = ref.watch(searchStatsVaultBillsProvider).valueOrNull?.data ??
      ref.watch(unfilteredBillListProvider).valueOrNull?.data;
  if (bills != null && bills.isNotEmpty) {
    final confirmed = bills
        .where((b) => b.status == BillStatus.confirmed)
        .map((b) => b.purchaseDate)
        .toList()
      ..sort();
    if (confirmed.isNotEmpty && confirmed.last.length >= 7) {
      return confirmed.last.substring(0, 7);
    }
  }
  return defaultStatsYearMonth();
});

final itemSearchQueryProvider = StateProvider.autoDispose<ItemSearchQuery>(
  (ref) => const ItemSearchQuery(),
);

final itemSearchResultsProvider =
    FutureProvider.autoDispose<DataEnvelope<List<ItemSearchHitDto>>>((ref) async {
  final query = ref.watch(itemSearchQueryProvider);
  return ref.watch(searchRepositoryProvider).searchItems(query);
});

final priceHistoryProvider = FutureProvider.autoDispose
    .family<DataEnvelope<PriceHistoryDto>, ({String normalizedName, String? unit})>(
        (ref, arg) async {
  return ref.watch(searchRepositoryProvider).getPriceHistory(
        normalizedName: arg.normalizedName,
        unit: arg.unit,
      );
});

final monthlyStatsProvider = FutureProvider.autoDispose
    .family<DataEnvelope<MonthlyStatsDto>, String>((ref, yearMonth) async {
  return ref.watch(statsRepositoryProvider).getMonthlyStats(yearMonth);
});
