# FE1 implementation plan
Goal: typed bill contracts, deterministic VND arithmetic and configurable fixtures for FE consumers.
Architecture: pure Dart domain in features/bills/domain, fixture repository in features/bills/data, shared wire enums, minimal HD02 core contracts. Exact integer scaled quantity avoids floating point and external dependencies.
- [x] Inspect HD01/02/03/05 and existing files (no tracked DP implementation exists).
- [x] Add typed enums, DTOs, data/meta envelope and validated create/update inputs.
- [x] Add BR-02 splitting and exact quantity multiplication, enforce PERSONAL ownership.
- [x] Extract H01 JSON from HD03; add H02, H05, coffee and configurable mock states.
- [x] Run flutter analyze and flutter test, repair findings and record actual results.
Review focus: duplicate normalized IDs; integer quantity products; stale versions; same-key replay; loading completion; uncertain mutation key retention.
The request example 0.33 * 10000 equals 3300 and must be accepted under GT-07; fractional rejection uses 0.3333 * 10001.

Final verification (2026-11-23): flutter analyze: No issues found, exit 0; flutter test: 11 tests passed, exit 0. Commands ran in src/mobile_app through a PowerShell flutter function forwarding arguments to the installed flutter_tools.snapshot because flutter.bat was waiting on the SDK cache lock. git diff --check: exit 0.
