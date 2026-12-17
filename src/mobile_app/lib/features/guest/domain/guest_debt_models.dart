import '../../home/domain/counterparty_debt.dart';

/// Single bill obligation row between the Guest user and a local counterparty
/// derived from a `DIRECT` `CONFIRMED` guest bill (`DP14`).
class GuestDebtBillEntry {
  final String billId;
  final String billTitle;
  final String purchaseDate;
  final String counterpartyId;
  final String counterpartyName;

  /// Signed obligation before local settlement:
  /// `> 0` counterparty owes guest, `< 0` guest owes counterparty.
  final int grossSignedVnd;

  /// Non-negative settled magnitude stored locally (`0 <= settledAmountVnd <= |grossSignedVnd|`).
  final int settledAmountVnd;

  /// Signed remaining open obligation after local settlement.
  final int remainingSignedVnd;
  final String? settledAt;

  const GuestDebtBillEntry({
    required this.billId,
    required this.billTitle,
    required this.purchaseDate,
    required this.counterpartyId,
    required this.counterpartyName,
    required this.grossSignedVnd,
    required this.settledAmountVnd,
    required this.remainingSignedVnd,
    this.settledAt,
  });

  bool get isSettled => remainingSignedVnd == 0;
}

/// Aggregated offline debt summary and per-counterparty ledger for Guest mode (`DP14`).
class GuestDebtsOverview {
  final int myToReceiveVnd;
  final int myToPayVnd;
  final List<CounterpartyDebtDto> counterparties;
  final List<GuestDebtBillEntry> entries;

  const GuestDebtsOverview({
    this.myToReceiveVnd = 0,
    this.myToPayVnd = 0,
    this.counterparties = const [],
    this.entries = const [],
  });

  int get netBalanceVnd => myToReceiveVnd - myToPayVnd;
}

/// Local offline debt ledger contract for `AppMode.guestOffline` (`DP14`).
abstract class GuestSettlementRepository {
  Future<GuestDebtsOverview> getOverview();

  Future<List<GuestDebtBillEntry>> getPairEntries(String counterpartyId);

  Future<void> markBillSettled({
    required String billId,
    required String counterpartyId,
    String? note,
  });

  Future<void> markCounterpartySettled({
    required String counterpartyId,
    String? note,
  });

  Future<void> unmarkBillSettled({
    required String billId,
    required String counterpartyId,
  });
}
