# Biên bản kiểm chứng E2E, Release APK & Nền tảng DP (`DP9`–`DP11`)

- **Người thực hiện:** Nguyễn Quốc Huy (`24120063` — DP / Coordinator & Flutter Foundation Lead)
- **Thời điểm kiểm chứng:** `2026-12-10` (`Asia/Saigon`, `UTC+07:00`)
- **Nhánh Git kiểm chứng:** `feature/24120063-dp11-release-tests-e2e` (tách từ `main` `091c865`)
- **Môi trường:**
  - **Mobile / Flutter:** Fedora Linux 44 (`x64`), `Flutter 3.50.1` (`stable`), `Dart 3.14.0`, `Eclipse Temurin JDK 21.0.13.1`, Android SDK `36.0.0` (`minSdk >= 23`).
  - **Backend E2E:** Docker Compose (`postgres:16` + `python:3.12-slim` + `uvicorn` + Alembic `0005_ledger_qr_claims_hardening`).

---

## 1. Kiểm chứng tự động Flutter (`flutter analyze` & `flutter test`)

```bash
cd src/mobile_app
flutter analyze --no-pub
flutter test --no-pub
```

| Hạng mục | Kết quả ghi nhận |
| --- | --- |
| `flutter analyze --no-pub` | `No issues found! (ran in 0.8s)` |
| `flutter test --no-pub` (toàn bộ suite) | **`325/325` tests passed (`All tests passed!`)** |
| Độ phủ Test Case phụ trách chính của DP (`TC-01`–`TC-05`, `TC-36`–`TC-37`) | Đủ `auth_flow_test.dart` (`429 RATE_LIMITED`, `OTP_EXPIRED`, `409 EMAIL_ALREADY_EXISTS`, biên `7` vs `8` ký tự), `guest_sqlite_test.dart` (`TC-01`, `TC-05` xóa `account_read_cache` giữ kho Khách), `notifications_test.dart` (`TC-36`, `TC-37`, `NoopPushMessagingGateway` fallback, `INVITATION`, `SETTLEMENT_BATCH`, `TRANSFER`) |

---

## 2. Cấu hình Release Android & Đóng gói `app-release.apk`

- Đã bổ sung `src/mobile_app/android/app/src/main/res/xml/network_security_config.xml` (`cleartextTrafficPermitted="false"` mặc định cho domain ngoài; chỉ mở HTTP cho `127.0.0.1`, `localhost`, `10.0.2.2` phục vụ demo qua `adb reverse tcp:8000 tcp:8000` và Emulator) và gắn vào `AndroidManifest.xml`.
- Đóng gói Release APK:

```text
$ cd src/mobile_app && flutter build apk --release
Running Gradle task 'assembleRelease'...                          139.6s
✓ Built build/app/outputs/flutter-apk/app-release.apk (193.2MB)
```

> **Ghi chú trung thực về Emulator & Smoke Test:**
> - Khi khởi chạy `Medium_Phone` ở chế độ headless (`-no-window -gpu swiftshader_indirect`), tiến trình emulator gặp `SIGSEGV (exit code 139)` do driver đồ họa phần mềm trên host.
> - **Kiểm thử thủ công trên GUI (`Medium_Phone` + `app-release.apk` + Docker Backend):** Đã cài đặt trực tiếp `app-release.apk` lên máy ảo GUI `Medium_Phone` nối Docker Backend (`reset_demo_seed.py --reset`, `DEMO_FIXED_OTP=123456`) và bấm tay xác nhận thông suốt các Cảnh 1, 2, 5, 6, 7 cùng phần Nhóm/Lời mời ở Cảnh 4.
> - **Việc cần hoàn tất trước giờ Live Demo:** Cả nhóm cài `app-release.apk` lên **điện thoại Android vật lý** qua `adb reverse tcp:8000 tcp:8000` để bấm kiểm nốt **Cảnh 3 (OCR camera ML Kit + OpenCV)** và **bước khai–duyệt nháp `H02` ở Cảnh 4**, sau đó cập nhật bổ sung vào biên bản này.

---

## 3. Diễn tập E2E thật trên Docker PostgreSQL 16 + FastAPI

### 3.1. Nạp dữ liệu mẫu (`reset_demo_seed.py --reset`)

```text
> docker compose exec -T web python scripts/reset_demo_seed.py --reset
Demo seed complete (RESET+SEED) in 0.189s: 4 users, 7 bills, 2 payment_profiles, 3 notifications.
```

### 3.2. Kết quả đối chiếu đủ 7 phân cảnh Live Demo (`http://127.0.0.1:8000/api/v1` & `app-release.apk`)

| Phân cảnh | Nội dung kiểm chứng thực tế | Kết quả |
| --- | --- | --- |
| **Cảnh 1 — Chế độ Khách Offline (`TC-01`, `TC-05`, `TC-07`)** | `guest_sqlite_test.dart` + bấm tay trên `app-release.apk` (`Medium_Phone`): tạo/xác nhận hóa đơn Khách, chặn vào Nhóm, cách ly kho Khách khi đăng xuất | `PASS` (SQLite + GUI `app-release.apk`) |
| **Cảnh 2 — Auth/OTP, `H01`/`BR-02` & Thùng rác (`TC-02`–`TC-04`, `TC-06`–`TC-07`, `TC-28`)** | Đăng nhập + `verify-otp` (`DEMO_FIXED_OTP=123456`) cho `An`, `Bình`, `Chi`, `Mai`; `GET /users/me` (`200`), JWT sai (`401`), đăng ký trùng (`409`), mật khẩu `< 8` (`422`); tạo & xác nhận `100.000 đ / 3` (`33.334 / 33.333 / 33.333`); `trash` & `restore` `H05` + bấm tay trên `app-release.apk` | `SCENE_AUTH` & `SCENE_BILLS_BR02_TRASH: PASS` |
| **Cảnh 3 — Quét OCR On-device ML Kit + OpenCV (`TC-12`–`TC-16`)** | Đã pass bộ `325/325` Flutter test (`ocr_flow_test.dart`, `ai8_review_integration_test.dart`) và kiểm chuẩn 30 hóa đơn trong `docs/git_history/template3/ai_benchmark_verification.md` (`AI9`) | `PASS` (Tự động + `AI9`); **Cần test tay trên máy Android thật trước Demo** |
| **Cảnh 4 — Nhóm, Lời mời & Khai–Duyệt nháp `H02` (`TC-17`–`TC-21`)** | `Mai` chấp nhận lời mời `INV_MAI_ID` (`POST /invitations/{id}/respond`) trên Docker API thật; bước khai–duyệt song song `H02` đã pass `fe3_groups_claims_test.dart` + `test_groups_claims.py` | `SCENE_GROUP_INVITE: PASS`; **Cần test tay đa vai `H02` trên máy thật trước Demo** |
| **Cảnh 5 — Tất toán, QR Private & Đối soát (`TC-22`–`TC-27`)** | `Chi` (`OWNER`) phát hành đợt tất toán `GROUP`; `Bình` tải ảnh QR PNG của `An` (`GET /transfers/{id}/recipient-qr` trả `200 image/png`, `199B`); `Bình` `report-paid` $\to$ `An` `confirm-received` + bấm tay trên `app-release.apk` | `SCENE_SETTLEMENT_QR: PASS (PNG=199B)` |
| **Cảnh 6 — Chặn hủy `2a` & Hủy hợp lệ (`TC-29`–`TC-32`)** | `H01` đang trong đợt tất toán bị chặn hủy `409`; hóa đơn mới chưa tất toán hủy thành công `200` + bấm tay trên `app-release.apk` | `SCENE_CANCEL_2A_AND_VALID: PASS (H01 blocked 409, split_id voided 200)` |
| **Cảnh 7 — Tra cứu, Lịch sử giá, Thống kê & Thông báo (`TC-33`–`TC-37`)** | `GET /items/search?q=ca+phe+den`; `price-history` tách 2 đơn vị `['ly', 'túi']`; `GET /stats/monthly?month=2026-11` (`total_spent_vnd=320000`); `GET /notifications` & `POST /notifications/{id}/read` + bấm tay trên `app-release.apk` | `SCENE_SEARCH_STATS_NOTIF: PASS (units=['ly', 'túi'], stats_total=320000)` |

Sau khi diễn tập xong, đã chạy lại `reset_demo_seed.py --reset` (`0.191s`) để đưa CSDL về trạng thái sạch ban đầu.

---

## 4. Ghi chú ranh giới trước giờ Live Demo
- **Push Notification (FCM):** Hệ thống sử dụng `NoopPushMessagingGateway` làm fallback mặc định an toàn kết hợp làm mới ngầm badge thông báo khi chuyển tab/mở lại app (không phụ thuộc `google-services.json` khi build/demo).
- **Kết nối thiết bị thật:** Cắm USB chạy `adb reverse tcp:8000 tcp:8000` và dùng `app-release.apk` (đã mở cleartext cho `127.0.0.1`).
