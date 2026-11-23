# FE6 OCR scaffold — implementation plan
Design: reuse FE2 cream/olive theme and cards. UI-08 picks a camera/library image or manual entry, UI-09 shows isolated OCR review and discrepancy, UI-10 edits a row using exact FE1 quantity arithmetic.
Architecture: canonical HD05 contracts under features/ocr/domain, re-exported through smart_ai/domain/ocr.dart. Root-bundled local fixtures drive a configurable MockOcrService; ImagePicker is injectable. OCR data never mutates the draft until explicit apply. FE2 awaits a typed list and appends valid rows atomically at step 2/UI-11, preserving existing financial/category/beneficiary data. No confirm/save repository calls occur during OCR.
- [x] Extract all four HD05 JSON fixtures exactly; add permission/unreadable mock errors.
- [x] Add interfaces, injectable picker and isolated review controller.
- [x] Implement scan/review/edit screens and FE2 navigation bridge.
- [x] Widget test discrepancy repair/apply, cancel isolation, null fields, errors/manual fallback and regression tests.
- [x] Run flutter analyze and flutter test, report actual results.
Scope: mock recognition/parser; no ML Kit/cloud processing. Actual picker plugin requires DP platform shell. Discrepancy is always visible; unresolved review flags or invalid/null fields block apply. No adjustment rows are synthesized.


## Verification — 2026-11-24
- `flutter analyze` in src/mobile_app: exit 0, No issues found (9.7s).
- `flutter test` in src/mobile_app: exit 0, 40 tests passed, including 14 FE6 tests and all 26 existing FE1/FE2 tests.
- On this Windows SDK, the commands use a PowerShell flutter function forwarding to `C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot`, avoiding the flutter.bat cache lock observed in prior tasks.
- `git diff --check`: exit 0.
- Inspected phone-size rendered UI-09 at ../../tmp/fe6-review.png; banner, flagged Water row, category labels and disabled apply action render without overflow.

## Files
Created: assets/ocr/hd05_1.json through hd05_4.json; features/ocr/domain/ocr_contracts.dart; features/ocr/data/mock_ocr_service.dart and receipt_image_picker.dart; features/ocr/application/ocr_providers.dart and ocr_review_controller.dart; features/ocr/presentation/ocr_scan_screen.dart, ocr_review_screen.dart and ocr_edit_line_screen.dart; features/smart_ai/domain/ocr.dart (type re-export); test/features/ocr/ocr_flow_test.dart; this plan.
Modified: app/router.dart; bills/application/bill_editor_controller.dart; bills/presentation/bill_editor_screen.dart; pubspec.yaml/lock; README.md.

## Decisions and integration
All paths above are relative to lib/ unless prefixed assets/, test/ or docs/. Provider overrides replace OcrEngine, ReceiptParser and ReceiptImagePicker with AI2/AI3/platform doubles. The canonical interfaces exactly match HD05, and no type is duplicated at the smart_ai compatibility entry point. Mock raw.fullText intentionally carries JSON for the mock parser; the real engine/parser pair must be injected together.

The four fixtures are unmodified DTO JSON extracted from HD05 (no HTTP envelope). Permission denial and unreadable-image scenarios are additional raw-engine errors, not replacements for fixture 4. The demo has a labelled scenario selector and sample button. Camera/library use image_picker, with cancellation, permission/plugin errors caught. Device recognition remains mocked; DP platform shell and AI ML Kit integration remain outside this scaffold.

OCR apply appends reviewed rows to existing draft items and moves to FE2 assignment step. It never calls create/update/confirm repository methods, never overwrites manually edited categories/beneficiaries on existing rows, and never changes metadata guesses automatically. PERSONAL rows are assigned only to the owner. Other scopes leave beneficiaries empty for explicit FE2 assignment. Cancellation/back discards OCR working data. Deleting an invalid row is allowed; remaining discrepancy stays visible and no adjustment is synthesized. A valid reviewed set may be explicitly applied while the printed-total warning remains, as HD05 does not require inventing or matching omitted receipt lines.

Fixed a pre-existing FE2 load guard that compared a stored draft scope/group to the blank editor defaults; owner and DRAFT checks remain. A group-draft OCR cancellation regression test verifies the corrected path.
