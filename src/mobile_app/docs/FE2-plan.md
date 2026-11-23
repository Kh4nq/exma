# FE2 implementation plan — 2026-11-24
Goal: manual bill creation, review, confirmation, vault and locked financial details using FE1 contracts.
Design: cream #FAF9F0, olive #4A582C, pastel #ECF2C4, white cards with 18px radii. Left-aligned labels, clear Vietnamese currency, persistent step number and footer action. Repository-driven state separates draft editing from transport.
Architecture: Riverpod injected BillRepository/session/participants/AI; GoRouter routes /home, /bills, /bills/new, /bills/:id/edit, /bills/:id and placeholder trash. No DP or AI implementation exists at inspection. Main is an explicitly labelled demo, not account connectivity or persistent guest storage.
- [x] Add session + AI interfaces/stubs and dependency providers; add app theme/router/demo bootstrap.
- [x] Implement draft controller with exact FE1 arithmetic, scope enforcement, immutable request snapshots, stable UUID keys, save/update and uncertain result reconciliation.
- [x] Implement vault/filter, information, items/category/beneficiaries, review, uncertainty and read-only details.
- [x] Widget-test H01 full interaction, remainder, PERSONAL, validation, timeout before/after commit, loading/error/empty, filters and guest scope guard.
- [x] flutter analyze + flutter test; inspect layout render and record actual outputs.
No MR features; OCR review remains FE6. AI suggestion never applies beneficiaries automatically; category manual choice persists. Network uncertainty retains the original operation payload/version/key and prevents edits until reconciled.


## Verification — 2026-11-24

In `E:/exma/src/mobile_app/`:
- `flutter analyze`: exit 0, No issues found (11.1s).
- `flutter test`: exit 0, 26 tests passed (15 FE2 widget tests + 11 FE1 tests).
- Commands use a PowerShell `flutter` function invoking the installed `C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot` with the original arguments, bypassing the Windows flutter.bat SDK lock seen during FE1.
- `git diff --check`: exit 0.
- Phone layout rendered at 480 × 1100 and inspected against the supplied UI-05 image. Test screenshots require explicitly loaded fonts; device builds include Material Icons through uses-material-design.

## File manifest

Created:
- lib/main.dart — labelled demo composition root and dependency overrides.
- lib/app/bills_app.dart — MaterialApp.router.
- lib/app/router.dart — FE2 routes plus FE8 trash placeholder.
- lib/app/theme.dart — ExMa theme.
- lib/features/bills/application/bill_providers.dart — session/repository/participants/groups/AI and query providers.
- lib/features/bills/application/bill_editor_controller.dart — editing, splitting, create/update, confirm, immutable request snapshots and uncertainty reconciliation.
- lib/features/bills/presentation/bill_vault_screen.dart — vault, dates/group/person/payment filters, loading/empty/error/offline states.
- lib/features/bills/presentation/bill_editor_screen.dart — information, items and review steps, UI-60.
- lib/features/bills/presentation/bill_item_dialog.dart — validation, category and beneficiary picker/suggestions.
- lib/features/bills/presentation/bill_detail_screen.dart — read-only confirmed details and guarded draft edit entry.
- lib/features/bills/presentation/bill_widgets.dart — page/cards, labels and amount rows.
- lib/features/smart_ai/domain/suggestions.dart — HD05 AI4/AI5 interfaces and conservative stubs.
- lib/shared/vnd_format.dart — integer Vietnamese VND formatter.
- test/features/bills/fe2_flow_test.dart — 15 widget tests.
- docs/FE2-plan.md — design, plan, verification and file manifest.

Modified:
- pubspec.yaml — Riverpod 2.6, GoRouter 14, UUID 4 and Material Icons configuration.
- pubspec.lock — resolved dependencies.
- README.md — FE2 integration and limitations.

No FE1 core/domain implementation was overwritten.
