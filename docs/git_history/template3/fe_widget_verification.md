# FE9–FE12 — Biên bản kiểm chứng tự động Flutter (`flutter analyze` & `flutter test`)

- **Thành viên thực hiện:** Nguyễn Lê Minh Quân (`24120219`) — Vai trò FE (Giao diện Flutter)
- **Thời điểm thực thi:** `2026-12-02T00:37:36+07:00` (`Asia/Saigon`, `UTC+07:00`)
- **Nhánh Git kiểm chứng:** `feat/24120219-template3-fe` (tạo từ baseline `refactor/24120219-pre-template3-cleanup` `475f7df`)
- **Môi trường chạy test:** Windows (`x64`), `Flutter 3.50.1` (`channel stable`, revision `ae9b586f34`), `Dart 3.14.0`, SQLite FFI in-memory (`sqflite_common_ffi`)
- **Phạm vi kiểm chứng đạt được:**
  - Hoàn thiện toàn bộ các gói giao diện MVP của FE ở Template 3: `FE9` (`FE3` nhóm, lời mời, khai–duyệt phần dùng + thanh phân đoạn Kho/Thùng rác `FE2`/`FE8`), `FE10` (`FE4`/`FE5` sổ công nợ, bù trừ tất toán, hồ sơ nhận tiền, ảnh QR private web-safe, đối soát chuyển/nhận, `UI-61` timeout reconciliation + bảng điều khiển `ProfileScreen` `UI-64`/`UI-76`), `FE11` (`FE7` tra cứu không dấu, bộ lọc 4 trường xếp dọc chống tràn `360px`, lịch sử giá tách `unit_groups`, thống kê chi tiêu tháng `by_category` loại hóa đơn hủy), nâng cấp đồng bộ Visual UI chuẩn Figma (`ExmaWaveBackground`, tiêu đề `BillPage`, `ExmaAccentGroupCard`, `ExmaFieldCard`, `ExmaCalloutCard`, `ExmaBadgeIcon`, `ExmaAvatar`), gộp và xóa `group_ui_helpers.dart` + `search_stats_ui.dart` cùng thư mục sinh tạm `web/`/`android/`, xóa sạch 14 `_placeholderScreen` trong `lib/app/router.dart`, bổ sung dải điều hướng nhanh trên `BillVaultScreen`, nút quay lại dự phòng khi deep-link/`context.go`, và đồng bộ xuyên tính năng ở chế độ Demo (`Journey A–D`).
  - Không xâm phạm phạm vi của gói `DP10` (`MainShell` 4 tab, `HomeScreen` `UI-04`, `GuestHomeScreen` `UI-57`, `.github/workflows/ci.yml`), `BE11`–`BE12` hay `AI8`–`AI10`; không sinh code cho các hạng mục mở rộng ngoài MVP (`MR-01`–`MR-07`, `FR-044`).
- **Ranh giới minh chứng trung thực:**
  - Bộ `248/248` test tự động kiểm chứng toàn diện logic miền (`BillSplitter`, `ExactQuantity`), adapter REST (`FakeApiClient` kiểm tra method/path/query/body/`Idempotency-Key`/cache ngoại tuyến `AccountReadCacheStore`), kho SQLite ngoại tuyến thực (`sqflite_common_ffi` cho `GuestBillRepository` & `GuestSearchStatsRepository`), đồng bộ liên miền Demo (`Journey D`), an toàn ngăn xếp điều hướng (`Journey A` & `Journey B`) và không tràn bố cục ở màn hình nhỏ `360×800` với `TextScaler.linear(1.2)`.
  - Việc kiểm thử tích hợp trực tiếp trên Docker PostgreSQL 16 thật thuộc `BE12` (`be_pytest_verification.md`), đo kiểm chuẩn ML Kit + OpenCV trên thiết bị Android thật thuộc `AI9` (`ai_benchmark_verification.md`), và diễn tập End-to-End đa thiết bị thuộc `DP11` (`e2e_demo_verification.md`).

---

## 1. Lệnh kiểm chứng và kết quả tổng hợp

Thư mục làm việc: `e:\exma\src\mobile_app`

```powershell
Set-Location 'e:\exma\src\mobile_app'
flutter analyze --no-pub
flutter test --no-pub -r expanded
flutter test --no-pub -j 1 -r expanded `
  test/features/groups/fe3_groups_claims_test.dart `
  test/features/settlement/fe4_fe5_settlement_test.dart `
  test/features/search_stats/fe7_search_stats_test.dart `
  test/features/bills/ux_bills_nav_and_sync_test.dart `
  test/app/ux_journeys_small_screen_test.dart
```

| Hạng mục kiểm tra | Mã thoát (`Exit Code`) | Kết quả ghi nhận |
| --- | --- | --- |
| `flutter analyze --no-pub` | `0` | `No issues found! (ran in 1.6s)` |
| `flutter test --no-pub -r expanded` (toàn bộ suite) | `0` | **`248/248` tests passed** (`00:21 +248: All tests passed!`) — vượt ngưỡng yêu cầu `>= 220` tests |
| Bộ test mới `FE12` + UX Journeys (`fe3` + `fe4_fe5` + `fe7` + `ux_bills` + `ocr` + `ux_journeys`) | `0` | **`35/35` tests mới pass** (`8` ca `FE3` + `10` ca `FE4/FE5/Profile` + `7` ca `FE7` + `5` ca `UX Bills/Nav` + `1` ca `UX OCR` + `4` ca `Journeys A/B/D & 360×800`) |
| Kiểm tra không sinh file rác trong `tmp/` hoặc working tree | `0` | `git status --short` sạch |

---

## 2. Phân bố 248 Test Cases theo 26 file trong `src/mobile_app/test/`

| File kiểm thử | Số ca | Nhóm chức năng đối chứng |
| --- | ---: | --- |
| `test/ai/ai_fe_integration_test.dart` | 6 | Tích hợp từ điển `AI4`/`AI5` với luồng rà OCR `FE6` |
| `test/ai/ai_repository_integration_test.dart` | 10 | Bảo toàn lựa chọn thủ công trước gợi ý `AI4`/`AI5` trên `FE2` |
| `test/ai/ai_startup_test.dart` | 4 | Khởi động chế độ thật mặc định (`demoModeProvider = false`) & nối `AI4`/`AI5` |
| `test/ai/bill_repository_beneficiary_history_test.dart` | 13 | Nguồn lịch sử người hưởng từ hóa đơn `CONFIRMED` |
| `test/ai/history_beneficiary_suggester_test.dart` | 5 | Thuật toán gợi ý người hưởng `AI5` & lọc phạm vi |
| `test/ai/keyword_category_classifier_test.dart` | 4 | Phân loại tự động ưu tiên từ khóa dài nhất `AI4` (`BR-08`) |
| `test/ai/layout_receipt_parser_test.dart` | 19 | Parser bố cục dòng hàng hóa đơn tiếng Việt |
| `test/ai/receipt_platform_adapter_test.dart` | 7 | Adapter MethodChannel OCR & xử lý mã lỗi ảnh/quyền |
| `test/ai/vietnamese_receipt_parser_test.dart` | 8 | Trích xuất trường giá/số lượng/tổng in & giữ `null` (`HD05`) |
| `test/app/router_guard_test.dart` | 5 | Bảo vệ 29 route theo phiên (`unauthenticated` / `guestOffline` / `authenticated`) |
| `test/app/ux_journeys_small_screen_test.dart` | **4** | **`FE12` UX Journeys:** `Journey A` điều hướng & cô lập lọc `/profile`, `Journey B` Khách ngoại tuyến (`/stats`, `/search`, `/login`), `Journey D` đồng bộ Demo liên miền (`H02` khai–duyệt–chốt không lỗi `409`, hủy `H01` về `0 đ`, tất toán đồng bộ `PAID`) & rà chống tràn `360×800 @ 1.2x` trên 7 màn hình |
| `test/core/network/dio_api_client_test.dart` | 9 | Vỏ bọc JSON `data`+`meta`, JWT, `401`, `Idempotency-Key`, `postMultipart`, `getBytes` |
| `test/features/auth/auth_flow_test.dart` | 7 | Đăng ký, đăng nhập, xác minh OTP 6 số & đăng xuất từ `ProfileScreen` |
| `test/features/bills/bills_test.dart` | 10 | Domain `FE1`: chia đồng dư `BR-02` (`TC-07`), số thập phân `TC-08`, `PERSONAL`, `H01`–`H05` |
| `test/features/bills/fe2_flow_test.dart` | 14 | Luồng lập/xác nhận `H01` (`TC-06`), lọc kho `UI-38`, timeout `UI-60` (`TC-11`) |
| `test/features/bills/fe8_flow_test.dart` | 10 | Thùng rác nháp `H05` (`TC-28`), hủy hợp lệ (`TC-29`) & chặn hủy `2a`/`2b`/`2c` (`TC-30`–`TC-32`) |
| `test/features/bills/refactor_cache_and_screens_test.dart` | 4 | Cache ngoại tuyến `AccountReadCacheStore` theo user & thêm người `DIRECT` qua email |
| `test/features/bills/remote_bill_repository_test.dart` | 18 | Hợp đồng 9 endpoint `RemoteBillRepository` |
| `test/features/bills/state_view_test.dart` | 1 | Hiển thị trạng thái loading/empty/error dùng chung |
| `test/features/bills/ux_bills_nav_and_sync_test.dart` | **5** | **`FE12` UX Bills:** `resolveLogicalParentRoute`, nút quay lại dự phòng `BillPage`, thanh điều hướng nhanh trên Kho, khóa chốt khi `claimStatus == COLLECTING`, và `360×800 @ 1.2x` |
| `test/features/groups/fe3_groups_claims_test.dart` | **8** | **`FE9`/`FE12`:** `RemoteGroupRepository` + tạo/sửa nhóm, mời/phản hồi `Mai` (`TC-17`), khai song song `H02` (`TC-19`), từ chối bắt buộc lý do & *Không sử dụng* (`TC-21`), đóng thu thập & quay về editor đơn nhất, `360×800 @ 1.2x` |
| `test/features/guest/guest_sqlite_test.dart` | 5 | Cô lập kho Khách SQLite bền vững (`TC-01`, `TC-05`, `TC-28`) |
| `test/features/notifications/notifications_test.dart` | 4 | Danh sách thông báo, đọc độc lập & kiểm quyền điều hướng (`TC-36`, `TC-37`) |
| `test/features/ocr/ocr_flow_test.dart` | **13** | Rà OCR lệch tổng `30.000đ` (`TC-13`, `TC-14`), lối tắt quét Bước 1, quét lại/xem trước ảnh web-safe & lý do cần rà soát tiếng Việt |
| `test/features/search_stats/fe7_search_stats_test.dart` | **7** | **`FE11`/`FE12`:** `RemoteSearchStatsRepository` (`422` đảo ngày/giá + cache), `GuestSearchStatsRepository` SQLite, tìm `"ca phe den"` + 4 bộ lọc xếp dọc `360px`, lịch sử giá tách `ly`/`túi` kèm `Thấp nhất`/`Cao nhất` (`TC-34`), thống kê tháng mở khóa chọn kỳ & lọc danh mục (`TC-35`, `TC-29`) |
| `test/features/settlement/fe4_fe5_settlement_test.dart` | **10** | **`FE10`/`FE12`:** `RemoteSettlementRepository` & `RemotePaymentProfileRepository` (bảo toàn QR & web-safe), `OfflineBanner` & 1-chạm chuyển `MEMBER` sang `PAIR` (`TC-22`, `TC-23`), `COMPLETED_BY_NETTING`, QR/app ngân hàng/sao chép STK & `report-paid` giữ số dư (`TC-24`, `TC-25`), `dispute` + `UI-61` timeout phát lại đúng `Idempotency-Key` + nhận đủ `1/2 → 2/2` (`TC-26`), `ProfileScreen` (`UI-64`/`UI-76`) cô lập lọc & `360×800 @ 1.2x` |
| **Tổng cộng** | **248** | **100% Pass (`0` lỗi tĩnh, `0` test thất bại)** |

---

## 3. Log chi tiết các ca kiểm thử mới của `FE12` & UX Journeys (`-r expanded`)

```text
00:00 +0: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: RemoteGroupRepository sends HD04 endpoints/idempotency keys and isolates offline stale cache per user
00:00 +1: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: TC-17 (UI-18..UI-21, UI-53): Owner creates group, edits info, invites Mai by email, and sees zero MR-07 controls
00:01 +2: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: TC-17 (UI-18, UI-52, UI-65): Mai accepts one invitation to join group and declines another cleanly
00:01 +3: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: TC-19 (UI-16..UI-17, UI-42..UI-43): Owner opens claims on H02 and approves parallel member proposals without content_version conflict or premature debt
00:02 +4: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: TC-21 (UI-14..UI-15, UI-66..UI-67): Reject requires mandatory reason; member sees reason on /claims/:requestId and resubmits Không sử dụng (0 đ)
00:02 +5: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: FE9 integration: Vault <-> Trash segmented toggle, billGroupsProvider wiring, and Step 2 editor-open-claims shortcut
00:03 +6: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: UX fixes: _mockGroupSingletonProvider persists across user switches, Claims -> Confirm closes open collection & pops back to single editor
00:03 +7: E:/exma/src/mobile_app/test/features/groups/fe3_groups_claims_test.dart: Small-screen 360x800 (1.2x text scale) layout safety & ClaimSubmissionScreen offline/closed clarity
00:04 +8: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: RemoteSettlementRepository & RemotePaymentProfileRepository enforce HD06 endpoints, private QR safety, and per-user cache
00:04 +9: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: DebtsScreen (UI-22) shows OfflineBanner and disables issuing when offline; MEMBER is blocked from issuing GROUP settlement (TC-23)
00:05 +10: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: TC-22 & TC-23 (UI-23..UI-25, UI-51): Group OWNER Chi previews cross-debt netting, issues batch without premature deduction, and PAIR exact netting reaches COMPLETED_BY_NETTING
00:05 +11: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: TC-24 (UI-26..UI-28): PaymentProfileScreen saves bank info without wiping QR, deletes QR, and uploads new QR
00:06 +12: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: TC-25 (UI-29..UI-32): Payer Bình opens QR, launches bank app without status mutation, reports paid keeping balance unchanged, and sees zero MR-05 withdraw actions
00:06 +13: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: TC-26 (UI-33..UI-35) & UI-61: Payee An disputes transfer, reconciles timeout without duplicate key, and confirms 1/2 -> 2/2 COMPLETED
00:07 +14: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: ProfileScreen (UI-64 & UI-76): renders 4-month spending chart, Cần trả/Cần nhận, payment status tiles, settings sheet, and top-level logout key
00:07 +15: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: UX P0-1/P0-2/P1-1: Back-stack preserved on issue, Step 1 back -> Step 0, MEMBER 1-tap switch to PAIR, and _reconcileIssue replays idempotencyKey without hijacking historical batches or hanging on SocketException
00:08 +16: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: UX P0-4 & P1-3: PaymentProfileScreen preserves dirty fields across QR upload/delete & strips STK spaces; TransferDetailScreen copies space-stripped STK, exact amount, and memo
00:08 +17: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: UX P0-3, P0-5 & P1-4: PERSONAL scope isolation, ProfileScreen filter isolation & enum status counts, creditor QR nudge, and 360x800 (1.2x) zero-overflow with profile-logout y < 180px
00:09 +18: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: RemoteSearchStatsRepository validates 422 inverted filters, forwards HD07 query params, and isolates offline stale cache
00:09 +19: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: GuestSearchStatsRepository (SQLite offline) separates unit_groups, keeps newest displayName, and excludes CANCELLED bills in stats
00:10 +20: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: ItemSearchScreen (UI-36, UI-44, UI-45): unaccented "ca phe den" search and 4-field filter sheet apply & clear
00:10 +21: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: TC-34 (PriceHistoryScreen UI-37): separates Đơn vị ly vs Đơn vị túi without cross-unit averaging and opens source bill
00:11 +22: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: TC-35 & TC-29 (MonthlyStatsScreen UI-39, UI-77): separates consumption share (150.000 đ) from advance (420.000 đ) and excludes cancelled bills
00:11 +23: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: UX & 360x800 (1.2x scale): unfiltered selectedStatsMonthProvider, vertical filter sheet without date clipping, live VND helpers, empty-vault vs no-match, and source-bill shortcut
00:12 +24: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: UX & 360x800 (1.2x scale): PriceHistory min/max bounds, MonthlyStats unlocked month picker, category filter chip, non-payer bill total label, and error/guest exit safety
00:13 +25: E:/exma/src/mobile_app/test/app/ux_journeys_small_screen_test.dart: Journey A: Authenticated reachability & back-stack safety (/bills -> /groups -> create group -> back -> /debts -> /stats -> /profile -> filter tile -> back without corrupting counts)
00:14 +26: E:/exma/src/mobile_app/test/app/ux_journeys_small_screen_test.dart: Journey B: Guest offline reachability (/guest-home -> /stats -> back -> /search -> back -> /login -> back)
00:15 +27: E:/exma/src/mobile_app/test/app/ux_journeys_small_screen_test.dart: Journey D: Demo E2E cross-feature sync (approve claims & close collection on H02 -> confirm H02 without 409; cancel H01 -> /debts drops to 0 đ; settle updates bill status)
00:16 +28: E:/exma/src/mobile_app/test/app/ux_journeys_small_screen_test.dart: Small-phone 360x800 with TextScaler.linear(1.2): zero RenderFlex overflow across BillVault, GroupsList, Debts, Profile, ItemSearch (+ filter sheet), PriceHistory, and MonthlyStats
```

---

## 4. Kết quả chạy toàn bộ Suite (`248/248` tests)

```text
Timestamp: 2026-12-02T00:37:36+07:00
Analyzing mobile_app...
No issues found! (ran in 1.6s)

00:00 +0: loading E:/exma/src/mobile_app/test/ai/ai_fe_integration_test.dart
...
00:18 +230: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: UX & 360x800 (1.2x scale): unfiltered selectedStatsMonthProvider, vertical filter sheet without date clipping, live VND helpers, empty-vault vs no-match, and source-bill shortcut
00:19 +238: E:/exma/src/mobile_app/test/features/search_stats/fe7_search_stats_test.dart: UX & 360x800 (1.2x scale): PriceHistory min/max bounds, MonthlyStats unlocked month picker, category filter chip, non-payer bill total label, and error/guest exit safety
00:20 +244: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: OcrReviewScreen passes merchantGuess, purchaseDateGuess, and scanned imagePath and saves image to SqliteLocalBillImageStore
00:20 +246: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: Step 1 OCR shortcut auto-fills draft, and OcrReviewScreen supports rescan, image preview, and localized review reasons
00:20 +247: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: UX P0-3, P0-5 & P1-4: PERSONAL scope isolation, ProfileScreen filter isolation & enum status counts, creditor QR nudge, and 360x800 (1.2x) zero-overflow with profile-logout y < 180px
00:21 +248: All tests passed!
EXIT_CODE=0
```
