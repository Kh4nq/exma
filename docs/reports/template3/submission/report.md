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
td, code { overflow-wrap: anywhere; }
td:first-child { overflow-wrap: normal; word-break: normal; min-width: 54pt; }
table:has(th:nth-child(2):last-child) th:first-child { width: 24%; }
table:has(th:nth-child(2):last-child) th:nth-child(2) { width: 76%; }
table:has(th:nth-child(3):last-child) th:nth-child(1) { width: 18%; }
table:has(th:nth-child(3):last-child) th:nth-child(2) { width: 52%; }
table:has(th:nth-child(3):last-child) th:nth-child(3) { width: 30%; }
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

Tài liệu kiểm thử phần mềm (Template 3 — **Bản hợp nhất `RP2` / `RP3` & Hậu kiểm Demo**) cho hệ thống **ExMa — Personal and Collaborative Expense Management System** thuộc học phần Nhập môn Công nghệ phần mềm (`CSC13002`), **Nhóm 08**, Trường Đại học Khoa học tự nhiên, ĐHQG-HCM, cập nhật ngày `12/12/2026`.

Tài liệu kế thừa trực tiếp đặc tả từ Template 0 (Project Proposal), Template 1 (Requirements Analysis & Prototype `UI-01`–`UI-82`), Template 2 (Software Design) và bộ hợp đồng kỹ thuật `docs/tasks/HD01.md`–`HD07.md`, tuân thủ khung chuẩn `FE0-T3` cùng kế hoạch `docs/tasks/template3-work-packages.md`. Toàn bộ **40 Test Cases (`TC-01`–`TC-40`)** gồm **37 ca chuẩn MVP (`TC-01`–`TC-37`)** chia thành **7 cụm chức năng cốt lõi** và **3 ca bổ sung theo góp ý Template 1 (`TC-38`–`TC-40`: chia theo phần trăm/tỷ lệ, đa tiền tệ quy đổi VNĐ, rời/gỡ thành viên nhóm `MR-07`)**, kết hợp chuỗi vá lỗi thực tế và mở rộng AI (`PR #33` UX người dùng cuối, `PR #34` Backend của Trường, `PR #35` tính năng bổ sung, gia cố luồng demo & chống đơ/deadlock — đã merge `main`; cùng `PR #37` mở rộng AI on-device `Correction Memory` SQLite v3, `Batch OCR` Android tối đa 10 ảnh và gia cố tiền tệ/tràn số VND). Kết quả kiểm chứng mới nhất trên GitHub Actions CI gồm Backend FastAPI + PostgreSQL 16 (**`68/68` tests passed**, `ruff check .` 0 lỗi, `alembic upgrade head` tới `0006_ratio_currency_support`, `RESTORE_DRILL_PASSED` tại `PR #35` CI run `48921012315`) và Flutter (**`409/409` tests passed**, `flutter analyze` 0 lỗi tại `PR #37` CI run `48941481070`, `Frozen30` trùng byte baseline `F1 63,93%`), cùng diễn tập E2E Docker PostgreSQL 16 + emulator.

# 1. Bảng đánh giá thành viên {#chuong-1}

**Bảng 1.1 — Bảng đánh giá thành viên**

| MSSV | Họ tên | Vai trò | % đóng góp (tối đa 100%) | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối và nền tảng Flutter | 100% | |
| 24120189 | Nguyễn Phước Khang | AI trên thiết bị | 100% | |
| 24120219 | Nguyễn Lê Minh Quân | Giao diện Flutter | 100% | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu | 100% | |

Mức đánh giá của mỗi thành viên được tính độc lập trên thang tối đa 100%.

**Bảng 1.2 — Phân công biên soạn, rà soát và kiểm chứng theo vai trò (`DP9`–`DP12`, `BE9`–`BE12`, `FE9`–`FE12`, `AI8`–`AI10`)**

| Vai trò | Phạm vi đóng góp & Kiểm chứng chính trong Template 3 | Số TC phụ trách chính | Biên bản đối chứng |
| --- | --- | --- | --- |
| **DP** (Huy) | Khởi tạo `android/` & `web/` (`DP9`); `MainShell` 4 tab + FAB, `HomeScreen` (`UI-04`), `GuestHomeScreen` (`UI-57`), cold-start `/home`, fallback FCM & CI `postgres:16` (`DP10`); `network_security_config.xml`, mở rộng test DP (`325/325` pass), `app-release.apk` (`193.2 MB`), chủ trì E2E Docker PostgreSQL 16 + GUI `Medium_Phone` (`DP11`); hợp nhất `RP2`/`RP3` (`DP12`). | `7` (`TC-01`–`TC-05`, `TC-36`–`TC-37`) | `docs/git_history/template3/e2e_demo_verification.md` |
| **FE** (Quân) | Dựng khung chuẩn `FE0-T3` (`report.md`, `template3-work-packages.md`); hoàn thiện `FE9`–`FE12`, chuẩn hóa Visual UI Figma (`node-id=102-5942`), gia cố chạy thật (`PR #26`–`#27`); vá chuỗi 7 lỗi UX người dùng cuối khi chạy thật trên emulator Pixel 7 (`PR #33`); hoàn thiện full-stack 3 tính năng góp ý Template 1 & vá lỗi luồng quay demo (`PR #35`, nâng bộ test Flutter lên `341/341` pass). | `15` (`TC-06`–`TC-08`, `TC-17`, `TC-19`, `TC-21`, `TC-25`, `TC-28`–`TC-30`, `TC-34`–`TC-35`, `TC-38`–`TC-40`) | `docs/git_history/template3/fe_widget_verification.md` |
| **BE** (Trường) | Chuẩn hóa `{data, meta}` & router `BE9`; migration `0005` + `uq_active_source_reservation` `BE10`; `Dockerfile`, `SmtpEmailAdapter`, `restore_drill.py` (`RESTORE_DRILL_PASSED`), `reset_demo_seed.py` `BE11`; `59/59` pytest pass `BE12`; **vá 5 lỗi tích hợp Backend** trong `PR #34` (xem nháp `CLOSED`, cô lập `member_balances` `PERSONAL`, 422 tiếng Việt không tiền tố `body.`, lọc `participant_id` thực tế, nhãn danh mục & query dấu câu — `61/61` CI pass). | `12` (`TC-09`–`TC-11`, `TC-18`, `TC-20`, `TC-22`–`TC-24`, `TC-26`–`TC-27`, `TC-31`–`TC-32`) | `docs/git_history/template3/be_pytest_verification.md` |
| **AI** (Khang) | Tích hợp OCR ML Kit + OpenCV on-device `AI8` (Android + Web input), kiểm chuẩn trên tập 30 hóa đơn & 50 truy vấn tiếng Việt có/không dấu `AI9`, tách bạch độ chính xác exact-field / full-row / latency / chẩn đoán sai lệch giữa SQLite & `pg_trgm` `AI10`; mở rộng AI `PR #37` gồm `Correction Memory` SQLite v3 theo phiên/phạm vi, `Batch OCR` Android tối đa 10 ảnh, phân loại tiền tệ 3 mức `unmarked`/`ambiguous`/`foreign` và bảo vệ biên `maxExactVnd` Web/Native — nâng suite Flutter lên **`409/409` pass**. | `6` (`TC-12`–`TC-16`, `TC-33`) | `docs/git_history/template3/ai_benchmark_verification.md` |

# 2. Kế hoạch kiểm thử {#chuong-2}

## 2.1. Kỹ thuật kiểm thử áp dụng

Nhóm kết hợp bốn nhóm kỹ thuật kiểm thử bổ trợ lẫn nhau nhằm kiểm chứng toàn diện quy tắc nghiệp vụ tiền tệ, phân quyền tài nguyên, an toàn đồng thời, chất lượng OCR/tìm kiếm và luồng người dùng đầu–cuối:

1. **Kiểm thử hộp đen (*Black-box Testing* — DP chủ trì tổng hợp, cả nhóm áp dụng):**
   - *Phân vùng tương đương (Equivalence Partitioning):* phân tách dữ liệu đầu vào hợp lệ/không hợp lệ cho định dạng email, số lượng thập phân chính xác `NUMERIC(12,4)`, dữ liệu khuyết `null` từ OCR và tổ hợp 4 bộ lọc tra cứu mặt hàng.
   - *Phân tích giá trị biên (Boundary Value Analysis):* kiểm tra mật khẩu 7 so với 8 ký tự (`VALIDATION_ERROR`), mã OTP 6 số sai lần thứ 5 (`OTP_MAX_ATTEMPTS`), hạn dùng `300s` (`OTP_EXPIRED`), thời gian chờ gửi lại `60s` (`429 RATE_LIMITED`), phép chia đồng dư `100.000đ / 3`, số dư ròng triệt tiêu về `0đ` và kích thước ảnh QR tối đa `5 MB`.
   - *Bảng quyết định (Decision Table Testing):* kiểm chứng ma trận phân quyền tài nguyên `FR-042` (`can_view_bill`, quyền `OWNER` nhóm đối lập quyền chủ hóa đơn, quyền truy cập ảnh QR private) và thứ tự ưu tiên khóa hủy hóa đơn `2c > 2b > 2a`.
   - *Kiểm thử chuyển trạng thái (State Transition Testing):* kiểm tra vòng đời hợp lệ và chặn chuyển trạng thái ngược trên `Bill` (`DRAFT`, `TRASHED`, `CONFIRMED`, `CANCELLED`), `GroupInvitation`, `ClaimRequest`/`ClaimSubmission`, `SettlementBatch` và `TransferItem`, cùng chuyển đổi giữa `unauthenticated`, `guestOffline` và `authenticated`.
2. **Kiểm thử hộp trắng và đồng thời (*White-box & Concurrency Testing* — BE & FE phối hợp):**
   - Kiểm thử đơn vị thuật toán chia đồng dư theo thứ tự từ điển ASCII ID (`BR-02`, đồng nhất giữa Python và Dart) và thuật toán ghép bù trừ nợ chéo 2 vòng (`HD06 §1.2`).
   - Kiểm thử khóa dòng `SELECT ... FOR UPDATE` theo thứ tự chuẩn, Partial Unique Index giữ chỗ nguồn `uq_active_source_reservation`, khóa `Idempotency-Key` nguyên tử (TTL 7 ngày) và đối chiếu trạng thái khi mạng timeout (`NetworkUncertainException`, `UI-60`–`UI-62`).
3. **Kiểm thử tích hợp tự động, kiểm chuẩn AI và E2E thực tế (*Automated Integration, Benchmark & E2E* — cả 4 vai trò):**
   - Backend (`BE12` & bản vá hậu kiểm `PR #34`–`#35`): bộ kiểm thử `pytest` trên FastAPI + PostgreSQL 16 đạt `59/59` tại mốc `BE12`, tăng lên **`61/61`** sau `PR #34` và đạt **`68/68` passed** (`ruff check .`: `All checks passed!`, `alembic upgrade head`: `0006_ratio_currency_support`) trên GitHub Actions CI run `48921012315` sau khi hoàn tất `PR #35` (`RESTORE_DRILL_PASSED`, `NFR-12`).
   - Mobile Flutter (`DP11`, `FE12` & các đợt vá/mở rộng `PR #33`, `PR #35`, `PR #37`): bộ kiểm thử `flutter test --no-pub` đạt `341/341` sau `PR #35` và tăng lên **`409/409` tests passed** (`flutter analyze --no-pub`: `0` lỗi) trên GitHub Actions CI run `48941481070` của `PR #37`, phủ unit logic miền (gồm `PERCENT`/`RATIO` `BigInt` Largest Remainder + đa tiền tệ), repository adapter (`FakeApiClient`), SQLite FFI v3 (`ExmaLocalDb`, `AccountReadCacheStore`, `ai_corrections`), `Correction Memory` (`correction_memory_test.dart`), `Batch OCR` Android (`ocr_batch_test.dart`), tương thích ngoại tệ/trọng số (`extension_compatibility_test.dart`), biên số nguyên Web/Native (`vnd_total_boundary_test.dart`) và widget flow trên màn hình nhỏ `360×800` (`TextScaler 1.2x`).
   - AI On-Device & Tra cứu (`AI9`): kiểm chuẩn thực nghiệm trên tập 30 hóa đơn và 50 truy vấn chuẩn tiếng Việt có/không dấu (`HD05`, `HD07`, `NFR-08`, `NFR-10`), tách bạch dữ liệu đánh giá phát triển và kiểm thử hồi quy tại `docs/git_history/template3/ai_benchmark_verification.md`.
   - Diễn tập End-to-End 7 phân cảnh (`DP11` & kiểm tra emulator Pixel 7): thực thi qua HTTP API trên Docker PostgreSQL 16 (`reset_demo_seed.py --reset`) kết hợp cài đặt và rà soát lỗi thực tế trên emulator GUI (`docs/git_history/template3/e2e_demo_verification.md` và `PR #33`/`#35`).
4. **Kiểm thử tĩnh tài liệu và đối soát góp ý mở rộng (*Static Document & Post-MVP Scope Review* — DP/FE/BE/AI):**
   - Duy trì tách bạch phần lõi MVP (`TC-01`–`TC-37`) theo `HD01`–`HD07`, đồng thời bổ sung và kiểm chứng riêng **Cụm 8 (`TC-38`–`TC-40`)** nhằm giải quyết trực tiếp 3 điểm thiếu từ góp ý Template 1 (chia theo tỷ lệ/phần trăm, đa tiền tệ quy đổi VNĐ, rời/gỡ thành viên `MR-07`) mà không làm vỡ bất kỳ bất biến tài chính hoặc hợp đồng API nào.

### Phương pháp kiểm thử các thành phần AI

Ảnh được giữ bản gốc và chuẩn hóa hướng EXIF. OpenCV chỉ hiệu chỉnh phối cảnh khi tìm được vùng giấy đủ tin cậy, nếu không dùng ảnh gốc. ML Kit Latin bundled trả text và geometry ngoại tuyến. Parser tái tạo band/cột, nhóm item logic và gán vai trò Q/P/T từ quan sát; số lượng dùng biểu diễn thập phân chính xác, tiền nguyên VND. Kiểm tra null, bất nhất dòng, chênh tổng và scope quyết định trạng thái rà soát. Chủ hóa đơn sửa/xóa dòng rồi Áp dụng vào nháp; hệ thống không tự xác nhận hóa đơn.

![Hình 1. Pipeline OCR trên thiết bị và ranh giới ground truth.](images/ai-ocr-evaluation-pipeline.svg)


AI4 chuẩn hóa tên theo HD07, ưu tiên cụm từ dài nhất và bảo toàn category sửa tay. AI5 chỉ đếm hóa đơn CONFIRMED cùng namespace/nhóm, gộp tổ hợp ID đã sắp thứ tự và đếm bill ID phân biệt; chỉ gợi ý tổ hợp thuộc allowed IDs, hòa điểm tất định, không có dữ liệu hợp lệ trả null. Người dùng phải chọn để áp dụng. Tra cứu tiếng Việt sử dụng chuẩn hóa bỏ dấu/dấu câu, 4 tầng exact/prefix/substring/fuzzy và thứ tự hòa điểm xác định; lịch sử giá tách theo đơn vị.

Kiểm thử kết hợp phân vùng dữ liệu đầy đủ/khuyết, kiểm tra biên tiền/số lượng, chuyển trạng thái review→sửa/hủy/áp dụng, hộp trắng ưu tiên rule và cách ly source ownership, cùng repository/widget integration. Fixture tổng hợp kiểm tra contract; ảnh native kiểm tra engine; hai loại không được thay thế cho nhau.

## 2.2. Các đối tượng được kiểm thử

### 2.2.1. Tài liệu được kiểm thử

| Tài liệu đối chiếu | Nội dung & Kết quả rà soát tĩnh | Vai trò rà soát |
| --- | --- | --- |
| Template 0 (`project_proposal_report.md`) & Template 1 (`report.md`) | Kiểm tra truy vết đủ `8` BR, `10` GT, `47` FR, `14` NFR, `21` UC, `2` HT và `80` UI MVP (`UI-81`–`UI-82` `MR-01` giữ ngoài phạm vi); đối chiếu và triển khai bổ sung 3 yêu cầu còn thiếu từ góp ý Template 1 thành Cụm kiểm thử `TC-38`–`TC-40` (`MR-07`, chia tỷ lệ/`%`, đa tiền tệ). | DP chủ trì; FE, BE, AI đối chiếu |
| Template 2 (`report.md`) & Hợp đồng `HD01`–`HD07` | Đối chiếu tính nhất quán vỏ JSON `{data, meta}`, chính sách `version`/`content_version`, chia `BR-02`, quy tắc `2c > 2b > 2a`, bù trừ 2 vòng và chuẩn hóa tiếng Việt (chỉ đối chiếu tham chiếu, không chỉnh sửa tài liệu Template 2 đã nộp). | BE & DP chủ trì; FE, AI đối chiếu |
| Tài liệu triển khai & ánh xạ màn hình (`README.md`, `screen-map.md`) | Xác nhận 29 route `GoRouter` đã nối đủ màn hình thật (`0` `_placeholderScreen`) theo Figma `node-id=102-5942`; đã cập nhật `README.md` gốc với hướng dẫn Docker Backend, Mobile Demo/Real và Release APK. | FE & DP chủ trì |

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
| **Cụm 8 (Bổ sung, Mở rộng AI & Hậu kiểm Demo):** Chia tỷ lệ/`%`, Đa tiền tệ VNĐ, Rời/Gỡ thành viên (`MR-07`), `Correction Memory` & `Batch OCR` | `UC-04`, `UC-08`, `HT-01`, `MR-07`, `PR #33`–`#35`, `PR #37` | `FE` + `BE` + `AI` (migration `0006`, SQLite v3 `ai_corrections`, `Batch OCR`, UX demo) | `TC-38` – `TC-40` (3 TC) |

Các đối tượng AI được kiểm tra gồm engine native, bộ hiệu chỉnh ảnh, parser bố cục, controller rà soát, bộ phân loại, bộ gợi ý người hưởng và seam tra cứu SQLite/FastAPI. Kiểm thử quyền đọc HTTP và E2E nhiều tài khoản được phối hợp giữa BE và DP; không suy từ SQLite guest đơn owner.

### 2.2.3. Môi trường kiểm thử và bộ dữ liệu chuẩn

- **Dữ liệu định danh chuẩn (`HD01 §7`):** `An` (`01930000-0000-7000-8000-000000000001`), `Bình` (`...0002`), `Chi` (`...0003`, `OWNER` nhóm *Nhà chung* `01930000-0000-7000-8100-000000000001`), `Mai` (`...0004`), hóa đơn `H01` (`360.000đ`), `H02` (nháp nhóm thu thập phần dùng), `H05` (nháp cá nhân `500.000đ`), cùng bộ hóa đơn lịch sử cà phê (`ly` `20.000đ`/`30.000đ` vs `túi` `120.000đ`).

**Bảng 2.1 — Tổng hợp môi trường kiểm thử thực tế của bốn vai trò**

| Vai trò | Môi trường thực thi & Công cụ | Kết quả ghi nhận | Biên bản đối chứng |
| --- | --- | --- | --- |
| **DP** (Huy) | Fedora Linux 44 (`x64`), `Flutter 3.50.1`, `Dart 3.14.0`, `Temurin JDK 21.0.13.1`, Android SDK `36.0.0`, `sqflite_common_ffi`, Docker Compose (`postgres:16` + `python:3.12-slim`), AVD `Medium_Phone` (`app-release.apk` `193.2 MB`). | `flutter analyze` `0` lỗi; **`325/325`** Flutter tests pass; E2E Docker & GUI `Medium_Phone` thông suốt. | `e2e_demo_verification.md` |
| **FE** (Quân) | Windows (`x64`), `Flutter 3.50.1`, `Dart 3.14.0`, `sqflite_common_ffi` in-memory, `Pixel_7` AVD & GitHub Actions Ubuntu CI. | `flutter analyze` `0` lỗi; `321/321` (`FE12`) → `331/331` (`PR #33`) → **`341/341`** tests pass (`PR #35` CI run `48921012315`) & `flutter build web` exit `0`. | `fe_widget_verification.md` |
| **BE** (Trường) | Docker Compose (`postgres:16` + `python:3.12-slim` + Alembic `0005`→`0006`) & GitHub Actions Ubuntu (`Python 3.12.16`, `pytest 8.4.2`). | `ruff check .` `0` lỗi; `59/59` (`BE12`) → `61/61` (`PR #34`) → **`68/68` passed** trên PostgreSQL 16 (`PR #35` CI run `48921012315`); `RESTORE_DRILL_PASSED`. | `be_pytest_verification.md` |
| **AI** (Khang) | Windows 11 Pro (`Core i5-10300H`, ~8 GB RAM), AVD `Pixel_6` (`Android 17`, `SDK 37`, ABI `x86_64`, ~4 GB RAM) & GitHub Actions Ubuntu CI (`PR #37`). | Đo thực nghiệm 30 hóa đơn (`Frozen30` trùng byte baseline, `TP/FP/FN 78/66/22`, `F1 63,93%`) & 50 truy vấn tiếng Việt; offline native harness trên `Pixel_6` API 37; **`409/409` Flutter tests passed** (`flutter analyze` `0` lỗi) trên `PR #37` CI run `48941481070`. | `ai_benchmark_verification.md` |

- **Ranh giới minh chứng trung thực:** Tính năng thông báo đẩy sử dụng fallback `NoopPushMessagingGateway` an toàn kết hợp làm mới ngầm badge thông báo trên `MainShell` (không phụ thuộc `google-services.json` khi build/CI/demo). Khi khởi chạy `Medium_Phone` ở chế độ headless (`-gpu swiftshader_indirect`), emulator gặp `SIGSEGV (exit code 139)` nên phần kiểm tra trực quan đã được thực hiện thủ công trên emulator GUI `Medium_Phone`; hai bước cần thao tác trực tiếp camera vật lý và luồng đa tài khoản thực tế là **Cảnh 3 (OCR camera)** và **duyệt nháp `H02` nhiều vai trò ở Cảnh 4** được sắp xếp kiểm tra trên điện thoại Android thật qua `adb reverse tcp:8000 tcp:8000` trước giờ Live Demo. Ở Backend, `59/59` ca CI PostgreSQL 16, `TestSmtpEmailAdapter` (`22/22` unit tests) và `RESTORE_DRILL_PASSED` đã chạy đầy đủ; riêng thao tác `docker compose restart web` kiểm tra bền vững volume `qr_data` được ghi nhận cần kiểm chứng lại khi môi trường container đích khởi chạy. Ở AI, tập 30 ảnh MC-OCR là tập đánh giá phát triển (không phải holdout độc lập), kết hợp smoke test Photo Picker UI trên emulator.

#### Thiết kế thực nghiệm OCR và kết quả định lượng

Người thực hiện: **Nguyễn Phước Khang — 24120189 — AI**. Phiên bản đánh giá: `28e018d` (PR #28). Chứng cứ được phân thành kiểm thử tự động, đánh giá parser trên đầu vào bất biến, harness native và xác nhận giao diện của người dùng; không suy kết quả một lớp thành nghiệm thu toàn hệ thống.

Tập đánh giá gồm 30 JPEG MC-OCR data0.7 được giữ nguyên (8 easy, 12 medium, 10 hard). Ground truth (GT) mô tả trường visible/absent/unreadable/partial; identity anchors liên kết item vật lý với nguồn OCR. Evaluator ghép một-một theo overlap nguồn, ngưỡng 0,50; không dùng giá trị dự đoán để chọn match. GT và vùng scope chỉ vào evaluator, không vào parser. Tên được chấm exact sau NFC/casefold/khoảng trắng, vẫn giữ dấu; số lượng/tiền so chính xác bằng Decimal. FN không bị loại khỏi mẫu số. Tập đã được tiếp xúc khi phát triển, không phải holdout.

Precision=TP/(TP+FP), recall=TP/(TP+FN); F1 là trung bình điều hòa hai đại lượng. Exact-field accuracy là tỷ lệ trường đúng trên mẫu số scorable, khác với F1 item. N/Q/P/T lần lượt là tên/số lượng/đơn giá/thành tiền dòng; R (full-row) yêu cầu mọi trường scorable cùng đúng.

| Phiên bản | TP / FP / FN | Precision / Recall / F1 |
| --- | --- | --- |
| Baseline trước P03 | 86 / 124 / 14 | 40,95% / 86,00% / 55,48% |
| P05 (parser P03) | 78 / 70 / 22 | 52,70% / 78,00% / 62,90% |
| Final | 78 / 66 / 22 | 54,17% / 78,00% / 63,93% |

| Exact field | Baseline | P05 | Final |
| --- | --- | --- | --- |
| N (95) | 11; 11,58% | 14; 14,74% | 18; 18,95% |
| Q (98) | 18; 18,37% | 36; 36,73% | 38; 38,78% |
| P (99) | 28; 28,28% | 51; 51,52% | 53; 53,54% |
| T (94) | 23; 24,47% | 44; 46,81% | 46; 48,94% |
| R (88) | 5; 5,68% | 8; 9,09% | 10; 11,36% |

![Hình 2. Các phiên bản trên cùng bộ OCR frozen; số trong ngoặc là mẫu số trường.](images/ai-frozen-metrics.svg)


So baseline ban đầu, final tăng precision 13,22 điểm phần trăm nhưng giảm recall 8 điểm: các quy tắc bảo thủ giảm FP từ 124 xuống 66, đồng thời FN tăng 14 lên 22. Riêng P06 giữ recall của P05, tăng 10 trường exact và giảm thêm 4 FP. Đây là đánh đổi có kiểm chứng, không phải cải thiện đồng đều. Ghép numeric fragment và tách marker giúp giữ số có nguồn; lọc metadata muộn giữ ngữ cảnh grouping. Hai thay đổi model-as-name và label tổng mở rộng bị loại vì vi phạm GT absent và làm mất item. Scope26 vẫn giữ 15 FN; không dùng tổng hóa đơn để bù dữ liệu thiếu.

Easy subset có F1 item 97,14% nhưng N chỉ 4/15, Q 11/17; không suy ra accuracy trường 90%. Final còn 10 silent-wrong item, 50 missing matched money fields, 44 missed-item money fields và 23 populated FP money fields. Zero wrong populated matched P/T không đồng nghĩa không còn rủi ro. Merchant 0/29, ngày 6/26, payable 18/28 trong frozen evaluation cho thấy metadata và bố cục còn hạn chế. Ảnh28 giữ payable null thay cho tổng sai 18đ; cần người dùng rà soát.

| Phép đo | Phạm vi và mẫu | Kết quả |
| --- | --- | --- |
| P05 OCR native | File→review/failure frame; 60 warm; bỏ OS picker/app launch | p50 3,889s; p95 11,235s; request process-cold 61,997s |
| Final native demo | Retain/correction+OCR+parse; mỗi ảnh 1 mẫu, native session đã resident | Rõ 1,695s; discrepancy 0,890s; không gồm frame/picker, không là p95 |
| Final parser desktop | 3 process paired với P06 trước đó; 1.500 mẫu/arm/process | p95 ratio 1,0353 / 1,0173 / 1,0377; không suy ra native pipeline |

P95 P05 vượt mục tiêu 8s trong phạm vi đã đo. OCR/layout khó, trường khuyết và abstention khiến mục tiêu chất lượng chưa đạt; không sửa digits, mặc định quantity hoặc ép tổng để đạt số liệu. Hai demo xử lý dưới 3s trong mẫu harness không chứng nhận UI ổn định dưới 3s hay điện thoại vật lý.

Kiểm chuẩn HD07 trên SQLite Dart và FastAPI/PostgreSQL đều đạt 50/50 query, 4/4 ca history tách `ly`/`túi`, top-5 all-required 25/25 query tên tương đương. Latency tra cứu 500 mẫu warm: p95 desktop SQLite 16,417ms; Android repository 43,401ms; HTTP loopback 88,202ms. Không gộp các phạm vi này thành thời gian UI. Chẩn đoán bổ sung cho thấy 333/795 cặp fuzzy khác score `pg_trgm`, một cặp khác membership 0,30; TC-33 chưa đạt toàn hợp đồng dù fixture pass.

Môi trường: Windows 11 Pro/Core i5-10300H/khoảng 8GB RAM, Flutter 3.50.1/Dart 3.14.0; emulator Google `sdk_gphone16k_x86_64`, Android17/SDK37, guest RAM khoảng 4GB, APK debug, airplane1/Wi-Fi0/data0. Backend P05: FastAPI0.165.2/PostgreSQL16.16 Docker. Máy ảnh và ánh sáng lúc tạo corpus không được biết; thông số emulator không thay thế thông số chụp nguồn.

Full suite 315/315 và analyze không có lỗi; bộ smoke giao diện 28/28 trên Flutter VM và Web JS build thành công là chứng cứ tự động đã lưu. Người dùng xác nhận Photo Picker UI trên emulator cho demo rõ, discrepancy, Coffee House và05 Lotteria. Chưa có nghiệm thu physical device, camera thật hoặc E2E nhiều tài khoản. Số liệu, định danh evidence và phạm vi chi tiết xem [biên bản benchmark][BB].

# 3. Đặc tả và kết quả Test Case {#chuong-3}

## 3.1. Danh sách các test case

**Bảng 3.1 — Danh sách tổng hợp 40 Test Cases (`TC-01`–`TC-40`)**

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
| TC-38 | Chia tiền theo phần trăm (`%`) và tỷ lệ (`RATIO`), reset khi duyệt khai phần | `BillSplitter` Python/Dart, `BillItemDialog` & `approve_submission` | Xác nhận cộng đúng `100%`, giữ nguyên tổng `line_total_vnd` bằng Largest Remainder + ASCII tie-breaker và không kẹt nháp khi đổi phạm vi/duyệt phần |
| TC-39 | Hóa đơn đa tiền tệ quy đổi tỷ giá cố định sang VNĐ trên PostgreSQL & SQLite | Migration `0006`, `ExmaLocalDb` v2, `BillEditorScreen` & `BillDetailScreen` | Nhập giá ngoại tệ (`USD`, `JPY`, `EUR`...) và giữ bất biến sổ cái/VietQR/thống kê bằng số nguyên VNĐ |
| TC-40 | Rời nhóm và gỡ thành viên (`MR-07`) với khóa công nợ, dọn nháp & thông báo | API `/leave` & `/members/{id}`, `GroupDetailScreen` & `NotificationController` | Chặn rời/gỡ khi còn nợ mở/tất toán (`409`), tự dọn phân bổ nháp `DRAFT` và điều hướng an toàn khi bị gỡ |

## 3.2. Đặc tả chi tiết các test case

### 3.2.1. Cụm 1 — Xác thực tài khoản, OTP 6 số & Chế độ Khách cô lập (`TC-01`–`TC-05`)

#### TC-01 — Bắt đầu chế độ Khách ngoại tuyến, tạo hóa đơn cục bộ và chặn truy cập chức năng Nhóm

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-01` — Bắt đầu chế độ Khách ngoại tuyến, tạo hóa đơn cục bộ và chặn truy cập chức năng Nhóm |
| Related Use case | `UC-01`; `FR-001`, `FR-005`, `FR-006`, `BR-07`, `UI-57`, `UI-58`, `UI-59` (`Ca T2 #4`) |
| Context | Ứng dụng vừa khởi động ở trạng thái chưa đăng nhập (`AppMode.unauthenticated`), không kết nối mạng tới Backend; dữ liệu Khách lưu trên CSDL SQLite cục bộ `ExmaLocalDb` (`userId = 'guest_0001'`, `scopeNamespace = 'guest:local'`). |
| Input Data | Bấm nút `Tiếp tục dùng thử` (`Key('guest-mode')`) trên `LoginScreen`; tạo và xác nhận hóa đơn cục bộ `Cà phê khách` (`purchaseDate: '2026-11-07'`, `scope: 'PERSONAL'`, món `Bạc xỉu`, `1 ly × 35.000đ`); sau đó điều hướng thử tới `/home`, `/groups`, `/debts`, `/notifications`. |
| Expected Output | Chuyển sang `/guest-home` (`GuestHomeScreen` tiêu đề `"Trang chủ của bạn"`, không gắn thanh 4 tab `nav-home`/`nav-bills`/`nav-notifications`/`nav-profile`); `guardRoute(guestOffline, '/home')` trả về `'/guest-home'`; các route tài khoản (`/groups`, `/debts`, `/notifications`, `/bills/:id/claims`) bị chặn chuyển sang `/guest-require-login` (`"Tính năng này cần tài khoản"`), nút `Key('guest-continue-trial')` đưa về `/guest-home`; hóa đơn `Cà phê khách` lưu với `beneficiary_id = 'guest_0001'` và cho phép xem/hủy cục bộ qua `/bills/:id/cancel`. |
| Test steps | 1. Gọi `guardRoute` với `AppMode.guestOffline` cho các đường dẫn `/home`, `/guest-home`, `/bills`, `/bills/123/cancel`, `/groups`, `/debts`, `/notifications`, `/bills/123/claims`.<br>2. Khởi chạy `BillsApp` với `ExmaLocalDb` in-memory, kích hoạt `enterGuestMode()`, tạo và xác nhận hóa đơn `Cà phê khách` qua `guestBillRepositoryProvider`.<br>3. Điều hướng tới `/guest-home` kiểm tra thanh điều hướng 4 tab `MainShell` không hiển thị và bấm `Key('guest-home-back')` xác nhận quay về `/login`.<br>4. Điều hướng sang `/groups`, kiểm tra màn `UI-59`, bấm `Key('guest-continue-trial')` rồi mở `Key('guest-home-bills')` xác nhận thấy `Cà phê khách`. |
| Actual Output | `test/app/router_guard_test.dart` (`guestOffline allows bills/cancel/search/stats, redirects /home to /guest-home, and blocks account-only routes` và `Guest session can cancel confirmed local bill via /bills/:id/cancel and UI-59 continues to /guest-home`), `test/features/home/home_and_shell_test.dart` (`MainShell hides 4-tab bar in guestOffline mode`, `GuestHomeScreen (UI-57) renders offline cards and back button returns to /login`), `test/features/guest/guest_sqlite_test.dart` và thao tác smoke test thủ công Cảnh 1 trên `app-release.apk` (`Medium_Phone`, biên bản `e2e_demo_verification.md`) đều đạt đúng toàn bộ kỳ vọng. |
| Result | `Passed` |

#### TC-02 — Đăng ký tài khoản mới hợp lệ và kích hoạt phiên JWT qua mã OTP email 6 số

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-02` — Đăng ký tài khoản mới hợp lệ và kích hoạt phiên JWT qua mã OTP email 6 số |
| Related Use case | `UC-02`; `FR-002`, `GT-05`, `UI-01`, `UI-02`, `UI-04` (`Ca T2 #3`) |
| Context | Ứng dụng chạy ở chế độ thật mặc định (`demoModeProvider = false`), email `an@example.com` chưa tồn tại (hoặc ở trạng thái chưa xác minh) trên PostgreSQL 16; `RegisterScreen` giữ cấu trúc chuẩn và ô `Xác nhận mật khẩu`. |
| Input Data | `displayName: "An"`, `email: "an@example.com"`, `password: "Password123"`, `confirmPassword: "Password123"`; mã OTP 6 chữ số hợp lệ (`403268` trên widget test, OTP đọc từ `email_challenges` trong `pytest`, `123456` khi `APP_ENV=development` với `DEMO_FIXED_OTP=123456`). |
| Expected Output | `POST /api/v1/auth/register` trả HTTP `200`/`201` kèm challenge (`purpose: "REGISTER"`, `expires_in_seconds: 300`, `resend_after_seconds: 60`); `POST /api/v1/auth/verify-otp` trả `access_token` JWT hợp lệ, lưu xuống `TokenStore`, chuyển `SessionState` sang `AppMode.authenticated` (`scopeNamespace = 'user:<id>'`), tự động nạp thông báo nền qua `bootstrapAuthenticatedSession()` và điều hướng thẳng tới `/home` (`HomeScreen` hiển thị `"Chia cùng nhau"` và thanh `MainShell` 4 tab). |
| Test steps | 1. Mở `/register`, điền `Key('register-name')`, `Key('register-email')`, `Key('register-password')`, `Key('register-confirm-password')` trùng khớp rồi bấm `Key('register-submit')`.<br>2. Xác nhận màn `VerifyOtpScreen` hiển thị thông điệp `"Nhập mã 6 chữ số"` cùng bộ đếm ngược.<br>3. Nhập OTP 6 số vào `Key('otp-code')` và bấm `Key('otp-submit')`.<br>4. Kiểm tra JWT đã lưu trong `TokenStore`, đích điều hướng `/home` (`Chia cùng nhau`) và hiển thị `nav-home`/`nav-bills`/`nav-notifications`/`nav-profile`. |
| Actual Output | `test/features/auth/auth_flow_test.dart` (`Login -> VerifyOtp -> BillsVault widget flow`, `RegisterScreen (UI-02)...`), `test/features/home/home_and_shell_test.dart` (`MainShell prefetches notifications and syncs FCM once on authenticated cold-start to /home`), `src/backend/tests/test_auth.py` (`test_register_and_verify_otp_returns_jwt` trong `59/59` CI), và diễn tập E2E Docker (`SCENE_AUTH: PASS`, GUI `app-release.apk`) đều thành công 100%. |
| Result | `Passed` |

#### TC-03 — Từ chối OTP sai/hết hạn, chặn gửi lại trong 60s và trả 401 khi thiếu/hết hạn JWT

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-03` — Từ chối OTP sai/hết hạn (`OTP_MAX_ATTEMPTS`), chặn gửi lại trong 60s (`429`) và trả `401` khi hết phiên |
| Related Use case | `UC-02`, `UC-03`; `FR-003`, `HD04 §1` (`Ca T2 #3`) |
| Context | Tài khoản có challenge OTP đang hiệu lực hoặc đã quá hạn `300s`, hoặc thiết bị lưu JWT đã hết hạn/sai chữ ký trong `TokenStore` khi khởi động app (`restoreSession()`). |
| Input Data | (1) Gửi sai OTP `"000000"` chạm ngưỡng lần 5; (2) Gọi `POST /api/v1/auth/resend-otp` trước khi hết cooldown `60s`; (3) Gửi `POST /api/v1/auth/verify-otp` với challenge quá `300s`; (4) Gọi `GET /api/v1/users/me` mang JWT `expired_jwt` / `bad.jwt.token`. |
| Expected Output | OTP sai lần 5 bị khóa với `OTP_MAX_ATTEMPTS`; gửi lại trong 60s trả HTTP `429 RATE_LIMITED`; OTP quá hạn trả `400 OTP_EXPIRED`; JWT sai/hết hạn trả HTTP `401 TOKEN_EXPIRED`, `AuthController.restoreSession()` trả `false`, xóa `accessToken` và `CachedSessionUser` khỏi `TokenStore`, đặt `sessionExpiredNotice = true` về `/login`; riêng `/auth/login` sai mật khẩu trả `401` không kích hoạt nhầm luồng hết phiên ở `DioApiClient`. |
| Test steps | 1. Đăng nhập/đăng ký nhận challenge, gửi sai OTP 5 lần liên tiếp kiểm tra mã lỗi `OTP_MAX_ATTEMPTS`.<br>2. Gọi `authController.resendOtp()` trong khoảng cooldown `< 60s` kiểm tra mã lỗi `RATE_LIMITED`.<br>3. Gọi `authController.verifyOtp('123456')` với challenge quá `300s` kiểm tra mã lỗi `OTP_EXPIRED`.<br>4. Ghi `expired_jwt` + `CachedSessionUser` vào `InMemoryTokenStore`, chạy `restoreSession()` nhận `401 TOKEN_EXPIRED` và xác nhận về `AppMode.unauthenticated` kèm cờ `sessionExpiredNotice == true`. |
| Actual Output | `test/features/auth/auth_flow_test.dart` (`TC-03: resendOtp maps 429 RATE_LIMITED and verifyOtp maps OTP_EXPIRED`, `restoreSession on 401 TOKEN_EXPIRED clears token, cached user, and sets notice`, `register validates inputs and maps OTP_MAX_ATTEMPTS`), `test/core/network/dio_api_client_test.dart`, `src/backend/tests/test_auth.py` (`test_otp_wrong_5_times_locks_and_resend_cooldown_and_401`, `test_expired_otp_rejected`) và E2E Docker (`SCENE_AUTH: PASS`: `401` on `bad.jwt.token`) đều pass `100%`. |
| Result | `Passed` |

#### TC-04 — Từ chối đăng ký email đã xác minh trùng và mật khẩu ngắn dưới 8 ký tự

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-04` — Từ chối đăng ký email đã xác minh trùng (`409 EMAIL_ALREADY_EXISTS`) và mật khẩu `< 8` ký tự (`422`) |
| Related Use case | `UC-02`; `FR-002`, `GT-05`, `UI-02` (`Ca T2 #3`) |
| Context | Tài khoản `an@example.com` đã xác minh OTP tồn tại trong bảng `users` PostgreSQL 16; người dùng thao tác trên `RegisterScreen` hoặc gọi trực tiếp `AuthController.register()` / `POST /api/v1/auth/register`. |
| Input Data | (1) Mật khẩu biên dưới 7 ký tự `"1234567"` so với biên hợp lệ 8 ký tự `"12345678"`; (2) Mật khẩu xác nhận lệch `"Password999"`; (3) Email đã xác minh `"an@example.com"`. |
| Expected Output | Mật khẩu `7` ký tự bị `AuthController.register()` chặn tại client với `errorCode = 'VALIDATION_ERROR'` (`0` HTTP request gửi đi) và trên Backend trả `422 Unprocessable Entity`; nhập `confirmPassword` lệch trên `RegisterScreen` hiện `"Mật khẩu xác nhận không khớp."`; đăng ký trùng email đã xác minh `an@example.com` trả HTTP `409 EMAIL_ALREADY_EXISTS`. |
| Test steps | 1. Gọi `auth.register(displayName: 'An', email: 'an@example.com', password: '1234567')`, kiểm tra kết quả `false`, `errorCode == 'VALIDATION_ERROR'` và `apiClient.calls.isEmpty`.<br>2. Trên `RegisterScreen`, nhập mật khẩu `Password123` và xác nhận `Password999`, bấm `Key('register-submit')`, xác nhận thông báo lỗi và chưa gọi `POST /auth/register`.<br>3. Sửa đủ 8 ký tự `"12345678"` với email `"an@example.com"` kiểm tra API trả `409 EMAIL_ALREADY_EXISTS`. |
| Actual Output | `test/features/auth/auth_flow_test.dart` (`TC-04: register enforces 7 vs 8 char password boundary and maps 409 EMAIL_ALREADY_EXISTS`, `RegisterScreen (UI-02) shows validation message and blocks mismatched confirm password...`), `src/backend/tests/test_auth.py` (`test_register_duplicate_verified_email_and_short_password`) và E2E Docker (`SCENE_AUTH: PASS`, `409` + `422`) đều pass `100%`. |
| Result | `Passed` |

#### TC-05 — Đăng xuất tài khoản xóa JWT và cache đọc nhưng bảo toàn kho Khách SQLite

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-05` — Đăng xuất tài khoản xóa JWT và `account_read_cache` theo user nhưng bảo toàn kho Khách SQLite |
| Related Use case | `UC-01`, `UC-03`, `HT-02`; `GT-04` (`Ca T2 #4`) |
| Context | Thiết bị có dữ liệu Khách ngoại tuyến (`scopeNamespace = 'guest:local'`, hóa đơn `Hóa đơn Khách` và ảnh `/tmp/guest_tc05.jpg`), đồng thời người dùng `u_tc05` đã đăng nhập có JWT `jwt_tc05`, bản ghi cache trong `AccountReadCacheStore` và thông báo chưa đọc trong `notificationControllerProvider`. |
| Input Data | Bấm nút `Đăng xuất` (`Key('profile-logout')`) trên `ProfileScreen` (hoặc gọi `AuthController.logout()`, gồm cả trường hợp mất mạng `NetworkUncertainException` khi gọi `POST /auth/logout`). |
| Expected Output | JWT trong `TokenStore` trả `null`; bản ghi `account_read_cache` của `u_tc05` bị xóa (`null`); `notificationControllerProvider` và `unreadNotificationCountProvider` về rỗng/`0`; điều hướng trên 1 instance `GoRouter` về `/login` không phát sinh `StateError`; toàn bộ hóa đơn & ảnh trong kho Khách `guest:local` bảo toàn 100%. |
| Test steps | 1. Tạo và xác nhận hóa đơn Khách `Hóa đơn Khách` trong `GuestBillRepository`, đính kèm ảnh `/tmp/guest_tc05.jpg` vào `SqliteLocalBillImageStore` (`guest:local`).<br>2. Ghi dữ liệu cache tài khoản `u_tc05` vào `AccountReadCacheStore`, đặt trạng thái `authenticated` với `jwt_tc05` và 1 thông báo chưa đọc.<br>3. Gọi `AuthController.logout()` (trong cả unit test SQLite, widget test `ProfileScreen` và tình huống offline `NetworkUncertainException`).<br>4. Kiểm tra lại `TokenStore`, `AccountReadCacheStore`, `notificationControllerProvider` và truy vấn lại danh sách hóa đơn + ảnh của Khách. |
| Actual Output | `test/features/guest/guest_sqlite_test.dart` (`TC-05: AuthController.logout clears account_read_cache and JWT while preserving guest SQLite bills and images`), `test/features/auth/auth_flow_test.dart` (`Logout from ProfileScreen resets notifications and transitions without BillRepository StateError`, `logout clears JWT even when offline...`), `test/app/router_guard_test.dart` và kiểm tra thủ công trên `app-release.apk` (`Medium_Phone`) đều xác nhận không phát sinh ngoại lệ và dữ liệu Khách được bảo toàn. |
| Result | `Passed` |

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
| Test case | `TC-09` — Cưỡng chế phạm vi `PERSONAL`: từ chối người hưởng khác chủ hóa đơn hoặc gắn `group_id != null` |
| Related Use case | `UC-04`; `FR-006`, `HD03 §1.2` (`Ca T2 #2`) |
| Context | Người dùng `An` đã đăng nhập JWT hợp lệ trên PostgreSQL 16 (`exma_test`); `Bình` thuộc nhóm chung `gid` do `An` làm thành viên. |
| Input Data | (1) `POST /api/v1/bills` với `scope: "PERSONAL"`, `beneficiary_ids: [binh.id]`; (2) `POST /api/v1/bills` với `scope: "PERSONAL"`, `group_id: gid`, `beneficiary_ids: [an.id]`. |
| Expected Output | Cả 2 yêu cầu đều bị từ chối với HTTP `422 Unprocessable Entity`, mã lỗi `INVALID_BENEFICIARY_SCOPE`, không tạo bản ghi trong `bills` hay `obligation_ledger`. |
| Test steps | 1. Tạo tài khoản `An`, `Bình` và nhóm `gid`.<br>2. Gọi `POST /api/v1/bills` với `scope="PERSONAL"` và người hưởng là `Bình`.<br>3. Gọi `POST /api/v1/bills` với `scope="PERSONAL"` và `group_id=gid`.<br>4. Kiểm tra mã trạng thái HTTP và body `error.code`. |
| Actual Output | Hàm `test_personal_scope_enforcement_and_can_view_bill` (`tests/test_bills_cancel.py`) chạy trên Docker PostgreSQL 16 trả đúng HTTP `422` và `error.code == "INVALID_BENEFICIARY_SCOPE"` cho cả hai ca. |
| Result | `Passed` |

#### TC-10 — Quyền đọc `can_view_bill` nhất quán trên cả danh sách và chi tiết

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-10` — Quyền đọc `can_view_bill` nhất quán: ẩn bản nháp chưa mở khai phần, nháp Thùng rác và hóa đơn ngoài quyền |
| Related Use case | `UC-05`; `FR-016`, `FR-042` (`Ca T2 #2`, `#3`) |
| Context | `An` và `Bình` cùng thuộc nhóm `gid`; `An` tạo hóa đơn nháp `GROUP` nhưng chưa mở yêu cầu khai phần (`claim_status = "NONE"`). |
| Input Data | JWT của `Bình` gọi `GET /api/v1/bills` và `GET /api/v1/bills/{draft_id}` (cùng `bill_id` của bản nháp kín). |
| Expected Output | `GET /api/v1/bills` của `Bình` trả `200` nhưng không chứa `draft_id` trong `data.items`; `GET /api/v1/bills/{draft_id}` trả HTTP `404` với `error.code = "NOT_FOUND"`. |
| Test steps | 1. `An` gọi `POST /api/v1/bills` tạo nháp `GROUP` `draft_id` (`claim_status="NONE"`).<br>2. `Bình` gọi `GET /api/v1/bills` và kiểm tra danh sách trả về.<br>3. `Bình` gọi trực tiếp `GET /api/v1/bills/{draft_id}`.<br>4. Đối chiếu kết quả ẩn nhất quán trên cả hai endpoint. |
| Actual Output | Hàm `test_personal_scope_enforcement_and_can_view_bill` (`tests/test_bills_cancel.py`) xác nhận `draft_id` vắng mặt hoàn toàn trong `GET /api/v1/bills` của `Bình` và `GET /api/v1/bills/{draft_id}` trả `404 NOT_FOUND`. |
| Result | `Passed` |

#### TC-11 — Gửi lặp yêu cầu xác nhận hóa đơn cùng `Idempotency-Key` khi mạng chập chờn

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-11` — Gửi lặp yêu cầu xác nhận hóa đơn cùng `Idempotency-Key` và từ chối khi tái sử dụng key khác payload |
| Related Use case | `UC-04`, `HT-02`; `FR-014`, `FR-043`, `NFR-05` |
| Context | `An` tạo xong hóa đơn nháp `DIRECT` `100.000đ` chia cho `An` và `Bình` (`version = 1`), chuẩn bị gửi `POST /api/v1/bills/{id}/confirm`. |
| Input Data | Header `Idempotency-Key: "idem-confirm-bill-001"`: (1) gửi `{"expected_version": 1}` lần 1; (2) gửi lặp y nguyên lần 2; (3) gửi cùng key nhưng đổi body `{"expected_version": 2}`. |
| Expected Output | Lần 1 trả `200`, sinh đúng `1` dòng `ObligationLedger`; lần 2 replay trả `200` kèm header `X-Idempotent-Replayed: true` và tổng `ObligationLedger` vẫn là `1`; lần 3 trả `409 IDEMPOTENCY_PAYLOAD_MISMATCH`. |
| Test steps | 1. Tạo nháp `DIRECT` với `An` và `Bình`.<br>2. Gửi `POST /confirm` kèm `Idempotency-Key: idem-confirm-bill-001`.<br>3. Gửi lại đúng request đó lần 2 và đếm số bản ghi `obligation_ledger`.<br>4. Gửi lại cùng key nhưng tăng `expected_version` và kiểm tra mã lỗi `409`. |
| Actual Output | Hàm `test_idempotency_key_replay_and_payload_mismatch` (`tests/test_notifications_qr_idempotency.py`) chạy trên PostgreSQL 16 xác nhận lần 2 có `X-Idempotent-Replayed == "true"`, đúng 1 dòng `ObligationLedger`, lần 3 trả `409 IDEMPOTENCY_PAYLOAD_MISMATCH`. |
| Result | `Passed` |

### 3.2.3. Cụm 3 — Quét hóa đơn OCR on-device & gợi ý thông minh (`TC-12`–`TC-16`)

#### TC-12 — Nhận dạng ảnh hóa đơn rõ nét trên Android khi tắt mạng và đưa vào bản nháp

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-12` — Nhận dạng ảnh hóa đơn rõ nét trên Android khi tắt mạng, trích dòng hàng và đưa vào nháp |
| Related Use case | `UC-04`, `HT-01`; `FR-008`–`010`, `NFR-03`, `NFR-07` |
| Context | APK real mode đã freeze tại 28e018d; ML Kit/OpenCV bundled. Phiên emulator tắt mạng; nhập ảnh qua Photo Picker. Kiểm thử truyền dữ liệu và lưu nháp được tách khỏi nhận dạng ảnh. |
| Input Data | Demo HD05: Quán Nhà, ngày 07/11/2026; Pizza Q=1/P=180.000đ/T=180.000đ; Mì 1/120.000đ/120.000đ; Nước 3/20.000đ/60.000đ. Ảnh03 và05 dùng trong retest UI bổ sung. |
| Expected Output | Trích dòng hàng ngoại tuyến; cho rà soát và chuyển dữ liệu sang nháp sau thao tác Áp dụng; không tự CONFIRMED. Trường thiếu phải được rà sửa. |
| Test steps | 1. Bật airplane, tắt Wi-Fi/data.<br>2. Chọn ảnh bằng Photo Picker, đối chiếu món/Q/P/T với ảnh gốc.<br>3. Áp dụng vào editor, kiểm tra metadata và lưu nháp riêng.<br>4. Kiểm tra không có confirm tự động. |
| Actual Output | Native final trả merchant “QUÁN NHÀ”, ngày 2026-11-07, đúng ba Q/P/T trên; computed=printed 360.000đ, discrepancy 0. Toàn bộ output03 giữ nguyên 3 dòng/124.000đ. Người dùng xác nhận Photo Picker thành công cho demo,03 và05. Kiểm thử repository riêng xác nhận save-only giữ DRAFT, chưa tự confirm; đây không phải bằng chứng cùng một phiên UI đã thực hiện đủ mọi bước lưu. [BB], §6. Minh chứng: [ai8_review_integration_test.dart](../../../../src/mobile_app/test/ai/ai8_review_integration_test.dart); [ai_draft_acceptance_test.dart](../../../../src/mobile_app/test/ai/ai_draft_acceptance_test.dart). |
| Result | Đạt các phép kiểm tự động đã nêu; có xác nhận UI emulator chọn lọc. Chưa đủ chứng cứ kết luận toàn bộ TC đạt trên thiết bị vật lý/E2E. Các lớp kiểm thử được phân biệt trong Actual Output. |

#### TC-13 — Hóa đơn mờ thiếu đơn giá hoặc số lượng giữ nguyên `null` và khóa nút Áp dụng

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-13` — Hóa đơn mờ thiếu đơn giá/số lượng giữ `null`, gắn `needs_review = true` và khóa nút Áp dụng |
| Related Use case | `UC-04`, `HT-01`; `FR-009`, `FR-010`, `HD05 §3` (`Ca T2 #5`) |
| Context | Parser không được suy Q/P bị khuyết; controller chỉ cho Áp dụng khi các dòng hợp lệ. Kiểm thử fixture lỗi và native thiếu field là hai nguồn evidence khác nhau. |
| Input Data | Fixture assets/ocr/hd05_3.json: Sữa tươi Q=1,P=45.000đ; Bánh mì gói Q=null,P=null,T=null, needsReview=true, reasons MISSING_QUANTITY/MISSING_UNIT_PRICE. Native25 có BVS thiếu Q trong OCR tree;26 không rõ scope. |
| Expected Output | Giữ null, needsReview và khóa Áp dụng đến khi sửa/xóa dòng thiếu; hủy giữ nháp cũ. Không default1, điền0 giả, sửa digits hoặc vượt scope guard. |
| Test steps | 1. Đưa fixture/ảnh thiếu trường vào pipeline.<br>2. Kiểm tra null, lý do review và nút Áp dụng.<br>3. Sửa hoặc xóa dòng, kiểm tra gate mở khi hợp lệ.<br>4. Hủy và đối chiếu nháp gốc. |
| Actual Output | Fixture missingFields giữ trống Q/P của Bánh mì gói, gắn cờ rà soát; widget tests chặn Áp dụng đến khi sửa/xóa hợp lệ và bảo toàn nháp khi hủy. Native25 giữ Q null, computed 124.000đ/printed 132.000đ; không suy Q=1. Frozen26 giữ 15FN/abstention. Fixture qua MockOcrService kiểm tra review gate, không chứng minh chất lượng nhận dạng ảnh mờ; [BB], §6. Minh chứng: [ocr_flow_test.dart](../../../../src/mobile_app/test/features/ocr/ocr_flow_test.dart). |
| Result | Đạt các phép kiểm tự động đã nêu; chưa đủ chứng cứ kết luận toàn bộ TC đạt trên thiết bị vật lý/E2E. Các lớp kiểm thử được phân biệt trong Actual Output. |

#### TC-14 — Phát hiện chênh lệch 30.000đ giữa tổng in và tổng dòng đọc được

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-14` — Phát hiện chênh lệch `30.000đ` giữa tổng in (`360.000đ`) và tổng dòng (`330.000đ`), sửa dòng Nước khớp tổng |
| Related Use case | `UC-04 5b`, `HT-01`; `FR-010`, `UI-09`/`UI-10` (`Ca T2 #5`) |
| Context | Luồng rà HD05; nhận diện native và sửa dòng được kiểm tra riêng. Discrepancy bắt buộc banner, không tự tạo tiền; gate dòng thiếu/review vẫn áp dụng. |
| Input Data | Demo printed 360.000đ, computed 330.000đ; Nước Q=3, P=10.000đ. Sau sửa P=20.000đ, tổng dòng thành360.000đ. |
| Expected Output | Hiện lệch30.000đ; không thêm adjustment hoặc ép tổng. Sửa đúng dòng Nước làm discrepancy=0 và banner biến mất; thao tác Áp dụng không tự xác nhận hóa đơn. |
| Test steps | 1. Chọn demo discrepancy.<br>2. Đối chiếu tổng in/tổng dòng và banner.<br>3. Sửa P của Nước thành20.000đ.<br>4. Kiểm tra360.000đ, hết banner và chuyển vào nháp. |
| Actual Output | Native bản cuối giữ computed 330.000đ, printed 360.000đ, discrepancy 30.000đ. Trước bản sửa cuối, người dùng đã quan sát sửa P của Nước từ10.000đ lên20.000đ làm tổng về360.000đ và banner biến mất; sau bản cuối xác nhận retest demo qua Photo Picker thành công, chưa có biên bản riêng ghi lại toàn thao tác sửa. Widget test xác minh chuỗi sửa/áp dụng draft-only trong suite 315/315. [BB], §6. Minh chứng: [ocr_flow_test.dart](../../../../src/mobile_app/test/features/ocr/ocr_flow_test.dart). |
| Result | Đạt các phép kiểm tự động đã nêu; có xác nhận UI emulator chọn lọc. Chưa đủ chứng cứ kết luận toàn bộ TC đạt trên thiết bị vật lý/E2E. Các lớp kiểm thử được phân biệt trong Actual Output. |

#### TC-15 — Tự động gợi ý phân loại mặt hàng theo từ khóa nhiều từ nhất và bảo toàn sửa tay

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-15` — Tự động gợi ý phân loại mặt hàng theo từ khóa dài nhất (`AI4`) và bảo toàn lựa chọn sửa tay |
| Related Use case | `UC-04`; `FR-011`, `BR-08` |
| Context | Classifier từ điển được nạp cho cả nhập tay và OCR; lựa chọn category do người dùng sửa phải được bảo toàn. |
| Input Data | Từ unit test: “  ĐIỆN — Cà-PHÊ HẠT!  ”; CÀ PHÊ HẠT/ca phe hat/NFD; “nước rửa chén”; “taxi giày”/“giày taxi”; “extra tràm”. Widget: nuoc rua chen, P=42.000đ, chủ chọn Mua sắm rồi đổi tên thành Phở. |
| Expected Output | Ưu tiên cụm từ nhiều từ nhất; hòa điểm theo thứ tự từ điển; tên không khớp trả UNCATEGORIZED. Không ghi đè category sửa tay khi sửa tên hoặc Q/P. |
| Test steps | 1. Chạy các ca từ khóa chồng lấn và chuẩn hóa.<br>2. So category với fixture.<br>3. Chọn category tay, sửa tên/Q/P.<br>4. Đối chiếu lựa chọn và luồng nhập tay/OCR. |
| Actual Output | Chuẩn hóa trả dien ca phe hat; các biến thể cà phê hạt → GROCERIES, matchedKeyword=cà phê hạt. Nước rửa chén → UTILITIES; hai thứ tự taxi/giày → TRANSPORT; extra tràm → UNCATEGORIZED. Widget ban đầu gợi ý Sinh hoạt; sau chọn Mua sắm và đổi thành Phở, category vẫn shopping, repo.confirms=0. Các kết quả nằm trong suite 315/315, không là category accuracy trên corpus; [BB], §6. Minh chứng: [keyword_category_classifier_test.dart](../../../../src/mobile_app/test/ai/keyword_category_classifier_test.dart); [ai_fe_integration_test.dart](../../../../src/mobile_app/test/ai/ai_fe_integration_test.dart). |
| Result | Đạt các phép kiểm tự động đã nêu; chưa đủ chứng cứ kết luận toàn bộ TC đạt trên thiết bị vật lý/E2E. Các lớp kiểm thử được phân biệt trong Actual Output. |

#### TC-16 — Gợi ý tổ hợp người hưởng từ lịch sử hóa đơn nhóm và lọc người ngoài phạm vi

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-16` — Gợi ý tổ hợp người hưởng từ lịch sử hóa đơn `CONFIRMED` cùng nhóm (`AI5`), lọc ngoài phạm vi |
| Related Use case | `UC-04`; `FR-013`, `HD05 §2` |
| Context | Lịch sử được truy vấn đúng scopeNamespace và groupId; chỉ CONFIRMED. Mọi tổ hợp gợi ý phải nằm trong allowedParticipantIds và cần thao tác opt-in. |
| Input Data | Namespace user:an, group-1; allowed=[an,binh,chi], tên CA-PHE DEN. Bill1 có [chi,an] và bản lặp [an,chi]; bill 2 [an,chi] với tên NFD; bill 3 [binh]. Ca riêng: [an,outsider], history rỗng, khác namespace/nhóm, DRAFT/CANCELLED/TRASHED. |
| Expected Output | Không có lịch sử hợp lệ trả null. Đếm hóa đơn riêng biệt, hòa điểm tất định; loại tổ hợp chứa ID ngoài phạm vi. Chỉ gán sau khi chọn và giữ phân bổ sửa tay. |
| Test steps | 1. Cấp các tập lịch sử và allowed IDs theo fixture.<br>2. Đối chiếu tổ hợp/null và thứ tự hòa điểm.<br>3. Mở editor, kiểm tra chưa tự gán.<br>4. Chọn gợi ý và kiểm tra phân bổ tay được bảo toàn. |
| Actual Output | Gợi ý [an,chi], matchCount=2: hai dòng bill 1 chỉ tính một hóa đơn. Tổ hợp [an,outsider] và allocations rỗng bị loại; thêm bill hợp lệ [binh] thì trả [binh], count1. History rỗng, không khớp tên, allowed rỗng hoặc sai scope/group/status trả null. Khi hòa một bill mỗi tổ hợp, [an,chi] được chọn tất định; widget giữ phân bổ tay và chỉ áp dụng khi chọn. [BB], §6. Minh chứng: [history_beneficiary_suggester_test.dart](../../../../src/mobile_app/test/ai/history_beneficiary_suggester_test.dart); [ai_fe_integration_test.dart](../../../../src/mobile_app/test/ai/ai_fe_integration_test.dart). |
| Result | Đạt các phép kiểm tự động đã nêu; chưa đủ chứng cứ kết luận toàn bộ TC đạt trên thiết bị vật lý/E2E. Các lớp kiểm thử được phân biệt trong Actual Output. |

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
| Test case | `TC-18` — Chặn `MEMBER` sửa thông tin nhóm hoặc mời thành viên mới (`403`) và chặn mời trùng (`409`) |
| Related Use case | `UC-08`, `UC-09`; `FR-023`, `FR-042` (`Ca T2 #3`) |
| Context | `Chi` tạo nhóm *Nhà chung* (`OWNER`); mời `An` (`ACCEPTED` làm `MEMBER`) và `Mai` (`DECLINED` qua `/respond`). |
| Input Data | (1) `An` (`MEMBER`) gọi `PATCH /groups/{id}` đổi tên nhóm; (2) `An` gọi `POST /groups/{id}/invitations` mời `Mai`; (3) `Chi` (`OWNER`) mời lại `An` (đã là thành viên). |
| Expected Output | Hai thao tác của `An` bị chặn với HTTP `403 FORBIDDEN`; thao tác của `Chi` mời trùng `An` bị chặn với HTTP `409 ALREADY_MEMBER`. |
| Test steps | 1. `Chi` tạo nhóm, mời `An` và `Mai`.<br>2. `An` chấp nhận và `Mai` từ chối lời mời qua `POST /invitations/{id}/respond`.<br>3. Dùng JWT của `An` gọi `PATCH /groups/{id}` và `POST /groups/{id}/invitations`.<br>4. Dùng JWT của `Chi` gọi `POST /groups/{id}/invitations` với email của `An`. |
| Actual Output | Hàm `test_group_invite_accept_and_member_permission_blocks` (`tests/test_groups_claims.py`) xác nhận `An` nhận `403 FORBIDDEN` ở cả 2 API và `Chi` mời trùng `An` nhận `409 ALREADY_MEMBER`. |
| Result | `Passed` |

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
| Test case | `TC-20` — Chủ HĐ sửa dòng hàng tăng `content_version` làm đề nghị chờ thành `SUPERSEDED`, và chặn gửi trễ sau sửa dòng hoặc sau `CONFIRMED` |
| Related Use case | `UC-10 2c`, `UC-11 6a`; `HD03 §3.1` (`Ca T2 #13`) |
| Context | `An` mở khai phần cho nháp nhóm `H02` (`content_version = 1`), `Bình` và `Chi` đang tương tác trên `content_version = 1`. |
| Input Data | (1) `An` gọi `PUT /bills/{id}` sửa tên/giá món ăn; (2) `Chi` gửi `POST /bills/{id}/claims/submit` với `expected_content_version: 1` (cũ); (3) `An` chốt hóa đơn (`POST /confirm`) rồi `Chi` gửi `claims/submit` với `expected_content_version: 2`. |
| Expected Output | Sau `PUT /bills/{id}`, `content_version` tăng lên `2` và các đề nghị cũ bị vô hiệu; cả 2 lượt `claims/submit` trễ (dùng version cũ hoặc sau `CONFIRMED`) đều bị chặn với HTTP `409`. |
| Test steps | 1. Mở khai phần trên nháp `GROUP` `content_version = 1`.<br>2. `An` sửa dòng hàng qua `PUT /api/v1/bills/{id}`.<br>3. `Chi` gửi `claims/submit` với `expected_content_version = 1`.<br>4. `An` chốt hóa đơn (`CONFIRMED`), sau đó `Chi` thử gửi `claims/submit` với `content_version` mới. |
| Actual Output | Hàm `test_parallel_claims_not_used_and_content_version_supersession` (`tests/test_groups_claims.py`) xác nhận `content_version` tăng từ `1` lên `2`, cả hai lần gửi trễ đều nhận HTTP `409`. |
| Result | `Passed` |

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
| Test case | `TC-22` — Bù trừ nợ chéo 3 bên, giữ đúng số dư khi chưa trả, chặn `MEMBER` (`403`) và chặn 2 đợt đồng thời chiếm trùng nguồn (`409`) |
| Related Use case | `UC-13`, `UC-14`; `FR-027`–`032`, `BR-04`, `BR-05` (`Ca T2 #10`) |
| Context | Nhóm do `Chi` làm `OWNER`; `An` ứng `300k` (chia 3 cho `An`, `Bình`, `Chi`), `Bình` ứng `120k` (chia 2 cho `An`, `Bình`). |
| Input Data | (1) `An` (`MEMBER`) gọi `POST /api/v1/settlements`; (2) 2 thread song song thay mặt `Chi` (`OWNER`) gọi `issue_settlement` cho cùng nhóm `gid`; (3) `An` gọi `GET /api/v1/debts/summary`. |
| Expected Output | `An` bị chặn `403 FORBIDDEN`; trong 2 thread đồng thời của `Chi`, đúng 1 thread tạo đợt thành công (`201`) và 1 thread bị chặn `409 SOURCE_ALREADY_RESERVED`; khi đợt mới `ISSUED`, `/debts/summary` của `An` giữ nguyên `my_to_receive_vnd = 140000`. |
| Test steps | 1. Chốt 2 hóa đơn nhóm giữa `An`, `Bình`, `Chi`.<br>2. `An` gọi `POST /settlements` kiểm tra `403`.<br>3. Dùng `ThreadPoolExecutor(max_workers=2)` gọi đồng thời `issue_settlement` trên 2 session PostgreSQL.<br>4. Gọi `GET /debts/summary` của `An` xác nhận không trừ sớm số dư. |
| Actual Output | Hàm `test_cross_netting_owner_only_and_concurrent_source_reservation` (`tests/test_settlements_ledger.py`) xác nhận `An` nhận `403 FORBIDDEN`, 2 thread đồng thời trả đúng `[201, 409]`, và `sum_an["my_to_receive_vnd"] == 140000`. |
| Result | `Passed` |

#### TC-23 — Phát hành tất toán khi nợ chéo triệt tiêu hoàn toàn về 0đ

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-23` — Phát hành tất toán khi nợ chéo triệt tiêu hoàn toàn về `0đ`: chuyển thẳng `COMPLETED_BY_NETTING`, gắn đủ nguồn, không tạo nhận giả |
| Related Use case | `UC-14 5a`; `FR-030`, `FR-031`, `BR-04` (`Ca T2 #11`) |
| Context | `An` ứng `100.000đ` chia 2 cho `An`–`Bình` (`Bình` nợ `An` `50k`) và `Bình` ứng `100.000đ` chia 2 cho `An`–`Bình` (`An` nợ `Bình` `50k`). |
| Input Data | `An` gọi `POST /api/v1/settlements` với `{"scope": "PAIR", "counterparty_id": binh.id}`. |
| Expected Output | Đợt tất toán trả HTTP `201`, trạng thái chuyển thẳng `COMPLETED_BY_NETTING`, `transfers = []`, tạo đủ `2` bản ghi `SettlementBatchSource`, `0` bản ghi `PaymentReceipt`, và cả 2 `ObligationLedger` về `SETTLED` (`remaining = 0`). |
| Test steps | 1. Tạo và chốt 2 hóa đơn `DIRECT` cân bằng nợ chéo giữa `An` và `Bình`.<br>2. Gọi `POST /api/v1/settlements` phạm vi `PAIR`.<br>3. Truy vấn DB kiểm tra `SettlementBatchSource`, `PaymentReceipt` và `ObligationLedger`. |
| Actual Output | Hàm `test_zero_netting_completes_immediately_with_sources_and_no_receipts` (`tests/test_settlements_ledger.py`) xác nhận `status == "COMPLETED_BY_NETTING"`, `transfers == []`, `len(sources) == 2`, `PaymentReceipt.count() == 0`, tất cả ledger về `SETTLED` (`0đ`). |
| Result | `Passed` |

#### TC-24 — Lưu thông tin nhận tiền, tải ảnh QR private đúng quyền và chặn Path Traversal

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-24` — Lưu hồ sơ nhận tiền, giữ nguyên QR khi sửa STK, tải ảnh QR private (`200`) và chặn ngoài quyền / MIME sai (`403`/`404`/`422`) |
| Related Use case | `UC-15`, `UC-16`; `FR-033`–`035`, `FR-042`, `NFR-02` (`Ca T2 #14`) |
| Context | `An` tạo hồ sơ nhận tiền và upload ảnh PNG QR; `Bình` có lệnh chuyển trả tiền cho `An`; `Stranger` là tài khoản ngoài cuộc. |
| Input Data | (1) `An` upload `qr.png` rồi gọi `PUT /users/me/payment-profile` đổi STK; (2) `Bình` gọi `GET /transfers/{id}` và `GET /transfers/{id}/recipient-qr`; (3) `Stranger` gọi `GET /payment-profiles/{an.id}` và `GET /transfers/{id}/recipient-qr`; (4) `An` thử upload file `evil.txt` (`text/plain`). |
| Expected Output | Đổi STK không làm mất `has_qr`/`qr_storage_key`; `Bình` tải đúng bytes ảnh QR (`200`); `Stranger` bị chặn `403`/`404`; upload file sai định dạng trả `422 VALIDATION_ERROR`; các unit test Path Traversal & Redaction đều pass. |
| Test steps | 1. `An` cập nhật hồ sơ ngân hàng và upload `qr.png`.<br>2. `An` gọi `PUT /users/me/payment-profile` đổi STK và kiểm tra `qr_storage_key` được giữ nguyên.<br>3. Tạo lệnh chuyển từ `Bình` sang `An`, cho `Bình` và `Stranger` truy cập `/recipient-qr`.<br>4. Thử upload `evil.txt` kiểm tra `422`. |
| Actual Output | Hai hàm `test_qr_upload_preserves_qr_on_profile_update_and_blocks_unauthorized` và `test_qr_upload_rejects_oversize_or_invalid_mime` (`tests/test_notifications_qr_idempotency.py`) cùng `TestQrPathTraversalAndRedaction` (`tests/test_core_refactor_units.py`) pass 100%. |
| Result | `Passed` |

#### TC-25 — Trên H01, Chi mở thông tin chuyển khoản rồi báo đã chuyển 90.000đ giữ nguyên số dư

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
| Test case | `TC-26` — `An` xác nhận nhận đủ `1/2` (`90.000đ` của `Chi`) khấu trừ tức thì nợ của `Chi` về `0đ`, giữ nguyên nợ khi `DISPUTED` |
| Related Use case | `UC-18`; `FR-037`, `FR-038`, `HD06 §1.3` (`Ca T2 #7`) |
| Context | Trên `H01` (`360k`: `Bình` nợ `An` `180k`, `Chi` nợ `An` `90k`), `Chi` phát hành xong đợt tất toán và cả `Chi` lẫn `Bình` đã báo chuyển tiền (`PENDING_CONFIRMATION`). |
| Input Data | (1) `An` gọi `POST /transfers/{t_binh}/dispute` với lý do `"Chưa thấy tiền"`; (2) `Bình` báo chuyển lại; (3) `An` gọi `POST /transfers/{t_chi}/confirm-received`. |
| Expected Output | Khi `Chi` báo chuyển và khi `An` `dispute` `Bình`, nợ chưa đổi; ngay sau khi `An` xác nhận `t_chi`, `my_to_pay_vnd` của `Chi` trên `/debts/summary` giảm ngay về `0đ`, đợt vẫn ở `ISSUED` (`1/2`), sau đó xác nhận nốt `t_binh` đưa đợt về `COMPLETED` (`2/2`). |
| Test steps | 1. Tạo đợt tất toán cho `H01` có 2 lệnh chuyển (`Chi → An` `90k`, `Bình → An` `180k`).<br>2. `Chi` và `Bình` báo đã chuyển; `An` gọi `/dispute` cho `Bình`.<br>3. `Bình` báo chuyển lại; `An` gọi `/confirm-received` cho `Chi` và kiểm `/debts/summary` của `Chi`.<br>4. `An` xác nhận nốt khoản của `Bình` và kiểm trạng thái đợt + `PaymentReceipt`. |
| Actual Output | Hàm `test_report_paid_confirm_partial_dispute_and_concurrent_for_update` (`tests/test_settlements_ledger.py`) xác nhận nợ của `Chi` giữ `90.000đ` lúc `report-paid`, về `0đ` ngay sau khi nhận `1/2` (`status == "ISSUED"`), và sang `COMPLETED` với `2` `PaymentReceipt` sau khoản thứ 2. |
| Result | `Passed` |

#### TC-27 — Xác nhận đồng thời 2 khoản chuyển dưới khóa `FOR UPDATE` và chống khấu trừ kép

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-27` — Hai giao dịch xác nhận 2 khoản khác nhau đồng thời dưới khóa `FOR UPDATE` đưa đợt về `COMPLETED (2/2)` và lặp cùng 1 khoản chỉ khấu trừ 1 lần |
| Related Use case | `UC-18`; `FR-039`, `FR-043`, `NFR-05`, `HD06 §2` (`Ca T2 #8`, `#9`) |
| Context | Đợt tất toán `ISSUED` có 2 lệnh chuyển `t_1` (`Bình → An`) và `t_2` (`Chi → An`) đều đang `PENDING_CONFIRMATION`. |
| Input Data | (1) Dùng `ThreadPoolExecutor(max_workers=2)` chạy đồng thời `confirm_received` trên `t_1` và `t_2` với 2 session PostgreSQL riêng; (2) Gửi lặp `POST /transfers/{t_chi}/confirm-received` cùng `Idempotency-Key: "confirm-chi-1"`. |
| Expected Output | Không xảy ra deadlock, 1 trong 2 thread đồng thời đưa đợt sang `COMPLETED`, sinh đúng `2` `PaymentReceipt`; gọi lặp cùng `Idempotency-Key` trả header `X-Idempotent-Replayed: true` và không trừ đúp. |
| Test steps | 1. Chuẩn bị đợt có 2 lệnh chuyển ở trạng thái `PENDING_CONFIRMATION`.<br>2. Chạy song song `confirm_received` cho 2 lệnh trên 2 luồng với 2 session DB độc lập.<br>3. Kiểm tra tổng số `PaymentReceipt` và trạng thái `COMPLETED`.<br>4. Gửi lặp `confirm-received` cùng `Idempotency-Key` và kiểm header `X-Idempotent-Replayed`. |
| Actual Output | Hai hàm `test_concurrent_confirm_two_transfers_completes_batch_cleanly` và `test_report_paid_confirm_partial_dispute_and_concurrent_for_update` (`tests/test_settlements_ledger.py`) xác nhận `"COMPLETED" in results`, `PaymentReceipt.count() == 2`, và replay trả `X-Idempotent-Replayed == "true"`. |
| Result | `Passed` |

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
| Test case | `TC-31` — Chặn hủy nhánh `2b` (`409 BILL_HAS_PENDING_TRANSFER`) khi hóa đơn có khoản chuyển đang `PENDING_CONFIRMATION` hoặc `DISPUTED` |
| Related Use case | `UC-21 2b`; `FR-047`, `HD03 §4.6` |
| Context | Hóa đơn `CONFIRMED` `100.000đ` của `An` đã nằm trong đợt tất toán có `SettlementBatchSource`, đồng thời có `TransferItem` liên kết qua `TransferSourceAllocation` đang `PENDING_CONFIRMATION`. |
| Input Data | `An` gọi `POST /api/v1/bills/{bill.id}/cancel` với `{"expected_version": bill.version, "reason": "Test 2b"}`. |
| Expected Output | Hệ thống chặn hủy với HTTP `409 Conflict` và `error.code == "BILL_HAS_PENDING_TRANSFER"` (ưu tiên cao hơn `2a BILL_LOCKED_IN_SETTLEMENT`). |
| Test steps | 1. Chốt hóa đơn `DIRECT` `100k` giữa `An` và `Bình`.<br>2. Gắn `SettlementBatchSource` (`ACTIVE`) và kiểm thử bước `2a` (`BILL_LOCKED_IN_SETTLEMENT`).<br>3. Thêm `TransferItem` (`PENDING_CONFIRMATION`) nối qua `TransferSourceAllocation`.<br>4. Gọi `POST /api/v1/bills/{bill.id}/cancel` kiểm tra mã lỗi `2b`. |
| Actual Output | Hàm `test_cancel_blocks_2a_2b_2c_priority` (`tests/test_bills_cancel.py`) xác nhận khi chưa có transfer thì trả `409 BILL_LOCKED_IN_SETTLEMENT`, sau khi có transfer chờ thì trả đúng `409 BILL_HAS_PENDING_TRANSFER`. |
| Result | `Passed` |

#### TC-32 — Chặn hủy nhánh 2c với ưu tiên cao nhất khi đã có tiền thực nhận và đua tranh đồng thời

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-32` — Chặn hủy nhánh `2c` (`409 BILL_HAS_CONFIRMED_RECEIPT`) theo thứ tự ưu tiên `2c > 2b > 2a` và đua tranh hủy vs phát hành đợt chỉ 1 bên thắng |
| Related Use case | `UC-21 2c, 4a`; `FR-047`, `HD03 §4.6` (`Ca T2 #12`) |
| Context | (1) Hóa đơn trong bối cảnh `TC-31` được ghi nhận thêm `PaymentReceipt` (`100.000đ`); (2) Hóa đơn `CONFIRMED` khác chưa tất toán bị gọi `cancel_bill` và `issue_settlement` đồng thời. |
| Input Data | (1) `An` gọi `POST /api/v1/bills/{bill.id}/cancel`; (2) `ThreadPoolExecutor(max_workers=2)` chạy song song `cancel_bill` và `issue_settlement` trên 2 session PostgreSQL độc lập. |
| Expected Output | Ở (1), hệ thống trả `409 BILL_HAS_CONFIRMED_RECEIPT` (không mở nhánh hoàn tiền `MR-01`); ở (2), khóa dòng đảm bảo đúng 1 bên thắng (`200` hoặc `201`) và bên còn lại nhận lỗi xung đột. |
| Test steps | 1. Thêm `PaymentReceipt` (`received_amount_vnd=100000`) vào transfer đang test ở `TC-31`.<br>2. Gọi `POST /cancel` xác nhận độ ưu tiên `2c > 2b > 2a`.<br>3. Tạo hóa đơn `CONFIRMED` mới và chạy song song `cancel_bill` với `issue_settlement` qua `ThreadPoolExecutor`.<br>4. Kiểm tra chỉ có đúng 1 giao dịch thành công. |
| Actual Output | Hàm `test_cancel_blocks_2a_2b_2c_priority` (`tests/test_bills_cancel.py`) trả `409 BILL_HAS_CONFIRMED_RECEIPT`, và `test_concurrent_cancel_vs_issue_settlement_only_one_wins` (`tests/test_settlements_ledger.py`) xác nhận `wins == 1`. |
| Result | `Passed` |

### 3.2.7. Cụm 7 — Tra cứu thông minh, lịch sử giá, thống kê tháng & thông báo (`TC-33`–`TC-37`)

#### TC-33 — Chuẩn hóa tiếng Việt không dấu, xếp hạng 4 tầng và kiểm tra bộ lọc mặt hàng

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-33` — Chuẩn hóa tiếng Việt không dấu & xếp hạng 4 tầng kết hợp 4 bộ lọc; từ chối ngày/giá đảo ngược (`422`) |
| Related Use case | `UC-06`; `FR-018`, `FR-019`, `HD07 §1–2` (`Ca T2 #14`) |
| Context | Đối chiếu HD07 trên repository SQLite và FastAPI/PostgreSQL thực trong P05. SQLite guest dùng DB riêng từng owner; không coi là authenticated authorization. |
| Input Data | Fixture search-01: q=cà phê đen. Search-41: q=ca phe den, ngày 07/11/2026–07/11/2026, merchant=Cà phê Sân, category=FOOD_DRINK, giá29.000–32.000đ. Search-48 đảo ngày 01/12→01/11/2026; search-49 min50.000>max20.000đ. ID ký hiệu Ixxx là suffix của UUID fixture 01930000-0000-7000-8210-000000000xxx. |
| Expected Output | Search-01 yêu cầu ordered prefix I001,I003,I020,I002; search-41 exact order I001,I020. Search-48/49 trả422 VALIDATION_ERROR. Lịch sử tách đơn vị; xếp hạng4 tầng, hòa điểm và fuzzy phải tương đương HD07, chỉ CONFIRMED/có quyền. |
| Test steps | 1. Nạp fixture vào môi trường tách biệt.<br>2. Gọi đủ50 query ở mỗi implementation, so ID/thứ tự và lỗi.<br>3. Kiểm4 ca history, top-5 theo mẫu số định trước.<br>4. Đối chiếu supplemental contract diagnostics. |
| Actual Output | Correctness P05 ở cả SQLite/FastAPI đạt thứ tự ID yêu cầu cho search-01/41; search-48/49 trả lỗi VALIDATION_ERROR theo adapter tương ứng (HTTP FastAPI 422, SQLite kiểm mã lỗi repository). Toàn bộ 50 query và4 history pass, top-5 all-required25/25; P06 kiểm lại SQLite cùng kết quả. Diagnostic333/795 cặp khác score pg_trgm,1 cặp khác membership0,30; direct SQLite còn khác HTTP boundary/envelope. Vì vậy chưa đạt toàn Expected Output. [BB], §5. Minh chứng: [guest_sqlite_test.dart](../../../../src/mobile_app/test/features/guest/guest_sqlite_test.dart). |
| Result | Đạt bộ fixture 50+4 trong phạm vi đo. Chưa đạt tương đương toàn công thức HD07; TC-33 chưa được kết luận đạt toàn hợp đồng/E2E, cần BE/DP rà soát. |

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
| Related Use case | `UC-19`; `FR-040`–`042`, `NFR-11`, `UI-40`, `UI-41` (`Ca T2 #3`) |
| Context | Tài khoản đã đăng nhập có `MainShell` tự động gọi `bootstrapAuthenticatedSession()` lúc cold-start/vào `/home`; gateway push mặc định là `NoopPushMessagingGateway` khi không cấu hình khóa Firebase; hộp thư chứa thông báo chưa đọc trỏ tới hóa đơn đã mất quyền (`403`/`404`). |
| Input Data | Danh sách thông báo gồm item chưa đọc (`resource_type: 'BILL'`, `resource_id: 'b_revoked'` / `'b_gone'`) và item đã đọc; bấm `Key('notif-item-n1')` trên `NotificationsScreen` hoặc gọi `resolveAndOpen()`; gọi `syncFcmToken()`/`clearFcmToken()` ở chế độ fallback. |
| Expected Output | Ngay tại `/home`, badge chưa đọc trên `Key('nav-notifications')` cập nhật chính xác; `NotificationsScreen` hiển thị `Key('notif-search')` và tách rõ nhóm `CẦN XỬ LÝ` (chưa đọc) với `CẬP NHẬT` (đã đọc); `NoopPushMessagingGateway` fallback an toàn không crash/không lỗi DB; chạm thông báo gọi `POST /notifications/{id}/read` (chỉ đổi `is_read`, không gọi endpoint duyệt/xác nhận), sau đó gọi `GET /bills/{id}` gặp `403`/`404` → trả `null` và hiện thông báo `"Bạn không còn quyền xem hoặc dữ liệu không còn tồn tại."`. |
| Test steps | 1. Khởi chạy `BillsApp` ở trạng thái `authenticated` có 1 thông báo chưa đọc, xác nhận `/home` hiện badge `'1'` trước khi mở tab Thông báo.<br>2. Mở `NotificationsScreen`, kiểm tra nút `Key('notif-search')` và hai tiêu đề phân nhóm `CẦN XỬ LÝ`, `CẬP NHẬT`.<br>3. Gọi `syncFcmToken()` và `clearFcmToken()` với gateway mặc định `NoopPushMessagingGateway` xác nhận an toàn.<br>4. Chạm item trỏ tới `b_gone`/`b_revoked` trả `403`/`404`, kiểm tra thông báo chặn điều hướng và giảm badge chưa đọc về `0`. |
| Actual Output | `test/features/home/home_and_shell_test.dart` (`MainShell prefetches notifications and syncs FCM once on authenticated cold-start to /home`, `NotificationsScreen (UI-40)...`), `test/features/notifications/notifications_test.dart` (`NotificationController blocks stale/revoked 404 push and syncs FCM`, `NotificationsScreen renders items and blocks revoked target`, `TC-36/TC-37...`), `src/backend/tests/test_notifications_qr_idempotency.py` và E2E Docker Cảnh 7 (`SCENE_SEARCH_STATS_NOTIF: PASS`) đều pass `100%`. |
| Result | `Passed` |

#### TC-37 — Điều hướng thông báo lời mời nhóm và khoản chuyển mở đúng màn đích sau kiểm quyền

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-37` — Điều hướng thông báo `INVITATION` và `TRANSFER` mở đúng màn đích sau kiểm quyền, không bị chặn nhầm `403` |
| Related Use case | `UC-09`, `UC-16`, `UC-19`; `FR-040`–`042`, `UI-40` |
| Context | Tài khoản `Mai` nhận thông báo lời mời nhóm (`INVITATION`, `resource_id: inv_1`); tài khoản `Bình`/`An` nhận thông báo đợt tất toán (`SETTLEMENT_BATCH`, `sb_1`) hoặc khoản chuyển (`TRANSFER`, `tr_1`) còn quyền (`200`) hoặc bị thu hồi quyền/không tồn tại (`403`/`404`). |
| Input Data | Ba thông báo DTO: `{resource_type: 'INVITATION', resource_id: 'inv_1'}` (chưa đọc), `{resource_type: 'SETTLEMENT_BATCH', resource_id: 'sb_1'}` / `'sb_denied'`, và `{resource_type: 'TRANSFER', resource_id: 'tr_1'}` / `'tr_missing'`. |
| Expected Output | `resolveNotificationTargetRoute()` ánh xạ chính xác: `INVITATION` → `/groups`; `SETTLEMENT_BATCH` → `/settlements/sb_1` (kèm `verificationEndpoint: '/settlements/sb_1'`); `TRANSFER` → `/transfers/tr_1` (kèm `verificationEndpoint: '/transfers/tr_1'`). Khi gọi `resolveAndOpen()`: `INVITATION` đánh dấu đọc và mở `/groups` (không gọi endpoint chấp nhận lời mời); `SETTLEMENT_BATCH`/`TRANSFER` trả đúng path khi `GET` trả `200`, và bị chặn (`null` + `"Bạn không còn quyền..."`) khi `403`/`404`. |
| Test steps | 1. Kiểm thử hàm thuần `resolveNotificationTargetRoute` cho `INVITATION`, `SETTLEMENT_BATCH` và `TRANSFER`.<br>2. Gọi `resolveAndOpen()` trên thông báo `INVITATION` chưa đọc và kiểm tra `client.calls` chỉ gồm đúng `POST /notifications/n_inv/read`.<br>3. Gọi `resolveAndOpen()` trên `SETTLEMENT_BATCH` và `TRANSFER` với handler trả `200` (xác nhận trả về đúng đường dẫn đích) và với handler trả `403`/`404` (xác nhận bị chặn đúng quy tắc). |
| Actual Output | `test/features/notifications/notifications_test.dart` (`resolveNotificationTargetRoute and resolveAndOpen verify SETTLEMENT_BATCH and TRANSFER permissions`, `TC-36/TC-37: NoopPushMessagingGateway fallback is safe, markRead has no business side-effect, and INVITATION opens /groups`), `src/backend/tests/test_notifications_qr_idempotency.py` (`59/59` CI), và diễn tập E2E Docker Cảnh 4–5 trên `e2e_demo_verification.md` (`Mai` chấp nhận `INV_MAI_ID`, `Bình`/`An` đối soát `TRANSFER`) đều pass `100%` và không gây side-effect nghiệp vụ ngoài dự kiến. |
| Result | `Passed` |

### 3.2.8. Cụm bổ sung — Tính năng theo góp ý Template 1 & Hậu kiểm luồng Demo (`TC-38`–`TC-40`, `PR #33`–`#35`)

#### TC-38 — Chia tiền theo phần trăm (`%`) và tỷ lệ (`RATIO`), bảo toàn tổng và tự thích ứng khi duyệt phần / đổi phạm vi

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-38` — Chia tiền theo phần trăm (`PERCENT`), tỷ lệ (`RATIO`) với Largest Remainder Method và an toàn khi đổi nhóm/duyệt phần |
| Related Use case | `UC-04`, `UC-10`, `UC-11`, `BR-02`, `FR-044` / góp ý Template 1 (`PR #35`) |
| Context | Người dùng tạo hóa đơn `DIRECT` hoặc `GROUP` trên Mobile/Backend; chọn chia `Phòng VIP` `2.500.000đ` theo phần trăm `Chi 70% - An 30%`, `Bữa sáng` `300.000đ` theo tỷ lệ `1 : 2`, và kiểm tra trường hợp `101đ` chia `70% / 30%` cũng như duyệt claim nhóm trên món đang chia `%` hoặc đổi nhóm khiến thành viên bị loại. |
| Input Data | Payload `CreateBillRequest` / `BillItemInput` có `split_mode = "PERCENT" | "RATIO"` và `beneficiary_weights`; thao tác bấm nút `"Chọn tất cả"` trong `BillItemDialog` khi ở chế độ `Theo %`; thao tác `approve_submission` trên nháp `PERCENT` và đổi `groupId` trong `BillEditorController`. |
| Expected Output | `split_amount_vnd` chia đúng `1.750.000đ`/`750.000đ`, `100.000đ`/`200.000đ`, và `101đ` (`70/30`) thành `71đ`/`30đ` (hòa dư lấy ASCII ID nhỏ hơn); tổng `%` khác `100` hoặc trọng số `<= 0` bị từ chối ở cả Backend & Frontend; bấm `"Chọn tất cả"` tự khởi tạo trọng số đều tổng `100%`; `approve_submission` đặt lại `split_mode = "EQUAL"` tránh làm hỏng lần mở/chốt tiếp theo; đổi phạm vi/nhóm làm rớt người hưởng tự hạ về `EQUAL` không gây crash `ArgumentError`. |
| Test steps | 1. Kiểm thử unit Python `tests/test_ratio_currency_units.py` (`PERCENT`, `RATIO`, ASCII tie-breaker, invalid weights).<br>2. Kiểm thử tích hợp PostgreSQL `test_ratio_percent_split_and_multi_currency_bill_flow` và `test_claim_approve_resets_percent_split_mode...` trong `tests/test_ratio_currency_groups.py`.<br>3. Kiểm thử Dart & Widget trong `test/features/ratio_currency_group_members_test.dart` (`splitAmountVnd`, `BillItemDialog` `Theo %`, `"Chọn tất cả"`, `BillEditorController.setScope`, `GuestBillRepository` SQLite v2). |
| Actual Output | `TestWeightedBillSplitter` (`unittest`), `test_ratio_currency_groups.py` (CI PostgreSQL 16 run `48921012315`: **`68/68` passed**), và toàn bộ unit/widget test trong `test/features/ratio_currency_group_members_test.dart` (**`341/341` Flutter** pass) đều xanh; tính nhất quán số chia và `content_version`/`split_mode` giữ nguyên giữa Backend PostgreSQL, `GuestBillRepository` và UI. |
| Result | `Passed` |

#### TC-39 — Hóa đơn đa tiền tệ với tỷ giá cố định quy đổi VNĐ tại thời điểm lập

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-39` — Nhập hóa đơn ngoại tệ (`USD`, `JPY`, `EUR`, ...) với tỷ giá snapshot sang VNĐ không làm sai lệch sổ cái |
| Related Use case | `UC-04`, góp ý đa tiền tệ từ Template 1, Migration `0006_ratio_currency_support`, `ExmaLocalDb` v2 (`PR #35`) |
| Context | Người dùng tạo hóa đơn chuyến công tác bằng `USD` (tỷ giá cố định `1 USD = 25.000đ` hoặc `25.500đ`), nhập đơn giá món `10 USD` trong `BillItemDialog`, chỉnh sửa lại đơn giá hoặc chuyển tiền tệ về lại `VND` trước khi xác nhận. |
| Input Data | Chọn `Key('bill-currency') = 'USD'`, nhập `Key('bill-exchange-rate') = '25000'`, nhập `Key('item-foreign-price') = '10'`, sau đó kiểm tra đồng bộ hai chiều khi sửa/xóa ô ngoại tệ ↔ VNĐ, kiểm tra hiển thị badge trên `BillDetailScreen` ở độ rộng `360px`, và xác nhận trên cả SQLite v2 (`GuestBillRepository`) + Backend (`0006`). |
| Expected Output | Ô VNĐ tự quy đổi thành `250.000đ`; xóa trắng ô tỷ giá hoặc sửa có dấu phân cách nghìn (`25.500`) không bị nhảy số lại khi đang focus; chuyển từ `USD` về `VND` xóa sạch snapshot ngoại tệ về `VND`/`1`; `BillDetailScreen` tách 2 badge gọn (`Tiền tệ: USD · 1 USD = ...` và `~10.00 USD`) không bị cắt dấu `...`; sổ cái công nợ, bù trừ, VietQR và thống kê tiếp tục vận hành bằng số nguyên VNĐ. |
| Test steps | 1. Kiểm tra `alembic upgrade head` tới `0006_ratio_currency_support` trên PostgreSQL 16 Docker và gửi `POST /api/v1/bills` với `currency_code = "USD"`, `exchange_rate_to_vnd = 25000`.<br>2. Chạy test SQLite v2 migration/CRUD trong `GuestBillRepository` và `MockBillRepository`.<br>3. Chạy widget test `BillEditorScreen + BillItemDialog supports foreign currency & PERCENT split` trong `ratio_currency_group_members_test.dart`. |
| Actual Output | `0006_ratio_currency_support` áp dụng thành công trên PostgreSQL Docker, `MockBillRepository` + `GuestBillRepository` (SQLite v2) + Widget test trong `341/341` Flutter test pass 100%, hiển thị đầy đủ trên `BillEditorScreen`, `BillItemDialog` và `BillDetailScreen`. |
| Result | `Passed` |

#### TC-40 — Rời nhóm, gỡ thành viên (`MR-07`) kèm khóa an toàn tài chính và điều hướng thông báo hậu gỡ

| Trường | Nội dung |
| --- | --- |
| Test case | `TC-40` — Chủ nhóm gỡ thành viên (`DELETE /groups/{id}/members/{uid}`), thành viên rời nhóm (`POST /groups/{id}/leave`), khóa công nợ mở & bảo vệ hóa đơn nháp |
| Related Use case | `UC-08`, `UC-19`, `MR-07` (`PR #35`) |
| Context | Nhóm `"Nhà chung"` gồm Chủ nhóm `Chi` và thành viên `An` (đang nợ `Chi` `100.000đ` từ hóa đơn đã xác nhận) cùng nhóm sạch `"Nhóm sạch"` có thành viên không nợ; kiểm tra thêm trường hợp thành viên bị gỡ khi tên vẫn nằm trong nháp `DRAFT` hoặc chạm vào thông báo `GROUP_MEMBER_REMOVED`. |
| Input Data | `DELETE /groups/{id}/members/{an}`, `POST /groups/{id}/leave`, chuỗi xác nhận trên `GroupDetailScreen` (`Key('remove-member-...')`, `Key('leave-group-button')`), và `resolveNotificationTargetRoute('GROUP', groupId, eventType: 'GROUP_MEMBER_REMOVED')`. |
| Expected Output | Khi còn công nợ `OPEN`/`RESERVED` hoặc chuyển khoản chưa xong trong đợt `ISSUED`: trả `409 MEMBER_HAS_OPEN_DEBT` / `409 MEMBER_IN_ACTIVE_SETTLEMENT` và hiển thị thông báo tiếng Việt rõ ràng; chủ nhóm khi còn thành viên khác bị chặn tự rời (`409 OWNER_CANNOT_LEAVE`). Khi sạch nợ: rời/gỡ thành công, tự động thu hồi claim `PENDING`, **tự dọn phân bổ của thành viên rời khỏi các hóa đơn `DRAFT` của nhóm** (chuyển item liên quan về `EQUAL` và cập nhật `version`) và chặn `confirm_bill` nếu còn cựu thành viên (`409 INVALID_BENEFICIARY_SCOPE`); thông báo `GROUP_MEMBER_REMOVED` dùng icon phù hợp và điều hướng thẳng về `/groups` thay vì chạm đích bị `403`. |
| Test steps | 1. Kiểm thử tích hợp Backend `test_group_leave_and_remove_blocked_by_open_debt_then_succeeds` và `test_claim_approve_resets_percent_split_mode_and_removed_member_cleaned_from_draft`.<br>2. Kiểm thử Widget `GroupDetailScreen MR-07: Owner removes member (blocked when open debt), Member leaves cleanly` và kiểm thử `resolveNotificationTargetRoute` + `formatGroupApiError` trong `ratio_currency_group_members_test.dart`. |
| Actual Output | Hai ca kiểm thử Backend `test_group_leave_and_remove_blocked_by_open_debt_then_succeeds` và `test_claim_approve_resets_percent_split_mode_and_removed_member_cleaned_from_draft` cùng đạt **`68/68` passed** trên CI PostgreSQL 16 (`48921012315`); toàn bộ widget/unit tests trong `ratio_currency_group_members_test.dart` (**`341/341` Flutter**) pass 100%. |
| Result | `Passed` |

#### Tổng hợp các bản vá thực tế & mở rộng phục vụ chạy thật và quay Demo (`PR #33`, `PR #34`, `PR #35`, `PR #37`)

| Đợt vá | Phạm vi / PR | Các lỗi thực tế đã phát hiện và khắc phục | Minh chứng kiểm chứng |
| --- | --- | --- | --- |
| **Đợt 1 — UX người dùng cuối (FE)** | `PR #33` (`a35a172`, đã merge `main`) | 1. Nút quét hóa đơn tự điền ở Bước 1, giữ gợi ý AI opt-in không đè tay và giữ đúng danh mục khi sửa tên.<br>2. Bố cục `HomeScreen`, `NotificationsScreen`, thẻ trạng thái `ProfileScreen`, `OcrReviewScreen` và lọc `billFilterProvider` trên `/profile` không làm sai số liệu tổng quan.<br>3. Sửa nút copy STK/số tiền/nội dung trên `TransferDetailScreen`, giữ dirty form khi upload/xóa QR, quay lại 1 chạm `PAIR`/`GROUP` khi phát hành tất toán.<br>4. Không overflow ở màn hình `360×800` (`TextScaler 1.2x`), nút đăng xuất nằm gọn trên màn hình đầu `ProfileScreen`. | CI `PR #33`: Flutter `331/331` pass, `flutter analyze` `0` lỗi; kiểm tra trực tiếp trên emulator Pixel 7 + Backend Docker |
| **Đợt 2 — Sửa 5 lỗi tích hợp (BE)** | `PR #34` (`5966cdf`, đã merge `main`) | 1. Cho phép thành viên xem nháp `DRAFT` nhóm cả khi `claim_status == 'CLOSED'` để mở được thông báo duyệt/từ chối (`permissions.py`).<br>2. Không cộng nợ giữa 2 thành viên khác trong nhóm vào `member_balances` ở chế độ `PERSONAL` (`calculator.py`, `settlements/service.py`).<br>3. Bỏ tiền tố `body.` trong `field_errors` của lỗi `422` và trả thông báo tiếng Việt (`main.py`).<br>4. Lọc `GET /bills?participant_id=...` theo người hưởng thực tế (`allocations`) thay vì `owner_id`/`payer_id` (`bills/service.py`).<br>5. Đồng bộ tên phân loại `GROCERIES`/`UTILITIES`/`TRAVEL` khớp Mobile và query toàn dấu câu trả `0` kết quả (`search_stats/service.py`). | CI `PR #34`: `ruff check .` (`All checks passed!`), `pytest -q` (`61 passed` trên PostgreSQL 16) |
| **Đợt 3 — Tính năng Template 1 & Hậu kiểm luồng Demo** | `PR #35` (`65e9f53`, đã merge `main`) | 1. Sửa `TransferItem.payer_id`/`payee_id` trong kiểm tra chặn rời/gỡ nhóm (`groups/service.py`).<br>2. `approve_submission` (BE & Mock) tự đặt lại `split_mode = "EQUAL"` khi duyệt phần nhóm; `BillEditorController` tự fallback `EQUAL` khi đổi phạm vi/nhóm rớt thành viên.<br>3. Rời/gỡ thành viên tự dọn phân bổ khỏi hóa đơn `DRAFT` của nhóm và `confirm_bill` chặn cựu thành viên (`409 INVALID_BENEFICIARY_SCOPE`).<br>4. Sửa lọc `payment_status=PAID` (BE & Mock) bao gồm hóa đơn cá nhân `CONFIRMED` (`NOT_APPLICABLE`) để khớp thẻ `"Đã thanh toán"` trên `ProfileScreen`.<br>5. Sửa bộ chọn tháng `MonthlyStatsScreen` không bị kẹt ở `2026-11`; thêm VietQR fallback trên `TransferQrScreen`; hiển thị `fieldErrors` trên `RegisterScreen`; định tuyến `GROUP_MEMBER_REMOVED` về `/groups`; đồng bộ ô ngoại tệ/tỷ giá & nút `"Chọn tất cả"` trong `BillItemDialog`; sửa `sys.path` cho `scripts/reset_demo_seed.py`. | CI `PR #35` (run `48921012315`): Flutter **`341/341` pass** (`flutter analyze` `0` lỗi); Backend **`68/68` passed** trên PostgreSQL 16 (`ruff check .`: `All checks passed!`, migration `0006`) |
| **Đợt 4 — Chống đơ/đứng UI & Deadlock Backend** | `PR #35` (`097b124`, đã merge `main`) | 1. **Backend:** Bỏ `.with_for_update()` khỏi `GET /groups/{id}`; thêm `.order_by(Bill.id.asc())` khi dọn nháp; đổi `upload_my_qr` sang sync `def` + giới hạn đọc `MAX_QR_BYTES + 1`; thêm `db.rollback()` trước `dispatch_fcm_post_commit` & `_FCM_INIT_LOCK`; cấu hình PG `lock_timeout=10s`, `statement_timeout=30s`, `idle_in_transaction_session_timeout=60s` & pool (`10/20`); sửa `_reset_lock_timeout` về `DEFAULT` và `rollback` trong `IntegrityError` (`idempotency.py`); lọc `visible_bills_clause` ở `list_bills`.<br>2. **Flutter & Android:** Thêm timeout `25s` cho `Tasks.await(...)` + trả lỗi nếu `session == null` trong `ReceiptMlKitPlugin.kt`; `.timeout(30s/15s)` cho kênh OCR; `try/finally` cho `retake()`/`AuthController.logout/restoreSession`; khóa `_busy = true` ngay trước `ImagePicker` QR + giới hạn `1600px`; `cacheWidth` + `loadingBuilder` ảnh biên lai/VietQR; chống đúp dialog thoát nháp + không `.trim()` vào controller trong `build()` + thoát an toàn `/bills`; hủy `Timer` OTP khi đếm xong; giới hạn fan-out `memberClaimRequestContextProvider` (20 nháp) và lịch sử gợi ý (tối đa 500 bills / 30 detail fallback). | CI `PR #35` (run `48921012315`): Flutter **`341/341` pass** (`flutter analyze` `0` lỗi); Backend **`68/68` passed** trên PostgreSQL 16 (`ruff check .`: `All checks passed!`) |
| **Đợt 5 — Mở rộng AI on-device & Gia cố tiền tệ/tràn số VND** | `PR #37` (`af912c4`, nhánh `feature/24120189-ai-extension`) | 1. **Correction Memory (`ExmaLocalDb` v3):** Lưu bảng `ai_corrections` theo từng `namespace`/`context` (`scope`) để gợi ý tên món & phân loại chỉ từ hóa đơn `CONFIRMED` và chặn vượt biên index khi lưu.<br>2. **Batch OCR trên Android:** Xếp hàng tối đa 10 ảnh (`OcrBatchController`/`OcrBatchScreen`), giữ bản sao riêng từng ảnh khi timeout/cancel, chỉ cho mở từ nháp `PERSONAL` mới trống (`/bills/new`) và điều hướng về `/bills` khi bấm **Xong** sau khi lưu.<br>3. **Tiền tệ & biên số nguyên VND:** Phân loại tiền tệ 3 mức `unmarked` / `ambiguous` / `foreign` (`receipt_currency.dart`) tránh chặn oan hóa đơn VND dính nhiễu `$0.000` hoặc footer; thêm `isPendingForeignFraction` khi nhập dở `"10."`/`"10,"`; dùng `BigInt` ở `bill_splitter.dart` & khóa biên `maxExactVnd` (`2^53 - 1` Web / `int64` native); bảo toàn trọng số khi đổi scope và giữ bản nhập tay khi refresh history. | CI `PR #37` (run `48941481070`): Flutter **`409/409` pass** (`flutter analyze` `0` lỗi); `Frozen30` trùng byte baseline (`F1 63,93%`); build Android debug & Web release thành công |

[BB]: ../../../git_history/template3/ai_benchmark_verification.md
