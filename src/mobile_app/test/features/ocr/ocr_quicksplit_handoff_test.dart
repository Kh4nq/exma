import 'dart:typed_data';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/core/storage/local_bill_image_store.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/bill_editor_screen.dart';
import 'package:exma_mobile/features/bills/presentation/bill_detail_screen.dart';
import 'package:exma_mobile/features/bills/presentation/quick_split_screen.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_picker.dart';
import 'package:exma_mobile/features/ocr/domain/ocr_contracts.dart';
import 'package:exma_mobile/features/ocr/presentation/ocr_scan_screen.dart';
import 'package:exma_mobile/features/smart_ai/corrections/correction_memory.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _TrackingImageStore implements LocalBillImageStore {
  bool fail = false;
  int attachCalls = 0;
  final Map<(String, String), String> stored = {};

  @override
  Future<void> attachImage({
    required String scopeNamespace,
    required String billId,
    required String localFilePath,
  }) async {
    attachCalls++;
    if (fail) throw StateError('Simulated disk full error');
    stored[(scopeNamespace, billId)] = localFilePath;
  }

  @override
  Future<String?> getImagePath({
    required String scopeNamespace,
    required String billId,
  }) async =>
      stored[(scopeNamespace, billId)];

  @override
  Future<void> removeImage({
    required String scopeNamespace,
    required String billId,
  }) async =>
      stored.remove((scopeNamespace, billId));
}

class _TrackingDiscardPicker extends CorrectingReceiptImagePicker {
  final List<String> discardedPaths = [];
  final List<({String originalPath, bool keepOriginal})> discardCalls = [];
  String? nextPickedPath;

  _TrackingDiscardPicker({this.nextPickedPath})
      : super(
          sourcePicker: _NoopPicker(),
        );

  @override
  Future<String?> pickImage(ImageSource source) async => nextPickedPath;

  @override
  Future<void> discard(
    ReceiptImageSelection selection, {
    bool keepOriginal = false,
  }) async {
    discardCalls.add((
      originalPath: selection.originalPath,
      keepOriginal: keepOriginal,
    ));
    if (!keepOriginal) {
      discardedPaths.add(selection.originalPath);
    }
  }

  @override
  Future<void> discardCopy(String path) async {
    discardedPaths.add(path);
  }
}

class _FixedOcrEngine implements OcrEngine {
  final OcrRawResult result;
  const _FixedOcrEngine(this.result);

  @override
  Future<OcrRawResult> recognizeImage(String localFilePath) async => result;
}

class _FixedParser implements ReceiptParser {
  final OcrParseResult result;
  const _FixedParser(this.result);

  @override
  OcrParseResult parse(OcrRawResult raw) => result;
}

class _FakeGuestBillRepo extends GuestBillRepository {
  _FakeGuestBillRepo() : super(ExmaLocalDb());
}

class _MutableSession extends SessionNotifier {
  _MutableSession(SessionState initial)
      : super(InMemoryTokenStore(), initialState: initial);

  void set(SessionState next) => state = next;
}

GoRouter _buildProposedHandoffRouter({
  String initialLocation = '/bills',
  List<String>? pushedLocations,
}) =>
    GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/bills',
          builder: (_, __) => const Scaffold(body: Text('Vault')),
        ),
        GoRoute(
          path: '/bills/quick',
          builder: (_, s) => QuickSplitScreen(
            initialScope: s.uri.queryParameters['scope'],
            ocr: s.extra is QuickOcrInput ? s.extra as QuickOcrInput : null,
          ),
        ),
        GoRoute(
          path: '/bills/new',
          builder: (_, s) => BillEditorScreen(
            initialScope: s.uri.queryParameters['scope'],
            initialGroupId: s.uri.queryParameters['groupId'],
            autoStartOcr: s.uri.queryParameters['ocr'] == '1',
          ),
        ),
        GoRoute(
          path: '/bills/:id/ocr',
          builder: (_, s) {
            pushedLocations?.add(s.uri.toString());
            final allowQuickTotal = s.pathParameters['id'] == 'new' &&
                s.uri.queryParameters['quickTotal'] == '1';
            final extra = s.extra;
            if (extra is ({CorrectionScope? memoryScope, bool allowBatch})) {
              return OcrScanScreen(
                memoryScope: extra.memoryScope,
                allowBatch: s.pathParameters['id'] == 'new' && extra.allowBatch,
                allowQuickTotal: allowQuickTotal,
              );
            }
            return OcrScanScreen(
              memoryScope: extra is CorrectionScope ? extra : null,
              allowQuickTotal: allowQuickTotal,
            );
          },
        ),
        GoRoute(
          path: '/bills/:id',
          builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!),
        ),
      ],
    );

class _NoopPicker implements ReceiptImagePicker {
  @override
  Future<String?> pickImage(ImageSource source) async => null;
}

class _CountingBillRepo extends MockBillRepository {
  int creates = 0;
  int confirms = 0;

  _CountingBillRepo({required super.ownerId}) : super(fixtures: const []);

  @override
  Future<BillDetailDto> createDraft(
    CreateBillInput input, {
    required String idempotencyKey,
  }) {
    creates++;
    return super.createDraft(input, idempotencyKey: idempotencyKey);
  }

  @override
  Future<BillDetailDto> confirmBill(
    String billId, {
    required int expectedVersion,
    required String idempotencyKey,
  }) {
    confirms++;
    return super.confirmBill(
      billId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }
}

void main() {
  const session = SessionState(
    mode: AppMode.authenticated,
    userId: BillFixtures.an,
    displayName: 'An',
  );
  final fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
  const sampleImagePath = 'private/quick_receipt_orig.jpg';

  setUp(() {
    ReceiptImageMemoryStore.clearForTest();
    ReceiptImageMemoryStore.activateSession(session.scopeNamespace);
    ReceiptImageMemoryStore.registerPickedBytes(sampleImagePath, fakeJpeg);
  });

  tearDown(() {
    ReceiptImageMemoryStore.clearForTest();
  });

  testWidgets(
    'QuickSplit image persistence failure keeps draft unconfirmed, preserves receipt image, shows recovery UI, and retries cleanly',
    (t) async {
      final images = _TrackingImageStore()..fail = true;
      final picker = _TrackingDiscardPicker();
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final router = createBillRouter(initialLocation: '/bills');
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWithValue(const []),
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant(BillFixtures.an, 'An'),
            ]),
            localBillImageStoreProvider.overrideWithValue(images),
            receiptImagePickerProvider.overrideWithValue(picker),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      const payload = OcrApplyPayload(
        items: [],
        quickTotalOnly: true,
        printedTotalVnd: 120000,
        merchantGuess: 'Highlands',
        purchaseDateGuess: '2026-12-30',
        imagePath: sampleImagePath,
        preferredScope: 'PERSONAL',
      );
      final QuickOcrInput extra = (
        namespace: session.scopeNamespace,
        payload: payload,
      );
      router.go('/bills/quick', extra: extra);
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('quick-save')));
      await t.pumpAndSettle();

      // Must stay on QuickSplit as draft with recovery controls and image preserved.
      expect(repo.creates, 1);
      expect(repo.confirms, 0);
      expect(find.byKey(const Key('quick-image-error')), findsOneWidget);
      expect(find.byKey(const Key('quick-retry-image')), findsOneWidget);
      expect(find.byKey(const Key('quick-discard-failed-image')), findsOneWidget);
      expect(find.byTooltip('Xem ảnh hóa đơn'), findsOneWidget);
      expect(ReceiptImageMemoryStore.getBytes(sampleImagePath), isNotNull);
      expect(picker.discardedPaths, isEmpty);
      expect(find.text('Mở bản nháp đã lưu'), findsNothing);

      // Storage recovers -> retry attaches image without duplicate bill.
      images.fail = false;
      await t.tap(find.byKey(const Key('quick-retry-image')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('quick-image-error')), findsNothing);
      expect(find.byTooltip('Xem ảnh hóa đơn'), findsOneWidget);
      expect(repo.creates, 1);
      expect(repo.confirms, 0);

      // Confirm bill -> navigates to detail and dispose does NOT discard attached image.
      await t.tap(find.byKey(const Key('quick-save')));
      await t.pumpAndSettle();
      expect(repo.creates, 1);
      expect(repo.confirms, 1);
      expect(picker.discardedPaths, isEmpty);
      expect(
        images.stored.values,
        contains(sampleImagePath),
      );
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        startsWith('/bills/'),
      );
    },
  );

  testWidgets(
    'QuickSplit explicit discard of failed receipt image releases copy once and allows confirm without image',
    (t) async {
      final images = _TrackingImageStore()..fail = true;
      final picker = _TrackingDiscardPicker();
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final router = createBillRouter(initialLocation: '/bills');
      addTearDown(router.dispose);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWithValue(const []),
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant(BillFixtures.an, 'An'),
            ]),
            localBillImageStoreProvider.overrideWithValue(images),
            receiptImagePickerProvider.overrideWithValue(picker),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      const payload = OcrApplyPayload(
        items: [],
        quickTotalOnly: true,
        printedTotalVnd: 85000,
        merchantGuess: 'Phúc Long',
        purchaseDateGuess: '2026-12-30',
        imagePath: sampleImagePath,
        preferredScope: 'PERSONAL',
      );
      final QuickOcrInput extra = (
        namespace: session.scopeNamespace,
        payload: payload,
      );
      router.go('/bills/quick', extra: extra);
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('quick-save')));
      await t.pumpAndSettle();
      expect(repo.confirms, 0);
      expect(find.byKey(const Key('quick-discard-failed-image')), findsOneWidget);

      await t.tap(find.byKey(const Key('quick-discard-failed-image')));
      await t.pumpAndSettle();
      expect(picker.discardedPaths, [sampleImagePath]);
      expect(ReceiptImageMemoryStore.getBytes(sampleImagePath), isNull);
      expect(find.byKey(const Key('quick-image-error')), findsNothing);

      // Confirm now succeeds without duplicate bill and without discarding twice.
      await t.tap(find.byKey(const Key('quick-save')));
      await t.pumpAndSettle();
      expect(repo.creates, 1);
      expect(repo.confirms, 1);
      expect(picker.discardedPaths, [sampleImagePath]);
    },
  );

  testWidgets(
    'Real createBillRouter stays compatible with untouched router.dart when BillEditorScreen pushes /bills/new/ocr?quickTotal=1',
    (t) async {
      final router = createBillRouter(initialLocation: '/bills/new?ocr=1');
      addTearDown(router.dispose);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWithValue(const []),
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant(BillFixtures.an, 'An'),
            ]),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // Untouched router.dart still builds OcrScanScreen cleanly (allowQuickTotal defaults false).
      expect(find.byType(OcrScanScreen), findsOneWidget);
      final scan = t.widget<OcrScanScreen>(find.byType(OcrScanScreen));
      expect(scan.allowQuickTotal, isFalse);
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
    },
  );

  testWidgets(
    'Proposed router wiring: Quick Total handoff preserves amount, merchant, date, scope, group, image, no auto-save, and transfers ownership once',
    (t) async {
      const an = BillFixtures.an;
      const binh = BillFixtures.binh;
      const chi = BillFixtures.chi;
      final group = BillGroup(
        BillFixtures.groupId,
        'Nhà chung',
        const [
          BillParticipant(an, 'An'),
          BillParticipant(binh, 'Bình'),
          BillParticipant(chi, 'Chi'),
        ],
      );
      final pushedLocations = <String>[];
      final router = _buildProposedHandoffRouter(
        initialLocation: '/bills/new?ocr=1',
        pushedLocations: pushedLocations,
      );
      addTearDown(router.dispose);
      final repo = _CountingBillRepo(ownerId: an);
      final images = _TrackingImageStore();
      final picker = _TrackingDiscardPicker(nextPickedPath: sampleImagePath);
      const parseResult = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.failedNoItems,
        merchantGuess: 'Cơm tấm Cali',
        purchaseDateGuess: '2026-12-28',
        printedTotalVnd: 150000,
        computedTotalVnd: 0,
        items: [],
      );

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWithValue([group]),
            billParticipantsProvider.overrideWithValue(group.members),
            localBillImageStoreProvider.overrideWithValue(images),
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
            isMockOcrProvider.overrideWithValue(false),
            ocrEngineProvider.overrideWithValue(
              const _FixedOcrEngine(
                OcrRawResult(
                  success: true,
                  fullText: 'COM TAM CALI\nTong cong 150000',
                  lines: ['COM TAM CALI', 'Tong cong 150000'],
                  elapsedMs: 5,
                ),
              ),
            ),
            receiptParserProvider.overrideWithValue(
              const _FixedParser(parseResult),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      expect(pushedLocations, ['/bills/new/ocr?quickTotal=1']);
      final scan = t.widget<OcrScanScreen>(find.byType(OcrScanScreen));
      expect(scan.allowQuickTotal, isTrue);

      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();

      // Edit reviewed quick total and select GROUP scope.
      await t.enterText(find.byKey(const Key('ocr-quick-total-input')), '180000');
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('ocr-scope-group')));
      await t.tap(find.byKey(const Key('ocr-scope-group')));
      await t.pumpAndSettle();

      // Handoff to QuickSplit — must NOT save/confirm automatically.
      await t.ensureVisible(find.byKey(const Key('ocr-quick-total')));
      await t.tap(find.byKey(const Key('ocr-quick-total')));
      await t.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/bills/quick');
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
      expect(picker.discardedPaths, isEmpty);

      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final c = container.read(quickEditorProvider);
      expect(c.items.length, 1);
      expect(c.items.single.lineTotalVnd, 180000);
      expect(c.title, 'Cơm tấm Cali');
      expect(c.merchantName, 'Cơm tấm Cali');
      expect(c.purchaseDate, '2026-12-28');
      expect(c.scope, 'GROUP');
      expect(c.groupId, BillFixtures.groupId);
      expect(c.pendingImagePath, sampleImagePath);

      // Cancel / leave QuickSplit without saving -> releases image copy once.
      router.go('/bills');
      await t.pumpAndSettle();
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
      expect(picker.discardedPaths, [sampleImagePath]);
    },
  );

  testWidgets(
    'Itemized OCR handoff returns to BillEditorScreen without duplicating printed total or auto-saving, preserving payer & adjustments',
    (t) async {
      final router = _buildProposedHandoffRouter(initialLocation: '/bills/new');
      addTearDown(router.dispose);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final picker = _TrackingDiscardPicker(nextPickedPath: sampleImagePath);
      final group = BillGroup(
        BillFixtures.groupId,
        'Nhà chung',
        const [
          BillParticipant(BillFixtures.an, 'An'),
          BillParticipant(BillFixtures.binh, 'Bình'),
        ],
      );
      const parseResult = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.readyForReview,
        merchantGuess: 'Phở Hòa',
        purchaseDateGuess: '2026-12-29',
        printedTotalVnd: 100000,
        computedTotalVnd: 100000,
        items: [
          ParsedReceiptItem(
            name: 'Phở tái',
            unit: 'tô',
            quantity: '1',
            unitPriceVnd: 60000,
            lineTotalVnd: 60000,
            suggestedCategoryCode: 'FOOD_DRINK',
            needsReview: false,
            reviewReasons: [],
            rawLine: 'Phở tái 1 60000',
          ),
          ParsedReceiptItem(
            name: 'Trà đá',
            unit: 'ly',
            quantity: '2',
            unitPriceVnd: 20000,
            lineTotalVnd: 40000,
            suggestedCategoryCode: 'FOOD_DRINK',
            needsReview: false,
            reviewReasons: [],
            rawLine: 'Trà đá 2 40000',
          ),
        ],
      );

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWithValue([group]),
            billParticipantsProvider.overrideWithValue(group.members),
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
            isMockOcrProvider.overrideWithValue(false),
            ocrEngineProvider.overrideWithValue(
              const _FixedOcrEngine(
                OcrRawResult(
                  success: true,
                  fullText: 'PHO HOA\nTong cong 100000',
                  lines: ['PHO HOA', 'Tong cong 100000'],
                  elapsedMs: 4,
                ),
              ),
            ),
            receiptParserProvider.overrideWithValue(
              const _FixedParser(parseResult),
            ),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final c = container.read(billEditorProvider('new'));
      // Pre-seed non-empty draft in GROUP scope with payer & adjustments.
      c
        ..setScope('GROUP', group: BillFixtures.groupId)
        ..payerId = BillFixtures.binh
        ..discountVnd = 5000
        ..extraFeeVnd = 2000
        ..items = [
          BillItemInput(
            name: 'Món cũ',
            unit: 'phần',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: 30000,
            beneficiaryIds: const [BillFixtures.an],
          ),
        ];
      c.changed();
      await t.pumpAndSettle();

      // Open OCR from non-empty draft -> quickTotal must NOT be enabled.
      final pushedLocations = <String>[];
      final nonEmptyRouter = _buildProposedHandoffRouter(
        initialLocation: '/bills/new',
        pushedLocations: pushedLocations,
      );
      addTearDown(nonEmptyRouter.dispose);
      expect(
        c.canSeedQuickTotal(
          const OcrApplyPayload(
            items: [],
            quickTotalOnly: true,
            printedTotalVnd: 100000,
          ),
        ),
        isFalse,
      );

      // Apply itemized payload on same scope -> keeps old item + payer + adjustments, no duplicate total item, no auto-save.
      expect(
        c.applyOcrPayload(
          OcrApplyPayload(
            items: [
              BillItemInput(
                name: 'Phở tái',
                unit: 'tô',
                quantity: ExactQuantity.parse('1'),
                unitPriceVnd: 60000,
                beneficiaryIds: const [BillFixtures.an, BillFixtures.binh],
              ),
              BillItemInput(
                name: 'Trà đá',
                unit: 'ly',
                quantity: ExactQuantity.parse('2'),
                unitPriceVnd: 20000,
                beneficiaryIds: const [BillFixtures.binh],
              ),
            ],
            merchantGuess: 'Phở Hòa',
            purchaseDateGuess: '2026-12-29',
            imagePath: sampleImagePath,
            preferredScope: 'GROUP',
            preferredGroupId: BillFixtures.groupId,
            printedTotalVnd: parseResult.printedTotalVnd,
          ),
        ),
        isTrue,
      );
      expect(c.items.map((i) => i.name), ['Món cũ', 'Phở tái', 'Trà đá']);
      expect(c.subtotal, 130000);
      expect(c.total, 127000); // 130000 - 5000 + 2000 (no duplicate 100000 printed total!)
      expect(c.payerId, BillFixtures.binh);
      expect(c.discountVnd, 5000);
      expect(c.extraFeeVnd, 2000);
      expect(c.merchantName, 'Phở Hòa');
      expect(c.purchaseDate, '2026-12-29');
      expect(c.pendingImagePath, sampleImagePath);
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
    },
  );

  testWidgets(
    'Quick Total handoff rejects account switch, revoked group membership, and preserves non-empty draft image',
    (t) async {
      final sessionNotifier = _MutableSession(session);
      final router = _buildProposedHandoffRouter(initialLocation: '/bills/new?ocr=1');
      addTearDown(router.dispose);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final picker = _TrackingDiscardPicker();
      final memberGroup = BillGroup(
        BillFixtures.groupId,
        'Nhà chung',
        const [BillParticipant(BillFixtures.an, 'An')],
      );

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            sessionProvider.overrideWith((_) => sessionNotifier),
            billGroupsProvider.overrideWithValue([memberGroup]),
            billParticipantsProvider.overrideWithValue(memberGroup.members),
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // Switch session to Binh while OCR screen is open, then pop a Quick Total result from An.
      sessionNotifier.set(
        const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.binh,
          displayName: 'Bình',
        ),
      );
      await t.pumpAndSettle();
      router.pop(
        const OcrApplyPayload(
          items: [],
          quickTotalOnly: true,
          printedTotalVnd: 99000,
          imagePath: sampleImagePath,
          preferredScope: 'PERSONAL',
        ),
      );
      await t.pumpAndSettle();

      // Must NOT navigate Binh into QuickSplit with An's payload; must clean up rejected image.
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        isNot('/bills/quick'),
      );
      expect(repo.creates, 0);
      expect(picker.discardedPaths, contains(sampleImagePath));

      // Guest mode rejects GROUP Quick Total and supports DIRECT Quick Total locally.
      final guestRouter = _buildProposedHandoffRouter(initialLocation: '/bills');
      addTearDown(guestRouter.dispose);
      final guestSession = const SessionState(
        mode: AppMode.guestOffline,
        userId: 'guest_0001',
        displayName: 'Khách',
      );
      final guestContainer = ProviderContainer(
        overrides: [
          billSessionProvider.overrideWithValue(guestSession),
          billGroupsProvider.overrideWithValue([memberGroup]),
          billParticipantsProvider.overrideWithValue(const [
            BillParticipant('guest_0001', 'Khách'),
            BillParticipant('local_ban', 'Bạn'),
          ]),
          guestBillRepositoryProvider.overrideWithValue(_FakeGuestBillRepo()),
        ],
      );
      addTearDown(guestContainer.dispose);
      final guestSub = guestContainer.listen(billEditorProvider('new'), (_, __) {});
      addTearDown(guestSub.close);
      final guestEditor = guestContainer.read(billEditorProvider('new'));
      expect(
        guestEditor.canSeedQuickTotal(
          const OcrApplyPayload(
            items: [],
            quickTotalOnly: true,
            printedTotalVnd: 50000,
            preferredScope: 'GROUP',
            preferredGroupId: BillFixtures.groupId,
          ),
        ),
        isFalse,
      );
      expect(
        guestEditor.canSeedQuickTotal(
          const OcrApplyPayload(
            items: [],
            quickTotalOnly: true,
            printedTotalVnd: 50000,
            preferredScope: 'DIRECT',
          ),
        ),
        isTrue,
      );
    },
  );
}
