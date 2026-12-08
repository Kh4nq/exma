# Bàn giao kỹ thuật hoàn thiện đa nền tảng ExMa (Sau đợt trau chuốt giao diện & luồng FE)

- **Người bàn giao:** Nguyễn Lê Minh Quân (`24120219` — Frontend / Flutter UI & App Wiring)
- **Nhánh đối chiếu:** `fix/24120219-workflow-concurrency-hardening` (PR `#26`)
- **Mục tiêu tài liệu:** Tổng hợp những phần Frontend (`FE`) đã hoàn thiện để app chạy trơn tru, đồng bộ, giảm "vẻ AI / bản nháp" trên cả Mobile & Web, đồng thời bàn giao **rõ ràng từng hạng mục nằm ngoài phạm vi nền tảng FE** cho **AI (`24120189`)**, **BE (`24120234`)** và **DP (`24120063`)** triển khai nốt để đạt bản sản phẩm hoàn chỉnh cho Live Demo và Template 3.

---

## 1. Tóm tắt phần Frontend (`24120219`) đã hoàn thiện

1. **Chuẩn hóa chữ viết, căn số tiền & loại bỏ ngôn ngữ kỹ thuật bị lọt ra UI:**
   - Bổ sung bộ font tiếng Việt `Be Vietnam Pro` (`src/mobile_app/web/index.html`) và `fontFamilyFallback` + `exmaTabularFigures` (`src/mobile_app/lib/app/theme.dart`) giúp các cột tiền VND thẳng hàng, không nhảy chữ.
   - Gỡ bỏ các mã đặc tả/trạng thái nội bộ khỏi giao diện người dùng: `GT-04` trên màn đăng ký, `UC-21` và `(VOIDED)` trên màn chi tiết/hủy hóa đơn, hộp debug vàng `HD05` / dropdown `Kịch bản mẫu` trên màn quét OCR, dòng chữ `Dữ liệu demo • chưa kết nối tài khoản` ở kho hóa đơn, và 5 tiêu đề bị lặp chữ HOA + thường trên các màn danh sách nhóm, công nợ, tạo tất toán, thống kê và trình soạn hóa đơn.
2. **Hoàn thiện xem ảnh hóa đơn đa nền tảng & quét/dán nội dung hóa đơn (`OCR`):**
   - Bổ sung `ReceiptImageMemoryStore` (`src/mobile_app/lib/features/ocr/data/receipt_image_memory_store.dart`) lưu bytes ảnh đã chọn qua `DeviceReceiptImagePicker`, truyền xuyên suốt từ `OcrScanScreen` -> `BillEditorController` -> `ReceiptImageScreen` (`Image.memory` / `Image.network` / `Image.file`) nên ảnh hóa đơn vừa chọn xem được cả trên Web lẫn Mobile, không còn báo lỗi giả trên trình duyệt.
   - Làm sạch `OcrScanScreen`: bỏ hẳn hộp debug vàng, giữ lại tùy chọn gọn `'Dùng ảnh mẫu'` khi `isMockOcrProvider == true`, và bổ sung tính năng thực tế **`Dán nội dung từ hóa đơn điện tử / tin nhắn`** sử dụng `LayoutReceiptParser` + `categoryClassifierProvider` để tách món hàng tự động ngay cả trên Web/Desktop khi chưa có camera ML Kit.
3. **Nối liền các luồng & thao tác nhanh (không còn nút chết hay nhập lặp):**
   - `HomeScreen`: hàng `+ Người` và từng dòng bạn bè mở thẳng trình soạn hóa đơn ở chế độ `Chia với bạn` (`DIRECT`) với người bạn đó được chọn sẵn; hiển thị số hóa đơn chung thực tế (`sharedBillCount`) và dải tóm tắt nợ cá nhân (`home-debts-strip`).
   - `ItemSearchScreen`: tìm đồng thời theo tiêu đề/cửa hàng của hóa đơn (`HÓA ĐƠN KHỚP TỪ KHÓA`) và theo từng món hàng.
   - `BillItemDialog` & `PaymentProfileScreen`: thêm chip chọn nhanh đơn vị tính (`phần`, `ly`, `suất`, `chai`, `gói`, `kg`) và chip ngân hàng Việt Nam phổ biến (`Vietcombank`, `Techcombank`, `MB Bank`, `ACB`, `BIDV`, `VietinBank`, `TPBank`, `VPBank`).
4. **Hoàn thiện chế độ demo độc lập (`EXMA_DEMO_MOCK=true`) đa vai trò thật sự:**
   - `MockNotificationRepository` tách dữ liệu thông báo riêng theo từng người dùng (`An`, `Bình`, `Chi`, `Mai`), gỡ bỏ ID chết `inv_demo_01` cũ.
   - Gắn `onNotification` giữa `MockGroupRepository`, `MockSettlementRepository` và `mockNotificationSingletonProvider` để khi mời vào nhóm, mở chốt món, gửi chọn món, phát hành tất toán, báo chuyển khoản, xác nhận nhận tiền hoặc khiếu nại thì người nhận tương ứng nhận được thông báo thật trong hộp thư của họ.
   - Bổ sung thanh **`Chuyển nhanh góc nhìn thành viên`** (`An`, `Bình`, `Chi`, `Mai`) bên trong bảng Cài đặt (`⚙️`) của `ProfileScreen` khi chạy `EXMA_DEMO_MOCK=true` để giảng viên / người dùng kiểm tra trọn vẹn quy trình nhiều người mà không cần đăng xuất gõ OTP lại nhiều lần.

---

## 2. Bàn giao công việc ngoài phạm vi FE cho các thành viên khác

> **Ranh giới nguyên tắc:** FE (`24120219`) không tự ý sửa backend Python (`src/backend/`), module Kotlin/ML Kit (`android/`), hay pipeline Firebase/Docker/Play Store nằm ngoài trách nhiệm giao diện. Các đầu việc dưới đây cần đúng vai trò phụ trách triển khai để app chạy bản thật (`EXMA_DEMO_MOCK=false`) hoàn chỉnh trên mọi nền tảng.

### 2.1. Bàn giao cho AI — Nguyễn Phước Khang (`24120189`)

| Hạng mục | Thực trạng hiện tại trong repo | Việc AI cần hoàn thiện | Tệp đích & Tiêu chí xong |
| --- | --- | --- | --- |
| **1. OCR cho nền tảng Web / Desktop** | `aiPlatformOverrides` trong `src/mobile_app/lib/features/smart_ai/application/ai_platform_composition.dart` đang trả `UnavailableOcrEngine` khi chạy ngoài Android (`kIsWeb` / Windows / macOS). | Tích hợp engine OCR chạy được cho Web (ví dụ gọi API `/ocr/parse` phía server hoặc adapter Tesseract.js/JS interop qua `OcrEngine`) hoặc cải thiện parser với bảng định dạng hóa đơn Grab/ShopeeFood/Siêu thị phổ biến; giữ nguyên ML Kit on-device cho Android. *(Lưu ý: FE đã giữ sẵn `ReceiptImageMemoryStore` chứa `Uint8List` ảnh gốc để truyền lên nếu AI chọn phương án gửi bytes).* | `src/mobile_app/lib/features/smart_ai/application/ai_platform_composition.dart`<br>- Ảnh chụp màn hình hóa đơn chọn từ Web/Desktop tách được ít nhất tên cửa hàng, tổng tiền và dòng món cơ bản thay vì trả `engineUnavailable`. |
| **2. Đo đạc chuẩn hóa `AI9` trên tập mẫu thật** | Đã có `LayoutReceiptParser`, `VietnameseReceiptParser`, `KeywordCategoryClassifier`, `HistoryBeneficiarySuggester` kèm unit test, nhưng thiếu số liệu đo thực nghiệm chuẩn Template 3. | Chạy đánh giá trên tập tối thiểu 30 ảnh hóa đơn tiếng Việt thực tế (quán ăn, siêu thị, trà sữa, hóa đơn nhiệt mờ/nghiêng) và cập nhật bảng độ chính xác, thời gian xử lý (`latency ms`) cho tài liệu kiểm thử. | `docs/ai/ocr-evaluation.md` (hoặc mục `AI9` trong `docs/reports/template3/draft/NguyenPhuocKhang_report.md`)<br>- Bảng tổng hợp Recall/Accuracy & Latency có số liệu đo thực tế, không ước lượng. |

### 2.2. Bàn giao cho BE — Võ Đình Trường (`24120234`)

| Hạng mục | Thực trạng hiện tại trong repo | Việc BE cần hoàn thiện | Tệp đích & Tiêu chí xong |
| --- | --- | --- | --- |
| **1. Cấu hình gửi email OTP thật (SMTP / Transactional Mail)** | Môi trường dev hiện cho phép dùng `DEMO_FIXED_OTP` / in log OTP ra console; khi chạy bản thật cần nhận mã OTP 6 số qua email thật. | Nối SMTP hoặc nhà cung cấp transactional email qua biến môi trường (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM`) cho luồng đăng ký và đăng nhập bước 1, vẫn giữ nguyên rule giới hạn sai 5 lần (`OTP_MAX_ATTEMPTS`), cooldown resend (`RATE_LIMITED`) và TTL `300s`. | `src/backend/app/` (module Auth/OTP & config `.env.example`)<br>- Gửi email 6 chữ số thật thành công trên môi trường staging; test `000000` vẫn bị từ chối chuẩn. |
| **2. Kiểm tra cuối luồng ảnh QR thật trên Docker/Staging** | FE đã xử lý cache `Image.network`/header `Authorization` tại `ReceiptImageScreen` & `TransferDetailScreen`, cần đảm bảo backend trả đúng `Content-Type` và `Cache-Control` khi upload ảnh PNG/JPEG thật. | Chạy kiểm thử end-to-end với PostgreSQL + Docker volume `qr_data` cho `/users/me/payment-profile/qr` (`POST` & `GET`) và `/transfers/{id}/creditor-qr`, xác nhận ảnh tải lại được sau khi restart container. | `src/backend/tests/` & `src/backend/docker-compose.yml`<br>- Test tích hợp xác nhận upload + download bytes khớp 100%, không rò path traversal. |
| **3. Kịch bản nạp/reset dữ liệu Demo & sao lưu (`BE9` / `BE10`)** | Đã có dữ liệu mẫu và migration; cần 1 lệnh chuẩn hóa phục vụ buổi chấm Live Demo. | Hoàn thiện và kiểm chứng script `reset_demo_seed` (tạo lại nhanh nhóm `Nhà chung`, các tài khoản `An`/`Bình`/`Chi`/`Mai`, hóa đơn mẫu) + nhật ký diễn tập khôi phục DB (`restore_drill`). | `src/backend/scripts/`<br>- Chạy lại nhiều lần idempotent, không lỗi trùng khóa, có log minh chứng cho Template 3. |

### 2.3. Bàn giao cho DP — Nguyễn Quốc Huy (`24120063`)

| Hạng mục | Thực trạng hiện tại trong repo | Việc DP cần hoàn thiện | Tệp đích & Tiêu chí xong |
| --- | --- | --- | --- |
| **1. Cổng Push Notification thật (`FCM`) trên Android** | `pushMessagingGatewayProvider` trong `src/mobile_app/lib/features/notifications/application/notification_controller.dart` hiện đang mặc định dùng `NoopPushMessagingGateway`. | Thêm `firebase_core` + `firebase_messaging`, cài đặt `FirebasePushMessagingGateway` triển khai `PushMessagingGateway`, cấu hình `google-services.json` cho bản Android và nối sự kiện bấm thông báo nền vào `NotificationController.resolveAndOpen`. | `src/mobile_app/android/` & `src/mobile_app/lib/features/notifications/`<br>- Đăng nhập trên máy Android thật đăng ký được FCM token về Backend và nhận push khi có lời mời nhóm/thanh toán mới. |
| **2. Build bản `APK Release` & diễn tập thực tế trên Android** | Bản Web demo chạy ổn bằng mock, chưa có kiểm chứng cuối cùng trên file cài đặt Android kết nối HTTPS staging. | Dựng `flutter build apk --release --dart-define=EXMA_API_BASE_URL=...`, cài lên thiết bị Android thật để thử chụp hóa đơn bằng camera + ML Kit + thanh toán QR ngân hàng (`url_launcher`) và ghi màn hình minh họa Live Demo. | `src/mobile_app/build/app/outputs/flutter-apk/app-release.apk` & nhật ký test `DP10`/`DP11`<br>- Không crash ở màn đăng nhập, quét camera, tải ảnh QR và deeplink thông báo. |
| **3. Kiểm tra triển khai Staging & Tổng duyệt E2E (`TC-01`–`TC-37`)** | Các kịch bản đơn lẻ đã có unit/widget test. | Rà soát Docker Compose (`db`, `backend`, `reverse proxy`), CORS cho Web origin thật, chứng chỉ HTTPS và điều phối chạy tổng duyệt `TC-01`–`TC-37` trước khi nộp Template 3. | `docs/tasks/template3-work-packages.md` & `docs/reports/template3/submission/report.md` |
