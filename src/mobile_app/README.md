# Exma mobile — FE1 / FE2

Public entry: lib/features/bills/domain/bill_repository.dart. ExactQuantity uses scaled BigInt (four decimal places); all VND fields are int. Shared enums map explicitly to HD01 wire strings.

MockBillRepository supports success/loading/empty/error/uncertain/offline. Use completeLoading() to release pending calls; inject clock and fixtures for deterministic tests. Offline reads are marked stale; offline writes fail. Uncertain writes retain key and endpoint. Same-key replay returns the original snapshot and rejects changed payloads. This is a FE fixture double, not a backend implementation of permissions, claims or settlement history.

H01 is copied verbatim from HD03. H02/H05 preserve HD01 identities, titles and scopes; unspecified line details are illustrative. Coffee matches HD07 date and 60,000 VND personal consumption. docs/screen-map.md maps all 82 Prototype screens from the existing report. MR-01–MR-07 remain unimplemented.

At inspection lib and test contained no source and pubspec.yaml was absent. Minimal HD02 core contracts and the FE state widget were added; no DP source was overwritten.

Run flutter analyze and flutter test. On this Windows machine flutter.bat waits on its SDK cache lock, so verification also uses the equivalent direct invocation: C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot analyze (or test).

0.33 * 10000 = 3300 is an integer and is accepted under GT-07. Fractional rejection is tested with 0.3333 * 10001.


## FE2: manual bill flow

`lib/main.dart` is an explicitly labelled demo composition root. `BillsApp` uses Riverpod and GoRouter. Routes: `/home` redirects to `/bills`; `/bills/new`, `/bills/:id/edit`, `/bills/:id`, `/bills/trash` (FE8 placeholder). Theme follows cream #FAF9F0, olive #4A582C and pastel #ECF2C4 with 18px cards.

Override `billRepositoryProvider` with DP account/guest repositories, `billSessionProvider` with the active session, `billParticipantsProvider` with valid direct participants and `billGroupsProvider` with accessible groups and their current members. Unauthenticated sessions cannot save. Guest sessions cannot choose GROUP. No platform build scaffolding, account API transport or durable guest SQLite implementation is present in this checkout; those remain DP integration work. Claim approval and MR features remain outside FE2; the FE6 OCR scaffold is described below.

AI contracts are in `features/smart_ai/domain/suggestions.dart`, matching HD05. Override `categoryClassifierProvider` and `beneficiarySuggesterProvider` with AI4/AI5. Conservative stubs return UNCATEGORIZED/no history. Category edits are preserved; beneficiary suggestions are filtered to allowed IDs and only applied by explicit user action.

The editor validates line items with FE1 exact quantity, constrains PERSONAL to the owner, computes deterministic allocations and excludes the owner's own consumption from debt. It saves via create/update, uses the saved version to confirm, checks response totals and locks confirmed financial data. A UUIDv4 is retained for each uncertain mutation, including IDEMPOTENCY_IN_PROGRESS. UI-60 prevents editing/back navigation, reads online state before retrying confirm and replays the same original key/version. For a create whose ID is unknown after timeout, reconciliation replays the original create payload/key to retrieve the idempotent snapshot. Pending keys are held in the editor session; app restart recovery requires a DP durable mutation outbox.

Widget coverage: H01 via manual entry and all three allocations, PERSONAL/no debt, remainder, invalid items, missing beneficiaries, guest group guard, filters/date validation, all vault states, editing existing drafts, AI opt-in/manual overrides, uncertainty before/after commit and blocked confirmed editing. A phone-size render is written to `../../tmp/fe2-information.png` during widget tests.


## FE6: OCR review scaffold

Open **Quét hóa đơn** from FE2 step 2 (`/bills/:id/ocr`). UI-08 supports camera, gallery and manual fallback; the explicitly labelled mock demo also exposes six scenarios: all four HD05 fixtures plus raw permission/unreadable-image failures. UI-09 preserves null fields, displays discrepancy and review flags, and UI-10 validates edits using FE1 exact decimal arithmetic. Applying returns a typed list to FE2, appends rows and enters assignment without saving or confirming. Cancel/back leaves the old draft untouched.

Override `ocrEngineProvider`, `receiptParserProvider` and `receiptImagePickerProvider` for AI2/AI3 integration and tests. Set `isMockOcrProvider` false when real recognition is supplied. Interfaces are available under features/ocr/domain/ocr_contracts.dart and re-exported under features/smart_ai/domain/ocr.dart, matching HD05. ML Kit recognition is not implemented in this scaffold; picked images currently use the selected mock response. No image is uploaded.

FE6 tests cover mismatch repair, all fixture assets, null-field repair/exact VND validation, append/PERSONAL, cancellation isolation, camera/gallery permission/image errors, picker cancellation and existing group drafts. Details and actual verification results are in docs/FE6-plan.md.
