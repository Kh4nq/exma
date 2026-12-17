import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/data/mock_bill_repository.dart';
import '../data/guest_bill_repository.dart';
import '../data/guest_settlement_repository.dart';
import '../domain/guest_debt_models.dart';

/// Incremented whenever the guest settles/un-settles a local obligation so
/// `GuestHomeScreen` and guest debt screens refresh immediately.
final guestLedgerRevisionProvider = StateProvider<int>((ref) => 0);

final guestSettlementRepositoryProvider =
    Provider<GuestSettlementRepository>((ref) {
  final session = ref.watch(billSessionProvider);
  final demo = ref.watch(demoModeProvider);
  if (session.isGuest && !demo) {
    final billRepo = ref.watch(billRepositoryProvider);
    if (kIsWeb || billRepo is MockBillRepository) {
      final mockRepo = billRepo is MockBillRepository
          ? billRepo
          : ref.watch(webGuestBillRepositoryProvider);
      return MemoryGuestSettlementRepository(mockRepo);
    }
    return SqliteGuestSettlementRepository(
      ref.watch(exmaLocalDbProvider),
      billRepository: billRepo is GuestBillRepository
          ? billRepo
          : ref.watch(guestBillRepositoryProvider),
    );
  }
  return MemoryGuestSettlementRepository(
    ref.watch(webGuestBillRepositoryProvider),
  );
});

/// Aggregated offline Guest debts ledger (`Cần nhận`, `Cần trả`, counterparties,
/// and per-bill entries) from `DIRECT` `CONFIRMED` guest bills (`DP14`).
final guestDebtsOverviewProvider =
    FutureProvider.autoDispose<GuestDebtsOverview>((ref) async {
  ref.watch(guestLedgerRevisionProvider);
  final session = ref.watch(billSessionProvider);
  if (!session.isGuest) {
    return const GuestDebtsOverview();
  }
  ref.watch(unfilteredBillListProvider);
  return ref.watch(guestSettlementRepositoryProvider).getOverview();
});

final guestPairDebtEntriesProvider = FutureProvider.autoDispose
    .family<List<GuestDebtBillEntry>, String>((ref, counterpartyId) async {
  final overview = await ref.watch(guestDebtsOverviewProvider.future);
  return overview.entries
      .where((e) => e.counterpartyId == counterpartyId)
      .toList();
});
