# FE8 — Biên bản kiểm chứng tích hợp

Ngày: 27/11/2026 (Asia/Saigon).

- Nhánh: `docs/24120219-rp1-final`, baseline gốc `c1ac43c`, tài liệu đã có tại `435dc4d`; bổ sung code FE8 và 18 widget test từ bản cất riêng.
- Phạm vi: FE8 trash/restore/cancel; sửa VERSION_CONFLICT và khóa Back khi busy/uncertain; đồng bộ báo cáo, AI log và sơ đồ. Không sửa `lib/core/network/` của DP2.
- Chưa kiểm chứng: server BE, DB concurrency, SQLite khách qua restart và ML Kit thật. Các ca khách offline dùng mock repository, không phải SQLite.

## Lệnh và kết quả

Thư mục chạy: `E:/exma/src/mobile_app/`. Dùng Dart gọi Flutter snapshot do flutter.bat/cache SDK; lượt đầu trong sandbox không mở được lockfile SDK, lượt chạy có quyền truy cập SDK bên dưới hoàn thành thành công.

```powershell
& C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot analyze --no-pub
& C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot test --no-pub -r expanded
```

- Analyze: exit **0**, `No issues found! (ran in 5.5s)`.
- Test: exit **0**, **112/112 pass**, 0 fail (kết thúc `00:16 +112: All tests passed!`).
- Phân bố: FE1 11 + FE2 15 + FE6 14 + FE8 18 + DP1 3 + DP2 7 + RemoteBillRepository/provider 44 = **112**.
- FE8 có 6 ca luồng ban đầu và 12 ca hồi quy P2; test timeout/xung đột giữ key/version, tải lại preview và chặn rời màn.

## Kiểm tra tài liệu và phạm vi

- `git diff --check`: exit 0.
- Pandoc Markdown/MathML: không cảnh báo; liên kết local hợp lệ.
- Báo cáo đủ 82 UI, 47 FR; sơ đồ giữ đủ 29 route, hai PNG đã được xuất lại và xem kiểm tra.
- AI log gồm 20 mục, sáu cột, gộp các lượt thuần Git/PR vào đầu ra liên quan.
- `lib/core/network/` và `pubspec.lock` không đổi; không có tmp/probe được track.

## Expanded output

```text
00:00 +0: loading E:/exma/src/mobile_app/test/app/router_guard_test.dart
00:00 +0: E:/exma/src/mobile_app/test/app/router_guard_test.dart: unauthenticated redirects protected routes to /login
00:00 +1: E:/exma/src/mobile_app/test/app/router_guard_test.dart: guestOffline allows bills/search/stats and blocks account-only routes
00:00 +2: E:/exma/src/mobile_app/test/app/router_guard_test.dart: authenticated allows protected routes and redirects /login to /bills
00:00 +3: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: GET attaches JWT and parses data + meta envelope
00:00 +4: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: POST and DELETE attach Idempotency-Key
00:00 +5: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: timeout on mutating request throws NetworkUncertainException without retry
00:00 +6: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: 401 invokes onUnauthorized and throws parsed ApiError
00:00 +7: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: postMultipart uploads file and getBytes returns binary payload
00:00 +8: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: BR-02: Bình advances, An receives remainder, sum preserved
00:00 +9: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: BR-02: Bình advances, An receives remainder, sum preserved
00:00 +10: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: malformed 200 envelope throws ApiError(INVALID_RESPONSE)
00:00 +11: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: split validates IDs, normalizes ASCII and permits zero
00:00 +12: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: exact decimal accepts all integer products, rejects fractional VND
00:00 +13: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: H01 round trip preserves authoritative data and meta exactly
00:00 +14: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: wire money rejects double and enum rejects unknown values
00:00 +15: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: PERSONAL accepts only owner, draft empty defaults, confirm requires exact owner
00:00 +16: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: fixtures cover H02, H05 and same-day coffee
00:00 +17: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: mock success, empty, error, offline and controlled loading
00:00 +18: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: uncertain retains mutation key and endpoint for retry
00:00 +19: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: mock update version, content version, confirm, trash/restore and filters
00:00 +20: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +21: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +22: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +23: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +24: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +25: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +26: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +27: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +28: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +29: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +30: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +31: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +32: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +33: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +34: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +35: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +36: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +37: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +38: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +39: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +40: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +41: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +42: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +43: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +44: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +45: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +46: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +47: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +48: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +49: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +50: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +51: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +52: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +53: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +54: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +55: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +56: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +57: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +58: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +59: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +60: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +61: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +62: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +63: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +64: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +65: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +66: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:02 +67: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:02 +68: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:03 +69: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:03 +70: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:03 +71: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:04 +72: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:05 +73: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:05 +74: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:05 +75: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:05 +76: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: missing price/quantity remain blank, block apply and must be repaired
00:05 +77: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: missing price/quantity remain blank, block apply and must be repaired
00:06 +78: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:06 +79: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:06 +80: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:06 +81: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:07 +82: E:/exma/src/mobile_app/test/features/bills/fe8_flow_test.dart: trash-list exits uncertain and reloads after changed GET version
00:07 +83: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: mock imageUnreadable allows manual fallback without draft mutation
00:07 +84: E:/exma/src/mobile_app/test/features/bills/fe8_flow_test.dart: trash-list exits uncertain and reloads after 409 on replay
00:07 +85: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: PERSONAL locks owner selection and confirms without debt
00:07 +86: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: PERSONAL locks owner selection and confirms without debt
00:08 +87: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: PERSONAL locks owner selection and confirms without debt
00:08 +88: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: native picker camera_access_denied is caught and can fall back to manual
00:08 +89: E:/exma/src/mobile_app/test/features/bills/fe8_flow_test.dart: detail-trash exits uncertain and reloads after changed GET version
00:08 +90: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:08 +91: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:09 +92: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:09 +93: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:09 +94: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: existing GROUP draft loads and OCR cancellation preserves persisted snapshot
00:09 +95: E:/exma/src/mobile_app/test/features/bills/fe8_flow_test.dart: detail-trash blocks Back and exit while busy/uncertain, then replays original key
00:09 +96: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:09 +97: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:10 +98: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:10 +99: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:10 +100: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:10 +101: E:/exma/src/mobile_app/test/features/bills/fe8_flow_test.dart: detail-restore blocks Back and exit while busy/uncertain, then replays original key
00:10 +102: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout after commit: UI60 reconciles without a new key
00:11 +103: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: guest cannot select GROUP and no other beneficiaries can be selected
00:12 +104: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: AI suggestions are opt-in; manual category survives name edits
00:13 +105: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: vault filters dates/group/person/payment and navigates to locked H01
00:14 +106: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: vault empty, loading, error and retry states
00:14 +107: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: edit draft loads existing values and preserves id/version on update
00:14 +108: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: unassigned item blocks confirm and switching PERSONAL assigns owner only
00:15 +109: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: invalid date range keeps filter open and does not submit query
00:15 +110: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: confirmed bill edit route is refused and cannot overwrite as a new bill
00:15 +111: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: render information screen at phone width without overflow
00:16 +112: All tests passed!
```
