import 'package:exma_mobile/core/storage/exma_local_db.dart';
import 'package:exma_mobile/features/bills/application/bill_editor_controller.dart';
import 'package:exma_mobile/features/bills/application/bill_providers.dart';
import 'package:exma_mobile/features/bills/domain/bill_repository.dart';
import 'package:exma_mobile/features/guest/data/guest_bill_repository.dart';
import 'package:exma_mobile/features/ocr/application/ocr_review_controller.dart';
import 'package:exma_mobile/features/smart_ai/receipt/vietnamese_receipt_parser.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'vietnamese_receipt_parser_test.dart' show rawText;

void main() {
  sqfliteFfiInit();
  for (final webRepository in [true, false]) {
    test(
        'OCR apply -> save -> vault stays DRAFT until explicit confirm (${webRepository ? 'Web guest repository' : 'SQLite guest repository'})',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final db = ExmaLocalDb(
          factory: databaseFactoryFfi, customPath: inMemoryDatabasePath);
      addTearDown(db.close);
      final BillRepository repo = webRepository
          ? container.read(webGuestBillRepositoryProvider)
          : GuestBillRepository(db);
      const session = SessionState(
          mode: AppMode.guestOffline,
          userId: ExmaLocalDb.defaultGuestId,
          displayName: 'Guest');
      final editor = BillEditorController(repo, session, [], []);
      addTearDown(editor.dispose);
      final review = OcrReviewController(const LayoutReceiptParser()
          .parse(rawText('Store\nTea 2 x 12000 24000\nTotal 24000')));
      addTearDown(review.dispose);
      editor.title = 'Save-only acceptance';
      expect(editor.applyOcrPayload(review.toApplyPayload()), isTrue);
      await editor.submit(confirm: false);
      expect(editor.error, isNull);
      expect(editor.saved?.status, BillStatus.draft);
      expect(editor.confirmed, isNull);
      final id = editor.saved!.id;
      expect((await repo.getBillDetail(id)).data.status, BillStatus.draft);
      expect((await repo.listBills(const BillFilterQuery())).data.single.status,
          BillStatus.draft);
      await editor.submit(confirm: true);
      expect(editor.error, isNull);
      expect(editor.confirmed?.status, BillStatus.confirmed);
      expect((await repo.listBills(const BillFilterQuery())).data.single.status,
          BillStatus.confirmed);
    });
  }
}
