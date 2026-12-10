# FE9–FE12 — Biên bản kiểm chứng tự động Flutter (`flutter analyze` & `flutter test`)

- **Thành viên thực hiện:** Nguyễn Lê Minh Quân (`24120219`) — Vai trò FE (Giao diện Flutter)
- **Thời điểm cập nhật kiểm chứng:** `2026-12-10T12:35:00+07:00` (`Asia/Saigon`, `UTC+07:00`)
- **Nhánh Git kiểm chứng:** `main` (`091c865` — đã hợp nhất đầy đủ `PR #25` FE9–FE12, `PR #26` hardening & UI polish, `PR #27` chạy thật đa nền tảng/offline session/VietQR, `PR #28` AI8–AI10 cùng `DP9`, `DP10`, `BE11`–`BE12`)
- **Môi trường chạy test:** Windows (`x64`), `Flutter 3.50.1` (`channel stable`), `Dart 3.14.0`, SQLite FFI in-memory (`sqflite_common_ffi`)
- **Phạm vi kiểm chứng đạt được:**
  - Hoàn thiện toàn bộ các gói giao diện MVP của FE ở Template 3: `FE9` (`FE3` nhóm, lời mời, khai–duyệt phần dùng + thanh phân đoạn Kho/Thùng rác `FE2`/`FE8`), `FE10` (`FE4`/`FE5` công nợ, phát hành tất toán, hồ sơ nhận tiền, ảnh QR private web-safe, đối soát chuyển/nhận, `UI-61` timeout reconciliation + bảng điều khiển `ProfileScreen` `UI-64`/`UI-76`), `FE11` (`FE7` tra cứu không dấu, bộ lọc 4 trường xếp dọc chống tràn `360px`, lịch sử giá tách `unit_groups`, thống kê chi tiêu tháng `by_category` loại hóa đơn hủy), nâng cấp đồng bộ Visual UI chuẩn Figma (`ExmaWaveBackground`, tiêu đề `BillPage`, `ExmaAccentGroupCard`, `ExmaFieldCard`, `ExmaCalloutCard`, `ExmaBadgeIcon`, `ExmaAvatar`, linh vật/contour hills/popover `+`), gộp và xóa `group_ui_helpers.dart` + `search_stats_ui.dart`, xóa sạch 14 `_placeholderScreen` trong `lib/app/router.dart`, bổ sung dải điều hướng nhanh trên `BillVaultScreen`, nút quay lại dự phòng khi deep-link/`ShellRoute`, và đồng bộ xuyên tính năng ở chế độ Demo (`Journey A–D`).
  - Gia cố luồng chạy thật đa nền tảng & đồng thời (`PR #26`–`#27`): khóa đua tranh `closeClaimRequest`/`content_version`/tất toán/hủy có điều kiện (`workflow_concurrency_edge_cases_test.dart`), loại bỏ thuật ngữ kỹ thuật trên UI và hoàn thiện chuyển đổi góc nhìn demo đa vai trò (`app_completeness_polish_test.dart`), tự động chọn `baseUrl` & `X-Client-Platform` (`AppConfig.forCurrentPlatform`), upload QR đa nền tảng qua `fileBytes` kèm `DioMediaType` (`image/png`, `image/jpeg`) + header `multipart/form-data`, khôi phục phiên ngoại tuyến `HT-02` qua `CachedSessionUser` + tự gỡ `isNetworkOffline` khi kết nối lại, làm mới ngầm badge thông báo trên `MainShell`, và chuẩn hóa link VietQR Napas247 (`buildVietQrQuickLinkUri`).
  - Hợp nhất hài hòa với `DP10` (`MainShell` 4 tab trong `ShellRoute`, `HomeScreen` `UI-04`, `GuestHomeScreen` `UI-57`, `.github/workflows/ci.yml`), `DP9` (`android/`/`web/`), `BE11`–`BE12` và `AI8`–`AI10` (`CorrectingReceiptImagePicker`, `ReceiptImageScreen`, `ocr-view-original`/`ocr-retake`, `aiPlatformOverrides`, `ReceiptImageMemoryStore` giới hạn LRU & cô lập phiên, tinh chỉnh parser quan sát hình học); giữ nguyên hợp đồng từng thành viên và không sinh code cho các hạng mục mở rộng ngoài MVP (`MR-01`–`MR-07`, `FR-044`).
- **Ranh giới minh chứng trung thực:**
  - Bộ `321/321` test tự động trên `main` (`091c865`, tăng từ `248/248` baseline FE trước hợp nhất → `278/278` tại `PR #25` → `295/295` tại `PR #26` → `301/301` tại `PR #27` → `321/321` sau hợp nhất `PR #28`) kiểm chứng toàn diện logic miền (`BillSplitter`, `ExactQuantity`), adapter REST (`FakeApiClient` & `_MockAdapter`), kho SQLite ngoại tuyến thực (`sqflite_common_ffi` cho `GuestBillRepository` & `GuestSearchStatsRepository`), luồng `MainShell`/`HomeScreen`/`GuestHomeScreen` (`DP10`), `ReceiptImageScreen`/gắn ảnh/vòng đời bộ nhớ (`AI8`), đồng bộ liên miền Demo (`Journey D`), khóa đồng thời & khôi phục phiên offline (`HT-02`), an toàn ngăn xếp điều hướng và không tràn bố cục ở màn hình nhỏ `360×800` với `TextScaler.linear(1.2)`.
  - Việc kiểm thử tích hợp trực tiếp trên Docker PostgreSQL 16 thật thuộc `BE12` (`be_pytest_verification.md`), đo kiểm chuẩn ML Kit + OpenCV thuộc `AI9` (`ai_benchmark_verification.md`), và diễn tập End-to-End đa thiết bị thuộc `DP11` (`e2e_demo_verification.md`).

---

## 1. Lệnh kiểm chứng và kết quả tổng hợp (`main` `091c865`)

Thư mục làm việc: `e:\exma\src\mobile_app`

```powershell
Set-Location 'e:\exma\src\mobile_app'
flutter analyze --no-pub
flutter test --no-pub --machine
flutter build web --no-pub
```

| Hạng mục kiểm tra | Mã thoát (`Exit Code`) | Kết quả ghi nhận |
| --- | --- | --- |
| `flutter analyze --no-pub` | `0` | `No issues found! (ran in 101.1s)` |
| `flutter test --no-pub --machine` (toàn bộ suite) | `0` | **`321/321` tests passed** (`61.5s`, `0` fail, `0` skip) trên **38 file** — vượt ngưỡng `>= 220` tests |
| `flutter build web --no-pub` | `0` | `Built build\web` (`Compiling lib\main.dart for the Web... 116.0s`) |
| Kiểm tra không sinh file rác trong `tmp/` hoặc working tree | `0` | Không có file `.pdf`/nháp phát sinh trong cây mã nguồn |

---

## 2. Phân bố 321 Test Cases theo 38 file trong `src/mobile_app/test/`

| File kiểm thử | Số ca | Nhóm chức năng đối chứng |
| --- | ---: | --- |
| `test/ai/ai8_image_attachment_test.dart` | 2 | Gắn ảnh hóa đơn & khôi phục an toàn khi lỗi lưu trữ (`AI8`) |
| `test/ai/ai8_review_integration_test.dart` | 6 | Rà soát OCR với `ReceiptImageScreen`, chụp lại, chế độ Web không gọi engine & không tự chốt (`AI8`) |
| `test/ai/ai_draft_acceptance_test.dart` | 2 | OCR áp dụng → lưu nháp vẫn giữ `DRAFT` cho tới khi xác nhận tường minh (`Web` & `SQLite` guest) |
| `test/ai/ai_fe_integration_test.dart` | 6 | Tích hợp từ điển `AI4`/`AI5` với luồng rà OCR `FE6` |
| `test/ai/ai_platform_composition_test.dart` | 2 | Khởi tạo `aiPlatformOverrides` & `receiptPhotoOcrSupportedProvider` theo nền tảng (`AI8`) |
| `test/ai/ai_repository_integration_test.dart` | 10 | Bảo toàn lựa chọn thủ công trước gợi ý `AI4`/`AI5` trên `FE2` |
| `test/ai/ai_startup_test.dart` | 5 | Khởi động chế độ thật mặc định (`demoModeProvider = false`) & nối `AI4`/`AI5`/`AI8` |
| `test/ai/bill_repository_beneficiary_history_test.dart` | 13 | Nguồn lịch sử người hưởng từ hóa đơn `CONFIRMED` |
| `test/ai/history_beneficiary_suggester_test.dart` | 5 | Thuật toán gợi ý người hưởng `AI5` & lọc phạm vi |
| `test/ai/keyword_category_classifier_test.dart` | 4 | Phân loại tự động ưu tiên từ khóa dài nhất `AI4` (`BR-08`) |
| `test/ai/layout_receipt_parser_test.dart` | 19 | Parser bố cục dòng hàng hóa đơn tiếng Việt |
| `test/ai/receipt_final_refinement_test.dart` | 6 | An toàn nhãn tổng tách dải, ghép mảnh tiền, lọc barcode/VAT giữ nguyên sở hữu nguồn (`AI8`) |
| `test/ai/receipt_image_memory_store_test.dart` | 4 | Giới hạn LRU 32 MiB/16 ảnh, giải phóng khi hủy/đổi phiên & chặn picker trả về muộn (`AI8`) |
| `test/ai/receipt_native_refinement_test.dart` | 6 | Tách toán tử nhân (`1x`, `3x`, `1×`), bảo toàn mã model `3x4mm` & loại dòng liên hệ/thuế (`AI8`) |
| `test/ai/receipt_parser_safety_test.dart` | 5 | An toàn biên/dòng nhiễu của parser hóa đơn (`AI8`) |
| `test/ai/receipt_platform_adapter_test.dart` | 9 | Adapter MethodChannel OCR & xử lý mã lỗi ảnh/quyền (`AI8`) |
| `test/ai/receipt_scope_test.dart` | 5 | Ranh giới vùng nhận dạng hóa đơn (`AI8`) |
| `test/ai/vietnamese_receipt_parser_test.dart` | 8 | Trích xuất trường giá/số lượng/tổng in & giữ `null` (`HD05`) |
| `test/app/router_guard_test.dart` | 5 | Bảo vệ 29 route theo phiên (`unauthenticated` / `guestOffline` / `authenticated`, `DP10`) |
| `test/app/ux_journeys_small_screen_test.dart` | 4 | `FE12` UX Journeys: `Journey A`, `Journey B` Khách ngoại tuyến, `Journey D` Demo liên miền & chống tràn `360×800 @ 1.2x` trên 7 màn hình |
| `test/core/network/dio_api_client_test.dart` | 12 | Vỏ bọc JSON, JWT, `401`, `Idempotency-Key`, `AppConfig.forCurrentPlatform`, `postMultipart(fileBytes)` MIME `image/png`, `onConnected`, lỗi kết nối tiếng Việt |
| `test/features/app_completeness_polish_test.dart` | 10 | Home bạn bè → `DIRECT`, dán text OCR, xem ảnh từ bộ nhớ, tìm kiếm hóa đơn, đổi góc nhìn demo, xác nhận OCR không lỗi `CircularDependencyError`, upload QR Web `fileBytes`, làm mới ngầm badge `MainShell`, `buildVietQrQuickLinkUri` |
| `test/features/auth/auth_flow_test.dart` | 8 | Đăng ký, đăng nhập, OTP 6 số, khôi phục phiên ngoại tuyến `HT-02` khi mất mạng (`NETWORK_ERROR`), `401` xóa cache & đăng xuất từ `ProfileScreen` |
| `test/features/bills/bills_test.dart` | 10 | Domain `FE1`: chia đồng dư `BR-02` (`TC-07`), số thập phân `TC-08`, `PERSONAL`, `H01`–`H05` |
| `test/features/bills/fe2_flow_test.dart` | 15 | Luồng lập/xác nhận `H01` (`TC-06`), lọc kho `UI-38`, timeout `UI-60` (`TC-11`) |
| `test/features/bills/fe8_flow_test.dart` | 18 | Thùng rác nháp `H05` (`TC-28`), hủy hợp lệ (`TC-29`), chặn hủy `2a`/`2b`/`2c` (`TC-30`–`TC-32`) & kiểm tra trạng thái timeout |
| `test/features/bills/refactor_cache_and_screens_test.dart` | 4 | Cache ngoại tuyến `AccountReadCacheStore` theo user & thêm người `DIRECT` qua email |
| `test/features/bills/remote_bill_repository_test.dart` | 44 | Hợp đồng endpoint, idempotency & schema `RemoteBillRepository` |
| `test/features/bills/state_view_test.dart` | 1 | Hiển thị trạng thái loading/empty/error dùng chung |
| `test/features/bills/ux_bills_nav_and_sync_test.dart` | 5 | `FE12` UX Bills: `resolveLogicalParentRoute`, nút quay lại dự phòng `BillPage`, thanh điều hướng nhanh trên Kho, khóa chốt khi `COLLECTING` & `360×800 @ 1.2x` |
| `test/features/groups/fe3_groups_claims_test.dart` | 8 | `FE9`/`FE12`: `RemoteGroupRepository`, tạo/sửa nhóm, mời/phản hồi `Mai` (`TC-17`), khai song song `H02` (`TC-19`), từ chối bắt buộc lý do & *Không sử dụng* (`TC-21`), đóng thu thập & `360×800 @ 1.2x` |
| `test/features/guest/guest_sqlite_test.dart` | 5 | Cô lập kho Khách SQLite bền vững (`TC-01`, `TC-05`, `TC-28`) |
| `test/features/home/home_and_shell_test.dart` | 10 | `MainShell` 4 tab + quick-add popover `+`, huy hiệu thông báo, `HomeScreen` & `GuestHomeScreen` (`DP10`) |
| `test/features/notifications/notifications_test.dart` | 5 | Danh sách thông báo, bootstrap phiên, đọc độc lập & kiểm quyền điều hướng (`TC-36`, `TC-37`) |
| `test/features/ocr/ocr_flow_test.dart` | 16 | Rà OCR lệch tổng `30.000đ` (`TC-13`, `TC-14`), lối tắt quét Bước 1, `ocr-retake` / `ocr-view-original`, lý do cần rà soát tiếng Việt |
| `test/features/search_stats/fe7_search_stats_test.dart` | 7 | `FE11`/`FE12`: `RemoteSearchStatsRepository` (`422` đảo ngày/giá + cache), `GuestSearchStatsRepository` SQLite, tìm `"ca phe den"` + 4 bộ lọc, lịch sử giá tách `ly`/`túi`, thống kê tháng (`TC-34`, `TC-35`, `TC-29`) |
| `test/features/settlement/fe4_fe5_settlement_test.dart` | 10 | `FE10`/`FE12`: `RemoteSettlementRepository` & `RemotePaymentProfileRepository`, `DebtsScreen`, `COMPLETED_BY_NETTING`, QR/app ngân hàng/copy STK/`report-paid` (`TC-22`–`TC-26`), `ProfileScreen` (`UI-64`/`UI-76`) & `360×800 @ 1.2x` |
| `test/features/workflow_concurrency_edge_cases_test.dart` | 7 | Khóa đồng thời khai phần (`content_version` + `notUsed`), tất toán `COMPLETED_BY_NETTING`, chặn hủy `2a`/`2b`, hủy cache `403`/`404` & `CLAIM_REQUEST` notification |
| **Tổng cộng** | **321** | **100% Pass (`0` lỗi tĩnh, `0` test thất bại, `0` test bỏ qua)** |

---

## 3. Chi tiết các ca kiểm thử bổ sung sau mốc `278` (PR `#26`, `#27`, `#28`)

### 3.1. Nhóm FE bổ sung từ PR `#26` & `#27`

```text
[test/core/network/dio_api_client_test.dart] (3 ca mới: 9 -> 12)
- connectionError on /auth/register throws Vietnamese NETWORK_ERROR
- AppConfig.forCurrentPlatform picks platform baseUrl and X-Client-Platform
- postMultipart with fileBytes overrides json BaseOptions contentType, sends image/png, and triggers onConnected

[test/features/auth/auth_flow_test.dart] (1 ca mới: 7 -> 8)
- AuthController & RemoteAuthRepository (Case 3) restoreSession on NETWORK_ERROR restores cached user in offline mode (HT-02)

[test/features/app_completeness_polish_test.dart] (10 ca mới)
- HomeScreen shows shared bill count and friend tap prefills DIRECT bill editor
- OcrScanScreen hides HD05 debug jargon and parses pasted Vietnamese receipt text
- ReceiptImageScreen renders memory-cached image bytes cleanly without local error
- ItemSearchScreen finds matching bills by title/merchant alongside items
- ProfileScreen demo account switcher changes perspective cleanly in EXMA_DEMO_MOCK
- Demo mock confirms PERSONAL bill after Guest -> Register new account flow
- Home + OCR sample flow advances to Step 3 and confirms bill without CircularDependencyError
- PaymentProfileScreen uploads Web blob QR image via fileBytes and fileName without dart:io
- MainShell silently refreshes unread badge when switching tabs without opening /notifications
- buildVietQrQuickLinkUri produces valid Napas247 VietQR QuickLink URL

[test/features/workflow_concurrency_edge_cases_test.dart] (7 ca mới)
- Group claims + dual-version concurrency guards closeClaimRequest with PENDING proposal still blocks confirmBill with 409
- Group claims + dual-version concurrency guards content_version edit and trashDraft supersede PENDING claims while preserving billContentVersion
- Group claims + dual-version concurrency guards reviewProposal APPROVE with notUsed removes member from items & enforces version locks
- Settlement netting & conditional cancellation 2c > 2b > 2a COMPLETED_BY_NETTING blocks cancel (2a), DISPUTED blocks cancel (2b), and stale/empty settle rejects with 409
- Transport, 403/404 cache eviction & CLAIM_REQUEST route DioApiClient skips Idempotency-Key on /auth/login & /settlements/preview and throws NETWORK_ERROR on timeout
- Transport, 403/404 cache eviction & CLAIM_REQUEST route RemoteBillRepository evicts cached BILL on 403/404 so subsequent offline read cannot leak stale data
- Transport, 403/404 cache eviction & CLAIM_REQUEST route CLAIM_REQUEST notification resolves to /claims/:id & verificationEndpoint
```

### 3.2. Nhóm AI đồng bộ cùng `main` (`PR #28`)

```text
[test/ai/ai8_review_integration_test.dart] (+2 ca: 4 -> 6)
- unsupported photo OCR picks a reference without calling the engine
- retake clears the original before a new pasted receipt

[test/ai/ai_draft_acceptance_test.dart] (2 ca)
- OCR apply -> save -> vault stays DRAFT until explicit confirm (Web guest repository)
- OCR apply -> save -> vault stays DRAFT until explicit confirm (SQLite guest repository)

[test/ai/receipt_image_memory_store_test.dart] (4 ca)
- cancel releases acquisition; attached bytes survive scanner release
- byte and image budgets bound previews and their backing buffers
- bill mappings are bounded and tuple keys cannot collide
- session changes clear originals and reject late picker bytes

[test/ai/receipt_final_refinement_test.dart] (6 ca) & [test/ai/receipt_native_refinement_test.dart] (6 ca)
```

---

## 4. Tóm tắt kết quả chạy trên `main` (`091c865`)

```text
Timestamp: 2026-12-10T12:35:53+07:00
Commit: 091c865 (main)

flutter analyze --no-pub
-> Analyzing mobile_app... No issues found! (ran in 101.1s, EXIT_CODE=0)

flutter test --no-pub --machine
-> Files=38, Passed=321, Failed=0, Skipped=0, Time=61.5s, EXIT_CODE=0

flutter build web --no-pub
-> Compiling lib\main.dart for the Web... 116.0s -> Built build\web (EXIT_CODE=0)
```
