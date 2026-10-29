# Project Proposal

**NMCNPM — ExMa — 8**

## Mục lục

- [Các nội dung chính](#các-nội-dung-chính)
- [1. Bảng đánh giá thành viên](#1-bảng-đánh-giá-thành-viên)
- [2. Phát biểu bài toán sơ lược](#2-phát-biểu-bài-toán-sơ-lược)
- [3. Giải pháp đề xuất](#3-giải-pháp-đề-xuất)
- [4. Kế hoạch phát triển](#4-kế-hoạch-phát-triển)
- [5. Kế hoạch nhân sự & chi phí](#5-kế-hoạch-nhân-sự--chi-phí)

---

## Các nội dung chính

Mục tiêu tài liệu tập trung vào các chủ đề:

* Tạo ra tài liệu Project Proposal.
* Hoàn chỉnh tài liệu Project Proposal với các nội dung:
  * Phát biểu bài toán sơ lược
  * Giải pháp đề xuất
  * Kế hoạch phát triển
  * Kế hoạch nhân sự & chi phí
* Đọc hiểu tài liệu Project Proposal.

## 1. Bảng đánh giá thành viên

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| :---- | :---- | :---- | :---- |
| 24120063 | Nguyễn Quốc Huy | 100% |  |
| 24120189 | Nguyễn Phước Khang | 100% |  |
| 24120219 | Nguyễn Lê Minh Quân | 100% |  |
| 24120234 | Võ Đình Trường | 100% |  |

## 2. Phát biểu bài toán sơ lược

**Bối cảnh.** Người dùng cần theo dõi khoản chi và tìm lại thông tin mua sắm. Khi chi tiêu chung, người ứng tiền có thể không sử dụng tất cả mặt hàng, nên cần xác định đúng phần chi của từng người. Ghi chép rời rạc dễ gây nhầm lẫn; các khoản nợ chéo còn làm tăng số lần chuyển tiền.

**Mục tiêu.** ExMa là ứng dụng Android dùng Flutter, hướng tới bốn mục tiêu:

* **Quản lý chi tiêu cá nhân:** lưu hóa đơn, tra cứu hàng đã mua và đối chiếu giá/lần mua gần nhất.
* **Quản lý tập thể:** phân bổ chi phí theo người thụ hưởng, tổng hợp hóa đơn và giảm số lần thanh toán trong nhóm.
* **Tính năng thông minh:** hỗ trợ nhận dạng hóa đơn, phân tích chi tiêu và tính phương án tất toán.
* **Bảo mật dữ liệu:** xử lý OCR và phân tích hóa đơn trên thiết bị, hạn chế đưa ảnh ra ngoài.

Phạm vi 8 tuần gồm ứng dụng Android dùng Flutter và backend FastAPI/PostgreSQL, đáp ứng các chức năng MVP đã thống nhất. Sản phẩm quản lý thông tin chi tiêu và khoản nợ; không giữ tiền hoặc thực hiện giao dịch.

**Nghiệp vụ chính.**

* **Hóa đơn.** Người dùng nhập tay hoặc quét ảnh, ghi tên hàng, số lượng, đơn giá, ngày mua, nơi mua và phân loại. Mỗi hóa đơn xác định người thanh toán và người thực sự dùng từng mặt hàng; một dòng có thể có nhiều người thụ hưởng. Chủ hóa đơn rà soát dữ liệu, tổng tiền và phân bổ trước khi xác nhận tạo chính thức.
* **Chi tiêu cá nhân.** Tra cứu theo tên hoặc tên gần đúng, kết hợp bộ lọc thời gian, nơi mua, phân loại và khoảng giá. Kết quả liên kết hóa đơn gốc để đối chiếu đơn giá và lần mua gần nhất. Hệ thống hỗ trợ gợi ý mặt hàng thường mua và thống kê theo tháng/phân loại; cách xử lý tìm kiếm được nêu ở phần kiến trúc.
* **Chế độ khách.** Các chức năng cơ bản lưu dữ liệu cục bộ và không cần đăng ký. Chức năng nhóm và đồng bộ yêu cầu tài khoản.
* **Nhóm.** Tập hợp thành viên và hóa đơn cùng bối cảnh, như chuyến đi hoặc nhà ở chung. Chủ hóa đơn có thể gán người thụ hưởng trực tiếp; khi chưa rõ ai dùng món nào, gửi hóa đơn vào nhóm để thành viên xác nhận phần của mình và chờ chủ hóa đơn duyệt. Việc gán trực tiếp không bắt buộc tạo nhóm.
* **Tất toán.** Từ các hóa đơn đã xác nhận được chọn, hệ thống tổng hợp ai cần trả, ai cần nhận và thông báo cho người liên quan. Tất toán theo nhóm bù trừ các khoản nợ trên toàn nhóm để giảm số lần chuyển tiền.
* **Thông tin thanh toán.** Lưu ngân hàng, số tài khoản và mã QR để người nợ xem, sao chép hoặc mở ứng dụng ngân hàng. Giao dịch diễn ra ngoài ExMa.

**Môi trường hoạt động và ràng buộc thiết kế & triển khai.**

* **Ứng dụng:** Flutter/Dart, bàn giao và kiểm thử trên Android 8.0 trở lên; dữ liệu chế độ khách lưu trên thiết bị.
* **OCR:** Google ML Kit nhận dạng văn bản trên Android, không cần gửi ảnh tới dịch vụ AI bên ngoài.
* **Máy chủ:** FastAPI/Python và PostgreSQL, đóng gói Docker trên Linux (VPS/Cloud); thông báo đẩy dùng Firebase Cloud Messaging.
* **Tiền tệ:** VND dạng số nguyên. API dùng HTTPS và JWT; trạng thái “đã trả”, “đã nhận” do người dùng xác nhận. Thời hạn 8 tuần dành cho toàn bộ MVP đã thống nhất.

## 3. Giải pháp đề xuất

### 3.1. Phần mềm

#### 3.1.1. Danh sách các chức năng phần mềm

Bảng User Stories liên kết nhu cầu và mục đích sử dụng với từng chức năng của MVP.

| Nhu cầu | Yêu cầu |
| :---- | :---- |
| Là người dùng, tôi muốn ghi và chia hóa đơn cục bộ để dùng nhanh mà không cần tài khoản. | Chế độ khách |
| Là người dùng, tôi muốn đăng ký/đăng nhập để lưu dữ liệu lâu dài, đồng bộ nhiều thiết bị và tham gia nhóm. | Đăng ký, đăng nhập |
| Là người dùng, tôi muốn nhập tên hàng, số lượng, đơn giá, ngày và nơi mua để lưu hóa đơn đầy đủ. | Nhập hóa đơn thủ công |
| Là người dùng, tôi muốn quét ảnh hóa đơn để giảm việc nhập từng dòng hàng. | Quét hóa đơn bằng OCR |
| Là người dùng, tôi muốn hàng hóa được tự phân loại để theo dõi khoản chi theo nhóm hàng. | Tự động phân loại hàng hóa |
| Là người dùng, tôi muốn tìm tên hàng gần đúng, lọc thời gian/nơi mua/phân loại/giá và mở hóa đơn cũ để đối chiếu giá, lần mua. | Tra cứu thông minh lịch sử mua sắm |
| Là người dùng, tôi muốn xem tổng chi theo tháng và phân loại để theo dõi thói quen chi tiêu. | Thống kê chi tiêu cá nhân |
| Là chủ hóa đơn, tôi muốn gán một hoặc nhiều người dùng từng món để phân bổ đúng chi phí. | Gán người thụ hưởng |
| Là chủ hóa đơn, tôi muốn rà soát và xác nhận để hóa đơn chính thức phản ánh đúng dữ liệu. | Xác nhận hóa đơn |
| Là người dùng, tôi muốn lập nhóm và thêm thành viên để gom chi phí cùng chuyến đi hoặc nhà ở. | Tạo và quản lý nhóm |
| Là chủ hóa đơn, tôi muốn gửi hóa đơn vào nhóm để thành viên xác nhận các món đã dùng. | Gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn duyệt phần thụ hưởng do thành viên xác nhận để kiểm tra phân bổ. | Duyệt xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn được gợi ý người thụ hưởng từ lịch sử để giảm thao tác gán lặp lại. | Gợi ý người thụ hưởng |
| Là người dùng, tôi muốn chọn nhiều hóa đơn để tổng hợp khoản cần trả và nhận giữa từng cặp. | Tất toán theo hóa đơn / theo cặp |
| Là thành viên nhóm, tôi muốn bù trừ nhiều hóa đơn để giảm số lần chuyển tiền. | Tối ưu tất toán theo nhóm |
| Là người liên quan, tôi muốn nhận thông báo xác nhận thụ hưởng, duyệt hóa đơn và khoản phải trả để xử lý kịp thời. | Thông báo |
| Là người nợ hoặc người nhận, tôi muốn ghi “đã trả”, “đã nhận” để đối chiếu tình trạng thanh toán. | Theo dõi trạng thái chuyển tiền |
| Là người nhận tiền, tôi muốn lưu tài khoản để người nợ sao chép hoặc mở ứng dụng ngân hàng khi chuyển tiền. | Lưu thông tin thanh toán, điều hướng tới app ngân hàng |
| Là người dùng, tôi muốn xử lý ảnh ngay trên thiết bị để bảo vệ thông tin hóa đơn. | Xử lý AI on-device |
| Là người dùng, tôi muốn nhận kết quả quét trong vài giây để kiểm tra hóa đơn ngay. | Phản hồi nhanh  |
| Là người dùng, tôi muốn giới hạn người được xem hóa đơn để bảo vệ dữ liệu tài chính. | Bảo mật và phân quyền theo người dùng / nhóm |

**Các quy định liên quan.**

* Người thanh toán là người ứng tiền cho hóa đơn, mặc định là người quét hoặc nhập (chủ hóa đơn); người thụ hưởng là người thực sự sử dụng từng mặt hàng.
* Thành tiền mỗi dòng bằng đơn giá × số lượng, được phân bổ cho người thụ hưởng theo quy tắc chia của hệ thống. Chủ hóa đơn kiểm tra tổng các dòng và phần phân bổ trước khi xác nhận.
* Phần chi phí người thanh toán tự thụ hưởng không tạo khoản nợ; phần của những người thụ hưởng khác được ghi nhận là khoản cần hoàn lại.
* Khi hóa đơn gửi vào nhóm, thành viên xác nhận các dòng hàng đã dùng; chủ hóa đơn duyệt thông tin này trước khi chốt phân bổ.
* Chỉ hóa đơn đã được chủ hóa đơn xác nhận mới tham gia tính nợ và tất toán.
* Chuyển tiền thực hiện ngoài ứng dụng. Người nợ báo “đã trả”, người nhận xác nhận “đã nhận”; hệ thống chỉ theo dõi các trạng thái này.
* Ảnh hóa đơn mặc định xử lý trên thiết bị và không gửi lên dịch vụ AI đám mây.

#### 3.1.2. Kiến trúc tổng thể phần mềm

Kiến trúc client–server gồm Flutter/Android, backend FastAPI và PostgreSQL. Flutter gọi REST API qua HTTPS/JSON; backend kiểm tra quyền và xử lý nghiệp vụ. Chế độ khách, OCR và phân tích ảnh hoạt động trên thiết bị.

* **Ứng dụng Flutter:** giao diện các luồng hóa đơn, tra cứu/thống kê, nhóm và tất toán; gọi API và hiển thị thông báo đẩy.
* **Chế độ khách:** lưu dữ liệu cá nhân cục bộ, không phụ thuộc đăng nhập.
* **Expense Service:** quản lý hóa đơn, dòng hàng, người thụ hưởng và phân loại; truy vấn lịch sử theo bộ lọc/tên gần đúng, trả giá/lần mua gần nhất và thống kê.
* **Group Service:** quản lý nhóm/thành viên, gửi hóa đơn và xử lý luồng xác nhận thụ hưởng.
* **Settlement Service:** tính khoản nợ, bù trừ theo cặp/nhóm, theo dõi đã trả/đã nhận và quản lý thông tin nhận tiền.
* **Notification Service:** phát sinh thông báo nghiệp vụ và gửi qua Firebase Cloud Messaging.
* **PostgreSQL:** lưu quan hệ giữa người dùng, nhóm, hóa đơn/dòng hàng, người thụ hưởng, phiếu tất toán và khoản chuyển tiền.

Định hướng tra cứu thông minh và AI on-device. OCR, phân tích dòng hàng và gợi ý chạy cục bộ; tìm kiếm dựa trên chuẩn hóa tên và độ tương đồng, không phụ thuộc AI đám mây:

* **OCR:** ML Kit Text Recognition nhận dạng văn bản trực tiếp từ ảnh trên Android.
* **Phân tích hóa đơn:** dùng quy tắc, biểu thức chính quy và heuristic để tách tên hàng, số lượng, đơn giá. Flutter cho người dùng rà soát, sửa kết quả về cùng cấu trúc hóa đơn nhập tay trước khi gửi API.
* **Phân loại và gợi ý:** dùng từ khóa cho nhóm hàng và thống kê lịch sử cục bộ cho người thụ hưởng, không cần huấn luyện mô hình.
* **Tra cứu thông minh:** chuẩn hóa hoa/thường, dấu và khoảng trắng; xếp hạng tên gần đúng. Dữ liệu tên hàng, ngày/nơi mua, phân loại và đơn giá liên kết hóa đơn gốc phục vụ bộ lọc và đối chiếu lịch sử.

### 3.2. Phần cứng

Hệ thống gồm ứng dụng Android và máy chủ backend; yêu cầu thiết bị như sau:

* Điện thoại người dùng: smartphone Android 8.0 trở lên; camera có lấy nét tự động (khuyến nghị từ 8 MP); RAM khuyến nghị từ 3 GB để chạy OCR trên máy; dung lượng trống khoảng 150 MB; kết nối Internet cho chức năng nhóm, đồng bộ và thông báo (chế độ khách và OCR trên máy có thể sử dụng ngoại tuyến).
* Máy chủ: một máy chủ Linux (VPS/Cloud) cấu hình tối thiểu 2 vCPU, 2 GB RAM (khuyến nghị 4 GB), 40 GB SSD, có địa chỉ IP công khai và chứng chỉ HTTPS; chạy Docker, FastAPI và PostgreSQL để cung cấp API.
* Máy phát triển và kiểm thử: laptop của các thành viên cài Flutter SDK, Android Studio và Python; cần ít nhất một điện thoại Android thật để kiểm thử quét hóa đơn, thông báo và các luồng nghiệp vụ.

## 4. Kế hoạch phát triển

Dự án kéo dài 8 tuần, phát triển lặp theo Agile với các sprint ngắn. Phân tích và thiết kế chồng lấn; kiểm thử đơn vị đi cùng cài đặt, kiểm thử tích hợp tập trung từ tuần 5.

MVP gồm khách/tài khoản, nhập/quét hóa đơn, tra cứu/thống kê, nhóm/xác nhận thụ hưởng, tất toán/trạng thái thanh toán và thông báo. Kế hoạch bao gồm kiểm thử tự động, APK Android và backend Docker để bàn giao.

| Giai đoạn | Thời gian | Thành phẩm chính |
| :---- | :---- | :---- |
| **Phân tích yêu cầu** | Tuần 1 | Đặc tả yêu cầu, user story, use case, tiêu chí nghiệm thu và wireframe sơ bộ |
| **Thiết kế phần mềm** | Tuần 1–2 | ERD, activity diagram, kiến trúc, đặc tả REST API/OpenAPI và thiết kế giao diện |
| **Cài đặt** | Tuần 2–7 | Ứng dụng Flutter cho Android và backend FastAPI/PostgreSQL; triển khai theo 4 sprint |
| **Kiểm thử** | Tuần 5–8 | Unit/API/UI/integration test, bộ ảnh OCR mẫu, báo cáo và danh sách lỗi đã xử lý |
| **Triển khai, nghiệm thu** | Tuần 7–8 | Backend chạy bằng Docker, APK Android, sao lưu, tài liệu hướng dẫn và demo |

### 4.1. Phân tích yêu cầu

**Thời gian:** tuần 1.

* Làm rõ dữ liệu hóa đơn, dòng hàng dùng chung, chế độ khách, tra cứu, nhóm và tất toán. Điều phối tập hợp backlog và các điểm cần cả nhóm thống nhất.
* Xây dựng user story, use case và tiêu chí nghiệm thu cho MVP; mỗi thành viên rà soát yêu cầu và khả năng triển khai trong phần phụ trách.
* Làm rõ cách sửa hóa đơn đã xác nhận, yêu cầu đồng thuận khi tất toán theo cặp và cách chia/làm tròn VND. Phạm vi tiền tệ hiện giữ theo mục 2.

**Thành phẩm:** đặc tả yêu cầu, user story, use case, tiêu chí nghiệm thu và wireframe sơ bộ.

### 4.2. Thiết kế phần mềm

**Thời gian:** tuần 1 – 2.

* Thiết kế ERD cho người dùng, nhóm, hóa đơn/dòng hàng, người thụ hưởng và tất toán/chuyển tiền. Gắn tên hàng, đơn giá, ngày/nơi mua và phân loại với hóa đơn gốc; xác định chuẩn hóa tên và chỉ mục tra cứu.
* Vẽ activity diagram cho nhập/quét hóa đơn, gán trực tiếp hoặc qua nhóm, duyệt thụ hưởng và tất toán.
* Chốt kiến trúc và OpenAPI: endpoint, schema hóa đơn và quyền truy cập. Backend đặc tả API; Điều phối thống nhất luồng tích hợp/tiêu chí nghiệm thu; cả nhóm mô tả đầu vào, đầu ra của thuật toán tất toán.
* Thiết kế các màn hình Android chính, thống nhất luồng thao tác và cách hiển thị phần chi của từng người.

**Thành phẩm:** ERD, activity diagram, kiến trúc, OpenAPI và thiết kế giao diện.

### 4.3. Cài đặt (implement) phần mềm

**Thời gian:** tuần 2 – 7, chia thành 4 sprint theo thứ tự ưu tiên.

* **Sprint 0 (tuần 2 – 3):** dựng khung dự án, cơ sở dữ liệu, đăng nhập/khách, nhập hóa đơn và tra cứu cơ bản. Trong S0–S1, hoàn thiện khớp tên gần đúng, bộ lọc, lịch sử giá/lần mua, phân loại và thống kê.
* **Sprint 1 (tuần 4):** quản lý nhóm, gán người thụ hưởng, gửi hóa đơn để thành viên xác nhận và chủ hóa đơn duyệt.
* **Sprint 2 (tuần 5 – 6):** tất toán theo cặp/nhóm, thông báo, trạng thái đã trả/đã nhận, thông tin nhận tiền và điều hướng ứng dụng ngân hàng.
* **Sprint 3 (tuần 7):** tích hợp ML Kit, phân tích dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; cho phép rà soát/sửa trước khi xác nhận.

Mỗi sprint bàn giao bản chạy được để demo. Cuối tuần 7 hoàn thiện MVP; tuần 8 kiểm thử hồi quy, sửa lỗi, triển khai và nghiệm thu.

### 4.4. Kiểm thử phần mềm

**Thời gian:** tuần 5–8, song song với cài đặt. Điều phối tổ chức kiểm thử tích hợp và theo dõi lỗi; mỗi người duy trì unit/API test cho module của mình xuyên suốt.

* Kiểm thử tính nợ/bù trừ với nợ chéo, món dùng chung và phần tự thụ hưởng của người thanh toán; kiểm thử xếp hạng tên có dấu/không dấu và tên gần giống.
* Kiểm thử tích hợp Flutter–FastAPI: hóa đơn nhập tay và OCR sau chỉnh sửa có cùng dữ liệu dòng hàng, tổng tiền, người thanh toán và phần thụ hưởng.
* Kiểm thử UI và luồng nhập/quét → rà soát → xác nhận → tra cứu; kiểm tra bộ lọc thời gian/nơi mua, lịch sử giá và luồng thành viên xác nhận/chủ hóa đơn duyệt. Đo độ chính xác, thời gian OCR trên bộ ảnh mẫu.
* Kiểm thử quyền xem hóa đơn/lịch sử của cá nhân và nhóm, bao gồm truy cập trực tiếp API ngoài giao diện.

**Thành phẩm:** test plan, kịch bản, báo cáo kết quả và danh sách lỗi theo mức độ/trạng thái; Điều phối tổng hợp trước nghiệm thu.

### 4.5. Triển khai, bảo trì

**Thời gian:** tuần 7 – 8.

* Triển khai backend Docker trên máy chủ; cấu hình HTTPS và sao lưu PostgreSQL.
* Đóng gói APK cho người dùng thử. Điều phối chuẩn bị checklist phát hành, smoke test và phản hồi về các luồng chính.
* Bàn giao hướng dẫn sử dụng và chuẩn bị demo nghiệm thu.
* Trong thời gian đồ án, Điều phối theo dõi issue; người phụ trách module sửa lỗi, cập nhật trạng thái và chạy lại kiểm thử liên quan.

## 5. Kế hoạch nhân sự & chi phí

Nhóm có 4 vai trò: Điều phối & Flutter hỗ trợ, Flutter chính, backend/cơ sở dữ liệu và AI/tính năng thông minh. Mỗi người kiểm thử module phụ trách; Điều phối tổng hợp kết quả liên module và phối hợp xử lý lỗi trước nghiệm thu.

| Vai trò | Số người | Trách nhiệm chính |
| :---- | :---- | :---- |
| **Điều phối & Flutter hỗ trợ** | 1 | Quản lý backlog/sprint, yêu cầu, tiêu chí nghiệm thu và issue/PR checklist; xây nền Flutter dùng chung, đăng nhập/khách và thông báo. Thiết lập CI format/lint/test; phụ trách tích hợp/E2E, regression, staging, phát hành, hướng dẫn và demo. |
| **Lập trình Flutter chính** | 1 | Thiết kế UI/UX và kết nối API cho hóa đơn, tra cứu/thống kê, nhóm/xác nhận thụ hưởng và tất toán; viết widget test cho màn hình trọng tâm, sửa lỗi giao diện. |
| **Lập trình backend & cơ sở dữ liệu** | 1 | Xây FastAPI/PostgreSQL, schema/migration, JWT/phân quyền và API hóa đơn/nhóm/tất toán; phụ trách truy vấn, thuật toán tất toán, unit/API test và lệnh kiểm thử cho CI. |
| **AI & tính năng thông minh** | 1 | Tích hợp ML Kit trên thiết bị; phân tích dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng. Xây bộ ảnh mẫu, đo độ chính xác/tốc độ và sửa lỗi qua regression. |

**Nhân sự theo giai đoạn.** Cả bốn thành viên tham gia phân tích, thiết kế, lập trình, kiểm thử và báo cáo. Khi cài đặt, mỗi người phụ trách chuyên môn theo bảng vai trò và module; Điều phối tổng hợp backlog, tiến độ và tích hợp. Tuần 5–8, cả nhóm kiểm thử chéo, sửa lỗi module của mình và cùng hoàn thiện báo cáo, demo.

**Phân công theo module.** Giữ 5 module nghiệp vụ; mỗi action ghi người chính, người phối hợp và thời điểm. ĐP: Điều phối & Flutter hỗ trợ, nền dùng chung, CI/tích hợp; FE: Flutter chính; BE: backend, dữ liệu, API/thuật toán; AI: OCR, phân tích, phân loại/gợi ý. S0–S3 tương ứng các sprint ở mục 4.

| Module | Action chi tiết | Phụ trách – Thời điểm |
| :---- | :---- | :---- |
| **M1. Nền tảng, tài khoản & chế độ khách** | Dựng FastAPI/PostgreSQL, cấu trúc dự án, ERD, migration và đặc tả OpenAPI. | BE (ĐP rà soát hợp đồng API/luồng dữ liệu) – Tuần 1–2; S0 |
|  | Xây nền Flutter: điều hướng, widget, lớp API; tạo CI format/lint/test và kiểm tra PR. | ĐP (FE phối hợp tích hợp) – S0; CI xuyên suốt |
|  | Triển khai đăng ký/đăng nhập, JWT/phân quyền và chế độ khách lưu dữ liệu cá nhân cục bộ. | BE + ĐP (màn hình đăng nhập/chế độ khách); FE phối hợp luồng – S0 |
| **M2. Hóa đơn, OCR, chi tiêu cá nhân & tra cứu thông minh** | Xây API/UI nhập dòng hàng, số lượng/đơn giá, người thanh toán và thụ hưởng; kiểm tra dữ liệu khi xem lại/xác nhận hóa đơn theo tiêu chí nghiệm thu. | BE + FE; ĐP xây ca kiểm thử tích hợp – S0–S1 |
|  | Tra cứu tên gần đúng sau chuẩn hóa dấu/hoa-thường/khoảng trắng; lọc thời gian, nơi mua, phân loại, giá; đối chiếu hóa đơn gốc, đơn giá/lần mua gần nhất; thống kê tháng/phân loại. | BE + FE; AI hỗ trợ bộ ca kiểm thử; ĐP bổ sung E2E cho tìm kiếm/lọc/lịch sử giá – S0–S1 |
|  | Tích hợp ML Kit, tách dòng hàng, phân loại và gợi ý thụ hưởng; rà soát/sửa về cùng dữ liệu hóa đơn nhập tay trước khi xác nhận. | AI (OCR/phân tích) + FE (màn hình và luồng xác nhận); ĐP kiểm thử tích hợp – S3 |
| **M3. Nhóm, xác nhận thụ hưởng & thông báo** | Xây API/UI nhóm và thành viên; gửi hóa đơn, ghi xác nhận thụ hưởng và chủ hóa đơn duyệt. | BE + FE; ĐP kiểm tra tích hợp và tiêu chí nghiệm thu – S1 |
|  | Phát sinh và gửi/hiển thị thông báo FCM khi cần xác nhận, được duyệt hoặc có khoản phải trả. | BE + ĐP (tích hợp/hiển thị thông báo); FE kiểm tra liên kết với các luồng nghiệp vụ – S1–S2 |
| **M4. Tất toán & thông tin thanh toán** | Tính số dư ròng và bù trừ nhóm để giảm số lần chuyển tiền; unit test nợ chéo, món dùng chung và phần tự thụ hưởng của người trả. | BE phụ trách thuật toán/unit test; ĐP rà soát bộ tình huống và viết test tích hợp – S2 |
|  | Hiển thị khoản trả/nhận và trạng thái đã trả/đã nhận; lưu ngân hàng/QR, mở ứng dụng ngân hàng; không xử lý giao dịch. | FE (giao diện) + BE (API); ĐP kiểm thử E2E cho luồng tất toán – S2 |
| **M5. Kiểm thử, CI/CD, triển khai & tài liệu** | CI chạy format/lint, unit/API test và build khi push/PR; duy trì PR checklist, issue board, tiến độ sprint và log kiểm thử. | ĐP (BE, FE, AI cung cấp/duy trì test thuộc module) – S0–S3 |
|  | Lập test plan, E2E/regression cho tạo/xác nhận/tra cứu, nhóm/duyệt thụ hưởng và tất toán. Kiểm tra dữ liệu OCR/nhập tay, phân quyền và tìm tên; phân loại, theo dõi lỗi đến khi sửa xong. | ĐP phụ trách test tích hợp/triage; BE test API/quyền, FE test UI, AI test OCR; cả nhóm kiểm thử chéo – Tuần 5–8 |
|  | Đóng gói Docker, cấu hình HTTPS, sao lưu/thử khôi phục PostgreSQL và kiểm tra health/log; đóng gói APK, smoke test, checklist phát hành, hướng dẫn và demo. | BE + ĐP (FE/AI hỗ trợ smoke test) – Tuần 7–8 |