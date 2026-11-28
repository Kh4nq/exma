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

ExMa là ứng dụng Android quản lý hóa đơn, phần chi tiêu và nghĩa vụ giữa những người cùng sử dụng hàng hóa. Chủ hóa đơn nhập tay hoặc rà kết quả OCR, gán phần hưởng rồi xác nhận. Hệ thống tạo sổ nguồn nghĩa vụ, lập phương án bù trừ và ghi nhận tiền thực nhận theo xác nhận của đúng bên nhận.

Tài liệu đặc tả mô hình quan niệm, kiến trúc, dữ liệu và giao diện của ExMa theo phạm vi Template 2. Cơ sở nghiệp vụ gồm BR-01–BR-08, GT-01–GT-10 và UC-01–UC-21 của phân tích yêu cầu. HD01–HD04 phiên bản 1.0.1 quy định giao tiếp, dữ liệu, hóa đơn và tài khoản; HD05–HD07 phiên bản 1.0 quy định AI, tất toán và tra cứu. Thiết kế AI4/AI5 trình bày theo phiên bản tích hợp đã kiểm chứng. Phụ lục B phân biệt phiên bản này với bản nền của hệ thống, các kết quả kiểm thử và giới hạn hiện thực.

MVP dùng VND nguyên, một người ứng là chủ hóa đơn và chia đều từng dòng theo ID người hưởng. FR-044 về gợi ý mặt hàng thường mua được hoãn. Các phương án nhiều ảnh nguồn, ghi nhớ phân loại, chia trọng số, đa tiền tệ và quản lý rời nhóm được trình bày riêng ở mục 3.6 như thiết kế đề xuất.

# 1. Bảng đánh giá thành viên {#chuong-1}

**Bảng 1.1 — Bảng đánh giá thành viên**

| MSSV | Họ tên | Vai trò | % đóng góp | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối và nền tảng Flutter | 100% | |
| 24120189 | Nguyễn Phước Khang | AI trên thiết bị | 100% | |
| 24120219 | Nguyễn Lê Minh Quân | Giao diện Flutter | 100% | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu | 100% | |

Mức đánh giá của mỗi thành viên được tính độc lập trên thang tối đa 100%.

# 2. Mô hình quan niệm {#chuong-2}

## 2.1. Tài khoản, nhóm và hóa đơn

Mô hình quan niệm mô tả ý nghĩa thực thể và lực lượng tham gia. Hình 2.1 và 2.2 dùng ký pháp chân quạ: vạch đứng biểu thị một, vòng tròn biểu thị không bắt buộc và chân quạ biểu thị nhiều. Hóa đơn nháp có thể chưa có dòng hoặc người hưởng. Khi xác nhận, mỗi hóa đơn có ít nhất một dòng hợp lệ và mỗi dòng có tập người hưởng khác rỗng. ERD và ràng buộc vật lý tương ứng nằm ở Chương 4.

![Hình 2.1 — Các thực thể tài khoản, nhóm, hóa đơn và khai phần](images/conceptual_billing.png)

Một tài khoản có thể tạo nhiều nhóm, tham gia nhiều nhóm qua thực thể thành viên và lập nhiều hóa đơn. Nhóm có ít nhất một thành viên khi được tạo, người tạo có vai trò OWNER. Lời mời dành cho một tài khoản xác định và chỉ việc chấp nhận mới tạo thành viên. Challenge email là lần xác minh có thời hạn, gắn với địa chỉ email và có thể tham chiếu tài khoản.

Hóa đơn thuộc một chủ và có thể gắn một nhóm. Trong MVP, chủ cũng là người ứng tiền. Phạm vi PERSONAL chỉ chủ được hưởng, DIRECT chia cho tài khoản đã định danh, GROUP chỉ sử dụng thành viên của nhóm. Một dòng hàng có thể được chia cho nhiều người qua thực thể phân bổ. Quan hệ này ghi số tiền sử dụng, còn nghĩa vụ phải trả chỉ phát sinh sau khi hóa đơn được xác nhận.

Một hóa đơn nhóm có thể mở nhiều đợt thu thập phần dùng theo thời gian. Mỗi đề nghị thuộc một yêu cầu khai, một thành viên và một phiên bản nội dung hóa đơn. Chủ hóa đơn quyết định duyệt hoặc từ chối. Quyền chủ nhóm chỉ áp dụng cho tổ chức nhóm và phương án nhóm, không thay quyền duyệt của chủ hóa đơn.

## 2.2. Sổ nguồn, tất toán và thông báo

![Hình 2.2 — Quan hệ giữa nguồn nghĩa vụ, đợt tất toán và tiền thực nhận](images/conceptual_settlement.png)

Sau xác nhận, mỗi người hưởng khác chủ có thể tạo một nguồn nghĩa vụ trên hóa đơn. Nghĩa vụ ghi bên nợ, bên được nhận, số tiền ban đầu, phần đã trả, phần triệt tiêu và phần còn lại. Phần chủ tự dùng được tính vào chi tiêu mà không sinh nghĩa vụ với chính mình.

Một đợt tất toán chọn các nguồn đủ điều kiện và phân bổ chúng vào các khoản chuyển. Thực thể giữ chỗ bảo vệ nguồn trong lúc đợt có hiệu lực. Mỗi nguồn chỉ có tối đa một giữ chỗ ACTIVE. Một khoản chuyển có thể khấu trừ nhiều nguồn, vì vậy cần thực thể phân bổ nguồn riêng. Khoản chuyển chỉ có tối đa một lần ghi nhận nhận đủ. Đợt triệt tiêu hoàn toàn có thể không có khoản chuyển và không sinh sự kiện nhận tiền.

Hồ sơ nhận tiền thuộc một tài khoản. QR là tài nguyên riêng được bên trả liên quan đọc theo quyền. Thông báo và thiết bị push hỗ trợ người dùng theo dõi nghiệp vụ. Bản ghi idempotency liên kết người thực hiện với một thao tác HTTP đã xử lý.

## 2.3. Các bất biến nghiệp vụ

**Bảng 2.1 — Các bất biến nghiệp vụ**

| Phạm vi | Bất biến |
| --- | --- |
| Dòng hàng | Thành tiền bằng đơn giá nguyên VND nhân số lượng thập phân chính xác. Tổng phần hưởng bằng thành tiền. |
| Hóa đơn | Tổng hóa đơn bằng tổng dòng. Sau CONFIRMED, nội dung tài chính bị khóa sửa. |
| Khai phần | Đề nghị PENDING chưa tạo nợ. Đổi nội dung hoặc bỏ nháp vô hiệu đề nghị chưa duyệt. |
| Nguồn nghĩa vụ | `original − paid_settled − netted_settled = remaining ≥ 0`. Bên nợ khác bên được nhận. |
| Tất toán | Phương án bảo toàn số dư ròng. Giữ chỗ nguồn và phân bổ khoản chuyển có hiệu lực nguyên tử. |
| Tiền thực nhận | Báo chuyển và cần đối chiếu chưa khấu trừ tiền. Nhận đủ khấu trừ nguồn liên kết tối đa một lần. |
| Phiên và quyền | Kho khách, kho tài khoản và dữ liệu nhóm có ranh giới đọc riêng. Ảnh hóa đơn ở thiết bị. |

# 3. Thiết kế kiến trúc {#chuong-3}

## 3.1. Phân rã hệ thống theo chiều dọc

![Hình 3.1 — Cây phân rã chức năng và nền tảng ExMa](images/vertical_decomposition.png)

Ứng dụng Flutter cung cấp lớp trình bày, bộ điều khiển nghiệp vụ, miền tính toán dùng chung và các điểm truy cập dữ liệu. Backend là một Modular Monolith FastAPI dùng chung PostgreSQL. Các module nghiệp vụ cùng triển khai và cùng sử dụng giao dịch cơ sở dữ liệu. Lưu trữ tại máy, kho QR, dịch vụ email, FCM và công cụ vận hành hỗ trợ hai phía.

Bốn năng lực logic trong đề xuất ban đầu được ánh xạ vào sáu module hiện thực. Năng lực hóa đơn gồm `bills` và `search_stats`, năng lực nhóm là `groups`, tất toán là `settlements`, thông báo và hồ sơ nhận tiền là `notifications`. Module `auth` cung cấp danh tính dùng chung.

## 3.2. C4 Model và ranh giới giao tiếp

### 3.2.1. Ngữ cảnh hệ thống

![Hình 3.2 — C4 Level 1, người dùng và dịch vụ ngoài](images/c4_context.png)

Khách quản lý kho cục bộ trên thiết bị. Tài khoản xác thực dùng dữ liệu máy chủ theo quyền trên hóa đơn, nhóm và khoản chuyển. Email chuyển mã xác minh, FCM chuyển thông báo nghiệp vụ sau commit. Khi người dùng mở ngân hàng, giao dịch diễn ra bên ngoài ExMa. Quay lại ứng dụng vẫn yêu cầu bên trả báo chuyển và bên nhận xác nhận thực nhận.

### 3.2.2. Container và lưu trữ

![Hình 3.3 — C4 Level 2, ranh giới thiết bị và máy chủ](images/c4_containers.png)

**Bảng 3.1 — Container và lưu trữ**

| Thành phần | Trách nhiệm | Dữ liệu và giao tiếp |
| --- | --- | --- |
| Flutter Android | Điều hướng, nhập/rà hóa đơn, trạng thái UI, tính toán và gợi ý cục bộ. | REST JSON qua HTTPS, JWT và Idempotency-Key. Native AI qua MethodChannel. |
| SQLite và file cục bộ | Kho khách ghi ngoại tuyến, cache đọc tài khoản, tham chiếu ảnh. | Dữ liệu chia theo namespace. JWT dùng secure storage. |
| FastAPI | Xác thực, quyền tài nguyên, nghiệp vụ hóa đơn, nhóm và tất toán. | SQLAlchemy Session và PostgreSQL. Trả envelope thống nhất. |
| PostgreSQL 16 | Lưu dữ liệu tài khoản, hóa đơn và sổ nguồn bền vững. | PK/FK, CHECK, UNIQUE, index và khóa dòng trong transaction. |
| Kho QR private | Lưu ảnh nhận tiền được chủ tài khoản cung cấp. | API kiểm JWT và quyền, trả bytes với cache private. |
| Email và FCM | Gửi OTP và thông báo sau khi dữ liệu liên quan đã ghi nhận. | Adapter cho môi trường dev và dịch vụ thật khi triển khai. |

### 3.2.3. Thành phần backend

![Hình 3.4 — C4 Level 3 của backend](images/c4_backend.png)

**Bảng 3.2 — Thành phần backend**

| Module | Trách nhiệm và lớp dịch vụ |
| --- | --- |
| `auth` | Kiểm mật khẩu Argon2, challenge email, OTP và JWT HS256. Dependency xác thực cung cấp người dùng hiện hành cho API. |
| `bills` | Soạn nháp, validation phạm vi, tính dòng/phân bổ, xác nhận, thùng rác và hủy có điều kiện. |
| `groups` | Thành viên, lời mời, yêu cầu khai và duyệt đề nghị. Dịch vụ đọc phiên bản nội dung khi tiếp nhận phần dùng. |
| `settlements` | `compute_settlement_plan` tính phương án thuần. Dịch vụ phát hành, giữ nguồn và xác nhận khoản chuyển dùng transaction. |
| `search_stats` | Lọc hóa đơn trong quyền, xếp hạng mặt hàng, lịch sử giá và tổng hợp tháng. |
| `notifications` | Hồ sơ nhận tiền, QR private, thiết bị FCM, thông báo và adapter đẩy sau commit. |

Router nhận DTO, xác thực và chuyển dữ liệu sang service. Service kiểm điều kiện nghiệp vụ, làm việc với Session và trả dữ liệu kết quả. Lớp envelope gắn request ID và thời gian máy chủ. Lỗi nghiệp vụ đi qua cùng cơ chế phản hồi lỗi. Ranh giới giao dịch và mức phù hợp với hợp đồng được đặc tả ở mục 3.5 và Phụ lục B.3.


#### Dịch vụ và DTO nghiệp vụ quan trọng

Các service backend là hàm nhận `Session` và danh tính đã xác thực, không tạo thêm một tầng microservice. DTO Pydantic kiểm kiểu và điều kiện trường; service kiểm quyền, quan hệ và trạng thái trước khi thay dữ liệu.

**Bảng 3.3 — Dịch vụ và DTO nghiệp vụ quan trọng**

| Giao diện / kiểu | Dữ liệu hoặc thao tác quan trọng | Kết quả và ràng buộc |
| --- | --- | --- |
| `BillItemInputSchema` | Tên 1–200 ký tự, đơn vị 1–50 ký tự, giá nguyên không âm, quantity chuỗi, category_code và beneficiary_ids. | Trim tên/đơn vị, mặc định phân loại UNCATEGORIZED và tập hưởng rỗng. Thành tiền và phần chia do service tính lại. |
| `CreateBillRequest`, `UpdateBillRequest` | Tiêu đề 1–300 ký tự, nơi mua tùy chọn, ngày mua, scope, group_id và items. Update thêm expected_version ≥ 1. | Chủ/người ứng lấy từ phiên. Nháp được thiếu phân bổ, xác nhận phải đủ điều kiện tài chính. |
| `VersionActionRequest`, `CancelBillRequest` | expected_version ≥ 1. Hủy thêm reason sau trim dài 1–500 ký tự. | Không nhận trạng thái hoặc tổng tiền do client tự quyết định. |
| `create_draft`, `update_draft`, `confirm_bill` | Tạo, thay nội dung và xác nhận hóa đơn. | Kiểm phạm vi, tính lại dòng/phần hưởng. Confirm sinh ledger trong cùng giao dịch. |
| `open_claim_request`, `submit_claim`, `approve_submission`, `reject_submission` | Mở thu thập, nhận lựa chọn và xử lý đề nghị. | Khóa hóa đơn trước thay nội dung liên quan. DTO/version hiện khác hợp đồng tại Phụ lục B.3. |
| `ObligationInput`, `SettlementPlan` | Đầu vào ID nguồn/hóa đơn, bên nợ/nhận và dư VND. Kết quả gồm tổng gộp, tổng triệt tiêu, tổng chuyển và phân bổ nguồn. | Dataclass bất biến dùng cho bộ tính thuần, độc lập SQL và HTTP. |
| `SettlementPreviewRequest`, `SettlementIssueRequest` | Phạm vi PAIR/GROUP, nhóm hoặc đối tác, bộ lọc hóa đơn/nguồn. Phát hành nhận `SourceSnapshotIn(obligation_id, version)`. | Service đọc lại nguồn để bảo vệ snapshot. Schema hiện vẫn cho source_snapshots vắng mặt, nên không suy ra mọi request đều kiểm version snapshot. |
| `preview_settlement`, `issue_settlement`, `confirm_received` | Xem trước, phát hành và nhận đủ. | Xem trước không giữ nguồn; phát hành và nhận đủ có khóa/transaction, gọi bộ tính và các ràng buộc duy nhất. |

`BillDetailOut` ghép metadata hóa đơn, `items`, `participant_summaries` và `obligations`. Mỗi dòng trả quantity dạng chuỗi, thành tiền nguyên và allocations. Mỗi người có `consumed_vnd`, `paid_advance_vnd` và `net_obligation_vnd = paid_advance_vnd − consumed_vnd`. Giá trị dương biểu thị phần được nhận, giá trị âm biểu thị phần phải trả từ hóa đơn gốc. Số dư hiện hành sau thực nhận được tính riêng từ sổ nguồn. Các trường tổng hợp này không tạo thành một bảng chi tiết hóa đơn thứ hai.

### 3.2.4. Thành phần Flutter

![Hình 3.5 — C4 Level 3 của ứng dụng Flutter](images/c4_flutter.png)

Lớp presentation đọc trạng thái qua provider. Bộ điều khiển giữ dữ liệu đang soạn, thực hiện validation và gọi repository. `BillRepository` cung cấp cùng chín thao tác cho nguồn từ máy chủ, SQLite khách và mock. Ngoài chế độ demo, phiên authenticated chọn `RemoteBillRepository`, phiên guestOffline chọn `GuestBillRepository`. Điểm vào chính của bản đánh giá đang dùng demo với repository mock và phiên mẫu.

**Bảng 3.4 — Thành phần Flutter**

| Interface / lớp | Trạng thái và thao tác chính | Quan hệ |
| --- | --- | --- |
| `SessionState`, `SessionNotifier` | Chế độ phiên, user ID, trạng thái mạng và namespace. Vào khách, khôi phục phiên, đăng xuất. | Router, repository và dữ liệu tại máy dùng cùng phiên. |
| `ApiClient`, `DioApiClient` | GET và các lệnh ghi, multipart, tải bytes. Gắn token, key, giải mã phản hồi và lỗi. | Remote repository phụ thuộc interface. |
| `BillRepository` | Liệt kê, chi tiết, tạo/sửa nháp, xác nhận, bỏ/khôi phục, xem trước hủy và hủy. | Remote gọi API, guest dùng transaction SQLite, mock cung cấp dữ liệu demo. |
| `BillEditorController` | Giữ metadata, dòng, phạm vi và người hưởng, snapshot lần lưu, version và key. | Tính số học, gọi repository và chuyển sang trạng thái chưa rõ kết quả khi timeout. |
| `BillCancelController` | Tải preview, giữ lý do hủy, version/key và trạng thái đối soát. | Tải lại preview khi có xung đột. |
| `DataEnvelope<T>` | Dữ liệu, thời điểm lấy và cờ stale. | Tách dữ liệu cũ khỏi trạng thái máy chủ đã kiểm tra online. |
| `ExactQuantity`, `splitAmountVnd` | Số lượng chính xác và phân đồng dư theo ID. | Dùng cho editor, rà OCR và kho khách. |
| `ExmaLocalDb`, `AccountReadCacheStore`, `LocalBillImageStore` | CSDL cục bộ, cache theo user, đường dẫn ảnh theo namespace và hóa đơn. | Dữ liệu khách và cache tài khoản có bảng riêng. |
| `AuthRepository`, `AuthController` | Đăng ký, đăng nhập, OTP, gửi lại, hồ sơ và đăng xuất. | API qua interface, token qua `SecureTokenStore`. |
| `NotificationRepository`, `RemoteNotificationRepository` | Liệt kê theo bộ lọc và limit/offset; đánh dấu một hoặc tất cả đã đọc; đăng ký/gỡ token thiết bị. | Adapter REST gọi `ApiClient`, không sửa trạng thái hóa đơn hoặc khoản tiền. |
| `NotificationController`, `NotificationsState` | Giữ danh sách, bộ lọc chưa đọc, trạng thái tải/lỗi và lý do chặn điều hướng; cung cấp các lệnh đọc, đánh dấu và mở đích. | Màn thông báo đọc state qua Riverpod; controller gọi repository và API kiểm quyền cho đích có endpoint xác minh. |
| `PushMessagingGateway` | Xin quyền, lấy token và khai báo các stream đổi token, nhận tin khi mở app, mở thông báo. | Interface được inject; cấu hình mặc định là `NoopPushMessagingGateway`, không có kết nối nhận push thật. |

`ApiResponse<T>` chứa dữ liệu cùng request ID và thời gian server. `ApiError` giữ HTTP status, mã, thông báo và lỗi trường. `NetworkUncertainException` giữ key và endpoint của lần ghi chưa rõ kết quả. Các kiểu này được chia sẻ giữa tầng mạng và giao diện để tránh diễn giải một timeout thành thất bại chắc chắn.

`notificationRepositoryProvider` tạo `RemoteNotificationRepository` từ `apiClientProvider`; `notificationControllerProvider` cung cấp state/lệnh cho màn, còn `unreadNotificationCountProvider` đếm mục chưa đọc trong danh sách đang giữ. Nguồn thông báo này gọi API, không dùng `MockBillRepository` dù kho hóa đơn ở điểm vào demo đang dùng mock. Repository có tham số limit/offset, nhưng controller hiện chỉ tải trang đầu mặc định 50 mục; số chưa đọc trên giao diện không phải tổng chưa đọc toàn kho.

Dữ liệu trao đổi gồm `NotificationItemDto` với sáu trường `String` bắt buộc: `id`, `eventType`, `resourceType`, `resourceId`, `title`, `body`; `isRead` là `bool` và `createdAt` là `DateTime`, đều bắt buộc. Khi đọc JSON, các tên nhiều từ tương ứng `event_type`, `resource_type`, `resource_id`, `is_read`, `created_at`; thời điểm được phân tích từ chuỗi. `NotificationListPage` chứa `items: List<NotificationItemDto>`, `unreadCount: int` và `hasMore: bool` mặc định false. Đây là dữ liệu phản hồi và trạng thái đọc, không thêm cột vào bảng thông báo.

`PushPayload` giữ ID thông báo tùy chọn cùng loại sự kiện, loại/ID tài nguyên, tiêu đề và nội dung; bộ đọc chấp nhận cặp tên `type`/`event_type`, `ref_type`/`resource_type`, `ref_id`/`resource_id`. `NotificationTargetRoute` chứa đường dẫn đích và endpoint kiểm quyền tùy chọn. Payload chỉ xác định nơi cần mở, không làm bằng chứng quyền hoặc kết quả nghiệp vụ. Mức tương thích phản hồi client–server và giới hạn vòng đời provider được nêu ở Phụ lục B.3.

### 3.2.5. Nhận dạng và gợi ý trên thiết bị {#ai-kien-truc}

Mô-đun AI hỗ trợ luồng nhập hóa đơn UC-04. Người dùng quét một ảnh, rà kết quả rồi đưa các dòng hợp lệ vào nháp. Trong lúc soạn, hệ thống có thể gợi ý phân loại theo tên món và tổ hợp người hưởng. Nhánh OCR thật xử lý ảnh bằng OpenCV, ML Kit Latin và parser trên thiết bị. Từ điển và gợi ý cũng được xử lý cục bộ. Việc lưu nháp, kiểm tra quyền nghiệp vụ, phân bổ và xác nhận hóa đơn thuộc luồng hóa đơn theo HD02 và HD03.

![Hình 3.6 — C4 L3 của AI trong ứng dụng Flutter](images/ai_c4.png)

Hình 3.6 mô tả phiên bản tích hợp AI: nền xanh là thành phần Dart, asset và adapter lịch sử qua repository; nền vàng là nhánh native dùng trong lab. Thuật toán phân loại và gợi ý chạy trên thiết bị. Nguồn lịch sử tuân theo repository của phiên: dữ liệu demo, kho khách SQLite hoặc dữ liệu tài khoản qua API. Các mức kiểm chứng được phân biệt tại [Phụ lục B](#phu-luc-b).

#### Giao diện và trao đổi dữ liệu

Bảng dưới đây mô tả cách các thành phần trao đổi dữ liệu trong luồng quét và luồng nhập tay. Kiểu dữ liệu và điều kiện hợp lệ được đặc tả ở [mục 4.2.4](#ai-du-lieu).

**Bảng 3.5 — Thành phần AI, giao diện và dữ liệu**

| Thành phần | Trách nhiệm và giao diện | Đầu vào → đầu ra và quan hệ |
| --- | --- | --- |
| Chọn ảnh | `ReceiptImagePicker.pickImage`. `CorrectingReceiptImagePicker` bọc bộ chọn ảnh để gọi bước chỉnh phối cảnh. | Nguồn camera hoặc thư viện → đường dẫn ảnh dành cho OCR, hoặc `null` nếu hủy. Wrapper giữ cả thông tin ảnh gốc và ảnh đã chọn cho OCR. |
| Chỉnh phối cảnh | Plugin Android điều phối `ReceiptPerspective` dùng OpenCV. | Đường dẫn ảnh gốc → quyết định chỉnh và JPEG nếu đạt. Wrapper dùng ảnh gốc khi bước chỉnh từ chối hoặc lỗi. |
| Nhận dạng chữ | `MlKitOcrEngine` triển khai `OcrEngine.recognizeImage` qua adapter Android. | Đường dẫn ảnh → `OcrRawResult` chứa chữ hoặc mã lỗi. Kết quả thành công có thể kèm tọa độ, dùng cho parser bố cục. |
| Parser văn bản | `VietnameseReceiptParser` triển khai `ReceiptParser.parse` và giữ ghi chú nội bộ. | Chữ OCR theo dòng → `OcrParseResult` gồm dòng hàng, cờ rà và tổng. Parser bố cục gọi parser văn bản khi thiếu bằng chứng vị trí. |
| Parser bố cục v3 | `LayoutReceiptParser` triển khai `ReceiptParser.parse`. `analyze` cung cấp thêm bằng chứng và đối soát. | Chữ và tọa độ → dòng/cột đã dựng, dữ liệu rà cho luồng rà OCR và thông tin đối soát cấp hóa đơn. |
| Phân loại | `KeywordCategoryClassifier` triển khai `CategoryClassifier.classify`. | Tên món → `CategorySuggestion` theo từ điển đóng gói. Luồng soạn nháp và hai parser có thể dùng cùng bộ phân loại. |
| Gợi ý người hưởng | `HistoryBeneficiarySuggester` triển khai `BeneficiarySuggester.suggest`. | Tên món, namespace, nhóm và ID được phép → tổ hợp người hưởng, số hóa đơn ủng hộ và lý do, hoặc `null`. |
| Nguồn lịch sử | `BillRepositoryBeneficiaryHistorySource` triển khai `BeneficiaryHistorySource.load`, chỉ gọi `BillRepository`. | Namespace, nhóm → các dòng CONFIRMED cùng allocations từng món. Đọc đủ các trang, bổ sung chi tiết khi thiếu dữ liệu và từ chối nguồn stale hoặc không hợp lệ. |
| Ghép thành phần (composition) | Riverpod cấp classifier đã nạp và nguồn lịch sử theo phiên/repository hiện hành. | Khởi tạo một lần từ asset, thay nguồn khi phiên/repository đổi. Luồng OCR mặc định vẫn dùng cặp mock. |
| Rà và soạn nháp | `OcrReviewController` quản lý vùng rà. Luồng soạn nháp quản lý dòng hàng của nháp. | Luồng rà OCR nhận `OcrParseResult` và chỉ trả `BillItemInput` sau khi áp dụng. Luồng soạn nháp nhận dòng mới và để người dùng quyết định người hưởng. |

![Hình 3.7 — Các interface và lớp thực hiện AI](images/ai_interfaces.png)

Mũi tên tam giác nét đứt chỉ quan hệ triển khai giao diện. Hai parser có thể dùng chung `CategoryClassifier` và đều trả `OcrParseResult` theo cùng hợp đồng cho màn rà OCR.

#### Phát hiện giấy, chỉnh phối cảnh và nhận dạng

**OpenCV.** Mục đích là đưa vùng giấy nghiêng về mặt phẳng chữ nhật khi có đủ bằng chứng biên. Đầu vào là đường dẫn ảnh. Wrapper lấy ảnh từ picker, thử giữ một bản nguyên byte với `retainOriginal`, rồi gọi `correctImage` qua `exma.ai/receipt`. Kotlin giải mã theo EXIF với giới hạn kích thước, thu nhỏ khung dò, chuyển xám, làm mờ và tìm cạnh Canny. Contour và xấp xỉ đa giác tạo ứng viên tứ giác. Bộ lọc kiểm tra hình học, phần biên được hỗ trợ và tương phản ở hai phía cạnh. Phần xếp hạng gộp các ứng viên chồng lấp và từ chối khi hai ứng viên tốt nhất quá sát điểm. Với ứng viên được chấp nhận, bốn góc được ánh xạ về bitmap nguồn, tính phép biến đổi phối cảnh và ghi JPEG riêng vào cache. Với ảnh không có vùng giấy đủ tin cậy, vùng giấy mơ hồ, OpenCV thiếu hoặc xử lý lỗi, wrapper trả ảnh gốc khả dụng. Lỗi từ picker được chuyển lên màn rà OCR.

**ML Kit.** Mục đích là lấy chữ và tọa độ từ đường dẫn ảnh do picker trả. `MlKitOcrEngine` gọi `recognizeLatin` trên cùng channel. Plugin Android giải mã ảnh theo EXIF, chạy bộ nhận dạng Latin đóng gói trên worker tuần tự và trả toàn văn, danh sách dòng, cây block–line–element. Adapter kiểm kiểu phản hồi. Chữ hợp lệ kèm geometry hợp lệ cho `PositionedOcrResult`; chữ hợp lệ thiếu geometry vẫn cho `OcrRawResult` thành công. Chữ rỗng hoặc chỉ có khoảng trắng trả `noTextDetected`. Đường dẫn rỗng hoặc ảnh hỏng trả `imageUnreadable`; lỗi quyền trả `permissionDenied`; plugin hoặc engine thiếu trả `engineUnavailable`; phản hồi sai kiểu hoặc lỗi không ánh xạ trả `unknown`. Luồng rà OCR cho chọn lại hoặc nhập tay khi lỗi.

#### Từ kết quả nhận dạng đến dữ liệu rà

**Parser văn bản.** Mục đích là trích dòng hàng từ `fullText` hoặc `lines` khi thiếu toàn văn. Parser chỉ phân tích lượt nhận dạng thành công và bỏ đầu vào JSON dạng fixture. Nó tách tiêu đề, siêu dữ liệu, tổng in, điều chỉnh và thanh toán trước khi diễn giải dòng món. Các quy tắc nhận dạng cột tab/dấu đứng, biểu thức `SL × giá`, hoặc hậu tố số theo cấu trúc dòng. Tên đang chờ có thể nối với dòng số ngay sau đó. Sau khi đọc số và phân loại tên món, parser tạo từng `ParsedReceiptItem` cùng lý do rà và giữ dòng gốc; trường không đủ bằng chứng để xác định nhận `null`. Ví dụ mẫu HD05 dạng chữ `Pizza 1x180.000 180.000` cho SL `"1"`, đơn giá 180.000 VND, thành tiền 180.000 VND. Với tên kéo dài qua nhiều dòng hoặc văn bản đã bị xếp theo cột, quy tắc nối có thể mất tên hay không dựng được món, như các ca ở Phụ lục B.

**Parser bố cục v3.** Mục đích là tận dụng vị trí ô trên ảnh thay vì phụ thuộc thứ tự đọc do SDK trả. Đầu vào ưu tiên `PositionedOcrResult`. Nếu hình học không dựng được hoặc thiếu cả nhãn cột lẫn bằng chứng số ở các hàng ứng viên, `LayoutReceiptParser` dùng đường văn bản. Các bước chính:

1. Duyệt vùng chữ, ưu tiên element đủ tọa độ hoặc lấy cả line; ước lượng độ nghiêng từ góc dòng, gom token theo tung độ đã bù nghiêng và sắp theo hoành độ trong mỗi dải. Dải cạnh tranh giữ dấu mơ hồ.
2. Nhận diện nhãn tên, SL, đơn giá, thành tiền và các vai trò phụ như đơn vị hoặc STT. Tách siêu dữ liệu, vùng món, tổng in và ghi chú. Ghép tên xuống dòng khi vị trí và khoảng cách cung cấp đủ bằng chứng.
3. Gán cột theo vị trí nhãn và các trục số lặp theo hàng. Khi thiếu nhãn, chỉ suy vai trò nếu có bằng chứng độc lập như nhiều hàng đồng dạng và tích SL × giá khớp số in. Trường hợp tranh cột, trùng cột hoặc chưa gán được số giữ bằng chứng để rà. Ví dụ, khi `14,000` và `14 000` nằm ở hai cột tiền thì số lượng vẫn `null`, đơn giá là 14.000 VND, có cờ `missingQuantity`. Ở ca khác, `1,250` nằm trong cột SL được xác nhận nên đọc là `"1.250"` và nhân 12.000 thành 15.000 VND.
4. Tách thành tiền quan sát với thành tiền tính. Nếu cả hai có và khác nhau, gắn `totalMismatch`; số, vị trí hoặc vai trò chưa rõ có thể sinh `priceLowConfidence`. Xuất DTO HD05 cho luồng rà OCR; `analyze()` giữ riêng `evidence`, `notes` và `balance` cho kiểm chứng.

**Quy tắc số và tổng.** Cả hai parser dùng SL thập phân dương theo `ExactQuantity` (tối đa 8 chữ số nguyên, 4 chữ số lẻ) và tiền VND nguyên không âm trong miền int64. Tiền có dấu phân nhóm hợp lệ được đọc thành số nguyên; đơn giá hoặc SL thiếu vẫn `null`. Tích có phần lẻ VND sinh `nonIntegerLineTotal`; tràn miền sinh cờ cần rà. Tổng tính chỉ cộng các tích hợp lệ. Với layout, `lineTotalVnd` có thể giữ thành tiền in khi thiếu tích; khi đó luồng rà OCR vẫn yêu cầu sửa dữ liệu thiếu. Parser văn bản giữ tổng in nếu các ứng viên số nhất quán. Layout ưu tiên nhãn tổng thanh toán hơn tổng thường và giữ `null` nếu các ứng viên cùng hạng xung đột. `discrepancyVnd` bằng tổng in trừ tổng tính, có dấu. Đối soát nội bộ của layout xét riêng các khoản điều chỉnh đọc được như chiết khấu hoặc phụ thu trước tổng in. Khoản mơ hồ có thể khiến đối soát chưa kết luận được. Các khoản điều chỉnh được giữ làm ghi chú, tách khỏi dòng hàng.

**Đầu ra và giới hạn.** Không có dòng cho `failedNoItems`. Dòng cần rà, chênh tổng hoặc ghi chú có vấn đề có thể đưa kết quả về `partialReviewRequired`; các dòng đọc đủ điều kiện cho `readyForReview`. Ghi chú cấp hóa đơn nằm ở chi tiết phân tích của AI. Màn rà OCR hiện hiển thị cảnh báo dòng, tổng in và chênh lệch, nên một ghi chú riêng cấp hóa đơn có thể chưa hiện thành cảnh báo cụ thể trên màn. Giá trị sai ngay từ OCR, ảnh mất chữ, nhãn bị biến dạng hoặc bố cục ít hàng vẫn có thể làm kết quả thiếu/lệch.

#### Phân loại từ khóa

Mục đích là gợi ý một mã nhóm HD01 từ tên món. Loader nhận asset và kiểm phiên bản, đủ mã nhóm, mã duy nhất, nhãn hiển thị và danh sách từ khóa hợp lệ. Cả từ khóa lẫn tên món được chuyển thường, bỏ dấu tiếng Việt (kể cả dấu kết hợp), đổi đ thành d, thay chuỗi ký tự ngoài `[a-z0-9]` bằng một khoảng trắng và trim theo HD07. So khớp cụm nguyên từ bằng khoảng trắng ở hai biên. Khi nhiều cụm khớp, chọn cụm nhiều từ nhất, sau đó cụm chuẩn hóa dài hơn. Nếu vẫn hòa, giữ cụm gặp trước theo thứ tự nhóm và từ khóa trong asset. Ví dụ, cụm `nước rửa chén` khớp `UTILITIES` vì có nhiều từ hơn từ khóa `nước`. `taxi giày` và `giày taxi` cùng chọn `TRANSPORT` theo thứ tự asset. Tên ngoài từ điển trả `UNCATEGORIZED`; asset sai schema làm loader báo `FormatException`. Phương pháp phụ thuộc độ phủ từ khóa và độ đúng của tên. Luồng soạn nháp gợi ý khi nhập tên mới và giữ lựa chọn thủ công hoặc phân loại của dòng đã có. Luồng rà OCR cho sửa phân loại do parser đưa ra; màn sửa OCR giữ lựa chọn đó khi người dùng chỉnh tên.

#### Gợi ý tổ hợp người hưởng theo lịch sử

**Nguồn lịch sử qua repository.** `BillRepositoryBeneficiaryHistorySource` gắn với namespace của một phiên và repository được provider cấp. Adapter kiểm namespace trước khi đọc, gọi `listBills` với `limit = 100` và tăng `offset` theo số bản ghi thực nhận cho đến trang rỗng. Trang ngắn chưa được coi là hết lịch sử vì repository có thể giới hạn kích thước trang. ID hóa đơn rỗng hoặc lặp giữa các trang làm lượt đọc báo lỗi, tránh vòng lặp hoặc kết quả thiên lệch.

Adapter chỉ chiếu hóa đơn CONFIRMED có `groupId` khớp chính xác; `null` chỉ chọn hóa đơn ngoài nhóm. Tên món và người hưởng lấy từ từng dòng cùng allocations của dòng đó, giữ nguyên `billId`. Danh sách người tham gia hóa đơn không thay thế allocations. Khi thiếu món, tên hoặc tập phân bổ hợp lệ, adapter gọi `getBillDetail`, kiểm lại ID, trạng thái, nhóm và dữ liệu. Tập phân bổ phải có ID khác rỗng, không trùng và tổng phần tiền bằng thành tiền dòng. Nếu chi tiết vẫn thiếu, repository báo lỗi hoặc envelope là stale, toàn lượt gợi ý báo không tải được, không trả lịch sử thành công một phần.

Adapter không giữ cache riêng, không truy cập HTTP/SQLite trực tiếp và không thực hiện thao tác ghi hóa đơn. Provider theo dõi phiên và repository, vô hiệu nguồn cũ khi thay đổi; lượt đọc đang chờ cũng bị từ chối khi nguồn đã hết hiệu lực. Việc đọc chỉ bắt đầu khi người dùng bấm yêu cầu gợi ý, không quét kho khi gõ tên.

**Xếp hạng tổ hợp.**

Mục đích là đưa ra một tổ hợp từng xuất hiện cho đúng món và phạm vi hiện hành. Luồng soạn nháp truyền tên, namespace phiên, `groupId` và danh sách `allowedParticipantIds`. Thuật toán thực hiện như sau:

1. Chuẩn hóa tên theo HD07 và lập tập ID cho phép. Trả `null` sớm nếu tên chuẩn hóa, namespace hoặc tập ID không có dữ liệu dùng được.
2. Gọi `source.load` với namespace và nhóm. Chỉ giữ dòng có namespace và nhóm khớp chính xác (`null` là hóa đơn không nhóm), `BillStatus.confirmed`, `billId` khác trắng, tên chuẩn hóa khớp chính xác và tập người hưởng khác rỗng. Mọi ID trong tổ hợp phải thuộc tập cho phép. Tổ hợp có ID ngoài phạm vi bị loại cả tổ hợp.
3. Bỏ ID trùng, sắp tăng dần theo `String.compareTo` và nhóm theo tổ hợp. Mỗi `billId` chỉ góp một lượt cho mỗi tổ hợp. Chọn tổ hợp có nhiều hóa đơn nhất. Khi hòa, so lần lượt ID đã sắp tăng dần; nếu cùng tiền tố thì tổ hợp ngắn hơn đứng trước.
4. Trả `BeneficiarySuggestion` với ID được chọn, số hóa đơn ủng hộ và lý do hiển thị. Không có ứng viên thì trả `null`. Nếu nguồn ném lỗi, luồng soạn nháp báo chưa tải được gợi ý và giữ thao tác chọn tay.

Ví dụ, hóa đơn `1` có hai dòng cùng tổ hợp An–Chi và hóa đơn `2` dùng tên biến thể `CÀ  PHÊ, ĐEN`. Hai hóa đơn đóng góp hai lượt, nên `[an, chi]` thắng tổ hợp của hóa đơn `3` có một lượt. Luồng soạn nháp nhận gợi ý mà chưa đổi danh sách đã chọn. Chỉ khi người dùng bấm **Dùng gợi ý**, hộp thoại lọc lại theo các ID đang được phép, cập nhật lựa chọn rồi chờ **Lưu món**. Nút gợi ý áp dụng cho phạm vi ngoài PERSONAL; dòng OCR đến cùng hộp thoại luồng soạn nháp sau khi đưa vào nháp.

#### Composition và quyền quyết định của người dùng

**Bảng 3.6 — Các composition AI và phạm vi hiện thực**

| Composition | Thành phần được chọn | Trạng thái ở T2 |
| --- | --- | --- |
| `aiManualEntryOverrides` | Inject classifier thật và `HistoryBeneficiarySuggester` với adapter qua `BillRepository`. Luồng rà OCR giữ `MockOcrService` cho cả engine và parser. | Điểm vào của phiên bản tích hợp sử dụng composition này. Cấu hình demo đọc đúng `MockBillRepository`; ngoài demo, provider chọn repository khách hoặc tài khoản theo phiên. |
| `aiReceiptOverrides` | Dùng lại cấu hình nhập tay, đồng thời chọn bộ chỉnh ảnh, ML Kit và parser bố cục v3 cho OCR. | Nhánh nhận dạng native đã có source và lab riêng. Chưa được bật mặc định trong app chính; nối Android hoàn chỉnh thuộc lộ trình MVP. |

Ở phiên bản tích hợp, điểm vào gọi `WidgetsFlutterBinding.ensureInitialized()` trước `loadAiCategoryClassifier()`. Từ điển được nạp một lần khi khởi tạo rồi inject vào provider. Nếu asset không đọc được hoặc sai schema, ứng dụng báo lỗi khởi tạo và hiển thị thông báo rõ ràng, không âm thầm thay bằng classifier giả. Nguồn `InMemoryBeneficiaryHistory` phục vụ kiểm thử lõi; composition ứng dụng dùng adapter repository.

Màn soạn loại kết quả đến muộn nếu tên hoặc nguồn gợi ý đã đổi. Khi phiên/repository đổi, gợi ý đang chờ và tổ hợp đang hiển thị mất hiệu lực, còn lựa chọn sửa tay được giữ. Yêu cầu mới xóa gợi ý cũ trước khi đọc; lỗi nguồn hiển thị thông báo cho phép tiếp tục chọn tay. Chỉ **Dùng gợi ý** thay tập chọn trong hộp thoại và **Lưu món** mới đưa lựa chọn vào nháp.

Luồng rà OCR giữ kết quả tách khỏi nháp và cho sửa hoặc xóa từng dòng. `canApply` yêu cầu còn ít nhất một dòng và tất cả dòng qua kiểm tra, gồm cờ rà đã xử lý và thành tiền khớp phép nhân. Chênh tổng in vẫn được hiển thị khi có và riêng chênh tổng không khóa nút áp dụng. Khi người dùng áp dụng, `appendOcrItems` nối các dòng vào cuối bản nháp còn chỉnh được và chuyển bước gán người hưởng. PERSONAL gán chủ hóa đơn theo quy tắc luồng soạn nháp/HD03; các phạm vi khác bắt đầu với tập người hưởng rỗng. Hủy OCR hoặc rời màn trước khi áp dụng giữ nháp đang soạn. Luồng OCR kết thúc ở nháp; xác nhận hóa đơn là thao tác riêng. Luồng hoạt động và trạng thái OCR được mô tả tại [Phụ lục A.3](#ai-luong-ocr).

## 3.3. Các quyết định kiến trúc và mẫu thiết kế

**Bảng 3.7 — Các quyết định kiến trúc và mẫu thiết kế**

| Cơ chế | Vị trí áp dụng và lý do |
| --- | --- |
| Repository | `BillRepository` tách giao diện khỏi nguồn remote, guest và mock. Mỗi nguồn duy trì cùng thao tác nghiệp vụ. |
| Dependency Injection | Riverpod cấp phiên, token store, API client, repository và các bộ xử lý AI. Kiểm thử thay nguồn bằng đối tượng giả hoặc SQLite FFI. |
| Adapter | `DioApiClient`, `MlKitOcrEngine`, `EmailSender` và `FcmSender` chuyển giao thức ngoài sang giao diện nghiệp vụ. `BillRepositoryBeneficiaryHistorySource` chiếu hóa đơn được phép đọc thành lịch sử AI5, giữ ranh giới repository. |
| Wrapper xử lý ảnh | `CorrectingReceiptImagePicker` giữ giao diện picker, thêm chỉnh phối cảnh và đường quay về ảnh gốc. |
| Snapshot yêu cầu | Editor sao chép input khi bắt đầu ghi, giữ version và key. Thử lại dùng cùng ý nghĩa thao tác dù trạng thái UI đã đổi. |
| Kiểm phiên bản và khóa dòng | Version chống ghi đè. Khóa dòng bảo vệ việc kiểm tra và chuyển trạng thái nguồn/đợt trong cùng giao dịch. |
| Vùng rà cách ly | `OcrReviewController` giữ bản sao dòng OCR. Chỉ thao tác áp dụng trả dữ liệu về editor. |
| Cách ly namespace | Kho khách độc lập tài khoản. Cache và ảnh được truy cập bằng khóa phiên, đối tượng. |

Trong cấu hình tài khoản, token được cấp cho client qua `TokenStore`. `SecureTokenStore` dùng kho bảo mật của Android, còn nguồn in-memory dùng khi kiểm thử. Khi đăng xuất, `AuthController` giữ ID user cũ, gọi đăng xuất repository, xóa token/phiên rồi gọi `clearForUser` cho user đó. Danh sách kho, thùng rác và chi tiết được vô hiệu để lần đọc sau lấy lại dữ liệu. Lỗi dọn SQLite được bắt để tiếp tục đăng xuất; vì vậy việc kết thúc phiên không bảo đảm mọi lần dọn cache đều thành công. Kho khách được giữ riêng. Mất mạng của tài khoản vẫn giữ namespace tài khoản, và dữ liệu stale không làm bằng chứng xác nhận một lần ghi đã thành công.

## 3.4. Thuật toán và vòng đời nghiệp vụ

### 3.4.1. Tính dòng và chia đồng dư

Đầu vào là số lượng dương có tối đa bốn chữ số lẻ, đơn giá VND không âm và tập ID người hưởng duy nhất. `ExactQuantity` quy số lượng về BigInt theo đơn vị 1/10000. Tích chỉ hợp lệ khi chia hết cho 10.000 và kết quả nằm trong miền int64. Ví dụ 0,33 × 10.000 cho 3.300 VND, còn 0,3333 × 10.001 có phần lẻ VND nên bị từ chối.

Với thành tiền T và n người, tính q = T div n và r = T mod n. Sắp ID ASCII tăng dần, r người đầu nhận q + 1, các người còn lại nhận q. Tổng phân bổ bằng T. Ví dụ 100.000 VND chia ba người có ID An < Bình < Chi cho kết quả 33.334, 33.333 và 33.333 VND. Thứ tự chọn và người ứng không thay thứ tự phân đồng dư.

PERSONAL luôn có duy nhất chủ hóa đơn hưởng. DIRECT yêu cầu tài khoản hợp lệ. GROUP yêu cầu cả chủ và người hưởng thuộc nhóm hiện tại. Backend kiểm lại những điều kiện này ở tạo, sửa và xác nhận. Dữ liệu nháp có thể chưa đủ người hưởng, nhưng khi xác nhận mọi dòng phải hợp lệ.

### 3.4.2. Hai phiên bản và vòng đời khai phần

`version` tăng khi nội dung hoặc trạng thái hóa đơn thay đổi. `content_version` chỉ tăng khi thay tên, đơn vị, số lượng, giá, thêm/xóa dòng hoặc đổi phạm vi/nhóm. Chỉ đổi tập người hưởng và duyệt phần dùng giữ nguyên phiên bản nội dung.

Thành viên gửi đề nghị với phiên bản nội dung đang nhìn thấy. Vì vậy chủ duyệt phần của Bình không làm đề nghị của Chi lỗi chỉ do version chung tăng. Chủ duyệt kiểm cả version chung và phiên bản nội dung. Chủ đóng yêu cầu thủ công ngăn đề nghị mới nhưng giữ PENDING hiện hành để xử lý. Đổi nội dung hoặc bỏ nháp đóng yêu cầu và chuyển đề nghị chưa duyệt thành SUPERSEDED. Khôi phục nháp giữ nội dung và ID, không làm sống lại đề nghị đã vô hiệu.

Xác nhận hóa đơn kiểm quyền chủ, version, mọi dòng và tập người hưởng, đồng thời chặn yêu cầu OPEN hoặc đề nghị PENDING. Trong một giao dịch, hệ thống khóa hóa đơn, tính lại phân bổ, chuyển CONFIRMED và tạo nghĩa vụ cho người hưởng khác chủ có phần lớn hơn 0. Chi tiết sau xác nhận là dữ liệu đọc, các thao tác hủy tuân theo điều kiện riêng.

### 3.4.3. Bù trừ và phân bổ nguồn

Mục đích là tạo phương án chuyển tiền bảo toàn số dư từ những nghĩa vụ OPEN được chọn. Đầu vào gồm ID nguồn, người nợ, người được nhận và phần còn lại. Tính `net(i) = tổng được nhận − tổng phải trả` và kiểm tổng net bằng 0. Sắp bên nợ và bên nhận giảm dần theo trị tuyệt đối số dư, hòa điểm theo ID. Ghép hai đầu bằng số nhỏ hơn của phần phải trả và phần được nhận, lặp đến khi hết số dư.

Mỗi khoản chuyển được gắn nguồn theo hai vòng. Vòng đầu ưu tiên nguồn có cùng cặp nợ–nhận. Vòng sau dùng nguồn còn lại liên quan đến một trong hai đầu rồi những nguồn khác theo ID tăng dần. Phần không phân bổ vào chuyển tiền là phần triệt tiêu. Phương án được kiểm tra bảo toàn số dư và tổng, không cam kết cực tiểu toàn cục về số lần chuyển.

Khi phát hành, đọc lại nguồn dưới khóa, kiểm trạng thái/version của snapshot, tạo đợt, giữ chỗ và khoản chuyển trong cùng giao dịch. Nguồn không còn OPEN hoặc đã giữ chỗ dẫn đến lỗi và yêu cầu xem trước lại. Triệt tiêu toàn bộ sinh `COMPLETED_BY_NETTING`, đưa nguồn về SETTLED, không tạo khoản chuyển 0 VND hay tiền thực nhận giả. Cách lưu giữ chỗ và thời điểm ghi triệt tiêu của phiên bản hiện tại được nêu ở Phụ lục B.3.

### 3.4.4. Nhận đủ và cập nhật tức thì

Bên trả chuyển UNREPORTED hoặc DISPUTED sang PENDING_CONFIRMATION khi báo chuyển. Bên nhận có thể đánh dấu DISPUTED hoặc xác nhận nhận đủ từ PENDING_CONFIRMATION/DISPUTED. Chỉ lần nhận đủ mới ghi `payment_receipts`, chuyển khoản thành CONFIRMED và cộng phần phân bổ vào `paid_settled_vnd`.

Ví dụ H01 có An ứng 360.000 VND, phần dùng của An/Bình/Chi lần lượt 90.000/180.000/90.000 VND. Khi An nhận đủ khoản Chi 90.000 VND, nguồn của Chi hết ngay, số dư là An +180.000, Bình −180.000, Chi 0 VND. Đợt còn ISSUED với tiến độ 1/2. Sau khoản thứ hai, đợt hoàn tất. Nhận một phần, nhận vượt và đảo sự kiện nhận đủ nằm ngoài MVP.

### 3.4.5. Tra cứu, lịch sử giá và thống kê

Chuẩn hóa theo HD07 gồm chữ thường, bỏ dấu tiếng Việt, đổi đ thành d, thay ký tự ngoài a–z và 0–9 bằng khoảng trắng, gộp và trim. Hợp đồng xếp bốn mức gồm khớp chính xác, tiền tố, chuỗi con và gần đúng trigram với ngưỡng 0,30. Sắp mức tăng dần, điểm giảm dần, ngày mua mới hơn rồi ID tăng dần. Kết quả chỉ gồm hóa đơn CONFIRMED trong quyền đọc.

Bốn bộ lọc được kết hợp đồng thời theo ngày, nơi mua, phân loại và khoảng đơn giá. Khoảng đảo phải được báo tại form và API. Lịch sử giá nhóm theo đơn vị, ví dụ ly và túi hiển thị thành hai chuỗi riêng. Thống kê tháng cộng phần phân bổ của chính người dùng trên hóa đơn CONFIRMED theo ngày mua, trình bày tiền đã ứng riêng. Khoản chuyển trả nợ không được cộng thành chi tiêu lần hai. Bản backend hiện tại có khác biệt về xếp hạng và mức chi tiết thống kê tại Phụ lục B.3.

## 3.5. An toàn dữ liệu, giao tiếp và vận hành

### 3.5.1. Danh tính và quyền tài nguyên

Đăng ký nhận tên, email và mật khẩu ít nhất tám ký tự. Mật khẩu được băm Argon2 tại server. Đăng nhập đúng mật khẩu mới tạo challenge OTP sáu số, thời hạn 300 giây, tối đa năm lần sai và thời gian gửi lại tối thiểu 60 giây. Gửi lại vô hiệu mã cũ. JWT chỉ được cấp sau khi OTP hợp lệ, có thời hạn mặc định bảy ngày và hết hạn yêu cầu đăng nhập lại. Phản hồi bước đăng ký/đăng nhập gồm challenge_id, purpose, masked_email, expires_in_seconds và resend_after_seconds. Xác minh gửi challenge_id, purpose và code; gửi lại chỉ cần challenge_id. Token trả access_token, token_type, expires_at và user gồm id, email, display_name. Đăng xuất xóa phiên tại thiết bị.

**Bảng 3.8 — Danh tính và quyền tài nguyên**

| Thao tác | Điều kiện quyền theo thiết kế |
| --- | --- |
| Đọc nháp riêng | Chủ hóa đơn. Nháp GROUP chỉ mở cho thành viên khi đang thu thập phần dùng. |
| Tạo/sửa/xác nhận/bỏ/khôi phục/hủy | Chủ hóa đơn, đúng trạng thái và version. |
| Mở/đóng yêu cầu, duyệt phần | Chủ hóa đơn. Thành viên gửi phần dùng của chính mình. |
| Nhóm và lời mời | Thành viên đọc nhóm, OWNER sửa và mời. Người nhận lời mời quyết định phản hồi. |
| Phát hành nhóm | OWNER nhóm. Phương án theo cặp do một bên liên quan phát hành. |
| Báo chuyển | Đúng bên phải trả. |
| Nhận đủ / đối chiếu | Đúng bên được nhận. |
| QR private | Chủ sửa hồ sơ của mình. Bên liên quan khoản chuyển đọc theo quyền, ngoài quyền được ẩn. |

Quyền được kiểm lại ở API, truy vấn kho, liên kết từ thông báo và thao tác tải QR. Guard chỉ kiểm khả năng vào route. Nháp chưa gửi khai không được lộ qua danh sách hoặc chi tiết. Phạm vi đọc được thiết kế theo cùng chính sách ở máy chủ và cache. Mức đáp ứng hiện tại nằm ở Phụ lục B.3.

### 3.5.2. Idempotency, timeout và transaction

Client sinh UUIDv4 làm Idempotency-Key trước thao tác ghi và giữ cùng key, payload, version khi chưa rõ kết quả. Controller khóa sửa và Back ở màn đối soát. Với confirm đã có ID, client đọc trạng thái online, chấp nhận CONFIRMED hoặc gửi lại confirm cũ nếu vẫn DRAFT. Nếu lần create/save chưa có ID chắc chắn, client gửi lại snapshot cùng key. Dữ liệu stale không dùng làm căn cứ đối soát.

Thiết kế HD01 đặt unique trên actor, method, path và key. Hash dùng JSON chuẩn hóa giữ thứ tự mảng. Transaction nhận key trước nghiệp vụ, chờ tranh key tối đa ba giây, lưu snapshot 2xx và commit cùng thay đổi. Cùng hash trả lại snapshot, khác hash trả `IDEMPOTENCY_PAYLOAD_MISMATCH`. Khóa hết hạn chờ trả `IDEMPOTENCY_IN_PROGRESS`. Retention tối thiểu bảy ngày là yêu cầu thiết kế. Hiện thực helper và phạm vi áp dụng chưa đạt đủ các điều kiện này, được ghi riêng ở Phụ lục B.3.

Khi nhận đủ, thứ tự khóa là đợt → khoản chuyển → nguồn nghĩa vụ theo ID. Receipt có unique theo transfer. Khi phát hành, khóa nguồn và partial unique index bảo vệ một giữ chỗ ACTIVE. Khi sửa hoặc khai phần, khóa hóa đơn trước khi xét nội dung. Ghi thông báo trong giao dịch nghiệp vụ, gọi FCM sau commit, nên lỗi dịch vụ ngoài không đảo dữ liệu tài chính đã ghi.

### 3.5.3. Dữ liệu cục bộ, lỗi và triển khai

Kho khách chạy ngoại tuyến với SQLite. Cache tài khoản là dữ liệu đọc theo user ID, có thời điểm lấy và cờ cũ ở lớp trình bày. Logout đã gọi dọn cache theo user cũ, vô hiệu kho/thùng rác/chi tiết và giữ kho khách. Lỗi dọn SQLite không chặn kết thúc phiên; giới hạn của đường cache tự động nằm tại Phụ lục B.3. Ảnh hóa đơn ở thiết bị, QR nhận tiền ở vùng private máy chủ. API QR chỉ trả PNG/JPEG tối đa 5 MB và không cache công khai.

Dio dùng base URL theo môi trường, timeout kết nối và nhận, header nền tảng, JWT và error envelope. Lỗi 401 xóa phiên, 403/404 ngoài quyền làm dữ liệu đọc tương ứng mất hiệu lực theo thiết kế. Field error giữ cạnh trường nhập, xung đột phiên bản yêu cầu tải lại. Phản hồi JSON thành công có `data` và `meta`, danh sách hóa đơn, nhóm, lời mời đến và đợt tất toán nằm ở `data.items`. Ảnh QR dùng bytes.

Backend chạy bằng Docker Compose, PostgreSQL và Caddy HTTPS. Biến môi trường cấp secret, cấu hình SMTP, Firebase và vùng QR. Log truy cập JSON ghi request ID, đường dẫn, status và thời gian xử lý. Bản dev dùng adapter console. Cấu hình CI lọc thay đổi theo module, chạy phân tích/kiểm thử Flutter hoặc lint/kiểm thử Python và tổng hợp trạng thái qua gate chung. Có cấu hình CI không thay thế kết quả thực thi của một phiên bản.

Sao lưu dùng dump nén PostgreSQL và checksum. Bản khôi phục được nạp vào cơ sở dữ liệu cô lập, đối chiếu số bản ghi, tổng tiền và bất biến ledger. Thiết kế vận hành đặt sao lưu ngoài máy chủ, retention 30 bản hằng ngày, RPO 24 giờ và RTO 4 giờ. Mức đã đo được phân biệt ở Phụ lục B.

## 3.6. Lộ trình tích hợp và thiết kế đề xuất cho MVP {#ai-mvp-de-xuat}

Lộ trình MVP phân biệt đường OCR native đã có source/lab nhưng chưa nối vào app chính với các chức năng mở rộng mới ở mức thiết kế đề xuất. Các phương án mở rộng không thay đổi schema và phạm vi T2 hiện hành; chúng chưa được xác nhận là phạm vi nghiệm thu. Các khác biệt hợp đồng và giới hạn kiểm chứng được trình bày riêng tại Phụ lục B.3.

### 3.6.1. Tích hợp OCR native vào app chính

Đường tích hợp tiếp theo kết nối plugin Android, picker/chỉnh phối cảnh, ML Kit và parser với vùng rà hiện có. Thiết kế giữ nhận dạng tại máy, đường quay về ảnh gốc, xử lý lỗi quyền/ảnh và thao tác hủy giữ nháp. Việc chọn composition OCR thật đi cùng kiểm chứng trên Android mục tiêu về vòng đời ứng dụng, trạng thái ngoại tuyến, tài nguyên ảnh và thời gian từ chọn ảnh tới màn rà. Source và kết quả lab đã có không thay thế bằng chứng cho toàn chuỗi này. AI4/AI5 tiếp tục dùng các interface hiện hành, còn người dùng quyết định áp dụng dòng và xác nhận hóa đơn riêng.

### 3.6.2. Nhiều ảnh nguồn cho một nháp hóa đơn

Người dùng tạo một nháp, chọn ảnh đầu rồi có thể thêm ảnh chụp những đoạn của cùng hóa đơn dài. Việc kiểm ảnh lặp và phần chồng lấn chỉ xét trong nháp đang soạn. Dùng lại ảnh cũ để tạo nháp mới vẫn là thao tác bình thường. Phương án này hỗ trợ hóa đơn dài có nhiều ảnh nguồn, chưa khẳng định đáp ứng toàn bộ ý nhận dạng nhiều hóa đơn. Tự phân nhóm một đợt ảnh thuộc nhiều hóa đơn là hướng nghiên cứu riêng.

![Hình 3.8 — Nhiều ảnh cho một nháp và phương án nhận dạng, đề xuất MVP chưa triển khai](images/proposal_multi_image.png)

Đầu tiên kiểm hash để nhận ra đúng tệp đã thêm trong nháp. Ảnh chụp lại hoặc hai đoạn giao nhau cần bằng chứng chữ và vị trí để gợi ý. Hash không nhận diện được mọi ảnh chụp cùng một hóa đơn. Tiếp đó lấy OCR còn hạn hoặc nhận dạng ảnh, gợi ý thứ tự và vùng chồng lấn, rồi để người dùng bỏ ảnh, đổi thứ tự hoặc giữ riêng phần chưa chắc. Tổng hợp kết quả đã rà trước khi parser tách dòng và đối chiếu tổng.

Mỗi dòng giữ liên kết đến ảnh/vùng nguồn. Tổng in xuất hiện trên nhiều ảnh được đối chiếu như cùng một tổng, không cộng lặp. Hai dòng cùng tên và giá có thể là hai món thật, nên không tự xóa nếu thiếu bằng chứng cùng một dòng in. Khi áp dụng, so với phần nguồn đã áp dụng trong nháp để người dùng giữ hoặc xác nhận cập nhật, tránh âm thầm nối lại cùng bộ dòng. Hủy bổ sung giữ dữ liệu nháp trước đó. Thuật toán và ngưỡng ghép chưa có số đo xác nhận.

### 3.6.3. Cache OCR

Thời hạn dự kiến là sáu tiếng, có thể cấu hình và điều chỉnh sau đo đạc. Khóa gồm namespace, hash ảnh và phiên bản OCR/tiền xử lý, phân biệt ảnh gốc với biến thể đã chỉnh khi đầu vào nhận dạng khác. Cache lưu chữ và geometry gốc, dữ liệu người dùng sửa nằm trong nháp.

Cache hit chỉ tiết kiệm lượt nhận dạng. Áp dụng món vẫn do người dùng quyết định và cache không ngăn tạo nháp mới từ ảnh đã dùng. Hết hạn thì nhận dạng lại. Bộ nhớ đệm có cách ly namespace, giới hạn dung lượng và dọn dữ liệu. Dung lượng và ngưỡng dọn chưa được đo.

### 3.6.4. Ghi nhớ chỉnh sửa phân loại cá nhân

Khi người dùng chủ động đổi phân loại, ứng dụng đề nghị lưu tên và phân loại thành quy tắc. Chỉ xác nhận lưu mới ghi quy tắc, mỗi lần gõ hoặc lần sửa đã hủy không cập nhật kho. Quy tắc được tra theo namespace và tên chuẩn hóa HD07, ưu tiên làm gợi ý trước từ điển chung.

![Hình 3.9 — Lưu và sử dụng quy tắc phân loại cá nhân, đề xuất MVP chưa triển khai](images/proposal_category_rules.png)

Người dùng được chọn phân loại khác, sửa hoặc xóa quy tắc. Mỗi tài khoản và kho khách dùng tập quy tắc riêng. Đề xuất chỉ ghi nhớ phản hồi có kiểm soát về phân loại, không sửa số lượng, đơn giá, thành tiền hoặc tổng theo lịch sử. AI5 hiện suy tổ hợp người hưởng từ hóa đơn CONFIRMED, có mục đích và đầu vào khác việc ghi nhớ phân loại. Huấn luyện lại OCR chưa thuộc thiết kế này.

### 3.6.5. Chia theo trọng số và phần trăm

Phương án mở rộng có ba chế độ EQUAL, RATIO và PERCENTAGE. RATIO nhận trọng số nguyên dương. PERCENTAGE nhận phần trăm tới hai số lẻ, đổi thành điểm cơ bản với tổng 10.000. Với tổng T và trọng số w, tính sàn `q(i) = floor(T × w(i) / tổng w)`, phần dư phân từng 1 VND theo ID tăng dần. EQUAL tương ứng mọi trọng số bằng 1.

Ví dụ 100.000 VND theo trọng số 2–1–1 cho 50.000–25.000–25.000 VND. Với 100.001 VND và phần trăm 33,34–33,33–33,33, phần sàn là 33.340–33.330–33.330, dư một VND cho ID đầu. Hướng này cần dữ liệu chế độ và trọng số trong phân bổ. Schema T2 hiện chỉ lưu số tiền chia đều.

### 3.6.6. Hóa đơn ngoại tệ và quản lý thành viên

Phương án ngoại tệ giữ sổ nguồn và tất toán ở VND, lưu nguyên tệ bằng đơn vị nhỏ nhất và khóa tỷ giá khi xác nhận. Tổng và dòng quy đổi dùng số thập phân chính xác với quy tắc round-half-up. Chênh giữa tổng quy đổi và tổng dòng được phân theo thứ tự dòng, phần giảm chỉ áp trên dòng dương. Giá VND tham chiếu của một đơn vị có thể không nhân ra đúng tổng dòng vì làm tròn, nên validation ngoại tệ cần dựa trên số tiền nguyên tệ. Ví dụ 0,01 USD × 2 với tỷ giá 25.450 VND/USD cho tổng dòng 509 VND, trong khi đơn giá hiển thị làm tròn là 255 VND. Cơ chế này chưa thay validation VND hiện tại.

Đề xuất rời/gỡ thành viên bảo toàn lịch sử. Server kiểm nghĩa vụ OPEN/RESERVED, khoản chuyển chưa CONFIRMED và đề nghị chưa xử lý trước khi cho rời. Chủ nhóm chuyển quyền trước khi rời nhóm còn thành viên khác. Mọi kiểm tra diễn ra cùng giao dịch với thay đổi tư cách thành viên. Các thao tác rời, gỡ, bàn giao và lưu trữ thuộc MR-07, chưa có trong luồng MVP hiện hành.

### 3.6.7. Phương án OCR API để đánh giá

MVP có thể đánh giá một đường nhận dạng trực tuyến tùy chọn nhằm khảo sát khả năng cải thiện chất lượng. Đây chưa phải quyết định áp dụng. HD05 hiện yêu cầu nhận dạng ngoại tuyến, vì vậy lựa chọn API gắn với quyết định điều chỉnh yêu cầu và chính sách xử lý ảnh, gồm phạm vi gửi, lưu giữ, xóa ảnh và sự đồng ý của người dùng trước khi gửi. Việc đánh giá so sánh độ đúng trên tập ảnh có nhãn, độ trễ, chi phí và hành vi khi mất mạng. Phương án đánh giá chưa ấn định nhà cung cấp, model hoặc mục tiêu độ chính xác.

Nhánh API nét đứt ở Hình 3.8 biểu thị phương án đánh giá, không phải đường đang chạy hoặc yêu cầu đã phê duyệt. Kiến trúc nhận dạng hiện hành vẫn là tại máy; cặp OCR mock trong app chính được giữ cho đến khi đường tích hợp tương ứng được kiểm chứng.

# 4. Thiết kế dữ liệu {#chuong-4}

## 4.1. Sơ đồ dữ liệu

PostgreSQL giữ dữ liệu tài khoản và nghiệp vụ dùng chung. Hình 4.1–4.4 chia ERD vật lý theo nhóm để đọc được trên trang A4. Sơ đồ thể hiện khóa, quan hệ và các trường trạng thái chính. Tất cả cột, kiểu và điều kiện nằm trong mục 4.2. SQLite giữ ba miền cục bộ độc lập như Hình 4.5.

![Hình 4.1 — ERD PostgreSQL, tài khoản và nhóm](images/pg_accounts_groups.png)

![Hình 4.2 — ERD PostgreSQL, hóa đơn và khai phần](images/pg_bills_claims.png)

![Hình 4.3 — ERD PostgreSQL, nguồn nghĩa vụ và tất toán](images/pg_ledger_settlements.png)

![Hình 4.4 — ERD PostgreSQL, hồ sơ nhận tiền và hạ tầng](images/pg_support.png)

Bảng `users` được lặp ở Hình 4.4 để thể hiện FK của nhóm hỗ trợ. Các FK sang người dùng hoặc nhóm không lặp hình ở panel khác vẫn được đặc tả đầy đủ trong bảng cột. Quan hệ vật lý không tự bao hàm mọi điều kiện nghiệp vụ như số dòng tối thiểu khi xác nhận.

![Hình 4.5 — SQLite cục bộ và các miền dữ liệu](images/sqlite_schema.png)

## 4.2. Đặc tả dữ liệu

### 4.2.1. Kiểu dữ liệu, tên và các trường suy diễn

**Bảng 4.1 — Kiểu dữ liệu, tên và các trường suy diễn**

| Dữ liệu | PostgreSQL | JSON / SQLite / Dart | Quy tắc |
| --- | --- | --- | --- |
| ID | `VARCHAR(36) COLLATE "C"` | String / TEXT | ID chuẩn theo HD01 là UUIDv7 chữ thường. Backend đang sinh UUIDv4. Guest dùng ID ASCII ổn định. |
| Tiền | `BIGINT` | Integer / INTEGER / int64 | VND nguyên. Số dư ròng có thể âm, giá và phân bổ không âm. |
| Số lượng | `NUMERIC(12,4)` | Chuỗi / TEXT / số lượng chính xác | Dương, tối đa tám số nguyên và bốn số lẻ. Tích với đơn giá phải nguyên VND. |
| Ngày mua | `DATE` | `YYYY-MM-DD` | Không múi giờ, dùng làm kỳ thống kê. |
| Thời điểm | `TIMESTAMPTZ` | ISO-8601 UTC / TEXT | Thời điểm sự kiện, độc lập ngày mua. |
| Phiên bản | `INTEGER` | Integer | Bắt đầu 1, tăng theo chính sách hai phiên bản. |

Các bảng sau đặc tả schema hiện có gồm 20 bảng PostgreSQL và sáu bảng SQLite. Dấu “—” trong cột mặc định nghĩa là không có default tại CSDL. FK PostgreSQL dùng ON DELETE RESTRICT để giữ tham chiếu lịch sử. Unique và CHECK của từng bảng được ghi ngay dưới bảng cột. Các kiểm tra tổng liên dòng, vai trò, trạng thái và số tiền được thực hiện ở service/transaction, ngoài khả năng của CHECK một dòng.

**Bảng 4.2 — Ánh xạ tên vật lý và tên trong hợp đồng**

| Tên ở khái niệm hoặc hợp đồng cũ | Tên hiện tại / ánh xạ |
| --- | --- |
| `scope_type` | Cột và API dùng `scope`. |
| `claim_proposals` | Bảng `claim_submissions`. URL `claim-proposals` và khóa `proposal_id` vẫn dùng ở hợp đồng review. |
| `receipt_confirmations` | Bảng `payment_receipts`. |
| API khoản chuyển `from_user_id`, `to_user_id` | Cột `transfer_items.payer_id`, `payee_id`. |
| HD06 số tiền xác nhận | Cột `payment_receipts.received_amount_vnd`. |

`group_name`, danh sách dòng, phần theo người, trạng thái thanh toán và đợt đang hiệu lực là dữ liệu join/tổng hợp khi trả hóa đơn. `total_transfer_count` và `confirmed_transfer_count` được tính từ khoản chuyển, chưa có cột lưu trong `settlement_batches`. Schema hiện tại chưa có `netted_amount_vnd` ở giữ chỗ và `applied_at` ở phân bổ nguồn. Thiết kế của HD06 và cách hiện thực đã được phân biệt ở Phụ lục B.3.

### 4.2.2. PostgreSQL

Bốn migration khởi tạo 19 bảng, thêm mô tả nhóm, bổ sung chỉ mục tìm kiếm với extension pg_trgm và thêm bảng thiết bị push. Sự có mặt của GIN index chưa đồng nghĩa implementation tra cứu đã sử dụng xếp hạng SQL theo HD07.

#### `users`

Tài khoản và danh tính đăng nhập.

**Bảng 4.3 — Đặc tả bảng `users`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `email` | `VARCHAR(255)` | Không / — | UNIQUE. Địa chỉ email đăng nhập hoặc xác minh. |
| `display_name` | `VARCHAR(120)` | Không / — | Tên hiển thị. |
| `password_hash` | `TEXT` | Không / — | Mật khẩu đã băm, không trả trong DTO. |
| `is_verified` | `BOOLEAN` | Không / false | Email đã xác minh. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `updated_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm cập nhật. |

#### `email_challenges`

Lần xác minh email, trạng thái thử và thời hạn mã.

**Bảng 4.4 — Đặc tả bảng `email_challenges`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `user_id` | `VARCHAR(36), COLLATE "C"` | Có / — | FK → users.id. Tài khoản liên quan. |
| `email` | `VARCHAR(255)` | Không / — | Địa chỉ email đăng nhập hoặc xác minh. |
| `purpose` | `VARCHAR(16)` | Không / — | Mục đích REGISTER hoặc LOGIN. |
| `code_hash` | `TEXT` | Không / — | Băm mã OTP. |
| `attempts` | `INTEGER` | Không / 0 | Số lần nhập mã sai. |
| `expires_at` | `TIMESTAMPTZ` | Không / — | Thời điểm hết hiệu lực. |
| `consumed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm mã đã dùng/vô hiệu. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |

CHECK tại cơ sở dữ liệu gồm `purpose IN ('REGISTER', 'LOGIN')`, `attempts >= 0`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_email_challenges_email_purpose` trên `(email, purpose)`.

#### `groups`

Bối cảnh chia chi phí do một tài khoản tạo.

**Bảng 4.5 — Đặc tả bảng `groups`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `name` | `VARCHAR(120)` | Không / — | Tên nhóm. |
| `description` | `TEXT` | Có / — | Mô tả nhóm. |
| `owner_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Chủ nhóm. |
| `is_archived` | `BOOLEAN` | Không / false | Cờ lưu trữ, chưa có luồng lưu trữ nhóm trong MVP. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `updated_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm cập nhật. |

CHECK tại cơ sở dữ liệu gồm `version >= 1`.

#### `group_members`

Quan hệ thành viên và vai trò trong nhóm.

**Bảng 4.6 — Đặc tả bảng `group_members`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `group_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → groups.id. Nhóm của bản ghi, bắt buộc tồn tại. |
| `user_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Tài khoản liên quan. |
| `role` | `VARCHAR(16)` | Không / — | Vai trò OWNER hoặc MEMBER. |
| `joined_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm gia nhập. |

CHECK tại cơ sở dữ liệu gồm `role IN ('OWNER', 'MEMBER')`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(group_id, user_id)`, index `ix_group_members_user_id` trên `(user_id)`.

#### `group_invitations`

Lời mời và quyết định của người được mời.

**Bảng 4.7 — Đặc tả bảng `group_invitations`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `group_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → groups.id. Nhóm của bản ghi, bắt buộc tồn tại. |
| `inviter_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Tài khoản gửi lời mời. |
| `invitee_user_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Tài khoản nhận lời mời. |
| `status` | `VARCHAR(16)` | Không / PENDING | Trạng thái vòng đời. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `responded_at` | `TIMESTAMPTZ` | Có / — | Thời điểm phản hồi lời mời. |

CHECK tại cơ sở dữ liệu gồm `status IN ('PENDING', 'ACCEPTED', 'DECLINED')`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_group_invitations_invitee_status` trên `(invitee_user_id, status)`.

#### `bills`

Thông tin, phạm vi và vòng đời hóa đơn.

**Bảng 4.8 — Đặc tả bảng `bills`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `owner_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Chủ hóa đơn. |
| `payer_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Người ứng, bằng chủ hóa đơn trong T2. |
| `scope` | `VARCHAR(16)` | Không / — | PERSONAL, DIRECT hoặc GROUP. |
| `group_id` | `VARCHAR(36), COLLATE "C"` | Có / — | FK → groups.id. Nhóm của hóa đơn GROUP, null cho PERSONAL/DIRECT. |
| `title` | `TEXT` | Không / — | Tiêu đề. |
| `merchant_name` | `TEXT` | Có / — | Nơi mua. |
| `purchase_date` | `DATE` | Không / — | Ngày dùng lọc và thống kê. |
| `total_amount_vnd` | `BIGINT` | Không / 0 | Tổng thành tiền dòng. |
| `status` | `VARCHAR(16)` | Không / DRAFT | Trạng thái vòng đời. |
| `claim_status` | `VARCHAR(16)` | Không / NONE | Tình trạng thu thập phần dùng. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `content_version` | `INTEGER` | Không / 1 | Phiên bản nội dung tính tiền/phạm vi. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `updated_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm cập nhật. |
| `confirmed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm xác nhận. |
| `trashed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm bỏ nháp. |
| `cancel_reason` | `TEXT` | Có / — | Lý do hủy hóa đơn. |
| `cancelled_by` | `VARCHAR(36), COLLATE "C"` | Có / — | FK → users.id. Người thực hiện hủy. |
| `cancelled_at` | `TIMESTAMPTZ` | Có / — | Thời điểm hủy. |

CHECK tại cơ sở dữ liệu gồm `payer_id = owner_id`, `scope IN ('PERSONAL', 'DIRECT', 'GROUP')`, `(scope = 'GROUP' AND group_id IS NOT NULL) OR (scope IN ('PERSONAL', 'DIRECT') AND group_id IS NULL)`, `total_amount_vnd >= 0`, `status IN ('DRAFT', 'TRASHED', 'CONFIRMED', 'CANCELLED')`, `claim_status IN ('NONE', 'COLLECTING', 'CLOSED')`, `version >= 1`, `content_version >= 1`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_bills_owner_status_date` trên `(owner_id, status, purchase_date)`, index `ix_bills_group_status` trên `(group_id, status)`, index `ix_bills_status_purchase_date` trên `(status, purchase_date)`.

#### `bill_items`

Nội dung từng dòng và giá trị tính tiền.

**Bảng 4.9 — Đặc tả bảng `bill_items`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `bill_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → bills.id. Hóa đơn nguồn. |
| `sort_order` | `INTEGER` | Không / 0 | Thứ tự dòng. |
| `name` | `VARCHAR(200)` | Không / — | Tên mặt hàng. |
| `normalized_name` | `VARCHAR(200)` | Không / — | Tên đã chuẩn hóa phục vụ tra cứu. |
| `unit` | `VARCHAR(50)` | Không / — | Đơn vị so sánh giá. |
| `unit_price_vnd` | `BIGINT` | Không / — | Đơn giá nguyên VND. |
| `quantity` | `NUMERIC(12,4)` | Không / — | Số lượng thập phân dương. |
| `line_total_vnd` | `BIGINT` | Không / — | Thành tiền dòng. |
| `category_code` | `VARCHAR(32)` | Không / UNCATEGORIZED | Mã phân loại HD01. |

CHECK tại cơ sở dữ liệu gồm `unit_price_vnd >= 0`, `quantity > 0`, `line_total_vnd >= 0`, `category_code IN ('FOOD_DRINK', 'GROCERIES', 'TRANSPORT', 'UTILITIES', 'ENTERTAINMENT', 'SHOPPING', 'HEALTH', 'TRAVEL', 'UNCATEGORIZED')`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_bill_items_bill_id_sort` trên `(bill_id, sort_order)`, GIN `ix_bill_items_normalized_name_trgm` dùng `gin_trgm_ops`, index `ix_bill_items_category_price` trên `(category_code, unit_price_vnd)`.

#### `item_allocations`

Phần sử dụng của mỗi người trên dòng.

**Bảng 4.10 — Đặc tả bảng `item_allocations`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `bill_item_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → bill_items.id. Dòng hàng được chia. |
| `beneficiary_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Người sử dụng phần hàng. |
| `share_amount_vnd` | `BIGINT` | Không / — | Phần tiền sử dụng của người hưởng. |

CHECK tại cơ sở dữ liệu gồm `share_amount_vnd >= 0`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(bill_item_id, beneficiary_id)`, index `ix_item_allocations_beneficiary` trên `(beneficiary_id)`.

#### `claim_requests`

Đợt thu thập phần sử dụng của hóa đơn.

**Bảng 4.11 — Đặc tả bảng `claim_requests`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `bill_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → bills.id. Hóa đơn nguồn. |
| `bill_content_version` | `INTEGER` | Không / — | Snapshot phiên bản nội dung hóa đơn. |
| `status` | `VARCHAR(16)` | Không / OPEN | Trạng thái vòng đời. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `closed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm đóng yêu cầu. |

CHECK tại cơ sở dữ liệu gồm `status IN ('OPEN', 'CLOSED')`, `bill_content_version >= 1`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_claim_requests_bill_status` trên `(bill_id, status)`.

#### `claim_submissions`

Đề nghị của thành viên trên snapshot nội dung.

**Bảng 4.12 — Đặc tả bảng `claim_submissions`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `claim_request_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → claim_requests.id. Yêu cầu khai phần. |
| `bill_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → bills.id. Hóa đơn nguồn. |
| `member_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Thành viên gửi đề nghị. |
| `bill_content_version` | `INTEGER` | Không / — | Snapshot phiên bản nội dung hóa đơn. |
| `selected_item_ids_json` | `TEXT` | Không / — | Mảng ID dòng được chọn, lưu chuỗi JSON. |
| `status` | `VARCHAR(16)` | Không / PENDING | Trạng thái vòng đời. |
| `reject_reason` | `TEXT` | Có / — | Lý do từ chối. |
| `submitted_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm gửi đề nghị. |
| `reviewed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm xử lý đề nghị. |
| `reviewed_by` | `VARCHAR(36), COLLATE "C"` | Có / — | FK → users.id. Người duyệt/từ chối. |

CHECK tại cơ sở dữ liệu gồm `status IN ('PENDING', 'APPROVED', 'REJECTED', 'SUPERSEDED')`, `bill_content_version >= 1`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_claim_submissions_request_member` trên `(claim_request_id, member_id, status)`.

#### `obligation_ledger`

Nghĩa vụ nguồn sinh sau xác nhận và các phần đã khấu trừ.

**Bảng 4.13 — Đặc tả bảng `obligation_ledger`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `bill_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → bills.id. Hóa đơn nguồn. |
| `debtor_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Bên có nghĩa vụ phải trả. |
| `creditor_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Bên được nhận từ nguồn. |
| `original_amount_vnd` | `BIGINT` | Không / — | Giá trị nguồn khi sinh. |
| `paid_settled_vnd` | `BIGINT` | Không / 0 | Phần khấu trừ bằng tiền nhận đủ. |
| `netted_settled_vnd` | `BIGINT` | Không / 0 | Phần triệt tiêu do bù trừ. |
| `remaining_amount_vnd` | `BIGINT` | Không / — | Phần nguồn chưa được khấu trừ theo phương trình ledger. |
| `status` | `VARCHAR(16)` | Không / OPEN | Trạng thái vòng đời. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `updated_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm cập nhật. |

CHECK tại cơ sở dữ liệu gồm `debtor_id <> creditor_id`, `original_amount_vnd > 0`, `paid_settled_vnd >= 0`, `netted_settled_vnd >= 0`, `remaining_amount_vnd >= 0`, `original_amount_vnd - paid_settled_vnd - netted_settled_vnd = remaining_amount_vnd`, `status IN ('OPEN', 'RESERVED', 'SETTLED', 'VOIDED')`, `version >= 1`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(bill_id, debtor_id)`, index `ix_obligation_debtor_status` trên `(debtor_id, status)`, index `ix_obligation_creditor_status` trên `(creditor_id, status)`.

#### `settlement_batches`

Đợt tất toán có hiệu lực.

**Bảng 4.14 — Đặc tả bảng `settlement_batches`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `scope` | `VARCHAR(16)` | Không / — | PAIR hoặc GROUP. |
| `group_id` | `VARCHAR(36), COLLATE "C"` | Có / — | FK → groups.id. Nhóm của đợt GROUP, null cho PAIR. |
| `created_by` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Người phát hành đợt. |
| `status` | `VARCHAR(32)` | Không / ISSUED | Trạng thái vòng đời. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `completed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm hoàn tất. |

CHECK tại cơ sở dữ liệu gồm `scope IN ('PAIR', 'GROUP')`, `status IN ('ISSUED', 'COMPLETED_BY_NETTING', 'COMPLETED')`, `version >= 1`.

#### `settlement_batch_sources`

Giữ chỗ phần nguồn được dành cho chuyển tiền.

**Bảng 4.15 — Đặc tả bảng `settlement_batch_sources`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `batch_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → settlement_batches.id. Đợt tất toán. |
| `obligation_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → obligation_ledger.id. Nguồn nghĩa vụ. |
| `reserved_amount_vnd` | `BIGINT` | Không / — | Phần nguồn đang dành cho chuyển tiền. |
| `source_status` | `VARCHAR(16)` | Không / ACTIVE | ACTIVE hoặc SETTLED. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |

CHECK tại cơ sở dữ liệu gồm `source_status IN ('ACTIVE', 'SETTLED')`, `reserved_amount_vnd > 0`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(batch_id, obligation_id)`, UNIQUE index `uq_active_source_reservation` trên `(obligation_id)` với điều kiện `source_status = 'ACTIVE'`.

#### `transfer_items`

Khoản chuyển đề xuất từ một bên trả tới bên nhận.

**Bảng 4.16 — Đặc tả bảng `transfer_items`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `batch_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → settlement_batches.id. Đợt tất toán. |
| `payer_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Bên trả khoản chuyển. |
| `payee_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Bên nhận khoản chuyển. |
| `amount_vnd` | `BIGINT` | Không / — | Giá trị khoản chuyển. |
| `status` | `VARCHAR(32)` | Không / UNREPORTED | Trạng thái vòng đời. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `reported_at` | `TIMESTAMPTZ` | Có / — | Thời điểm báo chuyển. |
| `confirmed_at` | `TIMESTAMPTZ` | Có / — | Thời điểm xác nhận. |

CHECK tại cơ sở dữ liệu gồm `payer_id <> payee_id`, `amount_vnd > 0`, `status IN ('UNREPORTED', 'PENDING_CONFIRMATION', 'DISPUTED', 'CONFIRMED')`, `version >= 1`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_transfer_items_batch_id` trên `(batch_id)`.

#### `transfer_source_allocations`

Phân bổ giá trị khoản chuyển về nguồn nghĩa vụ.

**Bảng 4.17 — Đặc tả bảng `transfer_source_allocations`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `transfer_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → transfer_items.id. Khoản chuyển liên quan. |
| `obligation_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → obligation_ledger.id. Nguồn nghĩa vụ. |
| `allocated_amount_vnd` | `BIGINT` | Không / — | Giá trị khoản chuyển gắn với nguồn. |

CHECK tại cơ sở dữ liệu gồm `allocated_amount_vnd > 0`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(transfer_id, obligation_id)`.

#### `payment_receipts`

Lần bên nhận xác nhận nhận đủ một khoản chuyển.

**Bảng 4.18 — Đặc tả bảng `payment_receipts`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `transfer_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → transfer_items.id. Khoản chuyển liên quan. |
| `confirmed_by` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Bên nhận xác nhận. |
| `received_amount_vnd` | `BIGINT` | Không / — | Số tiền nhận đủ được ghi nhận. |
| `confirmed_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm xác nhận. |

CHECK tại cơ sở dữ liệu gồm `received_amount_vnd > 0`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(transfer_id)`.

#### `payment_profiles`

Thông tin nhận tiền của tài khoản.

**Bảng 4.19 — Đặc tả bảng `payment_profiles`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `user_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Tài khoản liên quan. |
| `bank_name` | `VARCHAR(120)` | Có / — | Tên ngân hàng. |
| `account_number` | `VARCHAR(64)` | Có / — | Số tài khoản nhận tiền. |
| `account_holder` | `VARCHAR(120)` | Có / — | Tên chủ tài khoản. |
| `qr_storage_key` | `TEXT` | Có / — | Khóa ảnh ở kho private. |
| `version` | `INTEGER` | Không / 1 | Phiên bản của tài nguyên. |
| `updated_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm cập nhật. |

CHECK tại cơ sở dữ liệu gồm `version >= 1`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(user_id)`.

#### `device_tokens`

Định danh thiết bị nhận push của người dùng.

**Bảng 4.20 — Đặc tả bảng `device_tokens`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `user_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Tài khoản liên quan. |
| `fcm_token` | `TEXT` | Không / — | UNIQUE. Token thiết bị FCM. |
| `platform` | `VARCHAR(16)` | Không / — | Nền tảng thiết bị. |
| `updated_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm cập nhật. |

CHECK tại cơ sở dữ liệu gồm `platform IN ('ANDROID', 'IOS', 'WEB')`.

Ràng buộc và chỉ mục bổ sung gồm index `ix_device_tokens_user_id` trên `(user_id)`.

#### `notifications`

Thông báo nghiệp vụ và trạng thái đã đọc.

**Bảng 4.21 — Đặc tả bảng `notifications`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `user_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Tài khoản liên quan. |
| `event_type` | `VARCHAR(64)` | Không / — | Loại sự kiện nghiệp vụ. |
| `resource_type` | `VARCHAR(32)` | Không / — | Loại đối tượng liên kết. |
| `resource_id` | `VARCHAR(36), COLLATE "C"` | Không / — | ID đối tượng, được kiểm quyền khi mở. |
| `event_dedup_key` | `VARCHAR(128)` | Không / — | Khóa chống thông báo lặp. |
| `title` | `VARCHAR(200)` | Không / — | Tiêu đề. |
| `body` | `TEXT` | Không / — | Nội dung thông báo. |
| `is_read` | `BOOLEAN` | Không / false | Đã đọc hay chưa. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(event_dedup_key)`, index `ix_notifications_user_read_created` trên `(user_id, is_read, created_at)`.

#### `idempotency_records`

Snapshot kết quả HTTP theo danh tính và khóa thao tác.

**Bảng 4.22 — Đặc tả bảng `idempotency_records`**

| Cột | Kiểu | NULL / mặc định | Khóa và ý nghĩa |
| --- | --- | --- | --- |
| `id` | `VARCHAR(36), COLLATE "C"` | Không / — | PK. Định danh bản ghi. |
| `actor_user_id` | `VARCHAR(36), COLLATE "C"` | Không / — | FK → users.id. Danh tính người thực hiện. |
| `http_method` | `VARCHAR(10)` | Không / — | Phương thức HTTP. |
| `request_path` | `TEXT` | Không / — | Đường dẫn API của thao tác. |
| `idempotency_key` | `VARCHAR(128)` | Không / — | Khóa thao tác từ client. |
| `request_hash` | `VARCHAR(64)` | Không / — | SHA-256 payload chuẩn hóa. |
| `status` | `VARCHAR(16)` | Không / IN_PROGRESS | Trạng thái vòng đời. |
| `response_status_code` | `INTEGER` | Có / — | HTTP status của snapshot. |
| `response_body` | `TEXT` | Có / — | Chuỗi JSON phản hồi đã lưu. |
| `created_at` | `TIMESTAMPTZ` | Không / now() | Thời điểm tạo. |
| `expires_at` | `TIMESTAMPTZ` | Không / — | Thời điểm hết hiệu lực. |

CHECK tại cơ sở dữ liệu gồm `status IN ('IN_PROGRESS', 'COMPLETED')`.

Ràng buộc và chỉ mục bổ sung gồm UNIQUE `(actor_user_id, http_method, request_path, idempotency_key)`, index `ix_idempotency_expires_at` trên `(expires_at)`.

### 4.2.3. SQLite và vòng đời dữ liệu cục bộ

`ExmaLocalDb` mở CSDL phiên bản 1 và bật foreign_keys. Bộ tạo dữ liệu khởi tạo người khách `guest_0001` với nhãn “Tôi (Khách)”. Các khóa PK(1), PK(2), PK(3) trong bảng dưới là các thành phần của cùng khóa chính ghép.

#### `guest_participants`

**Bảng 4.23 — Đặc tả bảng `guest_participants`**

| Cột | Kiểu | Khóa, NULL và mặc định trong DDL | Ý nghĩa |
| --- | --- | --- | --- |
| `id` | `TEXT` | PK | Định danh bản ghi. |
| `display_name` | `TEXT` | NOT NULL | Tên hiển thị. |
| `created_at` | `TEXT` | NOT NULL | Thời điểm tạo. |

#### `guest_bills`

**Bảng 4.24 — Đặc tả bảng `guest_bills`**

| Cột | Kiểu | Khóa, NULL và mặc định trong DDL | Ý nghĩa |
| --- | --- | --- | --- |
| `id` | `TEXT` | PK | Định danh bản ghi. |
| `owner_id` | `TEXT` | NOT NULL | Chủ hóa đơn. |
| `payer_id` | `TEXT` | NOT NULL | Người ứng, bằng chủ hóa đơn. |
| `scope` | `TEXT` | NOT NULL | PERSONAL hoặc DIRECT trong kho khách. |
| `title` | `TEXT` | NOT NULL | Tiêu đề. |
| `merchant_name` | `TEXT` | NULL | Nơi mua. |
| `purchase_date` | `TEXT` | NOT NULL | Ngày dùng lọc và thống kê. |
| `total_amount_vnd` | `INTEGER` | NOT NULL | Tổng thành tiền dòng. |
| `status` | `TEXT` | NOT NULL | Trạng thái vòng đời. |
| `cancel_reason` | `TEXT` | NULL | Lý do hủy hóa đơn. |
| `cancelled_at` | `TEXT` | NULL | Thời điểm hủy. |
| `version` | `INTEGER` | NOT NULL DEFAULT 1 | Phiên bản của tài nguyên. |
| `content_version` | `INTEGER` | NOT NULL DEFAULT 1 | Phiên bản nội dung tính tiền/phạm vi. |
| `created_at` | `TEXT` | NOT NULL | Thời điểm tạo. |
| `confirmed_at` | `TEXT` | NULL | Thời điểm xác nhận. |

#### `guest_bill_items`

**Bảng 4.25 — Đặc tả bảng `guest_bill_items`**

| Cột | Kiểu | Khóa, NULL và mặc định trong DDL | Ý nghĩa |
| --- | --- | --- | --- |
| `id` | `TEXT` | PK | Định danh bản ghi. |
| `bill_id` | `TEXT` | NOT NULL FK → guest_bills.id CASCADE | Hóa đơn nguồn. |
| `sort_order` | `INTEGER` | NOT NULL | Thứ tự dòng. |
| `name` | `TEXT` | NOT NULL | Tên mặt hàng. |
| `normalized_name` | `TEXT` | NOT NULL | Tên đã chuẩn hóa phục vụ tra cứu. |
| `unit` | `TEXT` | NOT NULL | Đơn vị so sánh giá. |
| `unit_price_vnd` | `INTEGER` | NOT NULL | Đơn giá nguyên VND. |
| `quantity` | `TEXT` | NOT NULL | Số lượng thập phân dương. |
| `line_total_vnd` | `INTEGER` | NOT NULL | Thành tiền dòng. |
| `category_code` | `TEXT` | NOT NULL | Mã phân loại HD01. |

#### `guest_item_allocations`

**Bảng 4.26 — Đặc tả bảng `guest_item_allocations`**

| Cột | Kiểu | Khóa, NULL và mặc định trong DDL | Ý nghĩa |
| --- | --- | --- | --- |
| `bill_item_id` | `TEXT` | NOT NULL, PK(1), FK → guest_bill_items.id CASCADE | Dòng hàng được chia. |
| `beneficiary_id` | `TEXT` | NOT NULL, PK(2) | Người sử dụng phần hàng. |
| `share_amount_vnd` | `INTEGER` | NOT NULL | Phần tiền sử dụng của người hưởng. |

#### `local_bill_images`

**Bảng 4.27 — Đặc tả bảng `local_bill_images`**

| Cột | Kiểu | Khóa, NULL và mặc định trong DDL | Ý nghĩa |
| --- | --- | --- | --- |
| `scope_namespace` | `TEXT` | NOT NULL, PK(1) | Namespace `guest:local` hoặc `user:<id>`. |
| `bill_id` | `TEXT` | NOT NULL, PK(2) | Hóa đơn nguồn. |
| `local_file_path` | `TEXT` | NOT NULL | Đường dẫn ảnh trên thiết bị. |
| `captured_at` | `TEXT` | NOT NULL | Thời điểm gắn ảnh. |

#### `account_read_cache`

**Bảng 4.28 — Đặc tả bảng `account_read_cache`**

| Cột | Kiểu | Khóa, NULL và mặc định trong DDL | Ý nghĩa |
| --- | --- | --- | --- |
| `user_id` | `TEXT` | NOT NULL, PK(1) | Tài khoản liên quan. |
| `entity_type` | `TEXT` | NOT NULL, PK(2) | Loại tài nguyên được cache. |
| `entity_id` | `TEXT` | NOT NULL, PK(3) | ID đối tượng cache. |
| `payload_json` | `TEXT` | NOT NULL | Chuỗi JSON dữ liệu đọc. |
| `version` | `INTEGER` | NOT NULL DEFAULT 1 | Phiên bản của tài nguyên. |
| `fetched_at` | `TEXT` | NOT NULL | Thời điểm lấy dữ liệu từ nguồn. |

Các bảng khách lưu cùng kiểu nghiệp vụ với hóa đơn máy chủ nhưng dùng ID cục bộ. SQLite có FK từ dòng sang hóa đơn và phân bổ sang dòng, ON DELETE CASCADE. Owner, payer và beneficiary ở kho khách là ID do repository kiểm tra, chưa được ràng buộc FK tới `guest_participants` trong DDL. Ba khóa chính TEXT đơn được khai báo PRIMARY KEY, không có NOT NULL tường minh trong DDL. Repository luôn cấp ID cho các lần ghi. Schema hiện không khai báo CHECK nghiệp vụ hoặc secondary index, các validation về phạm vi, số lượng, tiền và trạng thái nằm ở repository.

`guest_bills` chặn GROUP tại service, duy trì hai version và lưu thùng rác/hủy ngoại tuyến. Mỗi lần thay dòng/phần hưởng được thực hiện cùng giao dịch cục bộ. Kho khách chưa có bảng sổ nguồn máy chủ, nên không phát hành hoặc xác nhận khoản chuyển tài khoản.

`local_bill_images` chỉ ánh xạ đường dẫn theo namespace và hóa đơn, không chứa bytes ảnh. `account_read_cache` lưu payload đọc và thời gian lấy theo user. Cache không chứa JWT. Kiểm thử riêng của store xác nhận đọc/ghi và cách ly dữ liệu. Chưa có bằng chứng tích hợp cho toàn bộ đường đọc fallback tự động, dọn cache khi hết quyền và hiển thị trạng thái stale.

### 4.2.4. Tệp cấu trúc và dữ liệu AI {#ai-du-lieu}

#### Asset phân loại `category_keywords.json`

Từ điển JSON đóng gói cùng ứng dụng. Khi nạp, bộ phân loại kiểm cấu trúc rồi tạo danh sách quy tắc chỉ đọc. Thứ tự trong mảng quyết định kết quả khi hai từ khóa hòa điểm.

**Bảng 4.29 — Schema asset phân loại `category_keywords.json`**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `schema_version` | string | Bắt buộc | Chính xác `"1.0.0"`, phiên bản cấu trúc asset. |
| `categories` | `array<object>` | Bắt buộc | Mỗi mã HD01 xuất hiện đúng một lần, gồm `UNCATEGORIZED`. |
| `categories[].code` | string | Bắt buộc | Mã thuộc `ItemCategory.jsonValue` (HD01). |
| `categories[].display_name` | string | Bắt buộc | Sau trim phải khác rỗng, dùng làm nhãn trong kết quả classifier. |
| `categories[].keywords` | `array<string>` | Bắt buộc | Rỗng đúng với `UNCATEGORIZED`. Các nhóm khác có từ khóa khác rỗng và duy nhất sau chuẩn hóa trong từng nhóm. |

Ví dụ rút gọn từ asset, mỗi nhóm có một từ khóa đại diện và giữ đủ chín mã theo thứ tự của từ điển.

```json
{
  "schema_version": "1.0.0",
  "categories": [
    {"code": "TRAVEL", "display_name": "Du lịch", "keywords": ["vé máy bay"]},
    {"code": "HEALTH", "display_name": "Sức khỏe", "keywords": ["nhà thuốc"]},
    {"code": "UTILITIES", "display_name": "Sinh hoạt", "keywords": ["nước rửa chén"]},
    {"code": "TRANSPORT", "display_name": "Di chuyển", "keywords": ["taxi"]},
    {"code": "ENTERTAINMENT", "display_name": "Giải trí", "keywords": ["vé xem phim"]},
    {"code": "SHOPPING", "display_name": "Mua sắm", "keywords": ["áo khoác"]},
    {"code": "GROCERIES", "display_name": "Đi chợ", "keywords": ["cà phê hạt"]},
    {"code": "FOOD_DRINK", "display_name": "Ăn uống", "keywords": ["bánh mì"]},
    {"code": "UNCATEGORIZED", "display_name": "Chưa phân loại", "keywords": []}
  ]
}
```

#### DTO OCR chia sẻ với màn rà (HD05)

Các bảng dùng tên trường Dart. Một số trường khi khởi tạo phải được truyền dù giá trị có thể là `null`. OCR mock đọc các mẫu JSON đóng gói sẵn, gồm ca đọc đủ, lệch tổng, thiếu trường và không tìm thấy món. Parser thật trả trực tiếp các đối tượng dữ liệu trong bộ nhớ cho màn rà.

**`OcrRawResult`**

**Bảng 4.30 — Đặc tả OcrRawResult**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `success` | `bool` | Bắt buộc | Trạng thái nhận dạng, độc lập với việc parser tìm được món. |
| `fullText` | `String` | Bắt buộc | Chữ SDK trả về; engine thật trả chuỗi rỗng khi lỗi. Mock dùng JSON fixture trong trường này. |
| `lines` | `List<String>` | Bắt buộc | Dòng theo thứ tự SDK hoặc fixture; danh sách rỗng khi engine báo lỗi. |
| `elapsedMs` | `int` | Bắt buộc | Thời gian adapter đo theo mili giây, từ khi gọi nhận dạng đến khi kết thúc. Mock dùng 0. |
| `errorCode` | `OcrErrorCode?` | `null` | Mã lỗi chuẩn hóa của engine; thành công để trống. |
| `errorMessage` | `String?` | `null` | Chi tiết lỗi tùy chọn, ví dụ thông báo từ platform. màn rà chọn thông báo theo mã. |

**`ParsedReceiptItem`**

**Bảng 4.31 — Đặc tả ParsedReceiptItem**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `name` | `String?` | Bắt buộc truyền; có thể `null` | Tên món trích được, thiếu tên cần rà. |
| `unit` | `String` | Bắt buộc; parser dùng `phần` khi thiếu | Đơn vị dòng hàng. |
| `quantity` | `String?` | Bắt buộc truyền; có thể `null` | Số thập phân dương, dấu chấm, theo `ExactQuantity`. |
| `unitPriceVnd` | `int?` | Bắt buộc truyền; có thể `null` | Đơn giá VND nguyên không âm trong miền int64. |
| `lineTotalVnd` | `int?` | Bắt buộc truyền; có thể `null` | Tích hợp lệ; layout có thể giữ số in nếu chưa tính được. |
| `suggestedCategoryCode` | `String` | Bắt buộc; parser dùng `UNCATEGORIZED` nếu thiếu kết quả | Mã HD01 do classifier đề xuất hoặc lựa chọn được giữ sau khi sửa. |
| `needsReview` | `bool` | Bắt buộc | Đánh dấu dòng phải kiểm tra trước khi áp dụng. |
| `reviewReasons` | `List<ReviewReason>` | Bắt buộc; có thể rỗng | Các lý do rà cấp dòng. |
| `rawLine` | `String` | Bắt buộc | Văn bản nguồn của dòng, có thể ghép từ nhiều hàng thị giác. |

**`OcrParseResult`**

**Bảng 4.32 — Đặc tả OcrParseResult**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `schemaVersion` | `String` | Bắt buộc | Hai parser trả `"1.0.0"`. |
| `status` | `OcrParseStatus` | Bắt buộc | Mức sẵn sàng rà hoặc không có dòng hàng. |
| `merchantGuess` | `String?` | `null` | Tên nơi mua suy được từ đầu hóa đơn. |
| `purchaseDateGuess` | `String?` | `null` | Ngày hợp lệ dạng `YYYY-MM-DD` khi xác định được. |
| `printedTotalVnd` | `int?` | `null` | Tổng tiền nhận diện từ nhãn trên hóa đơn. |
| `computedTotalVnd` | `int` | Bắt buộc; tổng rỗng bằng 0 | Tổng các tích hợp lệ, chưa cộng khoản điều chỉnh. |
| `discrepancyVnd` | `int?` | `null` khi thiếu tổng in | Tổng in trừ tổng tính. Có thể âm, dương hoặc bằng 0. |
| `items` | `List<ParsedReceiptItem>` | Bắt buộc; có thể rỗng | Dòng theo thứ tự parser dựng được. |

**Bảng 4.33 — Enum OCR theo HD05**

| Enum | Giá trị Dart | Ý nghĩa / ánh xạ fixture |
| --- | --- | --- |
| `OcrErrorCode` | `permissionDenied`, `imageUnreadable`, `noTextDetected`, `engineUnavailable`, `unknown` | Lỗi quyền, ảnh, thiếu chữ, thiếu engine, lỗi khác. Dùng trực tiếp trong Dart. |
| `OcrParseStatus` | `readyForReview`, `partialReviewRequired`, `failedNoItems` | Có dòng để rà, có vấn đề cần rà, không có món. Fixture dùng `READY_FOR_REVIEW`, `PARTIAL_REVIEW_REQUIRED`, `FAILED_NO_ITEMS`. |
| `ReviewReason` | `missingName`, `missingQuantity`, `missingUnitPrice`, `nonIntegerLineTotal`, `priceLowConfidence`, `totalMismatch` | Thiếu trường, thành tiền không nguyên, giá/số chưa tin cậy hoặc thành tiền dòng không khớp. Fixture dùng tương ứng `MISSING_NAME`, `MISSING_QUANTITY`, `MISSING_UNIT_PRICE`, `NON_INTEGER_LINE_TOTAL`, `PRICE_LOW_CONFIDENCE`, `TOTAL_MISMATCH`. |

#### Geometry và bằng chứng nội bộ

Plugin dùng map qua `MethodChannel` để chuyển kết quả native. `OcrPageGeometry.fromWire` đọc map `layout` và bỏ các vùng không hợp lệ. Geometry thuộc `PositionedOcrResult`, lớp con của `OcrRawResult`; màn rà nhận kết quả phân tích qua DTO HD05 ở trên. Tọa độ tính theo pixel của bitmap thật sự cấp cho ML Kit, có thể đã xoay, giảm mẫu hoặc chỉnh phối cảnh, với gốc ở góc trên trái.

**Bảng 4.34 — Geometry OCR nội bộ**

| Kiểu / trường | Kiểu dữ liệu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `PositionedOcrResult.geometry` | `OcrPageGeometry` | Bắt buộc với lớp con | Kèm kết quả nhận dạng thành công khi đọc được geometry. |
| `OcrPageGeometry.width`, `height` | `int` | Bắt buộc | Mỗi chiều dương. |
| `OcrPageGeometry.blocks` | `List<OcrTextRegion>` | Bắt buộc | Có ít nhất một block hợp lệ để tạo geometry từ native. |
| `OcrTextRegion.text` | `String` | Bắt buộc | Chữ ở block, line hoặc element. |
| `OcrTextRegion.box` | `OcrBox?` | `null` | Bốn số hữu hạn `left`, `top`, `right`, `bottom`, có diện tích dương. |
| `OcrTextRegion.corners` | `List<OcrPoint>` | Rỗng | Nếu có, đúng bốn điểm `(x, y)` hữu hạn. |
| `OcrTextRegion.confidence` | `double?` | `null` | Giá trị SDK hợp lệ trong [0, 1], không phải độ tin cậy của món. |
| `OcrTextRegion.children` | `List<OcrTextRegion>` | Rỗng | Thứ tự block chứa line, line chứa element. |
| `LayoutParseDetails.layout`, `balance` | `ReceiptLayout?`, `ReceiptBalance?` | Có thể `null` | Dải hàng dựng được; đối soát tổng in, thành tiền dòng và khoản điều chỉnh. |
| `LayoutParseDetails.evidence`, `notes` | `List<ReceiptRowEvidence>`, `List<ReceiptNote>` | Có thể rỗng | Dải nguồn, thành tiền quan sát/tính và vấn đề cấp dòng. Ghi chú có loại `adjustment`, `payment`, `unparsed` hoặc `conflictingMetadata`. |

#### DTO gợi ý và lịch sử

**Bảng 4.35 — DTO gợi ý và lịch sử**

| Kiểu / trường | Kiểu dữ liệu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `BeneficiaryHistoryItem.billId` | `String` | Bắt buộc | ID khác trắng để đếm mỗi hóa đơn một lần cho mỗi tổ hợp. |
| `BeneficiaryHistoryItem.scopeNamespace` | `String` | Bắt buộc | Khớp đúng namespace phiên `guest:local` hoặc `user:<id>`. |
| `BeneficiaryHistoryItem.groupId` | `String?` | Bắt buộc truyền; có thể `null` | ID nhóm hoặc `null` đúng với hóa đơn ngoài nhóm. |
| `BeneficiaryHistoryItem.status` | `BillStatus` | Bắt buộc | Chỉ `confirmed` (`CONFIRMED` theo HD01) đủ điều kiện gợi ý. |
| `BeneficiaryHistoryItem.itemName` | `String` | Bắt buộc | Tên dòng lịch sử, khớp chính xác sau chuẩn hóa HD07. |
| `BeneficiaryHistoryItem.beneficiaryIds` | `List<String>` | Bắt buộc | Bản sao chỉ đọc của tập người hưởng gốc. AI5 loại dòng rỗng hoặc có ID ngoài tập cho phép. |
| `BeneficiarySuggestion.beneficiaryIds` | `List<String>` | Bắt buộc | Lõi trả danh sách chỉ đọc, ID duy nhất đã sắp tăng dần. |
| `BeneficiarySuggestion.matchCount` | `int` | Bắt buộc | Số hóa đơn khác nhau ủng hộ tổ hợp được chọn, lớn hơn 0 khi AI5 trả gợi ý. |
| `BeneficiarySuggestion.reasonText` | `String` | Bắt buộc | Lý do hiển thị, nêu số hóa đơn đã xác nhận. |
| `CategorySuggestion.categoryCode`, `displayName` | `String`, `String` | Bắt buộc | Mã HD01 và nhãn từ dictionary. |
| `CategorySuggestion.matchedKeyword` | `String?` | `null` | Từ khóa gốc khớp đã chọn, trống ở fallback. |
| `CategorySuggestion.isFallback` | `bool` | Bắt buộc | Đúng nếu dùng kết quả dự phòng `UNCATEGORIZED`. |

Asset từ khóa và bốn mẫu OCR HD05 được đóng gói cùng ứng dụng. Văn bản, geometry, kết quả phân tích và gợi ý tồn tại trong bộ nhớ lúc xử lý. Lab có thể giữ bản gốc và JPEG chỉnh trong vùng tạm Android. API `discard` của wrapper dọn ảnh theo yêu cầu caller, luồng hủy hiện bỏ kết quả rà mà chưa tự gọi đầy đủ bước dọn ảnh đó. Ảnh gắn hóa đơn được lưu cục bộ theo namespace. Lịch sử AI5 là bản chiếu tạm từ BillRepository theo quyền và namespace phiên, không có bảng SQLite riêng. Bản tích hợp đã kiểm chứng nguồn guest bằng SQLite FFI trong bộ nhớ và nguồn remote qua ApiClient giả; nguồn in-memory chỉ phục vụ kiểm thử lõi.

### 4.2.5. JSON lưu trữ và dữ liệu giao tiếp

Từ điển ở mục 4.2.4 là JSON asset có schema riêng. Fixture OCR dùng tên snake_case theo HD05 và được mock chuyển thành DTO. DTO của parser thật và các bản ghi lịch sử là object Dart, truyền trong bộ nhớ. Geometry có map riêng trên MethodChannel. Các dữ liệu này không dùng envelope HTTP.

`selected_item_ids_json` của đề nghị khai lưu mảng chuỗi ID trong cột TEXT. Ví dụ nội dung cột là `["01930000-0000-7000-8210-000000000001"]`. API dịch vụ đọc chuỗi này thành danh sách ID. `payload_json` ở cache giữ bản JSON của đối tượng đọc và đi kèm version/thời điểm lấy ở cột riêng.

Ví dụ request tạo nháp PERSONAL dưới đây dùng DTO REST đã có. Giá và số lượng cho thành tiền 18.000 VND. Service gán chủ phiên làm người ứng và người hưởng, client không gửi tổng hoặc ID chủ để quyết định quyền.

```json
{
  "title": "Mua gạo",
  "merchant_name": "Cửa hàng gần nhà",
  "purchase_date": "2026-11-27",
  "scope": "PERSONAL",
  "group_id": null,
  "items": [{
    "name": "Gạo",
    "unit": "kg",
    "quantity": "1.5",
    "unit_price_vnd": 12000,
    "category_code": "GROCERIES",
    "beneficiary_ids": []
  }]
}
```

Phản hồi REST thành công gồm `data` và `meta`. Danh sách hóa đơn, nhóm, invitations/incoming và settlements cùng dùng `data.items`. Ví dụ danh sách hóa đơn rỗng dùng đúng cấu trúc sau.

```json
{
  "data": {"items": []},
  "meta": {
    "request_id": "req_example",
    "server_time": "2026-11-27T07:00:00Z"
  }
}
```

Lỗi dùng khối `error` với code, message, field_errors, details và request_id. Thông tin người và nhóm trong DTO là kết quả join. net_obligation_vnd bằng paid_advance_vnd trừ consumed_vnd; ở H01 lần lượt là An +270.000, Bình −180.000 và Chi −90.000 VND. Đây là phần gốc của hóa đơn, tách với số dư còn phải thanh toán sau thực nhận. Payment status tính từ nghĩa vụ và khoản đã nhận, không có cột cùng tên trong hóa đơn. Token phiên nằm ở kho bảo mật thiết bị, QR nằm ở kho private server. Các dữ liệu này có chủ thể, quyền và vòng đời riêng.


### 4.2.6. Bất biến liên bảng và dữ liệu suy diễn

Các FK giữ sự tồn tại của đối tượng. Những điều kiện dưới đây cần được kiểm trên tập bản ghi trong transaction và không được diễn giải thành CHECK đã có ở CSDL.

**Bảng 4.36 — Bất biến liên bảng và dữ liệu suy diễn**

| Quan hệ | Điều kiện nghiệp vụ và dữ liệu suy diễn |
| --- | --- |
| Nhóm – thành viên | Chủ nhóm phải là một thành viên OWNER. Unique group_id/user_id ngăn trùng tư cách, chưa tự bảo đảm tồn tại đúng một OWNER cho mọi nhóm. |
| Hóa đơn – dòng – phân bổ | Khi CONFIRMED, ít nhất một dòng; mỗi dòng có người hưởng hợp lệ. Thành tiền khớp phép nhân, tổng phân bổ khớp dòng và tổng dòng khớp hóa đơn. |
| Hóa đơn – khai phần | Mọi ID trong selected_item_ids_json phải thuộc hóa đơn của đề nghị. Phiên bản nội dung liên kết request/submission phải còn phù hợp khi gửi và duyệt. Cột TEXT không tự áp FK cho từng ID trong JSON. |
| Hóa đơn – nguồn nghĩa vụ | Tạo tối đa một nguồn cho mỗi người hưởng khác chủ có phần dương. Unique bill_id/debtor_id ngăn lặp nguồn, service xác định creditor là chủ hóa đơn. |
| Đợt – nguồn – khoản chuyển | Tổng allocated_amount_vnd của khoản bằng amount_vnd. Phần triệt tiêu và phần chuyển bảo toàn giá trị nguồn. Partial unique chỉ bảo vệ duy nhất giữ chỗ ACTIVE, không kiểm toàn bộ tổng phân bổ. |
| Khoản chuyển – thực nhận | received_amount_vnd phải bằng khoản cần trả, confirmed_by là payee. Unique transfer_id ngăn hai receipt cho cùng khoản, trạng thái và khấu trừ nguồn được đổi cùng giao dịch. |
| Hủy – thống kê – công nợ | Hóa đơn CANCELLED bị loại khỏi chi tiêu. Ledger VOIDED có dư vật lý được giữ để bảo toàn phương trình nhưng giá trị nghĩa vụ hiệu lực là 0. |
| Cache – phiên | Một bản cache chỉ được đọc theo đúng user_id. Không trộn guest với account cache hoặc dùng bản cũ để xác nhận kết quả ghi. |

Trạng thái hiển thị thanh toán là UNPAID, IN_PROGRESS hoặc PAID theo HD03, suy từ nghĩa vụ còn hiệu lực và thực nhận. claim_status NONE/COLLECTING/CLOSED trên hóa đơn là chỉ dấu thu thập; OPEN/CLOSED thuộc từng yêu cầu khai; PENDING/APPROVED/REJECTED/SUPERSEDED thuộc đề nghị. Các trục này không thay thế trạng thái DRAFT/TRASHED/CONFIRMED/CANCELLED của hóa đơn.

# 5. Thiết kế giao diện người dùng {#chuong-5}

## 5.1. Quy chuẩn và trạng thái trình bày

Giao diện dùng Material 3, nhãn tiếng Việt, nền cream và màu olive cho thao tác chính. Chữ hoặc biểu tượng đi kèm màu để thể hiện trạng thái. Thẻ nhóm thông tin hóa đơn và phần hưởng. Thao tác chính ở cuối màn, khóa trong lúc đang gửi để tránh nhấn lặp.

**Bảng 5.1 — Quy chuẩn và trạng thái trình bày**

| Thành phần | Quy chuẩn | Ý nghĩa |
| --- | --- | --- |
| Nền | `#FAF9F0` | Phân biệt với thẻ trắng. |
| Nút chính | `#4A582C`, chữ trắng, cao tối thiểu 52 logical px | Lưu, tiếp tục và xác nhận. |
| Điểm nhấn | `#ECF2C4` | Vùng chú ý, chênh lệch và avatar. |
| Thẻ | Radius 18, viền `#E2E5D8`, không elevation | Nhóm metadata, dòng và tổng. |
| Trường nhập | Nền trắng, radius 16, padding 16 | Nhãn rõ, lỗi theo trường. |
| Nút phụ | Viền, cao tối thiểu 48 logical px | Quay lại, sửa và thao tác phụ. |
| Typography | headlineSmall 26/w700, titleLarge 22/w700, bodyLarge 16/1,45 | Phân cấp theo vai trò nội dung. |
| Tiền và ngày | VND nhóm dấu chấm, ngày mua YYYY-MM-DD | Tiền nguyên, số lượng có thể là chuỗi thập phân. |

Mỗi nhóm màn có trạng thái đang tải, thành công, rỗng và lỗi. Thiết kế ngoại tuyến phụ thuộc nguồn dữ liệu: khách tiếp tục dùng kho cục bộ; tài khoản đọc cache hợp lệ có nhãn dữ liệu cũ và khóa lệnh ghi máy chủ. Store đã có riêng, mức tích hợp đường fallback được ghi ở Phụ lục B.3. Tài khoản mất mạng giữ nguyên danh tính. Dữ liệu trong cache không làm bằng chứng kết quả commit.

## 5.2. Điều hướng và kiểm phiên

![Hình 5.1 — Các nhánh điều hướng chính theo phiên](images/navigation_flow.png)

Hình 5.1 mô tả điều hướng mục tiêu. Các nút màu vàng là nhóm giao diện mới có điểm vào hoặc thiết kế, chưa hoàn thiện màn nghiệp vụ tại phiên bản đối chiếu. Phần login, đăng ký, OTP, hồ sơ, hóa đơn, rà OCR, thùng rác, hủy và danh sách thông báo đã có widget/controller. Luồng OCR trong app chính dùng dữ liệu mẫu.

**Bảng 5.2 — Guard điều hướng theo phiên**

| Phiên | Hành vi guard |
| --- | --- |
| Chưa đăng nhập | Được vào login, register, verify-otp và guest-home. Route được bảo vệ chuyển về login. |
| Khách | Được vào kho, thùng rác, soạn, chi tiết, sửa, OCR, điểm vào tra cứu/thống kê. Nhóm, công nợ, QR, thông báo và route hủy tài khoản chuyển tới giải thích cần đăng nhập. |
| Tài khoản | Được qua guard. Quyền dữ liệu và quyền ghi vẫn do repository/server xét. Auth route chuyển về kho. |

Việc vào `/guest-home` chỉ hiển thị kho, chế độ khách thật được thiết lập qua thao tác tiếp tục như khách. Route hợp lệ chưa đồng nghĩa màn đã nối đầy đủ nghiệp vụ. Bản thiết kế gồm các URL dưới đây.

**Bảng 5.3 — Route, hành vi và mức hiện thực giao diện**

| Route | Màn hoặc hành vi | Mức hiện thực giao diện |
| --- | --- | --- |
| `/login`, `/register`, `/verify-otp` | Đăng nhập, đăng ký và mã email. | Có màn và kiểm thử với API giả. |
| `/guest-home`, `/guest-require-login` | Kho khách và giải thích quyền. | Có màn. |
| `/home` | Chuyển về kho. | Có redirect. |
| `/bills`, `/bills/new` | Kho và soạn hóa đơn. | Có màn/controller. |
| `/bills/trash` | Danh sách nháp đã bỏ. | Có màn/controller. |
| `/bills/:id`, `/bills/:id/edit` | Chi tiết và sửa nháp. | Có màn/controller. |
| `/bills/:id/ocr` | Chọn ảnh, rà, sửa dòng. | Có luồng với OCR mock, native ở lab. |
| `/bills/:id/cancel` | Xem trước và hủy có điều kiện. | Có màn/controller qua repository. |
| `/bills/:id/claims`, `/claims/:requestId` | Chủ duyệt và thành viên khai phần. | Route có điểm vào, màn nghiệp vụ chưa hoàn thiện. |
| `/groups`, `/groups/new`, `/groups/:id` | Danh sách, tạo và chi tiết nhóm. | Màn nghiệp vụ chưa hoàn thiện. |
| `/debts`, `/settlements/new`, `/settlements/:id` | Công nợ, xem trước và chi tiết tất toán. | Màn nghiệp vụ chưa hoàn thiện. |
| `/payment-profile`, `/transfers/:id`, `/transfers/:id/qr` | Nhận tiền, báo chuyển và QR. | Màn nghiệp vụ chưa hoàn thiện. |
| `/search`, `/search/history`, `/stats` | Tra cứu, lịch sử và thống kê. | Repository dữ liệu đã có, màn nghiệp vụ chưa hoàn thiện. |
| `/profile` | Hồ sơ tài khoản. | Có màn. |
| `/notifications` | Danh sách, lọc chưa đọc, đánh dấu đã đọc và mở đích. | Có màn/controller và kiểm thử với API giả; kiểm quyền trước điều hướng mới bao phủ BILL/GROUP, giới hạn phản hồi API tại Phụ lục B.3. |

## 5.3. Đặc tả các luồng tương tác

### 5.3.1. Đăng ký, OTP và phiên

Form đăng ký kiểm tên sau trim, email và mật khẩu ít nhất tám ký tự. Form đăng nhập kiểm email/mật khẩu trước khi gửi. Màn OTP nhận đúng sáu chữ số, hiển thị hạn và thời gian gửi lại theo đồng hồ. Hết hạn khóa xác nhận và cho gửi lại khi đủ thời gian. Sai hoặc hết mã giữ người dùng trên màn với thông báo tương ứng.

Khôi phục phiên đọc token và gọi hồ sơ hiện hành, 401 xóa token. Logout lưu ID user cũ để dọn đúng account read cache, đặt lại phiên và vô hiệu danh sách kho, thùng rác cùng chi tiết. Lỗi xóa cache được bắt để tiếp tục đăng xuất, không làm dữ liệu khách bị xóa. Nút tiếp tục khách thiết lập guestOffline. DTO challenge/token đã được đồng bộ ở client và backend, còn kiểm chứng màn xác thực hiện dùng API giả, chưa chứng minh đăng nhập E2E với server thật.

### 5.3.2. Nhập tay, người hưởng và xác nhận

Editor gồm ba bước thông tin → dòng và người hưởng → xem lại. Bước đầu nhận tiêu đề, nơi mua, ngày và phạm vi, người ứng khóa theo chủ. Hộp thoại món kiểm tên/đơn vị khác rỗng, giá nguyên không âm, số lượng dương tối đa bốn số lẻ và tích nguyên VND. PERSONAL chỉ chủ hưởng. Phạm vi khác hiển thị người hợp lệ và phần tiền dự kiến ngay khi chọn.

Trong phiên bản tích hợp AI, classifier từ asset gợi ý phân loại theo tên và giữ lựa chọn thủ công. Nút yêu cầu gợi ý người hưởng đọc lịch sử qua repository hiện hành, hiển thị tổ hợp và lý do; chỉ nút Dùng gợi ý đổi tập chọn. Đổi phiên/repository hoặc tên làm kết quả cũ mất hiệu lực, lỗi nguồn vẫn cho chọn tay. Bước xem lại hiển thị tổng, từng dòng, phần của từng người và lỗi chặn. Lưu nháp khác xác nhận, chỉ confirm thành công mới mở chi tiết khóa sửa.

Ví dụ dòng 100.000 VND chia cho An/Bình/Chi hiển thị 33.334/33.333/33.333 VND. Thay thứ tự tick vẫn giữ phần dư theo ID. Lỗi version tải lại dữ liệu, timeout chuyển sang màn kiểm tra trạng thái giữ snapshot và key cũ.

![Hình 5.2 — Prototype bước nhập thông tin hóa đơn, kế thừa thiết kế yêu cầu](images/ui_bill_information.png)

### 5.3.3. Quét và rà hóa đơn

Người dùng chọn camera/thư viện hoặc mẫu ở cấu hình demo. Lỗi quyền, ảnh hỏng hoặc không có chữ cho phép chọn lại hoặc nhập tay. Màn rà hiển thị tổng in, tổng dòng và chênh lệch, từng dòng có số lượng, giá và phân loại. Thiếu trường giữ trống và cờ cần kiểm tra.

Với mẫu tổng in 360.000 VND và tổng dòng 330.000 VND, người dùng sửa Nước thành 3 × 20.000 VND. Controller tính lại 360.000 VND. Nếu các dòng hợp lệ nhưng vẫn chênh tổng, banner tiếp tục hiện và người dùng quyết định áp dụng. Khi áp dụng, dòng được nối vào nháp còn chỉnh được, chuyển bước gán người hưởng. Hủy OCR giữ nháp trước đó.

![Hình 5.3 — Prototype màn rà OCR có cảnh báo chênh tổng](images/ui_ocr_review.png)

Hình 5.2 và 5.3 là minh họa thiết kế giao diện từ Template 1. Trạng thái đã cài đặt và kiểm chứng của các luồng nằm ở Phụ lục B.

### 5.3.4. Kho, thùng rác và hủy

Kho đọc danh sách với bộ lọc ngày, phạm vi, người và trạng thái thanh toán. Trạng thái thanh toán suy từ nghĩa vụ và phần đã nhận. Nháp mở editor, hóa đơn đã xác nhận mở chi tiết chỉ đọc và nguồn công nợ. Bỏ nháp cần xác nhận, đưa vào thùng rác và vô hiệu những đề nghị chưa duyệt. Khôi phục giữ ID, dòng và phân bổ đã có.

Màn hủy tải preview gồm ảnh hưởng thống kê, nguồn nghĩa vụ và lý do chặn. Phần giảm chi tiêu là consumedVnd của chủ, không phải tổng tiền ứng; với H01, chủ dùng 90.000 trong tổng 360.000 VND thì preview giảm 90.000 VND. Kho khách tính cùng cơ sở phần sử dụng này. Chỉ chủ hóa đơn đã CONFIRMED được thao tác, phải nhập lý do khác rỗng. Thiết kế ưu tiên kiểm thực nhận, khoản chờ/đối chiếu và lịch sử phát hành, tương ứng BILL_HAS_CONFIRMED_RECEIPT, BILL_HAS_PENDING_TRANSFER và BILL_LOCKED_IN_SETTLEMENT. Ba tên mã đã có trong backend; điều kiện phân biệt bù trừ với thực nhận còn giới hạn tại Phụ lục B.3. Các nhánh chặn dẫn đến xem nguồn hoặc đợt liên quan. Khi gửi, khóa nút và Back. VERSION_CONFLICT xóa thao tác pending và tải preview mới, timeout giữ key để đối soát. Thành công giữ hóa đơn gốc cùng thông tin kiểm toán hủy. Khách có thao tác hủy ở repository cục bộ, route màn hủy tài khoản vẫn bị guard chặn tại bản đối chiếu.

### 5.3.5. Nhóm, lời mời và khai phần

Danh sách nhóm hiển thị vai trò, chi tiết có thành viên và lời mời trong quyền. Chủ nhóm có form tên/mô tả và mời email. Chấp nhận tạo thành viên, từ chối chỉ đóng lời mời. Thông báo không tự tạo tư cách thành viên.

Màn thành viên chọn dòng hoặc không dùng món nào theo thiết kế HD04, hiển thị số tiền ước tính chưa tạo nợ. Chủ mở/đóng yêu cầu, xem từng đề nghị và duyệt hoặc từ chối có lý do. Khi nội dung đổi, đề nghị cũ yêu cầu tải lại. Màn xác nhận hóa đơn khóa nếu còn OPEN/PENDING. Mất mạng khóa ghi nhóm, form hiển thị lỗi và giữ lựa chọn đang rà. Đây là thiết kế giao diện, API khai phần hiện có giới hạn DTO/version nêu tại Phụ lục B.3.

### 5.3.6. Công nợ, tất toán và đối soát

Màn công nợ phân biệt phần phải trả, được nhận, nguồn và đợt hiệu lực. Tạo tất toán gồm chọn phạm vi/nguồn → xem trước → phát hành. Xem trước phân biệt tổng hóa đơn nguồn với số tiền thực cần chuyển sau bù trừ. Trường hợp triệt tiêu ghi rõ hoàn tất do bù trừ. Khi phát hành lỗi giữ chỗ/version, tải lại preview.

Hồ sơ nhận tiền cho chủ sửa ngân hàng, số tài khoản, tên và ảnh QR. Bên trả liên quan có nút sao chép STK và mở ngân hàng. Quay lại app không tự ghi nhận báo chuyển. Người trả bấm Báo đã chuyển, người nhận chọn Đã nhận đủ hoặc Cần đối chiếu có lý do. Sau nhận đủ cập nhật tiến độ m/n và số dư ngay. Timeout giữ key cũ, cấm gửi thao tác mới làm trùng tiền. Các màn này là thiết kế trên API đã có, chưa có kết quả E2E Flutter–server.

### 5.3.7. Tra cứu, thống kê và thông báo

Ô tên hỗ trợ chuẩn hóa có/không dấu. Sheet bộ lọc kết hợp thời gian, nơi mua, loại và đơn giá, có nút xóa lọc. Form chặn khoảng ngày/giá đảo. Lịch sử giá tách đơn vị và mở được hóa đơn nguồn trong quyền. Thống kê tách phần sử dụng khỏi tiền ứng, loại hóa đơn CANCELLED theo ngày mua.

Màn `/notifications` tải danh sách khi mở, hiển thị tiêu đề/nội dung và phân biệt mục chưa đọc bằng biểu tượng, chữ đậm và dấu màu. Hai bộ lọc **Tất cả** và **Chưa đọc** gửi lại yêu cầu danh sách. Khi có dữ liệu, người dùng kéo để làm mới theo bộ lọc hiện hành. Lần tải đầu có chỉ báo tiến trình; danh sách rỗng có thông báo riêng; lỗi tải khi chưa có mục hiển thị kèm nút **Thử lại**.

Chạm một mục chưa đọc gọi đánh dấu đã đọc trước khi xét đích. Sau khi repository trả thành công, mục đổi trạng thái trong bộ lọc Tất cả hoặc bị bỏ khỏi danh sách Chưa đọc. Nút **Đọc tất cả** xuất hiện khi danh sách đang giữ còn mục chưa đọc; lệnh yêu cầu server đánh dấu toàn bộ thông báo của tài khoản rồi cập nhật các mục đang hiển thị. Đánh dấu đã đọc chỉ thay trạng thái đọc, không duyệt khai phần, chấp nhận lời mời, báo chuyển hoặc xác nhận nhận tiền.

Bộ phân giải dùng loại và ID tài nguyên để chọn đích: BILL mở chi tiết hóa đơn, GROUP mở chi tiết nhóm, CLAIM_REQUEST mở yêu cầu khai phần, INVITATION về danh sách nhóm, SETTLEMENT_BATCH mở đợt và TRANSFER mở khoản chuyển. Controller chặn phiên không xác thực và đích không nhận diện được. Với BILL/GROUP, controller gọi GET chi tiết trước điều hướng; 403/404 chặn mở và báo không còn quyền hoặc tài nguyên không còn tồn tại, lỗi mạng/API cũng chặn và hiển thị lý do. Các loại còn lại mới có ánh xạ route; chưa có bước GET xác minh tương ứng. Nhánh GET hiện kiểm khả năng truy cập, chưa phân tích trạng thái nghiệp vụ trong nội dung trả về. Thiết kế yêu cầu màn đích kiểm quyền và trạng thái hiện hành trước mọi hành động tài chính; không sử dụng nội dung thông báo làm nguồn chuẩn.

Adapter token tách khỏi danh sách thông báo: `syncFcmToken()` xin quyền, lấy token rồi đăng ký khi có giá trị; `clearFcmToken()` yêu cầu gỡ token, lỗi API được xử lý theo cách cố gắng tối đa. Gateway mặc định trả không cấp quyền, token null và các stream rỗng. Các lệnh này và stream chưa được nối vào vòng đời đăng nhập/đăng xuất hoặc nhận push của app, nên chưa có cơ sở kết luận Firebase hay điều hướng từ push thật đã hoạt động. Các khác biệt phản hồi API và phạm vi kiểm chứng được tổng hợp ở Phụ lục B.3.

## 5.4. Validation và phản hồi lỗi

**Bảng 5.4 — Validation và phản hồi lỗi**

| Tình huống | Phản hồi thiết kế |
| --- | --- |
| Thiếu tên, đơn vị, giá hoặc số lượng sai | Lỗi cạnh trường, giữ input và khóa lưu dòng. |
| Thiếu người hưởng hoặc ngoài nhóm | Chỉ ra dòng cần sửa, khóa xác nhận. |
| OCR thiếu trường, tích lẻ VND | Giữ null/cờ rà, sửa hoặc xóa trước áp dụng. |
| Hết phiên | Xóa phiên, hiển thị banner và về đăng nhập. |
| Mất quyền hoặc tài nguyên không còn | Ngừng dùng cache tương ứng và trả phản hồi không được đọc. |
| VERSION/CONTENT_VERSION_CONFLICT | Tải lại dữ liệu/preview, rà nội dung mới trước gửi. |
| Timeout ghi | Khóa sửa, giữ snapshot/key và mở kiểm tra trạng thái. |
| Nguồn đã giữ chỗ | Xem trước lại phương án tất toán. |
| Ngoại tuyến | Khách dùng kho cục bộ, tài khoản chỉ đọc cache có trạng thái độ mới. |

82 ID prototype được ánh xạ đầy đủ ở Phụ lục C. Các ID là tình huống, bước hoặc biến thể UI, không tương ứng 82 route độc lập.

# Phụ lục A. Giao tiếp và các luồng trạng thái {#phu-luc-a}

## A.1. Nhóm endpoint và hợp đồng giao tiếp

Các path dưới đây tính từ `/api/v1`. API cần tài khoản dùng JWT. Lệnh ghi theo thiết kế nhận Idempotency-Key, các lệnh cập nhật tài nguyên nhận expected version thích hợp. Phụ lục B.3 đã ghi rõ nơi implementation chưa đạt hợp đồng này.

**Bảng A.1 — Nhóm endpoint và hợp đồng giao tiếp**

| Nhóm | Endpoint theo thiết kế hoặc hiện thực | Nội dung |
| --- | --- | --- |
| Health | GET `/health` hoặc health tại API | Kiểm tình trạng và kết nối PostgreSQL. |
| Auth | POST `/auth/register`, `/auth/login`, `/auth/verify-otp`, `/auth/resend-otp`, `/auth/logout` | Challenge metadata dùng ID; xác minh/gửi lại theo challenge_id. Token có expires_at và user. DTO đã có ở hai phía, E2E chưa được kiểm chứng. |
| User | GET `/users/me`, `/users/lookup?email=...` | Hồ sơ hiện hành và tra tài khoản chính xác theo email. |
| Bills | GET/POST `/bills`, GET/PUT/PATCH `/bills/{id}` | List tại data.items, chi tiết và ghi nháp. |
| Vòng đời hóa đơn | POST `/bills/{id}/confirm`, `/trash`, `/restore`, `/cancel`, GET `/cancel-preview` dưới cùng hóa đơn | Quyền chủ, trạng thái và version. |
| Nhóm | GET/POST `/groups`, GET `/groups/{id}`, POST `/groups/{id}/invitations` | Tạo nhóm, đọc và mời tài khoản. PATCH tên/mô tả là thiết kế HD04, router hiện chưa có thao tác đó. |
| Lời mời | GET `/invitations/incoming` (có alias `/invitations`), POST `/invitations/{id}/accept`, `/decline` | Danh sách trả data.items. HD04 thiết kế `/respond`, router hiện dùng hai thao tác accept/decline riêng. |
| Yêu cầu khai | POST `/bills/{id}/claim-requests`, `/claim-requests/close`, GET `/bills/{id}/claims` | Mở/đóng và đọc đề nghị trong quyền. |
| Gửi và duyệt | POST `/claim-requests/{id}/proposals`, `/claim-proposals/{id}/review` | Có route tương ứng, DTO/version khác HD04 như Phụ lục B.3. |
| Tra cứu | GET `/items/search`, `/items/price-history`, `/stats/monthly` | Tên, bộ lọc, lịch sử tách đơn vị và kỳ tháng. |
| Công nợ | GET `/debts/summary` | Phần phải trả/nhận, nguồn và đợt. |
| Tất toán | POST `/settlements/preview`, POST/GET `/settlements`, GET `/settlements/{id}` | Xem trước, snapshot nguồn, phát hành và đọc đợt. |
| Khoản chuyển | POST `/transfers/{id}/report-paid`, `/dispute`, `/confirm-received` | Đúng bên tham gia và version khoản chuyển. |
| Thông tin nhận | GET/PUT `/users/me/payment-profile`, POST/DELETE `/users/me/payment-profile/qr` | Chủ hồ sơ chỉnh, ảnh qua multipart. |
| QR cho khoản | GET `/transfers/{id}/payment-info`, `/recipient-qr` | API có quyền trả thông tin hoặc bytes. |
| Push và thông báo | POST/DELETE `/devices/fcm-token`, GET `/notifications`, POST `/notifications/{id}/read`, `/notifications/read-all` | Client/server có cùng đường dẫn và bộ lọc unread_only/limit/offset; POST token gửi fcm_token/platform, DELETE truyền token đã mã hóa URL qua query. Cấu trúc phản hồi danh sách và đọc một mục còn khác nhau tại Phụ lục B.3. |

## A.2. Trạng thái hóa đơn, khai phần và tất toán

![Hình A.1 — Vòng đời hóa đơn theo thiết kế HD03](images/state_bill.png)

Nháp có thể sửa hoặc bỏ rồi khôi phục. Xác nhận sinh nghĩa vụ và khóa tài chính. Hủy là nhánh có điều kiện, giữ lịch sử và có dấu vết. Chi tiết kiểm tra và giá trị nguồn sau hủy của implementation tại Phụ lục B.3.

![Hình A.2 — Trạng thái yêu cầu và đề nghị khai phần theo HD04](images/state_claim.png)

CLOSED của yêu cầu và trạng thái của đề nghị là hai trục. Đóng tay chưa quyết định thay cho chủ đối với PENDING hiện hành. Đề nghị SUPERSEDED kết thúc và không được phục hồi khi nháp trở lại.

![Hình A.3 — Vòng đời đợt tất toán và từng khoản chuyển](images/state_settlement.png)

Đợt vẫn ISSUED khi còn khoản chưa nhận đủ. Chỉ nhận đủ mới đưa một khoản về CONFIRMED. DISPUTED giữ nghĩa vụ và cho phép đối chiếu tiếp.

![Hình A.4 — Sequence xác nhận nhận đủ và cập nhật nguồn](images/sequence_confirm_received.png)

Unique receipt và thứ tự khóa cấp đợt là hai lớp bảo vệ của luồng nhận đủ. Tiến độ response được tính từ trạng thái khoản chuyển, không lưu bộ đếm riêng trên bảng đợt.

## A.3. OCR và gợi ý người hưởng {#ai-luong-ocr}

![Hình A.5 — Hoạt động chọn ảnh, rà và áp dụng vào nháp](images/ai_ocr_activity.png)

Nhánh vàng dùng OpenCV và ML Kit trong lab. Composition mock và native cùng đi qua vùng rà. Lỗi cho thử lại hoặc nhập tay. Hủy picker giữ màn chọn nguồn, hủy OCR giữ nháp trước đó.

![Hình A.6 — Trạng thái phiên OCR tại giao diện](images/ai_ocr_state.png)

READY/PARTIAL rút gọn hai trạng thái có dòng để rà. Điều kiện canApply được tính lại sau sửa/xóa. Kết quả đến muộn sau khi màn đóng bị bỏ qua. Áp dụng chỉ trả dòng về editor, xác nhận hóa đơn là thao tác tiếp theo.

![Hình A.7 — Sequence gợi ý người hưởng và quyết định áp dụng](images/ai_beneficiary_sequence.png)

Tên thay đổi hoặc provider đổi phiên/repository làm kết quả gợi ý cũ mất hiệu lực, gồm cả kết quả đến muộn. Chỉ Dùng gợi ý đổi tập chọn trong hộp thoại, Lưu món mới cập nhật dòng. Bản tích hợp đọc qua adapter repository, với kiểm chứng guest bằng SQLite FFI và remote bằng ApiClient giả. Nguồn in-memory thuộc các phép thử lõi trước đó.

## A.4. Phiên và kết quả ghi chưa rõ

![Hình A.8 — Sequence xác minh email theo hợp đồng HD04](images/sequence_auth.png)

Challenge metadata, request xác minh/gửi lại theo ID và phản hồi token có expires_at/user trong hình đã có DTO tương ứng ở hai phía. Sơ đồ thể hiện thiết kế giao tiếp, không thay cho kết quả xác thực Flutter–server E2E.

![Hình A.9 — Đối soát khi thao tác ghi bị timeout](images/sequence_timeout.png)

Snapshot pending hiện ở bộ nhớ controller. Kiểm thử giao diện bao phủ gửi lại cùng key và khóa rời màn, chưa chứng minh phục hồi thao tác pending sau restart.

## A.5. Các tình huống đồng thời của thiết kế

**Bảng A.2 — Các tình huống đồng thời của thiết kế**

| Tình huống | Điểm tuần tự hóa và kết quả yêu cầu |
| --- | --- |
| Hai yêu cầu cùng key | Unique actor/method/path/key, chỉ một nghiệp vụ được commit. Cùng payload replay snapshot. |
| Khai phần đua sửa hoặc bỏ nháp | Khóa hóa đơn trước kiểm phiên bản. Nội dung đổi vô hiệu đề nghị cũ, không nhận đề nghị muộn cho phiên bản cũ. |
| Đóng yêu cầu rồi duyệt | PENDING hiện hành vẫn xử lý được sau đóng tay. Hết OPEN/PENDING mới xác nhận. |
| Hai khoản nhận đủ cùng đợt | Khóa batch trước transfer và nguồn để lần cuối nhận ra đợt đã đủ khoản. |
| Hai đợt chọn một nguồn | Khóa ledger và unique ACTIVE chỉ cho một đợt giữ nguồn. |
| Hủy đua phát hành | Kiểm trạng thái nguồn và lịch sử dưới khóa trước khi hủy hoặc giữ chỗ. Một chuyển hợp lệ thắng. |

Các tình huống trên là hậu điều kiện thiết kế. Bản kiểm chứng hiện có chứa unit, widget, SQLite FFI và các kịch bản HTTP được ghi nhận riêng. Chưa có kết quả DB concurrency lặp nhiều phiên chứng minh đầy đủ sáu tình huống trên cho bản main đối chiếu.

# Phụ lục B. Truy vết và kiểm chứng {#phu-luc-b}

## B.1. Phiên bản, phương pháp và kết quả đã ghi nhận

Bản main được đối chiếu đã chứa sửa logout/cache, preview hủy, giao tiếp backend, tích hợp classifier/lịch sử AI5 và thành phần thông báo. Kết quả 195/195 thuộc lượt kiểm chứng tích hợp AI4/AI5 trước hợp nhất, không phải một lượt chạy lại trên main sau khi thêm thông báo. Hồ sơ thông báo là một phạm vi kiểm chứng riêng. Các bộ 94/103/112/148 và các bộ của lượt tích hợp có phạm vi giao nhau, không cộng thành tổng kiểm thử mới.

**Bảng B.1 — Phiên bản, phương pháp và kết quả đã ghi nhận**

| Baseline / phạm vi | Phương pháp và nguồn kết quả | Kết quả và giới hạn |
| --- | --- | --- |
| Nền Flutter, snapshot ngày 27/11 | Biên bản kiểm chứng giao diện và adapter remote, 27/11. | 94/94 unit/widget. Gồm 44 ca transport/repository giả, chưa phải API thật. |
| Giao diện thùng rác/hủy, nền Flutter cộng FE8 | Biên bản tích hợp giao diện ngày 27/11 có expanded output và analyze. | 112/112, gồm 94 nền và 18 ca thùng rác/hủy. Analyze không lỗi. Offline dùng mock, chưa nối SQLite hoặc server trong lượt này. |
| Nền tảng SQLite và auth, snapshot bàn giao ngày 27/11 | Bản tổng kết DP và minh chứng SQLite/auth, dùng API giả và sqflite_common_ffi trong bộ nhớ. | 103/103. Có chia đồng dư, PERSONAL, kho/thùng rác offline, cache theo user, đường ảnh và tra cứu tách đơn vị. |
| Bàn giao AI trước tích hợp repository | Log toàn Flutter và nhóm AI/FE2/FE6 lưu cùng hồ sơ bàn giao. | 148/148 toàn ứng dụng ở baseline này. 78/78 nhóm AI/FE2/FE6. Đây là hai phạm vi giao nhau, không phải hai bộ độc lập để cộng. |
| Analyze ở baseline AI | Log phân tích tĩnh đã lưu. | 23 thông báo deprecation mức info trên nền Flutter Material và test giao diện. AI không có lỗi/cảnh báo. |
| Nền trước tích hợp AI, 28/11 | Log Flutter trên bản nền trước khi thêm adapter/composition. | 170/170 toàn Flutter. Đây là baseline của lượt tích hợp, không phải kết quả kiểm lại main sau merge. |
| Tích hợp AI4/AI5, 28/11 | Log test mới, regression và toàn Flutter; Flutter 3.50.1, Dart 3.14.0. | 25/25 test mới; 113/113 regression AI/FE2/FE6 và domain hóa đơn; 195/195 toàn Flutter. Ba phạm vi giao nhau. Guest dùng SQLite FFI trong bộ nhớ, remote dùng ApiClient giả. |
| Analyze của lượt tích hợp AI | So sánh log trước/sau thay đổi trên cùng SDK. | 0 error, 0 warning; 26 info deprecation như baseline, không có diagnostic mới. Lệnh trả exit 1 vì các info, không phải analyze exit 0. |
| Thông báo, lượt bàn giao riêng | Hồ sơ tích hợp ban đầu ghi 3/3; bản tổng kết bàn giao cập nhật ghi 4/4. Mã kiểm thử hiện có ba unit test và một widget test, dùng ApiClient và gateway giả. | Bao phủ gọi endpoint repository, trạng thái đọc/lọc ở controller, chặn khách, chặn đích 403/404, đăng ký token qua gateway giả và hiển thị màn. Các con số là kết quả đã ghi nhận, không phải lượt chạy mới; không cộng vào 195/195 và không chứng minh tương thích server hoặc nhận push thật. |
| Backend, bộ migration đến 0004 | Báo cáo backend ngày 27/11 và bốn unit test bộ tính hiện có. | Ghi nhận 4 ca bộ tính đạt. Báo cáo ghi lint đạt, upgrade/downgrade/seed thành công và các kịch bản HTTP qua FastAPI/PostgreSQL. Chưa có bộ kết quả concurrency tự động đầy đủ kèm bản main. |
| Backup/restore backend | Báo cáo diễn tập ngày 27/11, dump nén và khôi phục vào DB cô lập. | Đối chiếu 4 user, 1 nhóm, 3 thành viên, 3 hóa đơn, 5 dòng, 7 phân bổ, 2 nguồn. Tổng hóa đơn 1.100.000 VND, dư nguồn 270.000 VND, 0 vi phạm phương trình ledger. |
| Tích hợp toàn hệ thống | Đối chiếu interface, DTO và nguồn mã ở main. | Các khác biệt tại Phụ lục B.3 còn tồn tại. Chưa có kết quả Flutter–server–SQLite–native trên máy Android mục tiêu cho toàn bộ chuỗi. |

Báo cáo HTTP backend ghi nhận 13 ca auth, 7 ca hóa đơn, 9 ca nhóm/khai phần, 5 ca tra cứu, 5 ca QR/thông báo và 6 ca đồng bộ định dạng giao tiếp, cùng các ca HD06. Kết quả của từng API độc lập không bao hàm tính tương thích đầy đủ với DTO Flutter hoặc chứng minh mọi quy tắc của hợp đồng đã đạt.

### B.1.1. Kết quả xử lý thông minh

Tập phát triển gồm tám ca văn bản tổng hợp và bốn ca đối chiếu HD05. Tập đánh giá có **30 ca văn bản tổng hợp**, không có lượt OCR ảnh. Bộ chấm đối chiếu trường theo thứ tự dòng in, tính dòng thiếu/thừa, đo classifier riêng trên tên tham chiếu. Kết quả có hai dòng thiếu và một dòng thừa, số khớp trên các trường có đáp án là 36/39 tên, 36/38 số lượng, 34/36 đơn giá. Classifier khớp 38/39 nhãn trên tên tham chiếu.

**Bảng B.2 — Kết quả xử lý thông minh**

| Ca | Sai lệch | Cờ và giới hạn |
| --- | --- | --- |
| evaluation-05 | “Gross 34.000” thành dòng món thừa. | Có missingQuantity và missingUnitPrice. |
| evaluation-27 | Mất “Cơm gà”, chỉ giữ “xối mỡ”, sai phân loại. | Có ghi chú unparsed và trạng thái cần rà cấp hóa đơn nhưng không có cờ trên dòng. Ghi chú chưa thành cảnh báo riêng ở màn rà. |
| evaluation-28 | Văn bản theo cột không dựng được hai món. | failedNoItems, cho thử ảnh khác hoặc nhập tay. |

Trong ba ca sai lệch được rà, chưa thấy trường số bị gán sai mà thiếu cảnh báo. Nhận xét chỉ có phạm vi ba ca văn bản này. Tỷ lệ ca không lệch không phải accuracy OCR.

Bộ kiểm chuẩn tra cứu HD07 gồm 50 truy vấn, chia 20 phát triển và 30 đánh giá, cùng bốn ca lịch sử giá tách đơn vị. Có mẫu tên có/không dấu, khoảng trắng, sai nhẹ, thứ tự, bộ lọc và dữ liệu ngoài quyền/trạng thái. Kiểm thử SQLite và các kịch bản HTTP backend đã được báo riêng, chưa có kết quả chạy đủ bộ 50 truy vấn trên implementation hoặc số đo top 5/p95 cho kho 1.000 dòng.

### B.1.2. Lab native và thử nghiệm model

Lab `receipts-real-layout-v1` dùng Pixel 6 AVD x86_64, Android 17/API 37, ngoại tuyến, ML Kit Latin 16.0.1 và OpenCV 4.13.0 ở snapshot trước bàn giao T2. Hồ sơ ghi 30/30 ảnh hoàn tất xử lý, một ảnh chỉnh phối cảnh và 29 ảnh giữ gốc. Một ảnh có chữ nhưng parser không ra món. Trung vị sau làm nóng từ picker giả lập qua giữ/chỉnh ảnh, OCR và parser là 1.410,94 ms, chưa gồm tương tác và kết xuất màn rà. Tập này chưa có đáp án đầy đủ để đo độ đúng OCR.

Replay v3 dùng chữ và geometry ghi sẵn, có tám ảnh hồi quy và bốn ảnh tách riêng có nhãn mức món. Đây là đánh giá parser trên dữ liệu đã nhận dạng, độc lập với thời gian chạy toàn pipeline và với 30 ca văn bản tổng hợp.

Ngoài smoke test tensor tổng hợp, Linear và MLP đã được thử huấn luyện trên 19 ảnh thật, gồm bốn ảnh có nhãn người xác minh và 15 ảnh có nhãn máy đã kiểm lại. Train/validation/test là 13/4/2. Thử nghiệm chưa cải thiện đầu ra trích món so với parser quy tắc, tập đánh giá nhỏ và test chỉ có nhãn máy nên chưa là đánh giá độc lập. Các model ở nhánh thực nghiệm, không tích hợp vào T2.

## B.2. Mục tiêu phi chức năng và mức đã đo

**Bảng B.3 — Mục tiêu phi chức năng và mức đã đo**

| Yêu cầu | Mục tiêu / cách kiểm | Mức đã có |
| --- | --- | --- |
| NFR-01, NFR-02 | HTTPS/JWT, mật khẩu băm, quyền trên mọi điểm vào. | DTO auth đã đồng bộ; đã chặn nháp chưa mở khai và thùng rác của người khác. Quyền ở nhánh đang khai và phát hành tất toán nhóm còn giới hạn tại Phụ lục B.3; chưa kết luận E2E đạt. |
| NFR-03, NFR-07 | Dữ liệu khách và AI ở thiết bị, OCR/khách ngoại tuyến. | Có kiểm SQLite trong bộ nhớ và lab native ngoại tuyến. Chưa đo luồng chính trên thiết bị đích. |
| NFR-04, NFR-05 | Tiền nguyên, bảo toàn tổng, đúng một lần, phiên bản và transaction. | Có unit, widget, SQLite và schema. Retention/khóa idempotency, khai phần và concurrency còn giới hạn. |
| NFR-06 | Flutter Android 8+, backend Docker/Linux. | Có cấu hình và lab emulator, chưa có hồ sơ máy vật lý Android mục tiêu cho chuỗi tích hợp. |
| NFR-08 | OCR p95 ≤ 8 giây từ chọn ảnh đến màn rà. Tra cứu 1.000 dòng p95 ≤ 1 giây. | Số đo trung vị lab có điều kiện riêng. Chưa có p95 mục tiêu cho cả hai tác vụ. |
| NFR-09 | Lỗi theo trường, xem lại trước chốt, trạng thái tiền rõ. | Có kiểm thử giao diện các luồng hóa đơn, OCR, thùng rác và timeout. |
| NFR-10 | ≥90% trường tên/giá/số lượng trên ảnh rõ, ≥90% truy vấn tương đương đúng top 5. | Có dữ liệu kiểm chuẩn văn bản/truy vấn. Chưa có đánh giá ảnh thật có đáp án và toàn bộ 50 truy vấn qua implementation. |
| NFR-11 | Push hỗ trợ, dữ liệu nghiệp vụ là nguồn chuẩn. | Có lưu thông báo, repository/controller và màn danh sách; kiểm thử dùng API/gateway giả. Gateway mặc định Noop, chưa có bằng chứng nhận Firebase trên máy đích hoặc chuỗi thông báo client–server hoàn chỉnh. |
| NFR-12 | RPO ≤24 giờ, RTO ≤4 giờ, giữ 30 bản hằng ngày và có bản sao ngoài máy. | Diễn tập phục hồi đã đối chiếu dữ liệu nhỏ. Chưa có số đo RPO/RTO và xác minh off-site/retention thực tế. |
| NFR-13, NFR-14 | Log có request ID, che dữ liệu nhạy cảm, kiểm thử truy vết. | Có cấu hình log/CI và các bộ test, chưa có một lượt kiểm chuẩn chung cho main hiện tại. |

## B.3. Mức hiện thực và giới hạn tích hợp {#gioi-han-hien-thuc}

Bảng B.4 đối chiếu hiện thực main đã chứa tích hợp AI4/AI5 và thông báo, cùng phạm vi bằng chứng đã nêu ở B.1. Những nội dung này là khác biệt hợp đồng hoặc giới hạn bằng chứng, tách với chức năng đề xuất trong lộ trình MVP ở mục 3.6.

**Bảng B.4 — Đối chiếu hiện thực, hợp đồng và phạm vi kiểm chứng**

| Nội dung | Quy tắc thiết kế | Hiện thực và giới hạn đã xác minh |
| --- | --- | --- |
| Điểm vào và lịch sử AI5 | Nguồn dữ liệu theo phiên và quyền đọc. | Điểm vào main đã inject classifier và adapter BillRepository; demo đọc MockBillRepository. Guest/remote có kiểm chứng thành phần, chưa có E2E với server/Android thật. Phân loại và gợi ý người hưởng đã được kiểm thử ở mức thành phần; toàn bộ luồng tích hợp chưa được kiểm chứng trên thiết bị Android thực. |
| Cache tài khoản | Cách ly user, dọn khi đăng xuất/mất quyền, đọc fallback có độ mới. | Logout đã gọi clearForUser và invalidate cả thùng rác. Lỗi dọn SQLite được bắt nên không bảo đảm mọi lần xóa thành công. Đường fallback và dọn cache khi 403/404 chưa được nối đầy đủ. |
| Quyền đọc hóa đơn | Nháp riêng và TRASHED chỉ chủ đọc; DRAFT GROUP đang COLLECTING chỉ mở cho thành viên hiện hành. | Backend đã chặn DRAFT chưa COLLECTING và TRASHED của người khác, detail ngoài quyền trả 404. Tuy nhiên nhánh COLLECTING còn cho phép theo allocations sau kiểm thành viên, chưa bảo đảm điều kiện chỉ thành viên hiện hành ở mọi trường hợp. |
| Sinh ID | UUIDv7 chữ thường. | Backend còn sinh UUIDv4; cột ID vẫn là chuỗi UUID chữ thường theo collation C. |
| Idempotency | Key bắt buộc, nhận key trước nghiệp vụ, đợi tranh khóa tối đa ba giây, retention ít nhất bảy ngày. | Helper vẫn cho phép thiếu key, đọc trước rồi lưu COMPLETED cuối thao tác, TTL 24 giờ. Chưa có cơ chế tranh key trước nghiệp vụ/đợi khóa ba giây và header replay đầy đủ. Khác payload trả IDEMPOTENCY_KEY_REUSED thay vì IDEMPOTENCY_PAYLOAD_MISMATCH. |
| Phạm vi idempotency | Bao phủ các lệnh ghi thuộc hợp đồng. | Luồng hóa đơn/tất toán gọi helper; router nhóm và khai phần chưa áp helper cho mọi lệnh ghi. Unique tại CSDL không thay thế cơ chế tranh key đã thiết kế. |
| Khai và duyệt | Gửi expected_content_version, hỗ trợ not_used; chủ duyệt kiểm cả version và content_version. | DTO gửi vẫn dùng bill_content_version và yêu cầu ít nhất một ID dòng. DTO review chỉ có action/reason, chưa có cặp expected version. Các khóa hóa đơn đã có không đồng nghĩa đủ kiểm phiên bản của chủ. |
| Cập nhật nhóm và phản hồi lời mời | Sửa nhóm có expected version; một endpoint respond theo hành động. | Danh sách groups, invitations/incoming và settlements đã có data.items. PATCH nhóm và endpoint respond chưa có; router nhận accept/decline riêng. |
| Quyền phát hành tất toán nhóm | Chỉ OWNER phát hành phương án nhóm. | Bộ chọn nguồn GROUP kiểm tư cách thành viên, chưa kiểm riêng OWNER khi phát hành. |
| Snapshot phát hành | Kiểm version của toàn bộ nguồn được chọn. | source_snapshots còn là trường tùy chọn. Service kiểm version khi snapshot được gửi, chưa cưỡng chế mọi request phải có đủ snapshot cho từng nguồn. |
| Lưu triệt tiêu | Theo HD06, giữ phần netted trên nguồn của đợt và áp nốt khi đợt hoàn tất. | Service cộng netted vào ledger ngay lúc phát hành. Bảng giữ chỗ chỉ lưu phần cần chuyển, không có netted_amount_vnd; trường hợp triệt tiêu hoàn toàn không tạo giữ chỗ có số tiền 0. Bộ đếm tiến độ tính từ các khoản chuyển. |
| Chặn hủy | Phân biệt thực nhận, khoản chờ và lịch sử phát hành bằng ba mã chuẩn. | Tên mã và thứ tự ba nhóm kiểm đã cập nhật. Điều kiện đầu còn gộp netted_settled hoặc SETTLED vào BILL_HAS_CONFIRMED_RECEIPT, nên bù trừ có thể bị mô tả như có thực nhận dù không có receipt. Guard giữ chỗ xét ACTIVE/RESERVED, chưa phải truy vấn độc lập toàn bộ lịch sử phát hành. |
| Giá trị nguồn sau hủy | Nghĩa vụ hiệu lực bằng 0, giữ dấu vết hóa đơn. | Backend đổi ledger thành VOIDED và giữ số tiền vật lý để bảo toàn phương trình. Màn chi tiết hiển thị VOIDED bằng 0; tổng công nợ chỉ lấy OPEN/RESERVED. Dư vật lý trong DTO không phải tiền còn phải trả. |
| Tra cứu/thống kê | Bốn mức khớp, ngưỡng 0,30 và breakdown phân loại theo phần hưởng. | Backend vẫn dùng ba mức, ngưỡng 0,20 và trigram Jaccard tính trong Python. Thống kê hiện có hai tổng tiền, chưa có breakdown phân loại. GIN index tồn tại chưa chứng minh xếp hạng SQL theo thiết kế. |
| Thông báo: phản hồi API | Client/server dùng cùng cấu trúc dữ liệu danh sách và kết quả đọc. | GET server hiện trả mảng trực tiếp trong data; DioApiClient yêu cầu data là object và repository đọc items hoặc notifications. POST đọc một mục chỉ trả id/is_read, trong khi repository phân tích đủ NotificationItemDto. Vì vậy trùng endpoint chưa đồng nghĩa đã nối hoàn chỉnh; phản hồi giả trong unit/widget không phát hiện hai khác biệt này. |
| Thông báo: điều hướng và phiên | Kiểm quyền/trạng thái hiện hành, không dùng dữ liệu phiên cũ. | GET trước điều hướng mới áp dụng cho BILL/GROUP và chưa xét trạng thái trong payload; các loại khác mới ánh xạ route. Controller chưa có cơ chế tự xóa state khi đổi phiên hoặc loại kết quả tải đến muộn từ phiên cũ. Bộ kiểm hiện có chưa chứng minh cách ly danh sách qua logout/đổi tài khoản. |
| Token và nhận push | Token theo tài khoản/thiết bị, xử lý đổi token và mở thông báo. | Provider mặc định dùng NoopPushMessagingGateway. Có lệnh đăng ký/gỡ token nhưng chưa có điểm gọi trong vòng đời app/auth hoặc đăng ký nghe ba stream của gateway. Kiểm thử inject gateway giả; chưa kiểm nhận push, mở app từ push hoặc FCM thật. |
| Concurrency và dịch vụ ngoài | Nguyên tử nghiệp vụ, đúng một lần, kiểm quyền khi thay đổi và thông báo sau commit. | Có khóa dòng, unique receipt, unique ACTIVE và adapter. Chưa có bộ kết quả đồng thời đầy đủ cho toàn chuỗi, email/FCM thật và máy Android đích. |

Auth đã dùng challenge_id và token có expires_at/user; PERSONAL sai người hưởng đã trả 422 INVALID_BENEFICIARY_SCOPE. Những sửa này được xác nhận qua code, không suy ra đăng nhập E2E hoặc toàn bộ ma trận quyền đã đạt. Các giới hạn trong bảng không được xem là chức năng mở rộng MVP.

## B.4. Ma trận truy vết FR-001–FR-047

Các cột tách vị trí thiết kế khỏi bằng chứng. “Có API” chỉ xác nhận mã route/service có mặt, không thay thế kết quả tích hợp hoặc loại bỏ những giới hạn ở Phụ lục B.3.

**Bảng B.5 — Truy vết yêu cầu FR-001–FR-047**

| FR | Yêu cầu | Vị trí thiết kế / UC | Mức kiểm chứng |
| --- | --- | --- | --- |
| FR-001 | Cho phép bắt đầu ở chế độ khách và lưu kho hóa đơn riêng trên thiết bị. | 3.3, 3.5, 4.2, 5.3.1. UC-01. | Repository khách và SQLite FFI có kiểm thử. App chính demo. |
| FR-002 | Cho phép đăng ký tài khoản bằng tên hiển thị, email và mật khẩu. | 3.3, 3.5, 4.2, 5.3.1. UC-02. | Màn đăng ký và API đã có DTO challenge đồng nhất. Chưa có đăng ký E2E với server thật. |
| FR-003 | Xác thực email/mật khẩu, cấp phiên JWT và cho phép đăng xuất. | 3.3, 3.5, 4.2, 5.3.1. UC-03. | Có JWT/token store, challenge_id, expires_at/user và màn OTP. DTO đã đồng bộ; chưa có kiểm chứng auth E2E. |
| FR-004 | Đồng bộ dữ liệu cấu trúc của tài khoản trên các thiết bị theo quyền hiện hành. | 3.3, 3.5, 4.2, 5.3.1. UC-03, UC-04, UC-05. | Remote adapter và cache store đã có; logout gọi dọn cache theo user. Chưa kiểm đồng bộ đa thiết bị E2E. |
| FR-005 | Cho phép soạn hóa đơn có tên, ngày mua, nơi mua và người ứng tiền mặc định là chủ hóa đơn. | 3.4.1, 4.2, 5.3.2. UC-04. | Có editor, remote và SQLite. Widget/repository giả và FFI đã được ghi nhận. |
| FR-006 | Hỗ trợ phạm vi Cá nhân, Chia trực tiếp hoặc một nhóm mà chủ hóa đơn có quyền tham gia. | 3.4.1, 4.2, 5.3.2. UC-04. | Validation PERSONAL/GROUP có ở client và service; sai người hưởng PERSONAL trả 422 INVALID_BENEFICIARY_SCOPE. Giới hạn quyền khác tại B.3. |
| FR-007 | Cho phép thêm, sửa và bỏ dòng hàng trước xác nhận, với tên, đơn vị (ly, phần, kg hoặc đơn vị do người lập xác định), đơn giá, số lượng và thành tiền. | 3.4.1, 4.2, 5.3.2. UC-04. | Có domain, editor, service và SQLite. Kiểm số lượng/tiền trong các bộ test. |
| FR-008 | Cho phép chọn ảnh camera/thư viện và nhận dạng bằng Google ML Kit trên thiết bị. | 3.2.5, 4.2.4, 5.3.3. UC-04. | Picker và adapter có test. OCR mock ở app chính, ML Kit/OpenCV ở lab. |
| FR-009 | Tách dòng hàng, giá và số lượng từ văn bản OCR bằng quy tắc, biểu thức chính quy và heuristic. | 3.2.5, 4.2.4, 5.3.3. UC-04. | Parser text/layout v3 có unit test và tập 30 văn bản tổng hợp. |
| FR-010 | Hiển thị kết quả nhận dạng và cho chủ kiểm tra, sửa trước xác nhận. | 3.2.5, 4.2.4, 5.3.3. UC-04. | Có kiểm rà/sửa/hủy/áp dụng và chênh tổng. App giữ cặp OCR mock; chưa kiểm native toàn chuỗi. |
| FR-011 | Đề xuất phân loại mặt hàng bằng từ khóa và cho chủ điều chỉnh trước xác nhận. | 3.2.5, 4.2.4, 5.3.3. UC-04. | Classifier từ asset được inject trong bản tích hợp AI, có unit/widget và kiểm giữ lựa chọn sửa tay. |
| FR-012 | Cho chọn một hoặc nhiều người hưởng cho từng dòng và chia đều theo VND nguyên. | 3.4.1, 5.3.2. UC-04, UC-12. | Unit, widget, SQLite và backend bộ tính có kiểm bảo toàn và đồng dư. |
| FR-013 | Gợi ý người hưởng từ lịch sử chia đã xác nhận trên thiết bị và chỉ áp dụng khi chủ chọn. | 3.2.5, 4.2.4. UC-04. | Adapter qua BillRepository có kiểm phân trang/chi tiết và đổi phiên. Guest kiểm bằng SQLite FFI, remote qua ApiClient giả; chưa có E2E kho thật. |
| FR-014 | Cho chủ xem lại, kiểm tra phân bổ và xác nhận hóa đơn chính thức một lần. | 3.4, 5.3.4. UC-04. | Có controller và API xác nhận. Chưa có kiểm toàn chuỗi Flutter/server. |
| FR-015 | Sau xác nhận, hệ thống khóa sửa tài chính tại chỗ và chỉ cho hủy có điều kiện theo FR-046/FR-047. | 3.4, 5.3.4. UC-04, UC-05, UC-10, UC-21. | Khóa editor và service trạng thái đã có. Hủy khác một phần HD03. |
| FR-016 | Cung cấp kho, chi tiết hóa đơn và nguồn phân bổ trong phạm vi người dùng được xem. | 3.4, 5.3.4. UC-05. | List/detail qua repository và API đã chặn DRAFT chưa mở khai, TRASHED ngoài quyền và trả 404. Nhánh COLLECTING còn giới hạn tại B.3. |
| FR-017 | Hỗ trợ lọc kho hóa đơn theo thời gian, phạm vi nhóm/người và trạng thái thanh toán được suy từ nghĩa vụ còn lại. | 3.4, 5.3.4. UC-05. | Có filter client/API/SQLite. Chưa đo toàn bộ tổ hợp trên hệ thống tích hợp. |
| FR-018 | Chuẩn hóa hoa/thường, dấu tiếng Việt và khoảng trắng để tìm tên mặt hàng chính xác hoặc gần đúng. | 3.4.5, 5.3.7. UC-06. | Có chuẩn hóa và repository tra cứu. Backend xếp hạng khác HD07. |
| FR-019 | Cho kết hợp bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và khoảng đơn giá. | 3.4.5, 5.3.7. UC-06. | Có form thiết kế và validation dữ liệu. Chưa chạy bộ 50 truy vấn trên implementation. |
| FR-020 | Hiển thị lịch sử mua, lần gần nhất, nơi mua, số lượng/đơn vị và đơn giá, đồng thời mở được hóa đơn nguồn. | 3.4.5, 5.3.7. UC-06. | Có lịch sử tách đơn vị trong API/SQLite. Màn tra cứu chưa hoàn thiện. |
| FR-021 | Tổng hợp chi tiêu theo tháng và phân loại từ phần hưởng trong hóa đơn đã xác nhận còn hiệu lực. | 3.4.5, 5.3.7. UC-07. | Có lõi thống kê, backend hiện thiếu breakdown phân loại theo thiết kế. |
| FR-022 | Cho tài khoản tạo nhóm bằng tên và mô tả, đồng thời trở thành chủ nhóm. | 3.4.2, 3.5, 5.3.5. UC-08. | Có API tạo và dữ liệu thành viên. Màn nhóm chưa hoàn thiện. |
| FR-023 | Hiển thị nhóm, thành viên và vai trò; chủ nhóm được sửa tên/mô tả và mời thêm tài khoản bằng email. | 3.4.2, 3.5, 5.3.5. UC-08, UC-09. | Có groups và invitations/incoming trả data.items, mời/accept/decline. PATCH nhóm và respond theo HD04 chưa có. |
| FR-024 | Cho chủ gửi yêu cầu khai phần đối với hóa đơn chưa xác nhận trong nhóm. | 3.4.2, 3.5, 5.3.5. UC-10. | Có mở/đóng yêu cầu ở API. Kiểm version chủ chưa đủ hợp đồng. |
| FR-025 | Cho thành viên chọn các dòng đã sử dụng và gửi đề nghị cho chủ hóa đơn. | 3.4.2, 3.5, 5.3.5. UC-11. | Có gửi phần dùng ở API. DTO not_used chưa có, kiểm thử end-to-end chưa có. |
| FR-026 | Cho chủ duyệt hoặc từ chối đề nghị, tính lại phần chia và thông báo kết quả. | 3.4.2, 3.5, 5.3.5. UC-12. | Có duyệt/từ chối API. Thiếu expected version của chủ theo HD04. |
| FR-027 | Tính khoản phải trả/được nhận từ hóa đơn đã xác nhận còn hiệu lực và trừ số tiền đã được bên nhận xác nhận. | 3.4.3–3.4.4, 5.3.6. UC-13, UC-14. | Có ledger/bộ tính; net_obligation_vnd của hóa đơn bằng tiền ứng trừ phần dùng. Bốn unit backend đã ghi nhận, chưa kiểm toàn hệ thống. |
| FR-028 | Cho xem nguồn nghĩa vụ, khoản còn lại, khoản đã báo chuyển và khoản đã nhận theo quyền. | 3.4.3–3.4.4, 5.3.6. UC-13. | Có API nguồn/đợt, màn công nợ còn ở thiết kế. |
| FR-029 | Cho chọn các hóa đơn xác nhận đủ quyền để tính và xem trước tất toán theo hóa đơn/theo cặp. | 3.4.3–3.4.4, 5.3.6. UC-14. | Có preview và snapshot nguồn. Chưa có luồng Flutter/server hoàn chỉnh. |
| FR-030 | Bù trừ trên các nguồn được chọn của một nhóm và đề xuất các khoản chuyển bảo toàn số dư. | 3.4.3–3.4.4, 5.3.6. UC-14. | Có bộ tính bù trừ và test thuần. Chưa cam kết tối ưu toàn cục. |
| FR-031 | Cho phát hành một phương án đã rà soát và thông báo các bên liên quan. | 3.4.3–3.4.4, 5.3.6. UC-14. | Có phát hành và thông báo. Quyền OWNER nhóm chưa được kiểm đầy đủ. |
| FR-032 | Chặn dùng trùng nghĩa vụ trong nhiều đợt và kiểm tra lại số dư tại thời điểm phát hành. | 3.4.3–3.4.4, 5.3.6. UC-14, UC-18. | Có khóa nguồn và unique ACTIVE. Chưa có kết quả concurrency toàn diện. |
| FR-033 | Cho chủ tài khoản lưu/sửa ngân hàng, tên chủ tài khoản, số tài khoản và ảnh QR nhận tiền của mình. | 3.5, 4.2, 5.3.6–5.3.7. UC-15. | Có API hồ sơ/ảnh, dịch vụ thật và giao diện chưa tích hợp đầy đủ. |
| FR-034 | Cho bên có khoản phải trả xem và sao chép thông tin nhận tiền liên quan. | 3.5, 4.2, 5.3.6–5.3.7. UC-16. | Có API đọc theo khoản. Chưa kiểm E2E thiết bị. |
| FR-035 | Hiển thị QR nhận tiền và hỗ trợ mở ứng dụng ngân hàng khả dụng. | 3.5, 4.2, 5.3.6–5.3.7. UC-16. | Có API bytes QR. Màn QR/mở ngân hàng chưa hoàn thiện. |
| FR-036 | Cho đúng bên phải trả báo đã chuyển toàn bộ giá trị một khoản đang mở. | 3.5, 4.2, 5.3.6–5.3.7. UC-17. | Có API report-paid, kiểm bên trả và version. |
| FR-037 | Cho bên nhận xác nhận đã nhận đủ giá trị khoản được báo chuyển. | 3.5, 4.2, 5.3.6–5.3.7. UC-18. | Có API nhận đủ, khóa cấp đợt và cập nhật nguồn. |
| FR-038 | Cho bên nhận đánh dấu cần đối chiếu khi chưa nhận đủ hoặc chưa tìm thấy tiền. | 3.5, 4.2, 5.3.6–5.3.7. UC-18. | Có API dispute. Chưa có luồng UI tích hợp đầy đủ. |
| FR-039 | Áp dụng mỗi xác nhận nhận đủ tối đa một lần với dấu vết và phiên bản giao dịch. | 3.5, 4.2, 5.3.6–5.3.7. UC-17, UC-18. | Có unique receipt và version. Không suy bảo đảm gửi lặp toàn diện từ unit. |
| FR-040 | Tạo thông báo cho yêu cầu khai phần, kết quả duyệt, xác nhận hoặc hủy hóa đơn, lời mời và khoản thanh toán liên quan. | 3.2.4, 3.5, 4.2, 5.3.6–5.3.7. UC-09, UC-10, UC-12, UC-14, UC-17, UC-18, UC-19. | Backend lưu thông báo và có adapter sau commit; client có repository và lệnh đồng bộ token đã kiểm với nguồn giả. Gateway mặc định Noop, chưa kiểm nhận push thật hoặc E2E. |
| FR-041 | Cho xem danh sách và mở đối tượng từ thông báo sau khi kiểm tra lại quyền và trạng thái. | 3.2.4, 3.5, 4.2, 5.3.7. UC-19. | Có màn danh sách, lọc, đánh dấu đã đọc/tất cả và làm mới. Unit/widget chặn khách và BILL bị 403/404; GET xác minh hiện chỉ có cho BILL/GROUP, chưa xét trạng thái nghiệp vụ. Phản hồi client/server còn khác tại B.3, chưa kiểm E2E. |
| FR-042 | Kiểm tra quyền tài nguyên tại API, đồng bộ, tra cứu, liên kết hóa đơn và thông tin nhận tiền. | 3.5.1, B.3. UC-03, UC-05, UC-06, UC-09, UC-13, UC-16, UC-19. | Có JWT và kiểm quyền; nháp chưa mở khai đã được ẩn. Nhánh COLLECTING, OWNER nhóm và cache khi mất quyền còn giới hạn tại B.3. |
| FR-043 | Lưu các thay đổi tài chính nguyên tử, kiểm tra phiên bản và trả lại trạng thái bền vững khi người dùng tải lại. | 3.5.2, A.4. UC-04, UC-12, UC-14, UC-18. | Có snapshot/key ở client và helper server. Phụ lục B.3 giới hạn idempotency. |
| FR-044 | Có thể gợi ý mặt hàng thường mua từ lịch sử được phép xem khi chưa có từ khóa. | 3.4.5, 5.3.7. UC-06. | Hoãn theo phạm vi Template 2. |
| FR-045 | Chủ bản nháp được bỏ và khôi phục từ Thùng rác; nháp chưa được xác nhận. | 5.3.4, A.2. UC-20. | Có UI/controller, 18 ca thùng rác/hủy trong bộ FE8 và SQLite FFI riêng. |
| FR-046 | Chủ hóa đơn được hủy có lý do khi đã xác nhận nhưng chưa từng là nguồn của đợt đã phát hành và chưa có khoản chờ hoặc thực nhận. | 5.3.4, A.2. UC-21. | Có UI/preview/service; preview giảm đúng phần chủ dùng, đã có ba mã chặn chuẩn. Phân biệt bù trừ với receipt còn giới hạn tại B.3. |
| FR-047 | Kiểm tra quyền, phiên bản và trạng thái tiền tại thời điểm xác nhận hủy. | 5.3.4, A.2. UC-21. | Có guard và khóa hóa đơn. Điều kiện chặn hủy còn khác một phần hợp đồng, chưa kiểm đủ các ca đua hủy/phát hành. |

# Phụ lục C. Ánh xạ tình huống giao diện {#phu-luc-c}

Các ID kế thừa bộ prototype phân tích yêu cầu. Bảng mô tả mục đích tương tác và mức hiện thực, không xem prototype là bằng chứng màn đã hoạt động. Trạng thái loading/rỗng/lỗi, ngoại tuyến và version áp dụng theo mục 5.1–5.4. Luồng cần máy chủ còn chịu các giới hạn tích hợp ở Phụ lục B.3. Mức AI4/AI5 trong bảng thuộc bản tích hợp đã nêu ở B.1.

**Bảng C.1 — Ánh xạ 82 tình huống giao diện**

| ID | Tình huống và hành vi | Điểm điều hướng | Mức hiện thực |
| --- | --- | --- | --- |
| UI-01 | Đăng nhập bằng email, mật khẩu và mã email sáu số, hoặc tiếp tục như khách. | `/login`, `/register`, `/guest-home` | Có widget/controller và kiểm thử thành phần. |
| UI-02 | Người dùng tạo tài khoản để sử dụng nhóm và đồng bộ. Kho dùng thử vẫn giữ riêng trên thiết bị theo GT-04. | `/register` | Có widget/controller và kiểm thử thành phần. |
| UI-03 | Email sai định dạng được đánh dấu tại ô nhập để người dùng sửa trước khi gửi. | `/login` | Có widget/controller và kiểm thử thành phần. |
| UI-04 | Từ kho, mở hóa đơn hoặc điểm vào nhóm theo quyền của phiên. | `/bills`, `/groups` | Kho đã có, điểm vào nhóm còn là thiết kế. |
| UI-05 | Nhập tên, nơi mua, ngày và phạm vi. Người ứng cố định là chủ trong T2. | `/bills/new`, `/bills/:id/edit` | Có widget/controller và kiểm thử thành phần. |
| UI-06 | Người lập chọn Cá nhân, Chia trực tiếp hoặc Nhóm. Hóa đơn tiếp tục ở trạng thái nháp cho tới khi xác nhận. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-07 | Người dùng sửa tên, số lượng và đơn giá. Hệ thống kiểm tra dữ liệu và tính lại thành tiền. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-08 | Chọn camera/thư viện, xử lý lỗi quyền và nhận dạng tại máy ở nhánh native. | `/bills/:id/ocr` | Picker có interface. OCR mock trong app chính, native ở lab. |
| UI-09 | Hiển thị chênh tổng 30.000 VND và mở dòng cần rà. | `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-10 | Sửa Nước thành 3 × 20.000 VND, tính lại tổng và áp dụng vào nháp. | `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-11 | Chủ chọn một hoặc nhiều người hưởng cho từng dòng. Gợi ý lịch sử chỉ áp dụng sau khi chủ đồng ý. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-12 | Pizza 180.000đ chia cho ba người, mỗi người 60.000đ. Dòng chia có dư áp dụng thứ tự ID theo BR-02. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-13 | Chủ kiểm tra tổng và phần của từng người rồi chọn xác nhận. Hệ thống ghi hóa đơn cùng các nghĩa vụ phát sinh. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-14 | Thành viên chọn món trong hóa đơn chưa xác nhận. Phần tiền dự kiến thay đổi theo danh sách người hưởng được duyệt. | `/claims/:requestId` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-15 | Đề nghị đã gửi được giữ ở trạng thái Chờ duyệt. Chủ hóa đơn cần duyệt trước khi dùng phần này để chốt. | `/claims/:requestId` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-16 | Chủ hóa đơn kiểm tra phần Bình khai và tình trạng phản hồi của Chi. Quyền duyệt thuộc chủ hóa đơn. | `/bills/:id/claims` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-17 | Sau khi duyệt Bình, chủ tiếp tục chờ Chi hoặc tự gán đủ phần dùng. Hóa đơn chỉ được xác nhận khi các yêu cầu đã xử lý. | `/bills/:id/claims` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-18 | Xem danh sách hoặc tạo nhóm. Rời, gỡ và bàn giao thuộc đề xuất 3.6.6. | `/groups`, `/groups/new` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-19 | Người dùng nhập tên, mô tả rồi xác nhận tạo nhóm. Khi lưu thành công, người tạo trở thành chủ nhóm. | `/groups`, `/groups/new` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-20 | Xem thành viên và chủ nhóm. Quản lý tư cách thành viên mở rộng được tách ở 3.6.6. | `/groups/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-21 | Chủ nhóm gửi lời mời qua email. Người nhận phản hồi tại UI-52; chấp nhận mới tạo tư cách thành viên. | `/groups/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-22 | An xem các khoản cần nhận và mở từng khoản để đối chiếu hóa đơn nguồn. Số dư giảm sau khi xác nhận thực nhận. | `/debts` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-23 | Hai hóa đơn có tổng 450.000đ được chọn làm nguồn. Hệ thống dùng phần hưởng và số dư còn lại để tính khoản cần chuyển. | `/settlements/new`, `/settlements/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-24 | Chủ nhóm Chi xem phương án hai nguồn với khoản Bình trả An 270.000đ trước khi phát hành. | `/settlements/new`, `/settlements/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-25 | Đợt đã phát hành giữ các nguồn đang sử dụng. Tiến độ 0/1 cho biết khoản chuyển vẫn chờ được hoàn tất. | `/settlements/new`, `/settlements/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-26 | Chủ tài khoản cập nhật thông tin nhận tiền. Bên trả liên quan được xem thông tin này qua UC-16. | `/payment-profile` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-27 | Người dùng chọn ảnh QR từ thiết bị để bổ sung thông tin nhận tiền. Prototype sử dụng mã mẫu. | `/payment-profile` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-28 | Chủ xem lại QR trước khi lưu. Ứng dụng chỉ chia sẻ ảnh trong phạm vi quyền của người trả liên quan. | `/payment-profile` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-29 | Bình xem thông tin chuyển khoản của An để thực hiện thanh toán. Chỉ An được sửa thông tin nhận của mình. | `/transfers/:id/qr` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-30 | Sau khi chuyển tiền bên ngoài ExMa, Bình chọn báo đã chuyển để An kiểm tra. | `/transfers/:id/qr`, `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-31 | Người trả mở mã QR và chuyển sang ngân hàng. Khi quay lại ExMa, khoản vẫn giữ trạng thái hiện tại cho tới bước báo chuyển và xác nhận. | `/transfers/:id/qr` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-32 | Người dùng tiếp tục thanh toán trong ứng dụng ngân hàng rồi quay về ExMa để báo chuyển. | `/transfers/:id/qr` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-33 | Khoản đã báo chuyển giữ số dư cho đến khi bên nhận xác nhận đủ. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-34 | An kiểm tra tài khoản ngân hàng trước khi chọn đã nhận đủ hoặc chưa thấy tiền. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-35 | Chọn Cần đối chiếu giữ nguyên số dư và thông báo cho bên trả kiểm tra lại. Khi đã xác minh đủ, bên nhận tiếp tục xác nhận theo UC-18. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-36 | Người dùng tra cứu tên món có hoặc không dấu. Bộ lọc thời gian, nơi mua, phân loại và đơn giá nằm tại UI-44. | `/search`, `/search/history` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-37 | Chi tiết mặt hàng cho xem các lần mua, đơn vị, đơn giá và hóa đơn nguồn. Các lần mua khác đơn vị được trình bày riêng. | `/search`, `/search/history` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-38 | Người dùng lọc kho theo thời gian, nhóm hoặc người và trạng thái thanh toán. Trạng thái đã thanh toán dựa trên kết quả nhận đủ. | `/bills`, `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-39 | Chi tiêu của An gồm 90.000đ phần H01 và 60.000đ cà phê, tổng 150.000đ. Số này được tính theo phần sử dụng. | `/stats` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-40 | Thông báo dẫn tới yêu cầu hoặc khoản tiền liên quan. Đánh dấu đã đọc chỉ cập nhật trạng thái đọc; việc duyệt hoặc nhận tiền được thực hiện ở màn tương ứng. | `/notifications` | Có danh sách, lọc chưa đọc, đọc một/tất cả và làm mới; kiểm thử với API/gateway giả. Kiểm quyền trước mở BILL/GROUP, chặn 403/404. Các đích khác, trạng thái nghiệp vụ và phản hồi API còn giới hạn tại B.3. |
| UI-41 | Nhập mã email sáu số, xem thời hạn và thời gian gửi lại. | `/verify-otp` | Có widget/controller và kiểm thử thành phần. |
| UI-42 | Chủ hóa đơn gửi yêu cầu khai phần cho nháp H02. | `/bills/:id/claims` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-43 | Nháp H02 đang chờ thành viên, chưa phát sinh nghĩa vụ. | `/bills/:id/claims` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-44 | Bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và đơn giá. | `/search`, `/search/history` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-45 | Kết quả thỏa các điều kiện lọc mặt hàng. | `/search`, `/search/history` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-46 | Hóa đơn PERSONAL đã xác nhận, chủ hưởng toàn bộ, không tạo nợ. | `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-47 | Xác nhận DIRECT với các tài khoản liên quan, không cần nhóm. | `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-48 | Kho sau khi lưu hóa đơn DIRECT. | `/bills` | Có widget/controller và kiểm thử thành phần. |
| UI-49 | Đợt 1/1 hoàn tất, còn 0đ; về Trang chủ sau tất toán. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-50 | Đã nhận đủ một trong hai khoản; khoản còn lại vẫn mở. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-51 | Hoàn tất các khoản trong đợt; phân biệt với nhận một phần tiền. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-52 | Người nhận có thể chấp nhận hoặc từ chối lời mời. | `/groups/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-53 | Chấp nhận tạo tư cách thành viên nhóm. | `/groups/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-54 | Nhập dòng hàng thủ công. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-55 | Người lập kiểm tra và đổi phân loại dòng hàng. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Bản tích hợp inject classifier asset thật; kiểm thử giữ phân loại sửa tay. |
| UI-56 | Đề xuất An, Bình, Chi từ lịch sử chỉ áp dụng khi chủ chọn. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Bản tích hợp dùng adapter repository; demo vẫn là kho mẫu. Có kiểm áp dụng chủ động và đổi nguồn. |
| UI-57 | Kho khách đọc dữ liệu tại máy trong cấu hình ngoài demo. | `/guest-home` | Repository SQLite có kiểm thử FFI, app chính demo. |
| UI-58 | Soạn hóa đơn trong namespace khách. | `/bills/new` | Repository SQLite có kiểm thử FFI, app chính demo. |
| UI-59 | Từ chối điểm vào cần tài khoản, giữ nguyên kho khách. | `/guest-require-login` | Có widget/controller và kiểm thử thành phần. |
| UI-60 | Kết quả chưa rõ phải kiểm tra trạng thái trước gửi lại. | `/bills/new`, `/bills/:id/edit`, `/bills/:id/ocr` | Có widget/controller và kiểm thử thành phần. |
| UI-61 | Kiểm tra kết quả xác nhận trên máy chủ. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-62 | Tải lại kết quả trước gửi lại cùng giao dịch. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-63 | Người ứng không ảnh hưởng phân đồng dư; ID ASCII nhỏ nhất nhận một VND dư. | `/bills/new` | Có widget/controller và kiểm thử thành phần. |
| UI-64 | Cá nhân sau tất toán không còn khoản cần nhận 270.000đ. | `/transfers/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-65 | Lời mời bị từ chối; người nhận chưa gia nhập nhóm. | `/groups/:id` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-66 | Chủ nhập lý do và gửi yêu cầu chọn lại phần dùng. | `/bills/:id/claims` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-67 | Thành viên xem lý do và chọn lại phần đã dùng. | `/claims/:requestId` | Thiết kế trên hợp đồng và API, màn nghiệp vụ chưa hoàn thiện. |
| UI-68 | Mở nháp trước khi bỏ. | `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-69 | Xác nhận bỏ nháp, chưa tạo tác động công nợ hoặc chi tiêu. | `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-70 | Thùng rác chỉ giữ bản nháp đã bỏ. | `/bills/trash` | Có widget/controller và kiểm thử thành phần. |
| UI-71 | Khôi phục cùng ID rồi mở lại nháp. | `/bills/trash`, `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-72 | Chủ hóa đơn nhập lý do hủy H01. | `/bills/:id/cancel` | Có widget/controller và kiểm thử thành phần. |
| UI-73 | Xem trước Bình 180.000đ và Chi 90.000đ về 0đ. | `/bills/:id/cancel` | Có widget/controller và kiểm thử thành phần. |
| UI-74 | Hóa đơn đã hủy giữ tổng gốc, lý do, người thao tác và thời điểm. | `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-75 | Kho vẫn mở hóa đơn CANCELLED, nguồn VOIDED có giá trị hiệu lực 0. | `/bills`, `/bills/:id` | Có widget/controller và kiểm thử thành phần. |
| UI-76 | Phần phải nhận hiệu lực về 0 sau hủy, thống kê loại phần H01. | `/debts` | Hiệu ứng dữ liệu được đặc tả, màn tổng hợp chưa hoàn thiện. |
| UI-77 | Thống kê giữ cà phê 60.000 VND, loại phần H01 90.000 VND. | `/stats` | Hiệu ứng dữ liệu được đặc tả, màn tổng hợp chưa hoàn thiện. |
| UI-78 | H01 đã có đợt hiệu lực phải kiểm tra đợt trước. | `/bills/:id/cancel` | Có widget/controller và kiểm thử thành phần. |
| UI-79 | Chặn hủy nguồn trong đợt; giữ nghĩa vụ và mở đợt tất toán. | `/bills/:id/cancel` | Có widget/controller và kiểm thử thành phần. |
| UI-80 | Có báo chuyển đang chờ thì đối chiếu trước, chưa hủy H01. | `/bills/:id/cancel` | Có widget/controller và kiểm thử thành phần. |
| UI-81 | Prototype hoàn trả sau hủy: đảo chiều tiền đã nhận. Ngoài phạm vi T2. | Không có route T2 | Prototype ngoài phạm vi. |
| UI-82 | Prototype đã hủy/chờ hoàn, vẫn giữ lịch sử nhận ban đầu. Ngoài phạm vi T2. | Không có route T2 | Prototype ngoài phạm vi. |
