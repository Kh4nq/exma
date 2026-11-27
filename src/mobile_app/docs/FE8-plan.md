# FE8 implementation plan — 2026-11-27
Goal: draft trash/restore (`UC-20` / `FR-045`) and conditional bill cancellation (`UC-21` / `FR-046`–`FR-047`) over the existing `BillRepository` (`MockBillRepository` + `RemoteBillRepository`).
Base: `main` synced with `origin/main` at `c1ac43c` (PR #7 merged); branched on `feat/24120219-fe8-trash-cancel`.
- [x] Add `billTrashListProvider` (`view: 'TRASH'`) and `BillTrashScreen` (`/bills/trash`) with loading/empty/error/stale-cache states, restore action, and `NetworkUncertainException` reconciliation retaining the original `Idempotency-Key` & `expected_version`.
- [x] Add `trashDraft` (with confirmation dialog) and `restoreDraft` actions on `BillDetailScreen`, plus `Hủy hóa đơn` entry point (for authenticated online owners) and cancelled audit display (`cancelReason`, `cancelledBy`, `cancelledAt`, `VOIDED` obligations, original total preserved).
- [x] Add `BillCancelController` + `BillCancelScreen` (`/bills/:id/cancel`) displaying `CancelPreviewDto` (`ownerStatsReductionVnd`, `voidedObligations`), mandatory reason validation, blocked branches (`2a` `BILL_LOCKED_IN_SETTLEMENT`, `2b` `BILL_HAS_PENDING_TRANSFER`, `2c` `BILL_HAS_CONFIRMED_RECEIPT` with strictly no `MR-01` refund flow), and timeout reconciliation retaining key/version/reason.
- [x] Wire `/bills/trash` and `/bills/:id/cancel` in `lib/app/router.dart`, update `docs/screen-map.md`, and add widget tests in `test/features/bills/fe8_flow_test.dart`.
- [x] Run `flutter analyze` and full `flutter test -r expanded`, then restore environment-only `pubspec.lock` drift.

## Verification ban đầu (trước sửa P2) — 2026-11-27
- `dart.exe flutter_tools.snapshot analyze` in `E:/exma/src/mobile_app/`: exit 0, `No issues found!` (`7.4s`).
- `dart.exe flutter_tools.snapshot test` in `E:/exma/src/mobile_app/`: exit 0, `100/100` tests passed (94 baseline + 6 FE8 widget tests in `test/features/bills/fe8_flow_test.dart`, using `MockBillRepository`/stub doubles).
- `git diff --check`: exit 0; restored environment-only `pubspec.lock` drift (`test_api 0.7.12` vs `0.7.14`).
- 3-way merge check against PR #8 (`origin/feature/24120063-dp3-auth`) via `git merge-file -p`: exit 0 (no conflicts in `lib/app/router.dart`).


## P2 regression fixes — 2026-11-27
- Cancel VERSION_CONFLICT ends the uncertain mutation, clears the stale snapshot and reloads online detail/preview while preserving an explanatory message. A changed version observed by GET takes the same recovery path. Ordinary submit conflicts also refresh preview.
- Trash/detail transitions clear pending state and invalidate vault/trash/detail providers on VERSION_CONFLICT, including a changed source version detected by GET. Reload states hide obsolete action versions. Other uncertain network failures retain the original key/version.
- Both screens use PopScope to block Back while a mutation is running or uncertain; exit buttons (and trash row navigation) are disabled while busy. Tests exercise Navigator.maybePop from a pushed route and verify same-key/version replay after a blocked exit.
- Added 12 permanent widget regressions to fe8_flow_test.dart: three cancel recovery cases; six restore/trash reconciliation cases for GET changes and replay 409s; three Back/busy/same-key cases. FE8 now has 18 cases; no probe file is present in test/.
- The ordinary-cancel regression was first run against the original implementation and failed with previewVersions [2] instead of [2, 3]. After the fix, all 18 FE8 tests and the full 112-test suite passed.

Final P2 verification:
- flutter analyze --no-pub: exit 0, No issues found (4.8s).
- flutter test --no-pub -r expanded: exit 0, all 112 tests passed.
- git diff --check: exit 0.
- core/network and pubspec.lock unchanged; review probe remains only in ignored tmp/, not in the permanent test suite.
