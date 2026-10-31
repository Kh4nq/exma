---
title: Project Proposal
project: ExMa — Nhóm 08
cover-project: NMCNPM - ExMa - 08
render:
  paper: A4
  landscape: false
  cover: true
  toc: true
  toc-depth: 3
  section-page-breaks: true
---

# Các nội dung chính

Mục tiêu tài liệu tập trung vào các chủ đề:

* Tạo ra tài liệu Project Proposal.  
* Hoàn chỉnh tài liệu Project Proposal với các nội dung:  
  * Phát biểu bài toán sơ lược  
  * Giải pháp đề xuất  
  * Kế hoạch phát triển  
  * Kế hoạch nhân sự & chi phí  
* Đọc hiểu tài liệu Project Proposal.

# 1 Bảng đánh giá thành viên

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| :---- | :---- | :---- | :---- |
| 24120063 | Nguyễn Quốc Huy | 100% |  |
| 24120189 | Nguyễn Phước Khang | 100% |  |
| 24120219 | Nguyễn Lê Minh Quân | 100% |  |
| 24120234 | Võ Đình Trường | 100% |  |

# 2 Phát biểu bài toán sơ lược

**Bối cảnh.** Trong sinh hoạt hằng ngày, mỗi người đều mua sắm nhiều thứ nhưng rất khó nhớ mình đã mua gì, ở đâu, vào lúc nào. Khi sinh hoạt chung (đi du lịch, ở chung cư, ăn uống cùng nhóm bạn), thường có một người ứng tiền trước cho nhiều khoản chi mà chỉ một phần là của riêng họ. Ghi chép thủ công, nhớ ai dùng món nào và cuối kỳ tính ai nợ ai bao nhiêu rất mất thời gian, dễ nhầm lẫn và phát sinh tranh cãi. Khi nhiều người nợ chéo nhau, thanh toán theo từng cặp còn tạo ra nhiều lần chuyển tiền không cần thiết.

**Mục tiêu.** ExMa là ứng dụng quản lý chi tiêu trên Android (Flutter), hướng tới bốn mục tiêu:

* **Quản lý chi tiêu cá nhân:** lưu trữ hóa đơn, tra cứu thông minh hàng hóa đã mua và xem lại giá/lần mua gần nhất.

* **Quản lý tập thể:** gom nhóm hóa đơn, phân định rõ ràng người thụ hưởng và tối ưu hóa các khoản nợ chéo. 

* **Tính năng thông minh:** Tự động hóa việc nhận diện dữ liệu hóa đơn, phân tích chi tiêu, tối ưu hóa tất toán.

* **Bảo mật dữ liệu:** xử lý AI trực tiếp trên thiết bị để ảnh hóa đơn không rời khỏi máy người dùng.

Ứng dụng không quản lý tài sản thật sự: sản phẩm tập trung vào quản lý hóa đơn, tra cứu thông minh hàng hóa đã mua, chia chi tiêu theo nhóm và tối ưu tất toán. Phạm vi bàn giao trong 8 tuần là ứng dụng Android dùng Flutter cùng backend FastAPI/PostgreSQL; các chức năng được xác định ngay từ đầu để hoàn thiện trong phạm vi MVP.

**Nghiệp vụ chính.**

* **Hóa đơn.** Người dùng nhập tay hoặc quét ảnh để tạo hóa đơn gồm các dòng hàng (tên hàng, đơn giá, số lượng), người thanh toán, người thụ hưởng, kèm ngày mua, nơi mua và phân loại. Người thanh toán mặc định là người quét/nhập hóa đơn (chủ hóa đơn). Một dòng hàng có thể có một hoặc nhiều người thụ hưởng (dòng hàng dùng chung). Hóa đơn chỉ được tạo chính thức sau khi chủ hóa đơn xác nhận.

* **Chi tiêu cá nhân.** Người dùng tra cứu hàng đã mua theo tên hoặc tên gần đúng; lọc theo thời gian, nơi mua, phân loại hoặc khoảng giá. Kết quả mở được hóa đơn gốc và cho biết lần mua gần nhất, nơi mua, đơn giá trước đây; hệ thống có thể gợi ý mặt hàng thường mua. Tra cứu ưu tiên chuẩn hóa chữ hoa/thường, dấu tiếng Việt, khoảng trắng và mức tương đồng của tên, không cần gửi dữ liệu lên AI đám mây. Người dùng cũng xem thống kê chi tiêu theo tháng và phân loại.

* **Chế độ khách.** Người dùng có thể dùng nhanh các chức năng cơ bản mà không cần đăng ký tài khoản; dữ liệu được lưu cục bộ trên thiết bị. Các chức năng cần tài khoản (nhóm, đồng bộ) yêu cầu đăng ký.

* Nhóm. Nhóm là tập hợp các hóa đơn có cùng bối cảnh (chuyến du lịch, nhà ở chung, ...) kèm danh sách thành viên. Nếu chủ hóa đơn không nhớ ai thụ hưởng, có thể gửi hóa đơn vào nhóm để các thành viên tự xác nhận những dòng hàng của mình; xác nhận này cần được chủ hóa đơn duyệt. Nếu nhớ hết, chủ hóa đơn tự gán và không cần dùng nhóm.

* **Tất toán.** Người dùng chọn các hóa đơn cần tất toán; hệ thống xác định khoản nợ giữa những người liên quan và thông báo cho họ. Khi tất toán theo nhóm, hệ thống tối ưu trên toàn nhóm để giảm số lần chuyển tiền cần thiết, thay vì bù trừ từng cặp.

* **Thông tin thanh toán.** Người dùng có thể lưu thông tin nhận tiền (ngân hàng, số tài khoản, mã QR) để người nợ xem, sao chép hoặc mở nhanh ứng dụng ngân hàng. Ứng dụng không giữ tiền hay thực hiện giao dịch.

**Môi trường hoạt động và ràng buộc thiết kế & triển khai.**

* Ứng dụng người dùng: viết bằng Flutter (Dart), bản bàn giao và kiểm thử mục tiêu trên Android 8.0 trở lên; dữ liệu chế độ khách được lưu cục bộ trên thiết bị.

* Xử lý OCR on-device: nhận dạng chữ trên ảnh hóa đơn bằng Google ML Kit chạy trực tiếp trên thiết bị Android; ảnh hóa đơn không cần tải lên dịch vụ AI bên ngoài.

* **Máy chủ:** REST API viết bằng Python (FastAPI), cơ sở dữ liệu PostgreSQL, đóng gói bằng Docker và chạy trên máy chủ Linux (VPS/Cloud). Thông báo đẩy qua Firebase Cloud Messaging.

* Đơn vị tiền tệ là VND (số nguyên); giao tiếp giữa ứng dụng và máy chủ qua HTTPS, xác thực bằng JWT; ứng dụng không giữ hay chuyển tiền mà chỉ ghi nhận trạng thái “đã trả” và “đã nhận”. Thời gian thực hiện 8 tuần, tập trung hoàn thiện toàn bộ chức năng MVP đã xác định.

# 3 Giải pháp đề xuất

## 3.1 Phần mềm

### 3.1.1 Danh sách các chức năng phần mềm

Bảng câu chuyện người dùng dưới đây lý giải sự cần thiết của từng chức năng (cột “Nhu cầu”) và chuyển thành danh sách yêu cầu của phần mềm (cột “Yêu cầu”).

| Nhu cầu | Yêu cầu |
| :---- | :---- |
| Là người dùng muốn dùng nhanh, tôi muốn chia hóa đơn mà không cần đăng ký tài khoản | Chế độ khách |
| Là người dùng, tôi muốn đăng ký và đăng nhập để dữ liệu được lưu lâu dài, dùng được trên nhiều thiết bị và tham gia nhóm | Đăng ký, đăng nhập |
| Là người dùng, tôi muốn nhập hóa đơn bằng tay gồm tên hàng, đơn giá, số lượng, ngày mua, nơi mua | Nhập hóa đơn thủ công |
| Là người dùng, tôi muốn chụp ảnh hóa đơn để ứng dụng tự điền các dòng hàng thay vì gõ tay | Quét hóa đơn bằng OCR |
| Là người dùng, tôi muốn hàng hóa được tự phân loại (ăn uống, đi lại, ...) | Tự động phân loại hàng hóa |
| Là người dùng, tôi muốn tra cứu hàng đã mua bằng tên hàng hoặc tên gần đúng, lọc theo thời gian, nơi mua, phân loại hay khoảng giá, và xem lại hóa đơn cùng giá/lần mua trước | Tra cứu thông minh lịch sử mua sắm |
| Là người dùng, tôi muốn xem tổng chi tiêu theo tháng và theo phân loại | Thống kê chi tiêu cá nhân |
| Là chủ hóa đơn, tôi muốn gán người thụ hưởng cho từng dòng hàng, kể cả dòng hàng dùng chung cho nhiều người | Gán người thụ hưởng |
| Là chủ hóa đơn, tôi muốn xem lại và xác nhận trước khi hóa đơn được tạo chính thức | Xác nhận hóa đơn |
| Là người dùng, tôi muốn tạo nhóm cho một chuyến đi hoặc nhà ở chung và thêm bạn bè vào | Tạo và quản lý nhóm |
| Là chủ hóa đơn không nhớ ai dùng món nào, tôi muốn gửi hóa đơn vào nhóm để mọi người tự xác nhận phần của mình | Gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn duyệt các xác nhận thụ hưởng để đảm bảo thông tin đúng | Duyệt xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn ứng dụng gợi ý người thụ hưởng dựa trên những lần chia trước | Gợi ý người thụ hưởng |
| Là người dùng, tôi muốn chọn nhiều hóa đơn để biết ai nợ ai bao nhiêu | Tất toán theo hóa đơn / theo cặp |
| Là thành viên nhóm, tôi muốn tất toán nhiều hóa đơn của nhóm một lần với số lần chuyển tiền hợp lý | Tối ưu tất toán theo nhóm |
| Là người liên quan, tôi muốn nhận thông báo khi có hóa đơn cần xác nhận thụ hưởng, hóa đơn được xác nhận hoặc có khoản phải trả | Thông báo |
| Là người nợ hoặc người nhận, tôi muốn đánh dấu đã trả và xác nhận đã nhận tiền | Theo dõi trạng thái chuyển tiền |
| Là người nhận tiền, tôi muốn lưu thông tin tài khoản để người nợ chuyển nhanh, kể cả mở thẳng ứng dụng ngân hàng | Lưu thông tin thanh toán, điều hướng tới app ngân hàng |
| Là người dùng quan tâm quyền riêng tư, tôi muốn ảnh hóa đơn được xử lý ngay trên máy của tôi | Xử lý AI on-device |
| Là người dùng, tôi muốn việc quét một hóa đơn có kết quả trong vài giây | Phản hồi nhanh  |
| Là người dùng, tôi muốn dữ liệu tài chính chỉ người liên quan mới xem được | Bảo mật và phân quyền theo người dùng / nhóm |

**Các quy định liên quan.**

* Người thanh toán mặc định là người quét hoặc nhập hóa đơn (chủ hóa đơn).

* Thành tiền của dòng hàng bằng đơn giá nhân số lượng và được phân bổ cho những người thụ hưởng của dòng hàng đó theo quy tắc chia của hệ thống.

* Dòng hàng mà người thụ hưởng chính là người thanh toán thì không phát sinh khoản nợ.

* Xác nhận thụ hưởng của thành viên nhóm cần được chủ hóa đơn duyệt.

* Chỉ hóa đơn đã được xác nhận mới được đưa vào tất toán.

* Ứng dụng không giữ tiền và không thực hiện giao dịch; chuyển tiền diễn ra ngoài ứng dụng, người nợ báo “đã trả” và người nhận xác nhận “đã nhận”.

* Ảnh hóa đơn được xử lý trên thiết bị theo mặc định; ứng dụng không chuyển ảnh lên dịch vụ AI đám mây.

### 3.1.2 Kiến trúc tổng thể phần mềm

Hệ thống theo kiến trúc client–server gồm ba tầng. Ứng dụng Flutter trên Android giao tiếp với backend qua REST API (HTTPS, JSON); chế độ khách và xử lý OCR chạy ngay trên thiết bị. Backend cung cấp các API theo nghiệp vụ tại mục 3.1.1 và dùng chung một cơ sở dữ liệu quan hệ.

[Kiến trúc tổng thể của ExMa](<https://drive.google.com/file/d/125qQJ96eIzvxBjLTlsHLnjG0xfi_WlsD/view?usp=sharing>)

*Hình 1. Kiến trúc tổng thể phần mềm*

* **Ứng dụng Flutter:** giao diện nhập/quét hóa đơn, tìm kiếm và thống kê cá nhân, quản lý nhóm, xác nhận thụ hưởng, xem kết quả tất toán, nhận thông báo đẩy.

* **Chế độ khách:** lưu dữ liệu cục bộ trên thiết bị để dùng nhanh không cần tài khoản.

* **Expense Service:** hóa đơn, dòng hàng, người thụ hưởng, phân loại, tra cứu thông minh (lọc, khớp tên gần đúng, lần mua/đơn giá gần nhất) và thống kê chi tiêu.

* **Group Service:** nhóm, thành viên, gửi hóa đơn vào nhóm, xác nhận thụ hưởng.

* **Settlement Service:** tính toán khoản nợ, tối ưu tất toán theo cặp hoặc theo nhóm, theo dõi trạng thái chuyển tiền, lưu thông tin thanh toán.

* **Notification Service:** tạo thông báo và gửi qua Firebase Cloud Messaging.

* **PostgreSQL:** lưu người dùng, hóa đơn, dòng hàng, nhóm, phiếu tất toán và các khoản chuyển tiền.

Định hướng tra cứu thông minh và AI on-device. Để tăng bảo mật, tra cứu dùng chuẩn hóa tên và xếp hạng độ tương đồng; OCR và phân tích hóa đơn chạy trên thiết bị, không phụ thuộc dịch vụ AI đám mây:

* OCR: Google ML Kit Text Recognition chạy trên thiết bị Android, ảnh hóa đơn không phải gửi ra ngoài.

* **Phân tích hóa đơn:** bộ quy tắc (biểu thức chính quy, heuristic) tách văn bản OCR thành dòng hàng, đơn giá, số lượng; người dùng luôn được xem lại và sửa trước khi xác nhận.

* **Phân loại và gợi ý:** phân loại bằng từ khóa và gợi ý người thụ hưởng dựa trên thống kê lịch sử cục bộ, không cần huấn luyện mô hình.

* Tra cứu thông minh: chuẩn hóa chữ hoa/thường, dấu tiếng Việt và khoảng trắng; cho phép khớp tên gần đúng và xếp hạng kết quả theo độ tương đồng. Người dùng có thể mở hóa đơn gốc và đối chiếu giá/lần mua trước.

## 3.2 Phần cứng

Hệ thống gồm ứng dụng Android và máy chủ backend; yêu cầu thiết bị như sau:

* Điện thoại người dùng: smartphone Android 8.0 trở lên; camera có lấy nét tự động (khuyến nghị từ 8 MP); RAM khuyến nghị từ 3 GB để chạy OCR trên máy; dung lượng trống khoảng 150 MB; kết nối Internet cho chức năng nhóm, đồng bộ và thông báo (chế độ khách và OCR trên máy có thể sử dụng ngoại tuyến).

* Máy chủ: một máy chủ Linux (VPS/Cloud) cấu hình tối thiểu 2 vCPU, 2 GB RAM (khuyến nghị 4 GB), 40 GB SSD, có địa chỉ IP công khai và chứng chỉ HTTPS; chạy Docker, FastAPI và PostgreSQL để cung cấp API.

* Máy phát triển và kiểm thử: laptop của các thành viên cài Flutter SDK, Android Studio và Python; cần ít nhất một điện thoại Android thật để kiểm thử quét hóa đơn, thông báo và các luồng nghiệp vụ.

# 4 Kế hoạch phát triển

Dự án thực hiện trong 8 tuần (7 – 8 tuần), theo mô hình phát triển lặp (Agile, sprint ngắn) để có bản chạy được sớm. Các giai đoạn chồng lấn một phần: thiết kế bắt đầu khi phân tích sắp xong, kiểm thử chạy song song với cuối giai đoạn cài đặt.

Phạm vi MVP được cố định ngay từ đầu: chế độ khách và tài khoản; nhập/quét hóa đơn; tra cứu thông minh và thống kê cá nhân; nhóm và xác nhận thụ hưởng; tối ưu tất toán; theo dõi trạng thái thanh toán; thông báo; kiểm thử tự động và triển khai backend. Bản bàn giao gồm ứng dụng Android, APK thử nghiệm và backend chạy bằng Docker.

| Giai đoạn | Thời gian | Thành phẩm chính |
| :---- | :---- | :---- |
| **Phân tích yêu cầu** | Tuần 1 | Đặc tả yêu cầu, user story, use case, tiêu chí nghiệm thu và wireframe sơ bộ |
| **Thiết kế phần mềm** | Tuần 1–2 | ERD, activity diagram, kiến trúc, đặc tả REST API/OpenAPI và thiết kế giao diện |
| **Cài đặt** | Tuần 2–7 | Ứng dụng Flutter cho Android và backend FastAPI/PostgreSQL; triển khai theo 4 sprint |
| **Kiểm thử** | Tuần 5–8 | Unit/API/UI/integration test, bộ ảnh OCR mẫu, báo cáo và danh sách lỗi đã xử lý |
| **Triển khai, nghiệm thu** | Tuần 7–8 | Backend chạy bằng Docker, APK Android, sao lưu, tài liệu hướng dẫn và demo |

## 4.1 Phân tích yêu cầu

**Thời gian:** tuần 1.

* Cả nhóm làm rõ nghiệp vụ hóa đơn/dòng hàng dùng chung, chế độ khách, tra cứu thông minh (tên gần đúng, bộ lọc, lịch sử giá và lần mua), nhóm, xác nhận thụ hưởng và tất toán; Điều phối tổng hợp backlog và các câu hỏi cần chốt.

* Điều phối tổng hợp đặc tả yêu cầu, user story, use case và tiêu chí nghiệm thu cho toàn bộ chức năng MVP; các thành viên rà soát tính khả thi trong phần chuyên môn của mình.

* Chốt các câu hỏi mở: chỉnh sửa hóa đơn sau khi xác nhận, tất toán theo cặp có cần cả hai bên đồng ý hay không, đa tiền tệ.

**Thành phẩm:** tài liệu đặc tả yêu cầu phần mềm, bảng user story, wireframe sơ bộ.

## 4.2 Thiết kế phần mềm

**Thời gian:** tuần 1 – 2.

* Thiết kế dữ liệu: ERD (người dùng, nhóm, hóa đơn, dòng hàng, người thụ hưởng, phiếu tất toán, khoản chuyển tiền); chuẩn hóa tên hàng và chỉ mục cho truy vấn theo tên/ngày/nơi mua.

* Thiết kế luồng nghiệp vụ: activity diagram cho tạo hóa đơn (nhập tay, quét, gán trực tiếp hoặc qua nhóm) và tất toán.

* Thiết kế kiến trúc và đặc tả REST API (OpenAPI): backend chốt endpoint/schema; Điều phối thống nhất quy ước API, luồng tích hợp và tiêu chí nghiệm thu; nhóm đặc tả thuật toán tối ưu tất toán theo nhóm.

* Thiết kế giao diện Android cho các màn hình chính, bảo đảm bố cục nhất quán và dễ sử dụng.

**Thành phẩm:** ERD, activity diagram, tài liệu kiến trúc, đặc tả API, bản thiết kế giao diện.

## 4.3 Cài đặt (implement) phần mềm

**Thời gian:** tuần 2 – 7, chia thành 4 sprint theo thứ tự ưu tiên.

* **Sprint 0 (tuần 2 – 3):** khung dự án, cơ sở dữ liệu, đăng nhập, chế độ khách, nhập hóa đơn và tra cứu cơ bản. Hoàn thiện tra cứu thông minh trong Sprint 0–1: khớp tên linh hoạt, bộ lọc và lịch sử giá/lần mua; kèm phân loại, thống kê cá nhân.

* **Sprint 1 (tuần 4):** nhóm, gán người thụ hưởng, gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng và chủ hóa đơn duyệt.

* **Sprint 2 (tuần 5 – 6):** tất toán theo cặp và tối ưu theo nhóm, thông báo đẩy, theo dõi trạng thái chuyển tiền, lưu thông tin thanh toán và điều hướng tới ứng dụng ngân hàng.

* **Sprint 3 (tuần 7):** Tích hợp OCR on-device bằng ML Kit, bộ phân tích dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; người dùng luôn được xem lại và chỉnh sửa trước khi xác nhận.

Mỗi sprint kết thúc bằng một bản chạy được để demo; cuối tuần 7 hoàn thiện toàn bộ chức năng MVP, tuần 8 dành cho kiểm thử hồi quy, sửa lỗi, triển khai và nghiệm thu.

## 4.4 Kiểm thử phần mềm

**Thời gian:** Tuần 6–8, song song với giai đoạn hoàn thiện cài đặt. Điều phối lập kế hoạch kiểm thử tích hợp và theo dõi lỗi; kiểm thử đơn vị/API vẫn do người phụ trách từng module thực hiện xuyên suốt.

* Kiểm thử đơn vị cho tính số dư/tối ưu tất toán và xếp hạng kết quả tra cứu (nợ chéo, dòng hàng nhiều người thụ hưởng, tên có dấu/không dấu, tên gần giống).

* Kiểm thử API và tích hợp giữa ứng dụng Flutter trên Android và backend.

* Kiểm thử giao diện và luồng chính; kiểm thử tra cứu với tên có dấu/không dấu, lỗi gõ nhẹ, bộ lọc thời gian/nơi mua và quyền xem lịch sử; kiểm thử OCR trên bộ ảnh mẫu (độ chính xác, thời gian xử lý).

* Kiểm thử phân quyền: người dùng chỉ tra cứu/xem lịch sử hóa đơn của mình và nhóm mình tham gia, kể cả khi gọi API trực tiếp.

**Thành phẩm:** test plan, kịch bản kiểm thử, báo cáo kết quả, danh sách lỗi được phân loại theo mức độ và trạng thái xử lý; Điều phối tổng hợp trước nghiệm thu.

## 4.5 Triển khai, bảo trì

**Thời gian:** tuần 7 – 8.

* Triển khai backend bằng Docker lên máy chủ, cấu hình HTTPS và sao lưu cơ sở dữ liệu.

* Đóng gói APK Android để nhóm người dùng thử cài đặt; Điều phối chuẩn bị checklist phát hành, tổ chức smoke test và thu thập phản hồi cho các luồng nghiệp vụ chính.

* Viết tài liệu hướng dẫn sử dụng và chuẩn bị buổi demo.

* Bảo trì trong thời gian đồ án: Điều phối theo dõi issue và phân công xử lý; thành viên phụ trách module sửa lỗi tương ứng, cập nhật trạng thái và chạy lại kiểm thử liên quan.

# 5 Kế hoạch nhân sự & chi phí

Nhóm gồm 4 thành viên với bốn vai trò bổ trợ: một người phụ trách chính Flutter; một người đảm nhiệm vai trò Điều phối & Flutter hỗ trợ với khối lượng giao diện nhẹ hơn, đồng thời phụ trách nền tảng Flutter dùng chung, CI và kiểm thử tích hợp; một người phụ trách backend/cơ sở dữ liệu; một người phụ trách OCR và các tính năng thông minh. Mỗi người chịu trách nhiệm kiểm thử phần việc chuyên môn của mình; Điều phối tổng hợp kiểm thử liên module và điều phối xử lý lỗi trước khi nghiệm thu.

| Vai trò | Số người | Trách nhiệm chính |
| :---- | :---- | :---- |
| **Điều phối & Flutter hỗ trợ** | 1 | Điều phối backlog/sprint, user story và tiêu chí nghiệm thu; quản lý issue/PR checklist; dựng nền Flutter dùng chung (điều hướng, widget, lớp gọi API) và một số màn hình nhẹ hơn (đăng nhập/chế độ khách, thông báo); thiết lập CI cho format/lint/test; viết kiểm thử tích hợp/E2E cho luồng cốt lõi, điều phối regression và xử lý lỗi; chuẩn bị staging, checklist phát hành, tài liệu hướng dẫn và demo. |
| **Lập trình Flutter chính** | 1 | Chịu trách nhiệm chính về UI/UX của các luồng nghiệp vụ trọng tâm: nhập/xem/xác nhận hóa đơn, chi tiêu cá nhân, tra cứu thông minh, thống kê, quản lý nhóm/xác nhận thụ hưởng và tất toán; kết nối API, viết kiểm thử widget cho màn hình trọng tâm và sửa lỗi giao diện. |
| **Lập trình backend & cơ sở dữ liệu** | 1 | FastAPI, PostgreSQL, schema/migration, đăng nhập/JWT/phân quyền, API hóa đơn/nhóm/tất toán, truy vấn và thuật toán tối ưu tất toán; viết unit test, API test và phối hợp cung cấp lệnh kiểm thử cho CI. |
| **AI & tính năng thông minh** | 1 | OCR on-device bằng ML Kit, phân tích văn bản thành dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; xây bộ ảnh kiểm thử, đánh giá độ chính xác/tốc độ và xử lý lỗi OCR theo kết quả regression. |

Nhân sự theo giai đoạn. Cả nhóm cùng phân tích và thiết kế; Điều phối tổng hợp backlog, user story và tiêu chí nghiệm thu. Trong giai đoạn cài đặt, Flutter chính phụ trách các luồng nghiệp vụ trọng tâm gồm hóa đơn, chi tiêu cá nhân, tra cứu, nhóm và tất toán; Điều phối & Flutter hỗ trợ phụ trách cấu trúc Flutter dùng chung, điều hướng, lớp gọi API và các màn hình nhẹ hơn như đăng nhập/chế độ khách, thông báo, đồng thời thiết lập CI, quản lý issue, viết kiểm thử tích hợp và điều phối tiến độ. Backend phụ trách API, dữ liệu, phân quyền và kiểm thử logic/API; AI phụ trách OCR, phân tích dòng hàng, phân loại và gợi ý. Từ tuần 5–8, Điều phối điều phối kiểm thử chéo; mỗi thành viên tự sửa lỗi trong module mình phụ trách.

Phân công theo module. Công việc được gom thành 5 module theo ngữ cảnh nghiệp vụ. Ký hiệu: ĐP (Điều phối & Flutter hỗ trợ: nền tảng Flutter dùng chung, backlog/issue, CI và kiểm thử tích hợp); FE (Flutter chính: giao diện các luồng nghiệp vụ chính); BE (backend, cơ sở dữ liệu, API và thuật toán nghiệp vụ); AI (OCR on-device, phân tích hóa đơn, phân loại và gợi ý). Mỗi action có người phụ trách chính và người phối hợp; S0–S3 là các sprint tại mục 4.

| Module | Action chi tiết | Phụ trách – Thời điểm |
| :---- | :---- | :---- |
| **M1. Nền tảng, tài khoản & chế độ khách** | Thiết lập khung FastAPI, PostgreSQL, ERD, migration, cấu trúc thư mục và đặc tả API/OpenAPI. | BE (ĐP rà soát hợp đồng API/luồng dữ liệu) – Tuần 1–2; S0 |
|  | Dựng khung Flutter, điều hướng, widget dùng chung, lớp gọi API; tạo workflow CI cơ bản cho format/lint/test và kiểm tra pull request. | ĐP (FE phối hợp tích hợp) – S0; CI xuyên suốt |
|  | Đăng ký/đăng nhập, JWT và phân quyền; chế độ khách lưu dữ liệu cá nhân cục bộ trên thiết bị. | BE + ĐP (màn hình đăng nhập/chế độ khách); FE phối hợp luồng – S0 |
| **M2. Hóa đơn, OCR, chi tiêu cá nhân & tra cứu thông minh** | API và giao diện nhập hóa đơn thủ công, dòng hàng, số lượng/đơn giá, người thụ hưởng, xem lại và xác nhận hóa đơn; thống nhất tiêu chí nghiệm thu cho luồng tạo hóa đơn. | BE + FE; ĐP xây ca kiểm thử tích hợp – S0–S1 |
|  | Tra cứu hàng đã mua: chuẩn hóa dấu/hoa-thường/khoảng trắng, khớp tên gần đúng và xếp hạng tương đồng; lọc thời gian, nơi mua, phân loại, khoảng giá; mở hóa đơn gốc và xem đơn giá/lần mua gần nhất; thống kê tháng/phân loại. | BE + FE; AI hỗ trợ bộ ca kiểm thử; ĐP bổ sung E2E cho tìm kiếm/lọc/lịch sử giá – S0–S1 |
|  | Tích hợp OCR on-device bằng ML Kit; tách văn bản thành dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; người dùng xem/sửa trước khi lưu. | AI (OCR/phân tích) + FE (màn hình và luồng xác nhận); ĐP kiểm thử tích hợp – S3 |
| **M3. Nhóm, xác nhận thụ hưởng & thông báo** | API và giao diện tạo nhóm/thành viên, gửi hóa đơn vào nhóm, thành viên xác nhận phần thụ hưởng và chủ hóa đơn duyệt. | BE + FE; ĐP kiểm tra tích hợp và tiêu chí nghiệm thu – S1 |
|  | Tạo sự kiện và gửi/hiển thị thông báo qua Firebase Cloud Messaging khi cần xác nhận, được duyệt hoặc có khoản phải trả. | BE + ĐP (tích hợp/hiển thị thông báo); FE kiểm tra liên kết với các luồng nghiệp vụ – S1–S2 |
| **M4. Tất toán & thông tin thanh toán** | Tính số dư ròng và tối ưu số lần chuyển tiền khi tất toán theo nhóm; kiểm thử unit cho nợ chéo và dòng hàng nhiều người thụ hưởng. | BE phụ trách thuật toán/unit test; ĐP rà soát bộ tình huống và viết test tích hợp – S2 |
|  | Giao diện xem khoản phải trả/nhận, đánh dấu “đã trả/đã nhận”, lưu thông tin ngân hàng/QR và mở ứng dụng ngân hàng; không xử lý giao dịch tiền. | FE (giao diện) + BE (API); ĐP kiểm thử E2E cho luồng tất toán – S2 |
| **M5. Kiểm thử, CI/CD, triển khai & tài liệu** | CI tự động chạy formatter/linter, unit test, API test và build kiểm tra khi push/pull request; duy trì PR checklist, issue board, trạng thái sprint và log kết quả kiểm thử. | ĐP (BE, FE, AI cung cấp/duy trì test thuộc module) – S0–S3 |
|  | Lập test plan và bộ E2E/regression cho các luồng: nhập/quét hóa đơn → xác nhận → tra cứu; nhóm → xác nhận thụ hưởng; tất toán. Kiểm tra phân quyền, tên có dấu/không dấu và OCR; tổng hợp, phân loại lỗi và theo dõi đến khi sửa xong. | ĐP phụ trách test tích hợp/triage; BE test API/quyền, FE test UI, AI test OCR; cả nhóm kiểm thử chéo – Tuần 5–8 |
|  | Đóng gói backend bằng Docker, cấu hình HTTPS, sao lưu PostgreSQL và thử khôi phục; kiểm tra health/log cơ bản; đóng gói APK Android, smoke test, checklist phát hành, hướng dẫn sử dụng và demo. | BE + ĐP (FE/AI hỗ trợ smoke test) – Tuần 7–8 |

Chi phí phát triển và vận hành. Đơn vị VND, quy đổi 1 USD ≈ 26.000 VND. Chi phí máy chủ tham khảo bảng giá công khai của Viettel Cloud; Firebase Cloud Messaging và GitHub Actions được dự toán theo gói miễn phí hiện hành. Các khoản còn lại là ước tính, cần chốt lại theo nhà cung cấp, khu vực triển khai và lưu lượng thực tế.

| Khoản chi | Chi tiết | Chi phí dự kiến |
| :---- | :---- | :---- |
| **Nhân công** | 4 thành viên, khoảng 15 giờ/người/tuần trong 8 tuần (khoảng 480 giờ công), không tính lương | 0 |
| **Máy chủ VPS/Cloud** | Một VPS nhỏ khoảng 250.000đ/tháng × 2 tháng; có thể chạy backend bằng Docker để demo | 500.000 |
| **Công cụ phát triển** | Flutter, FastAPI, PostgreSQL, SQLite, Docker, GitHub Actions, Figma và Firebase Cloud Messaging theo gói miễn phí | 0 |
| **Tổng chi phí phát triển** |  | **500.000** |

Chi phí vận hành (production). Dự toán năm đầu giả định khoảng 1.000 người dùng hoạt động/tháng. OCR xử lý trên thiết bị nên không dự trù chi phí AI đám mây; vẫn cần ngân sách cho máy chủ, môi trường staging, sao lưu ngoài máy chủ, email giao dịch và log/giám sát. Bảng này là chi phí tiền mặt, chưa gồm nhân lực vận hành.

| Khoản chi | Chi tiết và giả định | Năm đầu |
| :---- | :---- | :---- |
| **Máy chủ production** | 4 vCPU, 4 GB RAM, 80 GB SSD cho REST API; tham chiếu khoảng 900.000đ/tháng | 10.800.000 |
| **Máy chủ staging** | VPS staging nhỏ 1–2 vCPU, RAM khoảng 2 GB; dự trù 300.000đ/tháng | 3.600.000 |
| **Cơ sở dữ liệu & sao lưu** | PostgreSQL tự quản; sao lưu hằng ngày, bản sao ngoài máy chủ và dung lượng lưu ảnh hóa đơn; khoảng 250.000đ/tháng | 3.000.000 |
| **Email giao dịch** | Email xác thực và đặt lại mật khẩu; dự trù gói nhỏ khi vượt hạn mức miễn phí | 600.000 |
| **Thông báo đẩy** | Firebase Cloud Messaging; dự kiến chi phí tiền mặt 0 nếu dùng trong điều kiện gói hiện hành | 0 |
| **Giám sát & log** | Uptime/error monitoring và lưu log; dự trù gói cơ bản khoảng 100.000đ/tháng | 1.200.000 |
| **CI/CD** | GitHub Actions cho lint/test; giả định nằm trong hạn mức miễn phí | 0 |
| **Tên miền & chứng chỉ** | Một tên miền; HTTPS dùng chứng chỉ Let’s Encrypt miễn phí | 350.000 |
| **Dự phòng phát sinh (15%)** | Dự phòng tăng tài nguyên, lưu trữ, email hoặc chi phí ngoài dự kiến | 2.932.500 |
| **Tổng chi phí tiền mặt vận hành năm đầu** |  | **22.482.500** |

Chi phí theo quy mô. Khi số người dùng tăng, hạ tầng có thể chuyển dần từ một máy sang cơ sở dữ liệu managed và nhiều máy ứng dụng. Bảng dưới là dự toán chi phí vận hành định kỳ theo tháng; không gồm nhân lực và các khoản phát sinh lớn, sai số khoảng ±30%.

| Quy mô | Cấu hình và các khoản chính | Hạ tầng/tháng |
| :---- | :---- | :---- |
| **Khởi đầu: khoảng 1.000 người dùng hoạt động/tháng** | Một máy production và một máy staging; PostgreSQL tự quản; sao lưu, email và giám sát cơ bản; OCR chạy trên thiết bị. | Khoảng 1.600.000–2.000.000 |
| **Tăng trưởng: khoảng 10.000 người dùng/tháng** | Nâng cấu hình máy chủ; staging; PostgreSQL managed hoặc máy CSDL riêng; tăng sao lưu, email và giám sát. | Khoảng 4.800.000–6.500.000 |
| **Mở rộng: khoảng 50.000 người dùng/tháng** | Nhiều máy ứng dụng, load balancer, CSDL có dự phòng, staging và giám sát/năng lực sao lưu cao hơn. | Khoảng 13.000.000–20.000.000 |

Nhân lực vận hành. Vận hành thực tế cần xử lý sự cố, vá lỗi, cập nhật thư viện/hệ điều hành, kiểm tra sao lưu và hỗ trợ người dùng: dự kiến 2 người × 20 giờ/tháng × 150.000/giờ ≈ 6.000.000/tháng (72.000.000/năm). Cộng với khoảng 22.483.000 đồng tiền mặt, tổng chi phí sở hữu năm đầu ước khoảng 94.483.000 đồng. Nhân lực được tách riêng, không phải chi phí tiền mặt bắt buộc của đồ án 8 tuần.

Phạm vi được cố định để phù hợp với 8 tuần và lịch học của sinh viên. Nhóm triển khai đầy đủ các chức năng trong MVP đã nêu, đồng thời giới hạn kiểm thử tự động vào các luồng cốt lõi có rủi ro cao: phân quyền, tra cứu, OCR, tính nợ và tối ưu tất toán. Chi phí vận hành được rà soát theo số người dùng, dung lượng ảnh/log và nhu cầu sao lưu thực tế.

[image1]: <data:image/png;base64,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>
