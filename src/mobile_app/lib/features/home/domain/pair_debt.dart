import '../../settlement/domain/settlement_models.dart';

class PairBill {
  final String id, title, date;
  final int remaining, reserved;
  PairBill.fromJson(Map<String, dynamic> json)
      : id = json['bill_id'] as String,
        title = json['title'] as String,
        date = json['purchase_date'] as String,
        remaining = json['net_remaining_vnd'] as int,
        reserved = json['reserved_vnd'] as int;
}

class PairDebt {
  final String userId, name;
  final int net, available, total, offset;
  final bool hasMore;
  final List<TransferItemDto> transfers;
  final List<PairBill> bills;

  PairDebt.fromJson(Map<String, dynamic> json)
      : userId = json['user_id'] as String,
        name = json['display_name'] as String,
        net = json['net_balance_vnd'] as int,
        available = json['available_net_vnd'] as int,
        total = json['total'] as int,
        offset = json['offset'] as int,
        hasMore = json['has_more'] as bool,
        transfers = (json['active_transfers'] as List)
            .cast<Map<String, dynamic>>()
            .map(TransferItemDto.fromJson)
            .toList(),
        bills = (json['items'] as List)
            .cast<Map<String, dynamic>>()
            .map(PairBill.fromJson)
            .toList();
}
