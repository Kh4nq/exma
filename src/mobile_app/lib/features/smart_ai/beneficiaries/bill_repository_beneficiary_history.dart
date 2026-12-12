import '../../bills/domain/bill_repository.dart';
import 'history_beneficiary_suggester.dart';

/// A read-only projection of the repository bound to one session namespace.
/// No history is cached; each explicit suggestion request reads current bills.
class BillRepositoryBeneficiaryHistorySource
    implements BeneficiaryHistorySource {
  BillRepositoryBeneficiaryHistorySource({
    required this.repository,
    required this.scopeNamespace,
  });

  final BillRepository repository;
  final String scopeNamespace;
  bool _active = true;
  static const _pageSize = 100;

  /// Reject in-flight reads as well as future calls after a provider change.
  void dispose() => _active = false;

  void _checkActive() {
    if (!_active) throw StateError('The history session has changed');
  }

  void _requireFresh<T>(DataEnvelope<T> envelope) {
    _checkActive();
    if (envelope.isFromStaleCache) {
      throw StateError('Current repository history is unavailable');
    }
  }

  static bool _matches(BillDetail bill, String? groupId) =>
      bill.status == BillStatus.confirmed && bill.groupId == groupId;

  static bool _hasItemAllocations(BillDetail bill) =>
      bill.items.isNotEmpty &&
      bill.items.every((item) {
        final ids = item.allocations.map((a) => a.beneficiaryId).toList();
        return item.name.trim().isNotEmpty &&
            ids.isNotEmpty &&
            ids.every((id) => id.trim().isNotEmpty) &&
            ids.toSet().length == ids.length &&
            item.allocations.fold<BigInt>(
                  BigInt.zero,
                  (sum, allocation) =>
                      sum + BigInt.from(allocation.shareAmountVnd),
                ) ==
                BigInt.from(item.lineTotalVnd);
      });

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async {
    _checkActive();
    if (scopeNamespace != this.scopeNamespace) return const [];

    final rows = <BeneficiaryHistoryItem>[];
    final seenBills = <String>{};
    var offset = 0;
    var pagesFetched = 0;
    var detailLookups = 0;
    while (seenBills.length < 500 && pagesFetched < 200) {
      _checkActive();
      final page = await repository.listBills(
        BillFilter(groupId: groupId, limit: _pageSize, offset: offset),
      );
      pagesFetched++;
      _requireFresh(page);
      if (page.data.isEmpty) break;

      for (final summary in page.data) {
        if (summary.id.trim().isEmpty || !seenBills.add(summary.id)) {
          throw StateError('History pagination did not return unique bill IDs');
        }
        if (!_matches(summary, groupId)) continue;

        var bill = summary;
        if (!_hasItemAllocations(bill)) {
          if (detailLookups >= 30) continue;
          detailLookups++;
          final detail = await repository.getBillDetail(summary.id);
          _requireFresh(detail);
          bill = detail.data;
          if (bill.id != summary.id) {
            throw StateError(
                'History detail does not match the requested bill');
          }
          if (!_matches(bill, groupId)) continue;
          if (!_hasItemAllocations(bill)) {
            throw StateError('Item allocations are missing from bill history');
          }
        }

        for (final item in bill.items) {
          rows.add(BeneficiaryHistoryItem(
            billId: bill.id,
            scopeNamespace: scopeNamespace,
            groupId: bill.groupId,
            status: bill.status,
            itemName: item.name,
            beneficiaryIds: item.allocations.map((a) => a.beneficiaryId),
          ));
        }
      }

      // The interface has offsets but no total/hasMore. A short page alone
      // does not prove exhaustion (a repository may cap the requested limit).
      offset += page.data.length;
    }
    _checkActive();
    return List.unmodifiable(rows);
  }
}
