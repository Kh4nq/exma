import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/search_stats/domain/search_stats_repository.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_models.dart';
import 'package:exma_mobile/shared/data_envelope.dart';
import 'package:exma_mobile/shared/exact_quantity.dart';
import 'package:exma_mobile/shared/vnd_format.dart';

class _StubSettlementRepo extends MockSettlementRepository {
  final Map<String, TransferDetailDto> _transfers;
  final Map<String, SettlementBatchDto> _batches;

  _StubSettlementRepo({
    Map<String, TransferDetailDto> transfers = const {},
    Map<String, SettlementBatchDto> batches = const {},
  })  : _transfers = transfers,
        _batches = batches;

  @override
  Future<DataEnvelope<TransferDetailDto>> getTransferDetail(
      String transferId) async {
    final hit = _transfers[transferId];
    if (hit != null) {
      return DataEnvelope(data: hit, fetchedAt: DateTime.now().toUtc());
    }
    return super.getTransferDetail(transferId);
  }

  @override
  Future<DataEnvelope<SettlementBatchDto>> getBatch(String batchId) async {
    final hit = _batches[batchId];
    if (hit != null) {
      return DataEnvelope(data: hit, fetchedAt: DateTime.now().toUtc());
    }
    return super.getBatch(batchId);
  }
}

void main() {
  test('ExactQuantity implements value-based equality and hashCode', () {
    final a = ExactQuantity.parse('1');
    final b = ExactQuantity.parse('1.0000');
    final c = ExactQuantity.parse('1.5');
    expect(a, equals(b));
    expect(a.hashCode, equals(b.hashCode));
    expect(a, isNot(equals(c)));
  });

  test('parseVndInput & normalizeDecimalInput support Vietnamese formatting',
      () {
    expect(parseVndInput('50000'), 50000);
    expect(parseVndInput('50.000'), 50000);
    expect(parseVndInput('1,250,000'), 1250000);
    expect(parseVndInput('50 000'), 50000);
    expect(parseVndInput('-5000'), isNull);
    expect(parseVndInput('50.00'), isNull);
    expect(parseVndInput('abc'), isNull);

    expect(normalizeDecimalInput('1,5'), '1.5');
    expect(normalizeDecimalInput(' 0,25 '), '0.25');
    expect(ExactQuantity.parse(normalizeDecimalInput('1,5')).lineTotalVnd(20000),
        30000);
  });

  test(
      'buildVietQrQuickLinkUri maps Eximbank/LPBank and strips Vietnamese diacritics while keeping ASCII case',
      () {
    final exim = buildVietQrQuickLinkUri(
      bankName: 'Eximbank',
      accountNumber: '1234 5678 90',
      amountVnd: 150000,
      accountHolder: 'Nguyễn Văn Ánh',
      memo: 'ExMa Bình chuyển Ánh',
    );
    expect(exim.host, 'img.vietqr.io');
    expect(exim.path, '/image/EIB-1234567890-compact2.png');
    expect(exim.queryParameters['accountName'], 'Nguyen Van Anh');
    expect(exim.queryParameters['addInfo'], 'ExMa Binh chuyen Anh');

    final lp = buildVietQrQuickLinkUri(
      bankName: 'LPBank',
      accountNumber: '99887766',
      amountVnd: 50000,
    );
    expect(lp.path, '/image/LPB-99887766-compact2.png');
  });

  test('ItemSearchQuery implements value equality for debounced search', () {
    const q1 = ItemSearchQuery(q: 'ca phe', minUnitPriceVnd: 20000);
    const q2 = ItemSearchQuery(q: 'ca phe', minUnitPriceVnd: 20000);
    const q3 = ItemSearchQuery(q: 'ca phe', minUnitPriceVnd: 30000);
    expect(q1, equals(q2));
    expect(q1.hashCode, equals(q2.hashCode));
    expect(q1, isNot(equals(q3)));
  });

  for (final payer in [true, false]) {
    testWidgets('QR outage keeps transfer actions enabled (payer=$payer)',
        (t) async {
      final transfer = TransferDetailDto.fromJson({
        'id': 'tr_qr',
        'batch_id': 'batch_1',
        'from_user_id': BillFixtures.binh,
        'to_user_id': BillFixtures.an,
        'to_display_name': 'An',
        'amount_vnd': 120000,
        'status': payer ? 'UNREPORTED' : 'PENDING_CONFIRMATION',
        'account_number': '123456789',
        'has_qr': true,
        'qr_unavailable': true,
      });
      final router = createBillRouter(initialLocation: '/transfers/tr_qr');
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billSessionProvider.overrideWithValue(
              SessionState(
                mode: AppMode.authenticated,
                userId: payer ? BillFixtures.binh : BillFixtures.an,
                displayName: payer ? 'Bình' : 'An',
              ),
            ),
            billRepositoryProvider.overrideWithValue(MockBillRepository()),
            settlementRepositoryProvider.overrideWithValue(
              _StubSettlementRepo(transfers: {transfer.id: transfer}),
            ),
            billRouterProvider.overrideWithValue(router),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();
      if (!payer) {
        expect(
            t
                .widget<FilledButton>(
                    find.byKey(const Key('confirm-received-button')))
                .onPressed,
            isNotNull);
        await t.tap(find.byKey(const Key('dispute-transfer-button')));
        await t.pumpAndSettle();
        expect(
            find.byKey(const Key('submit-dispute-transfer')), findsOneWidget);
        return;
      }
      expect(find.textContaining('Tạm thời chưa kiểm tra được mã QR'),
          findsOneWidget);
      expect(find.textContaining('123456789'), findsOneWidget);
      expect(find.byKey(const Key('payee-missing-bank-hint')), findsNothing);
      expect(
          t
              .widget<FilledButton>(find.byKey(const Key('report-paid-button')))
              .onPressed,
          isNotNull);
    });
  }

  testWidgets(
      'TransferDetailScreen hides "Chưa thấy tiền" when transfer is already DISPUTED',
      (t) async {
    const disputedTransfer = TransferDetailDto(
      id: 'tr_disputed_1',
      batchId: 'batch_1',
      fromUserId: BillFixtures.binh,
      fromDisplayName: 'Bình',
      toUserId: BillFixtures.an,
      toDisplayName: 'An',
      amountVnd: 120000,
      status: 'DISPUTED',
      version: 3,
      disputeReason: 'Chưa nhận được tiền',
      batchStatus: 'ISSUED',
      scope: 'PAIR',
      recipientId: BillFixtures.an,
      recipientName: 'An',
    );
    final repo = _StubSettlementRepo(
      transfers: {'tr_disputed_1': disputedTransfer},
    );
    final router = createBillRouter(initialLocation: '/transfers/tr_disputed_1');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          billRepositoryProvider.overrideWithValue(MockBillRepository()),
          settlementRepositoryProvider.overrideWithValue(repo),
          billRouterProvider.overrideWithValue(router),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    expect(find.byKey(const Key('confirm-received-button')), findsOneWidget);
    expect(find.byKey(const Key('dispute-transfer-button')), findsNothing);
  });

  testWidgets(
      'SettlementDetailScreen makes transfers between other members non-tappable',
      (t) async {
    const batch = SettlementBatchDto(
      id: 'batch_group_1',
      scope: 'GROUP',
      groupId: BillFixtures.groupId,
      createdBy: BillFixtures.an,
      status: 'ISSUED',
      totalTransferCount: 2,
      confirmedTransferCount: 0,
      version: 1,
      createdAt: '2026-11-10T10:00:00Z',
      transfers: [
        TransferItemDto(
          id: 'tr_mine',
          batchId: 'batch_group_1',
          fromUserId: BillFixtures.binh,
          fromDisplayName: 'Bình',
          toUserId: BillFixtures.an,
          toDisplayName: 'An',
          amountVnd: 90000,
          status: 'UNREPORTED',
          version: 1,
        ),
        TransferItemDto(
          id: 'tr_other',
          batchId: 'batch_group_1',
          fromUserId: BillFixtures.chi,
          fromDisplayName: 'Chi',
          toUserId: BillFixtures.binh,
          toDisplayName: 'Bình',
          amountVnd: 60000,
          status: 'UNREPORTED',
          version: 1,
        ),
      ],
    );
    final repo = _StubSettlementRepo(
      batches: {'batch_group_1': batch},
    );
    final router = createBillRouter(initialLocation: '/settlements/batch_group_1');
    addTearDown(router.dispose);

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          billSessionProvider.overrideWithValue(
            const SessionState(
              mode: AppMode.authenticated,
              userId: BillFixtures.an,
              displayName: 'An',
            ),
          ),
          billRepositoryProvider.overrideWithValue(MockBillRepository()),
          settlementRepositoryProvider.overrideWithValue(repo),
          billRouterProvider.overrideWithValue(router),
        ],
        child: const BillsApp(),
      ),
    );
    await t.pumpAndSettle();

    final mineTile = t.widget<ListTile>(
      find.descendant(
        of: find.byKey(const Key('batch-transfer-tr_mine')),
        matching: find.byType(ListTile),
      ),
    );
    final otherTile = t.widget<ListTile>(
      find.descendant(
        of: find.byKey(const Key('batch-transfer-tr_other')),
        matching: find.byType(ListTile),
      ),
    );
    expect(mineTile.onTap, isNotNull);
    expect(otherTile.onTap, isNull);
    expect(find.text('90.000 đ ›'), findsOneWidget);
    expect(find.text('60.000 đ'), findsOneWidget);
  });
}
