import 'dart:async';
import 'dart:io';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/network/api_response.dart';
import 'package:exma_mobile/core/network/network_providers.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/remote_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/data/mock_ocr_service.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_beneficiary_provider.dart';
import 'package:exma_mobile/features/smart_ai/application/ai_receipt_providers.dart';
import 'package:exma_mobile/features/smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import 'package:exma_mobile/features/smart_ai/category/keyword_category_classifier.dart';
import 'package:exma_mobile/features/smart_ai/domain/suggestions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../features/bills/fe2_flow_test.dart' show tap;
import '../features/bills/remote_bill_repository_test.dart' show FakeApiClient;
import 'bill_repository_beneficiary_history_test.dart';

const _anSession = SessionState(
  mode: AppMode.authenticated,
  userId: BillFixtures.an,
  displayName: 'An',
);

KeywordCategoryClassifier _classifier() => KeywordCategoryClassifier.fromJson(
      File(categoryKeywordsAsset).readAsStringSync(),
    );

class _PagedApi extends FakeApiClient {
  _PagedApi({DateTime? serverTime})
      : _serverTime = serverTime ?? DateTime.now().toUtc(),
        super(ApiResponse(
          data: const {},
          requestId: 'history-test',
          serverTime: serverTime ?? DateTime.now().toUtc(),
        ));

  final DateTime _serverTime;

  @override
  Future<ApiResponse<Map<String, dynamic>>> get(String path,
      {Map<String, dynamic>? queryParameters, bool includeAuth = true}) {
    response = ApiResponse(
      data: {
        'items': [
          if (queryParameters?['offset'] == 0) historyBill('remote').toJson(),
        ],
      },
      requestId: 'history-test',
      serverTime: _serverTime,
    );
    return super.get(
      path,
      queryParameters: queryParameters,
      includeAuth: includeAuth,
    );
  }
}

Future<
    ({
      ProviderContainer container,
      BillEditorController editor,
      StateProvider<BillRepository> repository
    })> _startDialog(
  WidgetTester t,
  HistoryTestRepository repo,
) async {
  t.view.physicalSize = const Size(480, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router = createBillRouter(initialLocation: '/bills/new');
  addTearDown(router.dispose);
  final repository = StateProvider<BillRepository>((ref) => repo);
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...aiManualEntryOverrides(classifier: _classifier()),
      billRouterProvider.overrideWithValue(router),
      billSessionProvider.overrideWithValue(_anSession),
      billRepositoryProvider.overrideWith((ref) => ref.watch(repository)),
      billParticipantsProvider.overrideWithValue(const [
        BillParticipant(BillFixtures.an, 'An'),
        BillParticipant(BillFixtures.binh, 'Bình'),
      ]),
    ],
    child: const BillsApp(),
  ));
  await t.pumpAndSettle();
  final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
  final editor = container.read(billEditorProvider('new'));
  editor.setScope('DIRECT');
  editor.step = 1;
  await t.pumpAndSettle();
  await tap(t, find.byKey(const Key('add-item')));
  await t.enterText(find.byKey(const Key('item-name')), 'Cà phê đen');
  await t.enterText(find.byKey(const Key('item-price')), '20000');
  await tap(t, find.text('An').last);
  return (container: container, editor: editor, repository: repository);
}

void main() {
  sqfliteFfiInit();

  test(
      'manual composition injects real rules while both OCR interfaces stay mock',
      () {
    final classifier = _classifier();
    final repo = HistoryTestRepository([]);
    final container = ProviderContainer(overrides: [
      ...aiManualEntryOverrides(classifier: classifier),
      billSessionProvider.overrideWithValue(_anSession),
      billRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
    expect(container.read(categoryClassifierProvider), same(classifier));
    expect(classifier.classify('nuoc rua chen').categoryCode, 'UTILITIES');
    expect(container.read(isMockOcrProvider), isTrue);
    expect(container.read(ocrEngineProvider), isA<MockOcrService>());
    expect(container.read(ocrEngineProvider),
        same(container.read(receiptParserProvider)));
    expect(repo.queries, isEmpty);
  });

  test('default providers select guest SQLite and account RemoteBillRepository',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    final container = ProviderContainer(overrides: [
      ...aiManualEntryOverrides(classifier: _classifier()),
      tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
      exmaLocalDbProvider.overrideWithValue(db),
    ]);
    addTearDown(db.close);
    addTearDown(container.dispose);
    final session = container.read(sessionProvider.notifier);
    session.enterGuestMode();
    final guest = container.read(aiBeneficiaryHistorySourceProvider)
        as BillRepositoryBeneficiaryHistorySource;
    expect(guest.repository, isA<GuestBillRepository>());
    expect(guest.scopeNamespace, 'guest:local');
    await session.setAuthenticated(
        userId: 'account',
        displayName: 'Account',
        email: 'a@exma.test',
        accessToken: 'test-token');
    final account = container.read(aiBeneficiaryHistorySourceProvider)
        as BillRepositoryBeneficiaryHistorySource;
    expect(account.repository, isA<RemoteBillRepository>());
    expect(account.scopeNamespace, 'user:account');
    await expectLater(guest.load(scopeNamespace: 'guest:local', groupId: null),
        throwsStateError);
    await session.logout();
    expect(() => container.read(aiBeneficiaryHistorySourceProvider),
        throwsStateError);
    await expectLater(
        account.load(scopeNamespace: 'user:account', groupId: null),
        throwsStateError);
  });

  test('account adapter reads cached remote DTOs with zero HTTP requests',
      () async {
    final api = _PagedApi();
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    final container = ProviderContainer(overrides: [
      ...aiManualEntryOverrides(classifier: _classifier()),
      billSessionProvider.overrideWithValue(_anSession),
      apiClientProvider.overrideWithValue(api),
      tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
      exmaLocalDbProvider.overrideWithValue(db),
    ]);
    addTearDown(db.close);
    addTearDown(container.dispose);

    // Populate account_read_cache through an explicit vault read, then clear spy calls.
    await container
        .read(billRepositoryProvider)
        .listBills(const BillFilter(view: 'VAULT', limit: 100));
    expect(api.calls.length, 1);
    api.calls.clear();

    final suggester = container.read(beneficiarySuggesterProvider);
    final result = await suggester.suggest(
        itemName: 'Ca phe den',
        scopeNamespace: historyNamespace,
        allowedParticipantIds: [BillFixtures.binh]);
    expect(result!.beneficiaryIds, [BillFixtures.binh]);
    expect(api.calls, isEmpty);

    final batch = await suggester.suggestBatch(
      itemNames: const ['Ca phe den', 'Cà phê đen đá'],
      scopeNamespace: historyNamespace,
      allowedParticipantIds: const [BillFixtures.binh],
    );
    expect(batch[0]!.beneficiaryIds, [BillFixtures.binh]);
    expect(batch[1]!.beneficiaryIds, [BillFixtures.binh]);
    expect(api.calls, isEmpty);
  });

  test('guest source reads allocations persisted by GuestBillRepository',
      () async {
    final db = ExmaLocalDb(
        factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
    final container = ProviderContainer(overrides: [
      ...aiManualEntryOverrides(classifier: _classifier()),
      tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
      exmaLocalDbProvider.overrideWithValue(db),
    ]);
    addTearDown(db.close);
    addTearDown(container.dispose);
    container.read(sessionProvider.notifier).enterGuestMode();
    final repo = container.read(billRepositoryProvider) as GuestBillRepository;
    await repo.upsertParticipant('guest_02', 'Bình');
    final draft = await repo.createDraft(
        CreateBillInput(
          title: 'Guest history',
          purchaseDate: '2026-11-28',
          scope: 'DIRECT',
          items: [
            BillItemInput(
                name: 'Cà phê đen',
                unit: 'ly',
                unitPriceVnd: 20000,
                quantity: ExactQuantity.parse('1'),
                beneficiaryIds: ['guest_02'])
          ],
        ),
        idempotencyKey: 'create-history');
    final suggester = container.read(beneficiarySuggesterProvider);
    Future<List<String>?> suggest() async => (await suggester.suggest(
            itemName: 'CA PHE DEN',
            scopeNamespace: 'guest:local',
            allowedParticipantIds: ['guest_0001', 'guest_02']))
        ?.beneficiaryIds;
    expect(await suggest(), isNull);
    await repo.confirmBill(draft.id,
        expectedVersion: draft.version, idempotencyKey: 'confirm-history');
    expect(await suggest(), ['guest_02']);
  });

  test('switching repository or user invalidates a pending history source',
      () async {
    final first = HistoryTestRepository([historyBill('first')]);
    final second = HistoryTestRepository([historyBill('second')]);
    final repository = StateProvider<BillRepository>((ref) => first);
    final session = StateProvider<SessionState>((ref) => _anSession);
    final container = ProviderContainer(overrides: [
      ...aiManualEntryOverrides(classifier: _classifier()),
      billSessionProvider.overrideWith((ref) => ref.watch(session)),
      billRepositoryProvider.overrideWith((ref) => ref.watch(repository)),
    ]);
    addTearDown(container.dispose);
    final old = container.read(aiBeneficiaryHistorySourceProvider);
    first.listGate = Completer<void>();
    final pending = expectLater(loadHistory(old), throwsStateError);
    container.read(repository.notifier).state = second;
    await container.pump();
    expect(
        (await loadHistory(container.read(aiBeneficiaryHistorySourceProvider)))
            .single
            .billId,
        'second');
    first.listGate!.complete();
    await pending;
    final previousUser = container.read(aiBeneficiaryHistorySourceProvider);
    container.read(session.notifier).state =
        const SessionState(mode: AppMode.authenticated, userId: 'other');
    await container.pump();
    await expectLater(loadHistory(previousUser), throwsStateError);
    final current = container.read(aiBeneficiaryHistorySourceProvider);
    expect(await loadHistory(current), isEmpty);
    expect(
        (await current.load(scopeNamespace: 'user:other', groupId: null))
            .single
            .scopeNamespace,
        'user:other');
  });

  testWidgets('manual selections survive real AI4/AI5 until the user applies',
      (t) async {
    final repo = HistoryTestRepository([historyBill('past')]);
    final (editor: editor, container: _, repository: _) =
        await _startDialog(t, repo);
    expect(repo.queries, isEmpty);
    await tap(t, find.text('Ăn uống'));
    await tap(t, find.text('Mua sắm').last);
    await t.enterText(find.byKey(const Key('item-name')), 'CÀ PHÊ ĐEN');
    expect(repo.queries, isEmpty);
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Dùng gợi ý'), findsOneWidget);
    await tap(t, find.byKey(const Key('save-item')));
    expect(editor.items.single.beneficiaryIds, [BillFixtures.an]);
    expect(editor.items.single.categoryCode, ItemCategory.shopping);
  });

  testWidgets('Use suggestion changes selection, Save item updates the draft',
      (t) async {
    final (editor: editor, container: _, repository: _) =
        await _startDialog(t, HistoryTestRepository([historyBill('past')]));
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(editor.items, isEmpty);
    await tap(t, find.text('Dùng gợi ý'));
    expect(editor.items, isEmpty);
    await tap(t, find.byKey(const Key('save-item')));
    expect(editor.items.single.beneficiaryIds, [BillFixtures.binh]);
    expect(editor.confirmed, isNull);
  });

  testWidgets(
      'source failure clears an old suggestion and preserves manual input',
      (t) async {
    final repo = HistoryTestRepository([historyBill('past')]);
    final (editor: editor, container: _, repository: _) =
        await _startDialog(t, repo);
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Dùng gợi ý'), findsOneWidget);
    repo.listError = StateError('repository failed');
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Dùng gợi ý'), findsNothing);
    expect(find.text('Chưa tải được gợi ý. Bạn có thể chọn người hưởng.'),
        findsOneWidget);
    await tap(t, find.byKey(const Key('save-item')));
    expect(editor.items.single.beneficiaryIds, [BillFixtures.an]);
  });

  testWidgets(
      'changing the name ignores a late error and allows another request',
      (t) async {
    final gate = Completer<void>();
    final repo = HistoryTestRepository([historyBill('past')])..listGate = gate;
    await _startDialog(t, repo);
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Đang tìm gợi ý…'), findsOneWidget);
    await t.enterText(find.byKey(const Key('item-name')), 'Phở');
    repo.listError = StateError('late failure for the previous name');
    gate.complete();
    await t.pumpAndSettle();
    expect(find.text('Dùng gợi ý'), findsNothing);
    expect(find.text('Chưa tải được gợi ý. Bạn có thể chọn người hưởng.'),
        findsNothing);
    repo.listError = null;
    repo.listGate = null;
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Chưa có gợi ý từ lịch sử'), findsOneWidget);
  });

  testWidgets('repository replacement removes an already displayed suggestion',
      (t) async {
    final (:editor, :container, :repository) =
        await _startDialog(t, HistoryTestRepository([historyBill('past')]));
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Dùng gợi ý'), findsOneWidget);
    container.read(repository.notifier).state = HistoryTestRepository([]);
    await t.pumpAndSettle();
    expect(find.text('Dùng gợi ý'), findsNothing);
    await tap(t, find.text('Gợi ý người hưởng'));
    expect(find.text('Chưa có gợi ý từ lịch sử'), findsOneWidget);
    await tap(t, find.byKey(const Key('save-item')));
    expect(editor.items.single.beneficiaryIds, [BillFixtures.an]);
  });
}
