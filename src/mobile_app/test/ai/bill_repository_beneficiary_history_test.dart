import 'dart:async';

import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:flutter_test/flutter_test.dart';

const historyNamespace = 'user:${BillFixtures.an}';

BillDetail historyBill(
  String id, {
  BillStatus status = BillStatus.confirmed,
  String? groupId,
  Map<String, List<String>> allocations = const {
    'Cà phê đen': [BillFixtures.binh],
  },
}) =>
    BillDetail.fromJson({
      ...BillFixtures.h01.toJson(),
      'id': id,
      'scope': groupId == null ? 'DIRECT' : 'GROUP',
      'group_id': groupId,
      'status': status.jsonValue,
      'items': [
        for (final entry in allocations.entries)
          {
            'id': '$id-${entry.key}',
            'name': entry.key,
            'unit': 'ly',
            'quantity': '1',
            'unit_price_vnd': 100 * entry.value.length,
            'line_total_vnd': 100 * entry.value.length,
            'category_code': 'FOOD_DRINK',
            'allocations': [
              for (final beneficiary in entry.value)
                {
                  'beneficiary_id': beneficiary,
                  'display_name': beneficiary,
                  'share_amount_vnd': 100,
                },
            ],
          },
      ],
    });

class HistoryTestRepository extends MockBillRepository {
  HistoryTestRepository(this.bills, {this.pageCap = 100}) : super(fixtures: []);

  final List<BillDetail> bills;
  final int pageCap;
  final queries = <BillFilter>[];
  final detailReads = <String>[];
  final details = <String, BillDetail>{};
  bool staleList = false, staleDetail = false, repeatPage = false;
  Object? listError, detailError;
  int? errorOffset;
  Completer<void>? listGate;

  @override
  Future<DataEnvelope<List<BillDetail>>> listBills(BillFilter query) async {
    queries.add(query);
    if (listGate != null) await listGate!.future;
    if (listError != null &&
        (errorOffset == null || query.offset >= errorOffset!)) {
      throw listError!;
    }
    return DataEnvelope(
      data: bills
          .skip(repeatPage ? 0 : query.offset)
          .take(query.limit < pageCap ? query.limit : pageCap)
          .toList(),
      isFromStaleCache: staleList,
    );
  }

  @override
  Future<DataEnvelope<BillDetail>> getBillDetail(String id) async {
    detailReads.add(id);
    if (detailError != null) throw detailError!;
    return DataEnvelope(
      data: details[id] ?? bills.firstWhere((bill) => bill.id == id),
      isFromStaleCache: staleDetail,
    );
  }
}

BillRepositoryBeneficiaryHistorySource historySource(BillRepository repo) =>
    BillRepositoryBeneficiaryHistorySource(
      repository: repo,
      scopeNamespace: historyNamespace,
    );

Future<List<BeneficiaryHistoryItem>> loadHistory(
  BeneficiaryHistorySource source, {
  String? groupId,
}) =>
    source.load(scopeNamespace: historyNamespace, groupId: groupId);

Future<BeneficiarySuggestion?> suggestHistory(
  BeneficiaryHistorySource source, {
  String name = 'CA PHE DEN',
  List<String> allowed = const [BillFixtures.an, BillFixtures.binh],
}) =>
    HistoryBeneficiarySuggester(source).suggest(
      itemName: name,
      scopeNamespace: historyNamespace,
      allowedParticipantIds: allowed,
    );

void main() {
  test(
      'empty history, wrong name and no allowed participants give no suggestion',
      () async {
    expect(
        await suggestHistory(historySource(HistoryTestRepository([]))), isNull);
    final repo = HistoryTestRepository([historyBill('one')]);
    final source = historySource(repo);
    expect(await suggestHistory(source, name: 'Phở'), isNull);
    final reads = repo.queries.length;
    expect(await suggestHistory(source, allowed: []), isNull);
    expect(repo.queries.length, reads);
    expect(await suggestHistory(source, allowed: [BillFixtures.an]), isNull);
  });

  test('namespace mismatch never reads the repository', () async {
    final repo = HistoryTestRepository([historyBill('one')]);
    final source = historySource(repo);
    for (final namespace in ['guest:local', 'user:other']) {
      expect(
          await source.load(scopeNamespace: namespace, groupId: null), isEmpty);
    }
    expect(repo.queries, isEmpty);
  });

  test('only CONFIRMED bills in the exact group contribute', () async {
    final repo = HistoryTestRepository([
      for (final status in BillStatus.values)
        historyBill(status.name, status: status, groupId: 'group-1'),
      historyBill('other-group', groupId: 'group-2'),
      historyBill('no-group'),
    ]);
    final source = historySource(repo);
    expect((await loadHistory(source, groupId: 'group-1')).map((r) => r.billId),
        ['confirmed']);
    expect(repo.queries.first.groupId, 'group-1');
    expect((await loadHistory(source)).map((r) => r.billId), ['no-group']);
    expect(repo.detailReads, isEmpty);
  });

  test('each item uses its own allocations, never all bill participants',
      () async {
    final bill = historyBill('one', allocations: {
      'Cà phê đen': [BillFixtures.binh],
      'Phở': [BillFixtures.chi],
    });
    expect(bill.participantSummaries.length, 3);
    final rows =
        await loadHistory(historySource(HistoryTestRepository([bill])));
    expect(rows.map((r) => r.beneficiaryIds), [
      [BillFixtures.binh],
      [BillFixtures.chi],
    ]);
    expect(rows.map((r) => r.billId).toSet(), {'one'});
  });

  test('reads beyond 100 bills and does not stop on a short capped page',
      () async {
    for (final cap in [100, 2]) {
      final count = cap == 100 ? 205 : 5;
      final repo = HistoryTestRepository(
        [for (var n = 0; n < count; n++) historyBill('bill-$n')],
        pageCap: cap,
      );
      expect((await loadHistory(historySource(repo))).length, count);
      expect(repo.queries.map((q) => q.offset),
          cap == 100 ? [0, 100, 200, 205] : [0, 2, 4, 5]);
    }
  });

  test('detects a repository that ignores the pagination offset', () async {
    final repo = HistoryTestRepository([historyBill('one')])..repeatPage = true;
    await expectLater(loadHistory(historySource(repo)), throwsStateError);
    expect(repo.queries.length, 2);
  });

  test('hydrates missing item data through getBillDetail', () async {
    final full = historyBill('one');
    final sparse = BillDetail.fromJson({...full.toJson(), 'items': []});
    final repo = HistoryTestRepository([sparse])..details['one'] = full;
    final rows = await loadHistory(historySource(repo));
    expect(rows.single.beneficiaryIds, [BillFixtures.binh]);
    expect(repo.detailReads, ['one']);
  });

  test('partial allocations need detail, not a guessed beneficiary set',
      () async {
    final full = historyBill('one', allocations: {
      'Cà phê đen': [BillFixtures.an, BillFixtures.binh],
    });
    final json = full.toJson();
    (json['items'] as List).single['allocations'] = [
      full.items.single.allocations.first.toJson(),
    ];
    final repo = HistoryTestRepository([BillDetail.fromJson(json)])
      ..details['one'] = full;
    expect((await loadHistory(historySource(repo))).single.beneficiaryIds,
        [BillFixtures.an, BillFixtures.binh]);
    expect(repo.detailReads, ['one']);
  });

  test('rechecks detail status/group and rejects still incomplete data',
      () async {
    final sparse = historyBill('one', allocations: {});
    for (final detail in [
      historyBill('one', status: BillStatus.cancelled),
      historyBill('one', groupId: 'other-group'),
    ]) {
      final repo = HistoryTestRepository([sparse])..details['one'] = detail;
      expect(await loadHistory(historySource(repo)), isEmpty);
    }
    await expectLater(
      loadHistory(historySource(HistoryTestRepository([sparse]))),
      throwsStateError,
    );
  });

  test('list/detail errors never return a partial successful history',
      () async {
    final error = StateError('repository unavailable');
    final repo = HistoryTestRepository([
      historyBill('one'),
      historyBill('two'),
      historyBill('three'),
    ], pageCap: 2)
      ..listError = error
      ..errorOffset = 2;
    await expectLater(
        suggestHistory(historySource(repo)), throwsA(same(error)));
    final sparse =
        HistoryTestRepository([historyBill('sparse', allocations: {})])
          ..detailError = error;
    await expectLater(
        suggestHistory(historySource(sparse)), throwsA(same(error)));
  });

  test('stale list or detail cannot become a suggestion', () async {
    final staleList = HistoryTestRepository([historyBill('one')])
      ..staleList = true;
    await expectLater(
        suggestHistory(historySource(staleList)), throwsStateError);
    final staleDetail = HistoryTestRepository([
      historyBill('one', allocations: {}),
    ])
      ..details['one'] = historyBill('one')
      ..staleDetail = true;
    await expectLater(
        suggestHistory(historySource(staleDetail)), throwsStateError);
  });

  test('a new explicit request reads changed history without a cache',
      () async {
    final repo = HistoryTestRepository([historyBill('one')]);
    final source = historySource(repo);
    expect((await loadHistory(source)).length, 1);
    repo.bills.clear();
    expect(await loadHistory(source), isEmpty);
  });

  test('disposing a source rejects an outstanding read and later requests',
      () async {
    final gate = Completer<void>();
    final repo = HistoryTestRepository([historyBill('one')])..listGate = gate;
    final source = historySource(repo);
    final pending = expectLater(loadHistory(source), throwsStateError);
    source.dispose();
    gate.complete();
    await pending;
    await expectLater(loadHistory(source), throwsStateError);
    expect(repo.queries.length, 1);
  });
}
