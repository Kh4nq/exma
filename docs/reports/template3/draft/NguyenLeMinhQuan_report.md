---
title: SOFTWARE TESTING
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

<style>
figure img { max-height: 6.6in; }
.flow-label { break-after: avoid; }
td:first-child { overflow-wrap: normal; word-break: normal; min-width: 54pt; }
table:has(th:nth-child(2):last-child) th:first-child { width: 24%; }
table:has(th:nth-child(2):last-child) th:nth-child(2) { width: 76%; }
table:has(th:nth-child(4):last-child) th:nth-child(1) { width: 9%; }
table:has(th:nth-child(4):last-child) th:nth-child(2) { width: 31%; }
table:has(th:nth-child(4):last-child) th:nth-child(3) { width: 24%; }
table:has(th:nth-child(4):last-child) th:nth-child(4) { width: 36%; }
table:has(th:nth-child(5):last-child) th:nth-child(1) { width: 14%; }
table:has(th:nth-child(5):last-child) th:nth-child(2) { width: 24%; }
table:has(th:nth-child(5):last-child) th:nth-child(3) { width: 28%; }
table:has(th:nth-child(5):last-child) th:nth-child(4) { width: 18%; }
table:has(th:nth-child(5):last-child) th:nth-child(5) { width: 16%; }
</style>

# ExMa – Expense Management

Bản **RP1 của Nguyễn Lê Minh Quân (`24120219`), vai trò FE (Giao diện Flutter)**, cập nhật ngày `10/12/2026` trên nền nhánh `main` (`091c865` — đã hợp nhất đầy đủ `PR #25` `feat/24120219-template3-fe`, `PR #26` hardening & UI polish, `PR #27` tương thích chạy thật đa nền tảng/offline session, `PR #28` AI8–AI10 cùng `DP9`, `DP10`, `BE11`–`BE12` từ baseline `refactor/24120219-pre-template3-cleanup` `475f7df`), kế thừa khung chuẩn `FE0-T3` cùng các hợp đồng kỹ thuật `docs/tasks/HD01.md`–`HD07.md` và `docs/tasks/template3-work-packages.md`.

Phạm vi đóng góp của FE trong bản `RP1` này gồm: (1) hoàn thiện toàn bộ các gói giao diện MVP `FE9` (`FE3` nhóm, lời mời, khai–duyệt phần dùng + thanh phân đoạn Kho/Thùng rác), `FE10` (`FE4`/`FE5` công nợ, phát hành tất toán, hồ sơ nhận tiền, ảnh QR private, đối soát chuyển/nhận, màn kiểm tra timeout `UI-61` + bảng điều khiển `ProfileScreen` `UI-64`/`UI-76`) và `FE11` (`FE7` tra cứu không dấu, bộ lọc 4 trường, lịch sử giá tách `unit_groups`, thống kê tháng `by_category`), nâng cấp đồng bộ Visual UI chuẩn Figma (`node-id=102-5942`), hợp nhất điều hướng với `DP10` (`MainShell` 4 tab, `HomeScreen`, `GuestHomeScreen`) và `AI8` (`ReceiptImageScreen`, `ocr-view-original`/`ocr-retake`, gắn ảnh hóa đơn an toàn đa nền tảng), xóa sạch 14 `_placeholderScreen` trong `src/mobile_app/lib/app/router.dart`, đồng thời gia cố chạy thật đa nền tảng (`PR #26`–`#27`: `AppConfig.forCurrentPlatform`, upload QR `fileBytes` + `DioMediaType` chuẩn boundary, khôi phục phiên ngoại tuyến `HT-02`, làm mới ngầm badge thông báo trên `MainShell` và VietQR QuickLink); (2) viết bổ sung bộ kiểm thử tự động tại `FE12` (tiến triển qua các mốc `248/248` baseline FE → `278/278` tại `PR #25` → `295/295` tại `PR #26` → `301/301` tại `PR #27` → **`321/321` tests pass** trên **38 file test** toàn suite `main` `091c865` sau khi hợp nhất `PR #28`, kèm `flutter analyze --no-pub` 0 lỗi và `flutter build web --no-pub` exit `0`, lưu tại `docs/git_history/template3/fe_widget_verification.md`); (3) rà soát tĩnh 82 màn hình (`80` UI MVP + `2` UI mở rộng `MR-01`) trong `src/mobile_app/docs/screen-map.md` và đặc tả đầy đủ 8 trường kèm kết quả kiểm thử tự động cho **12 Test Case do FE phụ trách chính** (`TC-06`–`TC-08`, `TC-17`, `TC-19`, `TC-21`, `TC-25`, `TC-28`–`TC-30`, `TC-34`–`TC-35`). Các mục và Test Case thuộc trách nhiệm chính của `DP`, `BE` và `AI` được giữ nguyên khung chuẩn để `DP12` hợp nhất ở bước `RP2`/`RP3`.

# 1. Bảng đánh giá thành viên {#chuong-1}

Cột mức đóng góp và chữ ký để trống trong bản nháp `RP1`, được điền khi cả 4 thành viên xác nhận bản hợp nhất `RP2`/`RP3`.

**Bảng 1.1 — Bảng đánh giá thành viên**

| MSSV | Họ tên | Vai trò | % đóng góp (tối đa 100%) | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối và nền tảng Flutter | | |
| 24120189 | Nguyễn Phước Khang | AI trên thiết bị | | |
| 24120219 | Nguyễn Lê Minh Quân | Giao diện Flutter | | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu | | |

# 2. Kế hoạch kiểm thử {#chuong-2}

## 2.1. Kỹ thuật kiểm thử áp dụng

Nhóm kết hợp bốn nhóm kỹ thuật kiểm thử bổ trợ lẫn nhau nhằm kiểm chứng cả quy tắc nghiệp vụ tiền tệ, phân quyền tài nguyên, an toàn đồng thời lẫn trải nghiệm người dùng đầu–cuối:

1. **Kiểm thử hộp đen (*Black-box Testing* — DP chủ trì tổng hợp, cả nhóm áp dụng):**
   - *Phân vùng tương đương (Equivalence Partitioning):* phân tách dữ liệu đầu vào hợp lệ/không hợp lệ cho định dạng email, số lượng thập phân chính xác `NUMERIC(12,4)`, dữ liệu khuyết `null` từ OCR và tổ hợp 4 bộ lọc tra cứu mặt hàng.
   - *Phân tích giá trị biên (Boundary Value Analysis):* kiểm tra mật khẩu 7 so với 8 ký tự, mã OTP 6 số sai lần thứ 5 (`OTP_MAX_ATTEMPTS`), hạn dùng `300s`, thời gian chờ gửi lại `60s`, phép chia đồng dư `100.000đ / 3`, số dư ròng triệt tiêu về `0đ` và kích thước ảnh QR tối đa `5 MB`.
   - *Bảng quyết định (Decision Table Testing):* kiểm chứng ma trận phân quyền tài nguyên `FR-042` (`can_view_bill`, quyền `OWNER` nhóm đối lập quyền chủ hóa đơn, quyền truy cập ảnh QR private) và thứ tự ưu tiên khóa hủy hóa đơn `2c > 2b > 2a`.
   - *Kiểm thử chuyển trạng thái (State Transition Testing):* kiểm tra vòng đời hợp lệ và chặn chuyển trạng thái ngược trên `Bill` (`DRAFT`, `TRASHED`, `CONFIRMED`, `CANCELLED`), `GroupInvitation`, `ClaimRequest`/`ClaimSubmission`, `SettlementBatch` và `TransferItem`.
2. **Kiểm thử hộp trắng, giao diện Widget và đối chiếu trạng thái khi Timeout (*White-box, Widget & Timeout Reconciliation Testing* — BE & FE phối hợp):**
   - Kiểm thử đơn vị thuật toán chia đồng dư theo thứ tự từ điển ASCII ID (`BR-02`, đồng nhất giữa `splitAmountVnd` trong Dart và `split_amount_vnd` trong Python) cùng mô hình số thập phân chính xác `ExactQuantity` không qua `double` (`GT-07`).
   - Kiểm thử hợp đồng Adapter REST (`RemoteBillRepository`, `RemoteGroupRepository`, `RemoteSettlementRepository`, `RemotePaymentProfileRepository`, `RemoteSearchStatsRepository`) qua `FakeApiClient`: đối chiếu chính xác HTTP method, đường dẫn, query parameters, JSON payload (ví dụ `PUT /users/me/payment-profile` tuyệt đối không gửi `qr_storage_key` để tránh mất ảnh QR hoặc Path Traversal), tiêu đề `Idempotency-Key` và cô lập cache đọc ngoại tuyến `AccountReadCacheStore` theo từng `userId` (tự động xóa cache khi gặp `403`/`404`).
   - Kiểm thử luồng đối chiếu bất định mạng (`NetworkUncertainException`, `UI-60`–`UI-62`) trên `BillEditorScreen`, `BillDetailScreen`, `BillCancelScreen`, `GroupsListScreen`, `SettlementCreateScreen` và `TransferDetailScreen`: khóa điều hướng thoát (`PopScope(canPop: false)`), giữ nguyên `Idempotency-Key` cùng `expectedVersion` ban đầu, truy vấn `GET` kiểm tra trạng thái thực trên máy chủ trước và chỉ phát lại cùng một khóa giao dịch khi máy chủ chưa ghi nhận thay đổi.
3. **Kiểm thử tích hợp tự động, kiểm chuẩn AI và E2E thực tế (*Automated Integration, Benchmark & E2E* — cả 4 vai trò):**
   - Backend: bộ kiểm thử tự động `pytest` trên FastAPI + PostgreSQL 16 (Docker) kết hợp diễn tập sao lưu/phục hồi `restore_drill.py` (`NFR-12`).
   - Mobile Flutter: bộ kiểm thử `flutter test` gồm `321` ca trên `38` file test trên `main` (`091c865`, tiến triển qua `248` baseline FE → `278` tại `PR #25` → `295` tại `PR #26` → `301` tại `PR #27` → `321` sau hợp nhất `PR #28`; gồm unit test, repository adapter test, khóa đồng thời & khôi phục phiên offline `HT-02`, upload QR đa nền tảng, SQLite FFI test cho `GuestBillRepository` / `GuestSearchStatsRepository` / `AccountReadCacheStore`, và widget flow test ở khung hình điện thoại `480×1100` cùng màn hình nhỏ `360×800 @ 1.2x` phủ toàn bộ các luồng giao diện MVP).
   - AI On-Device & Tra cứu: kiểm chuẩn thực nghiệm trên tập 30 hóa đơn và 50 truy vấn chuẩn tiếng Việt có/không dấu (`HD05`, `HD07`, `NFR-08`, `NFR-10`).
   - Kịch bản End-to-End 7 phân cảnh chạy trực tiếp giữa ứng dụng Flutter và Backend Docker phục vụ Live Demo (`DP11` chủ trì).
4. **Kiểm thử tĩnh tài liệu và ranh giới MVP (*Static Document & Scope Review* — DP chủ trì, BE/FE/AI rà chéo):**
   - Đối chiếu truy vết giữa Template 0, Template 1 (`FR-001`–`FR-047`, `BR-01`–`BR-08`, `GT-01`–`GT-10`, `UI-01`–`UI-82`), Template 2 (`HD01`–`HD07`) và bản đồ triển khai `src/mobile_app/docs/screen-map.md` (tham chiếu thiết kế Figma chuẩn `node-id=102-5942`).
   - Kết quả rà soát tĩnh phía FE xác nhận: đủ 29 route trong `GoRouter` đã nối màn hình thật (`0` `_placeholderScreen`), không rò rỉ các chức năng mở rộng ngoài MVP (`MR-01` hoàn tiền sau thực nhận `UI-81`/`UI-82`, `MR-02` đổi người ứng, `MR-05` rút báo đã chuyển, `MR-06` Google SSO, `MR-07` lưu trữ/gỡ/rời nhóm và `FR-044` gợi ý mặt hàng thường mua).

## 2.2. Các đối tượng được kiểm thử

### 2.2.1. Tài liệu được kiểm thử

| Tài liệu đối chiếu | Nội dung kiểm tra tĩnh | Vai trò rà soát |
| --- | --- | --- |
| Template 0 (`project_proposal_report.md`) & Template 1 (`report.md`) | Phạm vi MVP, 8 quy tắc nghiệp vụ `BR-01`–`BR-08`, 10 giả thiết `GT-01`–`GT-10`, 47 `FR`, 14 `NFR`, 21 `UC` và 80 màn hình MVP (`UI-01`–`UI-80`) | DP chủ trì; FE, BE, AI đối chiếu |
| Template 2 (`report.md`) & Hợp đồng `HD01`–`HD07` | Kiến trúc C4, mô hình EER/ERD PostgreSQL & SQLite, vỏ bọc JSON `data`+`meta`, chính sách 2 phiên bản (`version`, `content_version`) và mã lỗi | BE & DP chủ trì; FE, AI đối chiếu |
| Tài liệu triển khai & ánh xạ màn hình (`README.md`, `screen-map.md`) | Quy trình khởi chạy Docker/Flutter, ánh xạ đủ 82 mã UI sang 29 route `GoRouter` (`0` placeholder) theo Figma `node-id=102-5942` và cô lập dữ liệu Demo | FE & DP chủ trì |

### 2.2.2. Chức năng phần mềm được kiểm thử

| Cụm chức năng | Use Case & Quy trình bao phủ | Gói công việc liên quan | Mã Test Case (`37 TC`) |
| --- | --- | --- | --- |
| **Cụm 1:** Xác thực tài khoản, OTP 6 số & Chế độ Khách cô lập | `UC-01`, `UC-02`, `UC-03`, `HT-02` | `DP9`–`DP11`, `BE10`–`BE12` | `TC-01` – `TC-05` (5 TC) |
| **Cụm 2:** Lập hóa đơn, chia đồng dư VND & quyền đọc kho | `UC-04`, `UC-05`, `HT-02` | `FE9`, `FE12`, `BE10`, `BE12` | `TC-06` – `TC-11` (6 TC) |
| **Cụm 3:** Quét hóa đơn OCR on-device & gợi ý thông minh | `UC-04`, `HT-01` | `AI8`–`AI10`, `FE12` | `TC-12` – `TC-16` (5 TC) |
| **Cụm 4:** Quản lý nhóm, lời mời & khai–duyệt phần thụ hưởng | `UC-08` – `UC-12` | `FE9`, `FE12`, `BE9`–`BE12` | `TC-17` – `TC-21` (5 TC) |
| **Cụm 5:** Sổ nguồn công nợ, bù trừ tất toán, QR private & đối soát | `UC-13` – `UC-18` | `FE10`, `FE12`, `BE9`–`BE12` | `TC-22` – `TC-27` (6 TC) |
| **Cụm 6:** Thùng rác bản nháp & hủy hóa đơn có điều kiện | `UC-20`, `UC-21` | `FE9`, `FE12`, `BE10`, `BE12` | `TC-28` – `TC-32` (5 TC) |
| **Cụm 7:** Tra cứu thông minh, lịch sử giá, thống kê tháng & thông báo | `UC-06`, `UC-07`, `UC-09`, `UC-16`, `UC-19` | `FE11`, `FE12`, `DP10`–`DP11`, `BE9`–`BE12`, `AI9` | `TC-33` – `TC-37` (5 TC) |

### 2.2.3. Môi trường kiểm thử và bộ dữ liệu chuẩn

- **Dữ liệu định danh chuẩn (`HD01 §7`):** `An` (`01930000-0000-7000-8000-000000000001`), `Bình` (`...0002`), `Chi` (`...0003`, `OWNER` nhóm *Nhà chung* `01930000-0000-7000-8100-000000000001`), `Mai` (`...0004`), hóa đơn `H01` (`360.000đ`), `H02` (nháp nhóm thu thập phần dùng), `H05` (nháp cá nhân `500.000đ`) và hóa đơn cà phê (`60.000đ` cùng chuỗi đa đơn vị `ly` `20.000đ`/`30.000đ` đối chiếu `túi` `120.000đ`).
- **Môi trường kiểm thử tự động phía FE (`fe_widget_verification.md`):** hệ điều hành Windows (`x64`), `Flutter 3.50.1` (`channel stable`), `Dart 3.14.0`, cơ sở dữ liệu SQLite FFI in-memory (`sqflite_common_ffi`). Kiểm chứng lại trên `main` (`091c865`) ngày `10/12/2026`: lệnh `flutter analyze --no-pub` đạt exit code `0` (`No issues found!`, `101.1s`); lệnh `flutter test --no-pub --machine` đạt exit code `0` với **`321/321` ca kiểm thử thành công** trên `38` file test (`61.5s`, tăng từ `248/248` baseline FE → `278/278` `PR #25` → `295/295` `PR #26` → `301/301` `PR #27` → `321/321` sau `PR #28`) và `flutter build web --no-pub` đạt exit `0` (`116.0s`). Thông số môi trường Docker PostgreSQL 16 (`BE12`), thiết bị Android/Emulator đo kiểm chuẩn (`AI9`) và biên bản E2E (`DP11`) được đối chiếu tại các biên bản tương ứng trong `docs/git_history/template3/`.

# 3. Đặc tả và kết quả Test Case {#chuong-3}

## 3.1. Danh sách các test case

**Bảng 3.1 — Danh sách tổng hợp 37 Test Cases (`TC-01`–`TC-37`)**

| STT | Tên test case | Đối tượng test | Ý nghĩa |
| --- | --- | --- | --- |
| TC-01 | Chế độ Khách ngoại tuyến, tạo hóa đơn cục bộ và chặn vào Nhóm | Chế độ Khách SQLite & `guardRoute` (`UC-01`) | Đảm bảo người dùng ghi/chia hóa đơn không cần mạng và chặn đúng tính năng cần tài khoản |
| TC-02 | Đăng ký tài khoản hợp lệ và kích hoạt phiên JWT qua OTP 6 số | Module Auth & `VerifyOtpScreen` (`UC-02`) | Xác nhận luồng chuẩn tạo tài khoản và cấp phiên sau khi xác minh email |
| TC-03 | Từ chối OTP sai/hết hạn, chặn gửi lại trong 60s và trả 401 khi hết phiên | API Auth OTP & JWT Interceptor (`UC-02`, `UC-03`) | Kiểm tra các giá trị biên bảo mật OTP (5 lần sai, 300s, cooldown 60s) và bảo vệ route |
| TC-04 | Từ chối đăng ký email trùng đã xác minh và mật khẩu dưới 8 ký tự | Validation Đăng ký (`UC-02`) | Ngăn trùng lặp định danh tài khoản (`409`) và cưỡng chế độ dài mật khẩu tối thiểu (`422`) |
| TC-05 | Đăng xuất xóa JWT và cache tài khoản nhưng giữ nguyên kho Khách | `AuthController` & `ExmaLocalDb` (`UC-01`, `UC-03`) | Chứng minh cô lập tuyệt đối dữ liệu `user:<id>` và `guest:local` theo `GT-04` |
| TC-06 | Lập và xác nhận hóa đơn nhóm H01 sinh nguyên tử sổ nguồn nghĩa vụ | Luồng lập hóa đơn `FE2` & `BE3` (`UC-04`) | Đảm bảo xác nhận H01 (`360.000đ`) sinh đúng nợ cho Bình/Chi và không tạo tự nợ cho chủ HĐ |
| TC-07 | Chia đều 100.000đ cho 3 người phân bổ đồng dư +1đ theo thứ tự ID | Bộ chia `BillSplitter` Dart & Python (`UC-04`, `BR-02`) | Xác nhận tính tất định `33.334 / 33.333 / 33.333` khớp nhau giữa Client và Server |
| TC-08 | Chặn lưu dòng hàng có thành tiền lẻ VND hoặc đơn giá âm | `BillItemDialog` & Validation `BE3` (`UC-04`, `GT-07`) | Bảo toàn bất biến tiền nguyên VND (`NON_INTEGER_LINE_TOTAL`) ngay từ đầu vào |
| TC-09 | Cưỡng chế phạm vi PERSONAL chỉ cho phép chủ hóa đơn thụ hưởng | API Hóa đơn `BE3` & `BillEditor` (`UC-04`) | Chặn gắn `group_id` hoặc người hưởng khác chủ trên hóa đơn cá nhân (`422`) |
| TC-10 | Nhất quán quyền đọc `can_view_bill` trên cả danh sách và chi tiết | Phân quyền Kho hóa đơn (`UC-05`, `FR-042`) | Ẩn nháp chưa mở khai phần, nháp Thùng rác và hóa đơn ngoài quyền (`404 NOT_FOUND`) |
| TC-11 | Gửi lặp xác nhận hóa đơn cùng `Idempotency-Key` khi mạng chập chờn | Cơ chế Idempotency & màn `UI-60` (`UC-04`, `HT-02`) | Chống nhân đôi bản ghi nợ khi client kiểm tra và gửi lại sau lỗi timeout |
| TC-12 | Nhận dạng ảnh hóa đơn rõ nét on-device khi tắt mạng và đổ vào nháp | Pipeline OCR ML Kit + OpenCV (`UC-04`, `HT-01`) | Kiểm chứng trích xuất dòng hàng ngoại tuyến trên thiết bị mà không tự động chốt hóa đơn |
| TC-13 | Giữ nguyên `null` và khóa Áp dụng khi ảnh mờ thiếu giá hoặc số lượng | `ReceiptParser` & `OcrReviewScreen` (`HT-01`) | Cấm tự điền `0` giả cho trường khuyết, buộc người dùng rà sửa trước khi áp dụng |
| TC-14 | Cảnh báo chênh lệch 30.000đ so với tổng in và sửa dòng Nước khớp tổng | `OcrReviewScreen` & `OcrEditLineScreen` (`UC-04 5b`) | Phát hiện sai lệch giữa tổng dòng và tổng in (`330k` vs `360k`) để điều chỉnh chính xác |
| TC-15 | Tự động phân loại theo từ khóa dài nhất và giữ nguyên mục sửa tay | `KeywordCategoryClassifier` `AI4` (`UC-04`, `BR-08`) | Đảm bảo ưu tiên từ khóa nhiều từ nhất và không ghi đè lựa chọn thủ công của người dùng |
| TC-16 | Gợi ý tổ hợp người hưởng từ lịch sử nhóm và lọc người ngoài phạm vi | `HistoryBeneficiarySuggester` `AI5` (`UC-04`) | Chỉ gợi ý thành viên hợp lệ trong phạm vi hiện tại và chỉ gán khi người dùng bấm chọn |
| TC-17 | Tạo nhóm mới, gửi lời mời email và chỉ tạo thành viên khi chấp nhận | Quản lý Nhóm & Lời mời `FE3`/`BE5` (`UC-08`, `UC-09`) | Kiểm chứng vòng đời lời mời `PENDING` sang `ACCEPTED`/`DECLINED` theo `GT-03` |
| TC-18 | Chặn thành viên thường sửa nhóm, mời người mới hoặc mời trùng thành viên | Phân quyền Nhóm `BE5` (`UC-08`, `UC-09`, `FR-042`) | Đảm bảo chỉ `OWNER` được quản trị nhóm (`403`) và chặn mời người đã trong nhóm (`409`) |
| TC-19 | Khai phần song song trên nháp H02 và duyệt độc lập theo `content_version` | Khai–Duyệt phần `FE3`/`BE5` (`UC-10`–`UC-12`) | Đề nghị chờ chưa sinh nợ; duyệt Bình không làm hỏng `content_version` đề nghị của Chi |
| TC-20 | Sửa dòng hàng làm `SUPERSEDED` đề nghị cũ và chặn gửi đề nghị trễ | Khóa phiên bản nội dung `BE5` (`UC-10 2c`, `UC-11 6a`) | Ngăn áp dụng phần dùng khai trên danh sách món/giá cũ hoặc sau khi hóa đơn đã chốt |
| TC-21 | Từ chối đề nghị bắt buộc lý do, hỗ trợ Không sử dụng và chặn duyệt thay | Duyệt đề nghị `FE3`/`BE5` (`UC-11 3a`, `UC-12`) | Ràng buộc nhập lý do từ chối, cho phép báo không dùng món và chặn `OWNER` nhóm duyệt thay chủ HĐ |
| TC-22 | Bù trừ nợ chéo 3 bên, quyền phát hành đợt nhóm và chống giữ trùng nguồn | Tất toán `FE4`/`BE4` (`UC-13`, `UC-14`, `BR-04`, `BR-05`) | Giữ đúng số dư khi đợt mới `ISSUED`, chặn `MEMBER` phát hành đợt nhóm và chặn trùng nguồn (`409`) |
| TC-23 | Phát hành đợt khi nợ chéo triệt tiêu hoàn toàn về 0đ | Thuật toán Netting `BE4`/`FE4` (`UC-14 5a`) | Chuyển thẳng sang `COMPLETED_BY_NETTING`, gắn đủ nguồn mà không sinh khoản chuyển `0đ` giả |
| TC-24 | Lưu hồ sơ nhận tiền, tải QR private đúng quyền và chặn Path Traversal | Hồ sơ nhận tiền & QR Private `FE5`/`BE7` (`UC-15`, `UC-16`) | Bảo vệ ảnh QR ngoài webroot, giữ QR khi sửa STK và trả `404` cho truy cập ngoài quyền |
| TC-25 | Mở thông tin chuyển khoản và báo đã chuyển giữ nguyên số dư công nợ | Đối soát bên trả `FE5`/`BE4` (`UC-16`, `UC-17`, `BR-06`) | Tách bạch bước mở app ngân hàng và báo chuyển (`PENDING_CONFIRMATION`) với tiền thực nhận |
| TC-26 | Xác nhận nhận đủ khoản 1/2 khấu trừ tức thì và nhánh cần đối chiếu | Đối soát bên nhận `BE4`/`FE5` (`UC-18`, `HD06 §1.3`) | Khấu trừ ngay nợ của Chi về `0đ` ở tiến độ `1/2`, trong khi `DISPUTED` giữ nguyên số dư |
| TC-27 | Xác nhận đồng thời 2 khoản chuyển dưới khóa `FOR UPDATE` và chống trừ kép | Đồng thời & Idempotency `BE4` (`UC-18`, `HD06 §2`) | Đưa đợt về `COMPLETED (2/2)` không mất cập nhật và chỉ ghi nhận đúng 1 lần cho mỗi khoản |
| TC-28 | Bỏ bản nháp vào Thùng rác và khôi phục giữ nguyên ID cùng dòng hàng | Thùng rác nháp `FE8`/`BE3` (`UC-20`, `FR-045`) | Đảm bảo chuyển `DRAFT` ↔ `TRASHED` an toàn, không ảnh hưởng công nợ hay thống kê |
| TC-29 | Hủy hợp lệ hóa đơn đã xác nhận kèm lý do vô hiệu nghĩa vụ và giảm thống kê | Hủy hóa đơn `FE8`/`BE3` (`UC-21`, `BR-03`) | Giữ bản gốc và nhật ký hủy, đưa nghĩa vụ sang `VOIDED` (`0đ`) và trừ đúng 1 lần chi tiêu chủ HĐ |
| TC-30 | Chặn hủy nhánh 2a khi hóa đơn đã thuộc đợt tất toán phát hành | Điều kiện chặn hủy `2a` `FE8`/`BE3` (`UC-21 2a`) | Trả `409 BILL_LOCKED_IN_SETTLEMENT` (kể cả đợt `COMPLETED_BY_NETTING`) và dẫn sang đợt liên quan |
| TC-31 | Chặn hủy nhánh 2b khi hóa đơn có khoản chuyển chờ xác nhận hoặc đối chiếu | Điều kiện chặn hủy `2b` `BE3`/`FE8` (`UC-21 2b`) | Trả `409 BILL_HAS_PENDING_TRANSFER` buộc xử lý đối soát khoản chuyển trước khi hủy |
| TC-32 | Chặn hủy nhánh 2c với ưu tiên cao nhất khi đã thực nhận tiền và đua tranh | Thứ tự ưu tiên `2c > 2b > 2a` `BE3` (`UC-21 2c, 4a`) | Trả `409 BILL_HAS_CONFIRMED_RECEIPT` (không mở `MR-01`) và khóa dòng khi đua với phát hành đợt |
| TC-33 | Tra cứu tiếng Việt không dấu xếp hạng 4 tầng kết hợp 4 bộ lọc mặt hàng | Chuẩn hóa & Tìm kiếm `AI9`/`BE6`/`FE7` (`UC-06`) | Tái lập thứ tự xếp hạng trên 50 truy vấn và bắt lỗi `422` khi khoảng ngày/đơn giá đảo ngược |
| TC-34 | Đối chiếu lịch sử giá tách riêng theo đơn vị tính và mở hóa đơn nguồn | Lịch sử giá `FE7`/`BE6` (`UC-06 7a`, `HD07 §2.2`) | Không gộp chéo đơn giá giữa `ly` và `túi`, điều hướng đúng hóa đơn nguồn trong phạm vi quyền |
| TC-35 | Thống kê chi tiêu tháng theo phần thụ hưởng, phân loại và loại hóa đơn hủy | Thống kê tháng `FE7`/`BE6` (`UC-07`, `GT-02`) | Chỉ cộng `share_amount_vnd`, tách riêng tiền ứng hộ và tự động loại trừ hóa đơn `CANCELLED` |
| TC-36 | Danh sách thông báo, đánh dấu đã đọc độc lập và chặn đích mất quyền | Thông báo `DP10`/`BE7` (`UC-19`, `NFR-11`) | Đọc thông báo không tự duyệt phần/nhận tiền; chặn điều hướng khi mất quyền xem tài nguyên |
| TC-37 | Điều hướng sâu từ thông báo lời mời nhóm và khoản chuyển đúng màn đích | Deep-link Thông báo `DP10`/`BE7`/`FE9`–`FE10` (`UC-19`) | Mở đúng màn phản hồi `INVITATION` và đối soát `TRANSFER` sau kiểm quyền, không báo `403` nhầm |

## 3.2. Đặc tả chi tiết các test case

### 3.2.1. Cụm 1 — Xác thực tài khoản, OTP 6 số & Chế độ Khách cô lập (`TC-01`–`TC-05`)

#### TC-01 — Bắt đầu chế độ Khách ngoại tuyến, tạo hóa đơn cục bộ và chặn truy cập chức năng Nhóm

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-01` — Bắt đầu chế độ Khách ngoại tuyến, tạo hóa đơn cục bộ và chặn truy cập chức năng Nhóm |
| Related Use case | `UC-01`; `FR-001`, `FR-005`, `FR-006`, `BR-07` (`Ca T2 #4`) |
| Context | *(Phụ trách chính: DP — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `guest_sqlite_test.dart`, `router_guard_test.dart` & E2E Cảnh 1)* |
| Result | *(Chờ xác nhận)* |

#### TC-02 — Đăng ký tài khoản mới hợp lệ và kích hoạt phiên JWT qua mã OTP email 6 số

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-02` — Đăng ký tài khoản mới hợp lệ và kích hoạt phiên JWT qua mã OTP email 6 số |
| Related Use case | `UC-02`; `FR-002`, `GT-05` (`Ca T2 #3`) |
| Context | *(Phụ trách chính: DP, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `auth_flow_test.dart` & `tests/test_auth.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-03 — Từ chối OTP sai/hết hạn, chặn gửi lại trong 60s và trả 401 khi thiếu/hết hạn JWT

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-03` — Từ chối OTP sai/hết hạn (`OTP_MAX_ATTEMPTS`), chặn gửi lại trong 60s (`429`) và trả `401` khi hết phiên |
| Related Use case | `UC-02`, `UC-03`; `FR-003`, `HD04 §1` (`Ca T2 #3`) |
| Context | *(Phụ trách chính: DP, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `auth_flow_test.dart` & `tests/test_auth.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-04 — Từ chối đăng ký email đã xác minh trùng và mật khẩu ngắn dưới 8 ký tự

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-04` — Từ chối đăng ký email đã xác minh trùng (`409 EMAIL_ALREADY_EXISTS`) và mật khẩu `< 8` ký tự (`422`) |
| Related Use case | `UC-02`; `FR-002`, `GT-05` (`Ca T2 #3`) |
| Context | *(Phụ trách chính: DP, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_auth.py` & Widget test)* |
| Result | *(Chờ xác nhận)* |

#### TC-05 — Đăng xuất tài khoản xóa JWT và cache đọc nhưng bảo toàn kho Khách SQLite

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-05` — Đăng xuất tài khoản xóa JWT và `account_read_cache` theo user nhưng bảo toàn kho Khách SQLite |
| Related Use case | `UC-01`, `UC-03`, `HT-02`; `GT-04` (`Ca T2 #4`) |
| Context | *(Phụ trách chính: DP — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `guest_sqlite_test.dart` & `auth_flow_test.dart`)* |
| Result | *(Chờ xác nhận)* |

### 3.2.2. Cụm 2 — Lập hóa đơn, chia đồng dư VND & quyền đọc kho (`TC-06`–`TC-11`)

#### TC-06 — Lập và xác nhận hóa đơn nhóm H01 sinh nguyên tử sổ nguồn nghĩa vụ

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-06` — Lập và xác nhận hóa đơn nhóm `H01` (`360.000đ`) sinh nguyên tử `obligation_ledger`, không tạo tự nợ |
| Related Use case | `UC-04`; `FR-005`, `FR-014`, `BR-01`, `UI-05`–`UI-07`, `UI-11`–`UI-13` |
| Context | Người dùng `An` (`01930000-0000-7000-8000-000000000001`) đã đăng nhập phiên `authenticated` và là thành viên nhóm *Nhà chung* (`01930000-0000-7000-8100-000000000001`) cùng `Bình` (`...0002`) và `Chi` (`...0003`); đang mở màn hình tạo hóa đơn `/bills/new` (`BillEditorScreen`). |
| Input Data | Tiêu đề: `"Bữa tối nhà mình"`, nơi mua: `"Quán Nhà"`, ngày mua: `"2026-11-07"`, phạm vi: `GROUP` (*Nhà chung*), người ứng khóa theo chủ hóa đơn `An`. Ba dòng hàng: (1) `Pizza` (`1 phần × 180.000đ`, người hưởng `An, Bình, Chi`); (2) `Mì` (`1 phần × 120.000đ`, người hưởng `Bình`); (3) `Nước` (`3 ly × 20.000đ`, người hưởng `An, Chi`). |
| Expected Output | Khi đang lưu nháp (`DRAFT`), danh sách `obligations` rỗng (`0` nghĩa vụ nợ theo `BR-01`). Sau khi bấm *Chốt hóa đơn*, hóa đơn chuyển sang `CONFIRMED` (`total_amount_vnd = 360000`, `payment_status = UNPAID`), phần thụ hưởng khớp `An = 90.000đ`, `Bình = 180.000đ`, `Chi = 90.000đ`; sinh đúng 2 bản ghi nợ mở (`Bình → An: 180.000đ`, `Chi → An: 90.000đ`), không sinh bản ghi tự nợ `An → An`, và màn chi tiết `/bills/:id` khóa chỉnh sửa dòng hàng. |
| Test steps | 1. Mở `/bills/new`, nhập tiêu đề, nơi mua, ngày mua `2026-11-07`, chọn phạm vi *Nhóm* (*Nhà chung*) và bấm *Tiếp tục* (`Key('next-step')`).<br>2. Bấm *Thêm món* (`Key('add-item')`), lần lượt nhập 3 dòng hàng `Pizza`, `Mì`, `Nước` cùng danh sách người hưởng tương ứng trong `BillItemDialog`.<br>3. Bấm *Lưu nháp* và kiểm tra hóa đơn ở trạng thái `DRAFT`, chưa phát sinh nghĩa vụ.<br>4. Chuyển sang Bước 3 *Xem lại phần chia*, đối chiếu dòng `Phần tự dùng • không tạo tự nợ: 90.000 đ` và bấm *Chốt hóa đơn*.<br>5. Kiểm tra màn `BillDetailScreen` đã khóa sửa và đối chiếu JSON/model `obligations`. |
| Actual Output | Ca kiểm thử `H01 manual three items, shares 90/180/90, confirm and locked detail` trong `test/features/bills/fe2_flow_test.dart`, `H01 round trip preserves authoritative data and meta exactly` trong `test/features/bills/bills_test.dart` và `confirmBill POST /bills/{id}/confirm` trong `test/features/bills/remote_bill_repository_test.dart` đều pass (nằm trong suite `321/321` tests trên `main` `091c865`, kế thừa từ `278/278` tại `PR #25`, exit code `0`, biên bản `fe_widget_verification.md`): phần chia hiển thị đúng `90.000 đ / 180.000 đ / 90.000 đ`, sinh đúng 2 nghĩa vụ `180.000đ` và `90.000đ`, `0` tự nợ cho `An`, màn chi tiết hiển thị khóa chỉnh sửa. *(Phần kiểm thử tích hợp DB PostgreSQL đối ứng thuộc `tests/test_bills_cancel.py` của `BE12` và E2E của `DP11`).* |
| Result | `Passed` |

#### TC-07 — Chia đều 100.000đ cho 3 người phân bổ đồng dư +1đ theo thứ tự từ điển ID

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-07` — Chia đều `100.000đ` cho 3 người (`An`, `Bình`, `Chi` khi `Bình` ứng) phân đồng dư `+1đ` cho `An` |
| Related Use case | `UC-04`; `FR-012`, `BR-02`, `UI-12`, `UI-63` (`Ca T2 #1`) |
| Context | Ba người hưởng hợp lệ gồm `An` (`01930000-0000-7000-8000-000000000001`), `Bình` (`...0002`) và `Chi` (`...0003`), trong đó người ứng tiền hóa đơn là `Bình` (`payer_id = ...0002`), kiểm tra quy tắc chia đồng dư độc lập với người ứng tiền. |
| Input Data | Dòng hàng có `line_total_vnd = 100000`, danh sách `beneficiaryIds` đầu vào truyền theo thứ tự lộn xộn `[Chi (...0003), Bình (...0002), An (...0001)]`. |
| Expected Output | Bộ chia sắp xếp `beneficiary_id` chữ thường tăng dần theo mã ASCII (`...0001 < ...0002 < ...0003`), tính thương nguyên `33.333đ` và dư `1đ`, gán `+1đ` cho ID nhỏ nhất là `An` (`33.334đ`), còn `Bình = 33.333đ`, `Chi = 33.333đ` (bất kể `Bình` là người ứng tiền); tổng phân bổ bảo toàn đúng `100.000đ` và khớp tuyệt đối giữa Dart và Python. |
| Test steps | 1. Gọi `splitAmountVnd(lineTotalVnd: 100000, beneficiaryIds: [chi, binh, an])` trên miền Flutter (`BillSplitter`).<br>2. Mở `BillEditorScreen` với phiên đăng nhập của `Bình` (`userId = BillFixtures.binh`), thêm món `100.000đ` chọn đủ 3 người hưởng `An, Bình, Chi` và mở Bước 3 xem lại phần chia (`UI-63`).<br>3. Đối chiếu phần chia của từng người và tổng cộng; đối chiếu chéo hàm `split_amount_vnd` phía Python. |
| Actual Output | Các ca `BR-02: Bình advances, An receives remainder, sum preserved` và `split validates IDs, normalizes ASCII and permits zero` trong `test/features/bills/bills_test.dart` (cùng ca tương đương trong `src/backend/tests/test_core_refactor_units.py`) đều pass (`fe_widget_verification.md`): kết quả trả chính xác `{An: 33334, Bình: 33333, Chi: 33333}`, tổng `100.000đ`, không phụ thuộc thứ tự truyền mảng hay người ứng tiền. |
| Result | `Passed` |

#### TC-08 — Chặn lưu dòng hàng có thành tiền lẻ VND hoặc đơn giá âm

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-08` — Chặn lưu dòng hàng có tích `unit_price_vnd × quantity` lẻ VND (`0.3333 × 10001`) hoặc giá âm |
| Related Use case | `UC-04`; `FR-007`, `GT-07`, `HD03 §1.1`, `UI-07` |
| Context | Người dùng đang mở hộp thoại thêm/sửa dòng hàng `BillItemDialog` trên `BillEditorScreen` hoặc tạo dữ liệu đầu vào qua `ExactQuantity` / `BillItemInput`. |
| Input Data | (a) Cặp hợp lệ thập phân ra VND nguyên: `quantity = "0.5"`, `unit_price_vnd = 50000` và `quantity = "0.33"`, `unit_price_vnd = 10000`; (b) Cặp không hợp lệ ra lẻ VND: `quantity = "0.3333"`, `unit_price_vnd = 10001` (`3333,3333đ`); (c) Đơn giá âm `-10000`, số lượng `0` hoặc quá 4 chữ số thập phân `"1.23456"`. |
| Expected Output | Nhóm (a) được chấp nhận chính xác bằng số học nguyên tỷ lệ `10^4` (`25.000đ` và `3.300đ`, không sai số dấu phẩy động). Nhóm (b) và (c) bị từ chối ngay tại `ExactQuantity` / `BillItemDialog` (báo lỗi thành tiền phải là số nguyên VND / giá và số lượng dương), nút lưu dòng không ghi vào bản nháp và không gửi request lỗi lên máy chủ. |
| Test steps | 1. Kiểm tra `ExactQuantity.tryLineTotalVnd` với `"0.5" × 50000`, `"0.33" × 10000` và `"0.3333" × 10001`.<br>2. Mở `BillItemDialog` trên `/bills/new`, nhập số lượng `"0.3333"` và đơn giá `"10001"`, bấm *Lưu*.<br>3. Thử tiếp với đơn giá `"-10000"` hoặc số lượng `"0"`, kiểm tra thông báo lỗi tại ô nhập.<br>4. Sửa lại thành `"0.5"` và `"50000"`, bấm *Lưu* và kiểm tra dòng hàng xuất hiện với thành tiền `25.000 đ`. |
| Actual Output | Ca `exact decimal accepts all integer products, rejects fractional VND` và `wire money rejects double and enum rejects unknown values` trong `test/features/bills/bills_test.dart` cùng ca validation dòng hàng trong `test/features/bills/fe2_flow_test.dart` (và unit test Python `test_core_refactor_units.py`) pass 100% (`fe_widget_verification.md`): `0.3333 × 10001`, số âm và `double` bị chặn triệt để, trong khi `0.5 × 50000 = 25000` được lưu chính xác. |
| Result | `Passed` |

#### TC-09 — Cưỡng chế phạm vi PERSONAL chỉ cho phép chủ hóa đơn thụ hưởng

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-09` — Cưỡng chế phạm vi `PERSONAL`: từ chối người hưởng khác chủ HĐ hoặc `group_id != null` (`422`) |
| Related Use case | `UC-04`; `FR-006`, `HD03 §1.2` (`Ca T2 #2`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_bills_cancel.py` & `bills_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-10 — Quyền đọc `can_view_bill` nhất quán trên cả danh sách và chi tiết

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-10` — Quyền đọc `can_view_bill`: ẩn bản nháp chưa mở khai phần, nháp Thùng rác và đoán ID ngoài quyền (`404`) |
| Related Use case | `UC-05`; `FR-016`, `FR-042` (`Ca T2 #2`, `#3`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_bills_cancel.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-11 — Gửi lặp yêu cầu xác nhận hóa đơn cùng `Idempotency-Key` khi mạng chập chờn

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-11` — Gửi lặp yêu cầu xác nhận hóa đơn cùng `Idempotency-Key` khi timeout không sinh bản ghi nợ lần hai |
| Related Use case | `UC-04`, `HT-02`; `FR-014`, `FR-043`, `NFR-05` |
| Context | *(Phụ trách chính: BE, FE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_notifications_qr_idempotency.py` & `fe2_flow_test.dart`)* |
| Result | *(Chờ xác nhận)* |

### 3.2.3. Cụm 3 — Quét hóa đơn OCR on-device & gợi ý thông minh (`TC-12`–`TC-16`)

#### TC-12 — Nhận dạng ảnh hóa đơn rõ nét trên Android khi tắt mạng và đưa vào bản nháp

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-12` — Nhận dạng ảnh hóa đơn rõ nét trên Android khi tắt mạng, trích dòng hàng và đưa vào nháp |
| Related Use case | `UC-04`, `HT-01`; `FR-008`–`010`, `NFR-03`, `NFR-07` |
| Context | *(Phụ trách chính: AI — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: AI — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: AI — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: AI — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `test/ai/`, `ocr_flow_test.dart` & E2E Cảnh 3)* |
| Result | *(Chờ xác nhận)* |

#### TC-13 — Hóa đơn mờ thiếu đơn giá hoặc số lượng giữ nguyên `null` và khóa nút Áp dụng

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-13` — Hóa đơn mờ thiếu đơn giá/số lượng giữ `null`, gắn `needs_review = true` và khóa nút Áp dụng |
| Related Use case | `UC-04`, `HT-01`; `FR-009`, `FR-010`, `HD05 §3` (`Ca T2 #5`) |
| Context | *(Phụ trách chính: AI — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: AI — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: AI — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: AI — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `ocr_flow_test.dart` & `test/ai/`)* |
| Result | *(Chờ xác nhận)* |

#### TC-14 — Phát hiện chênh lệch 30.000đ giữa tổng in và tổng dòng đọc được

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-14` — Phát hiện chênh lệch `30.000đ` giữa tổng in (`360.000đ`) và tổng dòng (`330.000đ`), sửa dòng Nước khớp tổng |
| Related Use case | `UC-04 5b`, `HT-01`; `FR-010`, `UI-09`/`UI-10` (`Ca T2 #5`) |
| Context | *(Phụ trách chính: AI, FE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: AI — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: AI — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: AI — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `ocr_flow_test.dart` & E2E Cảnh 3)* |
| Result | *(Chờ xác nhận)* |

#### TC-15 — Tự động gợi ý phân loại mặt hàng theo từ khóa nhiều từ nhất và bảo toàn sửa tay

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-15` — Tự động gợi ý phân loại mặt hàng theo từ khóa dài nhất (`AI4`) và bảo toàn lựa chọn sửa tay |
| Related Use case | `UC-04`; `FR-011`, `BR-08` |
| Context | *(Phụ trách chính: AI — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: AI — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: AI — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: AI — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `test/ai/` & `fe2_flow_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-16 — Gợi ý tổ hợp người hưởng từ lịch sử hóa đơn nhóm và lọc người ngoài phạm vi

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-16` — Gợi ý tổ hợp người hưởng từ lịch sử hóa đơn `CONFIRMED` cùng nhóm (`AI5`), lọc ngoài phạm vi |
| Related Use case | `UC-04`; `FR-013`, `HD05 §2` |
| Context | *(Phụ trách chính: AI — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: AI — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: AI — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: AI — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `test/ai/` & `fe2_flow_test.dart`)* |
| Result | *(Chờ xác nhận)* |

### 3.2.4. Cụm 4 — Quản lý nhóm, lời mời & khai–duyệt phần thụ hưởng (`TC-17`–`TC-21`)

#### TC-17 — Tạo nhóm mới, gửi lời mời qua email và xác nhận tư cách thành viên khi chấp nhận

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-17` — Tạo nhóm mới (`OWNER`), gửi lời mời qua email cho `Mai` và chỉ khi chấp nhận mới tạo thành viên |
| Related Use case | `UC-08`, `UC-09`; `FR-022`, `FR-023`, `GT-03`, `UI-18`–`UI-21`, `UI-52`–`UI-53`, `UI-65` |
| Context | Tài khoản `Chi` (`...0003`) và `Mai` (`01930000-0000-7000-8000-000000000004`, email `mai@example.com`) đã xác minh; `Mai` chưa thuộc nhóm mới và đang có lời mời chờ phản hồi tại `/groups`. |
| Input Data | (1) `Chi` tạo nhóm tên `"Nhóm đi Đà Lạt"`, mô tả `"Chuyến đi cuối tuần tháng 12"`, sau đó cập nhật mô tả thành `"Chuyến đi Đà Lạt 3N2Đ"` và gửi lời mời tới `"MAI@Example.com"`; (2) `Mai` chấp nhận lời mời vào *Nhà chung* (`ACCEPT`) và từ chối lời mời vào *Nhóm cà phê sáng* (`DECLINE`). |
| Expected Output | Nhóm mới lưu thành công với `Chi` mang vai trò `OWNER` (*Chủ nhóm*), không hiển thị các thao tác ngoài MVP (`MR-07`: lưu trữ, rời nhóm, xóa thành viên). Email mời được chuẩn hóa chữ thường `mai@example.com`, sinh lời mời `PENDING` chưa thêm ngay `Mai` vào `members` (`GT-03`). Khi `Mai` bấm *Chấp nhận lời mời*, ứng dụng cập nhật trạng thái `ACCEPTED`, mở `/groups/:id` với `Mai` là `MEMBER` và hiện thẻ nhóm tại `/groups`; khi bấm *Từ chối*, lời mời chuyển sang `DECLINED` và nhóm đó không xuất hiện trong danh sách của `Mai`. |
| Test steps | 1. Đăng nhập `Chi`, mở `/groups`, bấm *Tạo nhóm* (`Key('open-create-group')`), nhập tên/mô tả trên `/groups/new` và bấm *Tạo nhóm và mời người* (`Key('submit-create-group')`).<br>2. Tại `GroupDetailScreen` (`/groups/:id`), kiểm tra huy hiệu *Chủ nhóm*, mở sửa thông tin (`Key('toggle-edit-group')`), lưu mô tả mới (`PATCH /groups/:id`) và kiểm tra không có nút `MR-07`.<br>3. Nhập `mai@example.com` vào ô mời (`Key('invite-member-email')`) và bấm *Gửi lời mời* (`Key('send-group-invitation')`).<br>4. Chuyển sang phiên `Mai` tại `/groups`, bấm *Chấp nhận lời mời* trên lời mời thứ nhất, kiểm tra `Mai` có mặt trong danh sách thành viên nhóm.<br>5. Quay lại `/groups`, bấm *Từ chối* trên lời mời thứ hai và kiểm tra nhóm đó không được thêm vào danh sách *Nhóm của bạn*. |
| Actual Output | Ba ca kiểm thử `RemoteGroupRepository sends HD04 endpoints/idempotency keys...`, `TC-17 (UI-18..UI-21, UI-53): Owner creates group, edits info, invites Mai by email, and sees zero MR-07 controls` và `TC-17 (UI-18, UI-52, UI-65): Mai accepts one invitation to join group and declines another cleanly` trong `test/features/groups/fe3_groups_claims_test.dart` đều pass (`fe_widget_verification.md`): `POST /groups`, `PATCH /groups/:id`, `POST /groups/:id/invitations` và `POST /invitations/:id/respond` khớp đúng hợp đồng `HD04`, không lộ điều khiển `MR-07`. *(Kiểm thử tích hợp PostgreSQL đối ứng thuộc `tests/test_groups_claims.py` của `BE12`).* |
| Result | `Passed` |

#### TC-18 — Chặn thành viên thường sửa nhóm hoặc mời người mới và chặn mời trùng thành viên

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-18` — Chặn `MEMBER` sửa nhóm/mời người (`403 FORBIDDEN`) và chặn mời trùng thành viên (`409 ALREADY_MEMBER`) |
| Related Use case | `UC-08`, `UC-09`; `FR-023`, `FR-042` (`Ca T2 #3`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_groups_claims.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-19 — Mở khai phần nháp H02, gửi đề nghị song song và duyệt độc lập theo `content_version`

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-19` — Mở khai phần nháp `H02`, `Bình` & `Chi` gửi song song; chủ HĐ duyệt `Bình` không lỗi `content_version` của `Chi` |
| Related Use case | `UC-10`, `UC-11`, `UC-12`; `FR-024`–`026`, `HD01 §3`, `UI-16`–`UI-17`, `UI-42`–`UI-43` (`Ca T2 #13`) |
| Context | Hóa đơn nháp nhóm `H02` (`id = 01930000-0000-7000-8200-000000000002`, chủ hóa đơn `An`, thuộc nhóm *Nhà chung*, gồm 3 món `Pizza`, `Mì`, `Nước`) đang ở trạng thái `DRAFT`, `version = 1`, `content_version = 1`. |
| Input Data | `An` mở yêu cầu khai phần cho `H02`; `Bình` gửi đề nghị chọn `[Pizza, Mì]` với `expected_content_version = 1`; đồng thời `Chi` gửi đề nghị chọn `[Pizza, Nước]` với `expected_content_version = 1`; sau đó `An` lần lượt bấm duyệt phần của `Bình` rồi duyệt phần của `Chi`. |
| Expected Output | Yêu cầu khai phần mở ở trạng thái `OPEN`; cả hai đề nghị song song đều mang `PENDING` và chưa sinh bất kỳ dòng `obligation_ledger` nào (`BR-01`). Khi `An` duyệt đề nghị của `Bình` (`APPROVE`), `bill.version` tăng nhưng `bill.content_version` giữ nguyên bằng `1`, nhờ đó đề nghị đang chờ của `Chi` vẫn hợp lệ (không bị `SUPERSEDED` hay báo lỗi `409 CONTENT_VERSION_CONFLICT`) và được `An` duyệt tiếp thành công trên cùng nháp `H02`. |
| Test steps | 1. Đăng nhập `An`, mở `/bills/01930000-0000-7000-8200-000000000002/claims` (hoặc bấm `Key('editor-open-claims')` từ Bước 2 sửa nháp) và bấm *Gửi yêu cầu chọn món* (`Key('open-claim-request-cta')`).<br>2. `Bình` và `Chi` cùng gửi đề nghị khai phần ứng với `expectedContentVersion = 1`.<br>3. Trên màn `BillClaimsScreen` của `An`, chọn dòng `Bình` (`Key('claim-member-row-...')`) và bấm *Duyệt phần của Bình* (`Key('approve-proposal-...')`).<br>4. Kiểm tra `billContentVersion` vẫn bằng `1`, chọn tiếp dòng `Chi` và bấm *Duyệt phần của Chi*.<br>5. Kiểm tra `H02` vẫn ở trạng thái `DRAFT` và `obligations` rỗng cho tới khi chủ hóa đơn chính thức bấm chốt hóa đơn. |
| Actual Output | Ca kiểm thử `TC-19 (UI-16..UI-17, UI-42..UI-43): Owner opens claims on H02 and approves parallel member proposals without content_version conflict or premature debt` trong `test/features/groups/fe3_groups_claims_test.dart` (cùng unit test quy tắc tăng `content_version` tại `src/backend/tests/test_core_refactor_units.py`) pass 100% (`fe_widget_verification.md`): duyệt `Bình` giữ `billContentVersion == 1`, duyệt tiếp `Chi` thành công không xung đột, `obligations` rỗng khi `H02` còn là `DRAFT`. |
| Result | `Passed` |

#### TC-20 — Sửa dòng hàng tăng `content_version` vô hiệu đề nghị cũ và chặn gửi đề nghị trễ

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-20` — Sửa dòng hàng tăng `content_version` chuyển đề nghị sang `SUPERSEDED` và chặn gửi đề nghị trễ (`409`) |
| Related Use case | `UC-10 2c`, `UC-11 6a`; `HD03 §3.1` (`Ca T2 #13`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_groups_claims.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-21 — Chủ hóa đơn từ chối đề nghị bắt buộc lý do, hỗ trợ Không sử dụng và chặn duyệt thay

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-21` — Từ chối đề nghị bắt buộc nhập lý do, hỗ trợ *Không sử dụng* và chặn Chủ nhóm duyệt thay Chủ HĐ (`403`) |
| Related Use case | `UC-11 3a`, `UC-12 2a/3a`; `FR-026`, `FR-042`, `UI-14`–`UI-15`, `UI-66`–`UI-67` |
| Context | Nháp nhóm `H02` do `An` làm chủ hóa đơn (`owner_id = An`, dù `Chi` là `OWNER` của nhóm *Nhà chung*) đang mở yêu cầu khai phần `OPEN`; `Chi` đã gửi một đề nghị chọn món `Nước` đang ở trạng thái `PENDING`. |
| Input Data | (1) `An` bấm từ chối đề nghị của `Chi` với ô lý do rỗng `""`; (2) `An` nhập lý do `"Chi không dùng món Nước tối qua"` rồi xác nhận từ chối; (3) `Chi` mở màn `/claims/:requestId`, kiểm tra quyền duyệt và bật tùy chọn *Không sử dụng món nào* (`not_used = true`, `selected_item_ids = []`) rồi gửi lại. |
| Expected Output | Khi lý do rỗng, giao diện chặn gửi và hiển thị cảnh báo bắt buộc nhập lý do (`422` nếu gọi thẳng repository). Khi có lý do hợp lệ, đề nghị chuyển sang `REJECTED` lưu kèm `reject_reason`. Khi `Chi` (dù là Chủ nhóm *Nhà chung* nhưng không phải chủ hóa đơn `H02`) mở màn khai phần, ứng dụng chỉ hiển thị giao diện thành viên (tuyệt đối không có nút duyệt/từ chối của chủ HĐ), hiện rõ banner `Yêu cầu chọn lại phần dùng` kèm lý do `"Chi không dùng món Nước tối qua"`, và cho phép gửi lại đề nghị `not_used = true` (`0đ`) về trạng thái `PENDING`. |
| Test steps | 1. Đăng nhập `An` tại `/bills/${H02}/claims`, chọn đề nghị của `Chi`, bấm *Yêu cầu Chi chọn lại* (`Key('reject-proposal-...')`) rồi bấm xác nhận ngay khi chưa nhập lý do (`Key('confirm-reject-proposal')`) để kiểm tra chặn rỗng.<br>2. Nhập `"Chi không dùng món Nước tối qua"` vào `Key('reject-proposal-reason')` và bấm xác nhận.<br>3. Chuyển sang phiên `Chi` mở route `/claims/:requestId`, kiểm tra hiển thị `Key('claim-rejected-banner')` với đúng nội dung lý do và xác nhận không tồn tại nút `approve-proposal-*`.<br>4. Tích `Key('claim-not-used-toggle')` (*Không sử dụng món nào*) và bấm *Gửi phần của tôi* (`Key('submit-my-claim')`).<br>5. Kiểm tra banner `Key('claim-pending-banner')` hiển thị trạng thái *Chờ duyệt* và payload lưu `notUsed == true`, `selectedItemIds == []`. |
| Actual Output | Ca kiểm thử `TC-21 (UI-14..UI-15, UI-66..UI-67): Reject requires mandatory reason; member sees reason on /claims/:requestId and resubmits Không sử dụng (0 đ)` trong `test/features/groups/fe3_groups_claims_test.dart` pass 100% (`fe_widget_verification.md`): chặn từ chối rỗng, hiển thị đúng lý do từ chối trên `/claims/:requestId`, ẩn quyền duyệt đối với người không phải chủ hóa đơn và gửi lại thành công `notUsed = true` (`selectedItemIds` rỗng). *(Kiểm chứng chặn `403` phía API thuộc `tests/test_groups_claims.py` của `BE12`).* |
| Result | `Passed` |

### 3.2.5. Cụm 5 — Sổ nguồn công nợ, bù trừ tất toán, QR private & đối soát thanh toán (`TC-22`–`TC-27`)

#### TC-22 — Bù trừ nợ chéo 3 bên, quyền phát hành đợt nhóm và chống giữ chỗ trùng nguồn

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-22` — Bù trừ nợ chéo 3 bên và phát hành đợt nhóm bởi `OWNER`: giữ đúng số dư khi chưa trả, chặn trùng nguồn (`409`) |
| Related Use case | `UC-13`, `UC-14`; `FR-027`–`032`, `BR-04`, `BR-05` (`Ca T2 #10`) |
| Context | *(Phụ trách chính: BE, FE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_settlements_ledger.py` & `fe4_fe5_settlement_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-23 — Phát hành tất toán khi nợ chéo triệt tiêu hoàn toàn về 0đ

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-23` — Phát hành tất toán khi nợ chéo triệt tiêu hoàn toàn về `0đ` (`COMPLETED_BY_NETTING`) |
| Related Use case | `UC-14 5a`; `FR-030`, `FR-031`, `BR-04` (`Ca T2 #11`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_be4_calculator.py` & `tests/test_settlements_ledger.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-24 — Lưu thông tin nhận tiền, tải ảnh QR private đúng quyền và chặn Path Traversal

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-24` — Lưu thông tin nhận tiền, tải QR private cho bên trả (`200`), giữ QR khi sửa STK và chặn ngoài quyền (`404`) |
| Related Use case | `UC-15`, `UC-16`; `FR-033`–`035`, `FR-042`, `NFR-02` (`Ca T2 #14`) |
| Context | *(Phụ trách chính: BE, FE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_notifications_qr_idempotency.py` & `fe4_fe5_settlement_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-25 — Trên H01, người trả mở thông tin chuyển khoản rồi báo đã chuyển giữ nguyên số dư

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-25` — Trên `H01`, bên trả xem QR/STK, mở app ngân hàng và bấm `report-paid` giữ nguyên số dư công nợ |
| Related Use case | `UC-16`, `UC-17`; `FR-035`, `FR-036`, `BR-06`, `UI-29`–`UI-33` (`Ca T2 #6`) |
| Context | Đợt tất toán nhóm *Nhà chung* cho hóa đơn `H01` đã được `Chi` (`OWNER`) phát hành ở trạng thái `ISSUED` gồm 2 khoản chuyển `UNREPORTED` (`Bình → An: 180.000đ` và `Chi → An: 90.000đ`); `An` đã cấu hình sẵn hồ sơ nhận tiền kèm ảnh QR private hợp lệ. |
| Input Data | Người trả mở màn chi tiết khoản chuyển `/transfers/:id`, bấm *Mở ứng dụng ngân hàng* (`Key('open-bank-app')`), mở màn xem mã QR `/transfers/:id/qr` (`Key('open-transfer-qr')`), quay lại nhập ghi chú chuyển khoản và bấm *Tôi đã chuyển \<số tiền\>* (`Key('report-paid-button')`). |
| Expected Output | (1) Khi bấm mở ứng dụng ngân hàng ngoài ExMa hoặc mở màn QR private (`getBytes('/transfers/:id/recipient-qr')`), trạng thái khoản chuyển vẫn giữ nguyên là `UNREPORTED` (không tự động báo đã trả). (2) Khi người trả bấm `report-paid`, khoản chuyển đổi sang `PENDING_CONFIRMATION`, nhưng số dư nợ mở trên `/debts/summary` vẫn giữ nguyên (`BR-06`, chờ `An` xác nhận thực nhận theo `UC-18`). (3) Giao diện không hiển thị bất kỳ nút rút lại báo chuyển nào thuộc phạm vi mở rộng `MR-05`. |
| Test steps | 1. Đăng nhập bên trả, mở `/transfers/:id` (`TransferDetailScreen`) và kiểm tra hiển thị tên ngân hàng, chủ TK, STK của `An`.<br>2. Bấm `Key('open-bank-app')` và kiểm tra `ExternalBankLauncher` được gọi nhưng `transfer.status` vẫn là `UNREPORTED`.<br>3. Bấm `Key('open-transfer-qr')` sang `/transfers/:id/qr` (`TransferQrScreen`), xác nhận widget ảnh `Key('recipient-qr-image')` hiển thị từ dữ liệu nhị phân rồi quay lại.<br>4. Nhập ghi chú vào `Key('report-paid-note-field')` và bấm `Key('report-paid-button')`.<br>5. Kiểm tra thông báo phản hồi giữ nguyên số dư, kiểm tra `myToPayVnd` chưa giảm và xác nhận không có nút *Rút lại* / *Hủy báo* (`MR-05`). |
| Actual Output | Ca kiểm thử `TC-25 (UI-29..UI-32): Payer Bình opens QR, launches bank app without status mutation, reports paid keeping balance unchanged, and sees zero MR-05 withdraw actions` trong `test/features/settlement/fe4_fe5_settlement_test.dart` pass 100% (`fe_widget_verification.md`): mở app ngân hàng và màn QR không tự đổi trạng thái `UNREPORTED`, sau `report-paid` trạng thái chuyển sang `PENDING_CONFIRMATION`, số dư `myToPayVnd` giữ nguyên `180.000đ` và không xuất hiện hành động `MR-05`. *(Phần kiểm thử PostgreSQL đối ứng thuộc `tests/test_settlements_ledger.py` của `BE12`).* |
| Result | `Passed` |

#### TC-26 — An xác nhận nhận đủ khoản 1/2 khấu trừ tức thì nợ của Chi về 0đ

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-26` — `An` xác nhận nhận đủ khoản `1/2` (`90.000đ` của `Chi`): khấu trừ tức thì về `0đ`, đợt ở `ISSUED (1/2)` |
| Related Use case | `UC-18`; `FR-037`, `FR-038`, `HD06 §1.3` (`Ca T2 #7`) |
| Context | *(Phụ trách chính: BE, FE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_settlements_ledger.py` & E2E Cảnh 5)* |
| Result | *(Chờ xác nhận)* |

#### TC-27 — Xác nhận đồng thời 2 khoản chuyển dưới khóa `FOR UPDATE` và chống khấu trừ kép

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-27` — Xác nhận đồng thời 2 khoản khác nhau đưa đợt về `COMPLETED (2/2)` và gửi lặp cùng 1 khoản chỉ trừ 1 lần |
| Related Use case | `UC-18`; `FR-039`, `FR-043`, `NFR-05`, `HD06 §2` (`Ca T2 #8`, `#9`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_settlements_ledger.py`)* |
| Result | *(Chờ xác nhận)* |

### 3.2.6. Cụm 6 — Thùng rác bản nháp & hủy hóa đơn có điều kiện (`TC-28`–`TC-32`)

#### TC-28 — Bỏ bản nháp H05 vào Thùng rác và khôi phục giữ nguyên ID cùng dòng hàng

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-28` — Bỏ bản nháp `H05` vào Thùng rác (`TRASHED`) và khôi phục về Kho giữ nguyên ID, dòng hàng |
| Related Use case | `UC-20`; `FR-045`, `BR-01`, `UI-68`–`UI-71` |
| Context | Bản nháp cá nhân `H05` (`id = 01930000-0000-7000-8200-000000000005`, tiêu đề `"Nháp đi chợ"`, dòng hàng `Đi chợ` `500.000đ`, `status = DRAFT`) đang hiển thị trong Kho hóa đơn `/bills` (kiểm chứng trên cả phiên Tài khoản lẫn kho Khách SQLite). |
| Input Data | Thao tác `POST /bills/${H05}/trash` kèm `expected_version = 1` từ màn chi tiết `/bills/${H05}`, chuyển sang tab phân đoạn *Thùng rác* (`/bills/trash`), rồi thao tác `POST /bills/${H05}/restore` kèm `expected_version = 2`. |
| Expected Output | Khi bỏ vào Thùng rác, `H05` chuyển sang `status = TRASHED`, biến mất khỏi `view=VAULT`, xuất hiện tại `view=TRASH` (`/bills/trash`), không sinh hay biến đổi công nợ và thống kê tháng. Khi bấm *Khôi phục*, `H05` quay lại `status = DRAFT` trong Kho hóa đơn, bảo toàn nguyên vẹn `id`, tiêu đề `"Nháp đi chợ"`, dòng hàng `Đi chợ` `500.000đ` để tiếp tục chỉnh sửa. |
| Test steps | 1. Tại `/bills`, mở bản nháp `H05`, bấm *Bỏ vào thùng rác* và xác nhận trong hộp thoại (`UI-68`, `UI-69`).<br>2. Kiểm tra `H05` không còn trong `/bills`; bấm thanh chuyển đổi phân đoạn `Key('segment-trash-tab')` sang `/bills/trash` (`UI-70`) và kiểm tra `H05` hiển thị tại đây.<br>3. Bấm *Khôi phục* trên `H05` (`UI-71`), chuyển lại `Key('segment-vault-tab')` về `/bills`.<br>4. Mở lại `H05`, kiểm tra `id`, `title`, danh sách dòng hàng `500.000đ` và trạng thái `DRAFT` được bảo toàn; kiểm tra thêm trường hợp timeout mạng khi bỏ/khôi phục giữ nguyên `Idempotency-Key`. |
| Actual Output | Các ca kiểm thử bỏ/khôi phục nháp và đối chiếu timeout trong `test/features/bills/fe8_flow_test.dart`, ca thanh phân đoạn `Vault <-> Trash segmented toggle` trong `test/features/groups/fe3_groups_claims_test.dart` và ca SQLite bền vững trong `test/features/guest/guest_sqlite_test.dart` đều pass (nằm trong suite `321/321` tests trên `main` `091c865`, kế thừa từ `278/278` tại `PR #25`, `fe_widget_verification.md`): `H05` chuyển `DRAFT → TRASHED → DRAFT` giữ nguyên ID và dòng hàng `500.000đ` trên cả tài khoản và khách SQLite. |
| Result | `Passed` |

#### TC-29 — Hủy hợp lệ hóa đơn CONFIRMED kèm lý do bắt buộc vô hiệu nghĩa vụ và giảm thống kê

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-29` — Hủy hợp lệ hóa đơn `CONFIRMED` kèm lý do: chuyển nghĩa vụ sang `VOIDED` (`0đ`) và giảm 1 lần chi tiêu chủ HĐ |
| Related Use case | `UC-21`; `FR-015`, `FR-046`, `BR-03`, `UI-72`–`UI-77` (`Ca T2 #12`) |
| Context | Hóa đơn `H01` (`360.000đ`, `An` tự dùng `90.000đ`, `Bình` nợ `180.000đ`, `Chi` nợ `90.000đ`) và hóa đơn cá nhân `Cà phê cùng ngày` (`60.000đ`) đều ở trạng thái `CONFIRMED`, chưa thuộc bất kỳ đợt tất toán nào và chưa có khoản báo chuyển/thực nhận tiền (`can_cancel = true`). Tổng chi tiêu tháng `2026-11` của `An` trước khi hủy là `150.000đ`. |
| Input Data | (1) Thử bấm xác nhận hủy trên `/bills/:id/cancel` khi lý do rỗng `""`; (2) Nhập lý do `"Nhập trùng hóa đơn"` và xác nhận hủy `H01` (hoặc hóa đơn cà phê `60.000đ`). |
| Expected Output | Để trống lý do bị chặn ngay trên form hủy. Khi nhập lý do hợp lệ, màn xem trước hủy (`UI-73`) hiển thị rõ các nghĩa vụ mở chuyển về `0đ` và mức giảm chi tiêu thống kê. Sau khi xác nhận hủy (`UI-74`, `UI-75`), hóa đơn chuyển sang `CANCELLED` (không xóa cứng, lưu nguyên tổng gốc `360.000đ`, `cancel_reason`, `cancelled_by`, `cancelled_at`), toàn bộ nghĩa vụ chuyển sang `VOIDED` với `remaining_amount_vnd = 0`, Kho hóa đơn hiện nhãn `Đã hủy · 0 đ còn mở ›`, và thống kê tháng `/stats` trừ đúng 1 lần phần chi tiêu thụ hưởng của hóa đơn vừa hủy. |
| Test steps | 1. Đăng nhập chủ hóa đơn `An`, mở `/bills/${H01}/cancel` (`BillCancelScreen`), kiểm tra màn xem trước hiển thị `Bình 180.000đ → 0đ`, `Chi 90.000đ → 0đ`.<br>2. Bấm xác nhận hủy khi chưa nhập lý do để kiểm tra validation bắt buộc lý do.<br>3. Nhập lý do `"Nhập trùng hóa đơn"`, bấm xác nhận hủy và kiểm tra màn chi tiết `UI-74` hiển thị đầy đủ lý do hủy, người hủy, thời điểm và các nghĩa vụ `VOIDED` (`0đ`).<br>4. Mở `/bills` (`UI-75`) kiểm tra vẫn truy cập được hóa đơn đã hủy; mở `/stats` (`UI-77`) và `/profile` (`UI-76`) kiểm tra chi tiêu tháng giảm đúng phần thụ hưởng của hóa đơn đã hủy. |
| Actual Output | Các ca hủy hợp lệ `H01` (kiểm tra bắt buộc lý do, xem trước hủy, `VOIDED` `0đ`, giữ lịch sử gốc và xử lý `VERSION_CONFLICT`/timeout) trong `test/features/bills/fe8_flow_test.dart` cùng ca `TC-35 & TC-29 (MonthlyStatsScreen UI-39, UI-77): ... excludes cancelled bills` trong `test/features/search_stats/fe7_search_stats_test.dart` đều pass (`fe_widget_verification.md`): nghĩa vụ về `0đ`, hóa đơn giữ nguyên nhật ký hủy và thống kê tháng loại trừ tức thì hóa đơn `CANCELLED`. *(Phần kiểm thử PostgreSQL đối ứng thuộc `tests/test_bills_cancel.py` của `BE12`).* |
| Result | `Passed` |

#### TC-30 — Chặn hủy nhánh 2a khi hóa đơn đã từng thuộc đợt tất toán phát hành

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-30` — Chặn hủy nhánh `2a` (`409 BILL_LOCKED_IN_SETTLEMENT`) khi hóa đơn đã thuộc đợt tất toán phát hành |
| Related Use case | `UC-21 2a`; `FR-047`, `HD03 §4.6`, `UI-78`–`UI-79` |
| Context | Hóa đơn `H01` (`CONFIRMED`, `360.000đ`) đã được đưa làm nguồn trong một đợt tất toán đã phát hành (`SettlementBatchSource` gắn với đợt `ISSUED` hoặc `COMPLETED_BY_NETTING`, `blocking_batch_id != null`). |
| Input Data | Chủ hóa đơn `An` mở màn hủy `/bills/${H01}/cancel` (gọi `getCancelPreview`) hoặc gửi yêu cầu `cancelBill` khi đợt tất toán vừa được phát hành đồng thời (`409 BILL_LOCKED_IN_SETTLEMENT`). |
| Expected Output | `CancelPreviewDto` trả `can_cancel = false`, `blocking_reason_code = BILL_LOCKED_IN_SETTLEMENT` kèm `blocking_batch_id`. Màn `BillCancelScreen` (`UI-78`, `UI-79`) khóa hoàn toàn thao tác hủy, giữ nguyên trạng thái `CONFIRMED` cùng các nghĩa vụ của `H01`, và hiển thị nút dẫn thẳng người dùng sang màn chi tiết đợt tất toán `/settlements/:id` (`SettlementDetailScreen`) để kiểm tra đợt trước; tuyệt đối không mở luồng hoàn tiền ngoài MVP (`MR-01`). |
| Test steps | 1. Cấu hình `H01` đã gắn với đợt tất toán đang hiệu lực (`blocking_batch_id = batch_01`, `blocking_reason_code = BILL_LOCKED_IN_SETTLEMENT`).<br>2. Mở `/bills/${H01}/cancel` với tư cách chủ hóa đơn `An`.<br>3. Kiểm tra màn chặn `UI-78` hiển thị thông báo hóa đơn đang nằm trong đợt tất toán và không cho phép bấm xác nhận hủy.<br>4. Bấm liên kết điều hướng sang `/settlements/batch_01` (`UI-79`) và kiểm tra hóa đơn `H01` vẫn giữ nguyên `status == CONFIRMED`. |
| Actual Output | Các ca kiểm thử chặn hủy nhánh `2a` (`BILL_LOCKED_IN_SETTLEMENT`), `2b` (`BILL_HAS_PENDING_TRANSFER`) và `2c` (`BILL_HAS_CONFIRMED_RECEIPT` không mở `MR-01`) trong `test/features/bills/fe8_flow_test.dart` (cùng unit test lưu nguồn cho cả `COMPLETED_BY_NETTING` trong `src/backend/tests/test_core_refactor_units.py`) pass 100% (`fe_widget_verification.md`): giao diện khóa nút hủy, bảo toàn nghĩa vụ `H01` và điều hướng đúng tới `/settlements/:id`. |
| Result | `Passed` |

#### TC-31 — Chặn hủy nhánh 2b khi hóa đơn có khoản chuyển đang chờ xác nhận hoặc đối chiếu

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-31` — Chặn hủy nhánh `2b` (`409 BILL_HAS_PENDING_TRANSFER`) khi có khoản chuyển `PENDING_CONFIRMATION`/`DISPUTED` |
| Related Use case | `UC-21 2b`; `FR-047`, `HD03 §4.6` |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_bills_cancel.py` & `fe8_flow_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-32 — Chặn hủy nhánh 2c với ưu tiên cao nhất khi đã có tiền thực nhận và đua tranh đồng thời

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-32` — Chặn hủy nhánh `2c` (`409 BILL_HAS_CONFIRMED_RECEIPT`) ưu tiên cao nhất và đua tranh hủy vs phát hành đợt |
| Related Use case | `UC-21 2c, 4a`; `FR-047`, `HD03 §4.6` (`Ca T2 #12`) |
| Context | *(Phụ trách chính: BE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: BE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: BE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: BE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `tests/test_bills_cancel.py` & `fe8_flow_test.dart`)* |
| Result | *(Chờ xác nhận)* |

### 3.2.7. Cụm 7 — Tra cứu thông minh, lịch sử giá, thống kê tháng & thông báo (`TC-33`–`TC-37`)

#### TC-33 — Chuẩn hóa tiếng Việt không dấu, xếp hạng 4 tầng và kiểm tra bộ lọc mặt hàng

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-33` — Chuẩn hóa tiếng Việt không dấu & xếp hạng 4 tầng kết hợp 4 bộ lọc; từ chối ngày/giá đảo ngược (`422`) |
| Related Use case | `UC-06`; `FR-018`, `FR-019`, `HD07 §1–2` (`Ca T2 #14`) |
| Context | *(Phụ trách chính: AI, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: AI — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: AI — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: AI — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `AI9`, `tests/test_search_stats.py` & `guest_sqlite_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-34 — Đối chiếu lịch sử giá tách riêng theo đơn vị tính và mở hóa đơn nguồn

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-34` — Đối chiếu lịch sử giá tách riêng chuỗi theo đơn vị (`Cà phê đen`: `ly` vs `túi`) và mở hóa đơn nguồn |
| Related Use case | `UC-06 7a`; `FR-020`, `HD07 §2.2`, `UI-36`–`UI-37` (`Ca T2 #14`) |
| Context | Người dùng `An` (hoặc Khách SQLite) có 3 hóa đơn `CONFIRMED` chứa mặt hàng chuẩn hóa `"ca phe den"` ở hai đơn vị tính khác nhau: (1) ngày `2026-11-01` mua `1 ly × 20.000đ` tại *Quán cóc*; (2) ngày `2026-11-05` mua `1 ly × 30.000đ` tại *Highlands*; (3) ngày `2026-11-10` mua `1 túi × 120.000đ` tại *Co.opmart*. |
| Input Data | Tra cứu không dấu `"ca phe den"` tại `/search`, sau đó mở màn lịch sử giá `/search/history?name=ca%20phe%20den&display=C%C3%A0%20ph%C3%AA%20%C4%91en`, chọn chip lọc `Đơn vị ly` (`Key('unit-chip-ly')`) và bấm vào dòng mua ngày `2026-11-05`. |
| Expected Output | Màn `PriceHistoryScreen` (`UI-37`) giữ đúng tên hiển thị có dấu mới nhất `"Cà phê đen"` và **tách riêng 2 thẻ chuỗi đơn vị** (`unit_groups`): nhóm `Đơn vị ly` (`2` lần mua, giá gần nhất `30.000đ`, lịch sử `20.000đ` và `30.000đ`) và nhóm `Đơn vị túi` (`1` lần mua, giá gần nhất `120.000đ`), tuyệt đối không gộp chung hay tính trung bình chéo giữa `ly` và `túi`. Khi chọn chip `ly`, chỉ chuỗi `ly` hiển thị; khi bấm vào dòng mua ngày `2026-11-05`, ứng dụng mở đúng màn chi tiết hóa đơn nguồn `/bills/cf_ly_30`. |
| Test steps | 1. Mở `/search`, nhập `"ca phe den"` vào `Key('search-query-field')`, kiểm tra kết quả hiển thị cả dòng `30.000 đ/ly` và `120.000 đ/túi`.<br>2. Điều hướng sang `/search/history` của mặt hàng `"ca phe den"`.<br>3. Kiểm tra đồng thời xuất hiện 2 thẻ `Key('unit-group-card-ly')` (*Đơn vị ly*) và `Key('unit-group-card-túi')` (*Đơn vị túi*) với số lần mua và đơn giá riêng biệt.<br>4. Bấm chip lọc `Key('unit-chip-ly')` và xác nhận thẻ `túi` được ẩn đi.<br>5. Bấm dòng lịch sử `Key('history-entry-item_ly_30')` và xác nhận điều hướng mở đúng hóa đơn nguồn `"Cà phê sáng"`. |
| Actual Output | Hai ca kiểm thử `GuestSearchStatsRepository (SQLite offline) separates unit_groups, keeps newest displayName...` và `TC-34 (PriceHistoryScreen UI-37): separates Đơn vị ly vs Đơn vị túi without cross-unit averaging and opens source bill` trong `test/features/search_stats/fe7_search_stats_test.dart` đều pass (`fe_widget_verification.md`): tách bạch hoàn toàn chuỗi `ly` (`2` lần: `20.000đ`, `30.000đ`) và `túi` (`1` lần: `120.000đ`) trên cả SQLite thật lẫn UI widget, điều hướng mở đúng hóa đơn nguồn. *(Kiểm thử API PostgreSQL đối ứng thuộc `tests/test_search_stats.py` của `BE12`).* |
| Result | `Passed` |

#### TC-35 — Thống kê chi tiêu tháng theo phần thụ hưởng, phân loại và loại trừ hóa đơn hủy

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-35` — Thống kê chi tiêu tháng theo ngày mua và `by_category`: cộng `share_amount_vnd`, loại hóa đơn `CANCELLED` |
| Related Use case | `UC-07`; `FR-021`, `GT-02`, `HD07 §3`, `UI-39`, `UI-64`, `UI-77` (`Ca T2 #14`) |
| Context | Trong kỳ tháng `2026-11`, người dùng `An` có hóa đơn nhóm `H01` (`status = CONFIRMED`, `purchase_date = 2026-11-07`, `An` ứng `360.000đ` nhưng phần thụ hưởng `share_amount_vnd` của `An` là `90.000đ`), hóa đơn cá nhân `Cà phê cùng ngày` (`CONFIRMED`, `60.000đ`), bản nháp `H05` (`DRAFT`, `500.000đ`), sau đó thực hiện hủy hóa đơn cà phê (`CANCELLED`). |
| Input Data | Mở màn `/stats` với kỳ `month = "2026-11"` (`MonthlyStatsScreen` `UI-39`), đối chiếu với biểu đồ 4 tháng trên `/profile` (`UI-64`); tiếp theo hủy hóa đơn cà phê `60.000đ` kèm lý do và tải lại `/stats` (`UI-77`). |
| Expected Output | Trước khi hủy: tổng chi tiêu tháng của `An` chỉ tính trên hóa đơn `CONFIRMED` theo `share_amount_vnd` (`90.000đ + 60.000đ = 150.000đ`, loại bỏ nháp `H05` `500.000đ`), tách rõ dòng đối chiếu tiền ứng hộ `Bạn đã ứng 420.000 đ · Phần bạn 150.000 đ`, tỷ trọng phân loại `FOOD_DRINK` đạt `150.000đ` (`100%`) và `recent_months` đồng bộ với `/profile`. Ngay sau khi hủy hóa đơn cà phê `60.000đ`, hóa đơn `CANCELLED` bị loại khỏi thống kê, đưa tổng chi tiêu về đúng `90.000đ` và tiền ứng về `360.000đ`. |
| Test steps | 1. Đăng nhập `An`, mở `/stats` kỳ `2026-11` và kiểm tra thẻ `Key('stats-total-spent-card')` hiển thị `150.000 đ` cùng dòng `Bạn đã ứng 420.000 đ · Phần bạn 150.000 đ`.<br>2. Kiểm tra thẻ phân loại `Key('stats-category-FOOD_DRINK')` và danh sách `source_bills` không chứa nháp `H05`.<br>3. Mở `/profile` kiểm tra thẻ `CHI TIÊU CỦA BẠN` (`Key('profile-monthly-spend-card')`) hiển thị khớp dữ liệu tháng.<br>4. Hủy hóa đơn `Cà phê cùng ngày` (`60.000đ`) với lý do `"Nhập trùng hóa đơn"`, làm mới `/stats` và kiểm tra tổng chi tiêu giảm về `90.000 đ` (`Bạn đã ứng 360.000 đ · Phần bạn 90.000 đ`), dòng hóa đơn đã hủy biến mất khỏi `source_bills`. |
| Actual Output | Ba ca kiểm thử `RemoteSearchStatsRepository ...`, `GuestSearchStatsRepository (SQLite offline) ... excludes CANCELLED bills in stats` và `TC-35 & TC-29 (MonthlyStatsScreen UI-39, UI-77): separates consumption share (150.000 đ) from advance (420.000 đ) and excludes cancelled bills` trong `test/features/search_stats/fe7_search_stats_test.dart` cùng ca `ProfileScreen (UI-64 & UI-76)` trong `test/features/settlement/fe4_fe5_settlement_test.dart` đều pass (`fe_widget_verification.md`): hiển thị đúng `150.000 đ` phần chi đối chiếu `420.000 đ` tiền ứng, loại nháp `DRAFT` và giảm ngay về `90.000 đ` sau khi hủy hóa đơn `60.000đ`. |
| Result | `Passed` |

#### TC-36 — Nhận danh sách thông báo, đánh dấu đã đọc độc lập và chặn đích mất quyền

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-36` — Nhận danh sách thông báo, đánh dấu đã đọc không tự duyệt phần/nhận tiền và chặn đích mất quyền |
| Related Use case | `UC-19`; `FR-040`–`042`, `NFR-11` (`Ca T2 #3`) |
| Context | *(Phụ trách chính: DP, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `notifications_test.dart` & `tests/test_notifications_qr_idempotency.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-37 — Điều hướng thông báo lời mời nhóm và khoản chuyển mở đúng màn đích sau kiểm quyền

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-37` — Điều hướng thông báo `INVITATION` và `TRANSFER` mở đúng màn đích sau kiểm quyền, không bị chặn nhầm `403` |
| Related Use case | `UC-09`, `UC-16`, `UC-19`; `FR-040`–`042` |
| Context | *(Phụ trách chính: DP, BE + FE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: DP — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: DP — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: DP — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `notifications_test.dart` & `tests/test_notifications_qr_idempotency.py`)* |
| Result | *(Chờ xác nhận)* |
