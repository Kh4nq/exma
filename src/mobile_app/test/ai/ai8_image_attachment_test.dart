import 'dart:async';

import 'package:exma_mobile/core/storage/local_bill_image_store.dart';
import 'package:exma_mobile/core/session/session_state.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/data/bill_fixtures.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/ocr/data/receipt_image_memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/ocr/ocr_flow_test.dart' show SpyRepo;

class _Images implements LocalBillImageStore {
  bool fail = false;
  Future<void> Function()? onAttach;
  final paths = <(String, String), String>{};
  @override
  Future<void> attachImage(
      {required String scopeNamespace,
      required String billId,
      required String localFilePath}) async {
    if (onAttach != null) await onAttach!();
    if (fail) throw StateError('storage unavailable');
    paths[(scopeNamespace, billId)] = localFilePath;
  }

  @override
  Future<String?> getImagePath(
          {required String scopeNamespace, required String billId}) async =>
      paths[(scopeNamespace, billId)];
  @override
  Future<void> removeImage(
          {required String scopeNamespace, required String billId}) async =>
      paths.remove((scopeNamespace, billId));
}

void main() {
  const session = SessionState(
      mode: AppMode.authenticated, userId: BillFixtures.an, displayName: 'An');
  OcrApplyPayload payload() => OcrApplyPayload(
        merchantGuess: 'Scanned merchant',
        purchaseDateGuess: '2026-11-07',
        imagePath: 'private/original.jpg',
        items: [
          BillItemInput(
              name: 'Reviewed item',
              unit: 'cup',
              unitPriceVnd: 20000,
              quantity: ExactQuantity.parse('1'),
              categoryCode: ItemCategory.foodDrink)
        ],
      );

  test(
      'attachment failure preserves reviewed draft and retries without confirming',
      () async {
    final images = _Images()..fail = true;
    final repo = SpyRepo();
    final editor =
        BillEditorController(repo, session, [], [], imageStore: images);
    addTearDown(editor.dispose);
    editor.title = 'Reviewed draft';
    editor.merchantName = 'Manual merchant';
    editor.purchaseDate = '2026-12-01';
    editor.purchaseDateEdited = true;
    expect(editor.applyOcrPayload(payload()), isTrue);
    expect(editor.merchantName, 'Manual merchant');
    expect(editor.purchaseDate, '2026-12-01');
    await editor.submit(confirm: false);
    expect(editor.saved?.status, BillStatus.draft);
    expect(editor.pendingImagePath, 'private/original.jpg');
    expect(editor.attachedImagePath, isNull);
    expect(editor.imageError, isNotNull);
    expect(repo.confirms, 0);
    images.fail = false;
    await editor.submit(confirm: false);
    expect(editor.imageError, isNull);
    expect(editor.pendingImagePath, isNull);
    expect(images.paths[(session.scopeNamespace, editor.saved!.id)],
        'private/original.jpg');
    expect(repo.confirms, 0);
    final reopened =
        BillEditorController(repo, session, [], [], imageStore: images);
    addTearDown(reopened.dispose);
    await reopened.load(editor.saved!.id);
    expect(reopened.attachedImagePath, 'private/original.jpg');
    expect(
        await images.getImagePath(
            scopeNamespace: 'user:someone-else', billId: editor.saved!.id),
        isNull);
  });

  test('missing image store never falsely reports a durable attachment',
      () async {
    final editor = BillEditorController(SpyRepo(), session, [], []);
    addTearDown(editor.dispose);
    editor.title = 'Draft';
    editor.applyOcrPayload(payload());
    await editor.submit(confirm: false);
    expect(editor.pendingImagePath, 'private/original.jpg');
    expect(editor.attachedImagePath, isNull);
  });

  test(
      'submit(confirm: true) stops before confirming when image persistence fails, then retries without duplicate draft',
      () async {
    final images = _Images()..fail = true;
    final repo = SpyRepo();
    final editor =
        BillEditorController(repo, session, [], [], imageStore: images);
    addTearDown(editor.dispose);
    editor.title = 'Confirm with image';
    expect(editor.applyOcrPayload(payload()), isTrue);

    await editor.submit(confirm: true);
    expect(editor.saved, isNotNull);
    expect(editor.saved!.status, BillStatus.draft);
    expect(editor.confirmed, isNull);
    expect(repo.creates, 1);
    expect(repo.confirms, 0);
    expect(editor.pendingImagePath, 'private/original.jpg');
    expect(editor.attachedImagePath, isNull);
    expect(editor.imageError, isNotNull);

    // Storage recovers -> retry confirm attaches image without creating a duplicate bill.
    images.fail = false;
    await editor.submit(confirm: true);
    expect(repo.creates, 1);
    expect(repo.confirms, 1);
    expect(editor.confirmed, isNotNull);
    expect(editor.imageError, isNull);
    expect(editor.pendingImagePath, isNull);
    expect(editor.attachedImagePath, 'private/original.jpg');
    expect(
      images.paths[(session.scopeNamespace, editor.saved!.id)],
      'private/original.jpg',
    );
  });

  test(
      'account switch during await attachImage does not mutate ReceiptImageMemoryStore or controller state',
      () async {
    ReceiptImageMemoryStore.clearForTest();
    addTearDown(ReceiptImageMemoryStore.clearForTest);
    final attachStarted = Completer<void>();
    final attachGate = Completer<void>();
    final images = _Images()
      ..onAttach = () async {
        if (!attachStarted.isCompleted) attachStarted.complete();
        await attachGate.future;
      };
    var liveSession = session;
    final repo = SpyRepo();
    final editor = BillEditorController(
      repo,
      session,
      [],
      [],
      currentSession: () => liveSession,
      imageStore: images,
    );
    addTearDown(editor.dispose);
    editor.title = 'Race draft';
    expect(editor.applyOcrPayload(payload()), isTrue);

    final pendingSubmit = editor.submit(confirm: false);
    await attachStarted.future;

    // Switch account while attachImage is suspended.
    liveSession = const SessionState(
      mode: AppMode.authenticated,
      userId: BillFixtures.binh,
      displayName: 'Bình',
    );
    attachGate.complete();
    await pendingSubmit;

    expect(
      ReceiptImageMemoryStore.getBillImagePath(
        session.scopeNamespace,
        editor.saved!.id,
      ),
      isNull,
    );
    expect(editor.attachedImagePath, isNull);
    expect(repo.confirms, 0);
  });
}
