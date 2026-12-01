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

<!--
HƯỚNG DẪN RP1 → RP2 → RP3 (FE0-T3, khung dùng chung cho 4 thành viên)
1. Copy nguyên khung này sang docs/reports/template3/draft/<HoTenKhongDau>_report.md:
   NguyenQuocHuy_report.md, NguyenPhuocKhang_report.md,
   NguyenLeMinhQuan_report.md, VoDinhTruong_report.md.
   RP1 giữ toàn bộ tiêu đề chương/mục, đặc tả đầy đủ 8 trường cho các TC phụ trách chính:
   - DP (Huy — 7 TC): TC-01..TC-05, TC-36..TC-37 + nguồn chính Chương 1 & Chương 2.
   - BE (Trường — 12 TC): TC-09..TC-11, TC-18, TC-20, TC-22..TC-24, TC-26..TC-27, TC-31..TC-32.
   - FE (Quân — 12 TC): TC-06..TC-08, TC-17, TC-19, TC-21, TC-25, TC-28..TC-30, TC-34..TC-35.
   - AI (Khang — 6 TC): TC-12..TC-16, TC-33 + phương pháp & thông số thiết bị kiểm chuẩn AI9.
2. QUY TẮC BẢNG CHỐNG LỖI RENDER PDF (tools/docs/render.py):
   - Bắt buộc giữ YAML `paper: A4`.
   - Mục 3.1 dùng bảng ngang 4 cột (`STT | Tên test case | Đối tượng test | Ý nghĩa`).
   - Mục 3.2 TUYỆT ĐỐI KHÔNG kẻ bảng ngang 8 cột; mỗi Test Case giữ nguyên bảng dọc 2 cột
     (`Trường | Nội dung`) gồm đúng 8 hàng bắt buộc.
   - Không để khối code `mermaid` thô; ảnh nhúng đặt tại `docs/reports/template3/submission/images/`.
3. CHỈ GHI `Passed` KHI CÓ BẰNG CHỨNG THỰC CHẠY:
   `Actual Output` dẫn chiếu đúng tên file test (`pytest`, `flutter test`), biên bản trong
   `docs/git_history/template3/*_verification.md` hoặc kịch bản E2E đã thực thi.
   Cột `% đóng góp` và `Chữ ký` để trống cho đến khi cả 4 thành viên xác nhận ở bước RP2/RP3.
-->

# ExMa – Expense Management

Tài liệu kiểm thử phần mềm cho hệ thống **ExMa — Personal and Collaborative Expense Management System** thuộc học phần Nhập môn Công nghệ phần mềm (`CSC13002`), kế thừa trực tiếp đặc tả từ Template 0 (Project Proposal), Template 1 (Requirements Analysis & Prototype `UI-01`–`UI-82`), Template 2 (Software Design) và bộ hợp đồng kỹ thuật `docs/tasks/HD01.md`–`HD07.md`.

Đây là **khung chuẩn `FE0-T3`** phục vụ quy trình viết báo cáo cá nhân (`RP1`), hợp nhất (`RP2`) và xuất ấn bản nộp bài (`RP3`). Toàn bộ 37 ca kiểm thử (`TC-01`–`TC-37`) được chia thành 7 cụm chức năng cốt lõi (mỗi cụm từ 5 đến 6 ca kiểm thử), bao phủ 100% 21 Use Case (`UC-01`–`UC-21`), 2 quy trình hỗ trợ (`HT-01`–`HT-02`) và 14 ca kiểm chứng liên thành phần từ Template 2.

# 1. Bảng đánh giá thành viên {#chuong-1}

Cột mức đóng góp và chữ ký để trống trong khung khởi tạo, được điền khi cả 4 thành viên xác nhận bản hợp nhất `RP2`/`RP3`.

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
2. **Kiểm thử hộp trắng và đồng thời (*White-box & Concurrency Testing* — BE & FE phối hợp):**
   - Kiểm thử đơn vị thuật toán chia đồng dư theo thứ tự từ điển ASCII ID (`BR-02`, đồng nhất giữa Python và Dart) và thuật toán ghép bù trừ nợ chéo 2 vòng (`HD06 §1.2`).
   - Kiểm thử khóa dòng `SELECT ... FOR UPDATE` theo thứ tự chuẩn, Partial Unique Index giữ chỗ nguồn `uq_active_source_reservation`, khóa `Idempotency-Key` nguyên tử (TTL 7 ngày) và đối chiếu trạng thái khi mạng timeout (`NetworkUncertainException`, `UI-60`–`UI-62`).
3. **Kiểm thử tích hợp tự động, kiểm chuẩn AI và E2E thực tế (*Automated Integration, Benchmark & E2E* — cả 4 vai trò):**
   - Backend: bộ kiểm thử tự động `pytest` trên FastAPI + PostgreSQL 16 (Docker) kết hợp diễn tập sao lưu/phục hồi `restore_drill.py` (`NFR-12`).
   - Mobile Flutter: bộ kiểm thử `flutter test` gồm unit test, repository adapter test (`FakeApiClient`), SQLite FFI test cho kho Khách/cache ngoại tuyến và widget flow test cho toàn bộ các luồng giao diện MVP.
   - AI On-Device & Tra cứu: kiểm chuẩn thực nghiệm trên tập 30 hóa đơn và 50 truy vấn chuẩn tiếng Việt có/không dấu (`HD05`, `HD07`, `NFR-08`, `NFR-10`).
   - Kịch bản End-to-End 7 phân cảnh chạy trực tiếp giữa ứng dụng Flutter và Backend Docker phục vụ Live Demo.
4. **Kiểm thử tĩnh tài liệu (*Static Document Review* — DP chủ trì, BE/FE/AI rà chéo):**
   - Đối chiếu truy vết giữa Template 0, Template 1 (`FR-001`–`FR-047`, `BR-01`–`BR-08`, `GT-01`–`GT-10`, `UI-01`–`UI-82`), Template 2 và `HD01`–`HD07`, đảm bảo không rò rỉ các hạng mục mở rộng `MR-01`–`MR-07` và `FR-044` vào phạm vi nghiệm thu MVP.

<!-- DP12, BE12, FE12, AI10 bổ sung chi tiết kết quả rà soát tĩnh và thông số môi trường thực thi tại RP1/RP2. -->

## 2.2. Các đối tượng được kiểm thử

### 2.2.1. Tài liệu được kiểm thử

| Tài liệu đối chiếu | Nội dung kiểm tra tĩnh | Vai trò rà soát |
| --- | --- | --- |
| Template 0 (`project_proposal_report.md`) & Template 1 (`report.md`) | Phạm vi MVP, 8 quy tắc nghiệp vụ `BR-01`–`BR-08`, 10 giả thiết `GT-01`–`GT-10`, 47 `FR`, 14 `NFR`, 21 `UC` và 80 màn hình MVP (`UI-01`–`UI-80`) | DP chủ trì; FE, BE, AI đối chiếu |
| Template 2 (`report.md`) & Hợp đồng `HD01`–`HD07` | Kiến trúc C4, mô hình EER/ERD PostgreSQL & SQLite, vỏ bọc JSON `data`+`meta`, chính sách 2 phiên bản (`version`, `content_version`) và mã lỗi | BE & DP chủ trì; FE, AI đối chiếu |
| Tài liệu triển khai & ánh xạ màn hình (`README.md`, `screen-map.md`) | Quy trình khởi chạy Docker/Flutter, ánh xạ đủ 82 mã UI sang 29 route `GoRouter` và cô lập dữ liệu mẫu Demo | FE & DP chủ trì |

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

- **Dữ liệu định danh chuẩn (`HD01 §7`):** `An` (`01930000-0000-7000-8000-000000000001`), `Bình` (`...0002`), `Chi` (`...0003`, `OWNER` nhóm *Nhà chung* `01930000-0000-7000-8100-000000000001`), `Mai` (`...0004`), hóa đơn `H01` (`360.000đ`), `H02` (nháp nhóm thu thập phần dùng), `H05` (nháp cá nhân `500.000đ`).
- **Môi trường kiểm thử tự động & thiết bị thực nghiệm:** `DP11`, `BE12`, `FE12` và `AI9` cập nhật phiên bản hệ điều hành, Flutter/Dart SDK, Python/PostgreSQL và cấu hình thiết bị Android đo kiểm thực tế trong biên bản đối ứng tại `docs/git_history/template3/`.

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
| Related Use case | `UC-04`; `FR-005`, `FR-014`, `BR-01` |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe2_flow_test.dart` & `tests/test_bills_cancel.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-07 — Chia đều 100.000đ cho 3 người phân bổ đồng dư +1đ theo thứ tự từ điển ID

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-07` — Chia đều `100.000đ` cho 3 người (`An`, `Bình`, `Chi` khi `Bình` ứng) phân đồng dư `+1đ` cho `An` |
| Related Use case | `UC-04`; `FR-012`, `BR-02` (`Ca T2 #1`) |
| Context | *(Phụ trách chính: FE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `bills_test.dart`, `fe2_flow_test.dart` & `tests/test_bills_cancel.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-08 — Chặn lưu dòng hàng có thành tiền lẻ VND hoặc đơn giá âm

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-08` — Chặn lưu dòng hàng có tích `unit_price_vnd × quantity` lẻ VND (`0.3333 × 10001`) hoặc giá âm |
| Related Use case | `UC-04`; `FR-007`, `GT-07` |
| Context | *(Phụ trách chính: FE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `bills_test.dart`, `fe2_flow_test.dart` & `tests/test_bills_cancel.py`)* |
| Result | *(Chờ xác nhận)* |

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
| Related Use case | `UC-08`, `UC-09`; `FR-022`, `FR-023`, `GT-03` |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe3_groups_claims_test.dart` & `tests/test_groups_claims.py`)* |
| Result | *(Chờ xác nhận)* |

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
| Related Use case | `UC-10`, `UC-11`, `UC-12`; `FR-024`–`026`, `HD01 §3` (`Ca T2 #13`) |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe3_groups_claims_test.dart` & `tests/test_groups_claims.py`)* |
| Result | *(Chờ xác nhận)* |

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
| Related Use case | `UC-11 3a`, `UC-12 2a/3a`; `FR-026`, `FR-042` |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe3_groups_claims_test.dart` & `tests/test_groups_claims.py`)* |
| Result | *(Chờ xác nhận)* |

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

#### TC-25 — Trên H01, Chi mở thông tin chuyển khoản rồi báo đã chuyển 90.000đ giữ nguyên số dư

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-25` — Trên `H01`, `Chi` xem QR/STK, mở app ngân hàng và bấm `report-paid` `90.000đ` giữ nguyên số dư công nợ |
| Related Use case | `UC-16`, `UC-17`; `FR-035`, `FR-036`, `BR-06` (`Ca T2 #6`) |
| Context | *(Phụ trách chính: FE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe4_fe5_settlement_test.dart` & `tests/test_settlements_ledger.py`)* |
| Result | *(Chờ xác nhận)* |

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
| Related Use case | `UC-20`; `FR-045`, `BR-01` |
| Context | *(Phụ trách chính: FE — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe8_flow_test.dart` & `guest_sqlite_test.dart`)* |
| Result | *(Chờ xác nhận)* |

#### TC-29 — Hủy hợp lệ hóa đơn CONFIRMED kèm lý do bắt buộc vô hiệu nghĩa vụ và giảm thống kê

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-29` — Hủy hợp lệ hóa đơn `CONFIRMED` kèm lý do: chuyển nghĩa vụ sang `VOIDED` (`0đ`) và giảm 1 lần chi tiêu chủ HĐ |
| Related Use case | `UC-21`; `FR-015`, `FR-046`, `BR-03` (`Ca T2 #12`) |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe8_flow_test.dart` & `tests/test_bills_cancel.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-30 — Chặn hủy nhánh 2a khi hóa đơn đã từng thuộc đợt tất toán phát hành

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-30` — Chặn hủy nhánh `2a` (`409 BILL_LOCKED_IN_SETTLEMENT`) khi hóa đơn đã thuộc đợt tất toán phát hành |
| Related Use case | `UC-21 2a`; `FR-047`, `HD03 §4.6` |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe8_flow_test.dart` & `tests/test_bills_cancel.py`)* |
| Result | *(Chờ xác nhận)* |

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
| Related Use case | `UC-06 7a`; `FR-020`, `BR-02`, `HD07 §2.2` (`Ca T2 #14`) |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe7_search_stats_test.dart` & `tests/test_search_stats.py`)* |
| Result | *(Chờ xác nhận)* |

#### TC-35 — Thống kê chi tiêu tháng theo phần thụ hưởng, phân loại và loại trừ hóa đơn hủy

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-35` — Thống kê chi tiêu tháng theo ngày mua và `by_category`: cộng `share_amount_vnd`, loại hóa đơn `CANCELLED` |
| Related Use case | `UC-07`; `FR-021`, `GT-02`, `HD07 §3` (`Ca T2 #14`) |
| Context | *(Phụ trách chính: FE, BE phối hợp — điền tiền điều kiện tại RP1)* |
| Input Data | *(Phụ trách chính: FE — điền dữ liệu đầu vào tại RP1)* |
| Expected Output | *(Phụ trách chính: FE — điền kết quả mong đợi tại RP1)* |
| Test steps | *(Phụ trách chính: FE — điền các bước kiểm thử tuần tự tại RP1)* |
| Actual Output | *(Chờ kết quả thực thi `fe7_search_stats_test.dart` & `tests/test_search_stats.py`)* |
| Result | *(Chờ xác nhận)* |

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
