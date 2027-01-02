import 'dart:async';
import 'dart:typed_data';
import 'package:exma_mobile/core/session/session_state.dart'
    show tokenStoreProvider;
import 'package:exma_mobile/features/settlement/presentation/debt_reminder_button.dart';
import 'package:exma_mobile/features/groups/application/group_providers.dart';
import 'package:exma_mobile/features/home/presentation/pair_debt_screen.dart';
import 'package:exma_mobile/features/settlement/presentation/debts_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:exma_mobile/core/network/api_client.dart';
import 'package:exma_mobile/core/network/api_error.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/home/application/home_providers.dart';
import 'package:exma_mobile/features/home/domain/pair_debt.dart';
import 'package:exma_mobile/features/settlement/application/settlement_providers.dart';
import 'package:exma_mobile/features/settlement/data/quick_pair_repository.dart';
import 'package:exma_mobile/features/settlement/domain/settlement_models.dart';
import 'package:exma_mobile/features/settlement/presentation/quick_pair_sheet.dart';
import 'package:exma_mobile/features/settlement/presentation/transfer_qr_screen.dart';
import 'package:exma_mobile/shared/data_envelope.dart';

import 'package:exma_mobile/features/settlement/presentation/qr_export.dart';
import 'package:exma_mobile/features/settlement/data/mock_settlement_repository.dart';

class _Export implements QrExport {
  int saves = 0, shares = 0;
  @override
  Future<bool> save(Uint8List data) async {
    saves++;
    throw StateError('denied');
  }

  @override
  Future<void> share(Uint8List data) async {
    shares++;
  }
}

TransferDetailDto detail(
        {String bank = 'VCB',
        String account = ' 012 345 678 ',
        int amount = 100000,
        String status = 'UNREPORTED'}) =>
    TransferDetailDto.fromJson({
      'id': 'tx',
      'batch_id': 'batch',
      'from_user_id': 'binh',
      'to_user_id': 'an',
      'to_display_name': 'An',
      'amount_vnd': amount,
      'status': status,
      'bank_name': bank,
      'account_number': account,
      'has_qr': true
    });

class _Api implements ApiClient {
  int available = -250000;
  final keys = <String>[];
  final bodies = <Object?>[];
  final paths = <String>[];
  Object? failure;
  Completer<void>? pause;
  int reads = 0;
  Map<String, dynamic> get page => {
        'user_id': 'an',
        'display_name': 'An',
        'net_balance_vnd': -250000,
        'available_net_vnd': available,
        'offset': 0,
        'total': 0,
        'has_more': false,
        'active_transfers': [],
        'items': []
      };
  ApiResponse<Map<String, dynamic>> response(Map<String, dynamic> data) =>
      ApiResponse(data: data, requestId: 'r', serverTime: DateTime.now());
  @override
  Future<ApiResponse<Map<String, dynamic>>> get(String path,
      {Map<String, dynamic>? queryParameters, bool includeAuth = true}) async {
    reads++;
    await pause?.future;
    return response(page);
  }

  @override
  Future<ApiResponse<Map<String, dynamic>>> post(String path,
      {Object? body, String? idempotencyKey, bool includeAuth = true}) async {
    keys.add(idempotencyKey!);
    bodies.add(body);
    paths.add(path);
    if (failure != null) throw failure!;
    return response({
      'id': 'batch',
      'transfers': [
        {
          'id': 'tx',
          'batch_id': 'batch',
          'from_user_id': 'binh',
          'to_user_id': 'an'
        }
      ]
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const session = SessionState(mode: AppMode.authenticated, userId: 'binh');
Future<void> open(WidgetTester t, _Api api) async {
  await t.pumpWidget(ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        billSessionProvider.overrideWithValue(session),
        remoteCounterpartyDebtRepositoryProvider
            .overrideWithValue(RemoteCounterpartyDebtRepository(api)),
      ],
      child: MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showQuickPairSheet(context,
                          owner: 'binh', pair: PairDebt.fromJson(api.page)),
                      child: const Text('Open')))))));
  await tap(t, 'Open');
}

Future<void> tap(WidgetTester t, String label) async {
  final finder = find.text(label);
  await t.ensureVisible(finder);
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('a reminder dialog cannot send after session invalidation',
      (t) async {
    final api = _Api();
    await t.pumpWidget(ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          billSessionProvider.overrideWithValue(session),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: DebtReminderButton(
                    owner: 'binh', peer: 'an', name: 'An')))));
    await t.pumpAndSettle();
    await tap(t, 'Nhắc trả tiền');
    ProviderScope.containerOf(t.element(find.text('Gửi lời nhắc')),
            listen: false)
        .read(tokenStoreProvider)
        .invalidateSessionEpoch();
    await tap(t, 'Gửi lời nhắc');
    expect(api.paths, isEmpty);
  });
  Future<void> pumpDebts(WidgetTester t, _Api api) async {
    const peer = MemberBalanceDto(
        userId: 'an', displayName: 'An', netBalanceVnd: 250000);
    await t.pumpWidget(ProviderScope(overrides: [
      billSessionProvider.overrideWithValue(session),
      billGroupsProvider.overrideWithValue([]),
      groupsListProvider
          .overrideWith((ref) async => const DataEnvelope(data: [])),
      settlementAllBillsProvider
          .overrideWith((ref) async => const DataEnvelope(data: [])),
      myPaymentProfileProvider.overrideWith((ref) async => const DataEnvelope(
          data: PaymentProfileDto(
              userId: 'binh', displayName: 'Bình', version: 1))),
      debtsSummaryProvider.overrideWith((ref, args) async => const DataEnvelope(
          data: DebtsSummaryDto(
              scope: 'PERSONAL',
              myToPayVnd: 250000,
              myToReceiveVnd: 0,
              memberBalances: [peer, peer]))),
      remoteCounterpartyDebtRepositoryProvider
          .overrideWithValue(RemoteCounterpartyDebtRepository(api)),
    ], child: const MaterialApp(home: DebtsScreen())));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('member-balance-an')), findsOneWidget);
  }

  for (final fail in [false, true]) {
    testWidgets('Ignore balance response after session change (error=$fail)',
        (t) async {
      final api = _Api()..pause = Completer<void>();
      await pumpDebts(t, api);
      await tap(t, 'An');
      expect(api.reads, 1);
      ProviderScope.containerOf(t.element(find.byType(DebtsScreen)),
              listen: false)
          .read(tokenStoreProvider)
          .invalidateSessionEpoch();
      if (fail) {
        api.pause!.completeError(StateError('old request failed'));
      } else {
        api.pause!.complete();
      }
      await t.pumpAndSettle();
      expect(find.text('Bạn trả cho An'), findsNothing);
      expect(find.textContaining('Chưa tải được số khả dụng'), findsNothing);
      expect(api.paths, isEmpty);
      // A fresh tap in the new session must still work.
      api.pause = null;
      await tap(t, 'An');
      expect(find.text('Bạn trả cho An'), findsOneWidget);
      await tap(t, 'Đóng');
    });
  }
  testWidgets(
      'personal summary deduplicates peers and opens the signed pair sheet',
      (t) async {
    final api = _Api();
    await pumpDebts(t, api);
    await tap(t, 'An');
    expect(find.text('Bạn trả cho An'), findsOneWidget);
    expect(api.paths, isEmpty);
    await tap(t, 'Đóng');
  });
  testWidgets(
      'BE17 snapshots keep reported balances, disputes and both reservations visible until confirmation',
      (t) async {
    final api = _Api();
    final state = StateProvider((ref) => api.page);
    await t.pumpWidget(ProviderScope(overrides: [
      billSessionProvider.overrideWithValue(session),
      pairDebtProvider.overrideWith((ref, peer) async =>
          DataEnvelope(data: PairDebt.fromJson(ref.watch(state)))),
    ], child: const MaterialApp(home: PairDebtScreen(counterpartyId: 'an'))));
    final container =
        ProviderScope.containerOf(t.element(find.byType(PairDebtScreen)));
    Future<void> snapshot(
        int debt, int available, List<String> statuses) async {
      container.read(state.notifier).state = {
        ...api.page,
        'net_balance_vnd': -debt,
        'available_net_vnd': -available,
        'active_transfers': [
          for (var i = 0; i < statuses.length; i++)
            {
              'id': 'tx$i',
              'batch_id': 'b$i',
              'from_user_id': 'binh',
              'to_user_id': 'an',
              'amount_vnd': i == 0 ? 100000 : 50000,
              'status': statuses[i]
            }
        ]
      };
      await t.pumpAndSettle();
    }

    for (final status in ['UNREPORTED', 'PENDING_CONFIRMATION', 'DISPUTED']) {
      await snapshot(250000, 150000, [status]);
      expect(find.text('250.000 đ'), findsOneWidget);
      expect(find.text('Có thể trả: 150.000 đ'), findsOneWidget);
      expect(
          find.text({
            'UNREPORTED': 'Chưa báo chuyển',
            'PENDING_CONFIRMATION': 'Chờ xác nhận',
            'DISPUTED': 'Đang đối soát'
          }[status]!),
          findsOneWidget);
    }
    await snapshot(250000, 100000, ['PENDING_CONFIRMATION', 'UNREPORTED']);
    expect(find.text('Có thể trả: 100.000 đ'), findsOneWidget);
    expect(find.text('Đang chờ (2)'), findsOneWidget);
    await snapshot(150000, 150000, []);
    expect(find.text('150.000 đ'), findsOneWidget);
    await snapshot(0, 0, []);
    expect(find.text('Đã cân bằng'), findsOneWidget);
    expect(find.text('Trả nhanh'), findsNothing);
  });

  test(
      'VietQR requires valid bank, account, positive amount and actionable status',
      () {
    expect(canOpenVietQr(detail()), isTrue);
    for (final t in [
      detail(bank: '???'),
      detail(bank: 'UNKNOWN'),
      detail(account: '12?34'),
      detail(account: ''),
      detail(amount: 0),
      detail(status: 'PENDING_CONFIRMATION'),
      detail(status: 'CONFIRMED')
    ]) {
      expect(canOpenVietQr(t), isFalse);
    }
  });
  for (final scenario in ['outsider', 'missing', 'export']) {
    testWidgets('QR $scenario', (t) async {
      final exporter = _Export();
      int loads = 0;
      await t.pumpWidget(ProviderScope(overrides: [
        billSessionProvider.overrideWithValue(scenario == 'outsider'
            ? session.copyWith(userId: 'other')
            : session),
        transferDetailProvider
            .overrideWith((ref, id) async => DataEnvelope(data: detail())),
        transferRecipientQrProvider.overrideWith((ref, id) async {
          loads++;
          if (scenario == 'missing')
            throw const ApiError(
                statusCode: 404, code: 'NOT_FOUND', message: '');
          return kSampleQrPngBytes;
        }),
        qrExportProvider.overrideWithValue(exporter),
      ], child: const MaterialApp(home: TransferQrScreen(transferId: 'tx'))));
      await t.pumpAndSettle();
      expect(exporter.saves + exporter.shares, 0);
      if (scenario == 'outsider') {
        expect(loads, 0);
        expect(find.byKey(const Key('qr-open-bank-app')), findsNothing);
        expect(find.textContaining('012'), findsNothing);
      } else if (scenario == 'missing') {
        expect(find.textContaining('Không tải được ảnh QR'), findsOneWidget);
        expect(find.byType(Image), findsNothing);
        expect(find.text('Lưu QR'), findsNothing);
      } else {
        await t.runAsync(() async {
          final image =
              t.widget<Image>(find.byKey(const Key('recipient-qr-image')));
          await precacheImage(
              image.image, t.element(find.byType(TransferQrScreen)));
        });
        await t.pumpAndSettle();
        await tap(t, 'Lưu QR');
        expect(exporter.saves, 1);
        expect(find.textContaining('quyền lưu tệp'), findsOneWidget);
        await tap(t, 'Chia sẻ QR');
        expect(exporter.shares, 1);
      }
    });
  }

  testWidgets('partial amount and note remain fixed across uncertain retry',
      (t) async {
    final api = _Api()
      ..failure = const NetworkUncertainException(
          idempotencyKey: 'k', endpoint: '', message: '');
    await open(t, api);
    await t.enterText(find.byKey(const Key('quick-amount')), '100.000');
    await t.enterText(find.byKey(const Key('quick-note')), '  Trả trước  ');
    await tap(t, 'Tạo yêu cầu');
    expect(api.bodies.single, {
      'counterparty_id': 'an',
      'expected_available_net_vnd': -250000,
      'amount_vnd': 100000,
      'note': 'Trả trước'
    });
    api.failure = null;
    await tap(t, 'Gửi lại yêu cầu');
    expect(api.keys.length, 2);
    expect(api.keys.first, api.keys.last);
    expect(api.bodies.first, api.bodies.last);
  });
  testWidgets('invalidated session blocks retry of a partial payment',
      (t) async {
    final api = _Api()
      ..failure = const NetworkUncertainException(
          idempotencyKey: 'k', endpoint: '', message: '');
    await open(t, api);
    await t.enterText(find.byKey(const Key('quick-amount')), '100000');
    await tap(t, 'Tạo yêu cầu');
    expect(api.bodies, hasLength(1));
    final reads = api.reads;
    ProviderScope.containerOf(t.element(find.text('Gửi lại yêu cầu')),
            listen: false)
        .read(tokenStoreProvider)
        .invalidateSessionEpoch();
    api.failure = null;
    await tap(t, 'Gửi lại yêu cầu');
    expect(api.bodies, hasLength(1));
    expect(api.reads, reads);
    expect(find.text('Gửi lại yêu cầu'), findsNothing);
  });

  testWidgets('invalid, zero, fractional, excessive amounts cannot post',
      (t) async {
    final api = _Api();
    await open(t, api);
    for (final value in ['', '0', '1,5', '-2', '250001']) {
      await t.enterText(find.byKey(const Key('quick-amount')), value);
      await t.pumpAndSettle();
      expect(
          t
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Tạo yêu cầu'))
              .onPressed,
          isNull);
    }
    expect(api.paths, isEmpty);
  });
  testWidgets('collection sends positive balance and never retries a reversal',
      (t) async {
    final api = _Api()
      ..available = 250000
      ..failure = const ApiError(
          statusCode: 409, code: 'PAIR_BALANCE_CHANGED', message: '');
    await open(t, api);
    expect(find.text('An trả cho bạn'), findsOneWidget);
    await tap(t, 'Tạo yêu cầu');
    expect(api.bodies.single, {
      'counterparty_id': 'an',
      'expected_available_net_vnd': 250000,
      'amount_vnd': 250000
    });
    expect(api.reads, greaterThanOrEqualTo(2));
    expect(find.textContaining('kiểm tra lại người trả'), findsOneWidget);
    expect(find.text('Gửi lại yêu cầu'), findsNothing);
    expect(find.text('Tạo yêu cầu'), findsNothing);
  });
  for (final status in [409, 422]) {
    testWidgets('$status refreshes without resubmitting', (t) async {
      final api = _Api()
        ..failure = ApiError(
            statusCode: status, code: 'SOURCE_ALREADY_RESERVED', message: '');
      await open(t, api);
      await tap(t, 'Tạo yêu cầu');
      expect(api.reads, greaterThanOrEqualTo(2));
      expect(api.keys, hasLength(1));
      expect(find.text('Tạo yêu cầu'), findsNothing);
    });
  }
  test('one reminder per target across contexts and concurrent taps', () async {
    final api = _Api();
    final repo = QuickPairRepository(api);
    await Future.wait([repo.remind('an', transferId: 'tx'), repo.remind('an')]);
    expect(api.paths, ['/debts/remind']);
    expect(api.bodies.single, {'target_user_id': 'an', 'transfer_id': 'tx'});
    expect((await repo.remind('an'))!.inHours, greaterThanOrEqualTo(23));
    expect(api.paths, hasLength(1));
  });
  test('429 uses retry_after_seconds and prevents duplicate requests',
      () async {
    final api = _Api()
      ..failure = const ApiError(
          statusCode: 429,
          code: 'RATE_LIMITED',
          message: '',
          details: {'retry_after_seconds': 75});
    final repo = QuickPairRepository(api);
    expect((await repo.remind('an'))!.inSeconds, 75);
    await repo.remind('an');
    expect(api.paths, hasLength(1));
  });
}
