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

Bản **RP1 của Nguyễn Quốc Huy (`24120063`), vai trò DP (Điều phối và nền tảng Flutter)**, cập nhật ngày `11/12/2026` trên nền nhánh `main` (`e0cd279` — đã hợp nhất đầy đủ `PR #21` `DP9`, `PR #22` `DP10`, `PR #23` `BE11`–`BE12`, `PR #24` & `#28` `AI8`–`AI10`, `PR #25`–`#27` & `#29` `FE9`–`FE12`, `PR #30` `DP11` và `PR #31` `BE` SMTP/RP1 từ baseline `refactor/24120219-pre-template3-cleanup` `475f7df`), tuân thủ khung chuẩn `FE0-T3`, bộ hợp đồng kỹ thuật `docs/tasks/HD01.md`–`HD07.md` và kế hoạch `docs/tasks/template3-work-packages.md`.

Phạm vi đóng góp của vai trò DP trong đợt Template 3 bao gồm: (1) khởi tạo hoàn chỉnh nền tảng chạy Android (`com.exma.exma_mobile`) & Web (`DP9`, `PR #21`), cấu hình quyền thiết bị, tối ưu RAM Gradle (`-Xmx2G`) và xác nhận build thành công `app-debug.apk` & `build/web`; (2) xây dựng khung điều hướng nổi 4 tab `MainShell` chuẩn Figma (`node-id=102-5942`), màn hình đầu vào `HomeScreen` (`UI-04`) và `GuestHomeScreen` (`UI-57`), hoàn thiện `LoginScreen` & `NotificationsScreen`, tích hợp nạp sẵn thông báo nền cùng fallback FCM `NoopPushMessagingGateway`, bổ sung kiểm quyền `SETTLEMENT_BATCH`/`TRANSFER` và nâng cấp `.github/workflows/ci.yml` chạy `postgres:16` + `alembic upgrade head` (`DP10`, `PR #22`); (3) bổ sung `network_security_config.xml` chỉ cho phép HTTP nội bộ cho `app-release.apk` (`193.2 MB`), mở rộng bộ kiểm thử tự động của DP (nâng tổng suite Flutter lên **`325/325` tests passed**, `flutter analyze` không có lỗi) và chủ trì diễn tập E2E trên Docker PostgreSQL 16 kết hợp smoke test thủ công trên emulator GUI `Medium_Phone` (`DP11`, `PR #30`, biên bản `docs/git_history/template3/e2e_demo_verification.md`). Các mục và Test Case thuộc trách nhiệm chính của `BE`, `FE` và `AI` được giữ nguyên khung chuẩn `FE0-T3` để `DP12` hợp nhất ở bước `RP2`/`RP3`.

# 1. Bảng đánh giá thành viên {#chuong-1}

Cột mức đóng góp và chữ ký được giữ trống ở bản nháp cá nhân `RP1` theo quy ước `FE0-T3`, chỉ điền khi cả 4 thành viên thống nhất ký xác nhận tại bản hợp nhất `RP2`/`RP3`.

**Bảng 1.1 — Bảng đánh giá thành viên**

| MSSV | Họ tên | Vai trò | % đóng góp (tối đa 100%) | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối và nền tảng Flutter | | |
| 24120189 | Nguyễn Phước Khang | AI trên thiết bị | | |
| 24120219 | Nguyễn Lê Minh Quân | Giao diện Flutter | | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu | | |

**Bảng 1.2 — Tổng hợp hạng mục triển khai và kiểm chứng của DP (`DP9`–`DP12`)**

| Gói | Hạng mục đã hoàn thiện & kiểm chứng | Tệp nguồn & Minh chứng |
| --- | --- | --- |
| **DP9** (`PR #21`) | Khởi tạo thư mục nền tảng `android/` (`com.exma.exma_mobile`) & `web/`; cấu hình `minSdk >= 23`, quyền `INTERNET`/`CAMERA`/`READ_MEDIA_IMAGES`/`READ_EXTERNAL_STORAGE (maxSdkVersion=32)`, `allowBackup="false"`, `ACTION_VIEW https`, `usesCleartextTraffic="true"` cô lập ở `debug`/`profile`, tối ưu `-Xmx2G` trong `gradle.properties`, dọn `TODO` Gradle & cập nhật `web/index.html`; kiểm chứng `flutter analyze` không có lỗi, `213/213` test đạt, build `build/web` & `app-debug.apk`. | `src/mobile_app/android/`, `src/mobile_app/web/` (`41fbdcb`, `11342e8`, `bdd7377`) |
| **DP10** (`PR #22`) | Dựng `ShellRoute` `MainShell` 4 tab viên thuốc (`nav-home`, `nav-bills`, `nav-notifications`, `nav-profile`) + FAB `nav-add-bill` (cộng padding đáy `MediaQuery.paddingOf`, bọc `Material`), ẩn thanh tab ở `guestOffline`, đặt `/home` làm màn hình mặc định khi cold-start đã có phiên và sau khi xác minh OTP, ẩn nút Tạo hóa đơn bị trùng ở đáy màn hình `BillVaultScreen`; cài đặt `HomeScreen` (`UI-04`) & `GuestHomeScreen` (`UI-57`); tinh chỉnh phần đầu `LoginScreen` & phân nhóm `CẦN XỬ LÝ`/`CẬP NHẬT` + `notif-search` trên `NotificationsScreen`; tích hợp `bootstrapAuthenticatedSession()` + `verificationEndpoint` cho `SETTLEMENT_BATCH`/`TRANSFER`; nâng cấp CI `postgres:16` + `postgresql+psycopg2` + `alembic upgrade head`. | `lib/app/{main_shell,router}.dart`, `lib/features/home/`, `lib/features/notifications/`, `.github/workflows/ci.yml`, `test/features/home/home_and_shell_test.dart` (`222/222` pass, `app-release.apk` `54.6 MB`) |
| **DP11** (`PR #30`) | Bổ sung `network_security_config.xml` chỉ cho phép HTTP nội bộ (`127.0.0.1`, `localhost`, `10.0.2.2`) cho `app-release.apk`; hoàn thiện kiểm thử tự động DP cho `TC-03` (`429`, `OTP_EXPIRED`), `TC-04` (`7` vs `8` ký tự, `409`), `TC-05` (xóa `account_read_cache` giữ nguyên kho Khách), `TC-36`/`TC-37` (`NoopPushMessagingGateway`, `INVITATION`); chạy **`325/325` Flutter tests passed**, build `app-release.apk` (`193.2 MB`), chạy E2E trên Docker PostgreSQL 16 (`reset_demo_seed.py --reset`) kết hợp smoke test thủ công trên emulator GUI `Medium_Phone`. | `res/xml/network_security_config.xml`, `test/features/{auth,guest,notifications}/`, `docs/git_history/template3/e2e_demo_verification.md` (`378669b`..`d862175`) |
| **DP12** | Phụ trách biên soạn đặc tả 7 TC (`TC-01`–`TC-05`, `TC-36`–`TC-37`), nhật ký sử dụng AI `DP9`–`DP12` và cập nhật `README.md` gốc. | `NguyenQuocHuy_report.md`, `NguyenQuocHuy_ai.md`, `README.md` |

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
   - Backend (`BE12`): bộ kiểm thử tự động `pytest` trên FastAPI + PostgreSQL 16 (**`59/59` tests passed** trên GitHub Actions CI, gồm `33` ca tích hợp/đồng thời PostgreSQL 16 + `26` unit tests) kết hợp diễn tập sao lưu/phục hồi `restore_drill.py` (`RESTORE_DRILL_PASSED`, `NFR-12`).
   - Mobile Flutter (`DP11` & `FE12`): bộ kiểm thử `flutter test` đạt **`325/325` tests passed** (`flutter analyze` `0` lỗi), phủ unit logic miền, repository adapter (`FakeApiClient`), SQLite FFI in-memory (`ExmaLocalDb`, `AccountReadCacheStore`) và widget flow trên màn hình nhỏ `360×800` (`TextScaler 1.2x`).
   - AI On-Device & Tra cứu (`AI9`): kiểm chuẩn thực nghiệm trên tập 30 hóa đơn và 50 truy vấn chuẩn tiếng Việt có/không dấu (`HD05`, `HD07`, `NFR-08`, `NFR-10`), tách bạch dữ liệu đánh giá phát triển và kiểm thử hồi quy tại `docs/git_history/template3/ai_benchmark_verification.md`.
   - Diễn tập End-to-End 7 phân cảnh (`DP11`): thực thi qua HTTP API trên Docker PostgreSQL 16 (`reset_demo_seed.py --reset`) kết hợp cài đặt và smoke test thủ công `app-release.apk` trên emulator GUI `Medium_Phone` (`docs/git_history/template3/e2e_demo_verification.md`).
4. **Kiểm thử tĩnh tài liệu và ranh giới MVP (*Static Document & Scope Review* — DP chủ trì, BE/FE/AI rà chéo):**
   - Đối chiếu truy vết phạm vi MVP từ tài liệu đặc tả gốc (Template 0–2 và `HD01`–`HD07`) sang mã nguồn hiện tại, đảm bảo 0% tính năng mở rộng (`MR-01`–`MR-07`, `FR-044`) lọt vào nghiệm thu MVP; rà soát và cập nhật các tài liệu vận hành xuyên suốt quá trình phát triển (`README.md`, `screen-map.md`, biên bản kiểm chứng Template 3).

**Bảng 2.1 — Ánh xạ kỹ thuật kiểm thử áp dụng cho các mô-đun DP (`DP9`–`DP11`)**

| Kỹ thuật | Mô-đun áp dụng & Điều kiện kiểm chứng | File kiểm thử đối ứng |
| --- | --- | --- |
| Phân vùng tương đương & Biên (EP/BVA) | Định dạng email, mật khẩu `7` vs `8` ký tự, xác nhận mật khẩu khớp/lệch, OTP sai lần 5, cooldown `60s` (`429`), hết hạn `300s` (`OTP_EXPIRED`). | `test/features/auth/auth_flow_test.dart`, `src/backend/tests/test_auth.py` |
| Bảng quyết định (Decision Table) | Hàm thuần `guardRoute(session, location)` theo 3 chế độ phiên (`unauthenticated`, `guestOffline`, `authenticated`) và điều hướng kiểm quyền thông báo `200` vs `403`/`404`. | `test/app/router_guard_test.dart`, `test/features/notifications/notifications_test.dart` |
| Chuyển trạng thái & Cách ly Namespace | Vòng đời `Login -> VerifyOtp -> /home`, `restoreSession()` khi `401` vs mất mạng `HT-02`, đăng xuất xóa `TokenStore`/`AccountReadCacheStore` giữ nguyên `guest:local`. | `test/features/guest/guest_sqlite_test.dart`, `test/features/home/home_and_shell_test.dart` |
| Tích hợp Docker & Smoke Test Release | Build `app-release.apk` (`network_security_config.xml`), CI `postgres:16` + `alembic upgrade head`, diễn tập 7 phân cảnh với `reset_demo_seed.py --reset`. | `.github/workflows/ci.yml`, `docs/git_history/template3/e2e_demo_verification.md` |

## 2.2. Các đối tượng được kiểm thử

### 2.2.1. Tài liệu được kiểm thử

| Tài liệu đối chiếu | Nội dung & Kết quả rà soát tĩnh | Vai trò rà soát |
| --- | --- | --- |
| Template 0 (`project_proposal_report.md`) & Template 1 (`report.md`) | Kiểm tra truy vết đủ `8` BR, `10` GT, `47` FR (`FR-044` giữ `Defer`), `14` NFR, `21` UC, `2` HT và `80` UI MVP (tách biệt `UI-81`–`UI-82` `MR-01`); xác nhận không phát sinh code `MR-01`–`MR-07`. | DP chủ trì; FE, BE, AI đối chiếu |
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

### 2.2.3. Môi trường kiểm thử và bộ dữ liệu chuẩn

- **Dữ liệu định danh chuẩn (`HD01 §7`):** `An` (`01930000-0000-7000-8000-000000000001`), `Bình` (`...0002`), `Chi` (`...0003`, `OWNER` nhóm *Nhà chung* `01930000-0000-7000-8100-000000000001`), `Mai` (`...0004`), hóa đơn `H01` (`360.000đ`), `H02` (nháp nhóm thu thập phần dùng), `H05` (nháp cá nhân `500.000đ`), cùng bộ hóa đơn lịch sử cà phê (`ly` `20.000đ`/`30.000đ` vs `túi` `120.000đ`).

**Bảng 2.2 — Tổng hợp môi trường kiểm thử thực tế của bốn vai trò**

| Vai trò | Môi trường thực thi & Công cụ | Kết quả ghi nhận | Biên bản đối chứng |
| --- | --- | --- | --- |
| **DP** (Huy) | Fedora Linux 44 (`x64`), `Flutter 3.50.1`, `Dart 3.14.0`, `Temurin JDK 21.0.13.1`, Android SDK `36.0.0`, `sqflite_common_ffi`, Docker Compose (`postgres:16` + `python:3.12-slim`), AVD `Medium_Phone` (`app-release.apk` `193.2 MB`). | `flutter analyze` `0` lỗi; **`325/325`** Flutter tests pass; E2E Docker & GUI `Medium_Phone` thông suốt. | `e2e_demo_verification.md` |
| **FE** (Quân) | Windows (`x64`), `Flutter 3.50.1`, `Dart 3.14.0`, `sqflite_common_ffi` in-memory. | `flutter analyze` `0` lỗi; **`321/321`** tests pass trên `38` file (trước `DP11`) & `flutter build web` exit `0`. | `fe_widget_verification.md` |
| **BE** (Trường) | Docker Compose (`postgres:16` + `python:3.12-slim` + Alembic `0005`) & GitHub Actions Ubuntu (`Python 3.12.16`, `pytest 8.4.2`). | `ruff check .` `0` lỗi; **`59/59` passed** (`33` ca tích hợp PostgreSQL 16 + `26` unit tests); `RESTORE_DRILL_PASSED`. | `be_pytest_verification.md` |
| **AI** (Khang) | Windows 11 Pro (`Core i5-10300H`, ~8 GB RAM), AVD `Pixel_6` (`Android 17`, `SDK 37`, ABI `x86_64`, ~4 GB RAM). | Đo thực nghiệm 30 hóa đơn & 50 truy vấn tiếng Việt; ghi nhận trung thực giới hạn tập phát triển và từng loại chứng cứ. | `ai_benchmark_verification.md` |

- **Ranh giới minh chứng trung thực:** Tính năng thông báo đẩy sử dụng fallback `NoopPushMessagingGateway` an toàn kết hợp làm mới ngầm badge thông báo trên `MainShell` (không phụ thuộc `google-services.json` khi build/CI/demo). Khi khởi chạy `Medium_Phone` ở chế độ headless (`-gpu swiftshader_indirect`), emulator gặp `SIGSEGV (exit code 139)` nên phần kiểm tra trực quan đã được thực hiện thủ công trên emulator GUI `Medium_Phone`; hai bước cần thao tác trực tiếp camera vật lý và luồng đa tài khoản thực tế là **Cảnh 3 (OCR camera)** và **duyệt nháp `H02` nhiều vai trò ở Cảnh 4** được sắp xếp kiểm tra trên điện thoại Android thật qua `adb reverse tcp:8000 tcp:8000` trước giờ Live Demo.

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
| TC-37 | Điều hướng sâu từ thông báo lời mời nhóm và khoản chuyển mở đúng màn đích | Deep-link Thông báo `DP10`/`BE7`/`FE9`–`FE10` (`UC-19`) | Mở đúng màn phản hồi `INVITATION` và đối soát `TRANSFER` sau kiểm quyền, không báo `403` nhầm |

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
