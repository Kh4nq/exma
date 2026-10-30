# NMCNPM - ExMa - 8
## Project Proposal

**Bộ môn Công nghệ phần mềm**
**Khoa Công nghệ thông tin**
**Đại học Khoa học tự nhiên TP HCM**

---

## MỤC LỤC

- [Các nội dung chính](#các-nội-dung-chính)
- [1. Bảng đánh giá thành viên](#1-bảng-đánh-giá-thành-viên)
- [2. Phát biểu bài toán sơ lược](#2-phát-biểu-bài-toán-sơ-lược)
- [3. Giải pháp đề xuất](#3-giải-pháp-đề-xuất)
  - [3.1. Phần mềm](#31-phần-mềm)
  - [3.2. Phần cứng](#32-phần-cứng)
- [4. Kế hoạch phát triển](#4-kế-hoạch-phát-triển)
- [5. Kế hoạch nhân sự & chi phí](#5-kế-hoạch-nhân-sự--chi-phí)

---

## Các nội dung chính

Mục tiêu tài liệu tập trung vào các chủ đề:

- Tạo ra tài liệu Project Proposal.
- Hoàn chỉnh tài liệu Project Proposal với các nội dung:
  - Phát biểu bài toán sơ lược
  - Giải pháp đề xuất
  - Kế hoạch phát triển
  - Kế hoạch nhân sự & chi phí
- Đọc hiểu tài liệu Project Proposal.

---

## 1. Bảng đánh giá thành viên

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| :--- | :--- | :--- | :--- |
| 24120063 | Nguyễn Quốc Huy | 100% | |
| 24120189 | Nguyễn Phước Khang | 100% | |
| 24120219 | Nguyễn Lê Minh Quân | 100% | |
| 24120234 | Võ Đình Trường | 100% | |

---

## 2. Phát biểu bài toán sơ lược

**Bối cảnh.** Trong nhịp sống hiện đại, việc theo dõi chi tiết từng khoản mua sắm cá nhân (mua gì, giá bao nhiêu, ở đâu) là một rào cản lớn do đòi hỏi trí nhớ và sự tỉ mỉ. Vấn đề càng trở nên phức tạp trong các hoạt động tập thể (du lịch, ở ghép, tiệc tùng), khi một người thường phải "ứng tiền" trước cho cả nhóm. Cách ghi chép thủ công để chia tiền vừa mất thời gian, dễ gây tranh cãi, lại vừa tạo ra một mạng lưới nợ chéo rắc rối với vô số lần chuyển khoản lắt nhắt không đáng có.

**Mục tiêu.** ExpenditureManager ra đời như một trợ lý tài chính thông minh trên Android (phát triển bằng Flutter). Ứng dụng không can thiệp vào tài sản thực tế mà đóng vai trò như một trung tâm xử lý hóa đơn và gỡ rối nợ nần, tập trung vào 4 trụ cột:

- **Quản lý chi tiêu cá nhân:** lưu trữ hóa đơn số, tra cứu thông minh hàng hóa và hóa đơn đã mua.
- **Quản lý tập thể:** gom hóa đơn theo nhóm, xác định ai thụ hưởng, tất toán nhiều hóa đơn và tối ưu việc thanh toán trong nhóm.
- **Tính năng thông minh:** tự động hóa các thao tác thủ công như nhận diện hóa đơn, phân tích chi tiêu, tối ưu hóa tất toán.
- **Bảo mật dữ liệu:** ưu tiên xử lý AI ngay trên thiết bị để ảnh hóa đơn không phải rời khỏi máy người dùng.

Ứng dụng tập trung vào quản lý hóa đơn, tra cứu hàng hóa đã mua, chia chi tiêu theo nhóm và tối ưu tất toán. Hệ thống được đóng gói dưới dạng phiên bản MVP, bàn giao trong vòng 8 tuần, bao gồm ứng dụng Android và hệ thống backend FastAPI/PostgreSQL.

**Nghiệp vụ chính.**

- **Quản lý Hóa đơn:** Người dùng có thể quét ảnh hoặc nhập tay để tạo hóa đơn chi tiết đến từng dòng hàng (tên, giá, số lượng, ngày, vị trí, phân loại). Hóa đơn xác định rõ ai là người thanh toán (mặc định là người tạo) và ai là người thụ hưởng (có thể chia sẻ một món cho nhiều người). Dữ liệu chỉ chính thức được ghi nhận khi chủ hóa đơn xác nhận.
- **Tra cứu Chi tiêu Cá nhân thông minh:** Thuật toán tìm kiếm cục bộ (không cần AI đám mây) cho phép tra cứu linh hoạt, bỏ qua các rào cản về lỗi gõ, dấu tiếng Việt, hay chữ hoa/thường. Người dùng dễ dàng xem lại lịch sử giá, vị trí mua, ngày mua gần nhất của một mặt hàng cụ thể, hoặc theo dõi thống kê chi tiêu tổng quan theo tháng/danh mục.
- **Chế độ khách.** Trải nghiệm ngay các tính năng cơ bản không cần tạo tài khoản (dữ liệu lưu hoàn toàn offline). Tài khoản chỉ bắt buộc khi cần đồng bộ đám mây hoặc tham gia nhóm.
- **Không gian Nhóm:** Thiết kế dành riêng cho các sự kiện chung (du lịch, ở ghép). Chủ hóa đơn có thể đẩy biên lai vào nhóm để các thành viên tự ghi nhận phần mình đã tiêu (cần chủ hóa đơn duyệt), hoặc chủ hóa đơn tự gán quyền thụ hưởng nếu đã nắm rõ.
- **Tất toán Tối ưu:** Thay vì phải trả tiền lắt nhắt từng cặp, hệ thống thuật toán sẽ gom chung các hóa đơn cần tất toán trong nhóm và tính toán lộ trình trả nợ sao cho số lần chuyển khoản giữa các thành viên là ít nhất.
- **Thông tin thanh toán.** Lưu trữ mã QR, số tài khoản ngân hàng để người nợ có thể sao chép hoặc chuyển hướng nhanh sang app ngân hàng. Ứng dụng chỉ ghi nhận trạng thái "đã nhận/đã trả", không trực tiếp giữ hay luân chuyển dòng tiền.

**Môi trường hoạt động và ràng buộc thiết kế & triển khai.**

- **Ứng dụng:** phát triển bằng Flutter (Dart), bản bàn giao và kiểm thử trên Android 8.0 trở lên; dữ liệu chế độ khách được lưu cục bộ trên thiết bị.
- **Xử lý OCR on-device:** Tích hợp Google ML Kit để bóc tách văn bản (OCR) ngay trên điện thoại, đảm bảo quyền riêng tư tuyệt đối cho hình ảnh người dùng.
- **Backend & Cơ sở dữ liệu:** REST API xây dựng bằng Python (FastAPI), kết nối cơ sở dữ liệu PostgreSQL. Toàn bộ hệ thống máy chủ được container hóa bằng Docker, vận hành trên môi trường Linux (VPS/Cloud).
- **Giao thức & Tiêu chuẩn:** Giao tiếp qua HTTPS, bảo mật bằng JWT. Tích hợp Firebase Cloud Messaging (FCM) để đẩy thông báo. Đơn vị tiền tệ chuẩn hóa là VND (định dạng số nguyên). Tối đa hóa hiệu suất để hoàn thành cam kết 8 tuần cho bản MVP.

---

## 3. Giải pháp đề xuất

### 3.1. Phần mềm

#### Danh sách các chức năng phần mềm
Bảng dưới đây lý giải sự cần thiết của từng chức năng và yêu cầu tương ứng của phần mềm.

| Nhu cầu | Yêu cầu |
| :--- | :--- |
| Cho phép sử dụng chế độ khách lưu trữ dữ liệu offline mà không cần tài khoản. | Chế độ khách |
| Cung cấp tính năng đăng ký, đăng nhập để lưu trữ dài hạn. | Đăng ký, đăng nhập |
| Hỗ trợ nhập liệu hóa đơn bằng tay đầy đủ các trường thông tin | Nhập hóa đơn thủ công |
| Tích hợp tính năng quét hóa đơn để tự động điền dữ liệu. | Quét hóa đơn bằng OCR |
| Tự động xếp nhóm sản phẩm (ăn uống, đi lại, v.v.). | Tự động phân loại hàng hóa |
| Cho phép tìm kiếm lịch sử mua sắm bằng từ khóa gần đúng và các bộ lọc đa dạng. | Tra cứu thông minh lịch sử mua sắm |
| Thống kê tài chính cá nhân theo tháng hoặc theo danh mục. | Thống kê chi tiêu cá nhân |
| Hỗ trợ gán người thụ hưởng cho từng dòng hàng hóa. | Gán người thụ hưởng |
| Yêu cầu chủ hóa đơn duyệt trước khi dữ liệu được ghi nhận. | Xác nhận hóa đơn |
| Cho phép tạo, quản lý nhóm bạn bè hoặc phòng trọ. | Tạo và quản lý nhóm |
| Hỗ trợ đẩy hóa đơn vào nhóm để các thành viên tự nhận khoản chi của mình. | Gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng |
| Đòi hỏi sự phê duyệt từ người tạo hóa đơn đối với các xác nhận của thành viên. | Duyệt xác nhận thụ hưởng |
| Gợi ý người thụ hưởng dựa trên thói quen chia tiền trong quá khứ. | Gợi ý người thụ hưởng |
| Cho phép tất toán dựa trên từng cặp hoặc từng hóa đơn. | Tất toán theo hóa đơn / theo cặp |
| Tất toán nhiều hóa đơn của nhóm một lần với số lần chuyển tiền hợp lý | Tối ưu tất toán theo nhóm |
| Gửi thông báo đẩy khi có khoản nợ hoặc biên lai cần duyệt. | Thông báo |
| Theo dõi chi tiết tiến độ chuyển và nhận tiền. | Theo dõi trạng thái chuyển tiền |
| Lưu thông tin ngân hàng và chuyển hướng nhanh sang ứng dụng tài chính. | Lưu thông tin thanh toán, điều hướng tới app ngân hàng |
| Chạy OCR trực tiếp trên thiết bị nhằm bảo vệ quyền riêng tư. | Xử lý AI on-device |
| Đảm bảo tốc độ phản hồi tính bằng giây. | Phản hồi nhanh |
| Thiết lập phân quyền truy cập nghiêm ngặt theo cá nhân và nhóm. | Bảo mật và phân quyền theo người dùng / nhóm |

**Các quy định liên quan.**
- Người quét hoặc nhập thông tin được hệ thống mặc định là chủ hóa đơn (người thanh toán).
- Giá trị món hàng bằng đơn giá nhân số lượng, sau đó chia theo quy tắc cho những người thụ hưởng.
- Không phát sinh nợ nếu người thanh toán đồng thời là người thụ hưởng món hàng.
- Chủ hóa đơn bắt buộc phải duyệt các xác nhận từ thành viên nhóm.
- Chỉ các biên lai đã được duyệt mới hợp lệ để đưa vào tất toán.
- Ứng dụng chỉ ghi nhận trạng thái tiền tệ, hoàn toàn không can thiệp vào giao dịch thực tế.
- Toàn bộ hình ảnh hóa đơn được phân tích trên máy, không tải lên bất kỳ máy chủ đám mây nào.

#### Kiến trúc tổng thể phần mềm
Ứng dụng vận hành theo mô hình client-server 3 tầng:

- **Tầng ứng dụng (Flutter/Android):** Đảm nhiệm giao diện, xử lý chế độ khách offline và chạy Google ML Kit OCR on-device.
- **Tầng nghiệp vụ (Python FastAPI):** Cung cấp các REST API thông qua Expense Service, Group Service, Settlement Service và Notification Service.
- **Cơ sở dữ liệu (PostgreSQL):** Quản lý thông tin định danh, hóa đơn, luồng chuyển tiền và sao lưu định kỳ. Để đảm bảo bảo mật, hệ thống sử dụng thuật toán cục bộ để tra cứu và tách dòng chữ OCR thay vì sử dụng API AI đám mây.

### 3.2. Phần cứng
Hệ thống gồm ứng dụng Android và máy chủ backend; yêu cầu thiết bị như sau:

- **Thiết bị người dùng:** Yêu cầu Android 8.0 trở lên, RAM từ 3GB, camera tự động lấy nét (khuyến nghị 8MP) và 150MB dung lượng trống.
- **Máy chủ:** Vận hành trên VPS/Cloud Linux (tối thiểu 2 vCPU, RAM 2GB, SSD 40GB) cài đặt Docker.
- **Môi trường phát triển:** Laptop tích hợp Flutter SDK, Python và thiết bị Android vật lý để kiểm thử chức năng.

---

## 4. Kế hoạch phát triển

Dự án dự kiến triển khai trong khoảng 7 đến 8 tuần, áp dụng mô hình phát triển phần mềm Agile với các vòng lặp (sprint) ngắn nhằm đưa ra sản phẩm có thể hoạt động sớm nhất. Phạm vi của phiên bản dùng thử (MVP) được xác định ngay từ đầu, bao gồm các tính năng: chế độ khách, đăng nhập tài khoản, nhập/quét hóa đơn, tìm kiếm thông minh, không gian nhóm, tối ưu tất toán và nhận thông báo. Sản phẩm bàn giao sẽ bao gồm ứng dụng cài đặt trên Android (APK) và hệ thống máy chủ backend hoạt động trên Docker.

| Giai đoạn | Thời gian | Thành phẩm chính |
| :--- | :--- | :--- |
| **Phân tích yêu cầu** | Tuần 1 | Xây dựng đặc tả yêu cầu, use case, user story, wireframe và các tiêu chuẩn nghiệm thu. |
| **Thiết kế phần mềm** | Tuần 1–2 | Hoàn thiện mô hình dữ liệu (ERD), sơ đồ luồng hoạt động, cấu trúc hệ thống, đặc tả API và giao diện hiển thị. |
| **Cài đặt** | Tuần 2–7 | Lập trình ứng dụng Flutter và backend FastAPI, chia thành 4 sprint nối tiếp nhau. |
| **Kiểm thử** | Tuần 5–8 | Thực hiện song song với khâu cài đặt, bao gồm test unit, API, UI, integration và đánh giá chức năng OCR. |
| **Triển khai, nghiệm thu** | Tuần 7–8 | Đưa backend lên môi trường Docker, đóng gói file APK, cấu hình sao lưu và chuẩn bị tài liệu hướng dẫn. |

#### 4.1. Phân tích yêu cầu
**Thời gian:** tuần 1.
Toàn đội sẽ tập trung làm rõ các quy trình cốt lõi như chia sẻ dòng hàng, cơ chế tìm kiếm thông minh, quản lý nhóm và thanh toán. Vai trò điều phối sẽ đảm nhận việc tổng hợp tài liệu backlog và giải quyết các vấn đề còn tồn đọng (ví dụ: quy định sửa hóa đơn, cơ chế đồng ý tất toán).
**Thành phẩm:** tài liệu đặc tả yêu cầu phần mềm, bảng user story, wireframe sơ bộ.

#### 4.2. Thiết kế phần mềm
**Thời gian:** tuần 1 – 2.
Xây dựng thiết kế dữ liệu (chỉ mục tìm kiếm, cấu trúc ERD) và thiết kế luồng hoạt động cho việc tạo biên lai và chia tiền. Nhóm cũng sẽ chốt cấu trúc REST API, thuật toán tất toán và thiết kế UI đồng bộ cho Android.
**Thành phẩm:** ERD, activity diagram, tài liệu kiến trúc, đặc tả API, bản thiết kế giao diện.

#### 4.3. Cài đặt (implement) phần mềm
**Thời gian:** tuần 2 – 7, chia thành 4 sprint theo thứ tự ưu tiên.
- **Sprint 0 (tuần 2 – 3):** khung dự án, cơ sở dữ liệu, đăng nhập, chế độ khách, nhập hóa đơn và tra cứu cơ bản. Hoàn thiện tra cứu thông minh trong Sprint 0–1: khớp tên linh hoạt, bộ lọc và lịch sử giá/lần mua; kèm phân loại, thống kê cá nhân.
- **Sprint 1 (tuần 4):** nhóm, gán người thụ hưởng, gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng và chủ hóa đơn duyệt.
- **Sprint 2 (tuần 5 – 6):** tất toán theo cặp và tối ưu theo nhóm, thông báo đẩy, theo dõi trạng thái chuyển tiền, lưu thông tin thanh toán và điều hướng tới ứng dụng ngân hàng.
- **Sprint 3 (tuần 7):** Tích hợp OCR on-device bằng ML Kit, bộ phân tích dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; người dùng luôn được xem lại và chỉnh sửa trước khi xác nhận.

#### 4.4. Kiểm thử phần mềm
**Thời gian:** Tuần 6–8, song song với giai đoạn hoàn thiện cài đặt. Điều phối lập kế hoạch kiểm thử tích hợp và theo dõi lỗi; kiểm thử đơn vị/API vẫn do người phụ trách từng module thực hiện xuyên suốt.
Tiến hành kiểm thử từ đơn vị (unit test cho thuật toán chia nợ, xếp hạng tìm kiếm) đến tích hợp (API, UI, phân quyền). Quá trình kiểm tra đảm bảo người dùng chỉ được xem dữ liệu nhóm của mình và OCR hoạt động chuẩn xác trên các mẫu ảnh thật.
**Thành phẩm:** test plan, kịch bản kiểm thử, báo cáo kết quả, danh sách lỗi được phân loại theo mức độ và trạng thái xử lý; Điều phối tổng hợp trước nghiệm thu.

#### 4.5. Triển khai, bảo trì
**Thời gian:** tuần 7 – 8.
Đưa hệ thống lên máy chủ VPS qua Docker, thiết lập HTTPS và sao lưu định kỳ. Đội ngũ sẽ xuất file APK để thử nghiệm diện rộng (smoke test) và tiến hành vá lỗi trong suốt thời gian làm đồ án.

---

## 5. Kế hoạch nhân sự & chi phí

Đội ngũ phát triển bao gồm 4 sinh viên, đảm nhận 4 vai trò tương trợ lẫn nhau nhằm hoàn thiện dự án:

| Vai trò | Số người | Trách nhiệm chính |
| :--- | :--- | :--- |
| **Điều phối & Flutter hỗ trợ** | 1 | Đảm nhận quản lý tiến độ (sprint, backlog, issue), thiết lập quy trình tự động hóa (CI/CD), xây dựng bộ khung giao diện dùng chung trên Flutter và thực hiện kiểm thử tích hợp (E2E) |
| **Lập trình Flutter chính** | 1 | Chịu trách nhiệm trực tiếp về mặt trải nghiệm người dùng (UI/UX) cho các luồng nghiệp vụ quan trọng nhất (nhập hóa đơn, tra cứu, quản lý nhóm, tất toán) và kết nối với API. |
| **Lập trình backend & cơ sở dữ liệu** | 1 | Xây dựng hệ thống máy chủ với FastAPI và PostgreSQL, xử lý xác thực người dùng, bảo mật JWT và phát triển thuật toán tối ưu luồng tiền. |
| **AI & tính năng thông minh** | 1 | Nghiên cứu và triển khai công nghệ bóc tách văn bản (OCR ML Kit) trên thiết bị di động, tự động phân loại hàng hóa và gợi ý người thụ hưởng dựa trên dữ liệu lịch sử. |

**Nhân sự theo giai đoạn.** Cả nhóm cùng phân tích và thiết kế; Điều phối tổng hợp backlog, user story và tiêu chí nghiệm thu. Trong giai đoạn cài đặt, Flutter chính phụ trách các luồng nghiệp vụ trọng tâm gồm hóa đơn, chi tiêu cá nhân, tra cứu, nhóm và tất toán; Điều phối & Flutter hỗ trợ phụ trách cấu trúc Flutter dùng chung, điều hướng, lớp gọi API và các màn hình nhẹ hơn như đăng nhập/chế độ khách, thông báo, đồng thời thiết lập CI, quản lý issue, viết kiểm thử tích hợp và điều phối tiến độ. Backend phụ trách API, dữ liệu, phân quyền và kiểm thử logic/API; AI phụ trách OCR, phân tích dòng hàng, phân loại và gợi ý. Từ tuần 5–8, Điều phối điều phối kiểm thử chéo; mỗi thành viên tự sửa lỗi trong module mình phụ trách.

**Phân công theo module.** Công việc được gom thành 5 module theo ngữ cảnh nghiệp vụ. Ký hiệu: ĐP (Điều phối & Flutter hỗ trợ); FE (Flutter chính); BE (backend, cơ sở dữ liệu); AI (OCR on-device, gợi ý).

| Module | Action chi tiết | Phụ trách – Thời điểm |
| :--- | :--- | :--- |
| **M1. Nền tảng, tài khoản & chế độ khách** | Thiết lập khung FastAPI, PostgreSQL, ERD, migration, cấu trúc thư mục và đặc tả API/OpenAPI. | BE (ĐP rà soát hợp đồng API/luồng dữ liệu) – Tuần 1–2; S0 |
| | Dựng khung Flutter, điều hướng, widget dùng chung, lớp gọi API; tạo workflow CI cơ bản cho format/lint/test và kiểm tra pull request. | ĐP (FE phối hợp tích hợp) – S0; CI xuyên suốt |
| | Đăng ký/đăng nhập, JWT và phân quyền; chế độ khách lưu dữ liệu cá nhân cục bộ trên thiết bị. | BE + ĐP (màn hình đăng nhập/chế độ khách); FE phối hợp luồng – S0 |
| **M2. Hóa đơn, OCR, chi tiêu cá nhân & tra cứu thông minh** | API và giao diện nhập hóa đơn thủ công, dòng hàng, số lượng/đơn giá, người thụ hưởng, xem lại và xác nhận hóa đơn; thống nhất tiêu chí nghiệm thu cho luồng tạo hóa đơn. | BE + FE; ĐP xây ca kiểm thử tích hợp – S0–S1 |
| | Tra cứu hàng đã mua: chuẩn hóa dấu/hoa-thường/khoảng trắng, khớp tên gần đúng và xếp hạng tương đồng; lọc thời gian, nơi mua, phân loại, khoảng giá; mở hóa đơn gốc và xem đơn giá/lần mua gần nhất; thống kê tháng/phân loại. | BE + FE; AI hỗ trợ bộ ca kiểm thử; ĐP bổ sung E2E cho tìm kiếm/lọc/lịch sử giá – S0–S1 |
| | Tích hợp OCR on-device bằng ML Kit; tách văn bản thành dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; người dùng xem/sửa trước khi lưu. | AI (OCR/phân tích) + FE (màn hình và luồng xác nhận); ĐP kiểm thử tích hợp – S3 |
| **M3. Nhóm, xác nhận thụ hưởng & thông báo** | API và giao diện tạo nhóm/thành viên, gửi hóa đơn vào nhóm, thành viên xác nhận phần thụ hưởng và chủ hóa đơn duyệt. | BE + FE; ĐP kiểm tra tích hợp và tiêu chí nghiệm thu – S1 |
| | Tạo sự kiện và gửi/hiển thị thông báo qua Firebase Cloud Messaging khi cần xác nhận, được duyệt hoặc có khoản phải trả. | BE + ĐP (tích hợp/hiển thị thông báo); FE kiểm tra liên kết với các luồng nghiệp vụ – S1–S2 |
| **M4. Tất toán & thông tin thanh toán** | Tính số dư ròng và tối ưu số lần chuyển tiền khi tất toán theo nhóm; kiểm thử unit cho nợ chéo và dòng hàng nhiều người thụ hưởng. | BE phụ trách thuật toán/unit test; ĐP rà soát bộ tình huống và viết test tích hợp – S2 |
| | Giao diện xem khoản phải trả/nhận, đánh dấu “đã trả/đã nhận”, lưu thông tin ngân hàng/QR và mở ứng dụng ngân hàng; không xử lý giao dịch tiền. | FE (giao diện) + BE (API); ĐP kiểm thử E2E cho luồng tất toán – S2 |
| **M5. Kiểm thử, CI/CD, triển khai & tài liệu** | CI tự động chạy formatter/linter, unit test, API test và build kiểm tra khi push/pull request; duy trì PR checklist, issue board, trạng thái sprint và log kết quả kiểm thử. | ĐP (BE, FE, AI cung cấp/duy trì test thuộc module) – S0–S3 |
| | Lập test plan và bộ E2E/regression cho các luồng: nhập/quét hóa đơn → xác nhận → tra cứu; nhóm → xác nhận thụ hưởng; tất toán. Kiểm tra phân quyền, tên có dấu/không dấu và OCR; tổng hợp, phân loại lỗi và theo dõi đến khi sửa xong. | ĐP phụ trách test tích hợp/triage; BE test API/quyền, FE test UI, AI test OCR; cả nhóm kiểm thử chéo – Tuần 5–8 |
| | Đóng gói backend bằng Docker, cấu hình HTTPS, sao lưu PostgreSQL và thử khôi phục; kiểm tra health/log cơ bản; đóng gói APK Android, smoke test, checklist phát hành, hướng dẫn sử dụng và demo. | BE + ĐP (FE/AI hỗ trợ smoke test) – Tuần 7–8 |

**Chi phí phát triển và vận hành.** Đơn vị VND, quy đổi 1 USD ≈ 26.000 VND. Chi phí máy chủ tham khảo bảng giá công khai của Viettel Cloud; Firebase Cloud Messaging và GitHub Actions được dự toán theo gói miễn phí hiện hành. Các khoản còn lại là ước tính, cần chốt lại theo nhà cung cấp, khu vực triển khai và lưu lượng thực tế.

| Khoản chi | Chi tiết | Chi phí dự kiến |
| :--- | :--- | :--- |
| **Nhân công** | 4 thành viên, khoảng 15 giờ/người/tuần trong 8 tuần (khoảng 480 giờ công), không tính lương | 0 |
| **Máy chủ VPS/Cloud** | Một VPS nhỏ khoảng 250.000đ/tháng × 2 tháng; có thể chạy backend bằng Docker để demo | 500.000 |
| **Công cụ phát triển** | Flutter, FastAPI, PostgreSQL, SQLite, Docker, GitHub Actions, Figma và Firebase Cloud Messaging theo gói miễn phí | 0 |
| **Tổng chi phí phát triển** | | **500.000** |

**Chi phí vận hành (production).** Dự toán năm đầu giả định khoảng 1.000 người dùng hoạt động/tháng. OCR xử lý trên thiết bị nên không dự trù chi phí AI đám mây; vẫn cần ngân sách cho máy chủ, môi trường staging, sao lưu ngoài máy chủ, email giao dịch và log/giám sát. Bảng này là chi phí tiền mặt, chưa gồm nhân lực vận hành.

| Khoản chi | Chi tiết và giả định | Năm đầu |
| :--- | :--- | :--- |
| **Máy chủ production** | 4 vCPU, 4 GB RAM, 80 GB SSD cho REST API; tham chiếu khoảng 900.000đ/tháng | 10.800.000 |
| **Máy chủ staging** | VPS staging nhỏ 1–2 vCPU, RAM khoảng 2 GB; dự trù 300.000đ/tháng | 3.600.000 |
| **Cơ sở dữ liệu & sao lưu** | PostgreSQL tự quản; sao lưu hằng ngày, bản sao ngoài máy chủ và dung lượng lưu ảnh hóa đơn; khoảng 250.000đ/tháng | 3.000.000 |
| **Email giao dịch** | Email xác thực và đặt lại mật khẩu; dự trù gói nhỏ khi vượt hạn mức miễn phí | 600.000 |
| **Thông báo đẩy** | Firebase Cloud Messaging; dự kiến chi phí tiền mặt 0 nếu dùng trong điều kiện gói hiện hành | 0 |
| **Giám sát & log** | Uptime/error monitoring và lưu log; dự trù gói cơ bản khoảng 100.000đ/tháng | 1.200.000 |
| **CI/CD** | GitHub Actions cho lint/test; giả định nằm trong hạn mức miễn phí | 0 |
| **Tên miền & chứng chỉ** | Một tên miền; HTTPS dùng chứng chỉ Let’s Encrypt miễn phí | 350.000 |
| **Dự phòng phát sinh (15%)** | Dự phòng tăng tài nguyên, lưu trữ, email hoặc chi phí ngoài dự kiến | 2.932.500 |
| **Tổng chi phí tiền mặt vận hành năm đầu** | | **22.482.500** |

**Chi phí theo quy mô.** Khi số người dùng tăng, hạ tầng có thể chuyển dần từ một máy sang cơ sở dữ liệu managed và nhiều máy ứng dụng. Bảng dưới là dự toán chi phí vận hành định kỳ theo tháng; không gồm nhân lực và các khoản phát sinh lớn, sai số khoảng ±30%.

| Quy mô | Cấu hình và các khoản chính | Hạ tầng/tháng |
| :--- | :--- | :--- |
| **Khởi đầu: khoảng 1.000 người dùng hoạt động/tháng** | Một máy production và một máy staging; PostgreSQL tự quản; sao lưu, email và giám sát cơ bản; OCR chạy trên thiết bị. | Khoảng 1.600.000–2.000.000 |
| **Tăng trưởng: khoảng 10.000 người dùng/tháng** | Nâng cấu hình máy chủ; staging; PostgreSQL managed hoặc máy CSDL riêng; tăng sao lưu, email và giám sát. | Khoảng 4.800.000–6.500.000 |
| **Mở rộng: khoảng 50.000 người dùng/tháng** | Nhiều máy ứng dụng, load balancer, CSDL có dự phòng, staging và giám sát/năng lực sao lưu cao hơn. | Khoảng 13.000.000–20.000.000 |

**Nhân lực vận hành.** Vận hành thực tế cần xử lý sự cố, vá lỗi, cập nhật thư viện/hệ điều hành, kiểm tra sao lưu và hỗ trợ người dùng: dự kiến 2 người × 20 giờ/tháng × 150.000/giờ ≈ 6.000.000/tháng (72.000.000/năm). Cộng với khoảng 22.483.000 đồng tiền mặt, tổng chi phí sở hữu năm đầu ước khoảng 94.483.000 đồng. Nhân lực được tách riêng, không phải chi phí tiền mặt bắt buộc của đồ án 8 tuần.

**Phạm vi được cố định** để phù hợp với 8 tuần và lịch học của sinh viên. Nhóm triển khai đầy đủ các chức năng trong MVP đã nêu, đồng thời giới hạn kiểm thử tự động vào các luồng cốt lõi có rủi ro cao: phân quyền, tra cứu, OCR, tính nợ và tối ưu tất toán. Chi phí vận hành được rà soát theo số người dùng, dung lượng ảnh/log và nhu cầu sao lưu thực tế.