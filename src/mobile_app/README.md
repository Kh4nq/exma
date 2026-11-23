# Exma FE1

Public entry: lib/features/bills/domain/bill_repository.dart. ExactQuantity uses scaled BigInt (four decimal places); all VND fields are int. Shared enums map explicitly to HD01 wire strings.

MockBillRepository supports success/loading/empty/error/uncertain/offline. Use completeLoading() to release pending calls; inject clock and fixtures for deterministic tests. Offline reads are marked stale; offline writes fail. Uncertain writes retain key and endpoint. Same-key replay returns the original snapshot and rejects changed payloads. This is a FE fixture double, not a backend implementation of permissions, claims or settlement history.

H01 is copied verbatim from HD03. H02/H05 preserve HD01 identities, titles and scopes; unspecified line details are illustrative. Coffee matches HD07 date and 60,000 VND personal consumption. docs/screen-map.md maps all 82 Prototype screens from the existing report. MR-01–MR-07 remain unimplemented.

At inspection lib and test contained no source and pubspec.yaml was absent. Minimal HD02 core contracts and the FE state widget were added; no DP source was overwritten.

Run flutter analyze and flutter test. On this Windows machine flutter.bat waits on its SDK cache lock, so verification also uses the equivalent direct invocation: C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot analyze (or test).

0.33 * 10000 = 3300 is an integer and is accepted under GT-07. Fractional rejection is tested with 0.3333 * 10001.
