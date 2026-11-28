---
title: SOFTWARE DESIGN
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
</style>

# ExMa – Expense Management

Bản **RP1 của Nguyễn Quốc Huy (24120063), vai DP (Điều phối & Flutter hỗ trợ)**, lập ngày 28/11/2026. Phần DP mô tả sâu kiến trúc tổng thể (Cây phân rã dọc, C4 Level 1–2, Design Patterns, Triển khai & CI), tầng nền tảng Flutter (`DP1`–`DP5`: cấu hình môi trường, quản lý phiên/namespace, `GoRouter` guards, `DioApiClient`, Auth/OTP 6 số, SQLite `exma_local.db` & kho Khách offline, Thông báo & FCM), và tổng hợp kiểm chứng; phần chuyên sâu của BE, FE và AI giữ khung chung để ghép RP2. Nguồn chuẩn là `docs/tasks/HD01.md`–`HD07.md` và `docs/tasks/template2-work-packages.md`; mã ứng dụng nằm tại `src/mobile_app/` và CI tại `.github/workflows/ci.yml`.

**Mốc đối chiếu:** Nhánh `feature/24120063-dp5-notifications` (kế thừa `origin/main` `237e7be`, đã tích hợp đầy đủ `DP1`, `DP2`, `DP3`, `DP4`, `DP5` và `DP7` CI), ngày 28/11/2026. Kết quả 174/174 unit/widget/SQLite tests được tổng hợp tại Phụ lục B.

# 1. Bảng đánh giá thành viên {#chuong-1}

Vai trò thành viên theo kế hoạch phân công Template 2 (`docs/tasks/template2-work-packages.md`); tỷ lệ đóng góp và chữ ký chờ từng thành viên xác nhận khi ghép RP2.

| MSSV | Họ tên | Vai trò | % đóng góp | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối & Flutter hỗ trợ (DP) | | |
| 24120189 | Nguyễn Phước Khang | AI on-device, OCR và gợi ý (AI) | | |
| 24120219 | Nguyễn Lê Minh Quân | Lập trình Flutter chính (FE) | | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu (BE) | | |

# 2. Mô hình quan niệm {#chuong-2}

**TODO [BE]:** Chủ trì bổ sung sơ đồ EER đầy đủ và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — DP]:** Rà soát ranh giới thực thể trên thiết bị (`guest_*`, `local_bill_images`, `account_read_cache`) và luồng xác thực (`OTP challenge`, `JWT`, `User`) để bảo đảm không trộn dữ liệu Khách (`guest:local`) với Tài khoản (`user:<id>`).

## 2.1. Sơ đồ EER ngữ nghĩa (BE)

**Chờ sơ đồ nguồn chính BE:** `../images/VoDinhTruong/be_eer_conceptual.png`.

| Nhóm thực thể | Bất biến rà soát từ góc độ DP | Nguồn |
| --- | --- | --- |
| Tài khoản, challenge OTP 6 số | OTP hết hạn 300s, tối đa 5 lần sai, cooldown gửi lại 60s; chỉ cấp JWT sau khi xác minh thành công | HD04 |
| Kho Khách (`guest_*`) & Ảnh cục bộ | Tồn tại hoàn toàn ngoại tuyến trên thiết bị; không tự đồng bộ lên server khi đăng nhập | HD02 |
| Cache đọc tài khoản (`account_read_cache`) | Chỉ phục vụ đọc khi mất mạng (`HT-02`); cô lập theo `user_id` và xóa sạch khi đăng xuất hoặc `403`/`404` | HD02 |

# 3. Thiết kế kiến trúc {#chuong-3}

**C4 Model là chuẩn tham khảo theo mẫu Template 2.** Nhóm chọn Cây phân rã dọc + C4 Level 1–3 và bảng Design Patterns để trình bày. Bốn service trong Proposal được ánh xạ thành bốn module logic trong **một Modular Monolith FastAPI** (`expense`, `group`, `settlement`, `notification`), dùng chung PostgreSQL.

## 3.1. Cây phân rã dọc (DP)

![Cây phân rã dọc hệ thống ExMa](../images/NguyenQuocHuy/dp_vertical_decomposition.png)

Sơ đồ nguồn: [dp_vertical_decomposition.mmd](../images/NguyenQuocHuy/dp_vertical_decomposition.mmd).

Hệ thống ExMa phân rã theo 3 tầng dọc chính:

1. **Ứng dụng Di động Flutter (`src/mobile_app/` — Android 8.0+):**
   - **Tầng Core (`DP1`–`DP4`):** Cấu hình môi trường (`core/config/env.dart`), quản lý phiên & namespace (`core/session/session_state.dart`), điều hướng & route guard (`app/router.dart`), lớp mạng REST (`core/network/dio_api_client.dart`), kho SQLite cục bộ & cache (`core/storage/exma_local_db.dart`), chuẩn hóa tiếng Việt (`core/domain/vi_text_normalizer.dart`), chia đồng dư VND (`core/domain/bill_splitter.dart`).
   - **Tầng Nghiệp vụ:** `auth` (`DP3`), `guest` (`DP4`), `bills` (`FE2`/`FE6`/`FE8`), `groups` (`FE3`), `settlement` (`FE4`/`FE5`), `search_stats` (`FE7`/`DP4`), `notifications` (`DP5`), `smart_ai` (`AI2`–`AI5`).
2. **Backend Modular Monolith FastAPI (`src/backend/` — `BE1`–`BE8`):**
   - 4 module logic (`expense`, `group`, `settlement`, `notification`) + năng lực Auth/OTP & phân quyền dùng chung (`can_view_bill`, `FR-042`).
3. **Hạ tầng Lưu trữ & Dịch vụ ngoài:**
   - PostgreSQL 16 (dữ liệu chuẩn), SQLite `exma_local.db` (kho Khách & cache đọc), lưu trữ ảnh QR private trên server, SMTP/MockEmailSender và FCM.

## 3.2. C4 Model

### 3.2.1. C4 L1 Context (DP)

![C4 Level 1 — Ngữ cảnh hệ thống ExMa](../images/NguyenQuocHuy/dp_c4_l1_context.png)

Sơ đồ nguồn: [dp_c4_l1_context.mmd](../images/NguyenQuocHuy/dp_c4_l1_context.mmd).

- **Tác nhân (Actors):**
  - *Khách ngoại tuyến (Guest):* Sử dụng ExMa hoàn toàn trên thiết bị (lập hóa đơn, chia VND, thùng rác, tra cứu, thống kê cá nhân) qua SQLite cục bộ, không cần mạng hay tài khoản.
  - *Người dùng đã xác thực (Chủ hóa đơn, Thành viên/Chủ nhóm, Bên trả, Bên nhận):* Đăng nhập qua email + OTP 6 số để đồng bộ hóa đơn, khai phần nhóm và tất toán công nợ.
- **Hệ thống ngoài:**
  - *Email Provider (SMTP / Mock):* Gửi mã OTP 6 số khi đăng ký/đăng nhập.
  - *Firebase Cloud Messaging (FCM):* Đẩy thông báo bất đồng bộ sau khi transaction DB đã commit.
  - *Ứng dụng Ngân hàng:* Mở từ ExMa qua `url_launcher` / mã QR; ExMa **không** giữ tiền hay tự xác nhận giao dịch thay người dùng.

### 3.2.2. C4 L2 Container (DP)

![C4 Level 2 — Kiến trúc Container](../images/NguyenQuocHuy/dp_c4_l2_container.png)

Sơ đồ nguồn: [dp_c4_l2_container.mmd](../images/NguyenQuocHuy/dp_c4_l2_container.mmd).

| Container | Công nghệ | Trách nhiệm chính & Giao tiếp |
| --- | --- | --- |
| **Mobile App** | Flutter (Dart, Riverpod, GoRouter, Dio) | Giao diện người dùng, OCR on-device (ML Kit), quản lý phiên/JWT (`flutter_secure_storage`), gọi REST API (`/api/v1`) qua HTTPS. |
| **Local SQLite & File Store** | SQLite (`sqflite` — `exma_local.db`) | Lưu kho Khách (`guest_*`), ánh xạ ảnh hóa đơn cục bộ (`local_bill_images`), và cache đọc tài khoản (`account_read_cache`). |
| **Backend API** | Python FastAPI (Modular Monolith) | Xử lý REST API `/api/v1`, JWT `HS256`, `Idempotency-Key`, khóa cứng 2 phiên bản, bù trừ công nợ và phục vụ ảnh QR private có kiểm quyền. |
| **Primary Database** | PostgreSQL 16 | Lưu trữ bền vững toàn bộ dữ liệu tài khoản, hóa đơn, sổ nguồn, đợt tất toán và bảng `idempotency_records`. |

### 3.2.3. C4 L3 Backend (BE)

**TODO [BE]:** Chủ trì bổ sung sơ đồ `be_c4_l3_backend.png` và mô tả chi tiết các module FastAPI khi ghép RP2.

### 3.2.4. C4 L3 Flutter `src/mobile_app/` (DP + FE)

Phần dưới đây mô tả chi tiết các thành phần nền tảng do **DP** thiết kế và cài đặt trong `src/mobile_app/lib/` (`DP1`–`DP4`):

| Tầng / Thành phần | Đường dẫn thực tế (`src/mobile_app/lib/`) | Trách nhiệm & Cơ chế |
| --- | --- | --- |
| **Cấu hình môi trường (`DP1`)** | `core/config/env.dart` | `AppConfig` cấu hình `baseUrl` qua `--dart-define=EXMA_API_BASE_URL` (mặc định `http://10.0.2.2:8000/api/v1`), timeout (`10s`/`15s`) và `X-Client-Platform: android-flutter`. |
| **Phiên & Cách ly Namespace (`DP1`/`DP3`)** | `core/session/session_state.dart`, `core/storage/secure_token_store.dart` | `SessionNotifier` quản lý `AppMode` (`unauthenticated`, `guestOffline`, `authenticated`), tính `scopeNamespace` (`guest:local` vs `user:<id>`). `SecureTokenStore` lưu JWT bằng `flutter_secure_storage` (`encryptedSharedPreferences: true`). |
| **Điều hướng & Route Guard (`DP1`)** | `app/router.dart` | `guardRoute(SessionState, String)` chặn `guestOffline` vào route tài khoản (chuyển sang `/guest-require-login`), chặn `unauthenticated` vào route bảo vệ (chuyển sang `/login`), và đăng ký đủ bản đồ route `HD02` §6. |
| **Lớp mạng REST (`DP2`)** | `core/network/api_client.dart`, `dio_api_client.dart`, `network_providers.dart` | `DioApiClient` gắn JWT, `Idempotency-Key` (UUIDv4) cho mọi lệnh ghi (`POST`/`PUT`/`PATCH`/`DELETE`/`postMultipart`), tải nhị phân `getBytes`, ném `NetworkUncertainException` khi timeout (cấm auto-retry đổi key), gọi `onUnauthorized` khi `401`, và giải mã chuẩn `data`+`meta` / `error` envelope. |
| **Xác thực & OTP 6 số (`DP3`)** | `features/auth/domain/*`, `data/remote_auth_repository.dart`, `application/auth_controller.dart`, `presentation/*` | `AuthController` điều phối đăng ký, đăng nhập bước 1, xác minh OTP 6 số (bộ đếm ngược theo `DateTime.now()`), gửi lại mã, `restoreSession()` khi khởi động (`401` xóa token), `continueAsGuest()`, và `logout()` (xóa `account_read_cache` theo `userId`, invalidate `billListProvider` + `billTrashListProvider` + `billDetailProvider`, giữ nguyên `guest_*`). |
| **SQLite Cục bộ & Kho Khách (`DP4`)** | `core/storage/exma_local_db.dart`, `storage_providers.dart`, `core/domain/vi_text_normalizer.dart`, `features/guest/data/guest_bill_repository.dart`, `guest_search_stats_repository.dart` | `ExmaLocalDb` quản lý 3 nhóm bảng tách biệt trong `exma_local.db`. `GuestBillRepository` chạy toàn bộ `BillRepository` ngoại tuyến với `splitAmountVnd` (`BR-02`) và `getCancelPreview()` tính `ownerStatsReductionVnd` theo `consumedVnd`. `GuestSearchStatsRepository` chạy tra cứu mờ tiếng Việt (`HD07`), lịch sử giá tách đơn vị và thống kê tháng. |
| **Thông báo & FCM (`DP5`)** | `features/notifications/domain/*`, `data/remote_notification_repository.dart`, `application/notification_controller.dart`, `presentation/notifications_screen.dart` | `RemoteNotificationRepository` gọi `BE7` (`/notifications`, `/devices/fcm-token`). `NotificationController` quản lý lọc chưa đọc, đánh dấu đã đọc, đồng bộ FCM qua `PushMessagingGateway` và `resolveAndOpen()` kiểm tra lại quyền (`403`/`404`) trước khi điều hướng. |

### 3.2.5. C4 L3 AI On-Device (AI)

**TODO [AI]:** Chủ trì bổ sung sơ đồ `ai_c4_l3_pipeline.png` và mô tả chi tiết `OcrEngine`, `ReceiptParser`, `CategoryClassifier`, `BeneficiarySuggester` khi ghép RP2.

## 3.3. Các điểm đặc biệt & Design Patterns

| Pattern / Cơ chế | Vị trí áp dụng | Lý do & Lợi ích kiến trúc |
| --- | --- | --- |
| **Repository Pattern** | `BillRepository` (`RemoteBillRepository` vs `GuestBillRepository` vs `MockBillRepository`) | Tách biệt hoàn toàn UI (`FE2`) khỏi nguồn dữ liệu; `billRepositoryProvider` tự chọn repo theo `AppMode` và `demoModeProvider`. |
| **Dependency Injection (Riverpod)** | `sessionProvider`, `tokenStoreProvider`, `apiClientProvider`, `exmaLocalDbProvider` | Cho phép override sạch bằng `InMemoryTokenStore`, `FakeApiClient`, và `databaseFactoryFfi` (`inMemoryDatabasePath`) khi kiểm thử. |
| **Idempotency & Fail-Safe Timeout** | `DioApiClient` (`Idempotency-Key` + `NetworkUncertainException`) | Ngăn ghi trùng giao dịch tài chính khi mạng chập chờn; giữ nguyên key để màn hình đối chiếu kiểm tra trạng thái. |
| **Namespace Isolation** | `SessionState.scopeNamespace`, `AccountReadCacheStore`, `SqliteLocalBillImageStore` | Bảo đảm đăng xuất không xóa dữ liệu Khách (`guest_*`) và chuyển từ Khách sang Tài khoản không tự đẩy dữ liệu cục bộ lên server. |
| **Gateway / Adapter (`DP5`)** | `PushMessagingGateway` (`NoopPushMessagingGateway`) | Tách lớp FCM khỏi `NotificationController`, giúp kiểm thử và build không cần `google-services.json`. |
| **CI/CD Gatekeeper (`DP7`)** | `.github/workflows/ci.yml` | Dùng `dorny/paths-filter@v3` tối ưu free-tier, pin Flutter `'3.47.x'`, chạy `flutter analyze` + `flutter test` và gộp qua một gate job `CI Success` cho branch protection. |

## 3.4. Ngưỡng NFR nhóm chọn áp dụng

Nhóm thống nhất áp dụng các ngưỡng tại mục 4.5.3 Template 1: OCR $p_{95} \le 8\text{s}$, tra cứu $1.000$ dòng $p_{95} \le 1\text{s}$, độ chính xác trường tên/giá/số lượng $\ge 90\%$ trên ảnh rõ, $\ge 90\%$ truy vấn tên tương đương đúng trong top 5, sao lưu ngoài máy $\text{RPO} \le 24\text{h}$, $\text{RTO} \le 4\text{h}$, giữ 30 bản hằng ngày.

# 4. Thiết kế dữ liệu {#chuong-4}

## 4.1. Sơ đồ dữ liệu

### 4.1.1. PostgreSQL ERD (BE)

**TODO [BE]:** Chủ trì bổ sung `be_erd_postgres.png` và đặc tả 5 nhóm bảng PostgreSQL khi ghép RP2.

### 4.1.2. SQLite Khách & Cache tài khoản — HT-02, GT-08 (DP)

![Sơ đồ dữ liệu SQLite cục bộ exma_local.db](../images/NguyenQuocHuy/dp_sqlite_schema.png)

Sơ đồ nguồn: [dp_sqlite_schema.mmd](../images/NguyenQuocHuy/dp_sqlite_schema.mmd).

`exma_local.db` (bật `PRAGMA foreign_keys = ON`) gồm 3 nhóm bảng tách biệt hoàn toàn:
1. **Nhóm Khách ngoại tuyến (`guest_*`):** `guest_participants`, `guest_bills`, `guest_bill_items`, `guest_item_allocations`.
2. **Nhóm Ảnh cục bộ:** `local_bill_images` (khóa chính `(scope_namespace, bill_id)`).
3. **Nhóm Cache đọc tài khoản:** `account_read_cache` (khóa chính `(user_id, entity_type, entity_id)`).

## 4.2. Đặc tả dữ liệu

### 4.2.1. Quy ước kiểu dữ liệu

Tuân thủ `HD01` §2: ID dùng chuỗi ASCII (`TEXT`), tiền tệ VND dùng số nguyên 64-bit (`INTEGER`, hậu tố `_vnd`, cấm `REAL`/`float`), số lượng dùng `TEXT` lưu chuỗi thập phân chính xác (`Decimal`), ngày mua `YYYY-MM-DD` (`TEXT`), thời điểm ISO-8601 UTC (`TEXT`).

### 4.2.2. Khung đặc tả năm nhóm bảng PostgreSQL (BE)

**TODO [BE]:** Chủ trì bổ sung đặc tả chi tiết các bảng PostgreSQL khi ghép RP2.

### 4.2.3. Khung bảng SQLite cục bộ (DP)

| Bảng | Cột chính & Kiểu dữ liệu | Ràng buộc & Mục đích |
| --- | --- | --- |
| `guest_participants` | `id TEXT PK`, `display_name TEXT NOT NULL`, `created_at TEXT NOT NULL` | Seed mặc định `guest_0001` (`Tôi (Khách)`). |
| `guest_bills` | `id TEXT PK`, `owner_id TEXT`, `payer_id TEXT`, `scope TEXT`, `title TEXT`, `merchant_name TEXT`, `purchase_date TEXT`, `total_amount_vnd INTEGER`, `status TEXT`, `cancel_reason TEXT`, `cancelled_at TEXT`, `version INTEGER DEFAULT 1`, `content_version INTEGER DEFAULT 1`, `created_at TEXT`, `confirmed_at TEXT` | Lưu hóa đơn Khách (`DRAFT`, `TRASHED`, `CONFIRMED`, `CANCELLED`); chặn `GROUP`. |
| `guest_bill_items` | `id TEXT PK`, `bill_id TEXT FK -> guest_bills(id) ON DELETE CASCADE`, `sort_order INTEGER`, `name TEXT`, `normalized_name TEXT`, `unit TEXT`, `unit_price_vnd INTEGER`, `quantity TEXT`, `line_total_vnd INTEGER`, `category_code TEXT` | `normalized_name` phục vụ tra cứu không dấu & lịch sử giá `HD07`. |
| `guest_item_allocations` | `bill_item_id TEXT FK -> guest_bill_items(id) ON DELETE CASCADE`, `beneficiary_id TEXT`, `share_amount_vnd INTEGER`, `PK (bill_item_id, beneficiary_id)` | Lưu kết quả chia đồng dư VND (`BR-02`). |
| `local_bill_images` | `scope_namespace TEXT`, `bill_id TEXT`, `local_file_path TEXT`, `captured_at TEXT`, `PK (scope_namespace, bill_id)` | Ánh xạ đường dẫn ảnh cục bộ theo namespace (`GT-08`). |
| `account_read_cache` | `user_id TEXT`, `entity_type TEXT`, `entity_id TEXT`, `payload_json TEXT`, `version INTEGER DEFAULT 1`, `fetched_at TEXT`, `PK (user_id, entity_type, entity_id)` | Cache chỉ đọc khi offline (`HT-02`); xóa theo `user_id` khi đăng xuất. |

> *Khả năng mở rộng:* Cấu trúc `guest_bills` và `guest_item_allocations` cho phép bổ sung cột `currency_code` và `split_mode`/`share_ratio` qua migration SQLite ở các phiên bản sau mà không ảnh hưởng dữ liệu VND hiện tại.

### 4.2.4. Tệp JSON cấu trúc (AI)

**TODO [AI]:** Chủ trì bổ sung đặc tả `category_keywords.json` và 4 bộ fixture OCR khi ghép RP2.

# 5. Thiết kế giao diện người dùng (FE + DP) {#chuong-5}

## 5.1. Điều hướng GoRouter

`billRouterProvider` (`lib/app/router.dart`) theo dõi `billSessionProvider` và áp dụng `guardRoute(SessionState, String)`:
- `unauthenticated`: chỉ cho phép `/login`, `/register`, `/verify-otp`, `/guest-home`; mọi route khác chuyển về `/login`.
- `guestOffline`: cho phép `/bills`, `/bills/new`, `/bills/trash`, `/bills/:id`, `/bills/:id/edit`, `/bills/:id/ocr`, `/search`, `/search/history`, `/stats`; các route tài khoản (`/groups`, `/debts`, `/settlements/*`, `/payment-profile`, `/transfers/*`, `/notifications`, `/profile`, `/bills/:id/claims`, `/bills/:id/cancel`) chuyển về `/guest-require-login`.
- `authenticated`: mở toàn bộ route; truy cập `/login`, `/register`, `/verify-otp` tự chuyển về `/bills`.

## 5.2. Các màn hình thuộc phạm vi DP (`DP3`, `DP1`)

| Màn hình / Widget | Đường dẫn (`src/mobile_app/lib/`) | Chức năng & Trạng thái |
| --- | --- | --- |
| `LoginScreen` | `features/auth/presentation/login_screen.dart` | Đăng nhập email/mật khẩu, hiển thị banner hết phiên, nút chuyển sang `/register` và nút `Tiếp tục chế độ Khách (Offline)`. |
| `RegisterScreen` | `features/auth/presentation/register_screen.dart` | Đăng ký tên hiển thị, email, mật khẩu ($\ge 8$ ký tự) và chuyển sang `/verify-otp`. |
| `VerifyOtpScreen` | `features/auth/presentation/verify_otp_screen.dart` | Nhập OTP 6 số, đếm ngược hết hạn & cooldown gửi lại theo `DateTime.now()`, khóa nút xác nhận khi hết hạn. |
| `ProfileScreen` | `features/auth/presentation/profile_screen.dart` | Hiển thị thông tin tài khoản và nút `Đăng xuất` (xóa JWT, giữ nguyên kho Khách). |
| `GuestRequireLoginScreen` | `features/auth/presentation/guest_require_login_screen.dart` | Thông báo rõ khi Khách chạm tính năng tài khoản, điều hướng tới `/login` hoặc quay lại `/bills`. |
| `NotificationsScreen` | `features/notifications/presentation/notifications_screen.dart` | Danh sách thông báo, lọc `Tất cả` / `Chưa đọc`, đọc tất cả, và điều hướng kiểm quyền (`FR-040`–`FR-041`). |
| `OfflineBanner` | `core/widgets/offline_banner.dart` | Banner dùng chung báo trạng thái ngoại tuyến. |

**TODO [FE]:** Bổ sung phần ánh xạ chi tiết 82 màn Prototype khi ghép RP2.

# Phụ lục A. Endpoint, State Machine và Sequence Diagram {#phu-luc-a}

## A.1. Danh mục nhóm Endpoint `/api/v1` (Phần DP tích hợp)

| Nhóm | Endpoint | Vai trò DP |
| --- | --- | --- |
| Auth & Users (`HD04`) | `POST /auth/register`, `POST /auth/login`, `POST /auth/verify-otp`, `POST /auth/resend-otp`, `POST /auth/logout`, `GET /users/me`, `GET /users/lookup` | `RemoteAuthRepository` (`DP3`) gọi qua `DioApiClient` (`DP2`). |
| Thông báo & FCM (`HD06` §3.5) | `GET /notifications`, `POST /notifications/{id}/read`, `POST /notifications/read-all`, `POST /devices/fcm-token`, `DELETE /devices/fcm-token` | `RemoteNotificationRepository` (`DP5`) gọi qua `DioApiClient` (`DP2`). |
| Vận chuyển chung (`HD01`/`HD02`) | Mọi endpoint REST (`GET`/`POST`/`PUT`/`PATCH`/`DELETE`/`postMultipart`/`getBytes`) | `DioApiClient` gắn `Authorization`, `Idempotency-Key` và xử lý lỗi chuẩn. |

## A.2. Khung State Machine — Phiên & OTP (`DP3`)

- **Phiên (`AppMode`):** `unauthenticated` $\xrightarrow{\text{verifyOtp thành công / restoreSession 200}}$ `authenticated` $\xrightarrow{\text{logout / 401 TOKEN\_EXPIRED}}$ `unauthenticated`; `unauthenticated` $\xrightarrow{\text{continueAsGuest}}$ `guestOffline` (độc lập, không tự nâng cấp dữ liệu lên `authenticated`).

## A.3. Khung Sequence Diagram — Timeout & Idempotency (`DP2`)

1. Client sinh `Idempotency-Key` (UUIDv4) trước khi gọi lệnh ghi (`POST`/`PUT`/`PATCH`/`DELETE`).
2. Nếu gặp timeout/lỗi mạng không rõ kết quả, `DioApiClient` **cấm** retry tự sinh key mới mà ném `NetworkUncertainException(idempotencyKey, endpoint)`.
3. Tầng controller giữ nguyên key cũ để truy vấn lại trạng thái (`GET`) hoặc gửi lại đúng key đó.

# Phụ lục B. Ma trận truy vết & Kết quả kiểm chứng DP {#phu-luc-b}

## B.1. Truy vết yêu cầu thuộc phạm vi DP

| Yêu cầu Template 1 | Thành phần DP cài đặt | Trạng thái mốc 27/11 |
| --- | --- | --- |
| `FR-001` (Chế độ Khách offline) | `ExmaLocalDb`, `GuestBillRepository`, `GuestSearchStatsRepository` (`DP4`) | **Hoàn thành & có SQLite test** |
| `FR-002`–`FR-004` (Auth, OTP 6 số, JWT, Cache) | `RemoteAuthRepository`, `AuthController`, `SecureTokenStore`, `AccountReadCacheStore` (`DP3`/`DP4`) | **Hoàn thành (mock HTTP / FFI SQLite; chờ nối `BE2` thật)** |
| `FR-012` (Chia đồng dư VND) | `splitAmountVnd` + `GuestBillRepository` (`DP4`) | **Hoàn thành & có SQLite test** |
| `FR-018`–`FR-021` (Tra cứu, lịch sử đơn vị, thống kê Khách) | `normalizeVietnameseText`, `GuestSearchStatsRepository` (`DP4`) | **Hoàn thành & có SQLite test** |
| `FR-040`–`FR-041` (Thông báo & mở kiểm quyền) | `RemoteNotificationRepository`, `NotificationController`, `NotificationsScreen` (`DP5`) | **Hoàn thành & có unit/widget test (`4/4` pass)** |
| `FR-043` (`Idempotency-Key`, timeout) | `DioApiClient` (`DP2`) | **Hoàn thành & có unit test** |
| `FR-045`–`FR-047` (Thùng rác & hủy HĐ Khách) | `GuestBillRepository` (`DP4`) | **Hoàn thành & có SQLite test** |

## B.2. Kết quả kiểm chứng thực tế (`flutter test`)

- **Lệnh chạy:** `cd src/mobile_app && flutter test` (ngày 28/11/2026).
- **Kết quả:** **174/174 tests passed** (toàn bộ bộ test `bills_test.dart`, `fe2_flow_test.dart`, `fe8_flow_test.dart`, `state_view_test.dart`, `ocr_flow_test.dart`, `remote_bill_repository_test.dart`, `dio_api_client_test.dart`, `router_guard_test.dart`, `auth_flow_test.dart`, `guest_sqlite_test.dart`, `notifications_test.dart`, và bộ test AI).
- **Mức kiểm chứng:**
  - `DP1`/`DP2`: Unit test `DioApiClient` (mock `HttpClientAdapter`) và `guardRoute`.
  - `DP3`: Unit & widget test `AuthController`, `RemoteAuthRepository` (mock `ApiClient`) và luồng Login → OTP → Vault (Test Case 3).
  - `DP4`: Kiểm thử SQLite thật trong bộ nhớ qua `sqflite_common_ffi` cho Test Case 1 (`100.000đ / 3`), Test Case 4 (nháp/thùng rác/xác nhận offline & cách ly `AccountReadCacheStore`), `HD07` tra cứu/lịch sử giá tách đơn vị/thống kê và `SqliteLocalBillImageStore`.
  - `DP5`: Unit & widget test `RemoteNotificationRepository`, `NotificationController` (chặn push hết quyền `403`/`404` & `guestOffline`), và `NotificationsScreen`.
