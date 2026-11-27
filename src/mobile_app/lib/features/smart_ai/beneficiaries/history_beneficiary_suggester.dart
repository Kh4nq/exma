import 'dart:convert';

import '../../../shared/enums.dart';
import '../domain/suggestions.dart';
import '../text/normalize_vietnamese.dart';

/// The original allocation of one item from a locally visible bill.
class BeneficiaryHistoryItem {
  BeneficiaryHistoryItem({
    required this.billId,
    required this.scopeNamespace,
    required this.groupId,
    required this.status,
    required this.itemName,
    required Iterable<String> beneficiaryIds,
  }) : beneficiaryIds = List.unmodifiable(beneficiaryIds);

  final String billId;
  final String scopeNamespace;
  final String? groupId;
  final BillStatus status;
  final String itemName;
  final List<String> beneficiaryIds;
}

abstract class BeneficiaryHistorySource {
  /// Return rows visible in this local session and exact group (null means
  /// bills without a group). Apply repository access rules before projecting.
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  });
}

class InMemoryBeneficiaryHistory implements BeneficiaryHistorySource {
  InMemoryBeneficiaryHistory(Iterable<BeneficiaryHistoryItem> items)
      : _items = List.unmodifiable(items);

  final List<BeneficiaryHistoryItem> _items;

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async =>
      _items
          .where((item) =>
              item.scopeNamespace == scopeNamespace && item.groupId == groupId)
          .toList(growable: false);
}

class HistoryBeneficiarySuggester implements BeneficiarySuggester {
  const HistoryBeneficiarySuggester(this.source);

  final BeneficiaryHistorySource source;

  @override
  Future<BeneficiarySuggestion?> suggest({
    required String itemName,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
  }) async {
    final name = normalizeVietnameseText(itemName);
    final allowed = allowedParticipantIds.where((id) => id.isNotEmpty).toSet();
    if (name.isEmpty || scopeNamespace.trim().isEmpty || allowed.isEmpty) {
      return null;
    }

    final rows = await source.load(
      scopeNamespace: scopeNamespace,
      groupId: groupId,
    );
    final candidates = <String, ({List<String> ids, Set<String> bills})>{};
    for (final row in rows) {
      if (row.scopeNamespace != scopeNamespace ||
          row.groupId != groupId ||
          row.status != BillStatus.confirmed ||
          row.billId.trim().isEmpty ||
          normalizeVietnameseText(row.itemName) != name ||
          row.beneficiaryIds.isEmpty ||
          !row.beneficiaryIds.every(allowed.contains)) {
        continue;
      }

      // A partial allocation has no evidence as an independent combination.
      final ids = row.beneficiaryIds.toSet().toList()..sort();
      final candidate = candidates.putIfAbsent(
        jsonEncode(ids),
        () => (ids: ids, bills: <String>{}),
      );
      candidate.bills.add(row.billId);
    }
    if (candidates.isEmpty) return null;

    final ranked = candidates.values.toList()
      ..sort((a, b) {
        final count = b.bills.length.compareTo(a.bills.length);
        return count != 0 ? count : _compareIds(a.ids, b.ids);
      });
    final best = ranked.first;
    final count = best.bills.length;
    return BeneficiarySuggestion(
      beneficiaryIds: List.unmodifiable(best.ids),
      matchCount: count,
      reasonText:
          'Cùng món và tổ hợp người hưởng trong $count hóa đơn đã xác nhận.',
    );
  }

  static int _compareIds(List<String> a, List<String> b) {
    for (var index = 0; index < a.length && index < b.length; index++) {
      final order = a[index].compareTo(b[index]);
      if (order != 0) return order;
    }
    return a.length.compareTo(b.length);
  }
}
