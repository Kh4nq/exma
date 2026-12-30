import 'dart:typed_data';

import 'package:exma_mobile/app/bills_app.dart';
import 'package:exma_mobile/app/router.dart';
import 'package:exma_mobile/core/storage/local_bill_image_store.dart';
import 'package:exma_mobile/core/storage/storage_providers.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/data/mock_bill_repository.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/bills/presentation/quick_split_screen.dart';
import 'package:exma_mobile/features/ocr/application/ocr_providers.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

  _TrackingDiscardPicker()
      : super(
          sourcePicker: _NoopPicker(),
        );

  @override
  Future<void> discardCopy(String path) async {
    discardedPaths.add(path);
  }
}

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
}
