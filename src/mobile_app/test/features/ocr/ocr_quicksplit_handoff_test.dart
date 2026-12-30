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
import 'package:exma_mobile/features/ocr/presentation/ocr_review_screen.dart';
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
  Uint8List? nextPickedBytes;
  ReceiptImageSelection? _testLastSelection;

  _TrackingDiscardPicker({this.nextPickedPath, this.nextPickedBytes})
      : super(
          sourcePicker: _NoopPicker(),
        );

  @override
  ReceiptImageSelection? get lastSelection => _testLastSelection;

  @override
  Future<String?> pickImage(ImageSource source) async {
    final path = nextPickedPath;
    if (path == null) {
      _testLastSelection = null;
      return null;
    }
    if (nextPickedBytes != null) {
      ReceiptImageMemoryStore.registerPickedBytes(path, nextPickedBytes!);
    }
    _testLastSelection = (originalPath: path, ocrPath: path, corrected: false);
    return path;
  }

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

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

GoRouter _buildGuardedProposedRouter({
  required ProviderContainer container,
  String initialLocation = '/bills',
  List<String>? pushedLocations,
}) {
  final refreshNotifier = _RouterRefreshNotifier();
  final sub = container.listen<SessionState>(
    billSessionProvider,
    (_, __) => refreshNotifier.notify(),
  );
  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    redirect: (_, state) =>
        guardRoute(container.read(billSessionProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => const Scaffold(body: Text('Login')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const Scaffold(body: Text('Home')),
      ),
      GoRoute(
        path: '/guest-home',
        builder: (_, __) => const Scaffold(body: Text('Guest Home')),
      ),
      GoRoute(
        path: '/guest-require-login',
        builder: (_, __) => const Scaffold(body: Text('Guest Require Login')),
      ),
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
        path: '/bills/:id/edit',
        builder: (_, s) => BillEditorScreen(draftId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/bills/:id',
        builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(() {
    sub.close();
    refreshNotifier.dispose();
  });
  return router;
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
          path: '/bills/:id/claims',
          builder: (_, __) => const Scaffold(body: Text('Claims')),
        ),
        GoRoute(
          path: '/bills/:id/edit',
          builder: (_, s) =>
              BillEditorScreen(draftId: s.pathParameters['id']!),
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
  bool rejectUpdate = false;

  @override
  Future<BillDetailDto> updateDraft(
    String billId,
    UpdateBillInput input, {
    required String idempotencyKey,
  }) {
    if (rejectUpdate) throw StateError('Update failed');
    return super.updateDraft(billId, input, idempotencyKey: idempotencyKey);
  }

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
    ReceiptImageMemoryStore.activateSession(
      '${session.mode.name}:${session.userId}',
    );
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
    'Production router rejects a bare Quick Total URL and existing draft OCR',
    (t) async {
      final router = createBillRouter(initialLocation: '/bills/new/ocr?quickTotal=1', session: session);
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

      // A URL alone is not an editor handoff.
      expect(find.byType(OcrScanScreen), findsOneWidget);
      final scan = t.widget<OcrScanScreen>(find.byType(OcrScanScreen));
      expect(scan.allowQuickTotal, isFalse);
      const CorrectionScope? scope = null;
      router.go('/bills/existing/ocr?quickTotal=1',
          extra: (memoryScope: scope, allowBatch: true));
      await t.pumpAndSettle();
      final existing = t.widget<OcrScanScreen>(find.byType(OcrScanScreen));
      expect(existing.allowQuickTotal, isFalse);
      expect(existing.allowBatch, isFalse);
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
    },
  );

  for (final confirm in [false, true]) {
    testWidgets(
      'Production navigation: Quick Total handoff then ${confirm ? "confirm" : "cancel"}',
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
        final router = createBillRouter(
          initialLocation: '/bills/new?ocr=1',
          session: session,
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

        final scan = t.widget<OcrScanScreen>(find.byType(OcrScanScreen));
        expect(scan.allowQuickTotal, isTrue);

        await t.tap(find.text('Chọn từ thư viện'));
        await t.pumpAndSettle();

        expect(find.byType(OcrReviewScreen), findsOneWidget);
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

        if (confirm) {
          await t.tap(find.byKey(const Key('quick-save')));
          await t.pumpAndSettle();
          expect(repo.creates, 1);
          expect(repo.confirms, 1);
          expect(images.attachCalls, 1);
          expect(picker.discardedPaths, isEmpty);
          expect(find.byType(BillDetailScreen), findsOneWidget);
          expect(find.byType(QuickSplitScreen), findsNothing);
          return;
        }

        // Cancel / leave QuickSplit without saving -> releases image copy once.
        router.go('/bills');
        await t.pumpAndSettle();
        expect(repo.creates, 0);
        expect(repo.confirms, 0);
        expect(picker.discardedPaths, [sampleImagePath]);
      },
    );
  }

  testWidgets(
    'Controller applyOcrPayload appends itemized rows without duplicating printed total or auto-saving, preserving payer & adjustments',
    (t) async {
      final router = createBillRouter(initialLocation: '/bills/new', session: session);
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
      await t.tap(find.byKey(const Key('step0-scan-receipt')));
      await t.pumpAndSettle();
      expect(t.widget<OcrScanScreen>(find.byType(OcrScanScreen)).allowQuickTotal,
          isFalse);
      router.pop();
      await t.pumpAndSettle();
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
    'Quick Total handoff rejects account switch and guest GROUP scope, and allows guest DIRECT locally',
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

  testWidgets(
    'QuickSplit Back after image attach failure shows exit dialog: Stay keeps draft & image, Retry attaches without duplicate bill, Discard & Exit releases once keeping draft',
    (t) async {
      final images = _TrackingImageStore()..fail = true;
      final picker = _TrackingDiscardPicker();
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final router = _buildProposedHandoffRouter(initialLocation: '/bills');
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

      final QuickOcrInput extra = (
        namespace: session.scopeNamespace,
        payload: const OcrApplyPayload(
          items: [],
          quickTotalOnly: true,
          printedTotalVnd: 95000,
          merchantGuess: 'Katinat',
          purchaseDateGuess: '2026-12-30',
          imagePath: sampleImagePath,
          preferredScope: 'PERSONAL',
        ),
      );
      router.push('/bills/quick', extra: extra);
      await t.pumpAndSettle();

      // Save fails image persistence -> draft created, not confirmed.
      await t.tap(find.byKey(const Key('quick-save')));
      await t.pumpAndSettle();
      expect(repo.creates, 1);
      expect(repo.confirms, 0);
      expect(find.byKey(const Key('quick-image-error')), findsOneWidget);

      // System back / PopScope must NOT silently pop or discard image.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('quick-unattached-image-dialog')),
        findsOneWidget,
      );
      expect(picker.discardedPaths, isEmpty);

      // Option 1: Stay keeps draft & image on QuickSplit.
      await t.tap(find.byKey(const Key('quick-image-stay')));
      await t.pumpAndSettle();
      expect(find.byType(QuickSplitScreen), findsOneWidget);
      expect(ReceiptImageMemoryStore.getBytes(sampleImagePath), isNotNull);
      expect(picker.discardedPaths, isEmpty);

      // Option 2: Retry from dialog while still failing keeps image & no duplicate bill.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('quick-image-dialog-retry')));
      await t.pumpAndSettle();
      expect(repo.creates, 1);
      expect(repo.confirms, 0);
      expect(find.byKey(const Key('quick-image-error')), findsOneWidget);
      expect(picker.discardedPaths, isEmpty);

      // Option 3: Explicit Discard & Exit releases image copy EXACTLY ONCE and keeps draft.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('quick-unattached-image-dialog')),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('quick-image-discard-and-exit')));
      await t.pumpAndSettle();
      expect(find.byType(QuickSplitScreen), findsNothing);
      expect(find.text('Vault'), findsOneWidget);
      expect(repo.creates, 1);
      expect(repo.confirms, 0);
      expect(picker.discardedPaths, [sampleImagePath]);
      expect(ReceiptImageMemoryStore.getBytes(sampleImagePath), isNull);
    },
  );

  testWidgets(
    'BillEditor Back after image attach failure suppresses draft-saved SnackBar and shows Stay/Retry/Discard & Exit dialog keeping draft',
    (t) async {
      final images = _TrackingImageStore()..fail = true;
      final picker = _TrackingDiscardPicker();
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final router = _buildProposedHandoffRouter(initialLocation: '/bills');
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

      router.push('/bills/new');
      await t.pumpAndSettle();
      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final c = container.read(billEditorProvider('new'));
      c
        ..title = 'Hóa đơn lỗi ảnh'
        ..items = [
          BillItemInput(
            name: 'Cà phê',
            unit: 'ly',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: 45000,
            beneficiaryIds: const [BillFixtures.an],
          ),
        ]
        ..pendingImagePath = sampleImagePath;
      c.changed();
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('save-draft')));
      await t.pumpAndSettle();
      expect(repo.creates, 1);
      expect(c.saved, isNotNull);
      expect(c.imageError, isNotNull);
      expect(find.text('Đã lưu bản nháp'), findsNothing);

      // Back shows unattached-image dialog instead of exiting silently.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('bill-unattached-image-dialog')),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('bill-image-stay')));
      await t.pumpAndSettle();
      expect(find.byType(BillEditorScreen), findsOneWidget);
      expect(picker.discardedPaths, isEmpty);

      // Retry from dialog while failing does not create duplicate draft.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('bill-image-dialog-retry')));
      await t.pumpAndSettle();
      expect(repo.creates, 1);
      expect(picker.discardedPaths, isEmpty);
      expect(c.imageError, isNotNull);

      // Explicit discard & exit releases image exactly once and preserves draft.
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('bill-image-discard-and-exit')));
      await t.pumpAndSettle();
      expect(find.byType(BillEditorScreen), findsNothing);
      expect(find.text('Vault'), findsOneWidget);
      expect(repo.creates, 1);
      expect(picker.discardedPaths, [sampleImagePath]);
      expect(ReceiptImageMemoryStore.getBytes(sampleImagePath), isNull);
    },
  );

  group('Image discard after editing a saved draft', () {
    for (final quick in [true, false]) {
      final prefix = quick ? 'quick' : 'bill';
      for (final action in [
        'save',
        'discard',
        'cancel',
        'failure',
        'offline',
        'relogin',
        if (quick) 'full editor',
      ]) {
        testWidgets('$prefix protects edits on $action', (t) async {
          final images = _TrackingImageStore()..fail = true;
          final picker = _TrackingDiscardPicker();
          final repo = _CountingBillRepo(ownerId: BillFixtures.an);
          final auth =
              SessionNotifier(InMemoryTokenStore(), initialState: session);
          final router = _buildProposedHandoffRouter();
          addTearDown(router.dispose);
          await t.pumpWidget(ProviderScope(
            overrides: [
              billRouterProvider.overrideWithValue(router),
              billRepositoryProvider.overrideWithValue(repo),
              sessionProvider.overrideWith((_) => auth),
              billGroupsProvider.overrideWithValue(const []),
              billParticipantsProvider.overrideWithValue(const [
                BillParticipant(BillFixtures.an, 'An'),
              ]),
              localBillImageStoreProvider.overrideWithValue(images),
              receiptImagePickerProvider.overrideWithValue(picker),
            ],
            child: const BillsApp(),
          ));
          await t.pumpAndSettle();
          final container =
              ProviderScope.containerOf(t.element(find.byType(BillsApp)));
          Future<void> tap(String key) async {
            final button = find.byKey(Key(key));
            await t.ensureVisible(button);
            await t.tap(button);
            await t.pumpAndSettle();
          }

          final BillEditorController c;
          if (quick) {
            final QuickOcrInput input = (
              namespace: session.scopeNamespace,
              payload: const OcrApplyPayload(
                items: [],
                quickTotalOnly: true,
                printedTotalVnd: 95000,
                merchantGuess: 'Katinat',
                imagePath: sampleImagePath,
                preferredScope: 'PERSONAL',
              ),
            );
            router.push('/bills/quick', extra: input);
            await t.pumpAndSettle();
            c = container.read(quickEditorProvider);
            await tap('quick-save');
          } else {
            router.push('/bills/new');
            await t.pumpAndSettle();
            c = container.read(billEditorProvider('new'));
            c
              ..title = 'Katinat'
              ..items = [
                BillItemInput(
                  name: 'Coffee',
                  unit: 'cup',
                  quantity: ExactQuantity.parse('1'),
                  unitPriceVnd: 95000,
                  beneficiaryIds: const [BillFixtures.an],
                ),
              ]
              ..pendingImagePath = sampleImagePath;
            c.changed();
            await t.pumpAndSettle();
            await tap('save-draft');
          }
          final id = c.saved!.id;
          final original = c.saved!.title;
          expect(c.imageError, isNotNull);
          expect(c.hasUnsavedChanges, isFalse);
          const attached = 'private/previous.jpg';
          c.attachedImagePath = attached;
          images.stored[(session.scopeNamespace, id)] = attached;
          final field = find.byKey(Key(quick ? 'quick-amount' : 'bill-title'));
          await t.ensureVisible(field);
          await t.enterText(field, quick ? '123000' : 'Updated bill');
          await t.pumpAndSettle();
          expect(c.hasUnsavedChanges, isTrue);

          Future<void> requestExit() async {
            await t.binding.handlePopRoute();
            await t.pumpAndSettle();
            await tap('$prefix-image-discard-and-exit');
            expect(
                find.byKey(const Key('pending-edits-dialog')), findsOneWidget);
            expect(c.pendingImagePath, sampleImagePath);
            expect(picker.discardedPaths, isEmpty);
          }

          if (action == 'full editor') {
            await tap('quick-discard-failed-image');
            expect(picker.discardedPaths, [sampleImagePath]);
            await tap('quick-full-editor');
            await tap('pending-edits-stay');
            expect(c.hasUnsavedChanges, isTrue);
            await tap('quick-full-editor');
            await tap('pending-edits-save');
            expect(find.byType(BillEditorScreen), findsOneWidget);
            expect((await repo.getBillDetail(id)).data.totalAmountVnd, 123000);
            expect(repo.creates, 1);
            expect(repo.confirms, 0);
            expect(picker.discardedPaths, [sampleImagePath]);
            return;
          }
          await requestExit();
          if (action == 'relogin') {
            await auth.logout();
            await auth.setAuthenticated(
              userId: BillFixtures.an,
              displayName: 'An',
              email: 'an@example.invalid',
              accessToken: 'new-session',
            );
            await t.pumpAndSettle();
            expect(c.disposed, isTrue);
            await tap('pending-edits-save');
            final fresh = quick
                ? container.read(quickEditorProvider)
                : container.read(billEditorProvider('new'));
            expect(fresh.pendingImagePath, isNull);
            expect(fresh.saved, isNull);
            expect(fresh.items, isEmpty);
            expect(find.text('Vault'), findsNothing);
            final stored = (await repo.getBillDetail(id)).data;
            expect(stored.title, original);
            expect(stored.totalAmountVnd, 95000);
            expect(repo.creates, 1);
            expect(repo.confirms, 0);
            return;
          }
          if (action == 'offline') {
            repo.state = MockBillState.offline;
            await tap('pending-edits-save');
            expect(c.uncertain, isNotNull);
            expect(c.hasUnsavedChanges, isTrue);
            expect(c.pendingImagePath, sampleImagePath);
            expect(picker.discardedPaths, isEmpty);
            repo.state = MockBillState.success;
            images.fail = false;
            if (quick) {
              await tap('quick-save');
            } else {
              await t.tap(find.text('Kiểm tra trạng thái'));
              await t.pumpAndSettle();
            }
            expect(c.uncertain, isNull);
            expect(c.hasUnsavedChanges, isFalse);
            expect(c.pendingImagePath, sampleImagePath);
            await t.binding.handlePopRoute();
            await t.pumpAndSettle();
            await tap('$prefix-image-discard-and-exit');
          } else if (action == 'cancel' || action == 'failure') {
            if (action == 'cancel') {
              await tap('pending-edits-stay');
            } else {
              repo.rejectUpdate = true;
              await tap('pending-edits-save');
              expect(c.error, isNotNull);
              repo.rejectUpdate = false;
            }
            expect(c.disposed, isFalse);
            expect(c.saved!.id, id);
            expect(c.hasUnsavedChanges, isTrue);
            expect(c.pendingImagePath, sampleImagePath);
            expect(picker.discardedPaths, isEmpty);
            await requestExit();
          }
          images.fail = false;
          final discard = action == 'discard';
          if (action != 'offline') {
            await tap(discard ? 'pending-edits-discard' : 'pending-edits-save');
          }
          expect(find.text('Vault'), findsOneWidget);
          expect(picker.discardedPaths, [sampleImagePath]);
          expect(images.stored[(session.scopeNamespace, id)], attached);
          expect(images.attachCalls, 1);
          expect(repo.creates, 1);
          expect(repo.confirms, 0);
          final stored = (await repo.getBillDetail(id)).data;
          expect(stored.id, id);
          expect(stored.title, quick || discard ? original : 'Updated bill');
          expect(stored.totalAmountVnd, quick && !discard ? 123000 : 95000);
        });
      }
    }
  });

  group('Pending attachment across draft reload', () {
    const attached = 'private/already_attached.jpg';
    final group = BillGroup(BillFixtures.groupId, 'Group', const [
      BillParticipant(BillFixtures.an, 'An'),
    ]);
    late _TrackingImageStore images;
    late _CountingBillRepo repo;

    setUp(() {
      images = _TrackingImageStore()..fail = true;
      repo = _CountingBillRepo(ownerId: BillFixtures.an);
    });

    Future<String> saveWithFailedImage(BillEditorController c) async {
      c.setScope('GROUP', group: group.id);
      c
        ..title = 'Receipt'
        ..items = [
          BillItemInput(
            name: 'Coffee',
            unit: 'cup',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: 45000,
            beneficiaryIds: const [BillFixtures.an],
          ),
        ]
        ..pendingImagePath = sampleImagePath;
      await c.submit(confirm: false);
      expect(c.imageError, isNotNull);
      expect(repo.creates, 1);
      return c.saved!.id;
    }

    testWidgets('Back after returning from claims protects the pending photo',
        (t) async {
      final picker = _TrackingDiscardPicker();
      final router = _buildProposedHandoffRouter();
      addTearDown(router.dispose);
      await t.pumpWidget(ProviderScope(
        overrides: [
          billRouterProvider.overrideWithValue(router),
          billRepositoryProvider.overrideWithValue(repo),
          billSessionProvider.overrideWithValue(session),
          billGroupsProvider.overrideWithValue([group]),
          billParticipantsProvider.overrideWithValue(group.members),
          localBillImageStoreProvider.overrideWithValue(images),
          receiptImagePickerProvider.overrideWithValue(picker),
        ],
        child: const BillsApp(),
      ));
      await t.pumpAndSettle();
      router.push('/bills/new');
      await t.pumpAndSettle();
      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final c = container.read(billEditorProvider('new'));
      final id = await saveWithFailedImage(c);
      final failure = c.imageError;
      images.stored[(session.scopeNamespace, id)] = attached;
      c.step = 1;
      c.changed();
      await t.pumpAndSettle();
      final claims = find.byKey(const Key('editor-open-claims'));
      await t.ensureVisible(claims);
      await t.tap(claims);
      await t.pumpAndSettle();
      expect(find.text('Claims'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(c.loadFailed, isFalse);
      expect(c.saved!.id, id);
      expect(c.attachedImagePath, attached);
      expect(c.pendingImagePath, sampleImagePath);
      expect(c.imageError, failure);
      final dialog = find.byKey(const Key('bill-unattached-image-dialog'));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(dialog, findsOneWidget);
      await t.tap(find.byKey(const Key('bill-image-stay')));
      await t.pumpAndSettle();
      expect(picker.discardedPaths, isEmpty);

      repo.state = MockBillState.offline;
      await c.load(id);
      await t.pumpAndSettle();
      expect(c.loadFailed, isTrue);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(dialog, findsOneWidget);
      await t.tap(find.byKey(const Key('bill-image-discard-and-exit')));
      await t.pumpAndSettle();
      expect(picker.discardedPaths, [sampleImagePath]);
      expect(images.stored[(session.scopeNamespace, id)], attached);
      expect(repo.creates, 1);
      expect(repo.confirms, 0);
    });

    test('failed reload then successful reload keeps retry on the same draft',
        () async {
      final c = BillEditorController(repo, session, group.members, [group],
          imageStore: images);
      addTearDown(c.dispose);
      final id = await saveWithFailedImage(c);
      final failure = c.imageError;
      repo.state = MockBillState.offline;
      await c.load(id);
      expect(c.loadFailed, isTrue);
      expect(c.imageError, failure);
      expect(c.pendingImagePath, sampleImagePath);
      repo.state = MockBillState.success;
      await c.load(id);
      expect(c.loadFailed, isFalse);
      expect(c.error, isNull);
      expect(c.imageError, failure);
      expect(c.attachedImagePath, isNull);
      images.fail = false;
      expect(await c.retryAttachImage(), isTrue);
      expect(c.pendingImagePath, isNull);
      expect(c.imageError, isNull);
      expect(images.stored[(session.scopeNamespace, id)], sampleImagePath);
      expect(repo.creates, 1);
      expect(repo.confirms, 0);
    });

    test('switching drafts cannot transfer a failed attachment', () async {
      final c = BillEditorController(repo, session, group.members, [group],
          imageStore: images);
      addTearDown(c.dispose);
      final first = await saveWithFailedImage(c);
      final other = await repo.createDraft(c.input, idempotencyKey: 'other');
      expect(other.id, isNot(first));
      await c.load(other.id);
      expect(c.saved!.id, other.id);
      expect(c.imageError, isNull);
      expect(c.pendingImagePath, isNull);
      expect(await c.retryAttachImage(), isFalse);
      expect(images.attachCalls, 1);
    });

    test('a synchronous logout and relogin expires pending recovery', () async {
      final auth = _MutableSession(session);
      final container = ProviderContainer(overrides: [
        sessionProvider.overrideWith((_) => auth),
        billRepositoryProvider.overrideWithValue(repo),
        billGroupsProvider.overrideWithValue([group]),
        billParticipantsProvider.overrideWithValue(group.members),
        localBillImageStoreProvider.overrideWithValue(images),
      ]);
      addTearDown(container.dispose);
      final provider = billEditorProvider('new');
      final sub = container.listen(provider, (_, __) {});
      addTearDown(sub.close);
      final c = container.read(provider);
      await saveWithFailedImage(c);
      auth.set(const SessionState(mode: AppMode.unauthenticated));
      auth.set(session);
      expect(container.read(provider).pendingImagePath, isNull);
      expect(await c.retryAttachImage(), isFalse);
      expect(images.attachCalls, 1);
    });
  });

  testWidgets(
    'Replacing pending OCR image via itemized re-scan releases old pending image once, keeps attached image, and clears stale imageError',
    (t) async {
      const oldPending = 'private/old_pending.jpg';
      const attached = 'private/already_attached.jpg';
      const newPending = 'private/new_pending.jpg';
      ReceiptImageMemoryStore.registerPickedBytes(oldPending, fakeJpeg);
      ReceiptImageMemoryStore.registerPickedBytes(attached, fakeJpeg);
      ReceiptImageMemoryStore.registerPickedBytes(newPending, fakeJpeg);

      final picker = _TrackingDiscardPicker(
        nextPickedPath: newPending,
        nextPickedBytes: fakeJpeg,
      );
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final router = _buildProposedHandoffRouter(initialLocation: '/bills/new');
      addTearDown(router.dispose);
      const parseResult = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.readyForReview,
        merchantGuess: 'Highlands Mới',
        purchaseDateGuess: '2026-12-30',
        printedTotalVnd: 55000,
        computedTotalVnd: 55000,
        items: [
          ParsedReceiptItem(
            name: 'Trà sen vàng',
            unit: 'ly',
            quantity: '1',
            unitPriceVnd: 55000,
            lineTotalVnd: 55000,
            suggestedCategoryCode: 'FOOD_DRINK',
            needsReview: false,
            reviewReasons: [],
            rawLine: 'Trà sen vàng 1 55000',
          ),
        ],
      );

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
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
            isMockOcrProvider.overrideWithValue(false),
            ocrEngineProvider.overrideWithValue(
              const _FixedOcrEngine(
                OcrRawResult(
                  success: true,
                  fullText: 'Trà sen vàng 55000',
                  lines: ['Trà sen vàng 55000'],
                  elapsedMs: 3,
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
      c
        ..pendingImagePath = oldPending
        ..attachedImagePath = attached
        ..imageError = 'Lỗi lưu ảnh cũ';
      c.changed();
      await t.pumpAndSettle();

      await t.tap(find.byKey(const Key('step0-scan-receipt')));
      await t.pumpAndSettle();
      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('ocr-apply')));
      await t.tap(find.byKey(const Key('ocr-apply')));
      await t.pumpAndSettle();

      expect(c.pendingImagePath, newPending);
      expect(c.attachedImagePath, attached);
      expect(c.imageError, isNull);
      expect(picker.discardedPaths, [oldPending]);
      expect(ReceiptImageMemoryStore.getBytes(oldPending), isNull);
      expect(ReceiptImageMemoryStore.getBytes(attached), isNotNull);
      expect(ReceiptImageMemoryStore.getBytes(newPending), isNotNull);
    },
  );

  testWidgets(
    'Existing draft (/bills/:id/edit) disables Quick Total and itemized UI flow (OcrScanScreen -> OcrReviewScreen -> ocr-apply) preserves existing draft without auto-save',
    (t) async {
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final existing = await repo.createDraft(
        CreateBillInput(
          title: 'Nháp sẵn có',
          scope: 'PERSONAL',
          currencyCode: 'VND',
          purchaseDate: '2026-12-20',
          items: [
            BillItemInput(
              name: 'Bún bò',
              unit: 'tô',
              quantity: ExactQuantity.parse('1'),
              unitPriceVnd: 50000,
              beneficiaryIds: const [BillFixtures.an],
            ),
          ],
        ),
        idempotencyKey: 'seed-existing',
      );
      repo.creates = 0;

      final pushedLocations = <String>[];
      final picker = _TrackingDiscardPicker(nextPickedPath: sampleImagePath);
      final router = _buildProposedHandoffRouter(
        initialLocation: '/bills/${existing.id}/edit',
        pushedLocations: pushedLocations,
      );
      addTearDown(router.dispose);
      const parseResult = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.readyForReview,
        merchantGuess: 'Quán Chè',
        purchaseDateGuess: '2026-12-29',
        printedTotalVnd: 25000,
        computedTotalVnd: 25000,
        items: [
          ParsedReceiptItem(
            name: 'Chè thái',
            unit: 'ly',
            quantity: '1',
            unitPriceVnd: 25000,
            lineTotalVnd: 25000,
            suggestedCategoryCode: 'FOOD_DRINK',
            needsReview: false,
            reviewReasons: [],
            rawLine: 'Chè thái 1 25000',
          ),
        ],
      );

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
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
            isMockOcrProvider.overrideWithValue(false),
            ocrEngineProvider.overrideWithValue(
              const _FixedOcrEngine(
                OcrRawResult(
                  success: true,
                  fullText: 'Chè thái 25000',
                  lines: ['Chè thái 25000'],
                  elapsedMs: 3,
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

      await t.tap(find.byKey(const Key('step0-scan-receipt')));
      await t.pumpAndSettle();
      expect(pushedLocations, ['/bills/${existing.id}/ocr']);
      final scan = t.widget<OcrScanScreen>(find.byType(OcrScanScreen));
      expect(scan.allowQuickTotal, isFalse);

      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('ocr-apply')));
      await t.tap(find.byKey(const Key('ocr-apply')));
      await t.pumpAndSettle();

      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      final c = container.read(billEditorProvider(existing.id));
      expect(c.items.map((i) => i.name), ['Bún bò', 'Chè thái']);
      expect(c.total, 75000);
      expect(c.merchantName, 'Quán Chè');
      expect(c.pendingImagePath, sampleImagePath);
      expect(repo.creates, 0);
      expect(repo.confirms, 0);
    },
  );

  testWidgets(
    'Authenticated group membership revoked while OCR is open rejects Quick Total handoff and releases image once',
    (t) async {
      final groupsProvider = StateProvider<List<BillGroup>>(
        (_) => [
          const BillGroup(
            BillFixtures.groupId,
            'Nhà chung',
            [
              BillParticipant(BillFixtures.an, 'An'),
              BillParticipant(BillFixtures.binh, 'Bình'),
            ],
          ),
        ],
      );
      final router = _buildProposedHandoffRouter(initialLocation: '/bills/new?ocr=1');
      addTearDown(router.dispose);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final picker = _TrackingDiscardPicker();

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            billSessionProvider.overrideWithValue(session),
            billGroupsProvider.overrideWith((ref) => ref.watch(groupsProvider)),
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant(BillFixtures.an, 'An'),
              BillParticipant(BillFixtures.binh, 'Bình'),
            ]),
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      final container = ProviderScope.containerOf(t.element(find.byType(BillsApp)));
      // Revoke membership while OCR screen is open.
      container.read(groupsProvider.notifier).state = const [];
      await t.pumpAndSettle();

      router.pop(
        const OcrApplyPayload(
          items: [],
          quickTotalOnly: true,
          printedTotalVnd: 120000,
          imagePath: sampleImagePath,
          preferredScope: 'GROUP',
          preferredGroupId: BillFixtures.groupId,
        ),
      );
      await t.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        isNot('/bills/quick'),
      );
      expect(repo.creates, 0);
      expect(picker.discardedPaths, [sampleImagePath]);
    },
  );

  testWidgets(
    'Production-like guarded router: A -> B account switch while OcrReviewScreen is open tears down OCR via refreshListenable and discards image once',
    (t) async {
      final sessionNotifier = _MutableSession(session);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final picker = _TrackingDiscardPicker(
        nextPickedPath: sampleImagePath,
        nextPickedBytes: fakeJpeg,
      );
      const parseResult = OcrParseResult(
        schemaVersion: '1.0.0',
        status: OcrParseStatus.failedNoItems,
        merchantGuess: 'Quán Cà Phê',
        purchaseDateGuess: '2026-12-30',
        printedTotalVnd: 77000,
        computedTotalVnd: 0,
        items: [],
      );
      final container = ProviderContainer(
        overrides: [
          billRepositoryProvider.overrideWithValue(repo),
          sessionProvider.overrideWith((_) => sessionNotifier),
          billGroupsProvider.overrideWithValue(const []),
          billParticipantsProvider.overrideWithValue(const [
            BillParticipant(BillFixtures.an, 'An'),
          ]),
          receiptImagePickerProvider.overrideWithValue(picker),
          receiptPhotoOcrSupportedProvider.overrideWithValue(true),
          isMockOcrProvider.overrideWithValue(false),
          ocrEngineProvider.overrideWithValue(
            const _FixedOcrEngine(
              OcrRawResult(
                success: true,
                fullText: 'QUAN CA PHE\nTong cong 77000',
                lines: ['QUAN CA PHE', 'Tong cong 77000'],
                elapsedMs: 4,
              ),
            ),
          ),
          receiptParserProvider.overrideWithValue(
            const _FixedParser(parseResult),
          ),
        ],
      );
      addTearDown(container.dispose);
      final router = _buildGuardedProposedRouter(
        container: container,
        initialLocation: '/bills/new?ocr=1',
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();

      // Drive real OcrScanScreen -> OcrReviewScreen so OcrScanScreen owns sampleImagePath.
      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      expect(find.byType(OcrReviewScreen), findsOneWidget);
      expect(picker.discardedPaths, isEmpty);

      // Switch A -> B while OcrReviewScreen is open under guarded refreshListenable router.
      sessionNotifier.set(
        const SessionState(
          mode: AppMode.authenticated,
          userId: BillFixtures.binh,
          displayName: 'Bình',
        ),
      );
      await t.pumpAndSettle();

      expect(find.byType(OcrReviewScreen), findsNothing);
      expect(find.byType(QuickSplitScreen), findsNothing);
      expect(repo.creates, 0);
      expect(picker.discardedPaths, [sampleImagePath]);
      expect(ReceiptImageMemoryStore.getBytes(sampleImagePath), isNull);
    },
  );

  testWidgets(
    'Production-like guarded router: A -> logout -> A invalidates stale OCR handoff in both BillEditor and QuickSplit',
    (t) async {
      final sessionNotifier = _MutableSession(session);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final picker = _TrackingDiscardPicker();
      final container = ProviderContainer(
        overrides: [
          billRepositoryProvider.overrideWithValue(repo),
          sessionProvider.overrideWith((_) => sessionNotifier),
          billGroupsProvider.overrideWithValue(const []),
          billParticipantsProvider.overrideWithValue(const [
            BillParticipant(BillFixtures.an, 'An'),
          ]),
          receiptImagePickerProvider.overrideWithValue(picker),
          receiptPhotoOcrSupportedProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);
      final router = _buildGuardedProposedRouter(
        container: container,
        initialLocation: '/bills/new?ocr=1',
      );
      addTearDown(router.dispose);

      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();

      // Same-user relogin A -> logout -> A while OCR screen is open on guarded router:
      // logout redirects away from /bills/new/ocr to /login, destroying OCR route;
      // logging back in as A lands on /home, never replaying into /bills/quick.
      sessionNotifier.set(const SessionState(mode: AppMode.unauthenticated));
      await t.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
      sessionNotifier.set(session);
      await t.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
      expect(repo.creates, 0);

      // Synchronous A -> logout -> A while QuickSplitScreen holds widget.ocr
      // must permanently invalidate widget.ocr so it does NOT replay.
      const quickImage = 'private/quick_relogin.jpg';
      ReceiptImageMemoryStore.registerPickedBytes(quickImage, fakeJpeg);
      final QuickOcrInput staleInput = (
        namespace: session.scopeNamespace,
        payload: const OcrApplyPayload(
          items: [],
          quickTotalOnly: true,
          printedTotalVnd: 66000,
          merchantGuess: 'Cũ',
          purchaseDateGuess: '2026-12-30',
          imagePath: quickImage,
          preferredScope: 'PERSONAL',
        ),
      );
      router.go('/bills/quick', extra: staleInput);
      await t.pumpAndSettle();
      expect(find.text('Tổng tiền từ hóa đơn'), findsOneWidget);

      sessionNotifier.set(const SessionState(mode: AppMode.unauthenticated));
      sessionNotifier.set(session);
      await t.pumpAndSettle();

      expect(find.text('Tổng tiền từ hóa đơn'), findsNothing);
      expect(repo.creates, 0);
    },
  );

  testWidgets(
    'BillEditor rejects stale OCR payload returned after synchronous A -> logout -> A without navigation or saving',
    (t) async {
      final sessionNotifier = _MutableSession(session);
      final router = _buildProposedHandoffRouter(initialLocation: '/bills/new?ocr=1');
      addTearDown(router.dispose);
      final repo = _CountingBillRepo(ownerId: BillFixtures.an);
      final picker = _TrackingDiscardPicker();

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            billRouterProvider.overrideWithValue(router),
            billRepositoryProvider.overrideWithValue(repo),
            sessionProvider.overrideWith((_) => sessionNotifier),
            billGroupsProvider.overrideWithValue(const []),
            billParticipantsProvider.overrideWithValue(const [
              BillParticipant(BillFixtures.an, 'An'),
            ]),
            receiptImagePickerProvider.overrideWithValue(picker),
            receiptPhotoOcrSupportedProvider.overrideWithValue(true),
          ],
          child: const BillsApp(),
        ),
      );
      await t.pumpAndSettle();

      // Synchronous relogin A -> logout -> A while OCR route is open.
      sessionNotifier.set(const SessionState(mode: AppMode.unauthenticated));
      sessionNotifier.set(session);
      await t.pumpAndSettle();

      router.pop(
        const OcrApplyPayload(
          items: [],
          quickTotalOnly: true,
          printedTotalVnd: 88000,
          imagePath: sampleImagePath,
          preferredScope: 'PERSONAL',
        ),
      );
      await t.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        isNot('/bills/quick'),
      );
      expect(repo.creates, 0);
      expect(picker.discardedPaths, [sampleImagePath]);
    },
  );
}
