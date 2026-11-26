# RemoteBillRepository implementation plan — 2026-11-26
Goal: connect FE2 to the DP2 ApiClient through the existing BillRepository contract, without modifying core/network.
Base: origin/main 56a76ea, fetched before creating feat/24120219-fe2-remote-repo.
Architecture: thin typed adapter; ApiClient owns transport, response envelope unwrapping and exceptions. GET results use serverTime as fetchedAt, never stale. No retry, new key generation or exception wrapping. BillFilter.toJson supplies query parameters; input.toJson supplies create/update payloads.
Contract clarification: At branch creation HD03 section 4.4 omitted the list response shape; it now documents data.items and an empty-list response example. The user explicitly confirmed data.items as the list key in this session; decoding is strict and does not guess alternate keys. BillSummaryDto is currently an alias of BillDetail, so list entries use the existing complete DTO shape.
- [x] Add data/remote_bill_repository.dart implementing all 9 methods.
- [x] Add remoteBillRepositoryProvider using apiClientProvider; select only for authenticated non-demo sessions, preserve explicit overrides for demo/guest/widget tests.
- [x] Add FakeApiClient tests for all paths/methods/queries/payloads/keys, H01 decoding/serverTime, exact exception propagation and provider namespace guards.
- [x] Run flutter analyze, flutter test -r expanded and git diff --check; verify core/network unchanged.
No server integration test or actual authentication endpoint is required for this adapter. Keep main.dart demo composition unchanged.

Verification (2026-11-26):
- Targeted FakeApiClient/provider suite: 44 passed, exit 0.
- flutter analyze: No issues found (15.4s), exit 0.
- flutter test -r expanded: all 94 tests passed (50 existing + 44 new), exit 0.
- Commands ran in src/mobile_app using the PowerShell flutter function forwarding to C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot.
- The installed Flutter SDK resolves test_api 0.7.12 rather than the main branch lockfile's 0.7.14, and drops transitive listen. That environment-only lockfile drift was restored after verification; no dependency or DP2 network change is included in the patch.
- git diff --check and an unchanged-core/network check are required in the final inspection.
