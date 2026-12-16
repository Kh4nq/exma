/// Pairwise net debt summary item returned by `GET /api/v1/debts/counterparties`
/// (`BE13` / `DP13`).
///
/// Sign convention for [netBalanceVnd]:
/// - `> 0`: the counterparty owes you
/// - `< 0`: you owe the counterparty
/// - `0`: settled / balanced
class CounterpartyDebtDto {
  final String userId;
  final String displayName;
  final int netBalanceVnd;
  final int sharedBillCount;
  final int openBillCount;
  final String? activeTransferId;

  const CounterpartyDebtDto({
    required this.userId,
    required this.displayName,
    required this.netBalanceVnd,
    this.sharedBillCount = 0,
    this.openBillCount = 0,
    this.activeTransferId,
  });

  factory CounterpartyDebtDto.fromJson(Map<String, dynamic> json) {
    final userId = (json['user_id'] as String?) ?? '';
    final rawName = (json['display_name'] as String?)?.trim();
    return CounterpartyDebtDto(
      userId: userId,
      displayName: (rawName != null && rawName.isNotEmpty) ? rawName : userId,
      netBalanceVnd: (json['net_balance_vnd'] as num?)?.toInt() ?? 0,
      sharedBillCount: (json['shared_bill_count'] as num?)?.toInt() ?? 0,
      openBillCount: (json['open_bill_count'] as num?)?.toInt() ?? 0,
      activeTransferId: json['active_transfer_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'display_name': displayName,
        'net_balance_vnd': netBalanceVnd,
        'shared_bill_count': sharedBillCount,
        'open_bill_count': openBillCount,
        if (activeTransferId != null) 'active_transfer_id': activeTransferId,
      };
}
