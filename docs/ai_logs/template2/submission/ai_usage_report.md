---
title: AI USAGE REPORT
project: ExMa — Nhóm 08
cover-project: NMCNPM - ExMa - 08
course: Nhập môn Công nghệ phần mềm
render:
  paper: A4
  landscape: false
  cover: true
  toc: true
  toc-depth: 2
  section-page-breaks: true
---

# Các nội dung chính

Báo cáo tổng hợp việc sử dụng công cụ trí tuệ nhân tạo (AI) trong quá trình thực hiện **Thiết kế & Cài đặt hệ thống – Template 2** của đề tài **ExMa – Expense Management**, môn **Nhập môn Công nghệ phần mềm**, **Nhóm 08**, Trường Đại học Khoa học tự nhiên, ĐHQG-HCM.

**Ngày tổng hợp:** 28/11/2026.

Báo cáo được hợp nhất từ nhật ký cá nhân của bốn thành viên tại `docs/ai_logs/template2/draft/`. Các nội dung về công cụ, thời gian, prompt, mục đích, nội dung AI tạo và công việc sinh viên tự thực hiện được giữ theo từng nguồn.

# 1. Bảng đánh giá thành viên

| MSSV | Họ và tên | Số phiên ghi log |
| :--- | :--- | ---: |
| 24120063 | Nguyễn Quốc Huy | 7 |
| 24120189 | Nguyễn Phước Khang | 5 |
| 24120219 | Nguyễn Lê Minh Quân | 20 |
| 24120234 | Võ Đình Trường | 13 |

**Tổng cộng: 45 phiên sử dụng AI được ghi nhận từ nhật ký nguồn của 4 thành viên.**

# 2. Nhật ký sử dụng AI theo thành viên

## Hướng dẫn ghi log

- Mỗi phiên ghi lại câu hỏi/yêu cầu gửi AI và mục đích sử dụng trong công việc Template 2.
- **Nội dung AI tạo** ghi kết quả thực sự được mô tả trong nhật ký cá nhân, không mặc nhiên xem các đề xuất là quyết định cuối cùng của nhóm.
- **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** giữ theo nguồn, phân biệt việc đã thực hiện với nội dung cần tiếp tục kiểm tra.
- Với các thời gian hoặc bằng chứng chưa được xác minh, báo cáo giữ nguyên dữ liệu do thành viên cung cấp.

## 2.1. Nguyễn Quốc Huy — 24120063

**Ngày cập nhật nhật ký cá nhân:** 28/11/2026

### Phiên 01 — Antigravity IDE (Gemini 4 Neon, Low), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Low), Linux |
| **Thời gian truy cập** | 25/11/2026 22:18 |
| **Câu prompt** | "Trước khi bắt đầu, hãy đọc kỹ `docs/tasks/template2-work-packages.md` và các hợp đồng `HD01`, `HD02`, `HD04`, `HD07` để nắm đúng vai trò DP của tôi, rồi tổng hợp các đầu việc cần làm và phần cần ưu tiên sớm." |
| **Mục đích sử dụng** | Rà soát hợp đồng kỹ thuật và thống nhất thứ tự triển khai vai trò DP trước mốc Code Freeze. |
| **Nội dung AI tạo** | - Bảng phân rã `DP1`–`DP8` tách mốc Template 2 và MVP.<br>- Đề xuất thứ tự ưu tiên (`DP1` → `DP2` → `DP3` → `DP4` → `DP7` → `DP8`) cùng các bất biến kỹ thuật (`int` VND, tách namespace `guest:local` vs `user:<id>`, loại trừ `FR-044` và `MR-01`–`MR-07`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu tóm tắt với tài liệu gốc của nhóm và chốt hướng triển khai `DP1`–`DP2` trước để khớp với khung Flutter đã có trên `main`. |

### Phiên 02 — Antigravity IDE (Gemini 4 Neon, Low), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Low), Linux |
| **Thời gian truy cập** | 25/11/2026 22:24 – 22:43 |
| **Câu prompt** | "Hãy triển khai `DP1` và `DP2` theo hướng tôi chốt: tách `SessionState` về core, `DioApiClient` giữ nguyên `Idempotency-Key` khi timeout và không retry ngầm. Giải thích rõ cách giữ tương thích với `FE2` có sạch về kiến trúc không, rồi rà soát lại toàn bộ theo hợp đồng." |
| **Mục đích sử dụng** | Xây dựng tầng nền tảng Flutter và lớp gọi REST API dùng chung (`HD01`, `HD02`). |
| **Nội dung AI tạo** | - Sinh mã `DP1` (`env.dart`, `session_state.dart`, `local_bill_image_store.dart`, `search_stats_repository.dart`, `offline_banner.dart`, cập nhật `router.dart` & `bill_providers.dart`) và `DP2` (`api_client.dart`, `dio_api_client.dart`, `network_providers.dart`).<br>- Sinh unit test `dio_api_client_test.dart` và `router_guard_test.dart`.<br>- Bổ sung sau khi rà soát: giải mã lỗi JSON cho `getBytes`, hỗ trợ `field_errors` dạng `List`, kiểm tra envelope `data`+`meta`, và route `/bills/:id/cancel`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | - Tự chạy `flutter pub get` trên máy để kiểm tra phân giải gói `dio`.<br>- Chủ động đặt câu hỏi phản biện để kiểm chứng rằng `SessionState` đặt đúng ở `core/session/` và `NetworkUncertainException` khớp trực tiếp luồng timeout/`Idempotency-Key` của FE.<br>- Yêu cầu rà soát lại theo hợp đồng, giúp phát hiện và bổ sung các edge case (`getBytes`, `field_errors`, `/bills/:id/cancel`). |

### Phiên 03 — Antigravity IDE (Gemini 4 Neon, Low → Medium), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Low → Medium), Linux |
| **Thời gian truy cập** | 25/11/2026 22:54 – 23:20 |
| **Câu prompt** | "Khoan đẩy code, hãy thêm GitHub Actions CI (`DP7`) tối ưu cho free-tier. Sửa các điểm sau: bỏ top-level `paths:` tránh treo required check, thêm `pull-requests: read`, bảo vệ `cd src/backend`, không nuốt lỗi `ruff`/`pytest`, chỉ hủy run trùng trên PR, thêm gate job `CI Success` và rút gọn bằng `if:` trực tiếp." |
| **Mục đích sử dụng** | Tự động hóa kiểm tra `flutter analyze`, `flutter test` và sẵn sàng chạy `ruff`/`pytest` cho backend. |
| **Nội dung AI tạo** | - Sinh `.github/workflows/ci.yml` dùng `dorny/paths-filter@v3`, tách `flutter` (pin `'3.47.x'`) và `backend`, thêm gate job `CI Success`.<br>- Sửa lỗi `unnecessary_import` ở `router.dart` sau khi CI chạy thật. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | - Chủ động dừng đẩy code `DP1`/`DP2` để bổ sung CI trước khi mở PR.<br>- Tự đưa ra bộ tiêu chí rà soát CI và đề xuất rút gọn bước `ci-success` bằng `if: contains(needs.*.result, 'failure') \|\| contains(needs.*.result, 'cancelled')` với `run: exit 1`.<br>- Theo dõi kết quả CI thực tế trên GitHub PR, phát hiện lỗi `flutter analyze` và yêu cầu sửa dứt điểm (`c2d8813`, `c36f589`). |

### Phiên 04 — Antigravity IDE (Gemini 4 Neon, Low), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Low), Linux |
| **Thời gian truy cập** | 26/11/2026 16:15 – 16:21 |
| **Câu prompt** | "Thành viên nhóm đã cài `RemoteBillRepository` và mở PR. Hãy kiểm tra nhánh remote đó xem có khớp với `DP2` và có nên merge không." |
| **Mục đích sử dụng** | Rà chéo PR tích hợp `FE2` ↔ `DP2` (`feat/24120219-fe2-remote-repo`) trước khi merge vào `main`. |
| **Nội dung AI tạo** | - Phân tích diff 5 file (`HD03.md`, `bill_providers.dart`, `remote_bill_repository.dart`, `remote_bill_repository_test.dart`, `remote-bill-repository-plan.md`) và đối chiếu 9 phương thức `BillRepository` cùng 44 test. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động kiểm tra kỹ mã nguồn PR của thành viên nhóm trước khi duyệt và merge PR #6 trên GitHub (`f7ff315`), đảm bảo không xung đột với `DP2`–`DP4`. |

### Phiên 05 — Antigravity IDE (Gemini 4 Neon, Medium), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Medium), Linux |
| **Thời gian truy cập** | 26/11/2026 16:24 – 16:51 |
| **Câu prompt** | "Triển khai `DP3` theo đúng `HD01`/`HD02`/`HD04`. Chạy `flutter pub get`, `flutter analyze`, `flutter test` trên máy, rồi rà soát lại theo hợp đồng và bổ sung chỗ còn thiếu." |
| **Mục đích sử dụng** | Hoàn thiện luồng xác thực, OTP 6 số, lưu JWT bảo mật và cô lập phiên (`UC-02`, `UC-03`, Test Case 3). |
| **Nội dung AI tạo** | - Sinh `SecureTokenStore`, `auth_models.dart`, `auth_repository.dart`, `remote_auth_repository.dart`, `auth_controller.dart`, 5 màn hình Auth nối `router.dart` và `auth_flow_test.dart`.<br>- Ở lượt rà soát tiếp theo, chuyển mặc định `tokenStoreProvider` sang `SecureTokenStore`, invalidate đủ `billListProvider` + `billDetailProvider` khi logout, neo bộ đếm OTP theo `DateTime.now()`, và thêm test validation + `OTP_MAX_ATTEMPTS`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | - Yêu cầu chạy kiểm chứng trực tiếp trên máy (`flutter pub get`, `flutter analyze`, `flutter test`: 99/99 test pass, 0 error/warning).<br>- Chủ động yêu cầu rà soát đối chiếu lại với hợp đồng trước khi chốt, qua đó phát hiện và sửa cấu hình `SecureTokenStore` mặc định cũng như độ chính xác bộ đếm OTP (`25d9653`). |

### Phiên 06 — Antigravity IDE (Gemini 4 Neon, Low), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Low), Linux |
| **Thời gian truy cập** | 27/11/2026 08:23 – 09:05 |
| **Câu prompt** | "Triển khai `DP4` (SQLite `exma_local.db`, `GuestBillRepository`, `GuestSearchStatsRepository`, `AccountReadCacheStore`) theo tài liệu kỹ thuật, rà soát bổ sung lại và chuẩn bị runner Android cục bộ (untracked) để chạy thử UI; kiểm tra và sửa lỗi `flutter analyze` trên CI." |
| **Mục đích sử dụng** | Hoàn thiện kho Khách offline, tách biệt cache tài khoản và kiểm chứng trên môi trường Flutter. |
| **Nội dung AI tạo** | - Sinh `vi_text_normalizer.dart`, `exma_local_db.dart`, `storage_providers.dart`, `guest_bill_repository.dart`, `guest_search_stats_repository.dart`, nối `guestBillRepositoryProvider` vào `bill_providers.dart` và viết `guest_sqlite_test.dart`.<br>- Sửa `CancelPreviewDto`, cập nhật `remote_bill_repository_test.dart`, bổ sung kiểm tra `422 VALIDATION_ERROR` cho `searchItems`, và gỡ import thừa trong `guest_sqlite_test.dart`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | - Tự yêu cầu rà soát lại `DP4` theo `HD07`, bổ sung kiểm tra `422 VALIDATION_ERROR` cho khoảng ngày/giá trong `searchItems`.<br>- Kiểm chứng toàn bộ bộ test (`flutter test`: 103/103 pass).<br>- Chủ động kiểm tra khả năng chạy thử trên Android, yêu cầu tạo runner Android cục bộ và giữ untracked qua `.git/info/exclude`.<br>- Theo dõi CI trên GitHub PR, phát hiện lỗi `flutter analyze` (`unnecessary_import`) và yêu cầu sửa dứt điểm (`c7bdf8a`..`5d0bce0`). |

### Phiên 07 — Antigravity IDE (Gemini 4 Neon, Low → Medium), Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Antigravity IDE (Gemini 4 Neon, Low → Medium), Linux |
| **Thời gian truy cập** | 27/11/2026 21:01 – 28/11/2026 09:18 |
| **Câu prompt** | "Tôi đã lên kế hoạch triển khai `DP5` khớp với `BE7` theo 5 bước: (1) domain models & contracts, (2) REST adapter, (3) controller kiểm quyền khi điều hướng, (4) màn hình thông báo & route, (5) unit/widget test. Bạn xem xét và triển khai từng bước một để tôi kiểm tra, đánh giá trước; đồng thời xử lý 2 góp ý rà soát cho `AuthController.logout()` và `getCancelPreview()` rồi rà soát lại lỗi `flutter analyze` trên CI." |
| **Mục đích sử dụng** | Triển khai `DP5` (Thông báo, FCM token, điều hướng kiểm quyền `FR-040`/`FR-041`) và xử lý góp ý rà soát chéo. |
| **Nội dung AI tạo** | - Sửa `AuthController.logout()` (xóa `account_read_cache` theo `prevUserId`, invalidate `billTrashListProvider`) và `GuestBillRepository.getCancelPreview()` (tính `ownerStatsReductionVnd` theo `consumedVnd`).<br>- Sinh `notification_models.dart`, `notification_repository.dart`, `push_messaging_gateway.dart`, `remote_notification_repository.dart`, `notification_controller.dart`, `notifications_screen.dart` nối `/notifications` và `notifications_test.dart`.<br>- Sửa lỗi `flutter analyze` (`unnecessary_import`, `unused_element_parameter`), URL-encode `fcm_token`, và lọc `unreadOnly` khi đánh dấu đã đọc. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | - Chủ động thảo luận và chốt chia nhỏ `DP5` thành từng tầng độc lập khớp với API `BE7` trên `main`.<br>- Đánh giá và ưu tiên xử lý 2 góp ý từ thành viên nhóm trên nhánh riêng (`faa1a2e`, 170/170 tests pass).<br>- Theo dõi lỗi CI `flutter analyze` của `DP5`, yêu cầu rà soát và kiểm chứng lại (`flutter analyze` 0 lỗi DP5, `notifications_test.dart` 4/4 pass, `c2333dc`). |

### Minh chứng & Nguồn đối chiếu

- [Minh chứng 1: Tóm tắt triển khai DP1, DP2 & DP7 CI](<../evidence/NguyenQuocHuy/dp1_dp2_ci_summary.md>) (Commits `c2d8813`, `c36f589`; Merge PR #6 `f7ff315`)
- [Minh chứng 2: Tóm tắt triển khai DP3 Auth & OTP 6 số](<../evidence/NguyenQuocHuy/dp3_auth_summary.md>) (Commit `25d9653`)
- [Minh chứng 3: Tóm tắt triển khai DP4 SQLite Khách offline & Cache](<../evidence/NguyenQuocHuy/dp4_sqlite_summary.md>) (Commits `c7bdf8a`, `b197aad`, `7a6ec84`, `5d0bce0`)
- [Minh chứng 4: Tóm tắt triển khai DP5 Thông báo, FCM & Sửa lỗi rà soát chéo](<../evidence/NguyenQuocHuy/dp5_notifications_summary.md>) (Commits `faa1a2e`, `7f71ce5`, `f69b111`, `c447315`, `169d7e2`, `c2333dc`)

---

## 2.2. Nguyễn Phước Khang — 24120189

**Ngày cập nhật nhật ký cá nhân:** 28/11/2026

### Phiên 01 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 25/11/2026 |
| **Câu prompt** | tôi đang tìm hiểu về cách opencv hiệu chỉnh phối cảnh của ảnh hóa đơn, bạn có thể giải thích về perspective transformation và tại sao chỉ cần xác định được 4 góc của hóa đơn là có thể biến đổi nó thành ảnh nhìn từ trên xuống không nhỉ |
| **Mục đích sử dụng** | Tìm hiểu cơ sở toán học của bước hiệu chỉnh phối cảnh trong AI2. |
| **Nội dung AI tạo** | Giải thích ma trận Homography 3×3 có 8 bậc tự do, mỗi cặp điểm tương ứng cung cấp hai phương trình; minh họa ánh xạ tứ giác sang hình chữ nhật. Cung cấp ví dụ Python sử dụng `getPerspectiveTransform()` và `warpPerspective()`, giải thích giới hạn với giấy cong, nhăn hoặc phát hiện sai góc. Đề xuất chỉ biến đổi khi ứng viên tứ giác đủ tin cậy và fallback về ảnh gốc. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đặt câu hỏi về lý do bốn điểm đủ xác định phép biến đổi, thay vì chỉ tìm cách gọi API. Liên hệ lời giải với thiết kế AI2 hiện có của ExMa: phát hiện biên, chọn ứng viên tứ giác, hiệu chỉnh phối cảnh có điều kiện và sử dụng ảnh gốc khi không đủ bằng chứng. Không ghi nhận việc chạy đoạn Python minh họa hoặc thay đổi thuật toán từ phiên này. |

### Phiên 02 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | cho tôi hỏi cơ chế nhận diện chữ của ml kit hoạt động như thế nào, tôi thấy kết quả trả về có cả block, line và element thì những thông tin này được xác định như thế nào và mình có thể tận dụng chúng ra sao khi đọc hóa đơn |
| **Mục đích sử dụng** | Hiểu cấu trúc đầu ra của ML Kit để sử dụng dữ liệu hình học trong AI2 và AI3. |
| **Nội dung AI tạo** | Giải thích nguyên lý OCR tổng quát gồm phát hiện, nhận diện và phân nhóm văn bản; phân biệt Block, Line, Element, Symbol và các thuộc tính `boundingBox`, `cornerPoints`. Lưu ý kiến trúc mạng và thuật toán phân nhóm nội bộ của ML Kit không được công bố chi tiết trong tài liệu API. Minh họa trường hợp các cột được OCR tách thành các block riêng và cách ghép theo tọa độ. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động xác định nhu cầu sử dụng cả nội dung và vị trí văn bản thay vì chỉ lấy chuỗi chữ. Liên hệ với adapter ML Kit và parser bố cục hiện có, vốn lưu cây block–line–element và tận dụng geometry khi hợp lệ. Không coi sơ đồ minh họa của AI là kết quả chạy ML Kit thực tế hoặc khẳng định kiến trúc mô hình nội bộ chưa được công bố. |

### Phiên 03 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | nếu chỉ dựa vào text mà ocr trả về thì tôi nghĩ sẽ rất khó để khôi phục lại cấu trúc của hóa đơn, vậy có những thuật toán nào sử dụng tọa độ bounding box để tái tạo lại các hàng và cột, đặc biệt là khi các chữ không nằm hoàn toàn trên cùng một đường ngang |
| **Mục đích sử dụng** | Tìm hiểu các thuật toán khôi phục bố cục phục vụ AI3, nhất là các dòng lệch nhau theo chiều dọc. |
| **Nội dung AI tạo** | Trình bày Greedy Row Clustering, ngưỡng thích nghi theo chiều cao chữ, Vertical Overlap, Linear Regression/RANSAC, DBSCAN và Graph-based Clustering. Giải thích cách bù nghiêng, gom hàng, phát hiện cột theo vị trí căn lề và phân biệt hàng vật lý với hàng logic. Đề xuất ưu tiên phương pháp hình học nhẹ trên thiết bị. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự nêu vấn đề thứ tự text không phản ánh cấu trúc hóa đơn và các vùng chữ cùng hàng có thể không thẳng hàng. Liên hệ với `LayoutReceiptParser` v3 đã có trong đồ án: bù nghiêng từ góc dòng, gom token theo tung độ, sắp theo hoành độ, gán cột và ghép tên xuống dòng. RANSAC, DBSCAN và Graph-based Clustering chỉ là các phương án tham khảo, chưa có kết quả thực nghiệm từ phiên trao đổi này. |

### Phiên 04 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | tôi đang phân vân về cách phân biệt các dòng chứa tên món, số lượng, đơn giá và thành tiền với những dòng thông tin khác trên hóa đơn, nếu không sử dụng llm thì có thể kết hợp rule-based và các thuật toán phân loại như thế nào cho hợp lý nhỉ |
| **Mục đích sử dụng** | Tìm hiểu hướng phân loại dòng và trường dữ liệu hóa đơn mà không cần LLM hoặc kết nối mạng. |
| **Nội dung AI tạo** | Tách bài toán Row Classification và Field Classification; đề xuất đặc trưng văn bản, hình học, số học và ngữ cảnh. So sánh Logistic Regression, Decision Tree, Random Forest, Gradient Boosting và CRF. Đề xuất kết hợp luật trích đặc trưng, mô hình phân loại và kiểm tra ràng buộc số lượng × đơn giá = thành tiền; đưa trường hợp không chắc chắn vào luồng rà. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đặt ràng buộc không sử dụng LLM và xác định các trường cần phân biệt trong parser. Liên hệ với thiết kế hiện tại của AI3: tách tiêu đề, siêu dữ liệu, dòng món, tổng và điều chỉnh; dùng nhãn cột, định dạng số và đối soát số học, giữ cờ rà khi thiếu bằng chứng. Các mô hình học máy là hướng mở rộng để cân nhắc; chưa có căn cứ ghi nhận đã huấn luyện hay tích hợp chúng. Không nhầm phân loại dòng OCR với bộ gợi ý danh mục món theo từ khóa của AI4. |

### Phiên 05 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | nếu muốn đánh giá chất lượng của cả pipeline ocr thì chỉ số CER và WER liệu có đủ không, vì tôi nghĩ có trường hợp nhận diện chữ rất chính xác nhưng parser vẫn trích xuất sai thông tin, vậy mình nên thiết kế cách đánh giá từng thành phần trong pipeline như thế nào |
| **Mục đích sử dụng** | Xây dựng cơ sở lựa chọn chỉ số đánh giá OCR và parser, phân biệt lỗi nhận diện với lỗi trích xuất. |
| **Nội dung AI tạo** | Giải thích CER/WER không đo được lỗi ghép món với giá. Đề xuất đánh giá từng tầng bằng CER/WER, Numeric Accuracy, Pairwise Row F1, Macro-F1, Field Accuracy và Item-level Exact Match F1; bổ sung Receipt Exact Match, Review Rate, Correction Rate và độ trễ. Minh họa Oracle Evaluation với văn bản, bounding box hoặc hàng ground truth, so sánh ảnh gốc với ảnh tiền xử lý và tách tập phát triển khỏi hold-out. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự nhận định CER/WER không phản ánh đầy đủ chất lượng đầu ra nghiệp vụ. Liên hệ với các chỉ số kiểm chứng OCR/parser hiện có trong báo cáo thiết kế, nhất là độ đúng tên món, độ đúng toàn bộ dòng, cờ rà và thời gian xử lý. Phân biệt số liệu giả định do AI minh họa với số liệu thực nghiệm; các metric và thí nghiệm oracle bổ sung là đề xuất, không ghi nhận đã chạy hoặc đạt kết quả từ phiên này. |

### Minh chứng & Nguồn đối chiếu

- [Minh chứng 1: Perspective Transformation và Homography](../evidence/NguyenPhuocKhang/1.png)
- [Minh chứng 2: Cấu trúc đầu ra ML Kit Text Recognition](../evidence/NguyenPhuocKhang/2.png)
- [Minh chứng 3: Khôi phục bố cục từ Bounding Box](../evidence/NguyenPhuocKhang/3.png)
- [Minh chứng 4: Phân loại dòng và trích xuất trường dữ liệu](../evidence/NguyenPhuocKhang/4.png)
- [Minh chứng 5: Đánh giá chất lượng pipeline OCR](../evidence/NguyenPhuocKhang/5.png)

---

## 2.3. Nguyễn Lê Minh Quân — 24120219

**Ngày cập nhật nhật ký cá nhân:** 27/11/2026

### Phiên 01 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 21/11/2026 |
| **Câu prompt** | Tóm tắt: Quét báo cáo Template 0, Template 1 trong submission và đối chiếu mẫu Template 2 để liệt kê việc cần làm. |
| **Mục đích sử dụng** | Xác định đầu vào thiết kế cho giai đoạn Template 2. |
| **Nội dung AI tạo** | Đọc tài liệu và tổng hợp các đầu việc về mô hình quan niệm, kiến trúc, dữ liệu, API, giao diện và truy vết; chỉ ra các điểm cần thống nhất như ảnh hóa đơn cục bộ, đăng nhập và phạm vi MVP/mở rộng. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp mẫu Template 2, chỉ định hai báo cáo submission làm nguồn đối chiếu và yêu cầu danh sách việc cần làm trước giai đoạn thiết kế. |

### Phiên 02 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 21–23/11/2026 |
| **Câu prompt** | Tóm tắt: Cuộc họp nhóm cần chốt gì, làm như thế nào khi hạn Template 2 là 28/11; giáo viên yêu cầu mọi thành viên đều có code và report. |
| **Mục đích sử dụng** | Chuẩn bị phương án làm việc và bàn giao giữa bốn vai trò. |
| **Nội dung AI tạo** | Đề xuất luồng tích hợp xuyên suốt, các quyết định về nghiệp vụ/hợp đồng và đầu ra code–thiết kế–kiểm chứng; lập phương án theo bốn vai trò. Sau phản hồi, điều chỉnh để giữ phân công trong Proposal thay vì chia lại theo nghiệp vụ. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Nêu thời hạn và yêu cầu của giáo viên; phản biện phương án chia lại công việc, yêu cầu giữ vai trò trong Proposal và cụ thể hóa trách nhiệm từng người. |

### Phiên 03 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 23/11/2026 |
| **Câu prompt** | Tóm tắt: Tổng hợp gói công việc thành file docs, ghi task nào phải hoàn thành sớm để task khác tích hợp; văn bản phải dành cho cả nhóm. |
| **Mục đích sử dụng** | Tạo kế hoạch triển khai và bảng phụ thuộc dùng chung. |
| **Nội dung AI tạo** | Soạn gói công việc theo DP/FE/BE/AI, mã task, đầu ra và tiêu chí kiểm chứng; bổ sung bảng bàn giao và mốc thời gian. Biên tập lại giọng văn sau khi sinh viên nhận xét bản đầu còn giải thích riêng cho một người. Tài liệu ban đầu ở docs/plans, sau đó chuyển sang docs/tasks. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Yêu cầu bổ sung phụ thuộc giữa task, phát hiện giọng văn chưa phù hợp dùng chung và yêu cầu sửa. Sinh viên thông báo đã sửa tám file và đổi tên thư mục từ plans sang tasks. |

### Phiên 04 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 23/11/2026 |
| **Câu prompt** | Tóm tắt: Đọc lại tám file hợp đồng sau khi tôi sửa và đổi thư mục; rà tính nhất quán với Proposal và Template 1. |
| **Mục đích sử dụng** | Phát hiện thiếu sót trước khi FE/DP/BE/AI cùng dựa vào hợp đồng. |
| **Nội dung AI tạo** | Rà đường dẫn, version/content_version, quyền xem nháp, PERSONAL, kho khách, sổ nguồn và interface mạng. Chỉ ra nguy cơ đề nghị khai phần cũ chặn xác nhận, đặc tả idempotency chưa đủ và fixture H01 chưa đủ ba món. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp bộ tài liệu đã chỉnh, yêu cầu rà toàn bộ thay vì chỉ đọc phần phân công và tiếp tục đưa yêu cầu vá cụ thể dựa trên kết quả review. |

### Phiên 05 — OpenAI Codex — Ứng dụng desktop, chỉnh Markdown và chạy Git.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, chỉnh Markdown và chạy Git. |
| **Thời gian truy cập** | 23/11/2026 |
| **Câu prompt** | Tóm tắt: Vá HD01–HD04 về SUPERSEDED, idempotency, vòng đời đề nghị và H01; push thư mục tasks lên main. |
| **Mục đích sử dụng** | Hoàn thiện nguồn hợp đồng chung để các thành viên bắt đầu code. |
| **Nội dung AI tạo** | Sửa enum/lỗi và quy tắc vô hiệu hóa đề nghị, replay/khóa/rollback, interface cập nhật nháp và fixture H01 đủ Pizza/Mì/Nước. Thực hiện Git theo yêu cầu, tạo và push commit 0400f5e gồm tám file docs/tasks. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chỉ định các điều kiện cần vá và phạm vi tài liệu; yêu cầu push tám file tasks lên main. Các thao tác kiểm tra và Git trong phiên do AI thực hiện. |

### Phiên 06 — OpenAI Codex — Ứng dụng desktop, chỉnh Dart/Flutter và chạy Git, analyzer, test.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, chỉnh Dart/Flutter và chạy Git, analyzer, test. |
| **Thời gian truy cập** | 23/11/2026 |
| **Câu prompt** | Tóm tắt: Đọc HD01/HD02/HD03/HD05, kiểm tra cấu trúc Flutter rồi hoàn thành FE1; tái sử dụng core DP, tiền dùng int, quantity chính xác và đủ fixture/test. |
| **Mục đích sử dụng** | Dựng domain, hợp đồng repository và dữ liệu mẫu cho FE. |
| **Nội dung AI tạo** | Tạo model/enum và JSON envelope, ExactQuantity dùng số nguyên theo tỷ lệ, splitAmountVnd theo ID, BillRepository/MockBillRepository và fixture H01/H02/H05/cà phê. Chỉ ra 0.33 × 10000 = 3300 là VND nguyên; dùng 0.3333 × 10001 làm ca lẻ VND. Viết test, chạy analyze/test đạt 11 ca, tạo commit f993bef theo mẫu tên sinh viên. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đặt ranh giới thư mục và yêu cầu không phá code DP, khóa tên JSON/enum, chỉ định fixture và các ca PERSONAL/chia dư/thập phân. Yêu cầu chạy lệnh kiểm tra thật và cung cấp mẫu tiền tố commit. |

### Phiên 07 — OpenAI Codex — Ứng dụng desktop, chỉnh Flutter, render widget và chạy Git/test.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, chỉnh Flutter, render widget và chạy Git/test. |
| **Thời gian truy cập** | 24/11/2026 |
| **Câu prompt** | Tóm tắt: Tiếp tục FE2: kho/bộ lọc, nhập tay ba bước, gán người hưởng, xem lại, chốt, chi tiết khóa sửa và UI-60; dùng Riverpod/GoRouter và phong cách Prototype ExMa. |
| **Mục đích sử dụng** | Tạo luồng giao diện hóa đơn và điểm cắm tích hợp DP/AI. |
| **Nội dung AI tạo** | Sinh theme kem–olive, app/router, provider/controller, các màn và dialog FE2, interface/stub phân loại và gợi ý. Implement validation và giữ snapshot/key/version khi timeout; render kiểm tra bố cục ở kích thước điện thoại. Thêm 15 widget test, chạy tổng 26 test pass và analyze sạch; commit 351d3b2 theo yêu cầu.  Góp ý mô tả PR để phân biệt FE1 đã có trên main với thay đổi mới, widget render với chạy thiết bị thật; thao tác Git thực hiện theo chỉ định sinh viên. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp màu sắc, trạng thái UI, yêu cầu người ứng khóa theo chủ, gợi ý chỉ áp dụng khi chọn và quy tắc kiểm tra timeout. Chỉ định luồng H01 90k/180k/90k cùng các ca sai dữ liệu cần test; sau đó yêu cầu commit. |

### Phiên 08 — OpenAI Codex — Ứng dụng desktop, chỉnh Flutter/JSON, render widget và chạy Git/test.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, chỉnh Flutter/JSON, render widget và chạy Git/test. |
| **Thời gian truy cập** | 24/11/2026 |
| **Câu prompt** | Tóm tắt: Làm khung FE6 UI-08/UI-09/UI-10 theo HD05 và nối vào nháp FE2; sửa lệch 30.000đ, xử lý lỗi quyền/ảnh và giữ nháp khi hủy. |
| **Mục đích sử dụng** | Chuẩn bị luồng rà OCR trước khi có engine/parser thật. |
| **Nội dung AI tạo** | Tạo OcrEngine/ReceiptParser và MockOcrService, trích bốn JSON fixture HD05; thêm adapter ImagePicker, màn quét/rà/sửa và cơ chế áp dụng vào bước gán người hưởng. Mô phỏng thêm lỗi quyền/ảnh hỏng; sửa đường mở nháp nhóm và thêm test. Chạy tổng 40 test pass, analyze sạch; commit fe07493. Nhận dạng vẫn là mock, không phải ML Kit. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chốt ba màn, banner chênh tổng và ví dụ sửa Nước thành 3 × 20.000đ; yêu cầu không tự xác nhận hóa đơn, không mất nháp cũ khi hủy, viết widget test và chỉ báo xong khi test pass; sau đó yêu cầu commit. |

### Phiên 09 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 24/11/2026 |
| **Câu prompt** | Tóm tắt: Bổ sung Route và trạng thái hiện tại cho 82 UI trong screen-map; xuất log analyze/test chi tiết làm MC và kiểm tra file tạm trước push, chưa viết RP1. |
| **Mục đích sử dụng** | Phân biệt phần đã làm, khung mock, placeholder và backlog bằng minh chứng. |
| **Nội dung AI tạo** | Đối chiếu HD02/router/code để sửa bảng 82 dòng, giữ mô tả gốc và ghi rõ route/state/dialog. Chạy analyze và expanded test tuần tự; ghi đủ lệnh, thời gian UTC+07, mã thoát và 40 test pass vào fe_test_verification.md. Kiểm tra tmp bị ignore và whitespace; tạo hai tài liệu được commit sau đó ở f4b0da5.  Kiểm tra FE1 đã có trên main, tổ chức nhánh feature/24120219-fe1-fe2-fe6 và bàn giao qua Git theo yêu cầu; không rewrite main remote. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Quy định cấu trúc năm cột, cách ghi trạng thái đã cài đặt, khung mock, placeholder, backlog và ngoài MVP, vị trí lưu MC và yêu cầu không viết RP1 ở phiên này. Yêu cầu minh chứng thực chạy thay vì chỉ ghi kết luận đã kiểm tra. |

### Phiên 10 — OpenAI Codex — Ứng dụng desktop, đọc Git/GitHub và mã nguồn.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc Git/GitHub và mã nguồn. |
| **Thời gian truy cập** | 25/11/2026 |
| **Câu prompt** | Tóm tắt: Đọc PR #4 của Huy và liệt kê tất cả ý quan trọng. |
| **Mục đích sử dụng** | Nắm thay đổi nền tảng DP trước khi nối FE với mạng và phiên. |
| **Nội dung AI tạo** | Tổng hợp phần DP1, DP2 và CI DP7 của PR, phạm vi router/session/ApiClient và các phần FE cần tích hợp. Đây là phân tích code của thành viên khác, không phải AI triển khai thay DP trong phiên này. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động cung cấp PR của Huy và yêu cầu đọc các thay đổi quan trọng để chuẩn bị tích hợp FE. |

### Phiên 11 — OpenAI Codex — Ứng dụng desktop, đọc Git/GitHub và mã Dart.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc Git/GitHub và mã Dart. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Kiểm tra kỹ tương thích FE1/DP2: class exception, guard Khách/thùng rác, 401, DELETE/204 và chữ ký interface để viết remote repository. |
| **Mục đích sử dụng** | Xác định đúng API có thể tái sử dụng, tránh sửa nhầm nền tảng DP. |
| **Nội dung AI tạo** | Đối chiếu code tại c36f589: xác nhận exception dùng chung và router chặn hủy đối với Khách; phân tích callback 401, body rỗng 204; trích chữ ký ApiClient/ApiResponse/TokenStore/BillRepository/provider và tình trạng nhánh/PR. Phân biệt nhận xét mã nguồn với kết quả E2E chưa chạy. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Yêu cầu kiểm tra các điểm kỹ thuật cụ thể trước khi implement adapter và trao quyền đọc/fetch khi cần. Không gán phần DP1/DP2 của Huy vào đóng góp code FE. |

### Phiên 12 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Vá HD01–HD04 lên v1.0.1 và chuẩn bị khung báo cáo Template 2/FE0, giữ nguyên code ứng dụng. |
| **Mục đích sử dụng** | Thống nhất thuật ngữ và tạo khung tài liệu cho bốn vai trò. |
| **Nội dung AI tạo** | Chuẩn hóa claim_submissions/ClaimSubmissionStatus và payment_receipts, ghi ánh xạ tên/URL cũ; tạo khung đủ chương 1–5, phụ lục A–B, 82 UI và 47 FR. Kiểm tra 21 khối JSON, H01 và phạm vi không sửa src; tạo hai commit 138e9de/10f5bc3 trên nhánh docs/24120219-fe0-hd-v101-report-template và push. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Giao phạm vi vá hợp đồng và khung FE0; yêu cầu giữ nguồn chuẩn trong docs/tasks, để trống thông tin đóng góp/chữ ký chưa xác nhận và tách thay đổi tài liệu khỏi code. Prompt ở đây là tóm tắt theo lịch sử phiên ExMa, không chép nguyên văn. |

### Phiên 13 — OpenAI Codex — Ứng dụng desktop, chỉnh adapter/provider Dart và chạy FakeApiClient/test.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, chỉnh adapter/provider Dart và chạy FakeApiClient/test. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Fetch origin, tạo feat/24120219-fe2-remote-repo từ origin/main mới nhất và implement đủ chín method RemoteBillRepository; không sửa core/network của DP2. |
| **Mục đích sử dụng** | Nối FE2 với ApiClient qua adapter có kiểm thử và cách ly chế độ dữ liệu. |
| **Nội dung AI tạo** | Sinh remote repository, provider chọn remote chỉ cho authenticated/non-demo và FakeApiClient test. Kiểm tra method/path/query/body/key, fetchedAt từ serverTime, H01 và giữ nguyên ApiError/NetworkUncertainException. 44 test mới pass, toàn suite 94/94 và analyze sạch; loại lockfile drift do SDK, giữ nguyên core/network. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Quy định nhánh xuất phát và phạm vi file bất khả sửa, liệt kê đầy đủ chín endpoint và yêu cầu không nuốt lỗi. Chốt rằng Khách/demo/chưa đăng nhập phải inject repository rõ ràng để không lẫn kho tài khoản. |

### Phiên 14 — OpenAI Codex — Ứng dụng desktop, chỉnh Markdown/JSON và chạy Git.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, chỉnh Markdown/JSON và chạy Git. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Xác nhận dùng key items cho GET /bills; bổ sung ví dụ JSON tại HD03 §4.4 rồi commit/push để tôi tự mở PR. |
| **Mục đích sử dụng** | Lấp chỗ thiếu trong hợp đồng list response trước khi tích hợp BE. |
| **Nội dung AI tạo** | Sau khi nêu HD03 chưa có shape danh sách, AI dùng data.items theo xác nhận của sinh viên, thêm ghi chú và JSON danh sách rỗng đủ data/meta, phân biệt với response chi tiết. Kiểm tra JSON/whitespace, commit và push b9d31b2. Không khẳng định đã đối chiếu với endpoint BE chạy thật. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Trả lời cụ thể Dùng key items, yêu cầu bổ sung lại hợp đồng để đồng bộ BE và cho phép commit/push; giữ việc mở PR cho bản thân. |

### Phiên 15 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Tạo nhánh docs/24120219-rp1-fe-report từ main; viết RP1 FE bám mã nguồn thật, không sửa src; tạo sơ đồ C4/điều hướng và kiểm chứng. |
| **Mục đích sử dụng** | Hoàn thiện bản thiết kế cá nhân Template 2 của vai FE. |
| **Nội dung AI tạo** | Đọc code/tài liệu và sinh NguyenLeMinhQuan_report.md, hai nguồn Mermaid, nội dung kiến trúc, pattern, UI, API/state và ma trận FR. Giữ khung chung khi đã có. Lần đối chiếu đầu baseline chưa chứa remote repository nên ghi 50 test thay vì tự nhận 94; render PDF thử để kiểm tra bố cục. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp prompt chi tiết về chương/mục, đường dẫn, bảng màu, sơ đồ và bằng chứng; yêu cầu tuyệt đối không bịa file/class/kết quả. Quy định phần BE/DP/AI giữ khung chờ người phụ trách và không sửa code ứng dụng trong tác vụ báo cáo. |

### Phiên 16 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh file trong repo local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh file trong repo local. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Biên tập RP1, nhúng hai PNG, cập nhật theo main sau merge remote repository và kiểm tra lại báo cáo. |
| **Mục đích sử dụng** | Đồng bộ nội dung, sơ đồ và mức bằng chứng sau tích hợp. |
| **Nội dung AI tạo** | Biên tập văn phong, rút gọn route, cập nhật vai trò và nhúng PNG C4/điều hướng; đối chiếu baseline f7ff315, chạy lại 94 test và ghi rp1_fe_report_verification.md. Kiểm tra JSON, 82 UI, 47 FR, 29 route và PDF thử 43 trang. File PDF là bản render QA local, không phải tự động nộp RP3.  Bản RP1 được tạo commit fe80155; góp ý tài liệu bàn giao và mô tả PR, lịch sử repo ghi nhận merge PR #7. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đưa các yêu cầu chỉnh bản nháp và phản hồi về cấu trúc trình bày; yêu cầu cập nhật nguồn main, ảnh/sơ đồ và giữ rõ phần đã code, mock, backlog. Không ghi việc AI render/test thành việc sinh viên tự thực thi. |

### Phiên 17 — OpenAI Codex — Ứng dụng desktop, kiểm tra cấu hình Flutter và thiết bị local.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, kiểm tra cấu hình Flutter và thiết bị local. |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | Tóm tắt: Với tình hình hiện tại có thể chạy emulator để xem giao diện chưa? |
| **Mục đích sử dụng** | Phân biệt phần demo có sẵn với khả năng chạy trên thiết bị. |
| **Nội dung AI tạo** | Kiểm tra main.dart, cấu trúc Android/web, Flutter devices và AVD. Giải thích checkout khi đó thiếu platform Android hoàn chỉnh; cung cấp các lệnh tạo platform/chạy emulator để làm trên nhánh riêng. Không thực hiện một lần chạy Android thành công trong phiên này. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động hỏi khả năng xem giao diện trên emulator thay vì đồng nhất widget render với app chạy trên thiết bị. Chưa có bằng chứng sinh viên đã thực hiện các lệnh gợi ý. |

### Phiên 18 — OpenAI Codex — Ứng dụng desktop, đọc/chỉnh Markdown và kiểm tra Git.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc/chỉnh Markdown và kiểm tra Git. |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | Tóm tắt: Rà và hoàn thiện báo cáo RP1 theo góp ý Template 1; kiểm tra thiết kế 5.5–5.6, bảng UI/FR và AI log theo mẫu. |
| **Mục đích sử dụng** | Hoàn thiện thiết kế đề xuất và tài liệu bàn giao. |
| **Nội dung AI tạo** | Đối chiếu thiết kế chia theo trọng số, đa tiền tệ, rời/gỡ thành viên, batch OCR và học từ chỉnh sửa; chỉ ra và rà lại số học, quy đổi, cách ly dữ liệu và quyền áp dụng gợi ý. Biên tập các mục 5.5–5.6, đồng bộ bảng UI/FR và sáu cột AI log; kiểm tra liên kết và cú pháp Markdown/MathML bằng Pandoc. Phần mở rộng 5.6 vẫn là thiết kế đề xuất; các thay đổi phạm vi bàn giao được ghi theo trạng thái cuối cùng. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp nhận xét giảng viên, cập nhật thiết kế qua nhiều lượt và yêu cầu phân biệt phần đã cài đặt với backlog. Chỉ định format AI log và yêu cầu gộp các lượt Git/PR thuần hành chính vào phiên công việc liên quan, vẫn giữ rõ nội dung AI tạo. |

### Phiên 19 — OpenAI Codex — Ứng dụng desktop, review Dart và chạy test.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, review Dart và chạy test. |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | Tóm tắt: Kiểm tra FE8 tôi đã implement và sửa hai lỗi P2 về VERSION_CONFLICT, timeout/Back; thêm hồi quy chính thức. |
| **Mục đích sử dụng** | Kiểm chứng luồng thùng rác, khôi phục và hủy có điều kiện. |
| **Nội dung AI tạo** | Rà code FE8 do sinh viên cung cấp; phát hiện stale preview/uncertain bị kẹt sau xung đột phiên bản và mất pending key khi rời màn. Sửa BillCancelController, BillTrashScreen và BillDetailScreen: tải lại preview/version khi xung đột, clear pending đúng lúc, giữ key khi chưa rõ kết quả, khóa Back khi busy/uncertain. Bổ sung 12 ca hồi quy vào fe8_flow_test.dart (18 ca FE8), kiểm tra fail trước sửa rồi pass sau sửa; không giữ probe trong bộ test chính thức. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp bản FE8 đã implement và báo cáo, yêu cầu review tính đúng đắn; chuyển kết quả review thành các yêu cầu xử lý và ca test cụ thể; yêu cầu probe chỉ nằm trong tmp và chạy kiểm tra thật. |

### Phiên 20 — OpenAI Codex — Ứng dụng desktop, tích hợp Flutter, biên tập tài liệu và chạy kiểm chứng.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, tích hợp Flutter, biên tập tài liệu và chạy kiểm chứng. |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | Tóm tắt: Gộp FE8 vào nhánh cùng báo cáo và AI log; rút gọn các phiên chỉ nhờ thao tác Git/PR. |
| **Mục đích sử dụng** | Bàn giao đồng bộ code, thiết kế và minh chứng FE. |
| **Nội dung AI tạo** | Khôi phục FE8 từ bản cất riêng vào docs/24120219-rp1-final, giữ bản dự phòng; cập nhật báo cáo, sơ đồ và trạng thái 82 UI/47 FR theo implementation. Chạy lại flutter analyze --no-pub không lỗi và flutter test --no-pub -r expanded đạt 112/112 pass (94 baseline + 18 FE8), lưu minh chứng. Rút gọn AI log theo đầu ra, không chuyển công AI sửa code thành việc sinh viên tự thực hiện. Server thật, SQLite khách bền vững và ML Kit vẫn chưa được kiểm chứng tích hợp. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đổi phạm vi bàn giao để đưa FE8 vào cùng báo cáo/AI log; yêu cầu lọc bớt các phiên thuần commit/PR và giữ phần kỹ thuật thực chất. Chấp thuận tích hợp FE8 sau thời gian cất riêng. |

### Minh chứng & Nguồn đối chiếu

- [AI log nguồn cá nhân](../draft/NguyenLeMinhQuan_ai.md)
- [Bản RP1 FE hiện tại](../../reports/template2/draft/NguyenLeMinhQuan_report.md)
- Minh chứng test: `docs/git_history/template2/fe_test_verification.md`, `rp1_fe_report_verification.md`, `fe8_integration_verification.md`.

---

## 2.4. Võ Đình Trường — 24120234

**Ngày cập nhật nhật ký cá nhân:** 28/11/2026

### Phiên 01 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 26/11/2026 |
| **Câu prompt** | "Từ bảng phân công BE1–BE8 và các hợp đồng nhóm, hãy giúp mình phân tích đầu ra của từng task, xác định những phần nào cần cấu hình dịch vụ bên ngoài, đồng thời giải thích vai trò của `Dockerfile`, vị trí đặt `docker-compose.yml` và cách quản lý `.env` an toàn?" |
| **Mục đích sử dụng** | Hiểu rõ kiến trúc tổng thể, phạm vi dịch vụ ngoài và chuẩn hóa cấu trúc Docker/môi trường cho `src/backend/`. |
| **Nội dung AI tạo** | Phân tách phạm vi 8 gói BE, liệt kê dịch vụ ngoài (PostgreSQL, SMTP, FCM, Domain/Off-site backup), đề xuất cấu trúc `docker-compose.yml`, `.env`, `.env.example` và giải thích cơ chế build image của `Dockerfile`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp bảng phân công BE1–BE8, rà cấu trúc thư mục `src/backend/`, chốt nguyên tắc không đẩy `.env` thật lên Git trước khi bắt đầu BE1. |

### Phiên 02 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 26–27/11/2026 |
| **Câu prompt** | "Để dựng nền tảng BE1 với FastAPI, SQLAlchemy 2.x và Alembic trên PostgreSQL 16, ta nên tổ chức 5 nhóm bảng, cơ chế `seed.py` idempotent và format response `{data, meta}` / `{error}` như thế nào để đảm bảo tái tạo DB sạch khi chạy migration?" |
| **Mục đích sử dụng** | Xây dựng khung nền tảng Backend và CSDL PostgreSQL chuẩn cho các gói BE sau. |
| **Nội dung AI tạo** | Tạo `app/config.py`, `database.py`, `core/envelope.py`, `main.py`, `models.py` (19 bảng thuộc 5 nhóm), `0001_initial_schema.py`, `seed.py` idempotent (4 user mẫu, Nhà chung, H01/H02/H05) và `README.md`. Chỉ ra nguyên nhân thiếu `psycopg[binary]` khi khởi động và hỗ trợ kiểm tra `upgrade/downgrade/upgrade`, `seed`, `/api/v1/health`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra lại log khởi động container, rà soát file `requirements.txt` và đối chiếu kết quả health check `/api/v1/health`. |

### Phiên 03 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Hãy giúp mình đối chiếu ERD PostgreSQL hiện tại với code phía FE/DP1 (`enums.dart`, `bill_models.dart`, `bill_input.dart`, `exact_quantity.dart`, `bill_splitter.dart`), đặc biệt là cách xử lý `version`/`content_version`, hóa đơn `PERSONAL` và thuật toán chia dư 1đ theo ID để đảm bảo FE hiển thị khớp tuyệt đối với DB?" |
| **Mục đích sử dụng** | Nắm vững sự tương thích giữa Backend và Flutter FE/DP1 trước khi triển khai nghiệp vụ. |
| **Nội dung AI tạo** | Phân tích chi tiết sự tương ứng về kiểu dữ liệu (`BIGINT`, `NUMERIC(12,4)`, `VARCHAR(36) COLLATE "C"`), giải thích vai trò tách biệt giữa `version` (optimistic lock) và `content_version` (đổi nội dung), quy tắc gán `owner_id` cho `PERSONAL` và phát hiện cần bổ sung cột `groups.description` ở BE5. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động đưa mã nguồn FE/DP1 của đồng đội để rà soát chéo, tránh sai lệch kiểu dữ liệu và logic tính toán khi tích hợp. |

### Phiên 04 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Trong BE2, làm thế nào để thiết kế luồng đăng ký/đăng nhập xác minh OTP 6 số (Argon2, hạn 300s, tối đa 5 lần thử, cooldown 60s), không cấp JWT trước khi xác minh, và tách `EmailSender` adapter để kiểm thử local không cần SMTP thật?" |
| **Mục đích sử dụng** | Hiểu và cài đặt cơ chế xác thực đa bước an toàn và dễ kiểm thử. |
| **Nội dung AI tạo** | Tạo `app/features/auth/` (`schemas.py`, `email_adapter.py` tách `ConsoleEmailAdapter`/`SmtpEmailAdapter`, `service.py`, `deps.py`, `router.py`), cập nhật `seed.py` dùng Argon2 hash thật và chạy 13 ca HTTP test tích hợp (`ALL_BE2_TESTS_PASSED`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra lại cấu trúc thư mục `app/features/auth/`, tìm hiểu phần cấu hình SMTP ngoài code cho môi trường production và xác nhận nghiệm thu BE2. |

### Phiên 05 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Hãy giải thích cách cài đặt BE3 gồm `ExactQuantity`, chia đồng dư `+1đ`, `Idempotency-Key` trong cùng transaction, xác nhận nguyên tử không tạo tự nợ và kiểm tra nguồn giữ chỗ trong cùng transaction khi hủy hóa đơn theo `BillRepository`?" |
| **Mục đích sử dụng** | Nắm vững cơ chế giao dịch nguyên tử và đồng nhất phép tính VND giữa BE3 và FE. |
| **Nội dung AI tạo** | Tạo `app/core/idempotency.py` và `app/features/bills/` (`splitter.py`, `schemas.py`, `service.py`, `router.py`), kiểm tra `expected_version`, xử lý `cancel-preview` và hủy hóa đơn an toàn; chạy HTTP test tích hợp (`ALL_BE3_TESTS_PASSED`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu 9 thao tác với `bill_repository.dart`, kiểm tra các ca số lượng thập phân lẻ VND, xác nhận lặp và phân quyền chủ hóa đơn. |

### Phiên 06 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Trong BE4, thuật toán bù trừ và giữ chỗ nguồn hoạt động như thế nào để bảo toàn số dư, không để hai đợt chiếm cùng nguồn, nhận đủ chỉ áp dụng một lần và khi triệt tiêu 0đ không tạo bản ghi nhận tiền giả?" |
| **Mục đích sử dụng** | Hiểu rõ mô hình sổ nguồn (`obligation_ledger`) và cơ chế chống đòi trùng tài chính. |
| **Nội dung AI tạo** | Tạo `app/features/settlements/` (`calculator.py`, `schemas.py`, `service.py`, `router.py`), áp dụng khóa `FOR UPDATE` kết hợp partial unique index `uq_active_source_reservation`, ghi `payment_receipts` một lần và nhánh `COMPLETED_BY_NETTING`; chạy HTTP test (`ALL_BE4_TESTS_PASSED`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra bất biến `original - paid - netted == remaining` qua các kịch bản bù trừ một phần và triệt tiêu hoàn toàn. |

### Phiên 07 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Ở BE5, cần thiết kế các ràng buộc nào cho lời mời nhóm và quy trình khai – duyệt phần để đảm bảo chấp nhận mới tạo thành viên, chủ nhóm không tự duyệt thay chủ hóa đơn và chặn được đề nghị gửi muộn hoặc lệch `content_version`?" |
| **Mục đích sử dụng** | Nắm vững phân quyền theo tài nguyên và vòng đời `ClaimRequest` / `ClaimSubmission`. |
| **Nội dung AI tạo** | Tạo migration `0002_add_group_description.py` và `app/features/groups/` (`schemas.py`, `service.py`, `router.py`), tách biệt quyền `group.owner_id` với `bill.owner_id`, tự động chuyển đề nghị cũ sang `SUPERSEDED`; chạy migration và HTTP test (`ALL_BE5_TESTS_PASSED`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Rà soát các tình huống gửi đề nghị sai `bill_content_version`, chủ nhóm duyệt nhầm bill thành viên và gửi đề nghị sau khi đóng request. |

### Phiên 08 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Với BE6, làm sao tận dụng `pg_trgm` của PostgreSQL để tìm kiếm gần đúng có/không dấu tiếng Việt với thứ tự hòa điểm tái lập, tách riêng lịch sử giá theo từng đơn vị và loại hóa đơn hủy khỏi thống kê tháng?" |
| **Mục đích sử dụng** | Tìm hiểu kỹ thuật tìm kiếm gần đúng trên PostgreSQL và đảm bảo thống kê chính xác theo quyền. |
| **Nội dung AI tạo** | Tạo migration `0003_search_indexes.py` (`pg_trgm` + GIN index) và `app/features/search_stats/` khớp `search_stats_repository.dart`, xếp hạng 3 tầng deterministic, gom nhóm theo từng `unit` chuẩn hóa và lọc `CONFIRMED` + quyền ngay trong SQL (`ALL_BE6_TESTS_PASSED`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra thực tế các ca tách đơn vị (`hộp` vs `lốc`), quyền xem hóa đơn cá nhân và thống kê sau khi hủy hóa đơn. |

### Phiên 09 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Để hoàn thiện BE7 và BE8, làm thế nào tách `FcmSender` gửi push sau `db.commit()` để lỗi FCM không rollback tiền, và thiết kế quy trình Docker production, Caddy HTTPS, access log JSON cùng diễn tập sao lưu/phục hồi kiểm tra tổng sổ như thế nào?" |
| **Mục đích sử dụng** | Học cách xử lý side-effect sau transaction và quy trình vận hành/khôi phục thảm họa cho PostgreSQL. |
| **Nội dung AI tạo** | Tạo migration `0004_device_tokens.py`, `app/features/notifications/` (`ConsoleFcmAdapter`, `event_dedup_key`, gắn sự kiện vào BE3/BE4/BE5 sau commit), access log JSON, `docker-compose.prod.yml`, `Caddyfile`, `.dockerignore`, `backup_db.ps1`/`sh`, `restore_drill.py`; xử lý lỗi encoding stdout của PowerShell bằng `docker compose cp` (`ALL_BE7_TESTS_PASSED`, `RESTORE_DRILL_PASSED`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm chứng kịch bản lỗi FCM giả lập không làm mất giao dịch, log không lộ dữ liệu nhạy cảm và đối chiếu số bản ghi/tổng sổ trên DB phục hồi thử. |

### Phiên 10 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Hãy đối chiếu lại phần cài đặt BE4/BE7 hiện tại với đặc tả `docs/tasks/HD06.md` (nhất là thuật toán phân bổ 2 vòng, thứ tự khóa chống deadlock khi nhận đủ, endpoint `/debts/summary` và QR private) để xem có điểm nào chưa khớp và cách viết unit test `pytest` cho bộ tính?" |
| **Mục đích sử dụng** | Tự kiểm tra tuân thủ hợp đồng `HD06.md` và chuẩn hóa kiểm thử tự động bằng `pytest`. |
| **Nội dung AI tạo** | Chỉ ra 5 điểm cần chỉnh theo `HD06.md`; cập nhật `calculator.py` (sort giảm dần theo số tiền, phân bổ 2 vòng), đảo thứ tự khóa `settlement_batches -> transfer_items -> obligation_ledger ORDER BY id ASC`, bổ sung endpoints `HD06` (`/debts/summary`, `/users/me/payment-profile/qr` private, `/transfers/{id}/recipient-qr`), viết `tests/test_be4_calculator.py` (4/4 pass) và test HTTP HD06 pass. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Mở `docs/tasks/HD06.md` đối chiếu từng mục với code đã viết và kiểm chứng bộ `pytest` mới. |

### Phiên 11 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Vì sao CI báo thiếu `ruff` và `pytest` không tìm thấy module `app`, đồng thời dựa trên báo cáo RP1 của FE thì các API `GET /bills`, `PUT /bills/{id}` và luồng đồng bộ claim khi sửa/bỏ nháp còn điểm nào cần điều chỉnh để khớp `RemoteBillRepository`?" |
| **Mục đích sử dụng** | Gỡ lỗi pipeline CI và đồng bộ hoàn toàn hợp đồng API giữa BE và FE/RP1. |
| **Nội dung AI tạo** | Bổ sung `ruff`, `pytest.ini`, `ruff.toml`, xử lý 69 cảnh báo lint (`All checks passed!`), `pytest` 4/4 pass; chỉnh `GET /bills` trả `data.items`, thêm `PUT /bills/{id}`, đóng/vô hiệu claim khi sửa/bỏ nháp, chặn `confirm` khi còn claim `OPEN`/`PENDING`, thêm alias `/claim-requests` & `/claim-proposals/{id}/review`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Theo dõi kết quả CI thực tế trên GitHub Actions, đối chiếu với `NguyenLeMinhQuan_report.md` và rà mô tả Pull Request đảm bảo rõ lưu ý chưa Push `.env`. |

### Phiên 12 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 27/11/2026 |
| **Câu prompt** | "Dựa trên khung báo cáo Template 2 (`NguyenLeMinhQuan_report.md`), phần thiết kế kiến trúc, mô hình quan niệm EER, ERD vật lý, State Machine và Sequence Diagram đồng thời của BE cần trình bày những gì và xuất ảnh từ Mermaid qua Docker như thế nào?" |
| **Mục đích sử dụng** | Hoàn thiện tài liệu thiết kế cá nhân RP2 phần Backend kèm sơ đồ minh họa chuẩn bị ghép RP2. |
| **Nội dung AI tạo** | Liệt kê danh mục còn thiếu, viết `docs/reports/template2/draft/VoDinhTruong_report.md`, tạo 6 file nguồn `.mmd`, render `.png` qua Docker `minlag/mermaid-cli` và nhúng ảnh vào các mục tương ứng trong báo cáo. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra lại từng sơ đồ `.png` đã xuất, đối chiếu tính nhất quán của tên bảng, số lượng migration và số liệu test trong báo cáo. |

### Phiên 13 — Gemini 4 Hydrogen

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen |
| **Thời gian truy cập** | 28/11/2026 |
| **Câu prompt** | "Khi rà soát tích hợp với DP3 và FE8, các điểm lệch về `challenge_id` ở BE2 Auth, quyền xem `DRAFT`/`TRASHED` trả `404` và 3 mã chặn hủy ở BE3, dấu `net_obligation_vnd`, cùng wrapper `{"items": data}` cần sửa thế nào; và làm sao kéo nhánh `main` mới về mà không mất các file đang sửa?" |
| **Mục đích sử dụng** | Xử lý triệt để các điểm lệch tích hợp DP3/FE8 và đồng bộ code an toàn với nhánh `main`. |
| **Nội dung AI tạo** | Sửa BE2 Auth (`challenge_id`, `masked_email`, `expires_at`, `user`), sửa BE3 (`_user_can_view_bill` + `404`, `422 INVALID_BENEFICIARY_SCOPE`, 3 mã `BILL_HAS_CONFIRMED_RECEIPT`/`BILL_HAS_PENDING_TRANSFER`/`BILL_LOCKED_IN_SETTLEMENT`, `paid_advance - consumed`), bọc `{"items": data}` cho `/groups`, `/invitations/incoming`, `/settlements`; chạy `ruff check .` + `pytest -v` (4/4 pass) và thực hiện `git stash` -> `git pull origin main` -> `git stash pop`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tổng hợp các điểm rà soát tích hợp từ DP3/FE8, kiểm tra lại diff 6 file sau khi pop stash và chốt commit đồng bộ lên `main`. |

### Minh chứng & Nguồn đối chiếu

- [AI log nguồn cá nhân](../draft/VoDinhTruong_ai.md)
- [Bản thiết kế BE RP2](../../reports/template2/draft/VoDinhTruong_report.md) và sơ đồ `docs/reports/template2/images/VoDinhTruong/`.
- Mã nguồn & test Backend: `src/backend/app/`, `src/backend/alembic/versions/0001`–`0004`, `src/backend/tests/test_be4_calculator.py`.
