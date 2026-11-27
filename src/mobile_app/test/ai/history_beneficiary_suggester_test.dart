import 'package:exma_mobile/features/smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:exma_mobile/shared/enums.dart';
import 'package:flutter_test/flutter_test.dart';

const namespace = 'user:an';

BeneficiaryHistoryItem row(
  String billId,
  List<String> ids, {
  String scopeNamespace = namespace,
  String? groupId = 'group-1',
  BillStatus status = BillStatus.confirmed,
  String itemName = 'Cà phê đen',
}) =>
    BeneficiaryHistoryItem(
      billId: billId,
      scopeNamespace: scopeNamespace,
      groupId: groupId,
      status: status,
      itemName: itemName,
      beneficiaryIds: ids,
    );

// A source returning extra rows proves isolation is checked by AI5 as well.
class _UnfilteredSource implements BeneficiaryHistorySource {
  _UnfilteredSource(this.rows);
  final List<BeneficiaryHistoryItem> rows;

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async =>
      rows;
}

Future<BeneficiarySuggestion?> suggest(
  BeneficiaryHistorySource source, {
  String? groupId = 'group-1',
  List<String> allowed = const ['an', 'binh', 'chi'],
}) =>
    HistoryBeneficiarySuggester(source).suggest(
      itemName: ' CA-PHE DEN ',
      scopeNamespace: namespace,
      groupId: groupId,
      allowedParticipantIds: allowed,
    );

void main() {
  test('no history, no matching name, or no allowed IDs yields null', () async {
    expect(await suggest(InMemoryBeneficiaryHistory([])), isNull);
    final source = InMemoryBeneficiaryHistory([
      row('1', ['an'], itemName: 'Cà phê sữa'),
      row('2', ['an'], groupId: 'group-2'),
    ]);
    expect(await suggest(source), isNull);
    expect(await suggest(source, allowed: []), isNull);
  });

  test('counts distinct bills for the most frequent matching combination',
      () async {
    final source = InMemoryBeneficiaryHistory([
      row('1', ['chi', 'an']),
      row('1', ['an', 'chi']),
      row('2', ['an', 'chi'], itemName: 'CÀ  PHÊ, ĐEN'),
      row('3', ['binh']),
    ]);
    final result = await suggest(source);
    expect(result!.beneficiaryIds, ['an', 'chi']);
    expect(result.matchCount, 2);
    expect(result.reasonText, contains('2 hóa đơn đã xác nhận'));
  });

  test(
      'guards namespace, exact group, and confirmed status at the source boundary',
      () async {
    final source = _UnfilteredSource([
      row('guest', ['an'], scopeNamespace: 'guest:local'),
      row('other', ['an'], scopeNamespace: 'user:binh'),
      row('other-group', ['an'], groupId: 'group-2'),
      row('draft', ['an'], status: BillStatus.draft),
      row('cancelled', ['an'], status: BillStatus.cancelled),
      row('trashed', ['an'], status: BillStatus.trashed),
      row('no-group', ['chi'], groupId: null),
    ]);
    expect(await suggest(source), isNull);
    expect((await suggest(source, groupId: null))!.beneficiaryIds, ['chi']);
  });

  test('rejects combined allocations with outside IDs and empty allocations',
      () async {
    final source = _UnfilteredSource([
      row('outside', ['an', 'outsider']),
      row('empty', []),
    ]);
    expect(await suggest(source), isNull);
    source.rows.add(row('valid', ['binh']));
    final result = await suggest(source);
    expect(result!.beneficiaryIds, ['binh']);
    expect(result.matchCount, 1);
  });

  test('ties use sorted IDs across input orders and inputs stay unchanged',
      () async {
    final firstIds = ['chi', 'an'];
    final first = row('1', firstIds);
    final second = row('2', ['binh']);
    final history = [second, first];
    final allowed = ['chi', 'binh', 'an'];
    for (final rows in [history, history.reversed.toList()]) {
      final result = await suggest(_UnfilteredSource(rows), allowed: allowed);
      expect(result!.beneficiaryIds, ['an', 'chi']);
      expect(result.matchCount, 1);
    }
    expect(history, [second, first]);
    expect(first.beneficiaryIds, ['chi', 'an']);
    expect(firstIds, ['chi', 'an']);
    expect(allowed, ['chi', 'binh', 'an']);
  });
}
