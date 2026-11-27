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

Bản **RP1 của Nguyễn Lê Minh Quân (24120219), vai FE**, lập ngày 26/11/2026 và cập nhật **FE8 và thiết kế chi tiết các luồng MVP còn lại (FE3/FE4/FE5/FE7)** cùng **thiết kế mở rộng tiếp thu nhận xét Template 1** ngày 27/11/2026. Phần FE đã cài đặt gồm FE1, FE2, khung mock FE6, adapter RemoteBillRepository và FE8 (thùng rác nháp, khôi phục và hủy có điều kiện). FE8 được kiểm chứng bằng mock/widget test; API server và SQLite khách thật chưa được kiểm chứng tích hợp. Nguồn chuẩn là `docs/tasks/HD01.md`–`HD07.md` và `docs/tasks/template2-work-packages.md`; mã ứng dụng nằm tại `src/mobile_app/`.

**Mốc đối chiếu:** nhánh tài liệu `docs/24120219-rp1-final`, tạo từ baseline `c1ac43c` (ngày 27/11/2026). Mã nguồn đối chiếu gồm baseline này và phần FE8 được tích hợp trên nhánh hiện tại, chưa bao gồm các thay đổi mới hơn trên `origin/main`. Kết quả 112 test (94 ca baseline + 18 ca FE8) và phạm vi kiểm chứng được tổng hợp tại Phụ lục B.1; bảng commit cá nhân nằm tại B.3.

# 1. Bảng đánh giá thành viên {#chuong-1}

Vai trò thành viên theo kế hoạch phân công Template 2; tỷ lệ đóng góp và chữ ký chờ từng thành viên xác nhận.

| MSSV | Họ tên | Vai trò | % đóng góp | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối & Flutter hỗ trợ (DP) | | |
| 24120189 | Nguyễn Phước Khang | AI on-device, OCR và gợi ý (AI) | | |
| 24120219 | Nguyễn Lê Minh Quân | Lập trình Flutter chính (FE) | | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu (BE) | | |

# 2. Mô hình quan niệm {#chuong-2}

**TODO [BE]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** Rà dữ liệu FE dùng: hai version, người hưởng, trạng thái khóa và quyền đọc; EER vẫn do BE bàn giao.

## 2.1. Sơ đồ EER ngữ nghĩa (BE)

**Chờ sơ đồ nguồn chính BE:** `../images/VoDinhTruong/be_eer_conceptual.png`. EER thể hiện thực thể, quan hệ, lực lượng tham gia và ràng buộc ngữ nghĩa; phân biệt với ERD vật lý ở 4.1.1. DP rà ranh giới Khách/Cache; FE và AI rà dữ liệu dùng trên thiết bị.

<!-- BE: chèn ảnh be_eer_conceptual.png sau khi có file; kèm file nguồn và chú giải cardinality. -->

| Nhóm thực thể | Quan hệ và bất biến cần diễn giải | Nguồn |
| --- | --- | --- |
| Tài khoản, challenge email, nhóm, thành viên, lời mời | Chấp nhận lời mời mới tạo thành viên; chủ nhóm không có quyền thay chủ hóa đơn | HD04 |
| Hóa đơn, dòng hàng, phần phân bổ | Một người ứng bằng chủ trong MVP; tổng phân bổ bằng tổng dòng; PERSONAL chỉ chủ hưởng | HD01, HD03 |
| Yêu cầu khai, đề nghị khai phần | Request OPEN/CLOSED; submission PENDING/APPROVED/REJECTED/SUPERSEDED; chờ duyệt chưa tạo nợ | HD03, HD04 |
| Sổ nguồn nghĩa vụ | Chỉ sinh sau xác nhận, không tự nợ; phần bù trừ tách tiền thực nhận | HD06 |
| Đợt tất toán, nguồn giữ chỗ, khoản chuyển, phân bổ nguồn, ghi nhận nhận đủ | Một nguồn chỉ có một giữ chỗ ACTIVE; báo chuyển chưa giảm nợ; nhận đủ khấu trừ đúng một lần | HD06 |
| Hồ sơ nhận tiền, thông báo | QR private theo quyền; thông báo không thay trạng thái nghiệp vụ | HD04, HD06 |
| Kho khách, cache tài khoản, ảnh hóa đơn, dữ liệu AI | Namespace độc lập, ảnh giữ cục bộ; OCR và gợi ý không tự xác nhận | HD02, HD05, HD07 |

# 3. Thiết kế kiến trúc {#chuong-3}

**C4 Model là chuẩn tham khảo theo mẫu Template 2.** Nhóm chọn Cây phân rã dọc + C4 Level 1–3 và bảng Design Patterns để trình bày. Bốn service trong Proposal được ánh xạ thành bốn module logic trong **một Modular Monolith FastAPI**, dùng chung PostgreSQL; không mặc định có bốn dịch vụ triển khai độc lập.

| Proposal | Module FastAPI | Trách nhiệm | Nguồn |
| --- | --- | --- | --- |
| Expense Service | `expense` | Hóa đơn, dòng, phân bổ, tra cứu và thống kê | HD03, HD07 |
| Group Service | `group` | Nhóm, lời mời, khai và duyệt phần | HD04 |
| Settlement Service | `settlement` | Ledger, giữ chỗ, bù trừ, khoản chuyển, nhận đủ, hồ sơ QR | HD06 |
| Notification Service | `notification` | Thông báo lưu DB và adapter FCM sau commit | HD06 |

Auth/OTP và phân quyền là năng lực dùng chung. BE bổ sung sơ đồ phụ thuộc module, ranh giới transaction và cấu hình triển khai Docker/HTTPS; không suy ra kiến trúc từ tên service.

## 3.1. Cây phân rã dọc (DP)

**TODO [DP]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** Cây phân rã cần giữ ranh giới guest_* / account_read_cache và demo hiện tại.

**Chờ DP:** `dp_vertical_decomposition.png`. Từ hệ thống → Flutter/FastAPI/PostgreSQL → bốn module nghiệp vụ → các thành phần; tách kho khách, cache đọc tài khoản và AI on-device. Ghi chủ sở hữu và đường truy vết sang 3.2, 4 và Phụ lục A.

## 3.2. C4 Model

### 3.2.1. C4 L1 Context (DP)

**TODO [DP]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** Actor khách khác tài khoản mất mạng; FE không suy quyền từ việc có route.

**Chờ DP:** `dp_c4_l1_context.png`. Actor Khách, chủ hóa đơn, thành viên/chủ nhóm, bên trả/nhận; hệ thống ExMa, email, FCM và ứng dụng ngân hàng bên ngoài. ExMa không giữ/chuyển tiền; ngân hàng không tự xác nhận giao dịch cho ExMa.

### 3.2.2. C4 L2 Container (DP)

**TODO [DP]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** FE chạy src/mobile_app/; ảnh hóa đơn cục bộ, QR private cần API có quyền.

**Chờ DP:** `dp_c4_l2_container.png`. Flutter Android 8+, SQLite/ảnh cục bộ, FastAPI, PostgreSQL, QR private và adapter email/FCM. Ghi REST HTTPS/JWT, dữ liệu cấu trúc đồng bộ và ranh giới mạng. Bổ sung môi trường dev/staging/production, secret ngoài repo, sao lưu ngoài máy chủ.

### 3.2.3. C4 L3 Backend (BE)

**TODO [BE]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** GET /bills dùng data.items theo HD03 mục 4.4 và RemoteBillRepository; FE dùng chung core/network/api_error.dart với DP2.

**Chờ BE:** `be_c4_l3_backend.png`. Router → xác thực/quyền → service nghiệp vụ → repository/transaction PostgreSQL; idempotency, hai version, ledger và khóa cấp đợt. Gửi email/FCM sau transaction; ghi cách xử lý lỗi gửi và tải lại trạng thái.

### 3.2.4. C4 Level 3 — Ứng dụng Flutter `src/mobile_app/` (FE + DP)

![C4 Level 3 — Các thành phần ứng dụng Flutter](../images/NguyenLeMinhQuan/fe_c4_l3_flutter.png)

Ranh giới container là ứng dụng Flutter; các thành phần dưới đây chạy cùng tiến trình, không phải microservice. Sơ đồ nguồn: [fe_c4_l3_flutter.mmd](../images/NguyenLeMinhQuan/fe_c4_l3_flutter.mmd). Đường liền thể hiện các thành phần và quan hệ đã triển khai trên bản tích hợp hiện tại, gồm RemoteBillRepository → ApiClient. Đường nét đứt thể hiện kho SQLite khách DP4 và kết nối server thật chưa được kiểm chứng tích hợp. Việc chọn remote chỉ áp dụng cho phiên tài khoản không ở chế độ demo. Bảng sau mô tả trách nhiệm và đường dẫn của từng thành phần.

| Tầng / thành phần | Đường dẫn thực tế tính từ `src/mobile_app/lib/` | Trách nhiệm và quan hệ |
| --- | --- | --- |
| Presentation hóa đơn | `features/bills/presentation/bill_vault_screen.dart`, `bill_editor_screen.dart`, `bill_item_dialog.dart`, `bill_detail_screen.dart`, `bill_trash_screen.dart`, `bill_cancel_screen.dart` | Kho/bộ lọc; ba bước thông tin → dòng/phần hưởng → xem lại; dialog sửa món; chi tiết khóa sửa sau CONFIRMED. Widget đọc provider, không gọi Dio trực tiếp. FE8 có thùng rác, bỏ/khôi phục nháp, xem trước/chặn/hủy có điều kiện và audit hủy (mock/remote adapter; server và SQLite khách thật chưa tích hợp). |
| Presentation OCR | `features/ocr/presentation/ocr_scan_screen.dart`, `ocr_review_screen.dart`, `ocr_edit_line_screen.dart` | Chọn ảnh, hiển thị lỗi/quyền, rà tổng và sửa dòng. Scan thay nội dung bằng review trong cùng route; sửa dòng dùng MaterialPageRoute. |
| State hóa đơn | `features/bills/application/bill_editor_controller.dart`, `bill_cancel_controller.dart`, `bill_providers.dart` | `billEditorProvider` là ChangeNotifierProvider.autoDispose.family; inject BillRepository, phiên, người và nhóm. `billRepositoryProvider` chọn remote cho phiên authenticated khi demoModeProvider=false; các chế độ khác dùng repository được inject rõ ràng. `billListProvider`, `billTrashListProvider` và `billDetailProvider` giữ trạng thái đọc bất đồng bộ; `billCancelProvider` inject BillCancelController. FE8 giữ key/version khi timeout, xóa pending và tải lại preview/dữ liệu khi VERSION_CONFLICT. |
| State OCR | `features/ocr/application/ocr_review_controller.dart`, `ocr_providers.dart` | `OcrReviewController` sao chép danh sách nguồn, tính lại tổng, xác thực từng dòng và trả danh sách để FE2 nối vào nháp. Instance `review` do OcrScanScreen quản lý và dispose. Các provider OCR inject engine/parser/picker. |
| Core điều hướng / phiên | `app/router.dart`, `core/session/session_state.dart` | GoRouter gọi `guardRoute`; `billRouterProvider` watch phiên để dựng lại router và dispose router cũ. SessionNotifier quản lý unauthenticated/guestOffline/authenticated, JWT qua TokenStore và namespace. Store mặc định mới là InMemoryTokenStore; secure storage chờ DP3. |
| Core mạng / lỗi | `core/network/api_client.dart`, `dio_api_client.dart`, `network_providers.dart`, `api_error.dart`, `api_response.dart` | `apiClientProvider` inject DioApiClient, token và AppConfig. Client gắn JWT, parse data/meta và lỗi; 401 gọi logout; timeout ghi ném NetworkUncertainException. FE dùng chung ApiError/NetworkUncertainException của DP2. |
| Data đã triển khai | `features/bills/domain/bill_repository.dart`, `features/bills/data/remote_bill_repository.dart`, `features/bills/data/mock_bill_repository.dart` | Interface 9 thao tác; RemoteBillRepository gọi ApiClient dùng chung DP2 qua remoteBillRepositoryProvider. Provider tự chọn remote cho tài khoản không demo. `main.dart` vẫn override mock, phiên An và demoModeProvider=true để chạy demo. |
| Data khách DP4 | `LocalGuestSqliteRepository` là điểm cắm theo HD02 | Repository SQLite khách, cache tài khoản và lưu bền offline thuộc DP4; chưa có implementation trên baseline này. |
| Domain dùng chung | `core/domain/bill_splitter.dart`, `shared/exact_quantity.dart`, `shared/data_envelope.dart`, `shared/vnd_format.dart` | Chia nguyên VND; tính số lượng chính xác; envelope giữ fetchedAt/stale flag; định dạng tiền. DTO và input nằm trong `features/bills/domain/`. |
| AI Hooks | `features/ocr/domain/ocr_contracts.dart`, `features/smart_ai/domain/ocr.dart`, `features/smart_ai/domain/suggestions.dart` | Contracts OcrEngine/ReceiptParser và DTO OCR; smart_ai/ocr.dart re-export. CategoryClassifier/BeneficiarySuggester dùng cho nhập tay và điểm tích hợp OCR; mặc định là stub/fixture, chưa có ML Kit thật. |

Luồng tài khoản không demo: người dùng → màn FE → provider/controller → BillRepository → RemoteBillRepository → ApiClient/DioApiClient → API. Adapter chuyển DTO, query, payload và key; không tự retry hoặc bọc lại exception. Luồng demo dùng MockBillRepository do main.dart inject. Luồng OCR: picker → OcrEngine → ReceiptParser (MockOcrService qua hai provider) → OcrReviewController → người dùng rà/sửa và áp dụng → BillEditorController.appendOcrItems. Server thật và SQLite khách là các bước tích hợp riêng.

**Ánh xạ 9 thao tác repository với HD03.** Các path dưới đây tương đối với base URL `/api/v1`; interface và adapter remote đều đã có trên main. Theo HD03 mục 4.4, GET /bills trả danh sách tại `data.items`; từng phần tử giữ đầy đủ cấu trúc DTO, kể cả trường nullable. Danh sách rỗng là `data.items: []`. `meta.server_time` được ánh xạ thành fetchedAt; dữ liệu remote có isFromStaleCache=false.

| Phương thức BillRepository | HTTP / path | Dữ liệu cần giữ |
| --- | --- | --- |
| listBills | GET `/bills` | query lọc; data.items; meta.server_time |
| getBillDetail | GET `/bills/{id}` | DTO chi tiết; fetchedAt; stale=false cho remote |
| createDraft | POST `/bills` | input snapshot; Idempotency-Key |
| updateDraft | PUT `/bills/{id}` | expected_version; snapshot; cùng key khi thử lại |
| confirmBill | POST `/bills/{id}/confirm` | expected_version + key |
| trashDraft | POST `/bills/{id}/trash` | expected_version + key; giữ ID |
| restoreDraft | POST `/bills/{id}/restore` | expected_version + key; giữ ID |
| getCancelPreview | GET `/bills/{id}/cancel-preview` | quyền, lý do chặn, ảnh hưởng |
| cancelBill | POST `/bills/{id}/cancel` | reason + expected_version + key |

> **[Ghi chú rà soát chéo — FE]:** Repository re-export `core/network/api_error.dart`, dùng cùng kiểu lỗi với DP2; không tạo class lỗi trùng. RemoteBillRepository đọc `response.data['items']` cho GET /bills, khớp HD03 mục 4.4 và các test FakeApiClient. Phản hồi server thật chưa được kiểm chứng tích hợp.

### 3.2.5. C4 L3 AI On-Device (AI)

**TODO [AI]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** Hai interface cần bàn giao: features/ocr/domain/ocr_contracts.dart và features/smart_ai/domain/suggestions.dart; smart_ai/domain/ocr.dart chỉ re-export.

**Chờ AI:** `ai_c4_l3_pipeline.png`. ImagePicker → ML Kit `OcrEngine` → `ReceiptParser` → `CategoryClassifier`/`BeneficiarySuggester` → FE rà/sửa → nháp. AI4/AI5 dùng cả nhập tay và OCR; không gọi OCR cloud/LLM; không điền 0 giả vào trường thiếu.

## 3.3. Điểm đặc biệt & Design Patterns

### 3.3.1. Repository + Provider Injection và ranh giới dữ liệu

FE phụ thuộc `BillRepository`, không phụ thuộc transport cụ thể. `remoteBillRepositoryProvider` tạo RemoteBillRepository từ apiClientProvider. `billRepositoryProvider` chỉ chọn remote khi session.mode=authenticated và demoModeProvider=false; guest, unauthenticated và demo yêu cầu inject repository rõ ràng. `main.dart` inject MockBillRepository và gắn nhãn demo. Test provider kiểm tra chế độ khách/chưa đăng nhập không khởi tạo account client, override mock vẫn hoạt động và chuyển từ tài khoản sang khách/đăng xuất không tái sử dụng remote. Namespace trong SessionState là `user:<id>` cho tài khoản, `guest:local` cho khách; dữ liệu guest_* độc lập account_read_cache (GT-04, HT-02).

Trên main, SessionNotifier.logout xóa token và reset phiên, không đụng bảng khách; TokenStore còn in-memory. DP3/DP4 chịu trách nhiệm thay token store, triển khai cache theo user, invalidate state khi đổi người và xóa cache ngoài quyền. Test guard và mock chứng minh hành vi phía client trong phạm vi fixture, chưa chứng minh logout/restart với SQLite thật. Stub AI nhận scopeNamespace và allowedParticipantIds để implementation sau không đọc lịch sử hay đề xuất người ngoài phạm vi.

### 3.3.2. Immutable Request Snapshot và Idempotency-Key — UI-60

`BillEditorController.submit` deep-copy input qua JSON vào `_saveSnapshot`, giữ `_saveVersion`, sinh `saveKey` UUIDv4 trước request. Xác nhận là thao tác kế tiếp có `confirmKey` và `_confirmVersion` riêng. Khi gặp NetworkUncertainException hoặc IDEMPOTENCY_IN_PROGRESS, controller giữ payload/version/key; `locked` ngăn sửa, màn UI-60 dùng PopScope(canPop=false) và nút Kiểm tra trạng thái. Nhờ snapshot, sửa state UI không làm payload của lần retry khác payload ban đầu.

`checkStatus` có hai nhánh thực tế. Nếu đang chờ confirm, GET chi tiết online: CONFIRMED thì dùng kết quả; DRAFT thì gửi lại confirm với key/version cũ; trạng thái khác báo tải lại. Nếu chưa biết kết quả save/create, gọi `_sendSave` với snapshot và key cũ vì có thể chưa có ID để GET; sau khi save rõ kết quả mới tạo thao tác confirm tiếp theo. Cache stale bị từ chối làm bằng chứng đối soát. DioApiClient không tự retry timeout; nó giữ effectiveKey trong exception, còn controller quyết định lúc kiểm tra/thử lại.

Đây là bảo vệ client trong phiên đang chạy. Pending snapshot hiện giữ trong bộ nhớ của controller; khả năng khôi phục qua restart chưa được kiểm chứng. Cơ chế server `idempotency_records` (hash, unique actor/method/path/key, snapshot 2xx, retention ≥7 ngày) vẫn thuộc BE, chưa được chứng minh bởi test widget/mock.

### 3.3.3. Số học VND nguyên chính xác và phân đồng dư — BR-02, GT-07

`ExactQuantity` biểu diễn số lượng thành BigInt theo đơn vị 1/10000. Phép nhân đơn giá chỉ hợp lệ khi tích chia hết cho 10000 và không vượt int64; không dùng double rồi làm tròn tiền. Ví dụ `0.33 × 10.000 = 3.300đ` hợp lệ; `0.3333 × 10.001` có phần lẻ VND nên bị chặn. Giá âm, số lượng không dương hoặc quá bốn số lẻ đều không được lưu.

`splitAmountVnd` chuẩn hóa ID ASCII chữ thường, chặn trùng, sort bằng String.compareTo. Với tổng T, n người: q=T~/n, r=T%n; r ID đầu nhận q+1, các ID sau nhận q. Tổng phân bổ luôn bằng T. Tiền dư phụ thuộc ID, không phụ thuộc tên, thứ tự bấm hay người ứng. Tài khoản dùng UUID theo HD01, khách dùng ID ASCII ổn định. Chủ vẫn có phần hưởng phục vụ thống kê nhưng không tạo nghĩa vụ tự nợ theo HD03. Mock/preview đã dùng thuật toán này; sự tương đương với server và kho SQLite thật còn cần tích hợp BE3/DP4.

### 3.3.4. Vùng làm việc OCR cách ly — HT-01

OcrReviewController giữ `source` và bản sao danh sách `_items`; update/remove tạo danh sách mới. UI-09 hiển thị tổng in, tổng dòng và trị tuyệt đối chênh lệch; UI-10 sửa tên/đơn vị/số lượng/giá/phân loại. Trường thiếu giữ null và hiển thị dấu thiếu, không điền 0 giả. `canApply` đòi có dòng và mọi dòng hợp lệ, hết needsReview, thành tiền khớp phép nhân chính xác.

Chỉ nút Đưa vào nháp & gán người hưởng trả List<BillItemInput> cho editor. `appendOcrItems` nối dòng vào cuối, giữ dòng cũ và chuyển sang bước gán; PERSONAL chỉ owner, phạm vi khác để tập người hưởng rỗng chờ chọn. Không gọi create/update/confirm trong scan/review. Hủy hoặc back bỏ vùng OCR, giữ nguyên nháp gốc và các lựa chọn tay. Không tạo dòng bù lệch. **Chênh tổng in không tự nó khóa canApply** nếu các dòng còn lại đều đã hợp lệ: cảnh báo tiếp tục hiện, người dùng quyết định áp dụng dữ liệu đã rà. Việc áp dụng không yêu cầu tự tạo thêm dòng để cân bằng tổng in.

### 3.3.5. Các pattern liên quan chờ chủ trì hoàn thiện

| Pattern | Phần đã thấy / giới hạn | Chủ trì phần còn lại |
| --- | --- | --- |
| Adapter / Strategy | ApiClient, OCR engine/parser/picker và AI suggestion có interface thay thế; OCR mặc định fixture | TODO [AI/DP]: ML Kit và platform thật |
| Optimistic concurrency | DTO giữ version/content_version; FE gửi expected_version; mock test chống ghi đè | TODO [BE]: transaction, content_version trong khai/duyệt |
| Transaction / Unit of Work | Khung HD01/HD03/HD06, không suy từ mock | TODO [BE]: migration và DB concurrency |
| State machine / khóa DB | CONFIRMED khóa editor phía FE; source_status ACTIVE theo hợp đồng | TODO [BE]: khóa cấp đợt, ledger, receipt |
| Cache-aside / namespace | DataEnvelope có stale/fetchedAt; session có namespace | TODO [DP]: SQLite, cache và invalidation |

## 3.4. Ngưỡng NFR nhóm chọn áp dụng

Nguồn: Template 1 mục **4.5.3** và quyết định nhóm tại `docs/tasks/template2-work-packages.md` mục 1. Đây là **mục tiêu**, chưa phải số đo đã đạt.

| NFR | Bộ mẫu / cách đo | Ngưỡng áp dụng | Kết quả và minh chứng |
| --- | --- | --- | --- |
| NFR-08 | Android 8+, RAM 3GB; 30 ảnh rõ/nghiêng/thiếu dòng; từ chọn ảnh đến màn rà; tra cứu 1.000 dòng cùng máy | OCR p95 ≤ 8 giây; tìm kiếm p95 ≤ 1 giây; tác vụ dài có trạng thái xử lý | Chờ AI/DP/BE ghi thiết bị, cấu hình, log |
| NFR-10 | 30 ảnh có ground truth; 50 truy vấn có/không dấu, khoảng trắng và tên gần | ≥90% trường tên/giá/số lượng đúng trên ảnh rõ trước rà; ≥90% truy vấn tương đương đúng trong top 5 | Chờ tập mẫu, đáp án và kết quả; tách mẫu không đọc được |
| NFR-12 | Sao lưu ngoài máy chủ và phục hồi môi trường thử; so bản ghi/tổng ledger | RPO ≤24 giờ; RTO ≤4 giờ; giữ 30 bản hằng ngày | Chờ BE/DP log backup và restore |

# 4. Thiết kế dữ liệu {#chuong-4}

**TODO [BE/DP/AI]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** Giữ nguyên khung dữ liệu; không coi bảng thiết kế là migration đã triển khai. Client đọc version/content_version; không tự dựng ledger.

## 4.1. Sơ đồ dữ liệu

### 4.1.1. PostgreSQL ERD (BE)

**Chờ BE:** `be_erd_postgresql.png` và file nguồn. Thể hiện PK/FK, nullability, CHECK, UNIQUE, index và hành vi xóa; đối chiếu năm nhóm bảng ở 4.2.2. Schema dưới đây là thiết kế cần hiện thực bằng migration, chưa phải xác nhận backend đã tồn tại.

### 4.1.2. SQLite Khách & Cache tài khoản — HT-02, GT-08 (DP)

**Chờ DP:** `dp_erd_sqlite.png`. Kho `guest_*` là dữ liệu ghi offline độc lập; `account_read_cache` chỉ cache đọc theo `user:<id>`, chính sách stale theo HD02; `local_bill_images` giữ đường dẫn ảnh theo `(scope_namespace, bill_id)`. Không đồng bộ ảnh hóa đơn lên server, không tự trộn kho khách khi đăng nhập, không trả cache ngoài quyền.

## 4.2. Đặc tả dữ liệu

### 4.2.1. Quy ước kiểu dữ liệu

| Kiểu | PostgreSQL | SQLite / JSON / Dart | Quy tắc |
| --- | --- | --- | --- |
| ID | `VARCHAR(36) COLLATE "C"`, UUIDv7 chữ thường | TEXT / string / String; guest ID ASCII ổn định | Thứ tự chia đồng dư theo ASCII; không dùng tên hiển thị |
| Tiền VND | BIGINT | INTEGER / integer / int 64-bit | Hậu tố `_vnd`; không float/double; số âm chỉ ở số dư ròng |
| Số lượng | NUMERIC(12,4) | TEXT / chuỗi thập phân / Decimal | Dương, tối đa 4 số lẻ; tích đơn giá phải nguyên VND |
| Ngày mua | DATE | TEXT `YYYY-MM-DD` | Không múi giờ; dùng lọc và thống kê |
| Thời điểm | TIMESTAMPTZ | ISO-8601 UTC kết thúc Z | Không nhầm DATE với timestamp |
| Phiên bản | INTEGER NOT NULL DEFAULT 1 | INTEGER / int | version mọi lần ghi; content_version chỉ đổi nội dung/phạm vi |

### 4.2.2. Khung đặc tả năm nhóm bảng PostgreSQL (BE)

Tên chuẩn `claim_submissions` / `payment_receipts` theo HD01 v1.0.1; `claim_proposals` / `receipt_confirmations` ở bản v1.0 là cùng thực thể, không tạo thêm bảng song song. URL `/claim-proposals/{proposal_id}/review` vẫn ánh xạ tới submission. `scope_type` ở mô hình quan niệm ánh xạ trường `scope` của API/bảng dưới đây.

| Nhóm | Bảng / trường cốt lõi | Ràng buộc và phần BE cần hoàn thiện |
| --- | --- | --- |
| 1. Tài khoản & nhóm | `users`, `email_challenges`, `groups`, `group_members`, `group_invitations` | Email duy nhất; mật khẩu băm; OTP 6 số/300s/5 lần/60s; unique thành viên; quyền HD04. BE chốt tên vật lý bảng auth/lời mời và đầy đủ cột/FK/index trong RP1 |
| 2. Hóa đơn & khai phần | `bills` (`version`, `content_version`), `bill_items`, `item_allocations`, `claim_requests`, `claim_submissions` | Submission PENDING/APPROVED/REJECTED/SUPERSEDED, snapshot `bill_content_version`; sửa nội dung/bỏ nháp đóng request và vô hiệu pending nguyên tử; đóng tay vẫn được duyệt pending hiện hành |
| 3. Sổ nguồn | `obligation_ledger` | original − paid_settled − netted_settled = remaining ≥0; không tự nợ; OPEN/RESERVED/SETTLED/VOIDED; sinh sau confirm |
| 4. Tất toán & nhận đủ | `settlement_batches`, `settlement_batch_sources` (`source_status`), `transfer_items`, `transfer_source_allocations`, `payment_receipts` | `uq_active_source_reservation` UNIQUE(obligation_id) WHERE source_status='ACTIVE'; receipt UNIQUE(transfer_id); allocations tổng bằng khoản chuyển; khấu trừ ngay, khóa batch trước transfer/ledger |
| 5. Hồ sơ nhận tiền & hạ tầng | `payment_profiles`, `notifications`, `idempotency_records` | QR private không public URL; thông báo sau commit; idempotency UNIQUE(actor_user_id,http_method,request_path,idempotency_key), SHA-256, snapshot 2xx, expires_at ≥7 ngày |

Mỗi bảng trong RP1 cần: mục đích; cột/kiểu/độ dài; PK/FK; NULL/default; CHECK/UNIQUE/index; nguồn FR/UC; migration và test. Ràng buộc tổng liên bảng thực thi trong transaction, không giả lập bằng CHECK chỉ đọc một dòng.

**Bảng mẫu đầy đủ — `bills` (thiết kế BE3, đối chiếu HD01/HD03):**

| Cột | Kiểu PostgreSQL | NULL / mặc định | Khóa, kiểm tra, ý nghĩa |
| --- | --- | --- | --- |
| id | VARCHAR(36) COLLATE "C" | NOT NULL | PK; UUIDv7 chữ thường |
| owner_id | VARCHAR(36) COLLATE "C" | NOT NULL | FK users.id; chủ có quyền soạn/hủy |
| payer_id | VARCHAR(36) COLLATE "C" | NOT NULL | FK users.id; CHECK payer_id = owner_id trong MVP |
| scope | VARCHAR(16) | NOT NULL | CHECK PERSONAL/DIRECT/GROUP |
| group_id | VARCHAR(36) COLLATE "C" | NULL | FK groups.id; GROUP bắt buộc có, PERSONAL/DIRECT bắt buộc NULL |
| title | TEXT | NOT NULL | Tên sau trim không rỗng; BE chốt độ dài validation |
| merchant_name | TEXT | NULL | Nơi mua, không dùng làm ID |
| purchase_date | DATE | NOT NULL | Ngày dùng tra cứu/thống kê |
| total_amount_vnd | BIGINT | NOT NULL DEFAULT 0 | CHECK ≥0; bằng tổng thành tiền các dòng trong transaction |
| status | VARCHAR(16) | NOT NULL DEFAULT 'DRAFT' | CHECK DRAFT/TRASHED/CONFIRMED/CANCELLED |
| claim_status | VARCHAR(16) | NOT NULL DEFAULT 'NONE' | CHECK NONE/COLLECTING/CLOSED; đồng bộ vòng đời request |
| version | INTEGER | NOT NULL DEFAULT 1 | CHECK ≥1; so expected_version và tăng mỗi lần ghi |
| content_version | INTEGER | NOT NULL DEFAULT 1 | CHECK ≥1; chỉ tăng khi đổi dòng/phạm vi |
| created_at | TIMESTAMPTZ | NOT NULL DEFAULT now() | Thời điểm tạo |
| updated_at | TIMESTAMPTZ | NOT NULL DEFAULT now() | Thiết kế dấu vết cập nhật, BE chốt migration |
| confirmed_at | TIMESTAMPTZ | NULL | Ghi khi xác nhận, giữ lịch sử khi hủy |
| trashed_at | TIMESTAMPTZ | NULL | Thiết kế dấu vết bỏ nháp, BE chốt migration |
| cancel_reason | TEXT | NULL | Bắt buộc không rỗng khi CANCELLED |
| cancelled_by | VARCHAR(36) COLLATE "C" | NULL | FK users.id; chủ hủy |
| cancelled_at | TIMESTAMPTZ | NULL | Thời điểm hủy nguyên tử |

CHECK phạm vi: `(scope = 'GROUP' AND group_id IS NOT NULL) OR (scope IN ('PERSONAL','DIRECT') AND group_id IS NULL)`. FK không cascade xóa lịch sử tài chính; BE chốt RESTRICT/soft delete theo nghiệp vụ. Index đề xuất `(owner_id, status, purchase_date)` và `(group_id, status)`; BE kiểm chứng bằng truy vấn và migration. `group_name`, `items`, `participant_summaries`, `obligations`, `payment_status`, `active_settlement_batch_id` trong response là dữ liệu join/tổng hợp, không tự coi là cột của bills.

### 4.2.3. Khung bảng SQLite cục bộ (DP)

| Bảng | Khóa / dữ liệu | Bất biến / kiểm chứng |
| --- | --- | --- |
| guest_bills, guest_bill_items, guest_item_allocations | ID ASCII bền vững, tiền nguyên VND, quantity TEXT, hai version | Chia đồng dư khớp server; nháp/thùng rác/khôi phục offline |
| guest_participants | ID và nhãn người hưởng cục bộ | Không suy thành tài khoản/nhóm máy chủ |
| account_read_cache | user_id, entity_type, entity_id, payload_json, version, fetched_at; namespace user | Chính sách stale/đồng bộ và quyền HD02; không ghi nghiệp vụ server khi offline |
| local_bill_images | UNIQUE(scope_namespace,bill_id), local_file_path | Ảnh tại máy GT-08; đổi tài khoản không đọc lẫn |

**Chờ DP:** chốt toàn bộ cột, khóa ngoại, transaction, migration SQLite, chính sách hết hạn/làm mới cache theo HD02 và ca restart/logout/đổi user. JWT thuộc secure storage, không lưu rõ trong cache. Bảng trên là khung đặc tả, không xác nhận đã có implementation.

### 4.2.4. Tệp JSON cấu trúc (AI)

**Từ điển phân loại AI4:** dự kiến `src/mobile_app/assets/config/category_keywords.json`. Ví dụ thiết kế định dạng tệp, AI cần chốt loader/test; category_code phải thuộc HD01, chuẩn hóa từ khóa theo HD07, giữ lựa chọn người dùng sửa tay.

```json
{
  "schema_version": "1.0.0",
  "default_category_code": "UNCATEGORIZED",
  "rules": [
    {"category_code": "FOOD_DRINK", "keywords": ["pizza", "mi", "nuoc"], "priority": 10},
    {"category_code": "TRANSPORT", "keywords": ["taxi", "xe buyt"], "priority": 20}
  ]
}
```

**Đầu ra OCR HD05:** DTO cục bộ, không có HTTP envelope. schema_version, status và review_reasons theo HD05; thiếu dữ liệu giữ null, không dùng 0 giả. Ví dụ thiếu đơn giá nên phải rà; AI bổ sung fixture và test parser để chứng minh kết quả thực.

```json
{
  "schema_version": "1.0.0",
  "status": "PARTIAL_REVIEW_REQUIRED",
  "merchant_guess": "Quán Nhà",
  "purchase_date_guess": "2026-11-07",
  "printed_total_vnd": null,
  "computed_total_vnd": 0,
  "discrepancy_vnd": null,
  "items": [
    {
      "name": "Nước",
      "unit": "ly",
      "quantity": "3",
      "unit_price_vnd": null,
      "line_total_vnd": null,
      "suggested_category_code": "FOOD_DRINK",
      "needs_review": true,
      "review_reasons": ["MISSING_UNIT_PRICE"],
      "raw_line": "Nuoc 3 ly [gia mo]"
    }
  ]
}
```

# 5. Thiết kế giao diện người dùng {#chuong-5}

## 5.1. Quy chuẩn giao diện & Định dạng hiển thị

Nguồn hiện thực là `src/mobile_app/lib/app/theme.dart`, `features/bills/presentation/bill_widgets.dart` và `shared/vnd_format.dart`. Hệ thống dùng Material 3, nhãn tiếng Việt và thao tác cuối màn thống nhất; ý nghĩa trạng thái thể hiện bằng chữ bên cạnh màu/biểu tượng.

| Thành phần | Quy chuẩn đang có | Ý nghĩa sử dụng |
| --- | --- | --- |
| Nền / AppBar | `#FAF9F0`, tiêu đề canh trái | Nền cream, phân biệt với thẻ thông tin |
| Nút chính | `#4A582C`, chữ trắng, cao tối thiểu 52 logical px, StadiumBorder | Thao tác tiếp tục, lưu, xác nhận; busy thì khóa nút |
| Điểm nhấn | `#ECF2C4` | Avatar, vùng chú ý/chênh lệch; thêm nhãn để không phụ thuộc màu |
| Thẻ | Trắng, radius 18 logical px (quy ước mẫu 18px), viền `#E2E5D8`, elevation 0 | Nhóm thông tin hóa đơn/dòng hàng |
| Input / nút phụ | Input trắng, radius 16, padding 16; nút viền cao tối thiểu 48 | Nhãn trường rõ và hành động phụ nhất quán |
| Chữ | headlineSmall 26/w700; titleLarge 22/w700; bodyLarge 16, height 1.45 | Phân cấp nội dung, không áp các cỡ này cho mọi Text mặc định |
| Tiền | Số nguyên, phân nhóm dấu chấm và hậu tố đ qua formatVnd | Ví dụ 100.000đ; không hiển thị phần thập phân tiền |
| Ngày / số lượng | Ngày mua YYYY-MM-DD; số lượng là chuỗi thập phân chính xác | Không nhầm ngày nghiệp vụ với timestamp UTC; không đổi quantity thành float |

Editor dùng ba bước có nhãn: thông tin → dòng hàng và người hưởng → xem lại/xác nhận. Trước chốt phải nhìn thấy tổng, phần từng người và các lỗi cần sửa; người ứng khóa theo chủ trong MVP. Lưu nháp khác xác nhận: snackbar báo đã lưu nháp; chỉ kết quả confirm thành công mới chuyển tới chi tiết đã xác nhận. Tên nhóm/người là nhãn, ID là căn cứ chia dư.

`core/widgets/offline_banner.dart` có OfflineBanner với biểu tượng cloud_off và thông báo dữ liệu cục bộ. Đây là thành phần chung sẵn có; kho FE2 hiện tự hiện dòng “Ngoại tuyến — dữ liệu lưu có thể đã cũ” khi envelope stale, không gọi OfflineBanner trực tiếp. Quy chuẩn tích hợp yêu cầu báo rõ mất mạng/stale ở nơi đang đọc cache. Có banner không đồng nghĩa đã có account cache hay guest SQLite; tài khoản mất mạng không tự đổi thành khách.

## 5.2. Sơ đồ điều hướng (Screen Flow & GoRouter)

![Sơ đồ điều hướng và kiểm soát truy cập theo phiên](../images/NguyenLeMinhQuan/fe_navigation_flow.png)

Nguồn sơ đồ: [fe_navigation_flow.mmd](../images/NguyenLeMinhQuan/fe_navigation_flow.mmd), đối chiếu toàn bộ 29 GoRoute trong `lib/app/router.dart`. Sơ đồ phân biệt quyết định guard với thao tác người dùng; bảng sau liệt kê đủ URL đã đăng ký, kể cả placeholder.

**Thứ tự guard thực tế:** kiểm tra ba auth route trước. Tài khoản vào auth route bị redirect `/bills`; khách/chưa đăng nhập được ở auth route. Sau đó khách được qua whitelist hoặc đường dẫn bắt đầu `/bills/` không kết thúc `/claims` hoặc `/cancel`. Chưa đăng nhập chỉ được `/guest-home` trong phần route được bảo vệ, các route khác chuyển `/login`. Tài khoản đã đăng nhập được qua guard, nhưng quyền tài nguyên vẫn phải kiểm ở repository/server. `createBillRouter(session:null)` bỏ redirect phục vụ test; app sử dụng billRouterProvider có phiên.

| Nhánh phiên | Được qua / redirect | Giới hạn cần thể hiện |
| --- | --- | --- |
| Chưa đăng nhập | `/login`, `/register`, `/verify-otp`; ngoại lệ `/guest-home`; protected → `/login` | `/guest-home` hiển thị kho, không tự gọi enterGuestMode. Luồng chọn khách thật còn DP3/DP4. |
| guestOffline | `/guest-home`, `/guest-require-login`, `/home`, `/bills`, `/bills/new`, `/bills/trash`, `/search`, `/search/history`, `/stats`; chi tiết/sửa/OCR theo prefix | Nhóm, khai phần, công nợ, tất toán, QR, hồ sơ, thông báo và hủy → `/guest-require-login`. Form còn chặn GROUP riêng. |
| authenticated | Auth routes → `/bills`; mọi route khác qua guard | `/home` tiếp tục redirect `/bills`; route hợp lệ không có nghĩa màn nghiệp vụ đã hoàn thiện. |

**Danh mục route và đích hiển thị:**

| Route | Đích / trạng thái trên main |
| --- | --- |
| `/login` | Placeholder DP3 |
| `/register` | Placeholder DP3 |
| `/verify-otp` | Placeholder DP3 |
| `/guest-home` | BillVaultScreen; chưa có kho SQLite |
| `/guest-require-login` | Placeholder DP3 |
| `/home` | redirect /bills |
| `/bills` | BillVaultScreen |
| `/bills/new` | BillEditorScreen |
| `/bills/trash` | BillTrashScreen (FE8) |
| `/bills/:id/ocr` | OcrScanScreen → review → sửa dòng |
| `/bills/:id/edit` | BillEditorScreen(draftId) |
| `/bills/:id/claims` | Placeholder FE3 |
| `/bills/:id/cancel` | BillCancelScreen (FE8) |
| `/bills/:id` | BillDetailScreen (FE2/FE8); bỏ/khôi phục nháp, mở luồng hủy và audit hủy |
| `/groups` | Placeholder FE3 |
| `/groups/new` | Placeholder FE3 |
| `/groups/:id` | Placeholder FE3 |
| `/claims/:requestId` | Placeholder FE3 |
| `/debts` | Placeholder FE4 |
| `/settlements/new` | Placeholder FE4 |
| `/settlements/:id` | Placeholder FE4 |
| `/payment-profile` | Placeholder FE5 |
| `/transfers/:id` | Placeholder FE5 |
| `/transfers/:id/qr` | Placeholder FE5 |
| `/search` | Placeholder FE7 |
| `/search/history` | Placeholder FE7 |
| `/stats` | Placeholder FE7 |
| `/profile` | Placeholder DP3 |
| `/notifications` | Placeholder DP5 |

Luồng FE2 đã nối: Kho → Tạo hóa đơn → ba bước → chi tiết; nháp từ chi tiết → `/bills/:id/edit`. Từ editor push `/bills/<id hoặc new>/ocr`, chọn ảnh → review trong cùng route → sửa dòng qua MaterialPageRoute → trả kết quả có kiểu về editor. Hộp thoại món/bộ lọc, bước xem lại và UI-60 là state/dialog, không đăng ký thêm URL. Luồng FE8 đã nối: Kho → Thùng rác → Khôi phục nháp giữ nguyên ID; Chi tiết → Bỏ nháp hoặc xem trước và hủy hóa đơn có điều kiện theo HD03. Hai route thùng rác/hủy đã có màn và controller, kiểm chứng bằng mock/widget test; server BE và lưu bền SQLite còn chờ tích hợp.

## 5.3. Ánh xạ nhóm màn hình, trạng thái UI và tình trạng triển khai

Nguồn là `src/mobile_app/docs/screen-map.md` trên baseline. Bảng này giữ đủ **82 ID UI-01–UI-82**, nhưng 82 mẫu prototype không tương ứng 82 route/widget độc lập. UI-81/UI-82 là tham chiếu MR-01 ngoài MVP; các mở rộng tiếp thu nhận xét Template 1 (gồm cả `MR-07`) được thiết kế bổ sung cho lộ trình sau 28/11 tại mục **5.6**.

Nhóm FE2 đã có màn nhập tay/gán phần/xem lại/kho/chi tiết; FE6 có khung OCR fixture; DP1/DP2 có router và nền API. FE8 đã có giao diện/controller và 18 widget test trên nhánh hiện tại. FE3/FE4/FE5/FE7 cùng DP3/DP4/DP5 vẫn ở dạng placeholder/backlog trên baseline này. Mục **5.5.1–5.5.4** trình bày thiết kế MVP chưa triển khai; mục **5.5.5** mô tả FE8 đã cài đặt và giới hạn tích hợp. Bản đồ nguồn còn một số câu cũ ghi “chưa có route” ở UI-57/UI-59: router đã đăng ký các URL đó; cột dưới hiệu chỉnh thành “route có, nghiệp vụ chưa hoàn tất”.

**Quy ước cột Route:** “Soạn hóa đơn” gồm tạo tại `/bills/new` và sửa nháp từ `/bills/:id` qua `/bills/:id/edit`; “Khai / duyệt phần” gồm route chủ `/bills/:id/claims` và route thành viên `/claims/:requestId`. Các bước, dialog và trạng thái trong cùng luồng dùng chung route.

| UI | Use case / quy tắc | Route / thành phần | Phạm vi và tình trạng thực tế |
| --- | --- | --- | --- |
| UI-01 | UC-01, UC-02, UC-03 | `/login` | MVP — Backlog (DP3) — Google SSO/khôi phục mật khẩu: Ngoài MVP (MR-06). |
| UI-02 | UC-02 | `/register` | MVP — Backlog (DP3) |
| UI-03 | UC-03 | `/login` | MVP — Backlog (DP3) |
| UI-04 | UC-04, UC-05, UC-08 | `/home` | MVP — Backlog (DP1) — Code chỉ redirect `/home` → `/bills`; chưa có trang chủ với điểm vào nhóm/người. |
| UI-05 | UC-04 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Người ứng khóa theo chủ; đổi người ứng: Ngoài MVP (MR-02). |
| UI-06 | UC-04 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Guard chặn Khách chọn Nhóm nằm trong form, không phải màn đăng nhập riêng. |
| UI-07 | UC-04 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Hộp thoại BillItemDialog; không có route riêng. |
| UI-08 | UC-04 | `/bills/:id/ocr` | MVP — Khung mock (FE6) — ImagePicker có adapter; nhận dạng dùng fixture, chưa có ML Kit thật. |
| UI-09 | UC-04 | `/bills/:id/ocr` | MVP — Khung mock (FE6) — Rà soát và banner nằm trong route OCR; dữ liệu tách khỏi nháp. |
| UI-10 | UC-04 | `/bills/:id/ocr` | MVP — Khung mock (FE6) — Màn sửa dòng mở bằng MaterialPageRoute, không có URL riêng. |
| UI-11 | UC-04 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Chọn người trong BillItemDialog; dữ liệu người/nhóm được inject. |
| UI-12 | UC-04 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Phần chia tính bằng splitAmountVnd và ExactQuantity của FE1. |
| UI-13 | UC-04 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) |
| UI-14 | UC-11 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-15 | UC-11 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-16 | UC-12 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-17 | UC-12 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-18 | UC-08 | `/groups` | MVP — Backlog (FE3); thiết kế giao diện tại mục 5.5.1. Mở rộng rời/lưu trữ (`MR-07`) đề xuất bổ sung tại mục 5.6. |
| UI-19 | UC-08 | `/groups/new` | MVP — Backlog (FE3); thiết kế giao diện tại mục 5.5.1. |
| UI-20 | UC-09 | `/groups/:id` | MVP — Backlog (FE3); thiết kế giao diện tại mục 5.5.1. Mở rộng rời/gỡ/bàn giao (`MR-07`) đề xuất bổ sung tại mục 5.6. |
| UI-21 | UC-09 | `/groups/:id` | MVP — Backlog (FE3) |
| UI-22 | UC-13 | `/debts` | MVP — Backlog (FE4) |
| UI-23 | UC-14 | `/settlements/new` | MVP — Backlog (FE4) |
| UI-24 | UC-14 | `/settlements/new` | MVP — Backlog (FE4) |
| UI-25 | UC-14 | `/settlements/:id` | MVP — Backlog (FE4) |
| UI-26 | UC-15 | `/payment-profile` | MVP — Backlog (FE5) |
| UI-27 | UC-15 | `/payment-profile` | MVP — Backlog (FE5) |
| UI-28 | UC-15 | `/payment-profile` | MVP — Backlog (FE5) |
| UI-29 | UC-16 | `/transfers/:id` | MVP — Backlog (FE5) |
| UI-30 | UC-16, UC-17 | `/transfers/:id` | MVP — Backlog (FE5) |
| UI-31 | UC-16 | `/transfers/:id/qr` | MVP — Backlog (FE5) |
| UI-32 | UC-16 | `/transfers/:id/qr` → ứng dụng ngân hàng ngoài ExMa | MVP — Backlog (FE5) |
| UI-33 | UC-17 | `/transfers/:id` | MVP — Backlog (FE5) — Rút báo chuyển: Ngoài MVP (MR-05). |
| UI-34 | UC-18 | `/transfers/:id` | MVP — Backlog (FE5) |
| UI-35 | UC-18 | `/transfers/:id` | MVP — Backlog (FE5) |
| UI-36 | UC-06 | `/search` | MVP — Backlog (FE7) |
| UI-37 | UC-06 | `/search/history` | MVP — Backlog (FE7) |
| UI-38 | UC-05 | `/bills` | MVP — Đã cài đặt (FE2) — BillFilterDialog trên kho; không có route bộ lọc riêng. |
| UI-39 | UC-07 | `/stats` | MVP — Backlog (FE7) |
| UI-40 | UC-19 | `/notifications` | MVP — Backlog (DP5) |
| UI-41 | UC-02/UC-03, bước xác minh. FR-002, FR-003 | `/verify-otp` | MVP — Backlog (DP3) |
| UI-42 | UC-10, bước gửi yêu cầu. FR-024 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-43 | UC-10, sau gửi. FR-024 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-44 | UC-06, bước lọc. FR-019 | `/search` | MVP — Backlog (FE7) |
| UI-45 | UC-06, sau lọc. FR-019 | `/search` | MVP — Backlog (FE7) |
| UI-46 | UC-04, kết quả cá nhân. FR-006, FR-014 | `/bills/:id` | MVP — Đã cài đặt (FE2) — BillDetailScreen; kết quả qua repository mock. |
| UI-47 | UC-04, kết quả chia trực tiếp. FR-006, FR-014 | `/bills/:id` | MVP — Đã cài đặt (FE2) — BillDetailScreen; kết quả qua repository mock. |
| UI-48 | UC-04, sau lưu. FR-006 | `/bills` | MVP — Đã cài đặt (FE2) — Kho có adapter remote; main.dart vẫn chạy demo. Server thật và SQLite khách chưa tích hợp. |
| UI-49 | UC-18, kết quả nhận đủ. FR-037 | `/settlements/:id` → `/home` | MVP — Backlog (FE5) |
| UI-50 | UC-18, tiến độ đợt. FR-037 | `/settlements/:id` | MVP — Backlog (FE5) |
| UI-51 | UC-18, hoàn tất đợt. FR-037 | `/settlements/:id` | MVP — Backlog (FE5) |
| UI-52 | UC-09, phản hồi lời mời. FR-023 | `/notifications` → `/groups/:id` | MVP — Backlog (FE3) |
| UI-53 | UC-09, kết quả tham gia. FR-023 | `/groups/:id` | MVP — Backlog (FE3) |
| UI-54 | UC-04, nhập tay. FR-007 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) |
| UI-55 | UC-04, sửa danh mục. FR-011 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Đổi tay có sẵn; phân loại từ khóa thật chờ AI4. |
| UI-56 | UC-04, áp dụng gợi ý. FR-013 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Nút Dùng gợi ý có sẵn và đã test; mặc định stub trả null, lịch sử thật chờ AI5. |
| UI-57 | UC-01, vào kho khách. FR-001 | `/guest-home` | MVP — Backlog (DP4) — Route có, kho khách dùng màn kho chung; SQLite còn DP4. |
| UI-58 | UC-01, hóa đơn khách. FR-001 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Dùng chung form FE2 với SessionState guest inject; lưu bền SQLite và luồng vào Khách còn chờ DP4/DP3. |
| UI-59 | UC-01, truy cập nhóm. FR-001 | `/guest-require-login` | MVP — Backlog (DP3) — FE2 đã chặn chọn Nhóm trong UI-06; route có, màn yêu cầu đăng nhập là placeholder DP3. |
| UI-60 | UC-04, timeout. FR-043 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — State UI-60 nằm trong BillEditorScreen; giữ key khi kiểm tra/thử lại, không có route timeout riêng. |
| UI-61 | UC-18, chưa ghi nhận. FR-039, FR-043 | `/transfers/:id` | MVP — Backlog (FE5) |
| UI-62 | UC-18, sau kiểm tra. FR-039 | `/transfers/:id` | MVP — Backlog (FE5) |
| UI-63 | BR-02, ca đồng dư. FR-012 | Soạn hóa đơn | MVP — Đã cài đặt (FE2) — Chia dư theo ID; người ứng khóa theo phiên chủ, không có chức năng đổi người ứng MR-02. |
| UI-64 | UC-18, dữ liệu sau tất toán. FR-037 | `/profile` | MVP — Backlog (FE5) |
| UI-65 | UC-09, từ chối. FR-023 | `/groups/:id` | MVP — Backlog (FE3) |
| UI-66 | UC-12, nhập lý do. FR-026 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-67 | UC-12, kết quả từ chối. FR-026 | Khai / duyệt phần | MVP — Backlog (FE3) |
| UI-68 | UC-20 bước 1. FR-045 | `/bills/:id` | MVP — Đã cài đặt (FE8) — Nút Bỏ vào thùng rác và hộp thoại xác nhận trên BillDetailScreen (mock/remote; SQLite khách chờ DP4, API chờ BE3). |
| UI-69 | UC-20 bước 2. FR-045 | `/bills/:id` (hộp thoại bỏ nháp) | MVP — Đã cài đặt (FE8) — Xác nhận bỏ nháp và xử lý timeout idempotent trong BillDetailScreen. |
| UI-70 | UC-20 bước 4. FR-045 | `/bills/trash` | MVP — Đã cài đặt (FE8) — BillTrashScreen hiển thị danh sách view=TRASH, hỗ trợ loading/empty/error/offline. |
| UI-71 | UC-20 bước 5. FR-045 | `/bills/:id` | MVP — Đã cài đặt (FE8) — Khôi phục từ thùng rác hoặc chi tiết nháp, giữ nguyên ID và các món. |
| UI-72 | UC-21 bước 2. FR-046 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — BillCancelScreen kiểm tra bắt buộc nhập lý do hủy và giữ key khi timeout. |
| UI-73 | UC-21 bước 3. FR-046 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Hiển thị giảm chi tiêu thống kê và từng nghĩa vụ chuyển 0đ. |
| UI-74 | UC-21 bước 5. FR-046 | `/bills/:id` | MVP — Đã cài đặt (FE8) — BillDetailScreen hiển thị thông tin hủy (lý do, người hủy, thời điểm), giữ tổng gốc và nghĩa vụ VOIDED. |
| UI-75 | UC-21 hậu điều kiện. FR-046 | `/bills` | MVP — Đã cài đặt (FE8) — Kho vẫn mở được hóa đơn đã hủy với nghĩa vụ VOIDED 0đ (chờ BE3/BE4 tích hợp thật). |
| UI-76 | UC-21 hậu điều kiện. FR-046 | `/profile` | MVP — Backlog (FE8/FE4/FE7) — Hậu điều kiện UC-21 phụ thuộc màn công nợ FE4 và thống kê FE7. |
| UI-77 | UC-21 hậu điều kiện. FR-046 | `/stats` | MVP — Backlog (FE7) — Thống kê sau hủy chờ FE7 và BE6. |
| UI-78 | UC-21 nhánh 2a. FR-047 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Hiển thị màn chặn `BILL_LOCKED_IN_SETTLEMENT` và liên kết mở đợt tất toán. |
| UI-79 | UC-21 nhánh 2a. FR-047 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Chặn hủy nguồn trong đợt; điều hướng `/settlements/:id` (đích chờ FE4). |
| UI-80 | UC-21 nhánh 2b. FR-047 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Hiển thị màn chặn `BILL_HAS_PENDING_TRANSFER` và liên kết `/transfers/:id` (đích chờ FE5); nhánh 2c `BILL_HAS_CONFIRMED_RECEIPT` chặn không mở MR-01. |
| UI-81 | UC-MR01 · mở rộng. MR-01 | — (HD02 không có route hoàn tiền) | Ngoài MVP (MR-01) — Không cài đặt xem trước hoàn tiền sau thực nhận. |
| UI-82 | UC-MR01 · mở rộng. MR-01 | — (HD02 không có route hoàn tiền) | Ngoài MVP (MR-01) — Không cài đặt hủy có hoàn hoặc trạng thái chờ hoàn. |

### 5.3.1. Trạng thái UI bắt buộc

| Trạng thái | Hiển thị / thao tác | Minh chứng hoặc giới hạn |
| --- | --- | --- |
| success | Dữ liệu và tổng/phần hưởng; hành động phù hợp trạng thái | FE2 qua MockBillRepository |
| loading | Spinner, khóa gửi lặp; refresh kho không giữ giao diện thành công giả | billListProvider AsyncValue; busy/loading controller |
| empty | Kho chưa có hóa đơn: hướng dẫn Tạo hóa đơn; OCR không còn dòng: chọn ảnh/nhập tay | Không coi empty là lỗi mạng |
| error | Thông báo dễ hiểu; Thử lại kho hoặc Tải lại bản nháp; không ghi nháp rỗng thay dữ liệu tải lỗi | FE1 state_view, FE2 flow test |
| offline / stale | Nhãn ngoại tuyến; DataEnvelope.isFromStaleCache; không dùng cache đối soát confirm/sửa nháp | OfflineBanner có sẵn; cache bền thật chờ DP4 |
| timeout UI-60 | “Yêu cầu có thể đã được ghi nhận”; Kiểm tra trạng thái; giữ snapshot/key/version, khóa sửa và back | Hai widget test timeout trước/sau commit |
| CONFIRMED | Chi tiết chỉ đọc; không cho editor load và không biến thành tạo mới; FE8 mở luồng hủy có điều kiện cho chủ tài khoản online | FE2 chặn edit route; 18 widget test FE8 gồm chặn 2a/2b/2c, timeout, VERSION_CONFLICT và khóa Back |
| OCR cần rà / lỗi ảnh | Cảnh báo chênh tổng và cờ từng dòng; thiếu dữ liệu để trống; chọn ảnh khác/nhập tay | Fixture HD05 và mock lỗi quyền/ảnh; không phải ML Kit |

## 5.4. Thiết kế tương tác cho bốn kịch bản rủi ro phía client

### 5.4.1. Nhập tay và chia đồng dư 1đ — UI-07/UI-11/UI-12/UI-63

Chủ nhập một dòng 100.000đ, quantity “1”, chọn ba người có ID An < Bình < Chi. Dialog hiển thị phần dự kiến, bước xem lại hiển thị tổng và từng người. q=33.333, r=1: An 33.334đ, Bình 33.333đ, Chi 33.333đ; tổng đúng 100.000đ. Ca Bình ứng được mô phỏng bằng phiên chủ Bình (payer=owner), không dùng tính năng đổi người ứng MR-02. Sau đổi thứ tự bấm người hưởng, phần dư vẫn thuộc An theo ID.

Giá âm hoặc tích lẻ VND bị báo tại nhập; thiếu người hưởng thì không chốt. PERSONAL tự gán owner; DIRECT/GROUP phải đủ tập người hợp lệ. Test `100000 / 3 renders correct remainder in beneficiary picker and review` và BR-02 kiểm tra preview/khả năng bảo toàn tổng. H01 nhập ba dòng 180.000 + 120.000 + 60.000 cho An/Bình/Chi dùng 90.000/180.000/90.000; mock confirm khóa chi tiết. Nợ thật chỉ BE tạo sau confirm nguyên tử.

### 5.4.2. Ràng buộc PERSONAL và Khách offline — UI-06/UI-46/UI-58/UI-59

Khi chọn PERSONAL, editor xóa groupId và gán tất cả dòng cho owner; dialog không cho chọn người khác. Chuyển về PERSONAL sau khi đã gán nhiều người cũng chuẩn hóa lại. Kết quả xác nhận cá nhân là chủ dùng hết, không tự nợ. BE phải kiểm lại trên create/update/confirm; khóa form không thay quyền API.

Khách được vào kho, thùng rác và OCR qua guard; chọn GROUP trong form báo Cần đăng nhập, truy cập nhóm/công nợ/hủy bị chuyển `/guest-require-login`. Namespace guest:local độc lập user:<id>; mất mạng tài khoản không làm chuyển dữ liệu sang guest. Luồng lưu/restart offline là thiết kế DP4, chưa chứng minh trên main vì chưa có SQLite repository. Test hiện tại inject SessionState guest và mock để xác nhận giới hạn form; việc lưu bền offline cần được kiểm chứng cùng DP4.

### 5.4.3. Đối soát UI-60 trước/sau commit — FR-043

Sau bấm Xác nhận, form khóa trong lúc save rồi confirm. Nếu timeout, không báo thành công hoặc thất bại chắc chắn; UI-60 giữ nguyên thao tác đang chờ và yêu cầu Kiểm tra trạng thái.

| Tình huống mô phỏng | Khi kiểm tra | Kết quả giao diện |
| --- | --- | --- |
| Confirm timeout trước commit | GET trả DRAFT → confirm lại cùng key và expected_version | Một lần chuyển CONFIRMED, sang chi tiết; không tạo thao tác mới với key khác |
| Confirm timeout sau commit | GET trả CONFIRMED → nhận kết quả hiện có | Không gửi thêm confirm; dùng DTO authoritative |
| Save/create chưa rõ, có thể chưa có bill ID | `_sendSave` replay snapshot + key cũ, nhận kết quả rồi mới tiếp tục confirm nếu đã yêu cầu | Không tạo nháp thứ hai bằng key mới |
| GET trả stale hoặc kết nối chưa phục hồi | Giữ uncertain và thông báo chưa kiểm tra được | Không dùng cache làm bằng chứng commit; không mở sửa |
| IDEMPOTENCY_IN_PROGRESS | Giữ key/endpoint và tiếp tục đối soát | Không biến 409 đang xử lý thành thao tác mới |

Hai ca trước/sau commit đã chạy qua mock widget test. Chưa chạy server thật để chứng minh unique key, rollback, replay snapshot hoặc DB concurrency; pending request cũng chưa được kiểm chứng phục hồi sau tắt ứng dụng.

### 5.4.4. Sửa lệch tổng 30.000đ và hủy OCR giữ nháp — UI-08/UI-09/UI-10

Chọn fixture lệch tổng: tổng in 360.000đ, các dòng đọc được 330.000đ; UI-09 báo Lệch 30.000đ và đánh dấu dòng Nước cần kiểm tra. Mở UI-10, sửa Nước thành 3 × 20.000đ = 60.000đ. Controller tính lại 360.000đ, hết chênh và hết cờ khi dòng hợp lệ. Bấm Đưa vào nháp & gán người hưởng mới nối dòng vào FE2, chuyển bước gán; vẫn chưa save/chốt.

Nếu giá/số lượng thiếu, ô để trống và chặn áp dụng đến khi sửa hoặc xóa dòng lỗi. Xóa không tạo dòng bù; chênh tổng còn thì tiếp tục cảnh báo như mục 3.3.4. Nếu Hủy OCR/back hoặc hủy native picker, nháp ban đầu giữ metadata, dòng, phân loại sửa tay và người hưởng. Test có cả nháp GROUP đã lưu để kiểm chứng vùng làm việc OCR không ghi đè snapshot cũ. Lỗi quyền/ảnh không đọc được/không có chữ đưa ra chọn ảnh khác hoặc nhập tay; nhận dạng ảnh thật còn chờ AI2.

## 5.5. Thiết kế giao diện, tương tác và trạng thái triển khai MVP (FE3, FE4, FE5, FE7, FE8)

Các mục **5.5.1–5.5.4 (FE3/FE4/FE5/FE7)** trình bày thiết kế giao diện, state và hợp đồng cho các route còn placeholder, chưa tính là đã cài đặt hay kiểm chứng. Riêng **5.5.5 (FE8)** đã có giao diện/controller và 18 widget test trên nhánh hiện tại. Tất cả dùng guard phiên `guestOffline` / `authenticated`; server, DB và SQLite khách thật vẫn cần kiểm chứng tích hợp.

### 5.5.1. FE3 — Nhóm, lời mời, khai phần và duyệt đề nghị (`HD04`, `UI-14`–`UI-21`, `UI-42`–`UI-43`, `UI-52`–`UI-53`, `UI-65`–`UI-67`)

* **Danh sách & Tạo nhóm (`/groups`, `/groups/new` — `UC-08`):** Hiển thị danh sách nhóm qua `GET /api/v1/groups` kèm vai trò (`OWNER` / thành viên) và số lời mời chờ; form `/groups/new` kiểm tra tên nhóm không rỗng trước khi gọi `POST /api/v1/groups` kèm `Idempotency-Key`.
* **Chi tiết nhóm & Lời mời (`/groups/:id` — `UC-09`):** Chỉ hiển thị danh sách lời mời đang `PENDING` và thao tác sửa tên/mô tả (`PATCH /api/v1/groups/{id}` với `expected_version`), mời thành viên (`POST /api/v1/groups/{id}/invitations`) khi người xem là `OWNER`. Lời mời đến hiển thị tại hộp thư/thông báo (`GET /api/v1/invitations/incoming`), thao tác `ACCEPT`/`DECLINE` gọi `POST /api/v1/invitations/{id}/respond` với khóa nút chống gửi lặp; chỉ `ACCEPT` mới đưa vào danh sách thành viên.
* **Khai phần thành viên (`/claims/:requestId` — `UC-11`, `UI-14`–`UI-15`, `UI-67`):** Thành viên tick các dòng đã dùng hoặc chọn `not_used`, xem số tiền dự kiến (ghi chú rõ *"Ước tính, chưa tạo nợ trước khi chủ chốt"*) rồi gửi `POST /api/v1/claim-requests/{id}/proposals` kèm `expected_content_version`. Nếu nhận `409 CONTENT_VERSION_CONFLICT`, hiển thị hộp thoại bắt buộc tải lại danh sách món mới thay vì tự gửi đè. Nếu bị từ chối (`REJECTED`), hiển thị nổi bật `reject_reason` để thành viên chọn lại.
* **Chủ hóa đơn mở/đóng & duyệt phần (`/bills/:id/claims` — `UC-10`, `UC-12`, `UI-16`–`UI-17`, `UI-42`–`UI-43`, `UI-66`):** Chủ gửi yêu cầu khai (`claim-requests`), đóng yêu cầu (`claim-requests/close`), và duyệt từng đề nghị (`claim-proposals/{id}/review`) với **cả `expected_version` và `expected_content_version`**. Khi từ chối (`REJECT`), form bắt buộc nhập `reject_reason` không rỗng. Màn hình khóa nút Xác nhận hóa đơn nếu còn đề nghị `PENDING` chưa xử lý.
* **Các trạng thái UI bắt buộc:** `loading` khóa nút gửi/duyệt; `empty` hiển thị CTA tạo nhóm hoặc "Chưa có đề nghị khai phần"; `error` hiện thông báo kèm nút Tải lại; `offline` hiển thị banner ngoại tuyến và chặn mọi thao tác ghi nhóm/khai phần; `guestOffline` bị guard chuyển sang `/guest-require-login`.

### 5.5.2. FE4 — Công nợ và tất toán tối ưu (`HD06`, `UI-22`–`UI-25`)

* **Tổng hợp công nợ (`/debts` — `UC-13`, `UI-22`):** Đọc `GET /api/v1/debts/summary` (lọc `PAIR` hoặc `GROUP`), tách rõ `my_to_pay_vnd` / `my_to_receive_vnd`, bảng `member_balances`, danh sách nguồn đang `OPEN` (cho phép bấm mở về chi tiết hóa đơn nguồn) và các đợt tất toán đang mở (`active_batches` kèm tiến độ `confirmed_transfer_count / total_transfer_count`).
* **Chọn nguồn, xem trước & phát hành tất toán (`/settlements/new`, `/settlements/:id` — `UC-14`, `UI-23`–`UI-25`):**
  * Bước 1: Chọn phạm vi (`PAIR` hoặc `GROUP` — chỉ `OWNER` nhóm mới bật nút tạo tất toán nhóm theo `GT-01`) và tick các hóa đơn nguồn còn `OPEN`.
  * Bước 2 (Xem trước): Gọi `POST /api/v1/settlements/preview`, hiển thị đối chiếu **Tổng giá trị hóa đơn nguồn (`selected_bills_total_vnd`)** và **Tổng tiền cần chuyển sau bù trừ (`total_transfer_amount_vnd`)**, danh sách khoản chuyển đề xuất; nếu `is_zero_netting = true`, giải thích rõ *"Nợ chéo triệt tiêu hoàn toàn (0đ), không cần chuyển khoản"*.
  * Bước 3 (Phát hành): Gửi `POST /api/v1/settlements` kèm `Idempotency-Key` và `source_snapshots` (`obligation_id`, `version`). Nếu gặp `409 SOURCE_ALREADY_RESERVED` hoặc lệch version, thông báo nguồn đã bị khóa ở đợt khác/đã thay đổi và yêu cầu xem trước lại; nếu timeout, giữ `Idempotency-Key` đối soát theo cơ chế `UI-60`.
* **Các trạng thái UI bắt buộc:** Hỗ trợ `empty` ("Không còn khoản nợ mở"), `offline` (chỉ đọc cache công nợ cũ kèm cảnh báo stale, khóa xem trước/phát hành), `loading` và `error` tải lại.

### 5.5.3. FE5 — Thông tin nhận tiền, QR private và đối soát chuyển khoản (`HD06`, `UI-26`–`UI-35`, `UI-49`–`UI-51`, `UI-61`–`UI-62`, `UI-64`)

* **Hồ sơ nhận tiền (`/payment-profile` — `UC-15`, `UI-26`–`UI-28`):** Chỉ cho phép chủ tài khoản xem/cập nhật (`GET`/`PUT /api/v1/users/me/payment-profile`), upload ảnh QR PNG/JPEG ($\le 5\text{ MB}$) qua `postMultipart` và xóa QR qua `DELETE`. Ảnh QR xem trước tải qua `getBytes` có JWT (không cache công khai ra thư viện ảnh chung).
* **Thông tin chuyển khoản & mở ngân hàng (`/transfers/:id/qr` — `UC-16`, `UI-29`–`UI-32`):** Bên phải trả xem STK (`GET /api/v1/transfers/{id}/payment-info`), nút sao chép nhanh STK có snackbar phản hồi, xem ảnh QR tải qua `getBytes` (`recipient-qr`), và nút mở app ngân hàng bên ngoài. **Bất biến giao diện:** khi người dùng từ app ngân hàng quay lại ExMa, màn hình **không tự đổi trạng thái** sang đã chuyển hoặc đã nhận; người dùng phải bấm xác nhận báo chuyển chủ động.
* **Báo chuyển, xác nhận nhận đủ & cần đối chiếu (`/transfers/:id` — `UC-17`, `UC-18`, `UI-33`–`UI-35`, `UI-49`–`UI-51`, `UI-61`–`UI-62`):**
  * **Bên trả (`from_user_id`):** Ở trạng thái `UNREPORTED` hoặc `DISPUTED`, hiển thị nút *Báo đã chuyển* (`report-paid` với `expected_version` và `Idempotency-Key`); khi chuyển sang `PENDING_CONFIRMATION`, hiển thị nhãn chờ bên nhận kiểm tra và ghi rõ số dư chưa khấu trừ (`UI-33`).
  * **Bên nhận (`to_user_id`):** Ở trạng thái `PENDING_CONFIRMATION` hoặc `DISPUTED`, hiển thị hai hành động tách biệt: *Đã nhận đủ* (`confirm-received`) và *Cần đối chiếu* (`dispute` kèm lý do bắt buộc). Luồng `confirm-received` áp dụng khóa thao tác + đối soát timeout `UI-61`/`UI-62` bằng đúng `Idempotency-Key` cũ, tránh nhấn lặp hai lần. Khi thành công, cập nhật tiến độ `m/n` của đợt và số dư ròng tức thì theo `GT-10`.

### 5.5.4. FE7 — Tra cứu thông minh, lịch sử giá và thống kê (`HD07`, `UI-36`–`UI-39`, `UI-44`–`UI-45`, `UI-76`–`UI-77`)

* **Tra cứu mặt hàng & 4 bộ lọc (`/search` — `UC-06`, `UI-36`, `UI-44`–`UI-45`):** Ô tìm kiếm hỗ trợ có dấu/không dấu tiếng Việt (debounce truy vấn `GET /api/v1/items/search` ở chế độ tài khoản hoặc gọi `GuestSearchStatsRepository` ở chế độ khách). Sheet bộ lọc kết hợp 4 tiêu chí (`from_date..to_date`, `merchant`, `category_code`, `min_unit_price_vnd..max_unit_price_vnd`), validate `from_date <= to_date` và `min <= max` ngay tại form trước khi gửi; có nút Xóa lọc để khôi phục toàn bộ kết quả.
* **Lịch sử giá tách đơn vị (`/search/history` — `UC-06`, `UI-37`):** Gọi `GET /api/v1/items/price-history` theo `normalized_name`, render **tách riêng từng nhóm `unit_groups`** (ví dụ `ly` tách biệt với `túi`, không gộp biểu đồ/chuỗi giá khác đơn vị); mỗi dòng lịch sử cho phép chạm mở về `/bills/:id` của hóa đơn nguồn.
* **Thống kê chi tiêu cá nhân (`/stats` — `UC-07`, `UI-39`, `UI-77`):** Gọi `GET /api/v1/stats/monthly?month=YYYY-MM` (hoặc truy vấn SQLite khách), tách rõ thẻ **Tổng chi tiêu theo phần sử dụng (`total_spent_vnd`)** khỏi **Tổng tiền đã ứng hộ (`total_advanced_vnd`)** để người dùng không nhầm tiền ứng hộ với chi tiêu thật; hiển thị phân rã theo `category_code` và cho phép drill-down xem danh sách món. Hóa đơn `CANCELLED` tự động không xuất hiện trong số liệu.
* **Các trạng thái UI bắt buộc:** `loading` khi lọc/đổi tháng; `empty` ("Không tìm thấy mặt hàng phù hợp" / "Chưa có chi tiêu trong tháng"); `error` kèm thử lại; `offline` đối với khách chạy SQLite hoàn toàn bình thường, còn với tài khoản hiển thị banner ngoại tuyến và chỉ đọc cache hợp lệ (ghi chú rõ nếu dữ liệu có thể đã cũ).

### 5.5.5. FE8 — Thùng rác nháp và hủy hóa đơn có điều kiện (`HD03`, `HD06`, `UI-68`–`UI-80`)

**Trạng thái:** đã cài đặt giao diện/controller qua BillRepository; 18 widget test pass. UI-76/UI-77 còn phụ thuộc FE4/FE7; chưa kiểm chứng server BE và SQLite khách thật.

* **Bỏ nháp & Thùng rác (`/bills/:id`, `/bills/trash` — `UC-20`, `FR-045`, `UI-68`–`UI-71`):**
  * Từ chi tiết bản nháp (`DRAFT`), chủ hóa đơn bấm *Bỏ vào thùng rác* $\to$ hộp thoại xác nhận $\to$ gọi `POST /api/v1/bills/{id}/trash` (hoặc kho SQLite khách) với `expected_version` và `Idempotency-Key`. Nếu là nháp `GROUP` đang `COLLECTING`, hiển thị cảnh báo thao tác bỏ nháp sẽ đóng yêu cầu khai phần và vô hiệu các đề nghị `PENDING`.
  * Màn `/bills/trash` tải danh sách `view=TRASH` (chỉ chứa bản nháp `TRASHED`), hỗ trợ cả Khách offline lẫn Tài khoản; bấm *Khôi phục* (`restore` kèm `expected_version` + `Idempotency-Key`) đưa hóa đơn về `DRAFT` với nguyên `id`, các dòng hàng và phần đã duyệt (`SUPERSEDED` không khôi phục theo `HD04` §3.4).
* **Hủy hóa đơn có điều kiện (`/bills/:id/cancel` — `UC-21`, `FR-046`, `FR-047`, `UI-72`–`UI-80`):**
  * Chỉ cho phép tài khoản đã đăng nhập (chủ hóa đơn ở `CONFIRMED`); khách bấm `/bills/:id/cancel` bị guard chuyển sang `/guest-require-login`.
  * Khi mở màn hủy, gọi `GET /api/v1/bills/{id}/cancel-preview` để hiển thị mức giảm chi tiêu thống kê của chủ (`owner_stats_reduction_vnd`), danh sách nghĩa vụ sẽ bị vô hiệu về `0đ` (`VOIDED`) và **lý do hủy bắt buộc** (không rỗng).
  * **Xử lý 3 nhánh chặn (`FR-047`):** Nếu hóa đơn đã là nguồn trong đợt tất toán hiệu lực (`2a` — `BILL_LOCKED_IN_SETTLEMENT`), có khoản báo chuyển đang chờ (`2b` — `BILL_HAS_PENDING_TRANSFER`), hoặc đã có khoản thực nhận (`2c` — `BILL_HAS_CONFIRMED_RECEIPT`), màn hình khóa nút Xác nhận hủy, giải thích nguyên nhân và điều hướng xem đợt (`/settlements/:id`) hoặc khoản chuyển (`/transfers/:id`); **tuyệt đối không mở luồng hoàn tiền `MR-01`**.
  * Khi bấm Xác nhận hủy (`POST /api/v1/bills/{id}/cancel`), khóa nút + khóa Back (`PopScope`) trong lúc đang gửi và khi chưa rõ kết quả; nếu gặp timeout, đối soát lại bằng đúng `Idempotency-Key`; nếu nhận `409 VERSION_CONFLICT`, yêu cầu tải lại preview/version mới; khi thành công, quay về chi tiết giữ nguyên tổng gốc kèm thông tin kiểm toán hủy (`cancel_reason`, `cancelled_by`, `cancelled_at`) và nghĩa vụ `VOIDED`.
* **Các trạng thái UI bắt buộc:** `loading` khi tải preview/thùng rác hoặc đang gửi lệnh; `empty` ("Thùng rác trống"); `error` kèm nút Thử lại hoặc Tải lại; `offline` khóa thao tác bỏ/khôi phục/hủy trên tài khoản (trong khi Khách offline vẫn dùng được thùng rác cục bộ).

---

## 5.6. Thiết kế bổ sung tiếp thu nhận xét Template 1 (lộ trình sau mốc 28/11)

Tiếp thu các góp ý chuyên môn từ giảng viên ở đợt đánh giá Template 1, phần thiết kế FE (phối hợp BE và AI) bổ sung phương án mở rộng cho 5 hạng mục dưới đây để thống nhất triển khai ở các Sprint kế tiếp sau mốc 28/11. **Lưu ý phạm vi:** đây là **phương án thiết kế đề xuất**, chưa phải tính năng đã triển khai và chưa đưa vào code freeze ngày 26/11 để giữ ổn định bộ hợp đồng `HD01`–`HD07` hiện tại.

| Hạng mục góp ý | Phương án thiết kế mở rộng đề xuất (FE + BE/AI) | Ảnh hưởng tới kiến trúc & dữ liệu |
| --- | --- | --- |
| **1. Chia theo tỷ lệ / phần trăm** | Mở rộng `BillItemDialog` (`UI-11`/`UI-12`) thêm bộ chọn chế độ chia `split_mode`: `EQUAL` (mặc định), `RATIO` (trọng số nguyên dương) và `PERCENTAGE` (nhập phần trăm tới 2 số lẻ, quy thành điểm cơ bản `basis points` $100{,}00\% = 10\,000$). Dùng chung thuật toán chia nguyên theo trọng số và phân phối phần dư `1đ` theo thứ tự `user_id` ASCII tăng dần (đặc tả chi tiết ở 5.6.1). | Bổ sung `split_mode VARCHAR(16) NOT NULL DEFAULT 'EQUAL'` và **một trường thống nhất** `share_weight BIGINT NOT NULL DEFAULT 1` (`CHECK > 0`) trên `item_allocations` (`HD03`), trong đó `PERCENTAGE` lưu giá trị `basis points` ($\sum w_i = 10\,000$). |
| **2. Hỗ trợ đa tiền tệ** | **Chốt 1 phương án duy nhất — Sổ nguồn VND quy đổi tại thời điểm xác nhận (Base-Currency VND Ledger):** người dùng chọn `currency_code` (ISO 4217, mặc định `VND`) và nhập/chọn `exchange_rate_to_vnd` tại bước 1 của `BillEditorScreen` (`UI-05`). Tại thời điểm bấm **Xác nhận (`CONFIRMED`)**, hệ thống **khóa cứng tỷ giá** và quy đổi sang VND nguyên để ghi `obligation_ledger`. | Bổ sung trên `bills`: `currency_code`, `minor_unit`, `original_total_amount_minor BIGINT`, `exchange_rate_to_vnd NUMERIC(18,6)` bên cạnh `total_amount_vnd BIGINT`; và trên `bill_items`: `original_unit_price_minor`, `original_line_total_minor` bên cạnh `unit_price_vnd`, `line_total_vnd` (đặc tả làm tròn ở 5.6.2). |
| **3. Rời / gỡ thành viên & bàn giao nhóm** | Nâng `MR-07` thành luồng chuẩn trên `UI-18`/`UI-20` (`/groups/:id`): thêm thao tác **Rời nhóm**, **Gỡ thành viên** (chỉ `OWNER`) và **Bàn giao quyền chủ nhóm**. Phía FE hiển thị xem trước khoản vướng; phía **BE bắt buộc kiểm tra lại toàn bộ điều kiện chặn trong cùng DB transaction** trước khi đổi trạng thái thành viên sang `LEFT`/`REMOVED` (đặc tả điều kiện chặn ở 5.6.3). | Bổ sung `POST /groups/{id}/leave`, `DELETE /groups/{id}/members/{userId}`, `POST /groups/{id}/transfer-ownership` (`HD04`); giữ nguyên bản ghi lịch sử `obligation_ledger` và `bill_items` đã `CONFIRMED`. |
| **4. Nhận dạng nhiều hóa đơn (Batch OCR)** | Mở rộng luồng `OcrScanScreen` (`FE6`) cho phép chọn nhiều ảnh từ thư viện hoặc chụp liên tiếp vào hàng đợi `OcrBatchQueue`. Pipeline ML Kit + `ReceiptParser` chạy tuần tự trên thiết bị, sinh danh sách nháp OCR để người dùng rà soát từng tờ (`needs_review`, chênh tổng in) trước khi đưa vào kho/xác nhận. | Giữ nguyên nguyên tắc on-device và vùng cách ly `HT-01` (không tự xác nhận hóa đơn hàng loạt khi chưa qua màn rà soát). |
| **5. Học từ chỉnh sửa người dùng (On-device)** | Bổ sung bảng phản hồi cục bộ trong `exma_local.db` (`user_ai_corrections`) cách ly theo `(scope_namespace, group_id)` để ghi nhận chỉnh sửa tay: (a) sửa tên OCR; (b) sửa danh mục `AI4`; (c) sửa người hưởng `AI5`. Kết quả học **chỉ đóng vai trò gợi ý** ở bước rà soát/chọn món, không tự áp dụng hay ghi đè lựa chọn tay (đặc tả ranh giới ở 5.6.4). | Hoàn toàn chạy cục bộ (SQLite + Dart), tách biệt giữa `guest:local` và từng `user:<id>`/`group_id`, không gửi ảnh hay dữ liệu học lên đám mây. |

### 5.6.1. Thuật toán chia có trọng số xác định (`RATIO` / `PERCENTAGE`)

Áp dụng đồng nhất trên Dart (`FE2`/`DP4`) và PostgreSQL/Python (`BE3`) cho một dòng hàng có thành tiền $T \ge 0$ (nguyên VND) và tập $n \ge 1$ người hưởng hợp lệ, sắp tăng dần theo `user_id` ASCII ($u_0 < u_1 < \dots < u_{n-1}$), mỗi người có trọng số nguyên dương $w_i \ge 1$ (đọc từ `share_weight`):

1. Đặt tổng trọng số $W = \sum_{j=0}^{n-1} w_j$. Với `EQUAL`: mọi $w_i = 1$ ($W = n$). Với `PERCENTAGE`: $w_i \in [1, 10\,000]$ và bắt buộc $W = 10\,000$ (nếu $W \ne 10\,000$, chặn ở validation với lỗi `422 INVALID_SPLIT_WEIGHT`).
2. Tính phần sàn nguyên cho từng người dùng số học nguyên độ chính xác tùy ý (`BigInt`/Python `int`, PostgreSQL `NUMERIC`) để tránh tràn khi nhân $T \times w_i$, cấm `float`/`double`:
   $$q_i = (T \times w_i) \mathbin{/\!/} W$$
3. Tính phần dư $r = T - \sum_{i=0}^{n-1} q_i$ ($0 \le r < n$).
4. Cộng thêm `1đ` cho $r$ người hưởng đầu tiên theo thứ tự `user_id` ASCII tăng dần: $\text{share}_i = q_i + 1$ nếu $i < r$, ngược lại $\text{share}_i = q_i$. Tổng kiểm chứng $\sum_{i=0}^{n-1} \text{share}_i = T$.

* **Ví dụ kiểm chứng 1 (`RATIO`):** $T = 100.000\text{đ}$, An (`id=01`, $w=2$), Bình (`id=02`, $w=1$), Chi (`id=03`, $w=1$), $W = 4 \implies q = (50.000, 25.000, 25.000)$, $r = 0 \implies$ **An `50.000đ`, Bình `25.000đ`, Chi `25.000đ`** (tổng `100.000đ`).
* **Ví dụ kiểm chứng 2 (`PERCENTAGE` có dư):** $T = 100.001\text{đ}$, An (`id=01`, $33{,}34\% \Rightarrow w=3334$), Bình (`id=02`, $33{,}33\% \Rightarrow w=3333$), Chi (`id=03`, $33{,}33\% \Rightarrow w=3333$), $W = 10\,000 \implies$ $q_0 = 33.340$, $q_1 = 33.330$, $q_2 = 33.330$; tổng sàn `100.000đ`, dư $r = 1\text{đ}$ cộng cho `id=01` $\implies$ **An `33.341đ`, Bình `33.330đ`, Chi `33.330đ`** (tổng đúng `100.001đ`).

### 5.6.2. Chốt kiến trúc đa tiền tệ (Base-Currency VND Ledger)

* **Kiến trúc chọn:** Toàn bộ `obligation_ledger`, bù trừ `settlement_batches` (`HD06`), thống kê (`HD07`) và chia đồng dư vẫn chạy duy nhất trên **VND nguyên (`BIGINT`)**. Ngoại tệ được lưu nguyên vẹn trên hóa đơn/dòng hàng làm **nguồn chuẩn của hóa đơn ngoại tệ**, còn nghĩa vụ nợ và tất toán dùng giá trị quy đổi VND đã chốt tại thời điểm xác nhận.
* **Nguồn chuẩn nguyên tệ & thay đổi validation / DTO tương ứng (`HD03`, `BillItemInput`, `BillItem`):**
  1. **Khi `currency_code == 'VND'`:** Giữ nguyên 100% bất biến `HD03`/`GT-07`: `original_*_minor == *_vnd`, `minor_unit = 0`, `exchange_rate_to_vnd = 1`, và bắt buộc `line_total_vnd == unit_price_vnd × quantity` là số nguyên VND.
  2. **Khi `currency_code != 'VND'`:** Nguồn chuẩn là nguyên tệ theo đơn vị nhỏ nhất ISO 4217 (`original_unit_price_minor`, `original_line_total_minor`, `original_total_amount_minor` kiểu `BIGINT`; ví dụ `12.50 USD` có `minor_unit = 2` lưu `1250`, `1500 JPY` có `minor_unit = 0` lưu `1500`). `BillItemInput` và validator phía BE (`HD03`) chuyển từ kiểm tra tích nguyên VND sang kiểm tra tích **nguyên `minor_unit`**: $\text{original\_line\_total\_minor} = \text{original\_unit\_price\_minor} \times \text{quantity}$ phải là số nguyên $\ge 0$.
  3. **Bỏ bất biến `line_total_vnd == unit_price_vnd × quantity` cho hóa đơn ngoại tệ:** Lý do: ví dụ đơn giá `0,01 USD` (`1` cent), số lượng `2`, tỷ giá `25.450` thì `unit_price_vnd = round_half_up(254,5) = 255đ`, trong khi tổng dòng quy đổi từ nguyên tệ là `line_total_vnd = round_half_up(0,02 × 25.450) = 509đ` ($\ne 255 \times 2 = 510\text{đ}$). Do đó trên `BillItem` (và payload API `HD03`), `unit_price_vnd` chỉ là giá trị quy đổi tham chiếu hiển thị; giá trị quy đổi ban đầu của `line_total_vnd` được tính trực tiếp từ `original_line_total_minor` theo công thức dưới đây; thành tiền VND cuối cùng còn bao gồm phần điều chỉnh làm tròn ở bước 3 và là đầu vào để chia cho người hưởng.
* **Quy đổi, khóa tỷ giá & phân bổ chênh lệch làm tròn an toàn:**
  1. Tỷ giá `exchange_rate_to_vnd` (`NUMERIC(18, 6) > 0`, biểu thị số VND trên 1 đơn vị tiền tệ chính, ví dụ `25450.000000`) được cập nhật tự do khi hóa đơn còn `DRAFT` và **khóa cứng vĩnh viễn tại thời điểm `CONFIRMED`** (tỷ giá thị trường thay đổi sau đó không làm biến động công nợ hay thống kê của hóa đơn đã chốt).
  2. Quy đổi tổng hóa đơn và từng dòng từ nguyên tệ bằng `round_half_up`:
     $$\text{total\_amount\_vnd} = \text{round\_half\_up}\!\left(\frac{\text{original\_total\_amount\_minor} \times \text{exchange\_rate\_to\_vnd}}{10^{\text{minor\_unit}}}\right)$$
     $$\text{line\_total\_vnd}_k = \text{round\_half\_up}\!\left(\frac{\text{original\_line\_total\_minor}_k \times \text{exchange\_rate\_to\_vnd}}{10^{\text{minor\_unit}}}\right)$$
  3. Tính phần chênh lệch $\Delta = \text{total\_amount\_vnd} - \sum_k \text{line\_total\_vnd}_k$:
     * Nếu $\Delta > 0$: cộng `1đ` vào từng dòng theo thứ tự dòng tăng dần (lặp vòng nếu $|\Delta|$ lớn hơn số dòng) đến khi hết $\Delta$.
     * Nếu $\Delta < 0$: chỉ trừ `1đ` trên các dòng đang có `line_total_vnd > 0` (**bỏ qua các dòng `0đ` để tuyệt đối không tạo thành tiền âm**), lặp theo thứ tự dòng tăng dần đến khi hết $|\Delta|$. Kết quả bảo đảm mọi `line_total_vnd >= 0` và $\sum_k \text{line\_total\_vnd}_k = \text{total\_amount\_vnd}$, sau đó chạy thuật toán chia 5.6.1 trên `line_total_vnd`.

### 5.6.3. Điều kiện chặn rời / gỡ thành viên (`MR-07`)

Khi gọi `POST /groups/{id}/leave` hoặc `DELETE /groups/{id}/members/{userId}`, **BE phải khóa bản ghi nhóm/thành viên liên quan và kiểm tra lại toàn bộ điều kiện dưới đây trong cùng DB transaction** (FE chỉ hiển thị xem trước, không thay thế kiểm tra của server):

1. **Còn nghĩa vụ hoặc khoản chuyển chưa xong:** Chặn nếu thành viên còn dòng `obligation_ledger` trạng thái `OPEN` hoặc `RESERVED` thuộc bất kỳ hóa đơn `GROUP` nào của nhóm (`remaining_amount_vnd > 0`), hoặc còn `transfer_items` chưa `CONFIRMED` (`UNREPORTED` / `PENDING_CONFIRMATION` / `DISPUTED`) trong nhóm đó.
2. **Còn hóa đơn đang khai phần (`COLLECTING` / `PENDING`):** Chặn nếu thành viên là chủ của hóa đơn `GROUP` đang ở `DRAFT` với `claim_status = 'COLLECTING'` (phải đóng yêu cầu hoặc bỏ/xác nhận hóa đơn trước), hoặc đang có `claim_submissions` trạng thái `PENDING` cần xử lý.
3. **Chủ nhóm duy nhất (`OWNER`):** Nếu người rời là `OWNER` và nhóm vẫn còn ít nhất một thành viên khác ở trạng thái `ACTIVE`, chặn rời nhóm và yêu cầu thực hiện `POST /groups/{id}/transfer-ownership` trước.
4. **Hậu điều kiện khi hợp lệ:** Đổi trạng thái thành viên thành `LEFT` hoặc `REMOVED`, thu hồi quyền xem dữ liệu mới và khóa khả năng được mời/khai phần mới trừ khi gia nhập lại; **không xóa cứng** dữ liệu lịch sử của các hóa đơn/đợt đã `CONFIRMED`/`SETTLED`.

### 5.6.4. Ranh giới dữ liệu học và quyền áp dụng gợi ý (`AI`)

* **Cách ly namespace & phạm vi nhóm:** Bảng `user_ai_corrections` trong `exma_local.db` bắt buộc mang khóa `(scope_namespace, group_id_key, correction_type, source_key)` trong đó `scope_namespace` là `'guest:local'` hoặc `'user:<user_id>'`, còn `group_id_key` là `''` (ngoài nhóm) hoặc `group_id` (trong nhóm). Khi đọc/ghi dữ liệu học, repo chỉ truy vấn đúng `scope_namespace` của phiên hiện hành; đổi tài khoản, đăng xuất hoặc chuyển chế độ Khách **tuyệt đối không đọc chéo hay trộn dữ liệu học** giữa các tài khoản và không đọc dữ liệu học của nhóm khác.
* **Quyền áp dụng (Human-in-the-loop):**
  * **Sửa lỗi OCR (`raw_ocr_name → corrected_name`):** Chỉ tự động điền giá trị đề xuất trên màn hình rà soát `OcrReviewScreen` (`UI-09`/`UI-10`) kèm cờ đánh dấu đã tự chỉnh sửa theo lịch sử để người dùng kiểm tra; **không tự động ghi vào nháp hoặc tự xác nhận hóa đơn**.
  * **Gợi ý danh mục (`AI4`) và người hưởng (`AI5`):** Giữ nguyên quy tắc `FR-011`/`FR-013` — chỉ hiển thị nhãn đề xuất / nút *"Dùng gợi ý"* và chỉ áp dụng khi người dùng chủ động chọn; **không tự ghi đè** danh mục hoặc `beneficiary_ids` mà người dùng đã chọn tay.

# Phụ lục A. Endpoint, State Machine và Sequence Diagram {#phu-luc-a}

**TODO [BE/DP/AI]:** Chủ trì bổ sung minh chứng và hoàn thiện phần này khi ghép RP2.

> **[Ghi chú rà soát chéo — FE]:** GET /bills cần data.items; lỗi FE/DP2 cùng core/network/api_error.dart; JSON OCR là DTO cục bộ, không có HTTP envelope.

## A.1. Danh mục nhóm Endpoint `/api/v1`

| Nhóm | Endpoint / thao tác | Hợp đồng và người bổ sung |
| --- | --- | --- |
| Auth/OTP & users | POST `/auth/register`, `/auth/login`, `/auth/verify-otp`, `/auth/resend-otp`; GET `/users/me`, `/users/lookup` | HD04; BE2 + DP3; logout tại thiết bị, POST `/auth/logout` tùy chọn |
| Bills | GET/POST `/bills`; GET/PUT `/bills/{id}`; POST confirm/trash/restore/cancel; GET cancel-preview | HD03; BE3, FE2/FE8 |
| Groups/invitations | `/groups`, `/groups/{id}`, lời mời và phản hồi | HD04; BE5 chốt path/method từ OpenAPI |
| Claims | POST `/bills/{id}/claim-requests`, `/bills/{id}/claim-requests/close`, `/claim-requests/{id}/proposals`, `/claim-proposals/{proposal_id}/review` | HD04; request/submission snapshot content_version |
| Search/stats | `/items/search`, `/items/price-history`, `/stats/monthly` | HD07; BE6 rà query, quyền và tách đơn vị |
| Debts/settlements | GET `/debts/summary`, POST `/settlements/preview`, POST `/settlements`, GET `/settlements/{id}` | HD06; BE4 rà snapshot nguồn và quyền |
| Payment/transfers | GET/PUT `/users/me/payment-profile`; POST/DELETE `/users/me/payment-profile/qr`; GET `/transfers/{id}/payment-info`, `/transfers/{id}/recipient-qr`; POST report-paid/confirm-received/dispute dưới `/transfers/{id}` | HD06; BE4/BE7, FE5; QR private |
| Notifications | GET `/notifications`, POST `/notifications/{id}/read`, POST `/devices/fcm-token` | HD06; BE7 + DP5 |

Đây là mục lục, không thay OpenAPI/HD01–HD07. BE bổ sung request/response/error, quyền, version, Idempotency-Key cho từng endpoint; những tên ghi "rà/chốt" phải được đối chiếu trước implementation. ApiClient đã có delete, postMultipart và getBytes; phản hồi JSON dùng data/meta, ảnh QR dùng bytes theo HD06. Phản hồi DELETE/204 cần được đối chiếu riêng khi tích hợp.

## A.2. Khung State Machine

| Đối tượng | Trạng thái / chuyển trạng thái cần vẽ | File nguồn / chủ trì |
| --- | --- | --- |
| Bill | DRAFT → TRASHED → DRAFT; DRAFT → CONFIRMED → CANCELLED có guard; không hồi sinh nợ | `be_state_bill.png`; BE3 |
| Claim | Request OPEN → CLOSED; submission PENDING → APPROVED/REJECTED/SUPERSEDED; SUPERSEDED terminal | `be_state_claim.png`; BE5 |
| Transfer / batch | UNREPORTED → PENDING_CONFIRMATION → DISPUTED hoặc CONFIRMED; batch ISSUED → COMPLETED; nhánh COMPLETED_BY_NETTING | `be_state_settlement.png`; BE4 |
| OCR / client | loading → ready/partial/failed → người dùng rà/sửa; timeout ghi → uncertain → kiểm tra cùng key | `ai_state_ocr.png`, `fe_state_uncertain.png`; AI + FE |

## A.3. Khung Sequence Diagram cho đồng thời

| Ca | Lifeline và điểm khóa bắt buộc | Kết quả / minh chứng cần bổ sung |
| --- | --- | --- |
| Cùng Idempotency-Key | Client A/B → FastAPI → unique index idempotency_records → nghiệp vụ cùng transaction | Replay nguyên status/body; khác hash 409; quá 3s 409; rollback không giữ kết quả dở |
| Khai đua sửa/bỏ nháp | Thành viên → chủ → bills FOR UPDATE → requests/submissions | Nội dung đổi/bỏ nháp vô hiệu PENDING nguyên tử; không gửi được đề nghị cũ sau đó |
| Đóng request rồi duyệt | Chủ → close → review với version/content_version | PENDING hiện hành vẫn được duyệt/từ chối; confirm chặn đến khi hết OPEN/PENDING |
| Hai khoản nhận đủ cùng đợt | Hai thiết bị → batch → transfer → ledger ORDER BY id | Mỗi receipt một lần; nguồn khấu trừ ngay; đợt 2/2 chuyển COMPLETED |
| Hai đợt cùng nguồn | Hai lệnh issue → ledger lock → partial unique source_status ACTIVE | Một đợt thành công, bên kia SOURCE_ALREADY_RESERVED |
| Hủy đua phát hành | cancel/issue → bills và ledger theo thứ tự HD03/HD06 | Chỉ một chuyển hợp lệ; không vừa VOIDED vừa được giữ chỗ |

**Chờ BE:** file `be_seq_*.png`, file nguồn, mức test unit/DB/integration và log. AI bổ sung Activity HT-01; DP bổ sung HT-02 mất mạng/logout. Các ca đồng thời cần được kiểm chứng bằng test cơ sở dữ liệu.

# Phụ lục B. Ma trận truy vết & Tình trạng kiểm chứng {#phu-luc-b}

## B.1. Baseline và mức bằng chứng

Baseline gốc: `c1ac43c`; bản kiểm chứng hiện tại gồm baseline này và FE8 tích hợp trên nhánh `docs/24120219-rp1-final`. Ngày 27/11/2026 đã chạy lại `flutter analyze --no-pub` (exit 0, không lỗi) và `flutter test --no-pub -r expanded` (**112/112 pass, exit 0**), gồm 94 ca baseline và 18 ca FE8. Minh chứng đầy đủ: `docs/git_history/template2/fe8_integration_verification.md`. Bộ 94 test lịch sử vẫn được giữ tại `rp1_fe_report_verification.md`.

| Hạng mục | Minh chứng (baseline `c1ac43c` + FE8) | Kết quả và phạm vi |
| --- | --- | --- |
| FE1 | bills_test.dart 10 ca + state_view_test.dart 1 ca (baseline `c1ac43c`) | 11 unit/widget pass: DTO, số học VND, fixture và trạng thái UI |
| FE2 | fe2_flow_test.dart 15 ca (baseline `c1ac43c`) | 15 widget pass: nhập tay, PERSONAL, chia dư, timeout, kho/bộ lọc và khóa sửa |
| FE6 | ocr_flow_test.dart 14 ca (baseline `c1ac43c`) | 14 unit/widget pass: fixture, sửa lệch 30.000đ, null, lỗi picker và hủy giữ nháp |
| DP1 | app/router_guard_test.dart 3 ca (baseline `c1ac43c`) | 3 guard test pass: chưa đăng nhập, khách và tài khoản |
| DP2 | core/network/dio_api_client_test.dart 7 ca (baseline `c1ac43c`) | 7 test pass qua transport double: JWT, envelope, key, timeout, 401, multipart/bytes và lỗi |
| RemoteBillRepository | features/bills/remote_bill_repository_test.dart 44 ca (baseline `c1ac43c`) | 44 test pass với FakeApiClient: 9 thao tác, query/body/key, DTO và fetchedAt, truyền nguyên exception, chọn provider và cách ly phiên/demo |
| FE8 | features/bills/fe8_flow_test.dart 18 ca | 18 widget pass: bỏ/khôi phục nháp giữ ID, Khách offline qua mock, hủy H01, chặn 2a/2b/2c, giữ key khi timeout, khóa Back và phục hồi VERSION_CONFLICT |
| Tổng | 11 + 15 + 14 + 18 + 3 + 7 + 44 | **112/112 unit và widget test pass**, exit 0, gồm 94 ca baseline + 18 ca FE8 |
| DP3/DP4 | Baseline `c1ac43c` chưa gộp PR #8 (DP3); chưa có SQLite guest repository DP4 | Đăng nhập/OTP đã merge ở PR #8 trên `origin/main` sau baseline; secure storage và lưu offline qua restart chưa kiểm chứng tích hợp trong bản này |
| BE thật | Adapter remote đã có, test sử dụng FakeApiClient | Chưa chạy server thật, DB concurrency hoặc E2E; transaction, quyền tài nguyên và ledger cần kiểm chứng ở BE |
| AI thật | Engine/parser fixture; classifier/suggester stub | Chưa gắn ML Kit và chưa đo accuracy/p95 trên thiết bị |

Các đường dẫn test tính từ `src/mobile_app/test/`. `main.dart` hiện khởi chạy demo; cấu hình tài khoản không demo chọn RemoteBillRepository qua provider. Unit/widget test xác minh hợp đồng client và hành vi giao diện; kiểm chứng server, SQLite và ML Kit được thực hiện trong các đợt tích hợp tương ứng.

**Lệnh kiểm chứng bản tích hợp FE8 (ngày 27/11/2026):**

```powershell
Set-Location E:/exma/src/mobile_app
& C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot analyze --no-pub
& C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot test --no-pub -r expanded
```

## B.2. Ma trận FR-001–FR-047

Nguồn tên yêu cầu và UC: Template 1 mục 3.2.1; nguồn hợp đồng/task: khung Template 2 và work packages. Cột trạng thái sử dụng mức kiểm chứng tại B.1; kết quả tích hợp BE/DP/AI được cập nhật khi có log tương ứng.

| FR | Yêu cầu | UC | Hợp đồng / task | Trạng thái thực tế |
| --- | --- | --- | --- | --- |
| FR-001 | Hệ thống cho phép bắt đầu ở chế độ khách và lưu kho hóa đơn riêng trên thiết bị. | UC-01 | HD02; DP4, FE2/FE7/FE8 | Guard + form guest có test; SQLite khách bền vững còn DP4. |
| FR-002 | Hệ thống cho phép đăng ký tài khoản bằng tên hiển thị, email và mật khẩu. | UC-02 | HD02, HD04; BE2, DP2/DP3/DP4 | DP1/DP2 nền phiên/JWT/401 có test; auth/OTP BE2 và DP3 còn placeholder. |
| FR-003 | Hệ thống xác thực email/mật khẩu, cấp phiên JWT và cho phép đăng xuất. | UC-03 | HD02, HD04; BE2, DP2/DP3/DP4 | DP1/DP2 nền phiên/JWT/401 có test; auth/OTP BE2 và DP3 còn placeholder. |
| FR-004 | Hệ thống đồng bộ dữ liệu cấu trúc của tài khoản trên các thiết bị theo quyền hiện hành. | UC-03, UC-04, UC-05 | HD02, HD04; BE2, DP2/DP3/DP4 | DP1/DP2 nền phiên/JWT/401 có test; auth/OTP BE2 và DP3 còn placeholder. |
| FR-005 | Hệ thống cho phép soạn hóa đơn có tên, ngày mua, nơi mua và người ứng tiền mặc định là chủ hóa đơn. | UC-04 | HD03; BE3, FE2, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-006 | Hệ thống hỗ trợ phạm vi Cá nhân, Chia trực tiếp hoặc một nhóm mà chủ hóa đơn có quyền tham gia. | UC-04 | HD03; BE3, FE2, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-007 | Hệ thống cho phép thêm, sửa và bỏ dòng hàng trước xác nhận, với tên, đơn vị (ly, phần, kg hoặc đơn vị do người lập xác định), đơn giá, số lượng và thành tiền. | UC-04 | HD03; BE3, FE2, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-008 | Hệ thống cho phép chọn ảnh camera/thư viện và nhận dạng bằng Google ML Kit trên thiết bị. | UC-04 | HD05; AI1–AI3, FE6 | FE6 fixture/widget pass; camera/plugin mock; ML Kit/parser thật chưa kiểm chứng. |
| FR-009 | Hệ thống tách dòng hàng, giá và số lượng từ văn bản OCR bằng quy tắc, biểu thức chính quy và heuristic. | UC-04 | HD05; AI1–AI3, FE6 | FE6 fixture/widget pass; camera/plugin mock; ML Kit/parser thật chưa kiểm chứng. |
| FR-010 | Hệ thống hiển thị kết quả nhận dạng và cho chủ kiểm tra, sửa trước xác nhận. | UC-04 | HD05; AI1–AI3, FE6 | FE6 fixture/widget pass; camera/plugin mock; ML Kit/parser thật chưa kiểm chứng. |
| FR-011 | Hệ thống đề xuất phân loại mặt hàng bằng từ khóa và cho chủ điều chỉnh trước xác nhận. | UC-04 | HD05; AI4, FE2/FE6 | FE2 hook + lựa chọn tay có test; AI4/AI5 mặc định stub, chưa kiểm chứng thuật toán thật. |
| FR-012 | Hệ thống cho chọn một hoặc nhiều người hưởng cho từng dòng và chia đều theo VND nguyên. | UC-04, UC-12 | HD03; BE3, FE2/FE3, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-013 | Hệ thống gợi ý người hưởng từ lịch sử chia đã xác nhận trên thiết bị và chỉ áp dụng khi chủ chọn. | UC-04 | HD05; AI5, FE2/FE6, DP4 | FE2 hook + lựa chọn tay có test; AI4/AI5 mặc định stub, chưa kiểm chứng thuật toán thật. |
| FR-014 | Hệ thống cho chủ xem lại, kiểm tra phân bổ và xác nhận hóa đơn chính thức một lần. | UC-04 | HD03; BE3, FE2/FE8, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-015 | Sau xác nhận, hệ thống khóa sửa tài chính tại chỗ và chỉ cho hủy có điều kiện theo FR-046/FR-047. | UC-04, UC-05, UC-10, UC-21 | HD03; BE3, FE2/FE8, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-016 | Hệ thống cung cấp kho, chi tiết hóa đơn và nguồn phân bổ trong phạm vi người dùng được xem. | UC-05 | HD03; BE3, FE2/FE8, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-017 | Hệ thống hỗ trợ lọc kho hóa đơn theo thời gian, phạm vi nhóm/người và trạng thái thanh toán được suy từ nghĩa vụ còn lại. | UC-05 | HD03; BE3, FE2/FE8, DP4 | FE1/FE2 unit/widget và adapter remote pass qua FakeApiClient; BE3/DP4 thật chưa kiểm chứng. |
| FR-018 | Hệ thống chuẩn hóa hoa/thường, dấu tiếng Việt và khoảng trắng để tìm tên mặt hàng chính xác hoặc gần đúng. | UC-06 | HD07; BE6, FE7, AI6, DP4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-019 | Hệ thống cho kết hợp bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và khoảng đơn giá. | UC-06 | HD07; BE6, FE7, AI6, DP4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-020 | Hệ thống hiển thị lịch sử mua, lần gần nhất, nơi mua, số lượng/đơn vị và đơn giá, đồng thời mở được hóa đơn nguồn. | UC-06 | HD07; BE6, FE7, AI6, DP4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-021 | Hệ thống tổng hợp chi tiêu theo tháng và phân loại từ phần hưởng trong hóa đơn đã xác nhận còn hiệu lực. | UC-07 | HD07; BE6, FE7, AI6, DP4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-022 | Hệ thống cho tài khoản tạo nhóm bằng tên và mô tả, đồng thời trở thành chủ nhóm. | UC-08 | HD03, HD04; BE5, FE3 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-023 | Hệ thống hiển thị nhóm, thành viên và vai trò; chủ nhóm được sửa tên/mô tả và mời thêm tài khoản bằng email. | UC-08, UC-09 | HD03, HD04; BE5, FE3 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-024 | Hệ thống cho chủ gửi yêu cầu khai phần đối với hóa đơn chưa xác nhận trong nhóm. | UC-10 | HD03, HD04; BE5, FE3 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-025 | Hệ thống cho thành viên chọn các dòng đã sử dụng và gửi đề nghị cho chủ hóa đơn. | UC-11 | HD03, HD04; BE5, FE3 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-026 | Hệ thống cho chủ duyệt hoặc từ chối đề nghị, tính lại phần chia và thông báo kết quả. | UC-12 | HD03, HD04; BE5, FE3 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-027 | Hệ thống tính khoản phải trả/được nhận từ hóa đơn đã xác nhận còn hiệu lực và trừ số tiền đã được bên nhận xác nhận. | UC-13, UC-14 | HD06; BE4, FE4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-028 | Hệ thống cho xem nguồn nghĩa vụ, khoản còn lại, khoản đã báo chuyển và khoản đã nhận theo quyền. | UC-13 | HD06; BE4, FE4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-029 | Hệ thống cho chọn các hóa đơn xác nhận đủ quyền để tính và xem trước tất toán theo hóa đơn/theo cặp. | UC-14 | HD06; BE4, FE4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-030 | Hệ thống bù trừ trên các nguồn được chọn của một nhóm và đề xuất các khoản chuyển bảo toàn số dư. | UC-14 | HD06; BE4, FE4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-031 | Hệ thống cho phát hành một phương án đã rà soát và thông báo các bên liên quan. | UC-14 | HD06; BE4, FE4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-032 | Hệ thống chặn dùng trùng nghĩa vụ trong nhiều đợt và kiểm tra lại số dư tại thời điểm phát hành. | UC-14, UC-18 | HD06; BE4, FE4 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-033 | Hệ thống cho chủ tài khoản lưu/sửa ngân hàng, tên chủ tài khoản, số tài khoản và ảnh QR nhận tiền của mình. | UC-15 | HD06; BE7, FE5 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-034 | Hệ thống cho bên có khoản phải trả xem và sao chép thông tin nhận tiền liên quan. | UC-16 | HD06; BE7, FE5 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-035 | Hệ thống hiển thị QR nhận tiền và hỗ trợ mở ứng dụng ngân hàng khả dụng. | UC-16 | HD06; BE7, FE5 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-036 | Hệ thống cho đúng bên phải trả báo đã chuyển toàn bộ giá trị một khoản đang mở. | UC-17 | HD01, HD06; BE4, FE5, DP2 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-037 | Hệ thống cho bên nhận xác nhận đã nhận đủ giá trị khoản được báo chuyển. | UC-18 | HD01, HD06; BE4, FE5, DP2 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-038 | Hệ thống cho bên nhận đánh dấu cần đối chiếu khi chưa nhận đủ hoặc chưa tìm thấy tiền. | UC-18 | HD01, HD06; BE4, FE5, DP2 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-039 | Hệ thống áp dụng mỗi xác nhận nhận đủ tối đa một lần với dấu vết và phiên bản giao dịch. | UC-17, UC-18 | HD01, HD06; BE4, FE5, DP2 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-040 | Hệ thống tạo thông báo cho yêu cầu khai phần, kết quả duyệt, xác nhận hoặc hủy hóa đơn, lời mời và khoản thanh toán liên quan. | UC-09, UC-10, UC-12, UC-14, UC-17, UC-18, UC-19 | HD02, HD06; BE7, DP5 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-041 | Hệ thống cho xem danh sách và mở đối tượng từ thông báo sau khi kiểm tra lại quyền và trạng thái. | UC-19 | HD02, HD06; BE7, DP5 | Thiết kế / placeholder; chưa chạy nghiệp vụ thật (BE/DP/AI chủ trì). |
| FR-042 | Hệ thống kiểm tra quyền tài nguyên tại API, đồng bộ, tra cứu, liên kết hóa đơn và thông tin nhận tiền. | UC-03, UC-05, UC-06, UC-09, UC-13, UC-16, UC-19 | HD02, HD03, HD04, HD06, HD07; BE2 và mọi API/client | Guard DP1, JWT/401 DP2 và chọn remote theo phiên có test; quyền tài nguyên server/cache chưa kiểm chứng. |
| FR-043 | Hệ thống lưu các thay đổi tài chính nguyên tử, kiểm tra phiên bản và trả lại trạng thái bền vững khi người dùng tải lại. | UC-04, UC-12, UC-14, UC-18 | HD01, HD03, HD04, HD06; BE3/BE4/BE5, DP2/DP6, FE | FE2 UI-60, DP2 và remote truyền key/lỗi có test; transaction và replay server chưa kiểm chứng. |
| FR-044 | Hệ thống có thể gợi ý mặt hàng thường mua từ lịch sử được phép xem khi chưa có từ khóa. | UC-06 | HD07; BE6, FE7, DP4 (Defer) | Defer FR-044; ngoài nghiệm thu mốc 28/11, không triển khai trong RP1. |
| FR-045 | Chủ bản nháp được bỏ và khôi phục từ Thùng rác; nháp chưa được xác nhận. | UC-20 | HD02, HD03; BE3, DP4, FE8 | UI/controller FE8 và 18 widget test pass qua mock; remote adapter có sẵn. Server BE, DB concurrency và SQLite khách bền vững chưa kiểm chứng tích hợp. |
| FR-046 | Chủ hóa đơn được hủy có lý do khi đã xác nhận nhưng chưa từng là nguồn của đợt đã phát hành và chưa có khoản chờ hoặc thực nhận. | UC-21 | HD03, HD06; BE3/BE4, FE8 | UI/controller FE8 và 18 widget test pass qua mock; remote adapter có sẵn. Server BE, DB concurrency và SQLite khách bền vững chưa kiểm chứng tích hợp. |
| FR-047 | Kiểm tra quyền, phiên bản và trạng thái tiền tại thời điểm xác nhận hủy. | UC-21 | HD03, HD06; BE3/BE4, FE8 | UI/controller FE8 và 18 widget test pass qua mock; remote adapter có sẵn. Server BE, DB concurrency và SQLite khách bền vững chưa kiểm chứng tích hợp. |

## B.3. Thống kê commit cá nhân trên `origin/main`

Theo snapshot lịch sử `origin/main` local trước khi gộp FE8 ngày 27/11/2026 (`git log --no-merges --author="leminhquan0301@gmail.com"`), tác giả **Nguyễn Lê Minh Quân** hiện có **21 commit không tính merge** (gồm **12 commit** trong giai đoạn Template 0–1 và **9 commit** trong đợt Template 2 từ ngày 23/11/2026); mỗi commit tương ứng một đầu ra hoàn chỉnh, không chia nhỏ commit nhân tạo:

| Hash | Ngày | Nội dung commit | Minh chứng / Phạm vi |
| --- | --- | --- | --- |
| `fe80155` | 2026-11-26 | `docs: complete Nguyen Le Minh Quan RP1 frontend design report` | Báo cáo RP1 FE (`NguyenLeMinhQuan_report.md`) và sơ đồ `fe_c4_l3_flutter`, `fe_navigation_flow` |
| `b9d31b2` | 2026-11-26 | `[Nguyen Le Minh Quan - 24120219] feat: connect FE2 to DP2 remote bill API` | `RemoteBillRepository`, chọn provider theo phiên và 44 test (`PR #6`) |
| `10f5bc3` | 2026-11-26 | `docs(report): add Template 2 report skeleton (FE0)` | Khung báo cáo dùng chung `docs/reports/template2/submission/report.md` (`PR #5`) |
| `138e9de` | 2026-11-26 | `docs(contracts): patch HD01-HD04 to v1.0.1` | Chuẩn hóa hợp đồng `HD01`–`HD04` v1.0.1 (`PR #5`) |
| `f4b0da5` | 2026-11-24 | `[Nguyen Le Minh Quan - 24120219] docs: update screen map and add FE test verification` | Đối chiếu `screen-map.md` (82 UI) và log test FE (`PR #3`) |
| `fe07493` | 2026-11-24 | `[Nguyen Le Minh Quan - 24120219] feat: implement FE6 OCR review scaffold` | `OcrScanScreen`, `OcrReviewController` và 14 test `ocr_flow_test.dart` (`PR #3`) |
| `351d3b2` | 2026-11-24 | `[Nguyen Le Minh Quan - 24120219] feat: implement FE2 manual bill flow` | Luồng nhập tay/chia món/UI-60/kho và 15 test `fe2_flow_test.dart` (`PR #3`) |
| `f993bef` | 2026-11-23 | `[Nguyen Le Minh Quan - 24120219] feat: implement FE1 bill domain and mock fixtures` | `ExactQuantity`, `splitAmountVnd`, fixture `H01`/`H02` và 11 test (`PR #3`) |
| `0400f5e` | 2026-11-23 | `docs: add template 2 tasks and technical contracts` | `template2-work-packages.md` và bộ hợp đồng `HD01`–`HD07` v1.0 |
| `dcbf755`..`b3fbbb6` | 29/10–14/11 | 12 commit giai đoạn Template 0 & Template 1 (`b3fbbb6`, `086eaf1`, `9bf5229`, `a1c4e22`, `2831c99`, `ede3e12`, `333d7bf`, `8aeb2aa`, `a5ff715`, `d462505`, `602ebfb`, `dcbf755`) | Đề xuất Template 0, báo cáo & AI log Template 1, công cụ render PDF và lịch sử Git |
