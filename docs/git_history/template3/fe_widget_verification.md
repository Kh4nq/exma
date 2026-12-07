# FE9–FE12 — Biên bản kiểm chứng tự động Flutter (`flutter analyze` & `flutter test`)

- **Thành viên thực hiện:** Nguyễn Lê Minh Quân (`24120219`) — Vai trò FE (Giao diện Flutter)
- **Thời điểm thực thi:** `2026-12-06T15:01:41+07:00` (`Asia/Saigon`, `UTC+07:00`)
- **Nhánh Git kiểm chứng:** `feat/24120219-template3-fe` (đã hợp nhất `origin/main` `0a46a2f` gồm `DP9`, `DP10`, `BE11`–`BE12`, `AI8` vào nhánh FE)
- **Môi trường chạy test:** Windows (`x64`), `Flutter 3.50.1` (`channel stable`, revision `ae9b586f34`), `Dart 3.14.0`, SQLite FFI in-memory (`sqflite_common_ffi`)
- **Phạm vi kiểm chứng đạt được:**
  - Hoàn thiện toàn bộ các gói giao diện MVP của FE ở Template 3: `FE9` (`FE3` nhóm, lời mời, khai–duyệt phần dùng + thanh phân đoạn Kho/Thùng rác `FE2`/`FE8`), `FE10` (`FE4`/`FE5` sổ công nợ, bù trừ tất toán, hồ sơ nhận tiền, ảnh QR private web-safe, đối soát chuyển/nhận, `UI-61` timeout reconciliation + bảng điều khiển `ProfileScreen` `UI-64`/`UI-76`), `FE11` (`FE7` tra cứu không dấu, bộ lọc 4 trường xếp dọc chống tràn `360px`, lịch sử giá tách `unit_groups`, thống kê chi tiêu tháng `by_category` loại hóa đơn hủy), nâng cấp đồng bộ Visual UI chuẩn Figma (`ExmaWaveBackground`, tiêu đề `BillPage`, `ExmaAccentGroupCard`, `ExmaFieldCard`, `ExmaCalloutCard`, `ExmaBadgeIcon`, `ExmaAvatar`), gộp và xóa `group_ui_helpers.dart` + `search_stats_ui.dart`, xóa sạch 14 `_placeholderScreen` trong `lib/app/router.dart`, bổ sung dải điều hướng nhanh trên `BillVaultScreen`, nút quay lại dự phòng khi deep-link/`ShellRoute`, và đồng bộ xuyên tính năng ở chế độ Demo (`Journey A–D`).
  - Hợp nhất hài hòa với `DP10` (`MainShell` 4 tab trong `ShellRoute`, `HomeScreen` `UI-04`, `GuestHomeScreen` `UI-57`, `.github/workflows/ci.yml`), `DP9` (`android/`/`web/`), `BE11`–`BE12` và `AI8` (`CorrectingReceiptImagePicker`, `ReceiptImageScreen`, `ocr-view-original`/`ocr-retake`, `aiPlatformOverrides`, an toàn nền tảng Web khi chưa có `sqflite`); giữ nguyên hợp đồng từng thành viên và không sinh code cho các hạng mục mở rộng ngoài MVP (`MR-01`–`MR-07`, `FR-044`).
- **Ranh giới minh chứng trung thực:**
  - Bộ `278/278` test tự động sau hợp nhất (`248/248` baseline FE trước hợp nhất + các ca bổ sung của `DP10`/`AI8`/`BE` client) kiểm chứng toàn diện logic miền (`BillSplitter`, `ExactQuantity`), adapter REST (`FakeApiClient` kiểm tra method/path/query/body/`Idempotency-Key`/cache ngoại tuyến `AccountReadCacheStore`), kho SQLite ngoại tuyến thực (`sqflite_common_ffi` cho `GuestBillRepository` & `GuestSearchStatsRepository`), luồng `MainShell`/`HomeScreen`/`GuestHomeScreen` (`DP10`), `ReceiptImageScreen`/gắn ảnh (`AI8`), đồng bộ liên miền Demo (`Journey D`), an toàn ngăn xếp điều hướng (`Journey A` & `Journey B`) và không tràn bố cục ở màn hình nhỏ `360×800` với `TextScaler.linear(1.2)`.
  - Việc kiểm thử tích hợp trực tiếp trên Docker PostgreSQL 16 thật thuộc `BE12` (`be_pytest_verification.md`), đo kiểm chuẩn ML Kit + OpenCV trên thiết bị Android thật thuộc `AI9` (`ai_benchmark_verification.md`), và diễn tập End-to-End đa thiết bị thuộc `DP11` (`e2e_demo_verification.md`).

---

## 1. Lệnh kiểm chứng và kết quả tổng hợp

Thư mục làm việc: `e:\exma\src\mobile_app`

```powershell
Set-Location 'e:\exma\src\mobile_app'
flutter analyze --no-pub
flutter test --no-pub -r expanded
flutter build web
```

| Hạng mục kiểm tra | Mã thoát (`Exit Code`) | Kết quả ghi nhận |
| --- | --- | --- |
| `flutter analyze --no-pub` | `0` | `No issues found! (ran in 77.8s)` |
| `flutter test --no-pub -r expanded` (toàn bộ suite) | `0` | **`278/278` tests passed** (`01:05 +278: All tests passed!`) trên **32 file** — vượt ngưỡng `>= 220` tests |
| `flutter build web` | `0` | `Built build\web` (`Compiling lib\main.dart for the Web... 97.0s`) |
| Bộ test mới `FE12` + UX Journeys (`fe3` + `fe4_fe5` + `fe7` + `ux_bills` + `ocr` + `ux_journeys`) | `0` | **`35/35` ca kiểm thử FE đóng góp pass** trong baseline `248/248` và sau khi hợp nhất lên `278/278` |
| Kiểm tra không sinh file rác trong `tmp/` hoặc working tree | `0` | Không có file `.pdf`/nháp phát sinh trong cây repo |

---

## 2. Phân bố 278 Test Cases theo 32 file trong `src/mobile_app/test/`

| File kiểm thử | Số ca | Nhóm chức năng đối chứng |
| --- | ---: | --- |
| `test/ai/ai8_image_attachment_test.dart` | 2 | Gắn ảnh hóa đơn & khôi phục an toàn khi lỗi lưu trữ (`AI8`) |
| `test/ai/ai8_review_integration_test.dart` | 4 | Rà soát OCR với `ReceiptImageScreen`, chụp lại & không tự chốt (`AI8`) |
| `test/ai/ai_fe_integration_test.dart` | 6 | Tích hợp từ điển `AI4`/`AI5` với luồng rà OCR `FE6` |
| `test/ai/ai_platform_composition_test.dart` | 2 | Khởi tạo `aiPlatformOverrides` theo nền tảng (`AI8`) |
| `test/ai/ai_repository_integration_test.dart` | 10 | Bảo toàn lựa chọn thủ công trước gợi ý `AI4`/`AI5` trên `FE2` |
| `test/ai/ai_startup_test.dart` | 5 | Khởi động chế độ thật mặc định (`demoModeProvider = false`) & nối `AI4`/`AI5`/`AI8` |
| `test/ai/bill_repository_beneficiary_history_test.dart` | 13 | Nguồn lịch sử người hưởng từ hóa đơn `CONFIRMED` |
| `test/ai/history_beneficiary_suggester_test.dart` | 5 | Thuật toán gợi ý người hưởng `AI5` & lọc phạm vi |
| `test/ai/keyword_category_classifier_test.dart` | 4 | Phân loại tự động ưu tiên từ khóa dài nhất `AI4` (`BR-08`) |
| `test/ai/layout_receipt_parser_test.dart` | 19 | Parser bố cục dòng hàng hóa đơn tiếng Việt |
| `test/ai/receipt_parser_safety_test.dart` | 5 | An toàn biên/dòng nhiễu của parser hóa đơn (`AI8`) |
| `test/ai/receipt_platform_adapter_test.dart` | 9 | Adapter MethodChannel OCR & xử lý mã lỗi ảnh/quyền (`AI8`) |
| `test/ai/receipt_scope_test.dart` | 5 | Ranh giới vùng nhận dạng hóa đơn (`AI8`) |
| `test/ai/vietnamese_receipt_parser_test.dart` | 8 | Trích xuất trường giá/số lượng/tổng in & giữ `null` (`HD05`) |
| `test/app/router_guard_test.dart` | 5 | Bảo vệ 29 route theo phiên (`unauthenticated` / `guestOffline` / `authenticated`, `DP10`) |
| `test/app/ux_journeys_small_screen_test.dart` | **4** | **`FE12` UX Journeys:** `Journey A` điều hướng & cô lập lọc `/profile`, `Journey B` Khách ngoại tuyến (`/guest-home` → `/stats` → `/bills` → `/search` → `/login`), `Journey D` đồng bộ Demo liên miền & rà chống tràn `360×800 @ 1.2x` trên 7 màn hình |
| `test/core/network/dio_api_client_test.dart` | 9 | Vỏ bọc JSON `data`+`meta`, JWT, `401`, `Idempotency-Key`, `postMultipart`, `getBytes` |
| `test/features/auth/auth_flow_test.dart` | 7 | Đăng ký, đăng nhập, xác minh OTP 6 số & đăng xuất từ `ProfileScreen` (`DP10`) |
| `test/features/bills/bills_test.dart` | 10 | Domain `FE1`: chia đồng dư `BR-02` (`TC-07`), số thập phân `TC-08`, `PERSONAL`, `H01`–`H05` |
| `test/features/bills/fe2_flow_test.dart` | 15 | Luồng lập/xác nhận `H01` (`TC-06`), lọc kho `UI-38`, timeout `UI-60` (`TC-11`) |
| `test/features/bills/fe8_flow_test.dart` | 18 | Thùng rác nháp `H05` (`TC-28`), hủy hợp lệ (`TC-29`), chặn hủy `2a`/`2b`/`2c` (`TC-30`–`TC-32`) & kiểm tra trạng thái timeout |
| `test/features/bills/refactor_cache_and_screens_test.dart` | 4 | Cache ngoại tuyến `AccountReadCacheStore` theo user & thêm người `DIRECT` qua email |
| `test/features/bills/remote_bill_repository_test.dart` | 44 | Hợp đồng endpoint, idempotency & schema `RemoteBillRepository` |
| `test/features/bills/state_view_test.dart` | 1 | Hiển thị trạng thái loading/empty/error dùng chung |
| `test/features/bills/ux_bills_nav_and_sync_test.dart` | **5** | **`FE12` UX Bills:** `resolveLogicalParentRoute`, nút quay lại dự phòng `BillPage`, thanh điều hướng nhanh trên Kho, khóa chốt khi `claimStatus == COLLECTING`, và `360×800 @ 1.2x` |
| `test/features/groups/fe3_groups_claims_test.dart` | **8** | **`FE9`/`FE12`:** `RemoteGroupRepository` + tạo/sửa nhóm, mời/phản hồi `Mai` (`TC-17`), khai song song `H02` (`TC-19`), từ chối bắt buộc lý do & *Không sử dụng* (`TC-21`), đóng thu thập & quay về editor đơn nhất, `360×800 @ 1.2x` |
| `test/features/guest/guest_sqlite_test.dart` | 5 | Cô lập kho Khách SQLite bền vững (`TC-01`, `TC-05`, `TC-28`) |
| `test/features/home/home_and_shell_test.dart` | 8 | `MainShell` 4 tab, huy hiệu thông báo, `HomeScreen` & `GuestHomeScreen` (`DP10`) |
| `test/features/notifications/notifications_test.dart` | 5 | Danh sách thông báo, bootstrap phiên, đọc độc lập & kiểm quyền điều hướng (`TC-36`, `TC-37`) |
| `test/features/ocr/ocr_flow_test.dart` | **16** | Rà OCR lệch tổng `30.000đ` (`TC-13`, `TC-14`), lối tắt quét Bước 1, `ocr-retake` / `ocr-view-original` (`ReceiptImageScreen`), lý do cần rà soát tiếng Việt |
| `test/features/search_stats/fe7_search_stats_test.dart` | **7** | **`FE11`/`FE12`:** `RemoteSearchStatsRepository` (`422` đảo ngày/giá + cache), `GuestSearchStatsRepository` SQLite, tìm `"ca phe den"` + 4 bộ lọc xếp dọc `360px`, lịch sử giá tách `ly`/`túi` kèm `Thấp nhất`/`Cao nhất` (`TC-34`), thống kê tháng mở khóa chọn kỳ & lọc danh mục (`TC-35`, `TC-29`) |
| `test/features/settlement/fe4_fe5_settlement_test.dart` | **10** | **`FE10`/`FE12`:** `RemoteSettlementRepository` & `RemotePaymentProfileRepository` (bảo toàn QR & web-safe), `OfflineBanner` & 1-chạm chuyển `MEMBER` sang `PAIR` (`TC-22`, `TC-23`), `COMPLETED_BY_NETTING`, QR/app ngân hàng/sao chép STK & `report-paid` giữ số dư (`TC-24`, `TC-25`), `dispute` + `UI-61` timeout phát lại đúng `Idempotency-Key` + nhận đủ `1/2 → 2/2` (`TC-26`), `ProfileScreen` (`UI-64`/`UI-76`) cô lập lọc & `360×800 @ 1.2x` |
| **Tổng cộng** | **278** | **100% Pass (`0` lỗi tĩnh, `0` test thất bại)** |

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

## 4. Kết quả chạy toàn bộ Suite (`278/278` tests sau hợp nhất `main`)

```text
Timestamp: 2026-12-06T15:01:41+07:00
Analyzing mobile_app...
No issues found! (ran in 77.8s)

00:00 +0: loading E:/exma/src/mobile_app/test/ai/ai8_image_attachment_test.dart
...
01:02 +274: E:/exma/src/mobile_app/test/features/settlement/fe4_fe5_settlement_test.dart: UX P0-4 & P1-3: PaymentProfileScreen preserves dirty fields across QR upload/delete & strips STK spaces; TransferDetailScreen copies space-stripped STK, exact amount, and memo
01:02 +275: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: OcrReviewScreen passes merchantGuess, purchaseDateGuess, and scanned imagePath and saves image to SqliteLocalBillImageStore
01:03 +276: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: OcrReviewScreen passes merchantGuess, purchaseDateGuess, and scanned imagePath and saves image to SqliteLocalBillImageStore
01:03 +277: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: Step 1 OCR shortcut auto-fills draft, and OcrReviewScreen supports rescan, image preview, and localized review reasons
01:05 +278: All tests passed!
EXIT_CODE=0

flutter build web -> Built build\web (ran in 97.0s, EXIT_CODE=0)
```
