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

<style>
td, code { overflow-wrap: anywhere; }
td:first-child { overflow-wrap: normal; word-break: normal; min-width: 54pt; }
table:has(th:nth-child(2):last-child) th:first-child { width: 26%; }
table:has(th:nth-child(2):last-child) th:nth-child(2) { width: 74%; }
table:has(th:nth-child(3):last-child) th:nth-child(1) { width: 18%; }
table:has(th:nth-child(3):last-child) th:nth-child(2) { width: 58%; }
table:has(th:nth-child(3):last-child) th:nth-child(3) { width: 24%; }
</style>

# Các nội dung chính

Báo cáo tổng hợp việc sử dụng công cụ trí tuệ nhân tạo (AI) trong quá trình thực hiện **Kiểm thử phần mềm & Hoàn thiện sản phẩm – Template 3** của đề tài **ExMa – Expense Management**, môn **Nhập môn Công nghệ phần mềm**, **Nhóm 08**, Trường Đại học Khoa học tự nhiên, ĐHQG-HCM.

**Ngày tổng hợp:** 12/12/2026.

Báo cáo được hợp nhất từ nhật ký cá nhân của bốn thành viên tại `docs/ai_logs/template3/draft/`. Các nội dung về công cụ, thời gian, prompt, mục đích, nội dung AI tạo và công việc sinh viên tự thực hiện, chỉnh sửa và kiểm chứng được giữ nguyên trung thực theo từng nguồn.

# 1. Bảng đánh giá thành viên

| MSSV | Họ và tên | Số phiên ghi log |
| :--- | :--- | ---: |
| 24120063 | Nguyễn Quốc Huy | 7 |
| 24120189 | Nguyễn Phước Khang | 6 |
| 24120219 | Nguyễn Lê Minh Quân | 14 |
| 24120234 | Võ Đình Trường | 15 |

**Tổng cộng: 42 phiên sử dụng AI được ghi nhận từ nhật ký nguồn của 4 thành viên.**

# 2. Nhật ký sử dụng AI theo thành viên

## Hướng dẫn ghi log

- Mỗi phiên ghi lại yêu cầu gửi AI và mục đích sử dụng trong giai đoạn Template 3 (`DP9`–`DP12`, `BE9`–`BE12`, `FE0-T3`/`FE9`–`FE12`, `AI8`–`AI10`).
- **Nội dung AI tạo** chỉ ghi những phân tích, mã nguồn, test và thao tác thực tế do AI sinh ra theo nhật ký cá nhân, không mặc nhiên xem các đề xuất phân tích lý thuyết là kết quả đã triển khai hay kiểm thử.
- **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** được giữ trung thực theo từng nguồn, nêu rõ lựa chọn kỹ thuật, chỉnh sửa, kiểm thử thiết bị/Docker/CI và ranh giới phạm vi.
- Nguồn đầy đủ bảng gốc và minh chứng đính kèm của từng thành viên lưu tại `docs/ai_logs/template3/draft/` và `docs/ai_logs/template3/evidence/`.

## 2.1. Nguyễn Quốc Huy — 24120063

**Ngày cập nhật nhật ký cá nhân:** 11/12/2026

### Phiên 01 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 04/12/2026 04:20 |
| **Câu prompt** | Tóm tắt: Hãy rà soát lại hiện trạng mã nguồn sau nhánh refactor nền tảng, đối chiếu các yêu cầu của gói `DP9` trong `template3-work-packages.md` và đề xuất kế hoạch tách commit hợp lý cho phần khởi tạo Android/Web. |
| **Mục đích sử dụng** | Kiểm tra điểm xuất phát sạch và định hướng lộ trình triển khai `DP9` gọn gàng. |
| **Nội dung AI tạo** | Đọc cây thư mục `src/mobile_app/` và `template3-work-packages.md`; đề xuất chia `DP9` thành 2 commit: (1) khởi tạo cấu trúc với `flutter create --platforms=android,web`; (2) cấu hình `minSdk 23`, quyền `CAMERA`/`READ_MEDIA_IMAGES` và `usesCleartextTraffic` chỉ cho debug/profile, kèm lệnh kiểm chứng `analyze`/`test`/`build`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự rà soát kế hoạch tách commit, yêu cầu triển khai tuần tự từng commit và giới hạn phạm vi chỉ thay đổi ở lớp nền tảng để tránh xung đột với nhánh của FE và AI. |

### Phiên 02 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 04/12/2026 04:40 |
| **Câu prompt** | Tóm tắt: Bạn tôi review PR `DP9` góp ý cần hạ `-Xmx` trong `gradle.properties`, thêm `android:allowBackup="false"`, khai báo `ACTION_VIEW https`, dọn `web/index.html` + `TODO` ở `build.gradle.kts` và đính kèm kết quả build APK/Web — hãy phân tích từng góp ý xem chỗ nào hợp lý cần sửa, kiểm tra xung đột AGP 9.3.1 / Kotlin và cập nhật nhánh giúp tôi. |
| **Mục đích sử dụng** | Xử lý góp ý review PR cho cấu hình build Android/Web và đảm bảo an toàn dữ liệu cục bộ. |
| **Nội dung AI tạo** | Kiểm tra tương thích AGP 9.3.1 / Kotlin 2.4.20; hạ `gradle.properties` xuống `-Xmx2G -XX:MaxMetaspaceSize=1G`, thêm `android:allowBackup="false"` & `<queries>` `ACTION_VIEW https` vào `AndroidManifest.xml`, cập nhật tiêu đề/mô tả ExMa ở `web/index.html`, dọn `// TODO:` ở `app/build.gradle.kts` (`41fbdcb`, `11342e8`, `bdd7377`); chạy `flutter analyze`, `213/213` test và `flutter build web`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Quyết định áp dụng toàn bộ 3 góp ý review và không commit file `.apk` nhị phân lên Git; chạy thành công `flutter build apk --debug` rồi chốt merge `PR #21`. |

### Phiên 03 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 04/12/2026 08:30 |
| **Câu prompt** | Tóm tắt: Sang `DP10`, hãy thiết kế kiến trúc `MainShell` 4 tab nổi + nút `+` theo đúng Figma `node-id=102-5942`, màn `HomeScreen` (`UI-04`) và `GuestHomeScreen` (`UI-57`) sao cho giữ nguyên các `Key(...)` kiểm thử hiện có, sau đó triển khai dần theo từng commit gồm cả nâng cấp CI `postgres:16`. |
| **Mục đích sử dụng** | Thiết kế luồng điều hướng trung tâm mà không làm hỏng bộ kiểm thử hiện có và đồng bộ hạ tầng CI cho Backend. |
| **Nội dung AI tạo** | Cài đặt `MainShell` trong `ShellRoute` (ẩn thanh tab ở chế độ Khách), chuyển route sau đăng nhập/OTP sang `/home`, tạo `HomeScreen` & `GuestHomeScreen`, thêm banner olive ở `LoginScreen`, phân nhóm `CẦN XỬ LÝ`/`CẬP NHẬT` + `notif-search` ở `NotificationsScreen`, thêm service `postgres:16` + `alembic upgrade head` vào `.github/workflows/ci.yml` và thêm `home_and_shell_test.dart` (`9445578`..`ce4bff5`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra trực quan giao diện trên emulator Android `Medium_Phone` với `--dart-define=EXMA_DEMO_MOCK=true`, chủ động rà định hướng phân công để tách phần hiệu ứng (glassmorphism) và chi tiết trang con về đúng phạm vi FE (`FE9`–`FE11`). |

### Phiên 04 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 04/12/2026 15:37 |
| **Câu prompt** | Tóm tắt: Trước khi mở PR `DP10`, hãy self-audit lại toàn bộ diff của 5 commit so với đặc tả `DP10` để đảm bảo mã nguồn chắc chắn, ngắn gọn và dễ đọc — kiểm tra xử lý `SafeArea` đáy màn hình, hiệu ứng chạm `InkWell` và kiểm quyền đích thông báo `SETTLEMENT_BATCH`/`TRANSFER`. |
| **Mục đích sử dụng** | Self-audit chất lượng mã nguồn trước khi gửi PR cho thành viên khác review. |
| **Nội dung AI tạo** | Phát hiện 3 điểm cần gia cố: (1) cộng `MediaQuery.paddingOf(context).bottom` cho `Padding` dưới `MainShell` và bọc thanh pill bằng `Material`; (2) thêm `verificationEndpoint` cho `SETTLEMENT_BATCH` & `TRANSFER` trong `notification_models.dart`; (3) bổ sung test nhánh `HomeScreen` có dữ liệu và `NotificationsScreen` phân nhóm (`c0ac916`, `219/219` pass, `app-release.apk` `54.6 MB`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đánh giá đề xuất self-audit và phê duyệt chỉnh sửa gọn trước khi push `PR #22`; tự chạy thử ứng dụng trên emulator sau khi `DP9` được hợp nhất để kiểm chứng trực quan. |

### Phiên 05 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 05/12/2026 00:01 |
| **Câu prompt** | Tóm tắt: CI job Backend vừa báo `No module named 'psycopg'` khi chạy `alembic upgrade head`, đồng thời review `PR #22` yêu cầu nạp sẵn badge thông báo ở `/home`, đặt `initialLocation: '/home'` khi cold-start đã có phiên, bỏ nút tạo hóa đơn trùng trên `BillVaultScreen`, bổ sung kiểm thử quyền `TRANSFER`/`SETTLEMENT_BATCH` và làm rõ kế hoạch nối FCM — hãy phân tích phương án xử lý triệt để cả 5 điểm. |
| **Mục đích sử dụng** | Khắc phục sự cố CI PostgreSQL driver và đáp ứng đầy đủ nhận xét review PR `DP10`. |
| **Nội dung AI tạo** | Sửa `DATABASE_URL` sang `postgresql+psycopg2://` khớp `psycopg2-binary` (`a59c3c7`); chuyển `MainShell` sang `ConsumerStatefulWidget` gọi `bootstrapAuthenticatedSession()`, đặt `initialLocation: '/home'` ở `billRouterProvider`, ẩn nút đáy `Tạo hóa đơn` khi đã đăng nhập ở `BillVaultScreen`, bổ sung test `verificationEndpoint` và cold-start/dedup (`549b8e9`, `222/222` pass). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Xem xét phản hồi giải thích từ AI, kiểm tra CI GitHub Actions chuyển xanh hoàn toàn và yêu cầu chuẩn hóa phần phản hồi review bằng tiếng Việt cho nhất quán trên `PR #22` trước khi merge. |

### Phiên 06 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 10/12/2026 11:42 |
| **Câu prompt** | Tóm tắt: Dựa trên `main` mới và tài liệu bàn giao `platform-completion-handoff.md`, hãy lập kế hoạch `DP11` chia thành các task nhỏ, đồng thời giải thích rõ các lựa chọn kỹ thuật để nhóm chốt về FCM thật so với fallback, mở `http` nội bộ cho `app-release.apk` và cách chạy E2E. |
| **Mục đích sử dụng** | Đưa ra quyết định kiến trúc an toàn cho bản Release APK và tránh phụ thuộc khóa Firebase gây rủi ro trước buổi Live Demo. |
| **Nội dung AI tạo** | Đề xuất kế hoạch 3 commit cho `DP11` và phân tích ưu, nhược điểm: giữ `NoopPushMessagingGateway` fallback (không cần quản lý khóa Firebase) kết hợp mở `http` riêng cho `127.0.0.1`/`localhost`/`10.0.2.2` qua `network_security_config.xml` (vẫn bắt buộc HTTPS với domain ngoài); thực hiện Commit 1 (`378669b`) và kiểm chứng build `app-release.apk` (`193.2 MB`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cân nhắc rủi ro thời gian thiết lập Firebase và độ ổn định khi bảo vệ qua cáp USB `adb reverse`, quyết định chọn phương án an toàn nhất (fallback FCM + `network_security_config.xml` chỉ cho địa chỉ nội bộ) và duyệt triển khai tiếp theo kế hoạch. |

### Phiên 07 — Google Antigravity (Gemini 4 Neon), IDE agent trên Linux

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (Gemini 4 Neon), IDE agent trên Linux |
| **Thời gian truy cập** | 10/12/2026 12:22 |
| **Câu prompt** | Tóm tắt: Hoàn thiện bộ kiểm thử tự động DP cho `TC-01`–`TC-05` & `TC-36`–`TC-37` (đặc biệt biên OTP cooldown/hết hạn, mật khẩu 7 vs 8 ký tự, xóa `account_read_cache` giữ nguyên kho Khách khi đăng xuất và kiểm quyền thông báo), sau đó dựng Docker PostgreSQL 16 cùng emulator để diễn tập E2E cho Commit 2 & 3. |
| **Mục đích sử dụng** | Đảm bảo đủ bằng chứng kiểm thử tự động cho 7 TC phụ trách chính của DP và kiểm chứng hệ thống trên container PostgreSQL 16. |
| **Nội dung AI tạo** | Bổ sung 4 nhóm kiểm thử vào `auth_flow_test.dart`, `guest_sqlite_test.dart`, `notifications_test.dart` (`172acad`, **`325/325` pass**); dựng Docker PostgreSQL 16 + `reset_demo_seed.py --reset`, chạy kiểm chứng E2E qua HTTP API cho toàn bộ luồng dữ liệu và lập `e2e_demo_verification.md` (`b2fc3d8`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự dừng dịch vụ PostgreSQL trên máy host để giải phóng cổng `5432` cho Docker, khởi chạy emulator GUI `Medium_Phone`, cài trực tiếp `app-release.apk` và trực tiếp thao tác smoke test thủ công trọn vẹn 6 chặng theo checklist; phát hiện một số thao tác ngoài kịch bản chính làm ứng dụng treo để thông báo lại cho cả nhóm cùng khắc phục. |

### Minh chứng & Nguồn đối chiếu

- [Nhật ký AI nguồn cá nhân](../draft/NguyenQuocHuy_ai.md)
- [Báo cáo kiểm thử RP1 (DP)](../../../reports/template3/draft/NguyenQuocHuy_report.md)
- [Biên bản kiểm chứng E2E & Release APK](../../../git_history/template3/e2e_demo_verification.md)
- PR đã hợp nhất: `PR #21` (`DP9`), `PR #22` (`DP10`), `PR #30` (`DP11`); mã nguồn & test: `src/mobile_app/android/`, `src/mobile_app/web/`, `src/mobile_app/lib/app/{main_shell,router}.dart`, `src/mobile_app/lib/features/home/`, `src/mobile_app/test/features/{auth,guest,home,notifications}/`, `.github/workflows/ci.yml`.

## 2.2. Nguyễn Phước Khang — 24120189

**Ngày cập nhật nhật ký cá nhân:** 09/12/2026

### Phiên 01 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 05/12/2026 |
| **Câu prompt** | cho tôi hỏi nếu kết quả của OCR trả về các bounding box mà các dòng trên hóa đơn không thẳng hàng với nhau thì có những cách nào để tái tạo lại các dòng nhỉ, và làm sao để hạn chế việc ghép nhầm tên món với giá tiền của dòng khác. |
| **Mục đích sử dụng** | Rà soát phương pháp tái tạo bố cục và hạn chế ghép nhầm trường dữ liệu trong pipeline OCR (AI3/AI8). |
| **Nội dung AI tạo** | So sánh ngưỡng tung độ cố định, Vertical Overlap, ngưỡng thích nghi, DBSCAN và phương pháp đồ thị. Đưa công thức khoảng cách tâm theo chiều dọc chuẩn hóa bởi chiều cao chữ và tỷ lệ giao nhau của hai bounding box. Đề xuất kết hợp cấu trúc cột, kiểu dữ liệu, quan hệ số học, quyền sở hữu token và xử lý mơ hồ; phân biệt dòng vật lý với mặt hàng logic. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Nêu tình huống thực tế các box cùng hàng bị lệch và nguy cơ ghép tên món với giá của hàng khác. Đối chiếu về mặt thiết kế với parser bố cục của ExMa và chính sách giữ trường chưa xác định khi thiếu chứng cứ. Không ghi nhận đã triển khai hoặc kiểm thử DBSCAN, phương pháp đồ thị hay ngưỡng mới từ lượt trao đổi này. |

### Phiên 02 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 06/12/2026 |
| **Câu prompt** | liệu bài toán ghép các dòng trên hóa đơn có thể áp dụng quy hoạch động không nhỉ, tôi đang phân vân giữa việc dùng heuristic như hiện tại và DP, bạn phân tích thử ưu nhược điểm của 2 hướng này giúp tôi nhé. |
| **Mục đích sử dụng** | Phân tích cách phân nhóm dòng logic bằng quy hoạch động và đánh giá sự phù hợp với parser chạy trên thiết bị. |
| **Nội dung AI tạo** | Mô hình hóa bài toán phân đoạn các dòng liên tiếp bằng trạng thái `DP[j]`, điểm ứng viên `S(i,j)`, giới hạn độ dài đoạn `K`, nhánh bỏ qua dòng và truy vết. So sánh heuristic tham lam với DP; giải thích độ phức tạp O(nK) khi tính điểm mỗi đoạn trong O(1). Đề xuất kết hợp heuristic sinh/chấm điểm ứng viên với DP và ràng buộc cứng về ranh giới, quyền sở hữu dữ liệu. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động đặt vấn đề tối ưu toàn cục thay cho quyết định cục bộ. Liên hệ với cơ chế phân nhóm có giới hạn đã tồn tại trong parser của ExMa; xem công thức DP và giới hạn K=3 hoặc K=4 là phương án phân tích, không phải đặc tả chính xác của mã nguồn hay kết quả cải tiến mới. Không thay parser hoặc chạy thêm benchmark trong lượt này. |

### Phiên 03 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 06/12/2026 |
| **Câu prompt** | nếu OCR đọc được đơn giá và thành tiền nhưng lại không đọc được số lượng thì có nên suy ngược lại số lượng không nhỉ, tại vì tôi thấy về mặt toán học thì tính được nhưng không chắc nó đúng với hóa đơn thực tế. |
| **Mục đích sử dụng** | Rà soát tính an toàn của suy luận số lượng và quy tắc xử lý trường khuyết (HD05, TC-13/TC-14). |
| **Nội dung AI tạo** | Phân tích điều kiện để suy ra Q=T/P và trường hợp có giảm giá, phụ thu, OCR sai hoặc ghép nhầm dòng. So sánh tự điền, giữ `null` và gợi ý có xác nhận; đưa ví dụ JSON phân biệt `quantity` với `suggested_quantity`. Đề xuất dùng Q×P=T để kiểm tra nhất quán, không coi kết quả phép chia là chứng cứ nhận dạng. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự nhận định kết quả đúng về số học chưa chắc đúng nghiệp vụ. Đối chiếu với nguyên tắc hiện có của ExMa: giữ `null` khi thiếu số lượng, không mặc định bằng 1, yêu cầu rà soát trước khi áp dụng. `suggested_quantity` là đề xuất mở rộng trong phản hồi, không ghi nhận đã bổ sung vào DTO HD05 hay triển khai. |

### Phiên 04 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 07/12/2026 |
| **Câu prompt** | tôi có một thắc mắc là nếu F1 của việc phát hiện các món trên hóa đơn khá cao nhưng độ chính xác của tên món và số lượng lại thấp thì nên đánh giá hệ thống như thế nào, có những metric nào phù hợp hơn cho bài toán của exma không. |
| **Mục đích sử dụng** | Rà soát phương pháp đánh giá đa cấp độ cho AI9, tránh đánh đồng phát hiện mặt hàng với chất lượng trích xuất. |
| **Nội dung AI tạo** | Phân biệt CER/WER, Item Precision/Recall/F1, Exact-field Accuracy, Full-row Accuracy, Silent Error Rate và Warning Recall. Giải thích cách giữ mặt hàng bỏ sót trong mẫu số các trường có nhãn hợp lệ; lưu ý cần theo dõi Warning Precision để tránh cảnh báo quá mức. Liên hệ kết quả đã có: Item F1 63,93%, Full-row Accuracy 11,36%, Warning Recall 92,37%; tập easy có Item F1 97,14% nhưng Full-row Accuracy 25%. Đề xuất đo thời gian rà sửa so với nhập tay. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Nêu mâu thuẫn giữa chỉ số phát hiện mặt hàng và độ đúng các trường. Đối chiếu cách diễn giải với số liệu benchmark đã lưu; không lấy F1 của tập easy làm bằng chứng đạt mục tiêu độ chính xác trường 90%. Không ghi nhận đã đo thêm Silent Error Rate theo mẫu số mới, Warning Precision, Correction Rate hoặc thời gian rà sửa từ lượt trao đổi này. |

### Phiên 05 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 08/12/2026 |
| **Câu prompt** | tại sao mình có thể dùng ML Kit để xử lý OCR offline trên android nhưng lại không dùng được tương tự trên web nhỉ, nếu sử dụng một model khác chạy trên browser thì cần quan tâm đến những vấn đề gì về RAM và thời gian xử lý. |
| **Mục đích sử dụng** | Rà soát giới hạn triển khai OCR đa nền tảng và tiêu chí đánh giá engine Web (AI8/AI9). |
| **Nội dung AI tạo** | Giải thích khác biệt runtime native và trình duyệt, mô hình ML Kit bundled, JavaScript/WebAssembly/WebGPU. So sánh Tesseract.js, ONNX Runtime Web, TensorFlow.js và API backend. Phân biệt dung lượng trọng số với peak RAM, cold-start với warm latency; đề xuất Web Worker, khởi tạo theo nhu cầu, tái sử dụng session và giới hạn tác vụ đồng thời. Minh họa kiến trúc tách OCR engine khỏi parser. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đặt câu hỏi về khả năng offline và giới hạn RAM/thời gian trên trình duyệt. Liên hệ với phạm vi bàn giao hiện tại: Android dùng ML Kit; Web hỗ trợ nhập tay/dán văn bản, chưa có photo OCR. Không ghi nhận đã tích hợp engine Web, quantization hoặc chạy thêm phép đo từ cuộc trao đổi này. Việc đạt đầy đủ yêu cầu đa nền tảng vẫn là giới hạn cần theo dõi. |

### Phiên 06 — ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6.2), OpenAI, chatgpt.com (web, Chrome trên Windows) |
| **Thời gian truy cập** | 09/12/2026 |
| **Câu prompt** | nếu mình cải tiến parser nhiều lần dựa trên cùng một tập 30 hóa đơn thì mặc dù kết quả có tốt lên liệu có bị overfit vào tập đó không nhỉ, và làm cách nào để đảm bảo những cải tiến của mình thực sự có ý nghĩa. |
| **Mục đích sử dụng** | Rà soát nguy cơ quá khớp của parser dựa trên luật, tính khách quan của kiểm chuẩn và kiểm thử hồi quy (AI9/AI10). |
| **Nội dung AI tạo** | Giải thích nguy cơ điều chỉnh heuristic theo tập phát triển. Đề xuất chia development/validation/holdout theo bố cục, ablation study, metamorphic testing và regression gate định trước. Phân biệt lợi ích của đầu vào OCR, ground truth và giao thức đối sánh cố định với khả năng tổng quát hóa trên dữ liệu độc lập. Khuyến nghị thu thập thêm hóa đơn chưa từng xuất hiện để đánh giá phiên bản cố định. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động đặt vấn đề về độ tin cậy của kết quả khi cùng 30 ảnh đã được sử dụng nhiều lần. Đối chiếu với giới hạn nêu trong benchmark: đây là tập đánh giá phát triển, không phải holdout độc lập. Phương án chia 18/6/6, bảng ablation minh họa và các phép biến đổi dữ liệu là đề xuất, không phải thí nghiệm đã thực hiện trong lượt trao đổi này. |

### Minh chứng & Nguồn đối chiếu

- [Nhật ký AI nguồn cá nhân](../draft/NguyenPhuocKhang_ai.md) và [Biên bản benchmark AI9](../../../git_history/template3/ai_benchmark_verification.md)
- [Minh chứng 1: Tái tạo bố cục hóa đơn từ Bounding Box](../evidence/NguyenPhuocKhang/1.png)
- [Minh chứng 2: Quy hoạch động và heuristic phân nhóm dòng](../evidence/NguyenPhuocKhang/2.png)
- [Minh chứng 3: Suy luận số lượng và an toàn dữ liệu tài chính](../evidence/NguyenPhuocKhang/3.png)
- [Minh chứng 4: Chỉ số đánh giá OCR và parser](../evidence/NguyenPhuocKhang/4.png)
- [Minh chứng 5: OCR ngoại tuyến trên Android và Web](../evidence/NguyenPhuocKhang/5.png)
- [Minh chứng 6: Overfitting và kiểm thử hồi quy](../evidence/NguyenPhuocKhang/6.png)

## 2.3. Nguyễn Lê Minh Quân — 24120219

**Ngày cập nhật nhật ký cá nhân:** 12/12/2026

### Phiên 01 — Khởi tạo khung báo cáo FE0-T3 & kiểm tra xuất PDF A4 (01/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Đọc mã nguồn/hợp đồng kỹ thuật/ảnh Figma, chạy `render.py` và Git. |
| **Thời gian truy cập** | 01/12/2026 |
| **Câu prompt** | "Đọc `docs/tasks/template3-work-packages.md`, bộ hợp đồng `HD01`–`HD07`, router và thiết kế Figma; đề xuất phương án tách nhánh an toàn để triển khai trọn vẹn vai trò FE từ `FE0-T3` đến `FE12` mà không xung đột phạm vi `DP10`/`BE`/`AI`." |
| **Mục đích sử dụng** | Khởi tạo khung tài liệu Template 3 dùng chung (`FE0-T3`) và chốt chiến lược nhánh cô lập để phát triển song song với các thành viên khác. |
| **Nội dung AI tạo** | Đọc `template3-work-packages.md`, `HD01`–`HD07`, router/backend schemas và ảnh xuất Figma `ui-14`..`ui-77`; trình bày 2 phương án nhánh để lựa chọn. Tạo nhánh `feat/24120219-template3-fe`, khởi tạo cây thư mục `docs/{reports,ai_logs,git_history}/template3/{draft,submission}` (+ `evidence/`) và khung `docs/reports/template3/submission/report.md` (YAML `paper: A4`, CSS cột bảng, Bảng 3.1 4 cột và 37 bảng dọc 2 cột 8 trường). Chạy `render.py` kiểm chứng xuất 26 trang A4 không tràn bảng; tạo commit `f94b1ee`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu phân công trong `template3-work-packages.md`, lựa chọn phương án cô lập trên nhánh tính năng riêng `feat/24120219-template3-fe` để tránh xung đột với `DP10`/`BE`/`AI`, rà soát cấu trúc thư mục bàn giao dùng chung và kiểm tra trực tiếp bản PDF 26 trang sau khi `render.py` xuất ra. |

### Phiên 02 — Triển khai gói FE9: Nhóm, Lời mời & Khai–Duyệt phần (01/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chỉnh sửa Dart/Flutter, chạy `flutter analyze`, `flutter test` và Git. |
| **Thời gian truy cập** | 01/12/2026 |
| **Câu prompt** | "Triển khai gói `FE9` (`FE3` nhóm, lời mời, khai–duyệt phần dùng nháp nhóm; nối nhóm vào `FE2` và thanh phân đoạn Kho/Thùng rác `FE8`) bám sát `HD04`–`HD05`, thiết kế Figma và ranh giới MVP; giữ nguyên toàn bộ `Key(...)` test hiện hữu." |
| **Mục đích sử dụng** | Hoàn thiện luồng cộng tác nhóm `UC-08`–`UC-12` và thanh chuyển đổi Kho/Thùng rác mà không làm gãy 213 test hồi quy sẵn có. |
| **Nội dung AI tạo** | Cập nhật `theme.dart` (`ExmaColors`, `ExmaSecondaryPillButton`), `VaultSegmentedToggle` trên `BillVaultScreen`/`BillTrashScreen`, nối `billGroupsProvider` với `groupsListProvider` và nút `Key('editor-open-claims')` ở Bước 2 `BillEditorScreen`. Xây mới miền/repository/providers/5 màn hình `groups` (`/groups`, `/groups/new`, `/groups/:id`, `/bills/:id/claims`, `/claims/:requestId` xử lý thiếu endpoint `GET /claim-requests/:id` qua quét nháp `GROUP` hợp lệ, ẩn toàn bộ mục `MR-07`). Sửa 4 cảnh báo import dư và lỗi treo `FlutterSecureStorage` trong widget test cô lập; chạy `flutter analyze --no-pub` (`0 issues`) và `flutter test --no-pub` (`213/213` pass); tạo commit `43ac91f`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Thiết lập ràng buộc ranh giới gói `FE9` (bảo toàn các `Key(...)` kiểm thử tự động, không chỉnh sửa màn thuộc `DP10`, ẩn đúng phạm vi `MR-07`), thẩm định giải pháp fallback quét nháp `GROUP` thay cho endpoint còn thiếu và kiểm tra kết quả `213/213` pass trước khi chuyển sang gói `FE11`. |

### Phiên 03 — Triển khai gói FE11: Tra cứu, Lịch sử giá & Thống kê (01/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chỉnh sửa Dart/SQLite, chạy `flutter analyze`, `flutter test` và Git. |
| **Thời gian truy cập** | 01/12/2026 |
| **Câu prompt** | "Triển khai gói `FE11` (`FE7` tra cứu không dấu, bộ lọc 4 trường, lịch sử giá tách `unit_groups` và thống kê chi tiêu tháng `UC-06`–`UC-07`) theo hợp đồng `HD07`, đồng bộ giữa `RemoteSearchStatsRepository` (kèm cache ngoại tuyến) và `GuestSearchStatsRepository` SQLite." |
| **Mục đích sử dụng** | Nối đồng nhất giao diện tra cứu và thống kê cho cả phiên Tài khoản lẫn chế độ Khách SQLite ngoại tuyến. |
| **Nội dung AI tạo** | Mở rộng DTO trong `search_stats_repository.dart` (`RecentMonthSpendDto`, `CategorySpendDto`, `SourceBillStatsDto`, `MonthlyStatsDto`), bổ sung tính `recentMonths`/`byCategory`/`sourceBills` và giữ `displayName` mới nhất trong `GuestSearchStatsRepository`. Xây mới `RemoteSearchStatsRepository` (kèm bắt `422` đảo ngày/giá và `AccountReadCacheStore`), `MockSearchStatsRepository`, providers và 3 màn `/search`, `/search/history`, `/stats`; nối vào `router.dart`. Chạy `flutter analyze --no-pub` (`0 issues`) và `flutter test --no-pub` (`213/213` pass); tạo commit `a0b431d`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu DTO và hành vi bắt lỗi `422` đảo khoảng ngày/giá với hợp đồng `HD07`, kiểm tra tính nhất quán dữ liệu giữa chế độ Khách SQLite và Tài khoản online trước khi chuyển sang gói `FE10`. |

### Phiên 04 — Triển khai gói FE10: Công nợ, Tất toán, QR & Hồ sơ (01/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chỉnh sửa Dart/Flutter, chạy `flutter analyze`, `flutter test` và Git. |
| **Thời gian truy cập** | 01/12/2026 |
| **Câu prompt** | "Triển khai gói `FE10` (`FE4` + `FE5` công nợ, phát hành đợt tất toán, hồ sơ nhận tiền, ảnh QR private, đối soát chuyển/nhận, `UI-61` timeout và nâng cấp `ProfileScreen` `UI-64`/`UI-76`) theo `HD01`/`HD06`, đồng thời thay thế toàn bộ `_placeholderScreen` còn lại trong `router.dart`." |
| **Mục đích sử dụng** | Khép kín chuỗi quyết toán tiền tệ `UC-13`–`UC-18` và bảng tổng quan cá nhân chuẩn thiết kế Figma. |
| **Nội dung AI tạo** | Thêm `url_launcher`, xây dựng `RemoteSettlementRepository` + `RemotePaymentProfileRepository` (không gửi `qr_storage_key` khi `PUT`, tải/xóa QR qua `postMultipart`/`delete`, đọc ảnh QR nhị phân qua `getBytes`), `MockSettlementRepository` và 6 màn `/debts`, `/settlements/new`, `/settlements/:id`, `/payment-profile`, `/transfers/:id`, `/transfers/:id/qr` (ẩn `MR-05` rút báo chuyển). Nâng cấp `ProfileScreen` (`UI-64`/`UI-76`, giữ `Key('profile-logout')` ở thẻ đầu màn hình), xóa sạch `_placeholderScreen` trong `router.dart`. Khắc phục lỗi `ListTile` thiếu `Card`/`Material` tổ tiên trên `ProfileScreen`; chạy `flutter analyze --no-pub` (`0 issues`) và `flutter test --no-pub` (`213/213` pass); tạo commit `53cfa66`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Rà soát cơ chế bảo vệ `qr_storage_key` khi `PUT`, quy tắc ẩn tính năng ngoài MVP (`MR-05`), kiểm tra việc giữ `Key('profile-logout')` không làm gãy `auth_flow_test.dart` và xác nhận `router.dart` không còn màn hình giữ chỗ nào. |

### Phiên 05 — Kiểm thử FE12, bản đồ 82 UI & hồ sơ RP1 (01/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Viết test Dart, biên tập tài liệu Markdown, chạy `flutter test` và `render.py`. |
| **Thời gian truy cập** | 01/12/2026 |
| **Câu prompt** | "Hoàn thành gói `FE12`: bổ sung bộ widget và repository test cho `FE9`/`FE10`/`FE11` (`>= 5` test/nhóm), cập nhật `screen-map.md` đủ 82 UI theo Figma `node-id=102-5942`, lập biên bản `fe_widget_verification.md`, soạn `NguyenLeMinhQuan_report.md` (12 TC của FE) và nhật ký AI cá nhân." |
| **Mục đích sử dụng** | Kiểm chứng tự động toàn bộ mã FE mới, đối chiếu đủ 82 UI và chuẩn bị bộ hồ sơ `RP1` cùng nhật ký AI cho giai đoạn tích hợp toàn nhóm. |
| **Nội dung AI tạo** | Viết 3 file test mới (`fe3_groups_claims_test.dart`: 6 ca; `fe4_fe5_settlement_test.dart`: 7 ca; `fe7_search_stats_test.dart`: 5 ca), chỉnh các khóa/nhãn kỳ vọng khớp UI thực tế, chạy `flutter analyze --no-pub` (`0 issues`) và `flutter test --no-pub -r expanded` đạt `231/231` pass (commit `9ed799b`). Cập nhật `src/mobile_app/docs/screen-map.md` (đủ 82 UI + link Figma `node-id=102-5942`), xuất biên bản `docs/git_history/template3/fe_widget_verification.md`, soạn `docs/reports/template3/draft/NguyenLeMinhQuan_report.md` (đặc tả đủ 8 trường cho 12 TC phụ trách chính của FE) cùng bản nháp log AI, và chạy `render.py` kiểm tra xuất PDF khổ A4 không tràn bảng (`9ae4c72`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra độ phủ 18 test case mới nâng suite lên `231/231` pass, đối chiếu bảng ánh xạ 82 màn hình trong `screen-map.md` với Figma, đồng thời rà soát tính chính xác của 12 đặc tả TC trong `NguyenLeMinhQuan_report.md` và bản PDF A4 xuất thử qua `render.py`. |

### Phiên 06 — Rà soát hành trình người dùng A–D & màn nhỏ 360px (01/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Kiểm toán đa góc độ luồng người dùng Dart/Flutter, chạy `flutter analyze`, `flutter test` và `render.py`. |
| **Thời gian truy cập** | 01/12/2026 |
| **Câu prompt** | "Kiểm toán toàn bộ trải nghiệm người dùng FE theo 4 hành trình thực tế (`Journeys A–D`); xử lý dứt điểm lỗi mất ngăn xếp quay lại, rò rỉ bộ lọc Kho sang `/profile`/`/debts`/`/stats`, lỗi QR trên Flutter Web, tràn layout màn `360×800 @ 1.2x` và đồng bộ dữ liệu Demo liên miền." |
| **Mục đích sử dụng** | Bảo đảm người dùng điều hướng trơn tru qua toàn bộ luồng Tài khoản, Khách ngoại tuyến, Deep-link và Demo trên cả màn hình nhỏ mà không vi phạm phạm vi `DP10`. |
| **Nội dung AI tạo** | Bổ sung dải điều hướng nhanh trên `BillVaultScreen` (`/groups`, `/debts`, `/stats`), nút quay lại dự phòng tự động trên `BillPage`/`SearchStatsPage` khi `!canPop`, đóng thu thập khai phần 1-chạm trên `H02` không tạo chồng editor, sửa phát lại `Idempotency-Key` trong `_reconcileIssue()`, bỏ `dart:io` `File.existsSync()` trên `PaymentProfileScreen` cho Flutter Web, xếp dọc bộ lọc ngày tìm kiếm chống cắt chữ trên màn `360px`, và nối đồng bộ 2 chiều `_mockGroupSingletonProvider` ↔ `MockBillRepository` ↔ `_mockSettlementSingletonProvider`. Thêm 17 ca kiểm thử mới (`ux_bills_nav_and_sync_test.dart`, `ux_journeys_small_screen_test.dart` và mở rộng `fe3`/`fe4_fe5`/`fe7`/`ocr`), nâng tổng suite lên **`248/248` pass** (`flutter analyze --no-pub` `0 issues`), cập nhật `fe_widget_verification.md`/`NguyenLeMinhQuan_report.md` và chạy lại `render.py`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đặt tiêu chí kiểm thử từ góc nhìn người dùng thật trên khổ `360×800` (chặn vỡ bố cục và kẹt điều hướng back), khóa chặt phạm vi để không sửa code thuộc `DP10` hoặc phát sinh `MR-01`–`MR-07`/`FR-044`, và kiểm chứng bộ suite nâng lên `248/248` pass. |

### Phiên 07 — Chuẩn hóa Visual UI theo thiết kế Figma ExMa (02/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Đọc ảnh Figma (`ui-05`..`ui-77`), chỉnh sửa Flutter UI, chạy `flutter analyze`, `flutter test`, `render.py` và Git. |
| **Thời gian truy cập** | 02/12/2026 |
| **Câu prompt** | "Đối chiếu từng ảnh thiết kế Figma (`ui-05`..`ui-77`), nâng cấp đồng bộ toàn bộ Visual UI trong phạm vi FE từ Material mặc định sang hệ thống thiết kế ExMa (`node-id=102-5942`), hợp nhất helper trùng lặp và dọn bỏ tệp sinh tạm không cần thiết." |
| **Mục đích sử dụng** | Đưa giao diện thực tế trên Web và Mobile khớp với hệ thống màu, bo góc, card và biểu đồ của Figma ExMa trong khi giữ nguyên 100% logic và `248` test tự động. |
| **Nội dung AI tạo** | Đối chiếu trực tiếp các ảnh Figma `ui-05`..`ui-77`, dọn bỏ thư mục sinh tạm `web/`/`android/` và hợp nhất 2 file helper trùng lặp (`group_ui_helpers.dart`, `search_stats_ui.dart`) vào `bill_widgets.dart`. Cập nhật `theme.dart` (`ExmaColors`, card `20px`, nút viên thuốc `#3F4B25`/`#ECF2C4`) và `bill_widgets.dart` (`ExmaWaveBackground`, tiêu đề `BillPage` kèm nút quay lại pastel, `ExmaAccentGroupCard` nhóm hóa đơn theo ngày, `ExmaFieldCard`, `ExmaCalloutCard`, `ExmaBadgeIcon`, `ExmaAvatar`); nâng cấp đồng bộ toàn bộ màn hình Bills, OCR, Groups/Claims, Profile (`Cần trả` cát ấm & `Cần nhận` xanh nhạt, biểu đồ cột bo tròn), Debts/Settlement/QR và Search/Stats. Tinh chỉnh khoảng cách thẻ tiêu đề `BillDetailScreen` để giữ nút khai phần trong viewport `800×600`, xác nhận lại `flutter analyze --no-pub` (`0 issues`), `flutter test --no-pub -r expanded` (`248/248` pass) và `render.py`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Trực tiếp chạy kiểm tra bản demo web, phát hiện các điểm lệch thị giác so với thiết kế Figma, đánh giá lại từng màn hình sau khi chỉnh sửa đồng bộ hệ màu/thẻ/nút, đồng thời kiểm soát việc dọn tệp tạm chỉ giới hạn trong phạm vi FE. |

### Phiên 08 — Hợp nhất main (DP9–DP10, AI8, BE11–BE12) & mở PR #25 (06/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chạy `git`/`gh`, chỉnh sửa Dart/Flutter & Markdown, chạy `flutter analyze`, `flutter test`, `flutter build web` và `render.py`. |
| **Thời gian truy cập** | 06/12/2026 |
| **Câu prompt** | "Đồng bộ `origin/main` (đã hợp nhất `DP9`/`DP10`/`BE11`–`BE12`/`AI8`) vào `feat/24120219-template3-fe`, xử lý xung đột theo hướng giữ chuẩn giao diện Figma và tôn trọng hợp đồng `MainShell`/`ReceiptImageScreen`, chạy đầy đủ `analyze`/`test`/`build web` rồi mở PR vào `main`." |
| **Mục đích sử dụng** | Tích hợp sạch mã nguồn FE với `MainShell` 4 tab (`DP10`), OCR native + `ReceiptImageScreen` (`AI8`) và cấu hình nền tảng `android/`/`web/` (`DP9`) để hợp nhất về `main`. |
| **Nội dung AI tạo** | `git fetch`/`merge --no-commit origin/main` (`0a46a2f`), gỡ `ocr_image_preview_{io,stub}.dart` đã thay bằng `ReceiptImageScreen`, xử lý 6 file xung đột (`router.dart`, `bill_vault_screen.dart`, `bill_editor_controller.dart`, `bill_editor_screen.dart`, `ocr_review_screen.dart`, `ocr_scan_screen.dart`) giữ trọn hệ thống UI Figma (`node-id=102-5942`), xử lý nút quay lại `ShellRoute` khi Khách mở `/bills` từ `/guest-home` (`bill_widgets.dart`) và chuyển tab Kho/Thùng rác bằng `context.go('/bills/trash')`/`context.go('/bills')` tránh lồng `MainShell`; cập nhật test thích ứng (`ocr_flow_test.dart`, `ux_bills_nav_and_sync_test.dart`, `ux_journeys_small_screen_test.dart`). Chạy `flutter analyze --no-pub` (`0` issues), `flutter test --no-pub -r expanded` (`278/278` pass trên 32 file test), `flutter build web` (exit `0`), cập nhật tài liệu + render kiểm tra 3 PDF qua `render.py`, commit/push và mở PR `#25` vào `main`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Rà soát danh sách 6 file xung đột khi ghép với `DP10` và `AI8`, kiểm tra lại logic điều hướng `ShellRoute`/`MainShell` để không bị lồng shell điều hướng, xác nhận cả `flutter test` (`278/278`) và `flutter build web` đều xanh trước khi duyệt mở `PR #25`. |

### Phiên 09 — Gia cố đồng thời, Idempotency & bàn giao liên vai trò (PR #26) (08/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chỉnh sửa Dart/Flutter, Python backend test & Markdown, chạy `flutter test`/`pytest`. |
| **Thời gian truy cập** | 08/12/2026 |
| **Câu prompt** | "Kiểm tra toàn bộ luồng đầu–cuối ở chế độ chạy thật: vá các lỗi đồng thời `content_version`/`Idempotency-Key`, sửa `CircularDependencyError`, hoàn thiện hình ảnh mascot/contour hills/Quick-add `+`, Việt hóa lỗi mạng Dio và lập tài liệu bàn giao rõ đầu việc còn lại cho AI/BE/DP (`PR #26`)." |
| **Mục đích sử dụng** | Khắc phục các lỗi tích hợp và trải nghiệm khi vận hành thật trên cả Mobile và Web, đồng thời làm rõ ranh giới công việc bàn giao liên nhóm. |
| **Nội dung AI tạo** | Bổ sung `workflow_concurrency_edge_cases_test.dart` (7 ca khóa `content_version`/`notUsed`, `COMPLETED_BY_NETTING`, chặn hủy `2a`/`2b`, hủy cache `403`/`404`) và `app_completeness_polish_test.dart` (7 ca hoàn thiện UI/OCR/demo đa vai trò), cập nhật mascot/contour hills/Quick-add, thêm `ReceiptImageMemoryStore`, sửa `CircularDependencyError` khi chốt hóa đơn, Việt hóa thông báo lỗi mạng trên `DioApiClient`, nâng bộ test lên `295/295` và tạo `docs/tasks/platform-completion-handoff.md` trong chuỗi commit tới `1e33911` (`PR #26`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đánh giá tổng thể khoảng cách giữa bản mock và trải nghiệm sử dụng thật, phê duyệt phân tách đầu việc bàn giao sang AI/BE/DP trong `platform-completion-handoff.md`, kiểm tra kết quả `295/295` test pass và hợp nhất `PR #26` vào `main`. |

### Phiên 10 — Gia cố chạy thật đa nền tảng (PR #27) & rà soát PR #28 (08 – 09/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Đọc/sửa Dart & Markdown, chạy `flutter analyze`/`test`/`build web`, `git`/`gh`. |
| **Thời gian truy cập** | 08 – 09/12/2026 |
| **Câu prompt** | "Phân tích nguyên nhân app Flutter chưa chạy ổn ở chế độ thật (`EXMA_DEMO_MOCK=false`) sau khi bàn giao; triển khai ngay các bản vá FE đa nền tảng (`PR #27`) và kiểm tra mức độ hoàn chỉnh của `PR #28` từ nhánh AI." |
| **Mục đích sử dụng** | Loại bỏ các điểm nghẽn chạy thật giữa Web/Android/Desktop và đánh giá chéo tính sẵn sàng hợp nhất của `PR #28` (`AI9`–`AI10`). |
| **Nội dung AI tạo** | Cài đặt `AppConfig.forCurrentPlatform` (`env.dart`, `network_providers.dart`), hỗ trợ upload QR đa nền tảng qua `fileBytes` + `DioMediaType` (`image/png`/`jpeg`) & header `multipart/form-data`, lưu `CachedSessionUser` phục hồi phiên ngoại tuyến `HT-02` + tự gỡ cờ offline qua `onConnected`, thêm `NotificationController.refreshUnreadSilently()` trên `MainShell`, chuẩn hóa `buildVietQrQuickLinkUri`, sửa nạp trùng override trong `main.dart` và cập nhật `platform-completion-handoff.md`. Bổ sung 6 test mới đạt `301/301` pass, `flutter analyze` `0` lỗi, `flutter build web` exit `0`; mở `PR #27` (`802e576`) sau khi sinh viên chỉnh sửa phần bàn giao AI; kiểm tra `PR #28` xác nhận sạch xung đột và pass CI trước khi hợp nhất `PR #27` + `PR #28` vào `main`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Quyết định triển khai ngay các bản vá FE đa nền tảng thay vì chờ các nhóm khác hoàn tất hết phần việc, trực tiếp chỉnh sửa nội dung mục bàn giao AI trong `platform-completion-handoff.md` cho sát thực tế, đồng thời rà soát chéo `PR #28` của Khang (cả `AI9`–`AI10` và phần kiểm thử) trước khi duyệt merge `PR #27` và `PR #28`. |

### Phiên 11 — Đồng bộ hồ sơ FE12 trên main & dựng commit-history.md (10/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chạy `flutter analyze`/`test`/`build web`, script Python trích xuất Git và `render.py`. |
| **Thời gian truy cập** | 10/12/2026 |
| **Câu prompt** | "Kéo `main` mới nhất (`091c865`) sau khi ghép `PR #27`–`#28`, chạy lại toàn bộ `flutter analyze`/`test`/`build web` để cập nhật biên bản `FE12` (`fe_widget_verification.md`, `NguyenLeMinhQuan_report.md`, log AI) và dựng sẵn `commit-history.md` theo chuẩn Template 2." |
| **Mục đích sử dụng** | Chủ động cập nhật số liệu kiểm chứng mới nhất trên `main` và hoàn thiện trước lịch sử Git Template 3 trong khi chờ nhóm BE/DP hoàn tất phần còn lại. |
| **Nội dung AI tạo** | Kéo `main` (`091c865`), chạy `flutter analyze --no-pub` (`0` issues, `101.1s`), `flutter test --no-pub --machine` (**`321/321` pass** trên `38` file, `61.5s`) và `flutter build web --no-pub` (exit `0`, `116.0s`); cập nhật `fe_widget_verification.md`, `NguyenLeMinhQuan_report.md` và `NguyenLeMinhQuan_ai.md`; sinh `docs/git_history/template3/submission/commit-history.md` từ `git log --graph --all --stat` (`180` commits `origin/main` / `185` `--all`, tăng `75` commits so với snapshot Template 2); chạy `render.py` kiểm chứng xuất PDF khổ A4 cho cả 3 tài liệu. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động điều phối tiến độ khi nhận thấy BE/DP còn chờ xử lý, lựa chọn các hạng mục FE và tài liệu chung có thể hoàn thiện trước trên mốc `main` `091c865`, đồng thời đối chiếu kết quả `321/321` test pass và 3 bản PDF xuất thử từ `render.py`. |

### Phiên 12 — Kiểm thử thực tế trên Pixel 7 Emulator & vá lỗi UX (PR #33) (11/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Phối hợp emulator Android `Pixel_7` + Docker Desktop Backend, chỉnh sửa Dart/Flutter & chạy `flutter analyze` / `flutter test`. |
| **Thời gian truy cập** | 11/12/2026 |
| **Câu prompt** | "Đánh giá thực chất khả năng sử dụng của app trên Android emulator (`Pixel_7`) kết nối Backend Docker thay vì chỉ dựa vào CI xanh; quét toàn bộ lỗi UX phát sinh trong quá trình thao tác như người dùng bình thường, sửa triệt để và mở `PR #33`." |
| **Mục đích sử dụng** | Kiểm nghiệm thực tế ứng dụng chạy E2E với Backend Docker trên Android emulator và loại bỏ các lỗi trải nghiệm thường ngày mà unit/widget test dễ bỏ sót. |
| **Nội dung AI tạo** | Hỗ trợ kết nối emulator với Docker Backend, kiểm tra các luồng sử dụng hàng ngày, sửa 7 nhóm lỗi UX (bố cục `ProfileScreen`/`HomeScreen` trên `360×800`, cô lập bộ lọc `billFilterProvider` trên `/profile`, giữ dirty state ở `PaymentProfileScreen`, copy nhanh STK/số tiền/nội dung ở `TransferDetailScreen`, 1 chạm chuyển scope khi tất toán, giữ opt-in AI ở `BillItemDialog` và quét hóa đơn Bước 1), mở rộng bộ test Flutter lên **`331/331` pass**, mở và hợp nhất `PR #33` vào `main`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Khởi chạy trực tiếp Android emulator `Pixel_7` và Docker Desktop, phát hiện tình trạng API trả `Not Found` ở đường dẫn gốc và kiểm tra đăng nhập tài khoản mẫu `an@example.com`, chỉ đạo rà soát toàn bộ lỗi UX đời thường trên luồng sử dụng thực tế, kiểm nghiệm lại bản sửa và duyệt hợp nhất `PR #33` (cũng như kiểm tra điều kiện gộp báo cáo/PR tiếp theo). |

### Phiên 13 — Triển khai 3 tính năng góp ý Template 1 & vá lỗi luồng Demo (PR #35) (12/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Chỉnh sửa Python FastAPI/Alembic + Dart/Flutter, chạy Docker `ruff`/`pytest`, `flutter analyze`/`test` và cập nhật tài liệu `submission/`. |
| **Thời gian truy cập** | 12/12/2026 |
| **Câu prompt** | "Triển khai nốt 3 phần góp ý từ Template 1 (chia theo tỷ lệ/`%`, đa tiền tệ quy đổi VNĐ cố định, rời/gỡ thành viên nhóm `MR-07`), rà soát và merge `PR #34` của Trường để tránh xung đột, kiểm chứng lại trên emulator và vá triệt để lỗi ở các luồng chính phục vụ quay video demo." |
| **Mục đích sử dụng** | Hoàn thiện đầy đủ 3 tính năng giảng viên góp ý xuyên suốt Backend–Mobile và ổn định toàn bộ các luồng cốt lõi trước khi quay video demo. |
| **Nội dung AI tạo** | Xây dựng migration `0006_ratio_currency_support`, `ExmaLocalDb` v2, mở rộng `BillSplitter` Python/Dart (`PERCENT`/`RATIO`), đa tiền tệ snapshot trên `bills`/`BillEditorScreen`/`BillItemDialog`/`BillDetailScreen`, endpoint `/groups/{id}/leave` & `/members/{id}` cùng UI `GroupDetailScreen`; kiểm tra & merge `PR #34` (`5966cdf`) không xung đột; rebuild Docker chạy `ruff` + `pytest`; vá lỗi `TransferItem.payer_id`/`payee_id`, reset `split_mode = "EQUAL"` khi duyệt claim, tự dọn phân bổ nháp `DRAFT` khi rời/gỡ, chặn `confirm_bill` với cựu thành viên, đồng bộ lọc `PAID` với `NOT_APPLICABLE`, bộ chọn tháng `MonthlyStatsScreen`, VietQR fallback trên `TransferQrScreen`, `fieldErrors` ở `RegisterScreen`, định tuyến `GROUP_MEMBER_REMOVED`, đồng bộ ô ngoại tệ & `"Chọn tất cả"` trong `BillItemDialog` và `sys.path` cho `reset_demo_seed.py`; bổ sung test đạt **`341/341` Flutter pass** (`0` lỗi analyze). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Nhận diện 3 đầu việc góp ý từ Template 1 còn thiếu so với kỳ vọng giảng viên và quyết định bổ sung xuyên suốt cả Backend lẫn Mobile cho kịp tiến độ, yêu cầu kiểm tra và merge `PR #34` của Trường trước để tránh xung đột, trực tiếp chạy kiểm tra trên `emulator-5554` (phát hiện app chưa cập nhật bản mới và xác nhận lại vị trí tính năng rời/gỡ nhóm sau khi rebuild), sau đó khoanh vùng ưu tiên sửa các lỗi thuộc luồng chính phục vụ quay video demo. |

### Phiên 14 — Vá lỗi đơ/đứng (PR #35), rà soát PR #37 & hoàn thiện hồ sơ nộp (12/12/2026)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **Google Antigravity** (IDE agent trên Windows)<br>Kiểm toán đa luồng mã nguồn Kotlin/Dart/FastAPI, rà soát chéo `PR #37`, chạy `flutter analyze`/`test`, `git`/`gh` theo dõi GitHub Actions CI và hoàn thiện hồ sơ `submission/`. |
| **Thời gian truy cập** | 12/12/2026 |
| **Câu prompt** | "Kiểm toán và xử lý các lỗi có nguy cơ gây đơ/đứng ứng dụng hoặc treo server trong quá trình thao tác thật, theo dõi CI xanh trên `PR #35`, hợp nhất vào `main`, sau đó rà soát chéo nhánh mở rộng AI của Khang (`feature/24120189-ai-extension` / `PR #37`) và đồng bộ đầy đủ vào báo cáo + nhật ký AI bản nộp `submission/` (`PR #36`)." |
| **Mục đích sử dụng** | Đảm bảo ứng dụng vận hành ổn định trước khi quay demo, kiểm soát chất lượng tích hợp `PR #37` (`Correction Memory` + `Batch OCR`) và đồng bộ trung thực số liệu kiểm chứng cuối (`68/68` BE + `409/409` FE) vào hồ sơ nộp Template 3. |
| **Nội dung AI tạo** | Kiểm toán và khắc phục đồng bộ tại commit `097b124`: bỏ `.with_for_update()` khỏi `GET /groups/{id}`, đổi `upload_my_qr` sang sync `def` + giới hạn đọc `MAX_QR_BYTES + 1`, giải phóng kết nối DB bằng `db.rollback()` trước `dispatch_fcm_post_commit`, cấu hình PG timeout/pool & sửa `idempotency.py`, lọc `visible_bills_clause` ở `list_bills`; thêm timeout `25s` trong `ReceiptMlKitPlugin.kt` & `30s`/`15s` trên `MethodChannel` OCR, khóa double-tap `ImagePicker` QR, `try/finally` cho `AuthController`/`retake()`, `cacheWidth` + `loadingBuilder` giải mã ảnh, tránh sửa controller trong `build()`, hủy timer OTP khi đếm xong và giới hạn fan-out tuần tự. Đạt CI xanh `PR #35` (run `48921012315`: **`68/68` PostgreSQL pytest** + `ruff` sạch + **`341/341` Flutter pass**), hợp nhất `PR #35` (`65e9f53`) vào `main`; tiếp tục rà soát `feature/24120189-ai-extension` chỉ ra 6 điểm cần gia cố (mở PR chạy CI, tránh `$` chặn oan hóa đơn VND, khóa điều kiện vào/ra `Batch OCR`, sửa nháy lỗi `"10."`, biên 53-bit Web `checkedTotalVnd`, kiểm tra biên index `CorrectionMemory.save`) và đối chiếu xác nhận commit `af912c4` trên `PR #37` đã xử lý đủ với CI run `48941481070` (**`409/409` Flutter pass**); cập nhật đồng bộ `report.md` và `ai_usage_report.md` trên `PR #36`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động yêu cầu săn toàn bộ điểm nghẽn có khả năng gây treo/đơ trước khi quay video demo, theo dõi kết quả CI xanh trên `PR #35` trước khi chốt merge vào `main`; trực tiếp rà soát và tinh chỉnh lại nội dung nhật ký AI `submission/` cho chuẩn xác; đồng thời chỉ đạo review chéo nhánh `feature/24120189-ai-extension`, gửi phản hồi cho Khang khắc phục trên `PR #37` và xác nhận cập nhật kết quả kiểm chứng cuối vào `PR #36`. |

### Minh chứng & Nguồn đối chiếu

- [Nhật ký AI nguồn cá nhân](../draft/NguyenLeMinhQuan_ai.md)
- [Báo cáo kiểm thử RP1 (FE)](../../../reports/template3/draft/NguyenLeMinhQuan_report.md)
- [Biên bản kiểm chứng Widget & Repo FE](../../../git_history/template3/fe_widget_verification.md)
- [Bản đồ màn hình & ánh xạ 82 UI](../../../../src/mobile_app/docs/screen-map.md)

## 2.4. Võ Đình Trường — 24120234

**Ngày cập nhật nhật ký cá nhân:** 10/12/2026

### Phiên 01 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 13:08 |
| **Câu prompt** | "Dựa trên `docs/tasks/template3-work-packages.md`, những hạng mục nào của `BE9`–`BE12` đã được vá sẵn trên nhánh `refactor/24120219-pre-template3-cleanup` và mình cần lập lộ trình thế nào để vừa kế thừa sạch vừa hoàn thành đủ 12 Test Cases phụ trách chính?" |
| **Mục đích sử dụng** | Hiểu rõ phạm vi `BE9`–`BE12` và lập kế hoạch kế thừa nhánh nền an toàn. |
| **Nội dung AI tạo** | Gợi ý tách công việc `BE9`–`BE12` thành 2 nhóm: phần đã vá sẵn trên nhánh refactor (22 unit tests, migration `0005`, envelope, QR guard) cần kiểm chứng tích hợp thay vì code lại; phần làm mới (`Dockerfile` auto-migrate, `reset_demo_seed.py`, bộ `>= 30` integration tests Postgres, `restore_drill`). Đề xuất so sánh rủi ro hồi quy giữa nhánh cũ và nhánh kế thừa, kèm bảng 12 TC (`TC-09`..`TC-32`) và cặp rà chéo `BE ↔ DP`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu gợi ý của AI với `docs/tasks/template3-work-packages.md` và `git log`, chọn phương án kế thừa nhánh refactor đã merge lên `main` để không trùng lặp code; rà soát `docker-compose.yml`, `Dockerfile` và chốt thứ tự triển khai `BE9 → BE10 → BE11 → BE12`. |

### Phiên 02 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 13:21 |
| **Câu prompt** | "Sau khi nhánh refactor và `DP9` hợp nhất vào `main`, hãy gợi ý quy trình kiểm chứng thực nghiệm cho `BE9` trên Docker PostgreSQL 16 để kiểm tra vỏ bọc JSON, gửi FCM sau commit, tìm kiếm 4 tầng và thống kê tháng?" |
| **Mục đích sử dụng** | Thiết lập quy trình kiểm chứng thực nghiệm phù hợp cho `BE9` trên môi trường container thật. |
| **Nội dung AI tạo** | Đề xuất 2 hướng kiểm tra (unit test mock vs chạy trên Docker PostgreSQL 16 thật) và gợi ý quy trình 3 bước cho `BE9`: (1) rà 4 cụm endpoint (`notifications`, `transfers/{id}`, `items/search` + `price-history`, `stats/monthly`); (2) dựng `docker compose up -d --build` + chạy tay `alembic upgrade head`; (3) kiểm chứng ca biên `422` (đảo ngày/giá, `month=0000-01`) và lỗi FCM không rollback DB. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn hướng dựng Docker PostgreSQL 16 thật để bắt lỗi serialization và SQL thực tế; kiểm tra các commit mới nhất trên `main` (`61d846e`, `0af8de5`), rà `app/features/notifications/`, `search_stats/` và chuẩn bị chạy dựng container. |

### Phiên 03 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 14:32 |
| **Câu prompt** | "Khi muốn `Dockerfile` tự động chạy `alembic upgrade head` trước `uvicorn`, hãy so sánh cách dùng `ENTRYPOINT` với `CMD` (`sh -c "alembic upgrade head && exec uvicorn ..."`) về mặt truyền tín hiệu `SIGTERM` và khả năng chạy kèm `pytest` trong container?" |
| **Mục đích sử dụng** | Chọn cách cấu hình `Dockerfile` tối ưu cho cả chạy server lẫn chạy test/script vận hành. |
| **Nội dung AI tạo** | So sánh 2 giải pháp: dùng `ENTRYPOINT` (luôn chạy migration trước kể cả khi gọi `docker compose run web pytest`) và dùng `CMD ["sh", "-c", "alembic upgrade head && exec uvicorn ..."]` (linh hoạt override khi chạy `pytest`, `exec` chuyển PID 1 cho `uvicorn` nhận `SIGTERM`). Đồng thời đề xuất bổ sung `COPY scripts ./scripts` sau khi kiểm tra `.dockerignore`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn giải pháp `CMD` kết hợp `exec` và chỉnh sửa `src/backend/Dockerfile` thêm `COPY scripts ./scripts`; giữ lại tầng cài đặt Python cache-friendly rồi chạy `docker compose up -d --build` tại `src/backend/` để kiểm tra log khởi động. |

### Phiên 04 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 14:37 |
| **Câu prompt** | "Vì sao `alembic upgrade head` báo `ModuleNotFoundError: No module named 'psycopg'` dù `DATABASE_URL` dùng `postgresql://`; giữa 3 giải pháp (ghim `sqlalchemy<2.1.0`, cài thêm `psycopg[binary]`, hoặc đổi sang `postgresql+psycopg2://` trong `.env`), điểm mạnh và điểm yếu của từng cách là gì?" |
| **Mục đích sử dụng** | Hiểu cơ chế chọn DBAPI driver của SQLAlchemy 2.1 và chọn giải pháp sửa ít xáo trộn nhất. |
| **Nội dung AI tạo** | Phân tích nguyên nhân gốc do pip kéo `sqlalchemy 2.1.10` (mặc định dùng `psycopg` v3 cho `postgresql://`) và đưa ra 3 phương án kèm ưu/nhược điểm: (1) cài `psycopg[binary]` (tăng kích thước image, dư thừa 2 driver); (2) sửa `.env` sang `postgresql+psycopg2://` (dễ lệch với `.env.example` và CI); (3) ghim `sqlalchemy>=2.0.30,<2.1.0` trong `requirements.txt` (giữ nguyên `.env`, tương thích `psycopg2-binary==2.9.10`). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn phương án 3, cập nhật `src/backend/requirements.txt` (`sqlalchemy>=2.0.30,<2.1.0`), build lại container `web` xác nhận cài `sqlalchemy-2.0.59`, `alembic` nâng cấp sạch `0004 → 0005`, `uvicorn` chạy ổn định và commit `ba8747f` lên `main`. |

### Phiên 05 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 15:03 |
| **Câu prompt** | "Tại sao `DioApiClient` phía Flutter bắt buộc `data` trong JSON envelope phải là object `{...}` thay vì array `[...]`, và cần kiểm tra những điểm nào trên các router `BE9` để bảo đảm khớp hoàn toàn với `RemoteNotificationRepository` và `SearchStatsRepository`?" |
| **Mục đích sử dụng** | Nắm vững nguyên tắc thiết kế envelope `HD01` và rà soát độ khớp hợp đồng API giữa BE và Mobile. |
| **Nội dung AI tạo** | Giải thích logic kiểm tra `payload['data'] is Map<String, dynamic>` trong `dio_api_client.dart` (`INVALID_RESPONSE` nếu trả mảng trần) và gợi ý checklist đối chiếu 6 router (`auth`, `bills`, `groups`, `notifications`, `search_stats`, `settlements`), `app/main.py` (`error_response`), cùng tên field DTO của `/notifications`, `/transfers/{id}`, `/items/search`, `/price-history`, `/stats/monthly`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu từng file `router.py`/`service.py` của BE với `notification_models.dart`, `remote_notification_repository.dart` và `search_stats_repository.dart`, xác nhận mọi list endpoint đều bọc `{"items": ...}` và toàn bộ kiểu dữ liệu (`unit_price_vnd`, `quantity` chuỗi, `unit_groups`) khớp 100%. |

### Phiên 06 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 15:29 |
| **Câu prompt** | "Ý nghĩa của việc kiểm thử thuận nghịch `alembic upgrade head → downgrade -1 → upgrade head` là gì, và Partial Unique Index `uq_active_source_reservation` bảo vệ toàn vẹn sổ nguồn theo cơ chế nào ở mức PostgreSQL?" |
| **Mục đích sử dụng** | Hiểu bản chất bảo toàn dữ liệu ở tầng PostgreSQL 16 và cách kiểm chứng thực tế trên Docker. |
| **Nội dung AI tạo** | Giải thích mục tiêu phát hiện lỗi quên `drop_constraint`/`drop_index` hoặc dữ liệu không tương thích khi rollback migration; giải thích cơ chế Partial Unique Index trên `(obligation_id) WHERE source_status = 'ACTIVE'` bảo đảm giữ chỗ nguyên tử kể cả khi kết thúc đợt chuyển `SETTLED`; gợi ý bộ lệnh `alembic` và câu lệnh `psql` kiểm tra `pg_indexes` và `\d`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chạy trong Docker: `alembic upgrade head` → `alembic downgrade -1` (`0005 → 0004`) → `alembic upgrade head` (`0004 → 0005`) → `alembic current` (`head`), và truy vấn `psql` xác nhận `uq_active_source_reservation` cùng các cột mới trên DB thật. |

### Phiên 07 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 15:37 |
| **Câu prompt** | "Trong Docker Compose, `POSTGRES_USER` và `POSTGRES_DB` tương tác với volume `pgdata` như thế nào, tại sao trong container phải dùng host `@db` thay vì `@localhost`, và cần thiết lập `DEMO_FIXED_OTP` cùng `JWT_SECRET >= 32` bytes ra sao để an toàn?" |
| **Mục đích sử dụng** | Làm chủ cấu hình `.env` an toàn giữa môi trường dev, demo và production. |
| **Nội dung AI tạo** | Giải thích image `postgres:16` chỉ khởi tạo user/DB từ `POSTGRES_*` ở lần đầu khi volume `pgdata` còn trống; phân tích mạng Docker bridge dùng tên service `db:5432` còn máy host dùng `localhost:5432`; gợi ý đồng bộ biến còn thiếu từ `.env.example` và thay `JWT_SECRET` (29 bytes) lên chuẩn `>= 32` bytes, giữ `DEMO_FIXED_OTP` rỗng mặc định. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn giữ nguyên thông số DB khớp volume `pgdata` hiện có, bổ sung 7 biến thiếu (`DEMO_FIXED_OTP`, `SMTP_*`) vào `.env` cục bộ, nâng `JWT_SECRET` lên 46 ký tự để hết `InsecureKeyLengthWarning` và chạy `docker compose up -d` nạp lại cấu hình (không push `.env`). |

### Phiên 08 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 16:04 |
| **Câu prompt** | "Cho gói `BE11`, hãy gợi ý giải pháp kỹ thuật để: (1) che toàn bộ thông tin nhạy cảm qua global logging filter; (2) tự động kiểm chứng `.sha256` & xoay vòng 30 bản backup theo `NFR-12`; và (3) thiết kế `reset_demo_seed.py --reset` nạp dữ liệu tất định dưới 3 giây?" |
| **Mục đích sử dụng** | Thiết kế kiến trúc vận hành `BE11` gọn, an toàn và đạt hiệu năng reset nhanh cho Live Demo. |
| **Nội dung AI tạo** | Đề xuất 3 thành phần: (1) mở rộng `_QR_PATH_RE` trong `redaction.py` và rà `email_adapter.py`/`fcm_adapter.py`; (2) thêm kiểm hash SHA-256 + xoay vòng giữ 30 bản trong `backup_db.{ps1,sh}`, bổ sung 5 bảng & cột `0005` vào `restore_drill.py`; (3) viết khung `reset_demo_seed.py` dùng `TRUNCATE ... RESTART IDENTITY CASCADE` và sinh PNG QR thuần Python bằng `zlib`/`struct` (không cần Pillow). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn lọc và chỉnh sửa lại script cho đúng tên bảng thật trong `app/models.py` (`claim_submissions` thay vì `claim_proposals`, `email_challenges` thay vì `otp_challenges`, thêm `transfer_source_allocations`), xóa import dư `F401`; chạy `ruff check .` (`All checks passed!`), `pytest` (`22 passed`), `reset_demo_seed.py --reset` (`0.513s`) và push nhánh `24120234-BE11-BE12`. |

### Phiên 09 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 16:45 |
| **Câu prompt** | "Khi viết bộ test tích hợp & đồng thời `BE12`, nên chọn kiến trúc DB nào giữa: tạo DB `exma_test` truncate giữa mỗi test, rollback transaction từng test, hay dùng SQLite in-memory; điểm mạnh và điểm yếu của từng giải pháp đối với `ThreadPoolExecutor` + khóa `FOR UPDATE` là gì?" |
| **Mục đích sử dụng** | Chọn mô hình fixture `tests/conftest.py` hỗ trợ đa luồng và đặc tính riêng của PostgreSQL 16. |
| **Nội dung AI tạo** | So sánh ưu/nhược điểm 3 kiến trúc (SQLite không hỗ trợ `FOR UPDATE` và Partial Index; rollback transaction không thấy thay đổi giữa nhiều thread `ThreadPoolExecutor`; DB `exma_test` truncate 20 bảng giữa mỗi ca giữ nguyên DB demo và chạy được đa luồng thật) và gợi ý khung 6 file test phủ `>= 30` ca cho `auth`, `bills`, `groups`, `settlements`, `search_stats`, `notifications`/QR. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn kiến trúc DB `exma_test`, chỉnh `tests/conftest.py` gọi đúng helper `_make_jwt` của `auth/service.py` và tách hẳn bộ assertion `assert_ok_envelope`/`assert_error_envelope` khớp `DioApiClient`; hoàn thiện 31 ca test tích hợp & đa luồng đối chiếu đủ 12 TC phụ trách chính (`TC-09`..`TC-32`). |

### Phiên 10 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 16:50 |
| **Câu prompt** | "Cơ chế Dependency Injection của FastAPI hoạt động thế nào khi test bằng `app.dependency_overrides[get_email_adapter]`, và tại sao kịch bản chặn hủy `2b`/`2c` bắt buộc phải liên kết `TransferItem` qua bảng `TransferSourceAllocation` mới khớp đúng truy vấn SQL?" |
| **Mục đích sử dụng** | Hiểu đúng cơ chế inject dependency của FastAPI và quan hệ khóa ngoại trong mô hình tất toán `HD06`. |
| **Nội dung AI tạo** | Giải thích `Depends(get_email_adapter)` resolve theo reference tại router nên `patch` tên hàm ở `service` không có tác dụng, cần dùng `app.dependency_overrides` kèm dọn `pop`; giải thích truy vấn `2b`/`2c` trong `bills/service.py` join qua `TransferSourceAllocation` và gợi ý các điểm cần chỉnh trong test bị fail. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Sửa 4 điểm lệch trong bộ test (`app.dependency_overrides[get_email_adapter]`, key `allocations`/`submissions`/`received_amount_vnd`, `OTP_MAX_ATTEMPTS` mã `400`, `OTP_EXPIRED`, `TransferSourceAllocation`, từ khóa `co.op` khớp `normalize_text`) và chạy lại `ruff check .` + `pytest -v` trên Docker đạt **53/53 passed** (`19.55s`). |

### Phiên 11 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 17:01 |
| **Câu prompt** | "Khi `pg_restore` 17 nạp dump vào PostgreSQL 16 báo lỗi `SET transaction_timeout = 0;`, có những giải pháp nào để xử lý tương thích phiên bản client/server mà vẫn giữ nguyên cơ chế `ON_ERROR_STOP=1` phát hiện lỗi SQL thật khi diễn tập phục hồi?" |
| **Mục đích sử dụng** | Khắc phục sự cố lệch phiên bản `pg_restore` mà không làm lỏng kiểm tra lỗi phục hồi DB. |
| **Nội dung AI tạo** | Đưa ra 3 gợi ý: (1) bỏ `check=True` trên `pg_restore` (rủi ro bỏ sót lỗi SQL khác); (2) cài `postgresql-client-16` từ PGDG repo (phức tạp Dockerfile); (3) dùng `pg_restore -f -` xuất SQL chuẩn, lọc dòng `SET transaction_timeout` trong Python rồi nạp bằng `psql -v ON_ERROR_STOP=1`. Đồng thời đề xuất mẫu biên bản `be_pytest_verification.md`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn phương án 3 vì vừa đơn giản vừa giữ `ON_ERROR_STOP=1` nghiêm ngặt; thêm `postgresql-client` vào `Dockerfile`, sửa `scripts/restore_drill.py`, chạy thực tế `backup_db.ps1` + `restore_drill.py` đạt **`RESTORE_DRILL_PASSED`** (17 bảng, `ledger_invariant_violations: 0`), lưu log vào `be_pytest_verification.md` và commit `c89e077`. |

### Phiên 12 — Gemini 4 Hydrogen, Medium

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Hydrogen, Medium |
| **Thời gian truy cập** | 05/12/2026 17:12 |
| **Câu prompt** | "Theo yêu cầu sao lưu `NFR-12`, tại sao không lưu tệp `.dump` trong Git mà phải tách lưu cục bộ kết hợp `rclone` off-site, và lệnh `git rm --cached` kết hợp `.gitignore` xử lý các tệp dump đã lỡ track trước đó như thế nào?" |
| **Mục đích sử dụng** | Áp dụng đúng chuẩn quản trị cấu hình và bảo mật dữ liệu sao lưu trên Git. |
| **Nội dung AI tạo** | Giải thích `.dump` là binary chứa dữ liệu nhạy cảm và làm phình repo, chỉ nên lưu đường dẫn local kèm tham số `RcloneRemote` đồng bộ cloud; giải thích `.gitignore` không untrack file đã commit trước đó nên cần `git rm -r --cached`; gợi ý danh sách pattern ignore (`src/backend/backups/`, `*.dump`, `*.dump.sha256`) và nháp PR Description. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn cập nhật `.gitignore` + chạy `git rm -r --cached src/backend/backups`, xóa thư mục `backups` cục bộ để không vướng repo, rà lại PR Description khớp đúng commit thực tế, push `eedbe8f` và mở PR trên trình duyệt GitHub. |

### Phiên 13 — Gemini 4 Neon, High

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Neon, High |
| **Thời gian truy cập** | 05/12/2026 23:36 |
| **Câu prompt** | "Trong CI (`CI=true`/`APP_ENV=test`), hãy so sánh hành vi dùng `pytest.skip` với `pytest.fail` khi PostgreSQL chưa kết nối được, đồng thời gợi ý cách viết regex `_QR_PATH_RE` bao phủ cả đường dẫn `/` (Linux) lẫn `\` (Windows) mà không cắt mất tên key phía trước?" |
| **Mục đích sử dụng** | Xử lý review PR về tính nghiêm ngặt của CI và bảo mật log đa nền tảng. |
| **Nội dung AI tạo** | So sánh `pytest.skip` (nguy cơ CI xanh giả khi DB sập) với `pytest.fail` (chặt chẽ, báo đỏ ngay khi thiếu DB trong CI); gợi ý regex `_QR_PATH_RE` dùng nhóm non-capturing tùy chọn tiền tố ổ đĩa/thư mục kết hợp ký tự phân cách `/` hoặc `\` trước `private_qr` mà không chạm tới `key=`, kèm mẫu test bổ sung và mục log Alembic cho `be_pytest_verification.md`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn áp dụng `pytest.fail` strict trong `conftest.py`, kiểm tra `Dockerfile` xác nhận đã có sẵn `COPY scripts` + auto-migrate từ `ba8747f`, mở rộng test redaction cả Windows/Linux (`18/18` unittest + `ruff` pass), thử nghiệm cờ CI tạm (`d925ba9`) rồi quyết định giữ strict (`328c25e`) chờ PR #22 merge. |

### Phiên 14 — Gemini 4 Neon, High

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Neon, High |
| **Thời gian truy cập** | 10/12/2026 19:04 |
| **Câu prompt** | "Về mặt giao thức mạng, hãy so sánh `SMTP_SSL` (cổng `465`) với `STARTTLS` (cổng `587`), và làm sao thiết kế `SmtpEmailAdapter` cùng `get_email_sender` (`email_adapter.py`, `config.py`) để bật SMTP ở cả `staging` lẫn `production` mà không bị lỗi Pydantic nếu `SMTP_USE_SSL` để trống?" |
| **Mục đích sử dụng** | Khắc phục lỗi gửi OTP trên `staging`/`production` với thiết kế cấu hình linh hoạt, không lỗi runtime. |
| **Nội dung AI tạo** | So sánh `SMTP_SSL` (mã hóa TLS ngay lúc mở socket cổng `465`) với `STARTTLS` (kết nối plain cổng `587`, gọi `ehlo()` → `starttls()` → `ehlo()`); đề xuất mở SMTP cho cả `staging`/`production` khi có `SMTP_HOST`/`SMTP_USER`, kết hợp auto-detect cổng `465` với cờ ghi đè `smtp_use_ssl: Optional[bool]` kèm `field_validator` chuyển `""` về `None`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn thiết kế hybrid (nhận diện cổng `465` khi `SMTP_USE_SSL` trống, hỗ trợ override khi cần), chỉnh sửa `email_adapter.py`, `app/config.py` và `.env.example`; kiểm tra kỹ giữ nguyên logic `OTP_MAX_ATTEMPTS`, `RATE_LIMITED` 60s và TTL 300s. |

### Phiên 15 — Gemini 4 Neon, High

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 4 Neon, High |
| **Thời gian truy cập** | 10/12/2026 19:05 |
| **Câu prompt** | "Để kiểm chứng `SmtpEmailAdapter`, giữa viết unit test giả lập `smtplib` (`TestSmtpEmailAdapter`) và gửi email thật qua SMTP staging server thì mỗi giải pháp có ưu, nhược điểm gì; đồng thời cần ghi nhận trạng thái kiểm chứng `qr_data` như thế nào khi Docker Desktop đang tắt?" |
| **Mục đích sử dụng** | Cân bằng giữa kiểm thử tự động độc lập hạ tầng ngoài và tính trung thực khoa học trong hồ sơ Template 3. |
| **Nội dung AI tạo** | Phân tích ưu/nhược điểm mock `smtplib` (nhanh, xác minh chính xác nhánh `SMTP_SSL` `465`/`STARTTLS` `587`/`1025`, không lộ credential nhưng chưa kiểm kết nối mạng thật) và gợi ý 4 ca test `TestSmtpEmailAdapter`, kèm nguyên tắc tách rõ kết quả đã chạy trên host với phần Docker chờ chạy lại. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Bổ sung `TestSmtpEmailAdapter` vào `tests/test_core_refactor_units.py`, chạy `python -B -m unittest tests/test_core_refactor_units.py` (`22/22` pass trong `1.238s`) và `ruff check .` (`All checks passed!`); cập nhật `VoDinhTruong_report.md` và `VoDinhTruong_ai.md` đúng thực tế, không ghi nhận kết quả Docker `qr_data` khi Docker Desktop đang tắt. |

### Minh chứng & Nguồn đối chiếu

- [Nhật ký AI nguồn cá nhân](../draft/VoDinhTruong_ai.md)
- [Báo cáo kiểm thử RP1 (BE)](../../../reports/template3/draft/VoDinhTruong_report.md)
- [Biên bản kiểm chứng Pytest & Restore Drill BE](../../../git_history/template3/be_pytest_verification.md)
- Mã nguồn & test Backend: `src/backend/app/`, `src/backend/alembic/versions/0001`–`0005`, `src/backend/scripts/`, `src/backend/tests/`.
