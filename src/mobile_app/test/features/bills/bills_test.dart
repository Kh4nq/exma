import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/core/domain/bill_splitter.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';

BillItemInput item({
  String quantity = '1',
  int price = 50000,
  List<String> ids = const [],
}) =>
    BillItemInput(
      name: 'Món',
      unit: 'phần',
      unitPriceVnd: price,
      quantity: ExactQuantity.parse(quantity),
      beneficiaryIds: ids,
    );
CreateBillInput input({
  String scope = 'PERSONAL',
  String? groupId,
  List<BillItemInput>? items,
}) =>
    CreateBillInput(
      title: 'Test',
      purchaseDate: '2026-11-07',
      scope: scope,
      groupId: groupId,
      items: items ?? [item()],
    );
void main() {
  test('BR-02: Bình advances, An receives remainder, sum preserved', () {
    const payer = BillFixtures.binh;
    final shares = splitAmountVnd(
      lineTotalVnd: 100000,
      beneficiaryIds: [payer, BillFixtures.chi, BillFixtures.an],
    );
    expect(shares, {
      BillFixtures.an: 33334,
      BillFixtures.binh: 33333,
      BillFixtures.chi: 33333,
    });
    expect(shares.values.reduce((a, b) => a + b), 100000);
  });
  test('split validates IDs, normalizes ASCII and permits zero', () {
    expect(splitAmountVnd(lineTotalVnd: 1, beneficiaryIds: ['B', 'a']), {
      'a': 1,
      'b': 0,
    });
    expect(
      () => splitAmountVnd(lineTotalVnd: 1, beneficiaryIds: ['a', 'A']),
      throwsArgumentError,
    );
    expect(
      () => splitAmountVnd(lineTotalVnd: -1, beneficiaryIds: ['a']),
      throwsArgumentError,
    );
    expect(
      () => splitAmountVnd(lineTotalVnd: 0, beneficiaryIds: []),
      throwsArgumentError,
    );
    expect(
      () => splitAmountVnd(lineTotalVnd: 0, beneficiaryIds: ['Bình']),
      throwsArgumentError,
    );
  });
  test(
    'exact decimal accepts all integer products, rejects fractional VND',
    () {
      expect(item(quantity: '0.5').lineTotalVnd, 25000);
      // 0.33 * 10000 is exactly 3300, as required by GT-07.
      expect(item(quantity: '0.33', price: 10000).lineTotalVnd, 3300);
      expect(item(quantity: '0.3333', price: 10000).lineTotalVnd, 3333);
      expect(
        () => item(quantity: '0.3333', price: 10001),
        throwsFormatException,
      );
      for (final q in ['0', '-1', '1.00001', 'NaN', '1e2']) {
        expect(() => ExactQuantity.parse(q), throwsFormatException);
      }
      expect(() => item(price: -1), throwsArgumentError);
    },
  );
  test('H01 round trip preserves authoritative data and meta exactly', () {
    final json = jsonDecode(
      File('test/features/bills/fixtures/h01.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final response = ApiResponse<BillDetail>.fromJson(
      json,
      BillDetail.fromJson,
    );
    expect(response.toJson((b) => b.toJson()), json);
    expect(response.data.items.map((i) => i.name), ['Pizza', 'Mì', 'Nước']);
    expect(response.data.totalAmountVnd, 360000);
    expect(
      () => ApiResponse<BillDetail>.fromJson({
        'data': json['data'],
      }, BillDetail.fromJson),
      throwsA(isA<TypeError>()),
    );
  });
  test('wire money rejects double and enum rejects unknown values', () {
    expect(
      () => BillDetail.fromJson({
        ...BillFixtures.h01.toJson(),
        'total_amount_vnd': 360000.0,
      }),
      throwsA(isA<TypeError>()),
    );
    expect(() => BillStatus.fromJson('draft'), throwsStateError);
    expect(ClaimSubmissionStatus.superseded.toJson(), 'SUPERSEDED');
  });
  test(
    'PERSONAL accepts only owner, draft empty defaults, confirm requires exact owner',
    () {
      input().validate(ownerId: BillFixtures.an);
      expect(
        () => input().validate(ownerId: BillFixtures.an, forConfirmation: true),
        throwsArgumentError,
      );
      input(
        items: [
          item(ids: [BillFixtures.an]),
        ],
      ).validate(ownerId: BillFixtures.an, forConfirmation: true);
      expect(
        () => input(
          items: [
            item(ids: [BillFixtures.binh]),
          ],
        ).validate(ownerId: BillFixtures.an),
        throwsArgumentError,
      );
      expect(
        () => input(
          groupId: BillFixtures.groupId,
        ).validate(ownerId: BillFixtures.an),
        throwsArgumentError,
      );
      expect(
        () => item(ids: [BillFixtures.an, BillFixtures.an]),
        throwsArgumentError,
      );
    },
  );
  test('fixtures cover H02, H05 and same-day coffee', () {
    expect(BillFixtures.h02.claimStatus, BillClaimStatus.collecting);
    expect(BillFixtures.h02.scope, BillScopeType.group);
    expect(BillFixtures.h05.totalAmountVnd, 500000);
    expect(BillFixtures.h05.status, BillStatus.draft);
    expect(BillFixtures.coffee.totalAmountVnd, 60000);
    expect(BillFixtures.coffee.purchaseDate, BillFixtures.h01.purchaseDate);
  });
  test('mock success, empty, error, offline and controlled loading', () async {
    final repo = MockBillRepository();
    expect((await repo.listBills(const BillFilter())).data.length, 4);
    repo.state = MockBillState.empty;
    expect((await repo.listBills(const BillFilter())).data, isEmpty);
    repo.state = MockBillState.error;
    await expectLater(
      repo.listBills(const BillFilter()),
      throwsA(isA<ApiError>()),
    );
    repo.state = MockBillState.offline;
    expect((await repo.listBills(const BillFilter())).isFromStaleCache, true);
    repo.state = MockBillState.loading;
    var done = false;
    final pending = repo.listBills(const BillFilter()).then((v) {
      done = true;
      return v;
    });
    await Future<void>.delayed(Duration.zero);
    expect(done, false);
    repo.completeLoading();
    expect((await pending).data, isNotEmpty);
  });
  test('uncertain retains mutation key and endpoint for retry', () async {
    final repo = MockBillRepository(state: MockBillState.uncertain);
    await expectLater(
      repo.createDraft(input(), idempotencyKey: 'same-key'),
      throwsA(
        isA<NetworkUncertainException>()
            .having((e) => e.idempotencyKey, 'key', 'same-key')
            .having((e) => e.endpoint, 'endpoint', '/bills'),
      ),
    );
    repo.state = MockBillState.success;
    final a = await repo.createDraft(input(), idempotencyKey: 'same-key');
    final b = await repo.createDraft(input(), idempotencyKey: 'same-key');
    expect(a.id, b.id);
    await expectLater(
      repo.createDraft(input(items: []), idempotencyKey: 'same-key'),
      throwsA(
        isA<ApiError>().having(
          (e) => e.code,
          'code',
          'IDEMPOTENCY_PAYLOAD_MISMATCH',
        ),
      ),
    );
  });
  test(
    'mock update version, content version, confirm, trash/restore and filters',
    () async {
      final repo = MockBillRepository();
      final created = await repo.createDraft(input(), idempotencyKey: 'create');
      expect(
        created.items.single.allocations.single.beneficiaryId,
        BillFixtures.an,
      );
      final update = UpdateBillInput(
        expectedVersion: 1,
        title: 'Changed',
        purchaseDate: '2026-11-07',
        scope: 'PERSONAL',
        items: [item()],
      );
      expect(update.toJson()['expected_version'], 1);
      expect(UpdateBillInput.fromJson(update.toJson()).expectedVersion, 1);
      final updated = await repo.updateDraft(
        created.id,
        update,
        idempotencyKey: 'update',
      );
      expect(updated.version, 2);
      expect(updated.contentVersion, 1);
      expect(
        (await repo.updateDraft(
          created.id,
          update,
          idempotencyKey: 'update',
        ))
            .version,
        2,
      );
      await expectLater(
        repo.updateDraft(created.id, update, idempotencyKey: 'stale'),
        throwsA(
          isA<ApiError>().having((e) => e.code, 'code', 'VERSION_CONFLICT'),
        ),
      );
      final trashed = await repo.trashDraft(
        created.id,
        expectedVersion: 2,
        idempotencyKey: 'trash',
      );
      expect(trashed.status, BillStatus.trashed);
      expect(
        (await repo.listBills(const BillFilter(view: 'TRASH'))).data.single.id,
        created.id,
      );
      await repo.restoreDraft(
        created.id,
        expectedVersion: 3,
        idempotencyKey: 'restore',
      );
      final confirmed = await repo.confirmBill(
        created.id,
        expectedVersion: 4,
        idempotencyKey: 'confirm',
      );
      expect(confirmed.status, BillStatus.confirmed);
      expect(confirmed.obligations, isEmpty);
      expect(confirmed.participantSummaries.single.consumedVnd, 50000);
    },
  );
}
