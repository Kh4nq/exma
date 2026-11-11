---
title: Phân tích yêu cầu ExMa
project: ExMa Nhóm 8
course: Nhập môn Công nghệ phần mềm
render:
  cover: false
  toc: false
  section-page-breaks: false
  paper: Letter
---

# PHÂN TÍCH YÊU CẦU

**Mã tài liệu** NMCNPM – ExMa – Nhóm 8 – V2  
**Đơn vị** Bộ môn Công nghệ phần mềm, Khoa Công nghệ thông tin, Đại học Khoa học tự nhiên TP HCM

## MỤC LỤC

- [1. Bảng đánh giá thành viên](#exma-1)
- [2. Mô tả bài toán](#exma-2)
- [3. Tổng quan yêu cầu](#exma-3)
  - [3.1. Danh sách các stakeholder](#exma-3-1)
  - [3.2. Danh sách yêu cầu](#exma-3-2)
- [4. Đặc tả yêu cầu](#exma-4)
  - [4.1. Sơ đồ Use Case](#exma-4-1)
  - [4.2. Đặc tả Use Case](#exma-4-2)
  - [4.3. Ánh xạ và sơ đồ đối chiếu nguồn Quân](#exma-4-3)
- [5. Bản mẫu (Prototype)](#exma-5)
  - [5.1. Tình trạng và cách đọc Prototype](#exma-5-1)
  - [5.2. Truy cập và khôi phục tài khoản](#exma-5-2)
  - [5.3. Lập hóa đơn từ ảnh và phân bổ phần dùng](#exma-5-3)
  - [5.4. Bỏ và khôi phục bản nháp](#exma-5-4)
  - [5.5. Thành viên gửi phần dùng, chủ hóa đơn duyệt](#exma-5-5)
  - [5.6. Tất toán, báo chuyển và xác nhận thực nhận](#exma-5-6)
  - [5.7. Điều chỉnh sau tất toán](#exma-5-7)
  - [5.8. Điều hướng, tra cứu và quản lý tài khoản](#exma-5-8)
  - [5.9. Màn hình chưa có PNG riêng](#exma-5-9)
  - [5.10. Ca kiểm chứng và giới hạn bằng chứng](#exma-5-10)

## Mục tiêu tài liệu

ExMa – Expense Management, Nhóm 8

Tài liệu hợp nhất Requirements Analysis V2, giữ cấu trúc Template 1 và phạm vi Proposal; dùng chung nội dung cho Markdown và Word. Mã UC-xx/FR-xxx/NFR-xxx giữ từ V1; Uxxx là mã đối chiếu Quân; EX là thiết kế đề xuất chưa được duyệt.

Bản V2 tích hợp 38 ảnh Figma và ba sơ đồ Quân đã cập nhật mã. Các ảnh là dữ liệu mô phỏng phục vụ rà soát thiết kế; không chứng minh phần mềm đã cài đặt, OCR hoặc giao dịch ngân hàng đã hoạt động. Quyết định còn mở được ghi ở mục 3.2.3 và danh mục EX ở 3.2.5.

<a id="exma-1"></a>

## 1. Bảng đánh giá thành viên

Thông tin MSSV, họ tên và 100% đóng góp giữ theo bảng trong Proposal ExMa. Bản Quân ghi chờ xác nhận; V2 không thay dữ liệu nguồn chính thức bằng trạng thái dự thảo. Chữ ký để trống để thành viên ký thật.

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
|---------------|---------------------------------|-----------------------------|------------------------|
| 24120063 | Nguyễn Quốc Huy | 100% |  |
| 24120189 | Nguyễn Phước Khang | 100% |  |
| 24120219 | Nguyễn Lê Minh Quân | 100% |  |
| 24120234 | Võ Đình Trường | 100% |  |

<a id="exma-2"></a>

## 2. Mô tả bài toán

<a id="exma-bi-cnh-v-vn-"></a>

#### Bối cảnh và vấn đề

Trong sinh hoạt hằng ngày, người dùng khó nhớ một mặt hàng đã mua khi nào, ở đâu và với đơn giá bao nhiêu. Hóa đơn giấy dễ thất lạc; việc nhập lại toàn bộ thông tin tốn thời gian. Khi đi du lịch, ở chung hoặc ăn uống cùng bạn bè, một người thường ứng tiền cho nhiều người nhưng không phải ai cũng dùng mọi món. Ghi chép tổng tiền mà không ghi người thụ hưởng từng dòng làm sai lệch chi phí cá nhân và gây khó khăn khi đối chiếu.

Nhóm còn gặp tình huống chủ hóa đơn không nhớ ai dùng món nào. Nếu tự phân bổ khi chưa có xác nhận, kết quả có thể thiếu căn cứ. Cuối đợt sinh hoạt, các khoản nợ chéo làm tăng số lần chuyển tiền và việc báo đã chuyển dễ bị nhầm với việc bên nhận đã xác nhận. Bài toán cần một nguồn dữ liệu rõ ràng từ hóa đơn đến phần thụ hưởng và trạng thái tất toán.

<a id="exma-mc-tiu-v-gii-php"></a>

#### Mục tiêu và giải pháp

ExMa – Expense Management là ứng dụng Android do Nhóm 8 thực hiện, hỗ trợ lưu hóa đơn và quản lý chi tiêu cá nhân trước, sau đó chia sẻ với những người liên quan khi cần. Người dùng nhập tay hoặc quét ảnh, kiểm tra các dòng hàng, gán một hoặc nhiều người thụ hưởng và xác nhận để tạo hóa đơn chính thức. Người thanh toán mặc định là chủ hóa đơn. Nhóm là bối cảnh gom hóa đơn, không phải điều kiện bắt buộc khi tạo hóa đơn.

Khi cần thu thập phần thụ hưởng, chủ hóa đơn gửi hóa đơn vào nhóm. Thành viên nhận phần của mình; chủ hóa đơn duyệt trước khi phần đó được dùng làm căn cứ tính nợ. ExMa cho phép tra cứu tên hàng gần đúng, lọc lịch sử, đối chiếu lần mua và đơn giá trước, xem thống kê theo tháng/phân loại. Hệ thống tổng hợp công nợ từ hóa đơn hợp lệ, hỗ trợ tất toán theo hóa đơn/theo cặp và giảm số lần chuyển khi tất toán toàn nhóm. Chuyển tiền diễn ra ngoài ExMa; ứng dụng hiển thị thông tin nhận tiền, QR hoặc mở ứng dụng ngân hàng và ghi nhận báo đã trả/xác nhận đã nhận.

<a id="exma-ngi-dng-v-phm-vi"></a>

#### Người dùng và phạm vi

Người dùng cá nhân cần ghi nhớ lịch sử mua sắm; các nhóm bạn, người ở chung và nhóm du lịch cần minh bạch phần chi và nợ. Chế độ khách cung cấp chức năng cơ bản với dữ liệu cục bộ. Đăng ký/đăng nhập mở quyền sử dụng nhóm và đồng bộ. Phạm vi MVP gồm tài khoản/khách, hóa đơn/OCR, phân loại/gợi ý theo lịch sử, tra cứu/thống kê, nhóm và duyệt thụ hưởng, công nợ/tất toán, thông tin nhận tiền và thông báo. ExMa không giữ tiền hoặc thực hiện giao dịch ngân hàng; quản lý đầu tư, ví tài chính, ngân sách phức tạp, chatbot và dự báo không thuộc phạm vi này.

<a id="exma-mi-trng-v-rng-buc"></a>

#### Môi trường và ràng buộc

Ứng dụng dùng Flutter/Dart, bàn giao và kiểm thử trên Android 8.0 trở lên. Khách lưu dữ liệu trên thiết bị; OCR bằng Google ML Kit, tách dòng bằng regex/heuristic, phân loại từ khóa và gợi ý lịch sử cục bộ. Người dùng luôn được sửa kết quả nhận dạng trước khi xác nhận. Ảnh hóa đơn không gửi lên dịch vụ AI đám mây. Internet phục vụ nhóm, đồng bộ và thông báo; OCR và chế độ khách có thể hoạt động ngoại tuyến.

Backend dùng FastAPI/Python, PostgreSQL, REST API qua HTTPS/JSON, xác thực JWT, đóng gói Docker trên Linux VPS/Cloud; thông báo đẩy qua Firebase Cloud Messaging. Tiền tệ MVP là VND nguyên. Thiết bị camera lấy nét tự động, RAM từ 3 GB và dung lượng khoảng 150 MB là cấu hình khuyến nghị của Proposal. Bản bàn giao trong 8 tuần gồm APK Android, backend Docker và tài liệu/kiểm thử liên quan. Các quy tắc chưa chốt được ghi tại mục 3.2.3 để nhóm phê duyệt trước khi nghiệm thu.

Trong V2, ba nhãn Cá nhân, Chia trực tiếp và Nhóm được dùng để giải thích ngữ cảnh UI: không biến nhóm thành điều kiện bắt buộc. “Chốt” trên Figma tương ứng thao tác chủ xác nhận hóa đơn; “người ứng” tương ứng người thanh toán, mặc định là chủ. Các thiết kế sửa/hủy sau chốt, đổi người ứng, nhận một phần và hoàn tiền vẫn ở danh mục EX chờ quyết định.

<a id="exma-3"></a>

## 3. Tổng quan yêu cầu

<a id="exma-3-1"></a>

### 3.1. Danh sách các stakeholder

Stakeholder có quyền lợi hoặc trách nhiệm với dự án; actor là vai trò tương tác trong Use Case. Một người có thể giữ nhiều vai trò theo hóa đơn/nhóm/khoản. Giảng viên, đội phát triển và vận hành không tự có chức năng quản trị ứng dụng khi Proposal chưa xác định.

| STT | Stakeholder | Vai trò và quyền lợi |
|------|----------------------------|-------------------------------------------------------------------|
| 1 | Người dùng cá nhân và khách | Ghi hóa đơn, tìm lại hàng/giá, xem phần chi của mình; cần thao tác nhanh, dữ liệu riêng tư và không mất bản ghi cục bộ. Khách chưa có danh tính cộng tác. |
| 2 | Chủ hóa đơn và người thanh toán | Tạo, rà soát và xác nhận hóa đơn; gán/duyệt người hưởng, đối chiếu khoản đã ứng. Hai vai trò mặc định cùng người theo Proposal. |
| 3 | Người thụ hưởng và thành viên nhóm | Nhận phần dùng thực tế, kiểm tra phân bổ và khoản nợ; cần minh bạch, tránh phần chưa được duyệt trở thành nợ. |
| 4 | Người phải trả và người nhận tiền | Xem thông tin nhận tiền, báo trả và xác nhận nhận; cần phân biệt sự kiện do người dùng khai báo và giao dịch ngân hàng bên ngoài. |
| 5 | Người tạo hoặc quản lý nhóm | Tổ chức bối cảnh và thành viên; cần quyền được xác định, không làm mất lịch sử hóa đơn/công nợ khi thành viên thay đổi. |
| 6 | Nhóm phát triển ExMa Nhóm 8 | Phân tích, thiết kế, xây dựng và kiểm thử Flutter/backend/OCR; cần phạm vi 8 tuần rõ, dữ liệu thử và quyết định nghiệp vụ được xác nhận. |
| 7 | Giảng viên và đơn vị đào tạo | Cung cấp template, hướng dẫn và đánh giá đồ án theo yêu cầu môn học; cần tài liệu nhất quán, minh chứng kiểm thử và sản phẩm trong phạm vi đã đăng ký. |
| 8 | Người vận hành backend | Triển khai Docker/Linux, kiểm tra health/log, sao lưu/khôi phục; cần quan sát sự cố mà hạn chế tiếp cận nội dung hóa đơn. Là vai trò vận hành, chưa có yêu cầu ứng dụng quản trị riêng. |
| 9 | Nền tảng Android và dịch vụ tích hợp | Android cung cấp camera/quyền/lưu trữ và khả năng mở app ngân hàng; ML Kit là SDK nội bộ thiết bị; FCM hỗ trợ truyền thông báo. Đây là bên phụ thuộc kỹ thuật, không tự tạo quyền xem dữ liệu tài chính. |

![Hình 1. Bối cảnh ExMa giữ từ V1, phù hợp Proposal. ML Kit và backend nằm trong hệ thống; ngân hàng thực hiện giao dịch bên ngoài.](../images/NguyenPhuocKhang/v1-context.png)

<a id="exma-3-2"></a>

### 3.2. Danh sách yêu cầu

<a id="exma-3-2-1"></a>

#### 3.2.1. Đặc tả yêu cầu chức năng

Giữ FR-001–FR-042 để truy vết. Mỗi yêu cầu có điều kiện áp dụng và tiêu chí kiểm chứng. Phần thuộc phạm vi lấy từ Proposal; các chính sách A-/Q- và UX được ghi rõ là đề xuất. Pxx/bảng xx tham chiếu bản trích xuất Proposal đã kiểm tra của V1. Mã FR dạng hai chữ số và chữ cái là mã nguồn Quân, chỉ dùng trong bảng ánh xạ, không tạo hệ thống FR thứ hai.

<a id="exma-ti-khon-v-khch"></a>

#### Tài khoản và khách

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-001 – Dùng chế độ khách | Cho phép sử dụng chức năng cá nhân cơ bản không đăng ký và lưu dữ liệu trên thiết bị.<br>Điều kiện: Kho khách cục bộ khả dụng, chưa cần mạng/tài khoản.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Tạo và mở lại hóa đơn khách khi không có mạng; dữ liệu còn sau khi mở lại ứng dụng.<br>UC: UC-01<br>Nguồn Proposal: P57, P88, P101<br>Quân: FR-01a |
| FR-002 – Đăng ký | Cho phép tạo tài khoản để dùng chức năng cần danh tính và lưu dữ liệu lâu dài.<br>Điều kiện: Người chưa có tài khoản; kết nối backend; phương thức theo A-02.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Tạo tài khoản hợp lệ và từ chối danh tính trùng; phương thức cụ thể theo A-02.<br>UC: UC-02<br>Nguồn Proposal: Bảng 73, bảng 148 M1<br>Quân: FR-01c |
| FR-003 – Phiên đăng nhập | Xác thực người dùng để truy cập dữ liệu được cấp quyền; kết thúc phiên tại thiết bị theo đề xuất A-02.<br>Điều kiện: Tài khoản tồn tại; xác thực cần kết nối; kết thúc phiên cần phiên hiện hành.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | JWT hợp lệ truy cập đúng dữ liệu; token hết hạn không cho ghi vào tài khoản.<br>UC: UC-03<br>Nguồn Proposal: P65, bảng 73<br>Quân: FR-01b, FR-01e |
| FR-004 – Đồng bộ tài khoản | Cho phép người dùng đã đăng nhập truy cập dữ liệu tài khoản được lưu trên máy chủ từ nhiều thiết bị.<br>Điều kiện: Đã đăng nhập, dữ liệu thuộc tài khoản và backend khả dụng.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Hóa đơn đã lưu thành công ở thiết bị A xuất hiện ở thiết bị B cùng tài khoản, không nhân bản.<br>UC: UC-04<br>Nguồn Proposal: Bảng 73, P57, P84<br>Quân: không tương ứng trực tiếp |

<a id="exma-ha-n-v-thng-minh"></a>

#### Hóa đơn và thông minh

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-005 – Nhập hóa đơn | Cho nhập ngày mua, nơi mua và danh sách dòng gồm tên hàng, đơn giá, số lượng.<br>Điều kiện: Kho khách hoặc tài khoản có quyền tạo; không cần nhóm.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Màn hình xem lại phản ánh đúng dữ liệu nhập; chưa xác nhận thì chưa là hóa đơn chính thức.<br>UC: UC-05<br>Nguồn Proposal: P55, bảng 73<br>Quân: FR-03a |
| FR-006 – Người thanh toán mặc định | Đặt người quét/nhập làm chủ hóa đơn và người thanh toán mặc định.<br>Điều kiện: Đang nhập/quét; chủ được xác định từ người tạo.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Bản xem lại hiển thị người tạo là người trả mặc định; thay người trả theo Q-04.<br>UC: UC-05, UC-06<br>Nguồn Proposal: P55, P76<br>Quân: FR-03a |
| FR-007 – Nhận dạng ảnh | Cho phép nhận dạng chữ từ ảnh hóa đơn bằng ML Kit trên thiết bị.<br>Điều kiện: Có camera/quyền hoặc ảnh đọc được và tài nguyên ML Kit tại thiết bị.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Ảnh mẫu được xử lý cục bộ và trả văn bản hoặc lỗi có thể xử lý.<br>UC: UC-06<br>Nguồn Proposal: P63, P95<br>Quân: FR-08a |
| FR-008 – Phân tích dòng OCR | Tách văn bản nhận dạng thành tên hàng, đơn giá và số lượng bằng regex/heuristic.<br>Điều kiện: Có văn bản OCR; bộ regex/heuristic tại thiết bị.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Dữ liệu OCR hiện trong bảng kiểm tra và có thể sửa từng trường.<br>UC: UC-06<br>Nguồn Proposal: P96<br>Quân: FR-08b |
| FR-009 – Rà soát kết quả OCR | Cho phép sửa/bổ sung/bỏ dòng nhận dạng sai trước khi xác nhận hóa đơn.<br>Điều kiện: Đang rà soát, trước xác nhận chính thức.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Dòng sửa được tính lại; từ bỏ kết quả OCR không tạo hóa đơn chính thức.<br>UC: UC-06, UC-10<br>Nguồn Proposal: P55, P96<br>Quân: FR-08b |
| FR-010 – Phân loại từ khóa | Gợi ý phân loại hàng hóa bằng từ khóa và cho kiểm tra lại phân loại trước xác nhận.<br>Điều kiện: Có tên hàng và bộ từ khóa, trước khi xác nhận.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Dòng có từ khóa được gợi ý; không khớp thì yêu cầu người dùng xem lại thay vì khẳng định đúng.<br>UC: UC-07<br>Nguồn Proposal: P97, bảng 73<br>Quân: FR-03c |
| FR-011 – Gán người thụ hưởng | Cho chủ hóa đơn gán một hoặc nhiều người thụ hưởng ở từng dòng mà không bắt buộc có nhóm.<br>Điều kiện: Chủ có quyền gán, danh tính người hưởng theo Q-04.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Một hóa đơn cá nhân có dòng dùng riêng và dòng dùng chung với danh sách người hưởng khác nhau.<br>UC: UC-08<br>Nguồn Proposal: P55, P58<br>Quân: FR-04a |
| FR-012 – Phân bổ dòng hàng | Tính thành tiền bằng đơn giá nhân số lượng và phân bổ theo người hưởng; không tạo nợ cho phần người trả tự hưởng.<br>Điều kiện: Có dòng và tập người hưởng hợp lệ; quy tắc chia theo Q-01.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Tổng phân bổ bằng thành tiền; phần người trả không xuất hiện thành khoản tự nợ. Quy tắc chia theo A-01.<br>UC: UC-08, UC-21<br>Nguồn Proposal: P77–78<br>Quân: FR-04a |
| FR-013 – Gợi ý người hưởng | Gợi ý người thụ hưởng dựa trên thống kê những lần chia trước trong lịch sử cục bộ.<br>Điều kiện: Chủ đang gán; chỉ dùng lịch sử cục bộ được phép.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Có lịch sử phù hợp thì hiện gợi ý; chỉ áp dụng khi chủ hóa đơn chọn.<br>UC: UC-09<br>Nguồn Proposal: P97, bảng 73<br>Quân: FR-04d |
| FR-014 – Xem lại và xác nhận | Cho chủ hóa đơn xem dữ liệu và tổng phân bổ trước khi xác nhận để tạo hóa đơn chính thức.<br>Điều kiện: Đúng chủ, dữ liệu và phân bổ hợp lệ, trước ghi chính thức.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Xác nhận hợp lệ lưu một hóa đơn chính thức; nút xác nhận không tự được kích hoạt bởi OCR.<br>UC: UC-10<br>Nguồn Proposal: P55, P80<br>Quân: FR-03a, FR-04c |
| FR-015 – Xem hóa đơn | Cho xem danh sách và chi tiết hóa đơn cá nhân hoặc nhóm mà người dùng được phép truy cập.<br>Điều kiện: Kho khách hoặc người có quyền xem từng hóa đơn/nhóm.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Mở hóa đơn đúng dòng hàng/ngày/nơi mua; người ngoài phạm vi bị từ chối cả tại API.<br>UC: UC-11, UC-17<br>Nguồn Proposal: P56, P134<br>Quân: FR-05a |

<a id="exma-tra-cu-v-thng-k"></a>

#### Tra cứu và thống kê

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-016 – Tra cứu tên gần đúng | Chuẩn hóa hoa/thường, dấu tiếng Việt, khoảng trắng và khớp gần đúng tên hàng.<br>Điều kiện: Có lịch sử được phép; tên hàng được chuẩn hóa.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Các biến thể tên theo bộ dữ liệu kiểm thử trả về mặt hàng liên quan.<br>UC: UC-12<br>Nguồn Proposal: P56, P98<br>Quân: FR-11b |
| FR-017 – Xếp hạng tương đồng | Sắp kết quả tra cứu theo độ tương đồng tên đã chuẩn hóa.<br>Điều kiện: Có tập kết quả hợp quyền và tham số tương đồng được chốt.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Bộ ca chuẩn có thứ tự phù hợp; điểm hòa và ngưỡng được xác nhận theo Q-11.<br>UC: UC-12<br>Nguồn Proposal: P98, P131<br>Quân: FR-11b |
| FR-018 – Bộ lọc lịch sử | Cho lọc theo thời gian, nơi mua, phân loại và khoảng giá đồng thời với từ khóa.<br>Điều kiện: Các bộ lọc hợp lệ trong phạm vi lịch sử được phép.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Kết quả thỏa mọi bộ lọc hợp lệ; khoảng đảo ngược được báo lỗi.<br>UC: UC-12<br>Nguồn Proposal: P56, bảng 148 M2<br>Quân: FR-11b |
| FR-019 – Lịch sử mua và giá | Cho mở hóa đơn gốc từ kết quả và xem lần mua gần nhất, nơi mua, đơn giá trước đây.<br>Điều kiện: Có dòng/kết quả mặt hàng truy được hóa đơn gốc.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Kết quả chi tiết truy được hóa đơn nguồn và thể hiện đơn giá thay vì nhầm tổng dòng.<br>UC: UC-13<br>Nguồn Proposal: P56, P98<br>Quân: FR-09b, FR-11b |
| FR-020 – Mặt hàng thường mua | Có thể gợi ý mặt hàng thường mua dựa trên lịch sử thuộc quyền truy cập của người dùng.<br>Điều kiện: Có lịch sử; không bắt buộc có gợi ý khi dữ liệu rỗng.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Lịch sử rỗng không sinh gợi ý giả; cách tính tần suất theo Q-11.<br>UC: UC-12<br>Nguồn Proposal: P56<br>Quân: FR-11b |
| FR-021 – Thống kê cá nhân | Cho xem tổng chi tiêu theo tháng và phân loại với nguồn dữ liệu rõ ràng.<br>Điều kiện: Có dữ liệu cá nhân hợp lệ; cơ sở tổng theo Q-06.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Tổng các phân loại đối chiếu được nguồn theo A-06 chưa chốt; phân biệt kỳ không có dữ liệu với kỳ có nguồn nhưng phần hưởng bằng 0. Đổi kỳ cập nhật đồng thời tổng và nguồn.<br>UC: UC-14<br>Nguồn Proposal: P56, bảng 73<br>Quân: FR-09a, FR-09b |

<a id="exma-nhm-v-th-hng"></a>

#### Nhóm và thụ hưởng

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-022 – Tạo nhóm | Cho người dùng đã đăng nhập tạo nhóm gắn với một bối cảnh sinh hoạt.<br>Điều kiện: Có phiên tài khoản và quyền tạo nhóm.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Nhóm mới hiển thị trong danh sách người tạo với tên/bối cảnh đã nhập.<br>UC: UC-15<br>Nguồn Proposal: P58, bảng 73<br>Quân: FR-02a |
| FR-023 – Thành viên nhóm | Cho quản lý danh sách thành viên và thêm người liên quan theo quyền được nhóm xác nhận.<br>Điều kiện: Có nhóm, đúng vai trò quản lý theo Q-07.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Thêm tài khoản hợp lệ một lần; tài khoản không có quyền không thay được thành viên.<br>UC: UC-16<br>Nguồn Proposal: P58, bảng 148 M3<br>Quân: FR-02a, FR-02b |
| FR-024 – Hóa đơn nhóm | Cho thành viên xem các hóa đơn được gửi/gắn vào nhóm họ tham gia.<br>Điều kiện: Người xem là thành viên được cấp quyền hiện hành.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Không hiển thị hóa đơn cá nhân chưa chia sẻ hoặc nhóm không tham gia.<br>UC: UC-17<br>Nguồn Proposal: P58, P134<br>Quân: không tương ứng trực tiếp |
| FR-025 – Gửi hóa đơn vào nhóm | Cho chủ hóa đơn gửi hóa đơn vào nhóm khi cần thành viên nhận phần của mình.<br>Điều kiện: Đúng chủ và là thành viên nhóm đích; thời điểm theo Q-05.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Hóa đơn xuất hiện ở nhóm được chọn; chủ vẫn giữ quyền duyệt.<br>UC: UC-18<br>Nguồn Proposal: P58, bảng 73<br>Quân: FR-04b |
| FR-026 – Đề nghị thụ hưởng | Cho thành viên chọn những dòng mình thụ hưởng và gửi cho chủ hóa đơn duyệt.<br>Điều kiện: Thành viên có quyền với hóa đơn đang nhận phần.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Yêu cầu ở trạng thái chờ duyệt; không tự trở thành phân bổ được chấp thuận.<br>UC: UC-19<br>Nguồn Proposal: P58, P79<br>Quân: FR-04b |
| FR-027 – Duyệt thụ hưởng | Cho chủ hóa đơn xem và chấp thuận hoặc từ chối đề nghị nhận phần của thành viên.<br>Điều kiện: Đúng chủ; đề nghị chờ và phiên bản được phép thay đổi.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Chỉ đề nghị được chủ duyệt mới được phản ánh vào căn cứ công nợ.<br>UC: UC-20<br>Nguồn Proposal: P79, bảng 73<br>Quân: FR-04b |

<a id="exma-cng-n-v-tt-ton"></a>

#### Công nợ và tất toán

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-028 – Tổng hợp nợ | Xác định khoản phải trả/phải nhận giữa người liên quan từ hóa đơn hợp lệ.<br>Điều kiện: Hóa đơn đã xác nhận, phần hưởng hợp lệ, quyền phù hợp.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Dòng chủ tự hưởng không tạo nợ; hóa đơn chưa xác nhận không vào tất toán.<br>UC: UC-21<br>Nguồn Proposal: P59, P77–80<br>Quân: FR-06a |
| FR-029 – Chọn phạm vi hóa đơn | Cho chọn một hoặc nhiều hóa đơn hợp lệ để lập kết quả tất toán.<br>Điều kiện: Có nguồn đủ điều kiện, không trùng phần đã ở phiếu hiệu lực.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Bản xem trước chỉ tính hóa đơn đã chọn và nêu rõ các hóa đơn không đủ điều kiện.<br>UC: UC-22<br>Nguồn Proposal: P59, bảng 73<br>Quân: FR-06a |
| FR-030 – Tất toán theo cặp | Cho tổng hợp/bù trừ khoản nợ giữa cặp người trong phạm vi đã chọn.<br>Điều kiện: Cặp liên quan trong tập đã chọn; điều kiện phát hành theo Q-02.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Khoản phải trả ròng đối chiếu được từng hóa đơn; điều kiện đồng ý theo Q-02.<br>UC: UC-22<br>Nguồn Proposal: Bảng 73, P91, P113<br>Quân: FR-06a |
| FR-031 – Tối ưu theo nhóm | Tính số dư ròng và đề xuất khoản chuyển trên toàn nhóm để giảm số lần chuyển tiền.<br>Điều kiện: Nhóm và tập nguồn hợp lệ; bảo toàn số dư; quyền/đồng ý theo Q-02.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Bảo toàn số dư của từng thành viên và tổng tiền; đối chiếu phương án trước tối ưu.<br>UC: UC-23<br>Nguồn Proposal: P59, bảng 148 M4<br>Quân: FR-06b |
| FR-032 – Thông báo tất toán | Thông báo người liên quan về khoản phải trả/phải nhận khi phiếu tất toán được ghi nhận hợp lệ.<br>Điều kiện: Phiếu có hiệu lực sau điều kiện được duyệt, người nhận đúng quyền.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Mỗi người chỉ nhận tham chiếu khoản thuộc phạm vi được xem.<br>UC: UC-22, UC-23, UC-28<br>Nguồn Proposal: P59, bảng 73<br>Quân: FR-06b |
| FR-033 – Chi tiết phiếu | Cho xem nguồn hóa đơn, các bên, số tiền và trạng thái từng khoản chuyển của phiếu tất toán.<br>Điều kiện: Phiếu/khoản thuộc quyền; mở theo phiên bản hiện hành.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Mở lại phiếu đã lập cho cùng kết quả và trạng thái hiện hành.<br>UC: UC-21, UC-22, UC-23<br>Nguồn Proposal: P93, bảng 148 M4<br>Quân: FR-06b |

<a id="exma-thng-tin-v-trng-thi-tr-tin"></a>

#### Thông tin và trạng thái trả tiền

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-034 – Thông tin nhận tiền | Cho người nhận lưu ngân hàng, số tài khoản và mã QR của mình.<br>Điều kiện: Chỉ chủ tài khoản sửa thông tin nhận tiền của mình.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Lưu rồi mở lại thông tin; người khác không sửa thay được.<br>UC: UC-24<br>Nguồn Proposal: P60, bảng 73<br>Quân: FR-01e |
| FR-035 – Xem và sao chép | Cho người phải trả xem/sao chép thông tin nhận tiền của bên nhận trong khoản liên quan.<br>Điều kiện: Người phải trả có khoản liên quan và quyền xem theo Q-12.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Sao chép đúng số tài khoản và số tiền hiển thị; quyền xem theo A-07.<br>UC: UC-25<br>Nguồn Proposal: P60<br>Quân: FR-07a |
| FR-036 – Mở ứng dụng ngân hàng | Cho điều hướng đến ứng dụng ngân hàng nếu thiết bị hỗ trợ, giữ giao dịch ở ngoài ExMa.<br>Điều kiện: Có app/đường dẫn được Android hỗ trợ; vẫn hỗ trợ sao chép nếu không có.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Không có ứng dụng xử lý thì vẫn xem/sao chép được; quay lại không tự đánh dấu đã trả.<br>UC: UC-25<br>Nguồn Proposal: P60, P81<br>Quân: FR-07a |
| FR-037 – Báo đã trả | Cho bên phải trả chủ động báo đã trả đối với khoản chuyển của mình.<br>Điều kiện: Đúng bên nợ, khoản hợp lệ chưa hoàn tất; lời báo sau chuyển bên ngoài.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Báo trả chuyển sang chờ người nhận xác nhận; không tự hoàn tất tất toán.<br>UC: UC-26<br>Nguồn Proposal: P65, P81<br>Quân: FR-07b |
| FR-038 – Xác nhận đã nhận | Cho đúng người nhận xác nhận đã nhận tiền của khoản liên quan.<br>Điều kiện: Đúng bên nhận, tự đối chiếu tiền ngoài ExMa; chính sách Q-10.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Khoản chỉ hoàn tất theo xác nhận người nhận; thao tác lặp không ghi nhận hai lần.<br>UC: UC-27<br>Nguồn Proposal: P65, P81<br>Quân: FR-07c, FR-07d |
| FR-039 – Theo dõi trạng thái | Hiển thị phân biệt chưa báo trả, đã báo trả và đã xác nhận nhận theo A-05.<br>Điều kiện: Khoản chuyển/phiếu hợp lệ; ba trạng thái theo A-05 đang chờ duyệt.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Cả hai bên xem cùng trạng thái hiện hành; ExMa không trình bày đó là xác thực giao dịch ngân hàng.<br>UC: UC-26, UC-27<br>Nguồn Proposal: Bảng 73, P81<br>Quân: FR-07b, FR-07c, FR-07d |

<a id="exma-thng-bo"></a>

#### Thông báo

| Mã / tên | Yêu cầu và điều kiện áp dụng | Kiểm chứng / truy vết |
|------------------|---------------------------------------------------|-------------------------------|
| FR-040 – Sự kiện nghiệp vụ | Tạo thông báo khi cần nhận phần thụ hưởng, hóa đơn được xác nhận/đề nghị được duyệt hoặc có khoản phải trả.<br>Điều kiện: Có sự kiện nghiệp vụ đã ghi thành công, người nhận đúng phạm vi.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Mỗi loại sự kiện mở được đúng đối tượng nếu người nhận còn quyền.<br>UC: UC-28<br>Nguồn Proposal: Bảng 73, P92, bảng 148 M3<br>Quân: FR-10b |
| FR-041 – Gửi qua FCM | Gửi thông báo đẩy đến thiết bị tài khoản qua Firebase Cloud Messaging.<br>Điều kiện: Tài khoản/token thiết bị và quyền Android phù hợp; lỗi push không đổi nghiệp vụ.<br>Trạng thái: Phạm vi từ Proposal; chi tiết có A-/Q- là đề xuất cần duyệt. | Thiết bị có quyền thông báo nhận sự kiện thử; lỗi FCM không đảo ngược hóa đơn/tất toán đã lưu.<br>UC: UC-28<br>Nguồn Proposal: P64, P92<br>Quân: FR-10b |
| FR-042 – Xem thông báo | Cho người nhận xem nội dung và truy cập đối tượng nghiệp vụ liên quan qua thông báo.<br>Điều kiện: Người nhận còn quyền hiện hành; hộp thông báo/trạng thái đọc là thiết kế đề xuất.<br>Trạng thái: Thông báo thuộc Proposal; hộp thông báo và thao tác đọc là UX đề xuất Q-19. | Người nhận mở thông báo được kiểm tra quyền lại; không lộ dữ liệu nhóm đã mất quyền.<br>UC: UC-28<br>Nguồn Proposal: P87, bảng 148 M3<br>Quân: FR-10a, FR-10b |

<a id="exma-3-2-2"></a>

#### 3.2.2. Đặc tả yêu cầu phi chức năng

NFR-001–NFR-016 được giữ, kể cả triển khai, sao lưu và quyền API không thể kiểm chứng bằng Figma. Chỉ tiêu p95/cỡ tập mẫu/RPO/RTO của V1 tiếp tục là đề xuất, chưa thành SLA hoặc kết quả đo. Kiểm tra UI thiết kế và kiểm thử ứng dụng thực là hai mức bằng chứng khác nhau.

<a id="exma-nfr-001--xc-thc-v-truyn-tin"></a>

#### NFR-001 – Xác thực và truyền tin

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức |
| Yêu cầu | REST API tài khoản sử dụng HTTPS và JWT; token không hợp lệ không được truy cập nghiệp vụ cần tài khoản. |
| Kiểm chứng | Gọi API bằng token thiếu/hết hạn và HTTPS hợp lệ, kiểm tra từ chối và không thay đổi dữ liệu. |
| Nguồn | P65 |

<a id="exma-nfr-002--phn-quyn-d-liu"></a>

#### NFR-002 – Phân quyền dữ liệu

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức |
| Yêu cầu | Chỉ người liên quan được xem dữ liệu cá nhân/nhóm; backend kiểm tra quyền kể cả gọi API trực tiếp. |
| Kiểm chứng | Dùng tài khoản khác gọi ID hóa đơn/nhóm/phiếu và truy vấn tìm kiếm; không trả dữ liệu ngoài quyền. Kiểm tra cùng đối tượng khi mở từ danh sách, tìm kiếm, thông báo và đường dẫn cũ; kết quả quyền phải giống nhau. |
| Nguồn | P134, bảng 73 |

<a id="exma-nfr-003--quyn-ring-t-ocr"></a>

#### NFR-003 – Quyền riêng tư OCR

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức |
| Yêu cầu | OCR và tách dòng chạy trên thiết bị, không gửi ảnh hóa đơn lên dịch vụ AI đám mây. |
| Kiểm chứng | Theo dõi lưu lượng mạng khi OCR và kiểm tra cấu hình SDK; quét được ngoại tuyến khi tài nguyên sẵn sàng. |
| Nguồn | P63, P82, P95–97 |

<a id="exma-nfr-004--d-liu-khch"></a>

#### NFR-004 – Dữ liệu khách

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức |
| Yêu cầu | Dữ liệu chế độ khách lưu cục bộ và các chức năng khách/OCR hỗ trợ hoạt động ngoại tuyến. |
| Kiểm chứng | Tạo/xem/tra cứu dữ liệu khách trong chế độ máy bay, đóng mở lại ứng dụng. |
| Nguồn | P57, P101 |

<a id="exma-nfr-005--tng-thch-android"></a>

#### NFR-005 – Tương thích Android

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức |
| Yêu cầu | Bản bàn giao Flutter được kiểm thử mục tiêu trên Android 8.0 trở lên. |
| Kiểm chứng | Cài APK và chạy các luồng chính trên thiết bị/emulator Android 8.0 và phiên bản nhóm chọn. |
| Nguồn | P62, P101 |

<a id="exma-nfr-006--tin-t-v-bo-ton-tng"></a>

#### NFR-006 – Tiền tệ và bảo toàn tổng

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức và dẫn xuất |
| Yêu cầu | Lưu tiền VND nguyên; thành tiền bằng đơn giá nhân số lượng; tổng phần hưởng phải bằng tổng dòng, không có tự nợ. |
| Kiểm chứng | Kiểm thử dòng nhiều người hưởng, tiền lẻ VND và đối chiếu tổng; cách chia theo A-01. |
| Nguồn | P65, P77–78 |

<a id="exma-nfr-007--nht-qun-trng-thi"></a>

#### NFR-007 – Nhất quán trạng thái

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Đề xuất cần xác nhận A-05 |
| Yêu cầu | Ghi hóa đơn, duyệt phân bổ và cập nhật trạng thái khoản chuyển là nguyên tử; yêu cầu gửi lặp không tạo bản ghi tài chính trùng. |
| Kiểm chứng | Gửi lặp/đồng thời và ngắt mạng tại thời điểm ghi; chỉ có một kết quả hợp lệ, không ghi dở dang. Khi mất phản hồi, tải lại trạng thái trước retry. Điều chỉnh/hoàn tiền chỉ kiểm thử nếu EX-05/EX-07 được duyệt. |
| Nguồn | Dẫn xuất từ P80–81, P93 |

<a id="exma-nfr-008--phn-hi-ocr"></a>

#### NFR-008 – Phản hồi OCR

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Định hướng chính thức; ngưỡng đề xuất |
| Yêu cầu | Proposal yêu cầu kết quả trong vài giây. Đề xuất p95 <= 5 giây/ảnh rõ trên Android RAM 3 GB sau khởi tạo; chưa phải SLA đã chốt. |
| Kiểm chứng | Nhóm chốt tập >=30 ảnh và thiết bị; ghi thời gian từ bắt đầu nhận dạng đến bảng kiểm tra, tách thời gian tải mô hình lần đầu. Ghi riêng thời gian chọn/đọc ảnh, nhận dạng và phân tích; Figma không đo được OCR thật. |
| Nguồn | Bảng 73, P101 |

<a id="exma-nfr-009--hiu-nng-tra-cu"></a>

#### NFR-009 – Hiệu năng tra cứu

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Đề xuất cần xác nhận |
| Yêu cầu | Đề xuất p95 <= 2 giây với 10.000 dòng hàng thuộc quyền, đo riêng truy vấn cục bộ và API theo mạng thử nghiệm công bố. |
| Kiểm chứng | Chạy bộ truy vấn tên có/không dấu, gần đúng và bộ lọc; báo cấu hình, số liệu, tỷ lệ lỗi và thời gian. |
| Nguồn | P56, P98, P131–133 |

<a id="exma-nfr-010--cht-lng-nhn-dng"></a>

#### NFR-010 – Chất lượng nhận dạng

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức và tiêu chí đề xuất |
| Yêu cầu | OCR phải cho xem/sửa mọi trường trước xác nhận. Độ chính xác được đo trên bộ ảnh mẫu; Proposal chưa chốt tỷ lệ đạt tối thiểu. |
| Kiểm chứng | So sánh tên/giá/số lượng với dữ liệu chuẩn; báo tỷ lệ từng trường và lỗi, không tự động khẳng định kết quả đúng. Đối chiếu cảnh báo lệch tổng và khả năng sửa; không coi ảnh màn kết quả là minh chứng độ chính xác ML Kit. |
| Nguồn | P96, P133 |

<a id="exma-nfr-011--kh-nng-s-dng"></a>

#### NFR-011 – Khả năng sử dụng

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Dẫn xuất cần nhóm xác nhận |
| Yêu cầu | Luồng nhập/quét, nhận phần, báo trả phải có nhãn rõ, tổng tiền và trạng thái dễ phân biệt; lỗi chỉ rõ trường và cách sửa. |
| Kiểm chứng | Dùng kịch bản tác vụ trên Android, ghi nhận người thử hoàn thành và các điểm nhầm; nhóm chốt mức đạt, không đặt số lần chạm cứng. Đề xuất rà thêm nhãn trợ năng, vùng chạm, tab đang chọn và số tiền dài ở viewport 320 px; chỉ là kiểm tra thiết kế, cần thử Android thật. |
| Nguồn | P120, P133 |

<a id="exma-nfr-012--ti-u-tt-ton"></a>

#### NFR-012 – Tối ưu tất toán

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức và kiểm chứng dẫn xuất |
| Yêu cầu | Phương án nhóm bảo toàn số dư ròng từng người, không có số tiền âm/tự chuyển và hướng đến giảm số lần chuyển; không khẳng định tối thiểu toàn cục khi chưa chốt thuật toán. |
| Kiểm chứng | Kiểm thử nợ chéo, số dư 0, dòng nhiều người; so sánh số lần chuyển trước/sau và chứng minh bảo toàn tổng. |
| Nguồn | P59, P119, P131 |

<a id="exma-nfr-013--trin-khai-v-vn-hnh"></a>

#### NFR-013 – Triển khai và vận hành

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức |
| Yêu cầu | Backend FastAPI/PostgreSQL đóng gói Docker trên Linux; có kiểm tra health/log cơ bản và APK Android thử nghiệm. |
| Kiểm chứng | Khởi động môi trường sạch, gọi health/API chính, xem log lỗi không cần đọc nội dung hóa đơn đầy đủ. |
| Nguồn | P64, P138–139, bảng 148 M5 |

<a id="exma-nfr-014--sao-lu-v-khi-phc"></a>

#### NFR-014 – Sao lưu và khôi phục

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Nguồn chính thức; lịch chi tiết cần chốt |
| Yêu cầu | Có sao lưu PostgreSQL và thử khôi phục. Dự toán vận hành nêu sao lưu hằng ngày/ngoài máy chủ; thời gian lưu và RPO/RTO chưa chốt. |
| Kiểm chứng | Khôi phục bản sao vào môi trường riêng, đối chiếu số lượng bản ghi và liên kết hóa đơn/phiếu; ghi thời gian thực tế. |
| Nguồn | P138, bảng 148 M5, bảng 152 |

<a id="exma-nfr-015--thng-bo-tin-cy"></a>

#### NFR-015 – Thông báo tin cậy

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Đề xuất cần xác nhận |
| Yêu cầu | Lỗi/mất quyền FCM không làm mất dữ liệu nghiệp vụ; khi mở đối tượng phải lấy trạng thái hiện hành và kiểm tra quyền lại. |
| Kiểm chứng | Tắt quyền thông báo/ngắt mạng, hoàn thành nghiệp vụ rồi mở lại; dữ liệu đúng, không tạo phiếu trùng. Trạng thái đã đọc của thông báo phải độc lập với trạng thái duyệt phần hưởng hoặc nhận tiền. |
| Nguồn | P92, bảng 148 M3 |

<a id="exma-nfr-016--bo-v-thng-tin-xc-thc"></a>

#### NFR-016 – Bảo vệ thông tin xác thực

| Thuộc tính | Nội dung |
|-------------------|----------------------------------------------------------------------------------|
| Trạng thái | Đề xuất cần xác nhận |
| Yêu cầu | Không lưu mật khẩu dạng rõ, không ghi JWT/mật khẩu/thông tin tài khoản đầy đủ vào log; lưu token bằng cơ chế an toàn phù hợp Android. |
| Kiểm chứng | Rà soát lưu trữ, log và phản hồi lỗi; tài khoản khác trên thiết bị không thấy dữ liệu phiên trước. |
| Nguồn | Dẫn xuất từ P65 và yêu cầu bảo mật |

<a id="exma-3-2-3"></a>

#### 3.2.3. Quy tắc và các quyết định cần xác nhận

| Mã | Quy tắc nghiệp vụ | Căn cứ |
|----------|-----------------------------------------------------------------------|--------------------|
| BR-01 | Một hóa đơn có nhiều dòng; mỗi dòng có tên, đơn giá, số lượng; người trả mặc định là người nhập/quét (chủ hóa đơn). | P55, P76 |
| BR-02 | Một dòng có một hoặc nhiều người hưởng; thành tiền = đơn giá × số lượng, tổng phần hưởng phải bằng thành tiền. | P55, P77; bảo toàn tổng là dẫn xuất kiểm chứng |
| BR-03 | Phần mà người trả tự hưởng không sinh khoản nợ với chính mình. | P78 |
| BR-04 | Hóa đơn chỉ trở thành chính thức sau khi chủ xác nhận; OCR, phân loại và gợi ý không tự xác nhận. | P55, P96–97 |
| BR-05 | Hóa đơn có thể tạo cá nhân; khi cần nhận phần qua nhóm mới gửi nhóm. Thành viên đề nghị phần của mình phải được chủ duyệt. | P58, P79 |
| BR-06 | Chỉ hóa đơn đã xác nhận được đưa vào tất toán; đề nghị thụ hưởng chưa duyệt không là căn cứ đã được chấp thuận. | P79–80 |
| BR-07 | Tất toán nhóm tính trên toàn nhóm nhằm giảm số lần chuyển; bảo toàn khoản phải trả/nhận của người liên quan. | P59, bảng 148 M4 |
| BR-08 | ExMa không giữ tiền hoặc thực hiện giao dịch. Báo đã trả và xác nhận đã nhận là hai thao tác do các bên thực hiện. | P60, P65, P81 |
| BR-09 | Khách dùng dữ liệu cục bộ; chức năng nhóm và đồng bộ yêu cầu tài khoản. | P57, P88, P101 |
| BR-10 | MVP dùng VND nguyên; OCR ML Kit và phân tích/gợi ý chạy tại thiết bị, không dùng AI đám mây. | P63–65, P82, P94–98 |

Không có thay đổi PENDING nào được coi đã duyệt chỉ vì có ảnh. Giữ Q-01–Q-16, bổ sung Q-17–Q-19 để giải quyết những thiết kế mới chưa được Proposal xác định. Các phương án A- là cơ sở viết/kiểm thử dự kiến, không phải sự chấp thuận của nhóm.

<a id="exma-q-01--a-01--chia-tin-tng-dng-theo-chia-u-t-l-hay-s-lng-"></a>

#### Q-01 / A-01 – Chia tiền từng dòng theo chia đều, tỷ lệ hay số lượng? Xử lý dư VND thế nào?

PENDING. Đề xuất cho bản đặc tả: chia đều giữa người hưởng; chia nguyên VND và phân dư 1 VND theo thứ tự định danh ổn định. Chỉ là giả định kiểm chứng, chưa là quy tắc được duyệt.

Đối chiếu Quân: Quân BR-01/S12 mô tả chia đều; cả hai nguồn còn thiếu quy tắc dư/giảm giá chung. Thêm trường hợp 120.000 + 80.000 giảm chung 10.000; chưa chốt cách phân bổ 190.000 vào dòng.

Ảnh hưởng: FR-012; UC-08/10/21/22/23; tổng phân bổ phải bằng tổng dòng trong mọi phương án.

<a id="exma-q-02--a-03--tt-ton-theo-cp-c-cn-c-hai-ng--trc-khi-lp-ph"></a>

#### Q-02 / A-03 – Tất toán theo cặp có cần cả hai đồng ý trước khi lập phiếu?

PENDING. Luồng chính mô tả người lập xem và xác nhận đề xuất; bước phát hành chỉ thực hiện sau khi điều kiện đồng ý được nhóm chốt. Nếu cần hai bên, giữ ở chờ đồng ý trước khi có khoản chuyển hiệu lực.

Đối chiếu Quân: Quân U008 phát hành sau người lập xác nhận, chưa có bằng chứng chốt sự đồng ý các bên. Giữ điều kiện phát hành mở; nút Tạo đợt trên S21 không thay quyết định.

Ảnh hưởng: UC-22/23; không coi xác nhận một phía là chính sách cuối.

<a id="exma-q-03--a-04--saxa-ha-n-sau-xc-nhn-v-phn-b--c-phiu-tt-ton"></a>

#### Q-03 / A-04 – Sửa/xóa hóa đơn sau xác nhận và phân bổ đã có phiếu tất toán thế nào?

PENDING. Không đặc tả chức năng sửa/xóa chính thức. Đề xuất giữ snapshot của phiếu; thay đổi đang chờ duyệt không được tính vào phiếu. Nếu nguồn thay đổi khi lập phiếu, yêu cầu tải/tính lại.

Đối chiếu Quân: Quân U010/U017 và hai ảnh hoàn tiền đưa phương án giữ gốc + khoản chênh riêng (EX-05/EX-07). Có giá trị phân tích nhưng P113 vẫn là quyết định mở.

Ảnh hưởng: UC-10/18/20/22/23; cần quyết định version/khóa/hủy phiếu trước triển khai.

<a id="exma-q-04--c-cho-i-ngi-tr-mc-nh-ngi-hng-ngoi-nhmcha-c-ti-kho"></a>

#### Q-04 – Có cho đổi người trả mặc định? Người hưởng ngoài nhóm/chưa có tài khoản được định danh thế nào?

PENDING. Bản thảo giữ chủ là người trả; cho mô tả người liên quan bằng nhãn cục bộ trong khách (A-08). Chưa tự động liên kết nhãn với tài khoản và chưa mở rộng thành danh bạ/kết bạn.

Đối chiếu Quân: Quân U001/S07 cho đổi người ứng. Chỉ giữ mặc định chủ theo Proposal, phân tích đổi người ứng ở EX-04; nhãn khách cục bộ A-08 vẫn cần duyệt.

Ảnh hưởng: UC-01/05/08; gán trực tiếp không cần nhóm, quyền cộng tác chỉ áp dụng danh tính tài khoản.

<a id="exma-q-05--a-09--gi-ha-n-vo-nhm-trc-hay-sau-khi-xc-nhn-khi-n"></a>

#### Q-05 / A-09 – Gửi hóa đơn vào nhóm trước hay sau khi xác nhận? Khi nào coi phân bổ đầy đủ?

PENDING. Đề xuất gửi bản đang rà soát vào nhóm để thu thập đề nghị; chỉ cho tính nợ khi chủ xác nhận và các phần hưởng dùng trong phép tính đã duyệt. Hóa đơn đã xác nhận có thay đổi thì chờ chính sách Q-03.

Đối chiếu Quân: Quân U005 đặt thu thập trước chốt, cho phản hồi không dùng món (0) và gửi bản mới. Bổ sung phân biệt chưa phản hồi/chờ duyệt; quy tắc phản hồi 0 và cửa sổ cập nhật vẫn cần nhóm duyệt.

Ảnh hưởng: UC-18/19/20/21; trạng thái tài liệu và trạng thái phân bổ là hai khía cạnh riêng.

<a id="exma-q-06--a-06--thng-k-chi-tiu-tnh-theo-ngi-thanh-ton-hay-n"></a>

#### Q-06 / A-06 – Thống kê chi tiêu tính theo người thanh toán hay người thụ hưởng?

PENDING. Đề xuất mặc định tổng phần thụ hưởng đã xác nhận của chính người dùng theo ngày mua; hiển thị riêng tổng ứng trả khi cần đối chiếu. Không cộng cả hai vào một tổng.

Đối chiếu Quân: Quân U011/S28 dùng phần hưởng và tách ứng hộ, phù hợp phương án A-06 nhưng chưa phải bằng chứng phê duyệt. EX-07 thêm câu hỏi kỳ thống kê của khoản hoàn tháng sau.

Ảnh hưởng: UC-14; bộ tiêu chí thống kê cần nhóm phê duyệt.

<a id="exma-q-07--a-10--ai-c-thmxa-thnh-vin-ri-nhm-xem-d-liu-c"></a>

#### Q-07 / A-10 – Ai được thêm/xóa thành viên, rời nhóm, xem dữ liệu cũ?

PENDING. Đề xuất người tạo nhóm thêm tài khoản hiện hữu; bản thảo đặc tả xem/thêm thành viên. Xóa/rời nhóm, lời mời/chấp nhận và quyền xem lịch sử sau khi rời chưa chốt, không tự tạo tính năng.

Đối chiếu Quân: Quân U006 đề xuất lời mời, bàn giao, rời, archive/reopen; đưa toàn bộ chính sách vòng đời vào EX-03, không tự áp dụng điều kiện rời theo nợ.

Ảnh hưởng: UC-15/16/17/18; kiểm tra quyền lại ở máy chủ.

<a id="exma-q-08--a-11--khch-chuyn-d-liu-sang-ti-khon-v-gii-quyt-ng"></a>

#### Q-08 / A-11 – Khách chuyển dữ liệu sang tài khoản và giải quyết đồng bộ xung đột thế nào?

PENDING. Bản thảo đồng bộ dữ liệu đã thuộc tài khoản; không tự nhập dữ liệu khách. Đề xuất từ chối ghi phiên bản cũ và cho tải lại; ngoại tuyến tài khoản chỉ đọc dữ liệu có sẵn, chưa hứa hàng đợi ghi.

Đối chiếu Quân: Quân U003 đề xuất hỏi trước nhập nháp khách; giữ EX-09. Không nhập tự động hoặc hứa tự merge xung đột.

Ảnh hưởng: UC-03/04; dữ liệu khách vẫn cục bộ đến khi chốt migration.

<a id="exma-q-09--a-02--nh-danh-ng-kng-nhp-yu-cu-mt-khu-v-vng-i-jwt"></a>

#### Q-09 / A-02 – Định danh đăng ký/đăng nhập, yêu cầu mật khẩu và vòng đời JWT?

PENDING. Đề xuất email + mật khẩu và tên hiển thị để viết luồng; chính sách mật khẩu, xác minh email/khôi phục không được coi là MVP đã chốt. Kết thúc phiên xóa token cục bộ; cơ chế thu hồi cần thiết kế.

Đối chiếu Quân: Quân U015 và 4 ảnh khôi phục minh họa email/mã 6 số, chưa chốt backend, TTL, giới hạn thử/gửi hoặc SSO. EX-01/EX-09 là đề xuất. Dự toán email Proposal không đủ để duyệt quy trình.

Ảnh hưởng: UC-02/03; không thêm SSO hoặc khôi phục mật khẩu thành UC chính thức.

<a id="exma-q-10--a-05--cho-php-tr-mt-phn-bo-nhm-t-chi--nhn-hoc-xc-"></a>

#### Q-10 / A-05 – Cho phép trả một phần, báo nhầm, từ chối đã nhận hoặc xác nhận nhận trước báo trả?

PENDING. Đề xuất mỗi khoản chuyển nguyên số tiền, luồng chưa báo trả → chờ xác nhận nhận → đã xác nhận nhận; người nhận có thể chưa xác nhận nếu chưa nhận. Không tự thêm chuyển một phần hay đảo trạng thái.

Đối chiếu Quân: Quân U002/U009 và 3 ảnh nhận 100.000/180.000 đề xuất nhận một phần/rút báo. Giữ EX-06; luồng cốt lõi không tự trừ nợ từ lời báo trả.

Ảnh hưởng: UC-26/27; cần chốt xử lý tranh chấp, sai số tiền và hủy.

<a id="exma-q-11--ngng-khp-tn-im-ha-cch-nhm-mt-hng-v-tn-sut-gi-"></a>

#### Q-11 – Ngưỡng khớp tên, điểm hòa, cách nhóm mặt hàng và tần suất gợi ý?

PENDING. Chỉ chốt phương pháp chuẩn hóa/khớp gần/xếp hạng; các tham số và bộ dữ liệu nghiệm thu cần nhóm chọn. Lịch sử giá luôn giữ đơn vị và tên gốc để người dùng tự đối chiếu.

Đối chiếu Quân: Quân S24/S25 bổ sung đơn vị và cùng ngày khác nơi mua; giữ xếp hạng/khớp gần V1. Ngưỡng và cách ghép sản phẩm vẫn mở.

Ảnh hưởng: UC-09/12/13, NFR-009/010.

<a id="exma-q-12--a-07--ai-c-xem-ton-b-ha-n-nhm-v-thng-tin-ngn-hng"></a>

#### Q-12 / A-07 – Ai được xem toàn bộ hóa đơn nhóm và thông tin ngân hàng?

PENDING. Đề xuất nhóm đang tham gia xem hóa đơn đã chia sẻ; thông tin nhận tiền chỉ cho bên trong khoản chuyển liên quan. Không công khai dữ liệu cá nhân chưa chia sẻ.

Đối chiếu Quân: Quân có quyền sau rời nhóm và link thu hồi. Kiểm tra quyền hiện tại được giữ; chính sách nguồn cấp link và quyền lịch sử cần Q-07/Q-18.

Ảnh hưởng: UC-11/17/25; cần chốt mức quyền theo dòng khi có thông tin nhạy cảm.

<a id="exma-q-13--a-tin-t-c-trong-bn-hin-ti"></a>

#### Q-13 – Đa tiền tệ có trong bản hiện tại?

PENDING. Proposal chốt VND nguyên; bản thảo chỉ VND. Câu hỏi đa tiền tệ ở P113 là vấn đề cần xác nhận phạm vi, không tự thêm quy đổi.

Đối chiếu Quân: Không có bằng chứng mới duyệt đa tiền tệ. VND nguyên tiếp tục là ràng buộc MVP.

Ảnh hưởng: Toàn bộ phép tính và giao diện tiền.

<a id="exma-q-14--nh-ha-n-c-sao-lu-my-ch-khng-gi-bao-lu-v-ai-c-xem"></a>

#### Q-14 – Ảnh hóa đơn có sao lưu máy chủ không, giữ bao lâu và ai được xem?

PENDING. Bản thảo OCR không tải ảnh lên AI; ảnh lưu cục bộ. Dự toán có dung lượng lưu ảnh nhưng chưa đủ chính sách upload/lưu trữ máy chủ. Đồng bộ trong bản thảo bảo đảm dữ liệu có cấu trúc, không hứa đồng bộ ảnh.

Đối chiếu Quân: Quân nói xem ảnh gốc; không có bằng chứng quyết định upload/retention. Không suy Figma là đồng bộ ảnh máy chủ.

Ảnh hưởng: UC-04/06/11; NFR-003/014; cần chốt retention và quyền ảnh.

<a id="exma-q-15--ch-tiu-hiu-nng-chnh-xc-rporto-v-lch-lu-backup"></a>

#### Q-15 – Chỉ tiêu hiệu năng/độ chính xác, RPO/RTO và lịch lưu backup?

PENDING. Các số p95 và cỡ tập mẫu trong NFR chỉ là đề xuất; đo thử và thống nhất trước nghiệm thu. Không tuyên bố SLA đã chốt.

Đối chiếu Quân: Quân NFR giữ vài giây và chưa chốt thiết bị/tập ảnh; các ngưỡng p95 V1 tiếp tục chỉ là đề xuất, chưa đo.

Ảnh hưởng: NFR-008/009/010/014.

<a id="exma-q-16--thut-ton-nhm-c-phi-tm-s-ln-chuyn-nh-nht-ton-cc"></a>

#### Q-16 – Thuật toán nhóm có phải tìm số lần chuyển nhỏ nhất toàn cục?

PENDING. Đề xuất thuật toán ghép người có số dư âm/dương để giảm lần chuyển và bảo toàn số dư; chưa cam kết nghiệm tối ưu toàn cục. Nhóm chốt tiêu chí so sánh và độ phức tạp.

Đối chiếu Quân: Quân S21 minh họa giảm lần chuyển, không chứng minh cực tiểu toàn cục. Giữ tiêu chí bảo toàn và so sánh số lần.

Ảnh hưởng: UC-23, NFR-012.

<a id="exma-q-17--c-lu-nhp-bn-vng-thng-rc-khi-phc-v-xa-vnh-vin-khng"></a>

#### Q-17 – Có lưu nháp bền vững, Thùng rác, khôi phục và xóa vĩnh viễn không?

PENDING. Chưa đưa vào MVP chính thức. EX-02 giữ phương án thiết kế; cần chốt lưu cục bộ/máy chủ, retention, quyền, đồng bộ và xóa.

Đối chiếu Quân: U013; 7 trạng thái ảnh từ Kho/Thùng rác/khôi phục.

Ảnh hưởng: UC-05/06/11; các ảnh nháp không chứng minh đã triển khai.

<a id="exma-q-18--c-link-cp-quyn-chia-s-c-lp-v-quy-trnh-thu-hi-khng"></a>

#### Q-18 – Có link cấp quyền chia sẻ độc lập và quy trình thu hồi không?

PENDING. Gửi hóa đơn vào nhóm là chức năng đã có; link/token công khai hoặc cấp quyền độc lập là EX-08 chưa chốt.

Đối chiếu Quân: U014/FR-05d; chưa có PNG riêng.

Ảnh hưởng: UC-11/18, NFR-002; cần chốt nguồn cấp quyền và cache.

<a id="exma-q-19--phm-vi-h-s-tm-ton-appngi-quen-v-c-thng-bo-n-u"></a>

#### Q-19 – Phạm vi hồ sơ, tìm toàn app/người quen và đọc thông báo đến đâu?

PENDING. Giữ thiết kế EX-10 và nguyên tắc không đổi trạng thái nghiệp vụ khi chỉ đọc. Không thêm danh bạ/SSO/tìm mọi loại vào FR chính thức.

Đối chiếu Quân: U007/U012/U016, các nút và tab Figma.

Ảnh hưởng: UC-03/11/12/24/28; UI Trang chủ/Cài đặt/Thông báo.

<a id="exma-3-2-4"></a>

#### 3.2.4. Trạng thái và ma trận quyền theo ngữ cảnh

| Đối tượng | Luồng cốt lõi / điều kiện | Phần chưa chốt |
|----------------|--------------------------------------------|-----------------------------------------|
| Hóa đơn | Đang rà soát → chủ xác nhận → hóa đơn chính thức; chưa xác nhận không vào tất toán. | Gửi nhóm ở thời điểm nào và đóng phần hưởng: Q-05. Sửa/hủy sau chốt: Q-03. Lưu nháp/Thùng rác: EX-02. |
| Đề nghị thụ hưởng | Chờ chủ duyệt → chấp thuận hoặc từ chối; không tự biến đề nghị thành nợ. | Phản hồi “không dùng món” và gửi lại phiên bản: Q-05. |
| Khoản chuyển | Theo A-05 đề xuất: chưa báo trả → đã báo/chờ nhận → người nhận xác nhận nhận; không do app ngân hàng tự đổi. | Nhận một phần, rút báo, nhận trước báo trả và tranh chấp: EX-06/Q-10. |
| Phiếu tất toán | Đề xuất được kiểm tra nguồn; phát hành chỉ sau điều kiện quyền/đồng ý được nhóm chốt. | Q-02, Q-03; không coi người lập bấm Tạo đợt là chính sách đủ đồng ý. |
| Thông báo | Mở thông báo kiểm tra quyền và lấy trạng thái hiện hành của đối tượng. | Trạng thái đọc/tác vụ độc lập là UX đề xuất; đánh dấu đọc hết thuộc Q-19. |
| Nhóm/lời mời | Nhóm và thành viên theo quyền; chỉ hóa đơn đã chia sẻ được xem. | Mời/thu hồi/rời/bàn giao/lưu trữ/mở lại và quyền lịch sử: EX-03. |

| Tác vụ | Vai trò được kiểm tra | Giới hạn |
|------------------------|------------------------------------|-----------------------------------------|
| Lập và xác nhận hóa đơn | Khách/tài khoản tạo; đúng chủ xác nhận. | Không bắt buộc nhóm; đổi người ứng còn Q-04. |
| Đề nghị phần hưởng | Thành viên nhóm hợp lệ, cho phần mình sử dụng. | Không duyệt thay chủ hoặc sửa phần người khác. |
| Duyệt phần hưởng | Đúng chủ hóa đơn, đúng phiên bản. | Không dùng quyền thành viên để duyệt; sau chốt theo Q-03. |
| Lập tất toán | Người liên quan có quyền nguồn và đáp ứng điều kiện phát hành. | Không tính nháp/chờ duyệt; không dùng trùng nguồn trong phiếu hiệu lực. |
| Báo trả / xác nhận nhận | Bên phải trả báo; đúng bên nhận xác nhận. | Lời báo không xác thực ngân hàng; không tự xác nhận thay bên nhận. |
| Mở dữ liệu từ mọi lối | Kiểm tra quyền hiện tại ở tài nguyên đích. | Liên kết cũ/push/tìm kiếm không cấp thêm quyền. EX-08 cần mô hình link được duyệt. |

<a id="exma-3-2-5"></a>

#### 3.2.5. Danh mục thiết kế mở rộng chưa được duyệt

Các mục EX sau là phân tích thiết kế, không phải Use Case hoặc Functional Requirement MVP mới. Chúng giữ giá trị công việc của Quân để nhóm có thể quyết định sau, đồng thời tránh hợp thức hóa nghiệp vụ chỉ từ prototype.

<a id="ex-01"></a>

#### EX-01 – Đặt lại mật khẩu bằng email và mã

PENDING – Chưa là MVP được duyệt; Proposal có dự toán email nhưng chưa chốt quy trình khôi phục.

Nguồn Quân: U015, FR-01d. Cần chốt: Q-09. Liên quan: UC-02, UC-03.

Đề xuất: nhập email → phản hồi chung → nhập mã còn hiệu lực → đặt và xác nhận mật khẩu mới → trở về đăng nhập. Email sai cho sửa; mã sai/hết hạn cho thử/gửi lại; mật khẩu cũ chỉ bị thay sau lưu thành công.

Tiêu chí nếu được duyệt: Nếu nhóm duyệt: thử email có/không có tài khoản cùng phản hồi, mã sai/hết hạn/dùng lại, giới hạn gửi/thử và lưu lỗi. Mã sáu số trong ảnh chỉ là dữ liệu mẫu; thời hạn và chính sách còn cần chốt.

<a id="ex-02"></a>

#### EX-02 – Lưu bền vững bản nháp và Thùng rác

PENDING – Chưa chốt vòng đời/lưu giữ bản nháp; dữ liệu đang rà trong luồng hiện tại khác với khả năng mở lại sau đóng app.

Nguồn Quân: U013, FR-03b. Cần chốt: Q-17, Q-08. Liên quan: UC-05, UC-06, UC-11.

Đề xuất: lưu nháp → mở lại/tiếp tục → xác nhận bỏ → Thùng rác → xác nhận khôi phục → trở lại kho. Chỉ chủ được xử lý; bỏ/khôi phục không phát sinh hoặc xóa công nợ chính thức.

Tiêu chí nếu được duyệt: Nếu nhóm duyệt: đóng app sau lưu; kiểm tra đúng dòng/phần gán; bỏ/khôi phục lặp; xung đột nhiều thiết bị; thời hạn giữ/xóa vĩnh viễn. Bản đã xác nhận không được xử lý bằng thao tác bỏ nháp.

<a id="ex-03"></a>

#### EX-03 – Mời, rời, bàn giao và lưu trữ nhóm

PENDING – Proposal chốt tạo/quản lý nhóm và thành viên, chưa chốt lời mời, bàn giao, rời hoặc archive.

Nguồn Quân: U006, FR-02a–FR-02c. Cần chốt: Q-07, Q-12. Liên quan: UC-15, UC-16, UC-17.

Đề xuất: người có quyền gửi/thu hồi lời mời; người nhận chấp nhận khi còn hiệu lực; đối chiếu khoản mở trước rời; bàn giao chủ nếu cần; lưu trữ ngăn hoạt động mới, giữ nguồn lịch sử theo quyền; mở lại bằng chính sách được duyệt.

Tiêu chí nếu được duyệt: Chốt ai quản lý, điều kiện chặn rời, quyền dữ liệu cũ, hiệu lực lời mời khi archive và cách mở lại. Không xem nút/thông báo Figma là quyền backend đã triển khai.

<a id="ex-04"></a>

#### EX-04 – Đổi người ứng tiền

PENDING – Mặc định chủ là người trả là chính thức; quyền đổi, danh tính được chọn và thời điểm cho đổi chưa chốt.

Nguồn Quân: U001, FR-03a. Cần chốt: Q-04, Q-03. Liên quan: UC-05, UC-08, UC-10.

Đề xuất: chủ chọn người ứng hợp lệ → hệ thống cho xem thay đổi phần tự dùng/ứng hộ → chủ kiểm tra lại phân bổ → xác nhận. Sau chốt phải theo Q-03, không sửa người trả trực tiếp làm đổi nợ cũ.

Tiêu chí nếu được duyệt: Chốt quyền của người được chỉ định, đồng ý cần thiết, người ngoài nhóm/khách và kiểm thử không sinh tự nợ. Figma có mục người ứng chưa chứng minh chính sách này được phê duyệt.

<a id="ex-05"></a>

#### EX-05 – Sửa hoặc hủy hóa đơn đã xác nhận

PENDING – Proposal P113 nêu rõ sửa sau xác nhận là câu hỏi mở; bản này không cấp thêm quyền sửa/hủy chính thức.

Nguồn Quân: U010, U017, FR-05b, FR-05c. Cần chốt: Q-03, Q-02, Q-10. Liên quan: UC-10, UC-20, UC-21, UC-22, UC-23.

Đề xuất: mở bản gốc → chọn điều chỉnh/hủy → nhập lý do → xem trước phần cũ/mới và các bên bị ảnh hưởng → đối chiếu phiếu/khoản chờ → xác nhận theo phiên bản → giữ bản gốc và lịch sử. Có tiền đã nhận thì tham chiếu EX-07.

Tiêu chí nếu được duyệt: Chốt cơ chế khóa/version/đồng ý, điều kiện hủy, ảnh hưởng phiếu đang báo trả và rollback khi lỗi; kiểm thử không xóa lịch sử nhận tiền hay tự tăng/giảm nợ đã hoàn tất.

<a id="ex-06"></a>

#### EX-06 – Nhận một phần, rút báo và xử lý báo nhầm

PENDING – Proposal chỉ chốt báo đã trả/xác nhận đã nhận. Nhận một phần và đảo/rút báo chưa được phê duyệt.

Nguồn Quân: U002, U009, FR-07b, FR-07c. Cần chốt: Q-10. Liên quan: UC-26, UC-27.

Đề xuất: bên nhận nhập số thực nhận → xem lại số sẽ ghi và số dư → kiểm tra phiên bản/lần ghi nhận → lưu một lần; nhận 100.000 trên 180.000 để lại 80.000. Rút báo chỉ khi trạng thái cho phép và có dấu vết theo chính sách nhóm chốt.

Tiêu chí nếu được duyệt: Chốt giới hạn số nhận, nhận dư, nhiều lần nhận, mã/giờ phân biệt giao dịch, vai trò, tranh chấp và điều kiện rút báo. Không dùng báo chuyển hoặc callback app ngân hàng làm bằng chứng tiền thực vào.

<a id="ex-07"></a>

#### EX-07 – Khoản điều chỉnh hoặc hoàn sau tất toán

PENDING – Giữ phân tích Figma để nhóm cân nhắc, chưa thêm cơ chế hoàn tiền vào MVP chính thức.

Nguồn Quân: U010, U017, BR-05. Cần chốt: Q-03, Q-06, Q-10. Liên quan: UC-14, UC-21, UC-22, UC-27.

Đề xuất: giữ hóa đơn/phiếu/lần nhận gốc → xác nhận lý do và số hoàn/chênh → đối chiếu phân bổ cũ/mới → lập nghĩa vụ trả thêm/hoàn riêng → các bên tự chuyển tiền ngoài ExMa và báo/nhận theo chính sách được duyệt.

Tiêu chí nếu được duyệt: Chốt kỳ thống kê, quan hệ với phiếu cũ, ai được đồng ý và trường hợp cửa hàng hoàn khác người nhận. Ví dụ hoàn 60.000 và An cần hoàn Chi 30.000 chỉ là dữ liệu thiết kế, không là quy tắc tổng quát.

<a id="ex-08"></a>

#### EX-08 – Liên kết chia sẻ và thu hồi

PENDING – Proposal có chia sẻ/gửi nhóm nhưng không định nghĩa link cấp quyền độc lập, thời hạn hoặc token.

Nguồn Quân: U014, FR-05d. Cần chốt: Q-18, Q-12. Liên quan: UC-11, UC-18.

Đề xuất nếu chấp thuận mô hình link: chủ xem phạm vi cấp quyền → chọn thu hồi → xác nhận → link ngừng cấp quyền. Người chỉ có link bị từ chối; người có quyền độc lập vẫn truy cập theo quyền đó.

Tiêu chí nếu được duyệt: Chốt tạo link, quyền tối thiểu, đăng nhập, hết hạn, thu hồi cache và lịch sử; không vẽ link chia sẻ như chức năng đã tồn tại vì chỉ có U014 mô tả.

<a id="ex-09"></a>

#### EX-09 – Google, xác minh email và nhập dữ liệu khách

PENDING – Đăng ký/đăng nhập và kho khách tách biệt là cốt lõi; SSO, xác minh email và migration chưa có quyết định đủ chi tiết.

Nguồn Quân: U003, FR-01b, FR-01c. Cần chốt: Q-09, Q-08. Liên quan: UC-02, UC-03, UC-04.

Figma có nút Google và đề xuất hỏi trước khi nhập nháp khách. Nếu được duyệt cần xác thực thực, xác định chủ dữ liệu, hỏi lựa chọn, xem trước dữ liệu và xử lý trùng/xung đột trước khi đồng bộ.

Tiêu chí nếu được duyệt: Kiểm tra danh tính thật, token/thu hồi, tài khoản trùng và hủy nhập dữ liệu; không suy từ nút mô phỏng sang tích hợp Google hoặc đồng bộ đã hoàn tất.

<a id="ex-10"></a>

#### EX-10 – Hồ sơ, người quen, tìm toàn app và đọc thông báo

PENDING – Giữ UI như thiết kế đề xuất. Proposal chốt tra cứu hàng hóa, thông tin nhận tiền và thông báo; chưa chốt danh bạ/kết bạn/tìm mọi loại hoặc tùy chọn hồ sơ đầy đủ.

Nguồn Quân: U007, U012, U016, FR-11a, FR-10a. Cần chốt: Q-19, Q-12. Liên quan: UC-03, UC-11, UC-12, UC-24, UC-28.

Tách các hành vi cần duyệt: chỉnh hồ sơ, tùy chọn thông báo, tìm nhóm/người/hóa đơn từ Trang chủ và đánh dấu đọc hết. Trạng thái đọc độc lập với trạng thái duyệt/nhận là nguyên tắc UX an toàn; không tự thêm quyền dữ liệu.

Tiêu chí nếu được duyệt: Chốt phạm vi từng hành vi, quyền tìm người, trường hồ sơ, thứ tự thông báo và cách lưu trạng thái đọc. UI không đủ làm bằng chứng frontend hoặc backend đã được kiểm thử.

<a id="exma-4"></a>

## 4. Đặc tả yêu cầu

<a id="exma-4-1"></a>

### 4.1. Sơ đồ Use Case

<a id="exma-ranh-gii-h-thng-v-tc-nhn"></a>

#### Ranh giới hệ thống và tác nhân

Ranh giới ExMa bao gồm ứng dụng Android, dữ liệu cục bộ, OCR/phân tích trên thiết bị và backend nghiệp vụ. FastAPI, PostgreSQL và ML Kit là thành phần bên trong ranh giới này, không vẽ như tác nhân người dùng. FCM là dịch vụ hỗ trợ bên ngoài cho thông báo; ứng dụng ngân hàng là hệ thống bên ngoài chỉ được điều hướng tới. Giảng viên, nhóm phát triển và người vận hành là stakeholder; Proposal chưa có Use Case giao diện quản trị cho họ.

Một người có thể đồng thời là chủ hóa đơn, thành viên nhóm và bên nợ/nhận tiền. Đây là các vai trò theo đối tượng đang thao tác, không phải các loại tài khoản tách biệt. Vai trò chủ mới được xác nhận hóa đơn và duyệt phần hưởng; thành viên chỉ đề nghị phần của chính mình; bên nợ báo trả và đúng bên nhận xác nhận nhận. Backend phải kiểm tra các điều kiện đó độc lập với việc ẩn/hiện nút trên UI.

Mô hình tổng thể liệt kê đủ 28 mục tiêu và dùng tác nhân tổng quát “Người sử dụng” để đọc toàn cảnh. Bốn sơ đồ con phân biệt nhóm quyền và tác nhân hỗ trợ. Không sử dụng include/extend để diễn đạt thứ tự giữa nhập, gán, xác nhận và tất toán; quan hệ trình tự được viết trong đặc tả. Các liên kết trong sơ đồ không thay thế điều kiện quyền tại từng Use Case.

<a id="exma-d-liu-v-trng-thi-nghip-v"></a>

#### Dữ liệu và trạng thái nghiệp vụ

Hóa đơn gồm định danh, chủ/người trả, ngày/nơi mua, trạng thái và các dòng. Dòng có tên gốc, tên chuẩn hóa để tra cứu, giá/số lượng/thành tiền, phân loại và người hưởng. Đề nghị thụ hưởng gắn người đề nghị, dòng, trạng thái và quyết định của chủ. Nhóm gom thành viên và những hóa đơn đã chia sẻ. Phiếu tất toán tham chiếu tập hóa đơn, phiên bản/phân bổ dùng để tính và các khoản chuyển; mỗi khoản có bên trả, bên nhận, số tiền và trạng thái.

Trạng thái đề xuất theo A-04/A-05/A-09: dữ liệu hóa đơn đang rà soát → chủ xác nhận → chính thức đủ điều kiện theo phân bổ đã duyệt. Đề nghị thụ hưởng: chờ duyệt → chấp thuận hoặc từ chối. Khoản chuyển: chưa báo trả → đã báo trả/chờ xác nhận nhận → đã xác nhận nhận. Phiếu chỉ được phát hành khi điều kiện đồng ý được chốt và đáp ứng. Không có chuyển trạng thái tự động từ việc mở app ngân hàng, nhận push hoặc OCR thành công. Chính sách sửa, hủy, tranh chấp và hoàn tác vẫn chờ nhóm quyết định tại mục 3.2.3.

<a id="exma-v-d-i-chiu-tin"></a>

#### Ví dụ đối chiếu tiền

Ví dụ minh họa, không phải dữ liệu người dùng thật: Huy ứng 180.000 VND cho dòng ăn chung mà Huy và Khang cùng hưởng. Theo A-01 chia đều, mỗi người hưởng 90.000; chỉ Khang nợ Huy 90.000, Huy không tự nợ. Nếu thêm dòng 30.000 chỉ Khang hưởng thì tổng hóa đơn 210.000, phần Huy 90.000 và phần Khang 120.000; Khang nợ Huy 120.000. Khi nhận phần qua nhóm, số tiền đó chỉ là dự kiến trước khi chủ duyệt/xác nhận.

Ví dụ nhóm: A đang nợ B 100.000, B nợ C 100.000 từ các hóa đơn hợp lệ. Số dư A = −100.000, B = 0, C = +100.000. Phương án A trả C 100.000 bảo toàn số dư và giảm hai khoản chuyển thành một. Việc đổi bên nhận trực tiếp phải đi cùng điều kiện đồng ý Q-02 và giải thích nguồn. Sau khi A báo đã trả, khoản vẫn chờ C xác nhận nhận; không dùng lời báo trả làm bằng chứng giao dịch ngân hàng thành công.

<a id="exma-cch-c-c-t"></a>

#### Cách đọc đặc tả

Mỗi Use Case giữ đủ chín trường của mẫu giảng viên. Tiền điều kiện nêu phạm vi/quyền; kết quả nêu trạng thái sau thành công và giới hạn khi thất bại. Kịch bản chính đánh số cục bộ từ 1; nhánh “3a [bước 3]” bắt đầu từ bước 3 của cùng Use Case. FR liên quan, màn hình và NFR được truy vết bằng mã. Nhãn A-/Q- là giả định hoặc câu hỏi cần nhóm xác nhận, không phải quyết định chính thức.

V2 giữ đủ UC-01–UC-28. Các mã U001–U017 của Quân được ánh xạ ở mục 4.3. Không nhập các chức năng EX vào sơ đồ cốt lõi. Ba sơ đồ nguồn Quân được cập nhật mã và dùng nét đứt màu cam cho các đề xuất trong phần đối chiếu riêng.

![Hình 2. Use Case tổng thể gồm 28 mục tiêu giữ mã V1.](../images/NguyenPhuocKhang/v1-uc_overall.png)

![Hình 3. Nhóm khách và tài khoản.](../images/NguyenPhuocKhang/v1-uc_identity.png)

![Hình 4. Nhóm hóa đơn, tính năng thông minh và tra cứu.](../images/NguyenPhuocKhang/v1-uc_invoice.png)

![Hình 5. Nhóm và nhận/duyệt phần thụ hưởng.](../images/NguyenPhuocKhang/v1-uc_group.png)

![Hình 6. Nhóm công nợ, tất toán và hệ thống hỗ trợ bên ngoài.](../images/NguyenPhuocKhang/v1-uc_settlement.png)

<a id="exma-4-2"></a>

### 4.2. Đặc tả Use Case

Mỗi bảng giữ chín trường template và có liên kết FR. Nhánh nêu [bước n] tham chiếu bước chính của cùng UC. 7 UC giữ, 18 UC cải thiện và 3 UC viết lại phần chưa nhất quán; không mất các ngoại lệ V1. Mọi nhánh cần chính sách EX/Q chỉ là phân tích có nhãn.

| Use Case | Tên | FR |
|-----------|------------------------------------------------------------|------------------------------|
| UC-01 | Sử dụng chế độ khách | FR-001 |
| UC-02 | Đăng ký tài khoản | FR-002 |
| UC-03 | Quản lý phiên đăng nhập | FR-003 |
| UC-04 | Đồng bộ dữ liệu tài khoản | FR-004 |
| UC-05 | Nhập hóa đơn thủ công | FR-005, FR-006 |
| UC-06 | Quét và kiểm tra hóa đơn bằng OCR | FR-006, FR-007, FR-008, FR-009 |
| UC-07 | Kiểm tra phân loại hàng hóa | FR-010 |
| UC-08 | Gán người thụ hưởng và xem phân bổ | FR-011, FR-012 |
| UC-09 | Chọn gợi ý người thụ hưởng | FR-013 |
| UC-10 | Xem lại và xác nhận hóa đơn | FR-009, FR-014 |
| UC-11 | Xem danh sách và chi tiết hóa đơn | FR-015 |
| UC-12 | Tra cứu thông minh lịch sử mua sắm | FR-016, FR-017, FR-018, FR-020 |
| UC-13 | Đối chiếu lần mua và lịch sử đơn giá | FR-019 |
| UC-14 | Xem thống kê chi tiêu cá nhân | FR-021 |
| UC-15 | Tạo nhóm chi tiêu | FR-022 |
| UC-16 | Xem và thêm thành viên nhóm | FR-023 |
| UC-17 | Xem hóa đơn trong nhóm | FR-015, FR-024 |
| UC-18 | Gửi hóa đơn vào nhóm để nhận phần | FR-025 |
| UC-19 | Đề nghị nhận phần thụ hưởng | FR-026 |
| UC-20 | Duyệt đề nghị thụ hưởng | FR-027 |
| UC-21 | Xem tổng hợp công nợ | FR-012, FR-028, FR-033 |
| UC-22 | Lập tất toán theo hóa đơn hoặc theo cặp | FR-029, FR-030, FR-032, FR-033 |
| UC-23 | Tối ưu tất toán theo nhóm | FR-031, FR-032, FR-033 |
| UC-24 | Lưu thông tin nhận tiền | FR-034 |
| UC-25 | Xem thông tin nhận tiền và mở ngân hàng | FR-035, FR-036 |
| UC-26 | Báo đã trả tiền | FR-037, FR-039 |
| UC-27 | Xác nhận đã nhận tiền | FR-038, FR-039 |
| UC-28 | Nhận và xem thông báo nghiệp vụ | FR-032, FR-040, FR-041, FR-042 |

<a id="uc-01"></a>

#### 4.2.1. UC-01 – Sử dụng chế độ khách

FR: FR-001. NFR: NFR-003, NFR-004, NFR-005, NFR-016. Prototype V1: UI-02. Ảnh V2: FG-01 / S01.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-01 |
| Tên Use Case | Sử dụng chế độ khách |
| Tóm tắt | Bắt đầu sử dụng ExMa nhanh không cần tài khoản; tạo hóa đơn và tra cứu cục bộ, chia phần tính toán tại máy theo A-08. |
| Tác nhân | Người dùng chưa đăng nhập |
| Điều kiện tiên quyết | Ứng dụng đã cài và có vùng lưu trữ cục bộ khả dụng. |
| Kết quả | Phiên khách được mở; dữ liệu cơ bản lưu trên thiết bị và chưa chia sẻ máy chủ. |
| Kịch bản chính | 1. Người dùng mở ứng dụng và chọn dùng ở chế độ khách.<br>2. Hệ thống giải thích dữ liệu lưu tại thiết bị, nhóm/đồng bộ cần tài khoản và mở kho dữ liệu khách.<br>3. Người dùng chọn nhập hoặc quét hóa đơn, thực hiện UC-05 hoặc UC-06.<br>4. Hệ thống hiển thị dữ liệu đang rà soát và cho gán người hưởng cục bộ theo UC-08; không yêu cầu tạo nhóm.<br>5. Người dùng kiểm tra và xác nhận theo UC-10.<br>6. Hệ thống ghi hóa đơn vào kho khách bằng một lần lưu hợp lệ và hiển thị kết quả.<br>7. Người dùng mở lại danh sách hoặc tra cứu; hệ thống trả dữ liệu khách hiện có. Use Case hoàn thành khi không cần đăng nhập để tiếp tục các tác vụ cơ bản. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Không mở được bộ nhớ: hệ thống báo không thể lưu; không báo tạo thành công. Người dùng giải phóng dung lượng và thử lại.<br>3a [bước 3] Không có mạng: vẫn cho nhập và OCR khi tài nguyên thiết bị sẵn sàng; không gọi chức năng nhóm.<br>4a [bước 4] Chọn nhóm hoặc đồng bộ: hệ thống yêu cầu đăng ký/đăng nhập; người dùng có thể hủy và trở về khách, không tự chuyển dữ liệu.<br>5a [bước 5] Hủy bản đang nhập: không tạo hóa đơn chính thức; chính sách lưu nháp bền vững cần nhóm chốt, bản thảo không cam kết.<br>7a [bước 7] Đăng nhập sau khi dùng khách: dữ liệu khách không tự gắn vào tài khoản; xử lý theo Q-08. |
| Ràng buộc phi chức năng | NFR-003, NFR-004, NFR-005, NFR-016. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U003. Giữ khách cục bộ và personal-first; U003 của Quân gộp nhiều mục tiêu nên không thay mã.

<a id="uc-02"></a>

#### 4.2.2. UC-02 – Đăng ký tài khoản

FR: FR-002. NFR: NFR-001, NFR-002, NFR-016. Prototype V1: UI-02. Ảnh V2: FG-01 / S01.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-02 |
| Tên Use Case | Đăng ký tài khoản |
| Tóm tắt | Tạo danh tính để sử dụng nhóm, đồng bộ và dữ liệu tài khoản. Email/mật khẩu là phương án đề xuất, không phải thông tin đã chốt trong Proposal. |
| Tác nhân | Người dùng chưa có tài khoản |
| Điều kiện tiên quyết | Thiết bị kết nối được backend; phương thức định danh được chốt theo A-02. |
| Kết quả | Tài khoản duy nhất được tạo; chưa có quyền đọc dữ liệu người khác hoặc tự nhập dữ liệu khách. |
| Kịch bản chính | 1. Người dùng chọn đăng ký từ màn hình bắt đầu hoặc khi truy cập chức năng cần tài khoản.<br>2. Hệ thống hiển thị các trường tên hiển thị, email, mật khẩu và nhập lại mật khẩu theo A-02.<br>3. Người dùng nhập thông tin và gửi yêu cầu đăng ký.<br>4. Hệ thống kiểm tra trường bắt buộc, định dạng danh tính và sự khớp mật khẩu theo chính sách nhóm phê duyệt.<br>5. Backend chuẩn hóa định danh, kiểm tra chưa tồn tại và bảo vệ thông tin xác thực trước khi lưu.<br>6. Hệ thống tạo tài khoản một lần, phản hồi kết quả và cho chuyển sang đăng nhập UC-03.<br>7. Người dùng xác nhận kết quả; màn hình đăng nhập được mở. Use Case kết thúc mà không đồng bộ nhầm kho khách. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Người dùng hủy: trở về màn hình trước, không lưu mật khẩu hay tài khoản chưa hoàn tất.<br>4a [bước 4] Thiếu/sai dữ liệu: chỉ rõ trường cần sửa, giữ thông tin không nhạy cảm để nhập lại; quay về bước 3.<br>5a [bước 5] Danh tính đã tồn tại hoặc hai yêu cầu đồng thời: từ chối tạo trùng, cho đăng nhập; không lộ dữ liệu tài khoản.<br>6a [bước 6] Mất phản hồi: báo chưa xác định kết quả; lần thử lại kiểm tra danh tính thay vì tạo hai tài khoản.<br>6b [bước 6] Nhóm chọn xác minh email: bổ sung trạng thái chờ xác minh theo Q-09 trước khi cho đăng nhập; không giả định đã có luồng gửi email.<br>4b [bước 4] Email sai định dạng theo A-02: chỉ rõ ô cần sửa, giữ tên/email hợp lệ, không giữ lại mật khẩu trong thông báo lỗi. Xác minh email và mã là EX-01/EX-09 chờ Q-09. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-016. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U003. Bổ sung giữ trường hợp lệ khi nhập sai; xác minh email/nhập nháp vẫn Q-08/Q-09.

Thiết kế liên quan chưa được duyệt: EX-01, EX-09. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-03"></a>

#### 4.2.3. UC-03 – Quản lý phiên đăng nhập

FR: FR-003. NFR: NFR-001, NFR-002, NFR-016. Prototype V1: UI-02. Ảnh V2: FG-01 / S01, FG-02 / S01-ERR, FG-38 / SETTINGS.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-03 |
| Tên Use Case | Quản lý phiên đăng nhập |
| Tóm tắt | Xác thực để vào dữ liệu tài khoản, xử lý hết hạn và kết thúc phiên mà không lẫn dữ liệu giữa các người dùng. |
| Tác nhân | Người dùng có tài khoản |
| Điều kiện tiên quyết | Tài khoản tồn tại; có kết nối khi xác thực. Luồng kết thúc phiên cần một phiên hiện hành. |
| Kết quả | Thành công đăng nhập có phiên JWT đúng chủ thể; kết thúc phiên xóa thông tin phiên trên thiết bị theo A-02. |
| Kịch bản chính | 1. Người dùng chọn đăng nhập và nhập định danh/mật khẩu theo A-02.<br>2. Hệ thống kiểm tra trường nhập, gửi thông tin qua HTTPS tới backend.<br>3. Backend xác thực thông tin và chỉ tạo JWT khi hợp lệ.<br>4. Ứng dụng lưu thông tin phiên bằng cơ chế phù hợp Android và gắn kho tài khoản với đúng định danh.<br>5. Hệ thống mở không gian tài khoản; dữ liệu khách chưa được nhập tự động.<br>6. Người dùng chọn một chức năng cần tài khoản; hệ thống gửi JWT và backend kiểm tra quyền ở tài nguyên đích.<br>7. Hệ thống trả kết quả được cấp quyền. Phiên sẵn sàng cho các tác vụ nhóm và đồng bộ. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Thiếu dữ liệu: báo trường cần nhập và quay về bước 1, không gửi yêu cầu rỗng.<br>3a [bước 3] Sai thông tin: thông báo đăng nhập không thành công, không tiết lộ tài khoản có tồn tại; người dùng thử lại hoặc quay về khách.<br>3b [bước 3] Không kết nối được: không tạo phiên giả; cho tiếp tục dùng khách với kho riêng.<br>6a [bước 6] JWT hết hạn: từ chối ghi, yêu cầu đăng nhập lại; không tự phát lại lệnh tài chính khi chưa biết kết quả trước đó.<br>7a [bước 7] Chọn kết thúc phiên: xóa token cục bộ, ngừng hiển thị kho tài khoản và quay về màn hình bắt đầu. Thu hồi phía máy chủ còn theo Q-09.<br>7b [bước 7] Đổi tài khoản: kiểm tra lại danh tính và tách dữ liệu cache, không hiển thị hóa đơn của người đăng nhập trước.<br>7c [bước 7] Hủy xác nhận kết thúc phiên: giữ phiên hiện hành và quay về Cài đặt; chỉ xóa token khi người dùng xác nhận đăng xuất theo thiết kế UX đề xuất. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-016. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U003, U016. Thêm xác nhận/hủy đăng xuất; không tự đưa Google và khôi phục thành phương thức đã duyệt.

Thiết kế liên quan chưa được duyệt: EX-01, EX-09, EX-10. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-04"></a>

#### 4.2.4. UC-04 – Đồng bộ dữ liệu tài khoản

FR: FR-004. NFR: NFR-001, NFR-002, NFR-007, NFR-015. Prototype V1: UI-03. Ảnh V2: chưa có ảnh riêng.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-04 |
| Tên Use Case | Đồng bộ dữ liệu tài khoản |
| Tóm tắt | Truy cập hóa đơn, nhóm và phiếu tài khoản trên nhiều thiết bị, phân biệt dữ liệu đã lưu máy chủ với dữ liệu cục bộ. |
| Tác nhân | Người dùng đã đăng nhập |
| Điều kiện tiên quyết | JWT hợp lệ; backend khả dụng; dữ liệu đồng bộ đã thuộc tài khoản. Ảnh và nhập dữ liệu khách theo Q-08/Q-14. |
| Kết quả | Thiết bị hiển thị trạng thái dữ liệu tài khoản mà máy chủ đã xác nhận; không nhân bản hay ghi đè mù dữ liệu mới hơn. |
| Kịch bản chính | 1. Người dùng mở dữ liệu tài khoản hoặc yêu cầu làm mới.<br>2. Hệ thống xác định định danh phiên và phạm vi dữ liệu cần đồng bộ.<br>3. Ứng dụng yêu cầu trạng thái mới từ backend qua HTTPS/JWT.<br>4. Backend kiểm tra quyền, lấy các bản ghi thuộc tài khoản/nhóm được phép và trả trạng thái hiện hành.<br>5. Ứng dụng đối chiếu định danh bản ghi, cập nhật cache tách theo tài khoản và không tạo bản sao mới cho cùng ID.<br>6. Hệ thống hiển thị thời điểm/kết quả cập nhật; dữ liệu máy chủ được dùng cho tác vụ cộng tác.<br>7. Người dùng mở cùng tài khoản tại thiết bị khác; bản ghi đã lưu thành công xuất hiện đúng quyền. Use Case hoàn thành. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Mất mạng: báo dữ liệu có thể chưa mới, cho đọc cache nếu có; không khẳng định nhóm/phiếu vừa được cập nhật.<br>4a [bước 4] Mất quyền nhóm: không trả dữ liệu mới của nhóm; cache không được tiếp tục dùng để thực hiện lệnh có quyền.<br>5a [bước 5] Bản ghi thay đổi đồng thời: theo A-11, từ chối ghi phiên bản cũ, yêu cầu tải lại và người dùng quyết định nhập lại; chưa có tự động merge tài chính.<br>6a [bước 6] Dữ liệu khách: giữ kho riêng và nêu cần quy trình chuyển được nhóm chốt, không tự upload.<br>6b [bước 6] Thiết bị khác không có ảnh gốc: vẫn xem dữ liệu có cấu trúc, báo ảnh chưa sẵn sàng theo Q-14, không tạo ảnh thay thế. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-007, NFR-015. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U003. V1 mô tả đồng bộ và phân tách kho rõ hơn; Figma không chứng minh backend đồng bộ.

Thiết kế liên quan chưa được duyệt: EX-09. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-05"></a>

#### 4.2.5. UC-05 – Nhập hóa đơn thủ công

FR: FR-005, FR-006. NFR: NFR-004, NFR-006, NFR-011. Prototype V1: UI-04. Ảnh V2: FG-08 / S09-OCR, FG-33 / S05.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-05 |
| Tên Use Case | Nhập hóa đơn thủ công |
| Tóm tắt | Nhập thông tin hóa đơn và dòng hàng, đặt mặc định chủ là người trả, chuẩn bị gán người hưởng và xác nhận. |
| Tác nhân | Người dùng khách hoặc đã đăng nhập trong vai trò chủ hóa đơn |
| Điều kiện tiên quyết | Có kho khách khả dụng hoặc phiên tài khoản hợp lệ; chưa cần có nhóm. |
| Kết quả | Có dữ liệu hóa đơn đang rà soát, chưa chính thức; thành tiền tính lại từ các dòng hợp lệ. |
| Kịch bản chính | 1. Người dùng chọn tạo hóa đơn và phương thức nhập tay.<br>2. Hệ thống mở biểu mẫu ngày mua, nơi mua và danh sách dòng hàng; đặt người dùng hiện hành là chủ/người trả mặc định.<br>3. Người dùng thêm dòng, nhập tên hàng, đơn giá VND và số lượng; có thể thêm nhiều dòng.<br>4. Hệ thống kiểm tra tên không rỗng, giá không âm, số lượng dương và tính thành tiền từng dòng theo A-01.<br>5. Người dùng sửa/bỏ dòng đang nhập, kiểm tra ngày/nơi mua và đề nghị phân loại bằng UC-07 khi cần.<br>6. Hệ thống tính tổng, thể hiện lỗi còn tồn tại, cho chuyển sang gán người hưởng UC-08 hoặc gửi nhóm UC-18 theo A-09.<br>7. Người dùng chọn xem lại; hệ thống mở bản tổng hợp dữ liệu và đưa tới UC-10 khi người dùng muốn xác nhận. Chưa có hóa đơn chính thức ở cuối Use Case này. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Giá có ký tự sai/không phải VND nguyên hoặc số lượng không hợp lệ: đánh dấu ô, không dùng giá trị lỗi vào tổng; quay lại dòng đó.<br>4a [bước 4] Phép nhân vượt miền lưu trữ hoặc làm tròn số lượng chưa chốt: chặn xác nhận và yêu cầu sửa; không làm tràn âm. Chính sách số lượng lẻ theo Q-01.<br>5a [bước 5] Hủy toàn bộ: hỏi bỏ dữ liệu đang nhập nếu có thay đổi; sau xác nhận bỏ, không sinh hóa đơn hay công nợ.<br>6a [bước 6] Không có nhóm: vẫn cho gán trực tiếp và xem lại; không ép tạo nhóm.<br>7a [bước 7] Muốn thay người trả hoặc sửa hóa đơn đã chính thức: thông báo quy tắc đang chờ Q-03/Q-04; không âm thầm thay nguồn công nợ.<br>6b [bước 6] Đổi từ cá nhân/chia trực tiếp sang nhóm hoặc đổi nhóm: giữ thông tin mua hợp lệ, yêu cầu rà lại mọi người hưởng bị ảnh hưởng trước xác nhận. Tên ba ngữ cảnh là nhãn UI, không thêm điều kiện bắt buộc tạo nhóm. |
| Ràng buộc phi chức năng | NFR-004, NFR-006, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U001. Gắn ba ngữ cảnh UI vào một luồng nhập; đổi người ứng là EX-04, không yêu cầu có nhóm.

Thiết kế liên quan chưa được duyệt: EX-02, EX-04. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-06"></a>

#### 4.2.6. UC-06 – Quét và kiểm tra hóa đơn bằng OCR

FR: FR-006, FR-007, FR-008, FR-009. NFR: NFR-003, NFR-004, NFR-008, NFR-010, NFR-011. Prototype V1: UI-05, UI-04. Ảnh V2: FG-07 / S11, FG-08 / S09-OCR, FG-33 / S05.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-06 |
| Tên Use Case | Quét và kiểm tra hóa đơn bằng OCR |
| Tóm tắt | Nhận chữ tại thiết bị, tách dòng bằng regex/heuristic và để chủ sửa sai trước khi gán người hưởng/xác nhận. |
| Tác nhân | Người dùng khách hoặc đã đăng nhập trong vai trò chủ hóa đơn |
| Điều kiện tiên quyết | Có ảnh hóa đơn hoặc camera được cấp quyền; ML Kit và tài nguyên cần thiết sẵn sàng trên thiết bị. |
| Kết quả | Dữ liệu nhận dạng đã được người dùng kiểm tra ở trạng thái đang rà soát; ảnh không gửi lên AI đám mây và chưa có hóa đơn chính thức. |
| Kịch bản chính | 1. Người dùng chọn quét hóa đơn và chụp/chọn ảnh trên thiết bị.<br>2. Hệ thống kiểm tra quyền, khả năng đọc ảnh, hiển thị ảnh và cho người dùng chọn nhận dạng.<br>3. Người dùng bắt đầu; ML Kit nhận văn bản ngay trên thiết bị và hiển thị trạng thái đang xử lý.<br>4. Bộ phân tích áp dụng regex/heuristic để tách tên hàng, giá, số lượng; dữ liệu chưa xác định được để người dùng bổ sung.<br>5. Hệ thống hiển thị ảnh/văn bản tham chiếu cùng bảng dòng hàng, tổng tính được và các trường cần kiểm tra; chủ là người trả mặc định.<br>6. Người dùng đối chiếu, sửa tên/giá/số lượng/ngày/nơi mua, thêm hoặc bỏ dòng không phải hàng hóa; hệ thống tính lại và cho kiểm tra phân loại UC-07.<br>7. Người dùng chấp nhận dữ liệu đã rà soát và gán người hưởng UC-08 hoặc thu thập qua nhóm; hệ thống chuyển dữ liệu đã sửa sang bản xem lại.<br>8. Hệ thống chỉ tạo hóa đơn chính thức khi người dùng thực hiện UC-10; Use Case OCR hoàn thành ở dữ liệu chờ xác nhận. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Từ chối camera/ảnh không đọc được: hướng dẫn cấp quyền/chọn ảnh khác hoặc chuyển nhập tay; không tải ảnh đi để xử lý thay.<br>3a [bước 3] Tài nguyên nhận dạng chưa sẵn sàng hoặc thiết bị thiếu tài nguyên: báo rõ, cho thử lại/nhập tay; ngoại tuyến không được giả kết quả thành công.<br>4a [bước 4] Không nhận được dòng hoặc nhầm tổng/thuế/giảm giá: hiện dữ liệu thô và yêu cầu sửa; thuế/chiết khấu tự động phân bổ chưa được Proposal chốt, không tự thêm tiền.<br>5a [bước 5] Tổng OCR khác tổng tính dòng: cảnh báo để chủ đối chiếu; không âm thầm sửa đơn giá để ép khớp.<br>6a [bước 6] Trường tiền/số lượng sai: giữ dữ liệu đang sửa, không cho xác nhận chính thức đến khi hợp lệ.<br>7a [bước 7] Hủy quét hoặc quét lại: cho bỏ dữ liệu chưa xác nhận; không nhân bản hóa đơn hoặc công nợ.<br>6b [bước 6] Chọn ảnh mới sau khi đã sửa dòng: hiển thị cảnh báo dữ liệu nào sẽ thay, cho hủy để giữ kết quả đang rà; không âm thầm ghi đè. Khả năng mở lại bản nháp sau đóng ứng dụng là EX-02 chưa được duyệt. |
| Ràng buộc phi chức năng | NFR-003, NFR-004, NFR-008, NFR-010, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U004. Bổ sung xác nhận khi đổi ảnh sau sửa, đối chiếu tổng và phục hồi khi lỗi; không cam kết lưu nháp bền vững.

Thiết kế liên quan chưa được duyệt: EX-02. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-07"></a>

#### 4.2.7. UC-07 – Kiểm tra phân loại hàng hóa

FR: FR-010. NFR: NFR-003, NFR-010, NFR-011. Prototype V1: UI-04, UI-05. Ảnh V2: FG-07 / S11.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-07 |
| Tên Use Case | Kiểm tra phân loại hàng hóa |
| Tóm tắt | Gợi ý phân loại bằng từ khóa, cho người dùng kiểm tra và điều chỉnh trước khi xác nhận hóa đơn. |
| Tác nhân | Chủ hóa đơn (khách hoặc đã đăng nhập) |
| Điều kiện tiên quyết | Có dòng hàng đang rà soát và bộ từ khóa phân loại cục bộ. |
| Kết quả | Mỗi dòng có phân loại được chủ kiểm tra hoặc trạng thái chưa phân loại rõ ràng; không thay đổi tổng tiền. |
| Kịch bản chính | 1. Người dùng nhập hoặc nhận dạng tên dòng hàng trong UC-05/06.<br>2. Hệ thống chuẩn hóa tên để đối chiếu bộ từ khóa trên thiết bị.<br>3. Hệ thống đưa phân loại gợi ý cho dòng có từ khóa phù hợp và đánh dấu đó là gợi ý.<br>4. Người dùng xem phân loại từng dòng trong biểu mẫu kiểm tra.<br>5. Người dùng giữ phân loại phù hợp hoặc chọn phân loại khác trong danh sách đang hỗ trợ.<br>6. Hệ thống cập nhật phân loại dòng đang rà soát, giữ nguyên tên gốc/giá/số lượng và tổng.<br>7. Người dùng tiếp tục gán người hưởng hoặc xác nhận hóa đơn. Phân loại được lưu chính thức cùng UC-10. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Tên rỗng hoặc chưa sửa OCR: yêu cầu hoàn chỉnh tên; không kết luận phân loại từ dữ liệu lỗi.<br>3a [bước 3] Không khớp hoặc nhiều loại phù hợp: để chưa phân loại/đề nghị người dùng chọn, không khẳng định độ chính xác chưa được đo.<br>5a [bước 5] Người dùng hủy đổi: giữ phân loại trước lần sửa, quay về bảng kiểm tra.<br>6a [bước 6] Tên hàng đổi sau phân loại: cho rà soát lại; không ghi đè lựa chọn thủ công mà không thông báo. Thứ tự ưu tiên quy tắc cần nhóm chốt khi thiết kế.<br>7a [bước 7] Muốn tạo/sửa bộ từ khóa: nằm ngoài chức năng quản trị đã nêu, không tự bổ sung màn hình quản lý taxonomy. |
| Ràng buộc phi chức năng | NFR-003, NFR-010, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U004. Giữ thuật toán từ khóa theo Proposal, Figma chỉ minh họa phân loại đề xuất.

<a id="uc-08"></a>

#### 4.2.8. UC-08 – Gán người thụ hưởng và xem phân bổ

FR: FR-011, FR-012. NFR: NFR-002, NFR-006, NFR-007, NFR-011. Prototype V1: UI-06. Ảnh V2: FG-09 / S12-OCR, FG-12 / S12.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-08 |
| Tên Use Case | Gán người thụ hưởng và xem phân bổ |
| Tóm tắt | Gán trực tiếp một hoặc nhiều người hưởng mỗi dòng và bảo toàn tổng phân bổ. Nhóm không phải điều kiện tiên quyết. |
| Tác nhân | Chủ hóa đơn (khách hoặc đã đăng nhập) |
| Điều kiện tiên quyết | Có dòng hàng hợp lệ đang rà soát; chủ có quyền chỉnh phần hưởng; danh tính/nhãn người liên quan theo Q-04. |
| Kết quả | Danh sách người hưởng và phần tiền được chủ xem lại; chưa tạo nợ có hiệu lực nếu hóa đơn chưa xác nhận. |
| Kịch bản chính | 1. Chủ hóa đơn mở mục người thụ hưởng của một dòng đang rà soát.<br>2. Hệ thống hiển thị tên hàng, đơn giá, số lượng, thành tiền và danh sách người liên quan hiện có.<br>3. Chủ chọn một hoặc nhiều người hưởng, kể cả chính mình; có thể tham khảo gợi ý UC-09.<br>4. Hệ thống loại lựa chọn trùng và tính phần hưởng theo quy tắc đã duyệt; bản thảo áp dụng A-01 có nhãn đề xuất.<br>5. Hệ thống hiển thị số tiền từng người, phần chủ tự hưởng và tổng kiểm tra bằng thành tiền dòng.<br>6. Chủ kiểm tra, điều chỉnh người hưởng rồi áp dụng cho dòng; lặp các bước cho các dòng khác.<br>7. Hệ thống hiển thị tổng phân bổ hóa đơn, các dòng chưa đủ người hưởng và phần nợ dự kiến; phần người trả tự hưởng không phát sinh tự nợ.<br>8. Chủ chọn xem lại UC-10 hoặc gửi nhóm UC-18 để làm rõ phần chưa nhớ. Hệ thống giữ dữ liệu đang rà soát. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Không nhớ người hưởng: cho để phần đang chờ xác định và gửi nhóm nếu đã đăng nhập; không tự chia cho mọi thành viên.<br>3b [bước 3] Khách chọn người chưa có tài khoản: dùng nhãn cục bộ theo A-08, không hứa người đó nhận thông báo hay quyền truy cập.<br>4a [bước 4] Dòng 100.000 VND chia ba: theo A-01 đề xuất 33.334/33.333/33.333 theo thứ tự ổn định; phải nhóm xác nhận cách xử lý dư trước nghiệm thu.<br>5a [bước 5] Tổng phân bổ không bằng thành tiền hoặc số người hưởng bằng 0: báo lỗi/chưa hoàn tất, không đưa dòng vào phép tính nợ hợp lệ.<br>6a [bước 6] Không phải chủ hoặc nguồn đã khóa theo Q-03: từ chối ghi, yêu cầu tải trạng thái mới; không thay phân bổ đã vào phiếu.<br>8a [bước 8] Hủy sửa: phục hồi lựa chọn trước lần sửa; không tạo đề nghị hay thông báo ngoài ý muốn.<br>6b [bước 6] Bối cảnh nhóm đổi sau khi gán: đánh dấu các danh tính cần kiểm tra, tính lại phần dự kiến và chặn xác nhận phần không còn hợp lệ; không tự chuyển phân bổ sang người khác. |
| Ràng buộc phi chức năng | NFR-002, NFR-006, NFR-007, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U001. Rà lại người gán khi đổi bối cảnh và kiểm tra tổng; cách chia/dư VND còn Q-01.

Thiết kế liên quan chưa được duyệt: EX-04. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-09"></a>

#### 4.2.9. UC-09 – Chọn gợi ý người thụ hưởng

FR: FR-013. NFR: NFR-002, NFR-003, NFR-011. Prototype V1: UI-06. Ảnh V2: FG-09 / S12-OCR, FG-12 / S12.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-09 |
| Tên Use Case | Chọn gợi ý người thụ hưởng |
| Tóm tắt | Dùng thống kê lịch sử cục bộ để giảm thao tác lặp khi chia hàng thường mua, không huấn luyện mô hình hay gọi AI đám mây. |
| Tác nhân | Chủ hóa đơn (khách hoặc đã đăng nhập) |
| Điều kiện tiên quyết | Có dòng hàng đang rà soát; lịch sử chia của kho hiện hành được phép sử dụng cục bộ. |
| Kết quả | Chỉ người được chủ chọn mới được gán; gợi ý không tự phê duyệt phần hưởng hoặc thay số tiền. |
| Kịch bản chính | 1. Chủ mở danh sách người hưởng cho dòng hàng và yêu cầu xem gợi ý.<br>2. Hệ thống lấy tên hàng đã chuẩn hóa và lịch sử chia cục bộ thuộc không gian người dùng.<br>3. Hệ thống thống kê các người hưởng từng liên quan tới hàng tương tự; loại danh tính không còn khả dụng trong phạm vi đang xét.<br>4. Hệ thống trình bày danh sách gợi ý cùng dấu hiệu dựa trên lịch sử, không trình bày là người hưởng đã xác nhận.<br>5. Chủ chọn hoặc bỏ các gợi ý, có thể thêm người khác bằng thao tác gán trực tiếp.<br>6. Hệ thống chuyển danh sách được chọn cho UC-08 tính phần hưởng và hiển thị để chủ kiểm tra.<br>7. Chủ áp dụng; hệ thống giữ lựa chọn trong dữ liệu đang rà soát. Gợi ý chưa được chọn không ảnh hưởng hóa đơn. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Chưa có lịch sử: hiện trạng thái không có gợi ý và tiếp tục gán tay, không tạo dữ liệu giả.<br>3a [bước 3] Nhiều tên giống nhưng khác đơn vị/sản phẩm: để chủ tự quyết; ngưỡng ghép tên theo Q-11.<br>4a [bước 4] Chuyển tài khoản/khách: chỉ dùng lịch sử kho hiện hành, không gợi ý từ kho của người trước.<br>5a [bước 5] Từ chối tất cả gợi ý: không thay danh sách người hưởng hiện có và không bắt buộc chọn.<br>6a [bước 6] Thành viên thay đổi quyền: tải lại danh sách hợp lệ; không dùng gợi ý cũ để vượt quyền nhóm. |
| Ràng buộc phi chức năng | NFR-002, NFR-003, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U001. Giữ gợi ý thống kê lịch sử cục bộ, không thay bằng danh sách bạn bè ở UI.

<a id="uc-10"></a>

#### 4.2.10. UC-10 – Xem lại và xác nhận hóa đơn

FR: FR-009, FR-014. NFR: NFR-002, NFR-006, NFR-007, NFR-010, NFR-011. Prototype V1: UI-07. Ảnh V2: FG-10 / S13-OCR, FG-13 / S13.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-10 |
| Tên Use Case | Xem lại và xác nhận hóa đơn |
| Tóm tắt | Điểm kiểm soát bắt buộc giữa nhận dạng/nhập dữ liệu và hóa đơn chính thức, kiểm tra tổng và người hưởng trước khi chủ xác nhận. |
| Tác nhân | Chủ hóa đơn |
| Điều kiện tiên quyết | Có dữ liệu nhập tay/OCR và phần hưởng đang rà soát; chủ có quyền xác nhận. Nếu thu thập qua nhóm, đề nghị dùng trong phép tính đã duyệt theo A-09. |
| Kết quả | Thành công tạo một hóa đơn chính thức có căn cứ phân bổ; thất bại/hủy giữ dữ liệu chưa chính thức và không phát sinh công nợ hợp lệ. |
| Kịch bản chính | 1. Chủ chọn xem lại hóa đơn sau khi nhập/quét và xử lý phần hưởng.<br>2. Hệ thống tổng hợp ngày/nơi mua, người trả, từng dòng, phân loại, người hưởng và tổng tiền.<br>3. Hệ thống kiểm tra dữ liệu dòng, tổng phân bổ, quyền chủ và tình trạng các đề nghị thụ hưởng cần dùng.<br>4. Chủ đối chiếu dữ liệu, mở lại dòng cần sửa nếu có và đọc phần nợ dự kiến.<br>5. Chủ chủ động chọn xác nhận hóa đơn chính thức.<br>6. Hệ thống kiểm tra lại trạng thái nguồn, lưu hóa đơn/dòng/phân bổ trong một thao tác nguyên tử và gán ID/trạng thái xác nhận theo A-04/A-05.<br>7. Hệ thống hiển thị hóa đơn đã xác nhận và đưa dữ liệu vào lịch sử/tra cứu; chỉ phần hợp lệ được dùng khi tính công nợ UC-21.<br>8. Nếu có người liên quan dùng tài khoản, hệ thống tạo thông báo theo UC-28 và phạm vi quyền. Use Case kết thúc với hóa đơn chính thức có thể mở lại. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Thiếu dòng, tên, số lượng hoặc tiền hợp lệ: chỉ rõ lỗi và đưa về nơi sửa; không lưu hóa đơn chính thức.<br>3b [bước 3] Phần hưởng chưa rõ/chờ chủ duyệt: cho quay về UC-08/20; cách cho phép xác nhận một phần cần Q-05, bản thảo không dùng phần chờ duyệt để tính nợ.<br>4a [bước 4] Chủ hủy: không có trạng thái đã xác nhận, không tạo sự kiện xác nhận hoặc nợ.<br>6a [bước 6] Nhấn lặp/mất phản hồi: tra ID yêu cầu và tải kết quả; không tạo hai hóa đơn theo NFR-007 đề xuất.<br>6b [bước 6] Hóa đơn thay đổi hoặc người dùng mất quyền: từ chối xác nhận phiên bản cũ, hiển thị cần tải và rà soát lại.<br>7a [bước 7] Muốn sửa sau xác nhận: đưa vào danh sách Q-03; không trình bày chức năng sửa/xóa đã được duyệt.<br>8a [bước 8] Lỗi gửi thông báo: hóa đơn vẫn đã xác nhận, ghi nhận lỗi thông báo; không lưu lại hóa đơn để thử gửi.<br>4b [bước 4] Quay lại sửa trước khi chốt: giữ các trường đang rà soát trong luồng hiện tại, tính lại tổng/phần chia sau thay đổi và mở bản xem lại mới. Việc lưu qua lần đóng ứng dụng thuộc EX-02. |
| Ràng buộc phi chức năng | NFR-002, NFR-006, NFR-007, NFR-010, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U001. Cải thiện xem lại tổng/phần dùng và chống chốt lặp; không gộp điều chỉnh sau chốt của U010.

Thiết kế liên quan chưa được duyệt: EX-04, EX-05. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-11"></a>

#### 4.2.11. UC-11 – Xem danh sách và chi tiết hóa đơn

FR: FR-015. NFR: NFR-002, NFR-004, NFR-011. Prototype V1: UI-03, UI-08. Ảnh V2: FG-11 / S07, FG-14 / S06, FG-33 / S05.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-11 |
| Tên Use Case | Xem danh sách và chi tiết hóa đơn |
| Tóm tắt | Xem lại nguồn dữ liệu chi tiêu và phần hưởng; danh sách nhóm được truy cập qua UC-17. |
| Tác nhân | Người dùng khách hoặc đã đăng nhập có quyền xem |
| Điều kiện tiên quyết | Có kho khách hoặc phiên tài khoản; hóa đơn nằm trong phạm vi được truy cập. |
| Kết quả | Hiển thị đúng dữ liệu và trạng thái hiện hành; không tự xác nhận hay sửa hóa đơn. |
| Kịch bản chính | 1. Người dùng mở danh sách hóa đơn cá nhân hoặc chọn một hóa đơn từ kết quả tra cứu.<br>2. Hệ thống xác định kho hiện hành, lấy danh sách đúng quyền và hiển thị ngày/nơi mua/tổng/trạng thái; thiết kế đề xuất nhóm theo ngày mới nhất trước để đối chiếu dễ hơn.<br>3. Người dùng chọn hóa đơn cần xem.<br>4. Hệ thống kiểm tra quyền ở thời điểm mở chi tiết và lấy bản ghi hiện hành.<br>5. Hệ thống hiển thị tên gốc từng dòng, đơn giá, số lượng, thành tiền, phân loại và phần hưởng được phép xem.<br>6. Người dùng đối chiếu người trả, tổng tiền và tình trạng duyệt/xác nhận; ảnh gốc hiện nếu còn tại thiết bị và được phép truy cập.<br>7. Người dùng trở về danh sách hoặc mở chức năng phù hợp quyền/trạng thái. Việc xem không làm thay đổi dữ liệu nghiệp vụ. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Chưa có dữ liệu: hiển thị danh sách rỗng và lối tạo hóa đơn, không hiện mẫu như dữ liệu thật.<br>4a [bước 4] ID không tồn tại/không có quyền: báo không truy cập được, không lộ chi tiết qua URL/API.<br>5a [bước 5] Hóa đơn đang rà soát: thể hiện rõ chưa chính thức và không cho tất toán.<br>6a [bước 6] Ảnh bị mất hoặc đang ở thiết bị khác: báo ảnh chưa sẵn sàng theo Q-14; dữ liệu cấu trúc vẫn xem được.<br>7a [bước 7] Mất mạng: dữ liệu cache phải có dấu hiệu có thể cũ; lệnh cộng tác cần kiểm tra máy chủ lại.<br>7b [bước 7] Trở về từ chi tiết: giữ từ khóa, bộ lọc và vị trí danh sách nếu còn hợp lệ; nếu nguồn/quyền đã đổi thì làm mới và giải thích kết quả thay đổi. Đây là cải thiện UX, không cấp thêm quyền tìm toàn app. |
| Ràng buộc phi chức năng | NFR-002, NFR-004, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U007. Bổ sung nhóm ngày và giữ ngữ cảnh quay lại; tìm toàn app vẫn EX-10.

Thiết kế liên quan chưa được duyệt: EX-02, EX-08, EX-10. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-12"></a>

#### 4.2.12. UC-12 – Tra cứu thông minh lịch sử mua sắm

FR: FR-016, FR-017, FR-018, FR-020. NFR: NFR-002, NFR-004, NFR-009, NFR-011. Prototype V1: UI-09. Ảnh V2: FG-35 / S25.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-12 |
| Tên Use Case | Tra cứu thông minh lịch sử mua sắm |
| Tóm tắt | Tìm hàng đã mua bằng tên gần đúng hoặc tên khác dấu/hoa thường, kết hợp các bộ lọc và gợi ý hàng thường mua. |
| Tác nhân | Người dùng khách hoặc đã đăng nhập |
| Điều kiện tiên quyết | Có dữ liệu lịch sử trong kho được phép truy cập; cơ chế chuẩn hóa/khớp gần được cấu hình. |
| Kết quả | Trả kết quả được xếp hạng và thỏa bộ lọc trong phạm vi quyền; không thay đổi lịch sử gốc. |
| Kịch bản chính | 1. Người dùng mở tra cứu và nhập tên hàng hoặc xem gợi ý mặt hàng thường mua nếu có lịch sử.<br>2. Hệ thống nhận từ khóa và các bộ lọc thời gian, nơi mua, phân loại, khoảng giá người dùng chọn.<br>3. Hệ thống kiểm tra khoảng thời gian/giá, chuẩn hóa hoa thường, dấu tiếng Việt và khoảng trắng của từ khóa.<br>4. Hệ thống tìm trong lịch sử thuộc quyền, áp dụng mọi bộ lọc và tính độ tương đồng tên để nhận các kết quả gần đúng.<br>5. Hệ thống xếp hạng theo độ tương đồng, hiển thị tên gốc, ngày/nơi mua, đơn giá và hóa đơn nguồn.<br>6. Người dùng đổi từ khóa/bộ lọc hoặc chọn một mặt hàng; hệ thống cập nhật kết quả theo truy vấn mới.<br>7. Người dùng mở lịch sử mặt hàng UC-13 hoặc hóa đơn gốc UC-11; Use Case kết thúc khi có dữ liệu đối chiếu phù hợp. |
| Kịch bản phụ và ngoại lệ | 1a [bước 1] Chưa có lịch sử: không gợi ý hàng giả, hướng dẫn tạo hóa đơn; tìm kiếm vẫn hiển thị trạng thái rỗng.<br>3a [bước 3] Khoảng ngày/giá đảo ngược hoặc giá không hợp lệ: đánh dấu bộ lọc, không chạy truy vấn lỗi; cho sửa hoặc bỏ lọc.<br>4a [bước 4] Tên khác dấu/hoa thường/khoảng trắng: dùng dạng chuẩn hóa để khớp nhưng giữ tên gốc ở kết quả.<br>5a [bước 5] Không có kết quả: hiện bộ lọc đang áp dụng và gợi ý nới lọc/đổi từ khóa, không mở rộng phạm vi quyền để tìm thêm.<br>5b [bước 5] Điểm hòa/khớp gần không chắc: xếp theo quy tắc Q-11 sau khi chốt; người dùng tự chọn, không gộp các sản phẩm khác đơn vị thành một chắc chắn.<br>6a [bước 6] Người dùng gõ truy vấn mới khi phản hồi cũ chưa về: chỉ hiển thị phản hồi khớp truy vấn hiện hành; không làm lẫn điều kiện tìm.<br>7a [bước 7] Quyền nhóm đã thay đổi: kiểm tra lại khi mở hóa đơn, không dùng kết quả cũ để đọc dữ liệu bị thu hồi.<br>6b [bước 6] Trở về từ hóa đơn hoặc lịch sử mặt hàng: phục hồi đúng từ khóa/bộ lọc hiện hành; hai kết quả trùng tên phải có ngày/nơi mua/đơn vị để người dùng phân biệt. |
| Ràng buộc phi chức năng | NFR-002, NFR-004, NFR-009, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U011. Tách tra cứu hàng hóa khỏi tìm hóa đơn/người; giữ chuẩn hóa và xếp hạng của V1.

Thiết kế liên quan chưa được duyệt: EX-10. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-13"></a>

#### 4.2.13. UC-13 – Đối chiếu lần mua và lịch sử đơn giá

FR: FR-019. NFR: NFR-002, NFR-009, NFR-011. Prototype V1: UI-10. Ảnh V2: FG-35 / S25.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-13 |
| Tên Use Case | Đối chiếu lần mua và lịch sử đơn giá |
| Tóm tắt | Giúp nhớ mua hàng ở đâu và giá trước đây, giữ ngữ cảnh tên gốc, số lượng và đơn vị để so sánh đúng. |
| Tác nhân | Người dùng khách hoặc đã đăng nhập có quyền xem |
| Điều kiện tiên quyết | Đã chọn một kết quả mặt hàng hoặc tên cần đối chiếu từ UC-12. |
| Kết quả | Thấy lần mua gần nhất, nơi mua và các đơn giá có hóa đơn nguồn; không suy ra sản phẩm khác là hoàn toàn tương đương. |
| Kịch bản chính | 1. Người dùng chọn xem lịch sử của một mặt hàng trong kết quả tra cứu.<br>2. Hệ thống giữ từ khóa/bộ lọc và xác định các dòng phù hợp được phép xem theo Q-11.<br>3. Hệ thống sắp lịch sử theo ngày mua, xác định lần mua gần nhất trong phạm vi đang hiển thị.<br>4. Hệ thống trình bày từng lần mua với tên gốc, ngày, nơi, đơn giá, số lượng/thành tiền và ID hóa đơn nguồn.<br>5. Người dùng so sánh các lần mua hoặc chọn một lần mua cụ thể.<br>6. Hệ thống mở hóa đơn gốc theo UC-11 sau khi kiểm tra quyền, làm rõ dòng đã chọn.<br>7. Người dùng trở về lịch sử/tra cứu; Use Case hoàn thành mà không làm thay đổi hóa đơn. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Chỉ có một lần mua: hiển thị lần duy nhất, không tính xu hướng hoặc giá trước không tồn tại.<br>3a [bước 3] Nhiều hóa đơn cùng ngày: hiển thị các bản ghi cùng ngày, không khẳng định thứ tự giờ khi nguồn không có giờ mua.<br>4a [bước 4] Thiếu nơi/khác đơn vị hoặc hàng chỉ gần giống: ghi rõ dữ liệu thiếu và để người dùng phân biệt, không quy đổi tự động chưa chốt.<br>6a [bước 6] Hóa đơn không còn truy cập được: báo không mở được nguồn, không hiển thị cache nhạy cảm ngoài quyền.<br>7a [bước 7] Không có dòng sau khi lọc lại: trả trạng thái rỗng và giữ điều kiện để người dùng sửa.<br>4b [bước 4] Nhiều lần mua cùng ngày ở các cửa hàng khác nhau: giữ thành các lần mua nguồn riêng, hiển thị nơi mua và đơn vị nếu có; không gộp chỉ vì tên đã chuẩn hóa giống nhau. |
| Ràng buộc phi chức năng | NFR-002, NFR-009, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U011. Đối chiếu tên/đơn vị/nơi mua và các lần cùng ngày; tránh gộp sai sản phẩm.

<a id="uc-14"></a>

#### 4.2.14. UC-14 – Xem thống kê chi tiêu cá nhân

FR: FR-021. NFR: NFR-002, NFR-006, NFR-011. Prototype V1: UI-11. Ảnh V2: FG-37 / S28.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-14 |
| Tên Use Case | Xem thống kê chi tiêu cá nhân |
| Tóm tắt | Tổng hợp chi tiêu cá nhân theo tháng/phân loại; A-06 đề xuất lấy phần thụ hưởng đã xác nhận, cần nhóm phê duyệt. |
| Tác nhân | Người dùng khách hoặc đã đăng nhập |
| Điều kiện tiên quyết | Có dữ liệu hợp lệ của chính người dùng; cách tính phần chi được chốt theo A-06. |
| Kết quả | Tổng theo tháng và phân loại đối chiếu được với dữ liệu nguồn, không đếm trùng phần ứng trả và phần hưởng. |
| Kịch bản chính | 1. Người dùng mở thống kê cá nhân và chọn tháng cần xem.<br>2. Hệ thống xác định ngày mua thuộc tháng và các hóa đơn/phần hưởng đã hợp lệ theo cách tính A-06.<br>3. Hệ thống cộng phần chi của người dùng theo phân loại và tính tổng tháng; không cộng toàn bộ hóa đơn ứng hộ vào phần dùng cá nhân.<br>4. Hệ thống trình bày tổng, các nhóm phân loại và cách tính đang áp dụng; thể hiện chưa phân loại thành nhóm riêng nếu có.<br>5. Người dùng chọn một phân loại để xem các hóa đơn/dòng đóng góp vào tổng đó.<br>6. Hệ thống trả danh sách nguồn được phép xem và cho mở chi tiết UC-11.<br>7. Người dùng đổi tháng hoặc quay lại; các tổng được tính lại theo cùng quy tắc. Use Case hoàn thành. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Kỳ không có hóa đơn/phần hợp lệ: hiển thị trạng thái chưa có dữ liệu. Nếu tập nguồn có dữ liệu nhưng phần sử dụng của người dùng bằng 0, hiển thị 0 VND và giải thích phạm vi; không đánh đồng hai tình huống.<br>3a [bước 3] Có đề nghị thụ hưởng chưa duyệt: loại khỏi phần hợp lệ hoặc hiển thị tách rõ theo Q-05, không cộng như đã chốt.<br>3b [bước 3] Người dùng là người trả nhưng tự hưởng một phần: tổng phần hưởng và tổng ứng trả nếu hiện phải có nhãn riêng, không cộng hai lần.<br>4a [bước 4] Mất mạng/có cache cũ: nêu phạm vi cập nhật và yêu cầu làm mới trước đối chiếu số liệu tài khoản.<br>6a [bước 6] Nguồn thay đổi hoặc quyền mất: lấy trạng thái mới và tính lại, không giữ tổng cũ rồi hiện nguồn khác.<br>4b [bước 4] Đổi kỳ: cập nhật tổng, phân loại và danh sách nguồn theo cùng một bộ điều kiện; không giữ biểu đồ kỳ cũ cạnh số tổng kỳ mới. |
| Ràng buộc phi chức năng | NFR-002, NFR-006, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U011. Sửa V1 đánh đồng không dữ liệu với 0: trạng thái trống khác tập có dữ liệu và phần dùng bằng 0. Cơ sở cộng vẫn A-06.

Thiết kế liên quan chưa được duyệt: EX-07. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-15"></a>

#### 4.2.15. UC-15 – Tạo nhóm chi tiêu

FR: FR-022. NFR: NFR-001, NFR-002, NFR-007, NFR-011. Prototype V1: UI-12. Ảnh V2: FG-33 / S05.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-15 |
| Tên Use Case | Tạo nhóm chi tiêu |
| Tóm tắt | Tạo bối cảnh cho chuyến đi/nhà chung; nhóm hỗ trợ cộng tác nhưng không bắt buộc cho chức năng cá nhân. |
| Tác nhân | Người dùng đã đăng nhập |
| Điều kiện tiên quyết | JWT hợp lệ; thiết bị kết nối backend. |
| Kết quả | Một nhóm mới gắn người tạo được lưu; chưa tự thêm hóa đơn cá nhân vào nhóm. |
| Kịch bản chính | 1. Người dùng mở danh sách nhóm và chọn tạo nhóm.<br>2. Hệ thống mở biểu mẫu tên và mô tả bối cảnh nếu có.<br>3. Người dùng nhập tên, kiểm tra và yêu cầu tạo.<br>4. Hệ thống xác thực phiên, kiểm tra tên không rỗng và dữ liệu hợp lệ.<br>5. Backend tạo ID nhóm duy nhất, gắn người tạo vào danh sách thành viên theo A-10.<br>6. Hệ thống hiển thị nhóm mới với danh sách thành viên và hóa đơn đang rỗng.<br>7. Người dùng chọn thêm thành viên UC-16 hoặc quay về danh sách; Use Case kết thúc sau khi nhóm được tạo thành công. |
| Kịch bản phụ và ngoại lệ | 1a [bước 1] Đang ở khách: yêu cầu đăng ký/đăng nhập; cho hủy về chế độ khách, không tự upload dữ liệu.<br>4a [bước 4] Tên rỗng/sai dữ liệu: báo lỗi và quay lại nhập, không tạo nhóm tên trống.<br>5a [bước 5] Nhấn tạo lặp/mất phản hồi: tra kết quả yêu cầu theo NFR-007 đề xuất, không tạo hai nhóm vì retry.<br>6a [bước 6] Người dùng chưa thêm ai: nhóm vẫn có người tạo; không chia mọi hóa đơn cá nhân vào nhóm mặc định.<br>7a [bước 7] Hủy biểu mẫu trước khi tạo: không sinh nhóm hay thông báo. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-007, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U006. Giữ mục tiêu tạo nhóm độc lập; vòng đời lời mời/rời/lưu trữ không được tự chốt.

Thiết kế liên quan chưa được duyệt: EX-03. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-16"></a>

#### 4.2.16. UC-16 – Xem và thêm thành viên nhóm

FR: FR-023. NFR: NFR-001, NFR-002, NFR-007. Prototype V1: UI-12. Ảnh V2: FG-34 / S17.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-16 |
| Tên Use Case | Xem và thêm thành viên nhóm |
| Tóm tắt | Xem thành viên và thêm người liên quan. Cơ chế mời/chấp nhận, xóa/rời nhóm chưa được chốt, không coi đã hoàn thành đặc tả đó. |
| Tác nhân | Thành viên nhóm; người tạo/quản lý nhóm theo A-10 khi thêm người |
| Điều kiện tiên quyết | Nhóm tồn tại, người dùng có phiên và quyền xem; quyền thêm theo Q-07. |
| Kết quả | Danh sách phản ánh thành viên hợp lệ; thêm một tài khoản không tự phân bổ hóa đơn cũ cho họ. |
| Kịch bản chính | 1. Người dùng mở nhóm và chọn danh sách thành viên.<br>2. Backend kiểm tra tư cách thành viên và trả danh sách có quyền xem.<br>3. Người có quyền thêm chọn thêm thành viên và nhập định danh tài khoản theo A-02/A-10.<br>4. Hệ thống tra đúng tài khoản, hiển thị thông tin tối thiểu để người thao tác xác nhận người cần thêm.<br>5. Người quản lý xác nhận thêm; backend kiểm tra lại quyền, tài khoản tồn tại và chưa là thành viên.<br>6. Backend ghi tư cách thành viên một lần và trả danh sách cập nhật; phạm vi lịch sử cho người mới phải theo Q-07/Q-12.<br>7. Hệ thống hiển thị kết quả và giữ nguyên phân bổ hóa đơn trước đó. Use Case hoàn thành. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Không còn thành viên/không có quyền: từ chối xem hoặc thêm và đóng thao tác ghi.<br>4a [bước 4] Không tìm thấy hoặc định danh không rõ: yêu cầu kiểm tra, không tạo tài khoản hộ người khác.<br>5a [bước 5] Đã là thành viên: thông báo đã tồn tại, không nhân bản tư cách thành viên.<br>5b [bước 5] Người dùng hủy: không thay danh sách và không sinh phân bổ mới.<br>6a [bước 6] Nhóm chọn cơ chế lời mời/chấp nhận: bổ sung trạng thái chờ trước khi cấp quyền; đây là quyết định Q-07 cần nhóm xác nhận.<br>7a [bước 7] Yêu cầu xóa/rời nhóm: không tự xóa lịch sử/nợ; cần quy tắc xử lý dữ liệu cũ theo Q-07 trước triển khai.<br>4b [bước 4] Định danh/tên trùng: trình bày thông tin phân biệt tối thiểu để chọn đúng tài khoản; giao diện lời mời, thu hồi lời mời, bàn giao, rời và lưu trữ nhóm thuộc EX-03, chưa áp dụng như chính sách chính thức. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-007. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U006. Bổ sung kiểm tra quyền hiện tại và dữ liệu cũ; tách thiết kế lời mời/bàn giao/rời/lưu trữ vào EX-03.

Thiết kế liên quan chưa được duyệt: EX-03. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-17"></a>

#### 4.2.17. UC-17 – Xem hóa đơn trong nhóm

FR: FR-015, FR-024. NFR: NFR-001, NFR-002, NFR-011. Prototype V1: UI-12, UI-08. Ảnh V2: FG-33 / S05, FG-34 / S17.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-17 |
| Tên Use Case | Xem hóa đơn trong nhóm |
| Tóm tắt | Tiếp cận các hóa đơn cùng bối cảnh và chọn nhận phần/xem nợ theo quyền, không lộ hóa đơn cá nhân chưa chia sẻ. |
| Tác nhân | Thành viên nhóm đã đăng nhập |
| Điều kiện tiên quyết | Thành viên có quyền vào nhóm và phạm vi hóa đơn chia sẻ theo A-07. |
| Kết quả | Chỉ hóa đơn của nhóm được phép xem được hiển thị với trạng thái hiện hành. |
| Kịch bản chính | 1. Thành viên chọn một nhóm trong danh sách nhóm của mình.<br>2. Hệ thống kiểm tra quyền nhóm và tải danh sách hóa đơn đã gửi/gắn vào nhóm.<br>3. Hệ thống hiển thị chủ, ngày/nơi mua, tổng và trạng thái rà soát/xác nhận cùng trạng thái đề nghị liên quan.<br>4. Thành viên chọn một hóa đơn.<br>5. Hệ thống kiểm tra quyền hiện hành và hiển thị chi tiết theo UC-11, phân biệt phần đã duyệt và đang đề nghị.<br>6. Thành viên chọn nhận phần UC-19 nếu có thể, hoặc xem phần đã duyệt và công nợ UC-21.<br>7. Hệ thống điều hướng tới tác vụ hợp lệ và không thay dữ liệu do thao tác chỉ xem. Use Case hoàn thành. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Nhóm chưa có hóa đơn: hiển thị rỗng, cho chủ gửi hóa đơn; không gom hóa đơn cá nhân một cách tự động.<br>3a [bước 3] Hóa đơn chưa chính thức: ghi rõ đang rà soát, không dùng nút tất toán cho hóa đơn đó.<br>5a [bước 5] Thành viên bị thu hồi quyền: từ chối mở và yêu cầu làm mới danh sách, không để deep link vượt quyền.<br>6a [bước 6] Muốn sửa phần của người khác: không cấp quyền; chỉ đề nghị phần của chính mình hoặc chủ duyệt.<br>7a [bước 7] Lỗi mạng: cho thử tải lại, không coi danh sách cache là bằng chứng trạng thái mới nhất.<br>6b [bước 6] Mở hóa đơn từ trang nhóm, danh sách hoặc thông báo: đều truy lại cùng nguồn và cùng quyền hiện hành, không cho đường điều hướng khác vượt giới hạn xem. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-011. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U006. Gắn trang nhóm Figma với quyền đọc nguồn; không biến thành viên mới thành người hưởng hóa đơn cũ.

Thiết kế liên quan chưa được duyệt: EX-03. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-18"></a>

#### 4.2.18. UC-18 – Gửi hóa đơn vào nhóm để nhận phần

FR: FR-025. NFR: NFR-001, NFR-002, NFR-007, NFR-015. Prototype V1: UI-08, UI-12. Ảnh V2: FG-11 / S07, FG-34 / S17.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-18 |
| Tên Use Case | Gửi hóa đơn vào nhóm để nhận phần |
| Tóm tắt | Thu thập người hưởng khi chủ không nhớ đầy đủ; không bắt người dùng tạo hóa đơn ngay trong nhóm. |
| Tác nhân | Chủ hóa đơn đã đăng nhập và là thành viên nhóm đích |
| Điều kiện tiên quyết | Có hóa đơn thuộc quyền chủ, nhóm đích hợp lệ. Thời điểm gửi theo A-09; hóa đơn đã vào phiếu tuân theo Q-03. |
| Kết quả | Hóa đơn được chia sẻ vào nhóm đã chọn và yêu cầu nhận phần được tạo; không tự duyệt hoặc tự sinh nợ từ phần chưa rõ. |
| Kịch bản chính | 1. Chủ mở hóa đơn đã tạo trong phạm vi cá nhân và chọn gửi vào nhóm.<br>2. Hệ thống kiểm tra quyền chủ, trạng thái hóa đơn và tải các nhóm mà chủ đang tham gia.<br>3. Chủ chọn nhóm đích, xem trước dữ liệu sẽ chia sẻ và các dòng cần nhận phần.<br>4. Hệ thống trình bày cảnh báo phạm vi chia sẻ theo A-07/A-09 để chủ kiểm tra.<br>5. Chủ xác nhận gửi; backend kiểm tra lại quyền nhóm, phiên bản hóa đơn và điều kiện chia sẻ.<br>6. Hệ thống liên kết hóa đơn với nhóm, tạo yêu cầu nhận phần và thông báo cho thành viên theo UC-28.<br>7. Thành viên thấy hóa đơn qua UC-17 và có thể gửi đề nghị UC-19; chủ theo dõi để duyệt UC-20.<br>8. Hệ thống giữ vai trò chủ và các phần đã được xác định; chỉ dữ liệu được chủ xác nhận/duyệt mới đủ căn cứ tính nợ. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Chưa có nhóm: cho tạo nhóm UC-15 hoặc quay lại gán trực tiếp, không chặn hóa đơn cá nhân.<br>3a [bước 3] Người dùng hủy: không chia sẻ dữ liệu hay gửi thông báo.<br>5a [bước 5] Không còn thành viên nhóm hoặc không phải chủ: từ chối gửi kể cả gọi API trực tiếp.<br>5b [bước 5] Hóa đơn đã xác nhận/có phiếu và yêu cầu sửa phân bổ: không âm thầm áp dụng; cần Q-03/Q-05 trước khi tiếp tục.<br>6a [bước 6] Gửi lại vào cùng nhóm: không nhân bản liên kết/yêu cầu theo NFR-007 đề xuất; cho xem yêu cầu hiện hành.<br>6b [bước 6] Lỗi FCM: liên kết đã lưu vẫn có hiệu lực, người dùng mở nhóm để xem; không gửi lại bằng cách tạo hóa đơn mới.<br>5c [bước 5] Một người nhận yêu cầu vừa mất tư cách thành viên: không phát quyền từ yêu cầu cũ; báo chủ rà lại danh sách. Cách giữ lịch sử sau rời nhóm còn Q-07/Q-12. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-007, NFR-015. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U005. Bổ sung kiểm tra người nhận yêu cầu và phạm vi chia sẻ; chia sẻ nhóm khác link công khai.

Thiết kế liên quan chưa được duyệt: EX-08. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-19"></a>

#### 4.2.19. UC-19 – Đề nghị nhận phần thụ hưởng

FR: FR-026. NFR: NFR-001, NFR-002, NFR-006, NFR-007. Prototype V1: UI-13. Ảnh V2: FG-21 / S14, FG-22 / S14-SENT.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-19 |
| Tên Use Case | Đề nghị nhận phần thụ hưởng |
| Tóm tắt | Thành viên tự xác định những dòng mình dùng và gửi chủ hóa đơn kiểm tra; mỗi dòng có thể có nhiều người hưởng. |
| Tác nhân | Thành viên nhóm nhận phần của chính mình |
| Điều kiện tiên quyết | Hóa đơn đã chia sẻ cho nhóm, có thể nhận phần theo A-09; người dùng là thành viên có quyền. |
| Kết quả | Đề nghị ghi nhận ở trạng thái chờ chủ duyệt, chưa phải phân bổ có hiệu lực. |
| Kịch bản chính | 1. Thành viên mở yêu cầu nhận phần từ nhóm hoặc thông báo.<br>2. Hệ thống kiểm tra quyền, tải dòng hàng và trạng thái đề nghị hiện hành của người đó.<br>3. Thành viên chọn các dòng mình thụ hưởng; thấy nếu dòng đã có người hưởng khác, không coi đó là cấm dùng chung.<br>4. Hệ thống hiển thị lựa chọn cùng phần tiền dự kiến theo A-01 và ghi rõ cần chủ duyệt.<br>5. Thành viên kiểm tra, chọn gửi đề nghị.<br>6. Backend kiểm tra quyền, phiên bản dòng và trạng thái còn nhận đề nghị; lưu đề nghị gắn đúng người gửi.<br>7. Hệ thống hiển thị chờ duyệt và thông báo chủ theo UC-28; công nợ chưa dùng phần đề nghị này.<br>8. Thành viên xem lại kết quả tại hóa đơn khi chủ xử lý UC-20. Use Case hoàn thành ở bước gửi thành công. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Đã mất quyền hoặc hóa đơn không ở nhóm: từ chối truy cập và không lộ dòng qua thông báo cũ.<br>3a [bước 3] Không chọn dòng: không tự tạo đề nghị rỗng. Quân đề xuất nút báo “Không dùng món nào” để phân biệt chưa phản hồi; đây là phương án Q-05 cần duyệt. Nếu được chọn, lưu phản hồi riêng chờ chủ xử lý, không tạo dòng 0 giả hoặc tự chốt hóa đơn.<br>4a [bước 4] Nhiều người cùng nhận một dòng: tạo các đề nghị riêng cho chủ rà soát, không tự chốt chia đều vào sổ nợ.<br>5a [bước 5] Hủy: không lưu hoặc thay đổi phân bổ chính thức.<br>6a [bước 6] Đã gửi cùng lựa chọn: trả đề nghị hiện có; thay/rút đề nghị sau gửi cần chính sách nhóm chốt, không âm thầm ghi đè đề nghị đã duyệt.<br>6b [bước 6] Chủ đã xác nhận/khóa hoặc dòng thay đổi: từ chối bản cũ, yêu cầu tải lại; không cập nhật phần hưởng của phiếu đã lập. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-006, NFR-007. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U005. Phân biệt chưa phản hồi và phản hồi không dùng món theo đề xuất Q-05; không tự ghi phần hưởng 0 hay chốt thay chủ.

<a id="uc-20"></a>

#### 4.2.20. UC-20 – Duyệt đề nghị thụ hưởng

FR: FR-027. NFR: NFR-001, NFR-002, NFR-006, NFR-007, NFR-015. Prototype V1: UI-14. Ảnh V2: FG-23 / S15, FG-24 / S15-APPROVED.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-20 |
| Tên Use Case | Duyệt đề nghị thụ hưởng |
| Tóm tắt | Chủ đối chiếu các thành viên nhận phần, xử lý dòng dùng chung và bảo toàn tổng trước khi làm căn cứ công nợ. |
| Tác nhân | Chủ hóa đơn |
| Điều kiện tiên quyết | Có đề nghị chờ xử lý trên hóa đơn thuộc quyền chủ, phiên bản phân bổ được phép thay đổi theo Q-03/A-09. |
| Kết quả | Đề nghị có kết quả duyệt/từ chối; chỉ phần được chấp thuận được đưa vào bản phân bổ để chủ xác nhận hoặc dùng theo chính sách đã chốt. |
| Kịch bản chính | 1. Chủ mở danh sách đề nghị của hóa đơn từ nhóm/thông báo.<br>2. Hệ thống kiểm tra vai trò chủ và tải đề nghị theo từng dòng, người gửi, trạng thái và phiên bản hiện hành.<br>3. Chủ đối chiếu người nhận phần với các dòng hàng, xem những dòng có nhiều đề nghị hoặc chưa có ai nhận.<br>4. Chủ chọn chấp thuận hoặc từ chối từng đề nghị theo dữ liệu thực tế.<br>5. Hệ thống xem trước phân bổ sau lựa chọn, chỉ rõ tổng mỗi dòng và phần chưa giải quyết, không làm mất phần người hưởng đã được duyệt.<br>6. Chủ xác nhận kết quả xử lý; backend kiểm tra lại quyền/phiên bản và ghi kết quả nguyên tử theo A-04/A-05.<br>7. Hệ thống cập nhật trạng thái đề nghị và bản phân bổ được chấp thuận, tạo thông báo cho người liên quan.<br>8. Chủ kiểm tra phần còn thiếu và thực hiện UC-10 khi đủ điều kiện; hóa đơn chưa xác nhận vẫn chưa được đưa vào tất toán. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Người không phải chủ: từ chối duyệt; quyền thành viên nhóm không thay thế quyền chủ hóa đơn.<br>3a [bước 3] Nhiều người cùng hưởng: cho duyệt nhiều người nếu đúng, tính lại tổng theo A-01; không loại người khác chỉ vì đã có người nhận.<br>5a [bước 5] Tổng sai hoặc dòng còn chưa xác định: không chốt phần đó, yêu cầu điều chỉnh; dòng chờ không được coi là nợ hợp lệ.<br>6a [bước 6] Đề nghị vừa được xử lý ở thiết bị khác: báo trạng thái hiện hành, không ghi hai quyết định trái nhau; chủ tải lại.<br>6b [bước 6] Hóa đơn đã vào phiếu hoặc phân bổ đã khóa: dừng thay đổi, áp dụng quyết định Q-03 trước khi sửa; không tính lại nợ đã báo trả.<br>7a [bước 7] Từ chối: đề nghị được ghi kết quả từ chối, phần đó không trở thành phân bổ có hiệu lực; xử lý đề nghị lại theo chính sách cần chốt.<br>8a [bước 8] Chủ hủy trước khi lưu quyết định: các lựa chọn chưa gửi không thay trạng thái trên máy chủ.<br>6c [bước 6] Thành viên đã gửi phiên bản mới trong lúc chủ đang xem: hiển thị bản mới và yêu cầu đối chiếu lại trước quyết định; phần chưa phản hồi vẫn khác phần đã gửi/chờ duyệt. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-006, NFR-007, NFR-015. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U005. Giữ người chưa phản hồi khác đề nghị đã gửi; bản đề nghị mới phải rà lại trước duyệt.

Thiết kế liên quan chưa được duyệt: EX-05. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-21"></a>

#### 4.2.21. UC-21 – Xem tổng hợp công nợ

FR: FR-012, FR-028, FR-033. NFR: NFR-002, NFR-006, NFR-007, NFR-012. Prototype V1: UI-15. Ảnh V2: FG-11 / S07, FG-25 / S21, FG-37 / S28.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-21 |
| Tên Use Case | Xem tổng hợp công nợ |
| Tóm tắt | Từ thành tiền và phần hưởng, xác định ai phải hoàn lại cho người trả; hỗ trợ đối chiếu trước khi lập phiếu tất toán. |
| Tác nhân | Người dùng đã đăng nhập có liên quan; khách chỉ tính cục bộ theo A-08 |
| Điều kiện tiên quyết | Có hóa đơn xác nhận và phân bổ được duyệt/hợp lệ; người dùng được phép xem phạm vi đang chọn. |
| Kết quả | Hiển thị khoản phải trả/phải nhận có hóa đơn nguồn; việc xem không tạo phiếu hoặc chuyển tiền. |
| Kịch bản chính | 1. Người dùng mở công nợ và chọn phạm vi cá nhân, cặp người hoặc nhóm được phép xem.<br>2. Hệ thống xác định các hóa đơn xác nhận/phần hưởng hợp lệ trong phạm vi; tách bản chưa xác nhận hoặc đang tranh chấp theo Q-03/Q-05.<br>3. Hệ thống tính tiền từng dòng, lấy phần mỗi người hưởng; phần người trả tự hưởng không sinh khoản tự nợ.<br>4. Hệ thống tổng hợp khoản phải trả/phải nhận và đối chiếu các khoản đã xác nhận nhận để tránh tính lại theo A-05.<br>5. Hệ thống hiển thị các bên, số tiền, trạng thái, hóa đơn/dòng nguồn và phần đang nằm trong phiếu theo A-04.<br>6. Người dùng mở nguồn hoặc thay đổi phạm vi để kiểm tra.<br>7. Người dùng chọn lập tất toán theo UC-22/23 nếu có khoản phù hợp; hệ thống chỉ điều hướng, chưa tự phát hành phiếu. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Chỉ có dữ liệu chưa xác nhận/chờ duyệt: hiện chưa có nợ đủ điều kiện, cho xem việc cần hoàn thiện.<br>3a [bước 3] Dòng dùng chung hoặc dư VND: áp dụng A-01 sau khi phê duyệt, kiểm tra tổng phần bằng tổng dòng trước khi cộng.<br>4a [bước 4] Chỉ có phần người trả tự hưởng hoặc các khoản bù hết: hiện số dư 0 và không tạo khoản chuyển 0.<br>4b [bước 4] Đã báo trả nhưng chưa xác nhận nhận: hiển thị đang chờ, không coi đã trả xong và không phát hành thêm khoản chuyển trùng theo A-05.<br>5a [bước 5] Không còn quyền xem nguồn: từ chối phạm vi đó và tính lại theo dữ liệu được phép, không lộ chi tiết qua tổng hợp.<br>7a [bước 7] Khách muốn thông báo/tất toán cộng tác: yêu cầu tài khoản; kết quả chia cục bộ không tự thành phiếu máy chủ.<br>6a [bước 6] Đối chiếu cùng hóa đơn từ nhiều lối vào: ID nguồn, phần hưởng, người trả và trạng thái khoản phải nhất quán; báo chuyển chưa được người nhận xác nhận không được trừ như tiền đã nhận. |
| Ràng buộc phi chức năng | NFR-002, NFR-006, NFR-007, NFR-012. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U008. Tách tổng ứng/phần hưởng và các khoản đã nhận; không suy ra số dư từ lời báo chuyển.

Thiết kế liên quan chưa được duyệt: EX-05, EX-07. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-22"></a>

#### 4.2.22. UC-22 – Lập tất toán theo hóa đơn hoặc theo cặp

FR: FR-029, FR-030, FR-032, FR-033. NFR: NFR-001, NFR-002, NFR-006, NFR-007, NFR-012. Prototype V1: UI-16. Ảnh V2: FG-25 / S21.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-22 |
| Tên Use Case | Lập tất toán theo hóa đơn hoặc theo cặp |
| Tóm tắt | Chọn một/nhiều hóa đơn, xem nợ ròng theo người liên quan hoặc theo cặp và ghi nhận phiếu theo điều kiện được phê duyệt. |
| Tác nhân | Người dùng đã đăng nhập có quyền với hóa đơn; các bên liên quan khi cần đồng ý theo Q-02 |
| Điều kiện tiên quyết | Có hóa đơn xác nhận/phân bổ hợp lệ và chưa được sử dụng trùng trong phiếu đang hiệu lực; điều kiện đồng ý phải được nhóm chốt. |
| Kết quả | Có bản đề xuất hoặc phiếu hiệu lực tùy điều kiện đồng ý; các khoản chuyển truy được nguồn và chưa được coi là đã thanh toán. |
| Kịch bản chính | 1. Người dùng chọn tất toán theo hóa đơn hoặc cặp người từ màn hình công nợ.<br>2. Hệ thống liệt kê các hóa đơn đủ quyền/điều kiện và nêu trạng thái những hóa đơn không thể chọn.<br>3. Người dùng chọn một hoặc nhiều hóa đơn; với theo cặp, chọn hai người liên quan trong phạm vi đó.<br>4. Hệ thống tính phần phải trả/phải nhận từ nguồn, bù trừ theo cặp khi được yêu cầu, kiểm tra tổng và hiển thị phương án dự kiến.<br>5. Người dùng kiểm tra nguồn, số tiền, các bên và điều kiện đồng ý Q-02; chọn xác nhận đề xuất.<br>6. Hệ thống kiểm tra lại phiên bản nguồn, khoản đang trong phiếu và điều kiện đồng ý. Nếu điều kiện chưa được nhóm chốt/đáp ứng, chỉ giữ kết quả đề xuất, chưa phát hành phiếu hiệu lực.<br>7. Khi đủ điều kiện đã được phê duyệt, backend lưu phiếu và khoản chuyển nguyên tử theo A-04/A-05, đặt trạng thái chưa báo trả và thông báo người liên quan.<br>8. Hệ thống hiển thị ID, nguồn và trạng thái phiếu; người phải trả có thể xem thông tin nhận tiền UC-25 rồi báo đã trả UC-26 sau chuyển tiền bên ngoài. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Hóa đơn chưa xác nhận/đề nghị chưa duyệt: không đưa vào tiền tất toán; nêu cần chủ xử lý trước.<br>3a [bước 3] Không chọn hóa đơn hoặc cặp không có khoản liên quan: không cho lập phiếu rỗng, người dùng đổi phạm vi.<br>4a [bước 4] Bù trừ về 0: báo không cần khoản chuyển; không tạo khoản 0 hoặc tự chuyển.<br>5a [bước 5] Hủy: không có phiếu mới hoặc thông báo phải trả.<br>6a [bước 6] Nhóm chọn yêu cầu cả hai đồng ý: đề xuất phải chờ đủ đồng ý trước bước 7; trình tự từ chối/hết hạn cần bổ sung theo Q-02.<br>6b [bước 6] Nguồn thay đổi/đã vào phiếu ở thiết bị khác: từ chối phát hành trên dữ liệu cũ, tải và tính lại để người dùng kiểm tra.<br>7a [bước 7] Retry sau mất phản hồi: trả cùng kết quả theo định danh yêu cầu đề xuất NFR-007, không nhân đôi khoản phải trả.<br>8a [bước 8] Mở ngân hàng rồi quay lại: trạng thái vẫn chưa báo trả đến khi người dùng chủ động UC-26; không suy ra giao dịch thành công.<br>3b [bước 3] Chỉ tất toán một cặp trong tập có nhiều người: phương án chỉ xử lý nghĩa vụ hợp lệ của cặp; các khoản của người ngoài cặp vẫn mở, không đánh dấu cả hóa đơn đã hoàn tất toàn bộ. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-006, NFR-007, NFR-012. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U008. Giới hạn bù trừ theo tập/cặp đã chọn, người ngoài cặp vẫn mở; điều kiện phát hành Q-02 giữ nguyên.

Thiết kế liên quan chưa được duyệt: EX-05, EX-07. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-23"></a>

#### 4.2.23. UC-23 – Tối ưu tất toán theo nhóm

FR: FR-031, FR-032, FR-033. NFR: NFR-001, NFR-002, NFR-006, NFR-007, NFR-012. Prototype V1: UI-17. Ảnh V2: FG-25 / S21.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-23 |
| Tên Use Case | Tối ưu tất toán theo nhóm |
| Tóm tắt | Tổng hợp trên toàn nhóm để giảm các chuyển tiền vòng; tiêu chí giảm số lần chuyển không tự được nâng thành cam kết tối thiểu toàn cục. |
| Tác nhân | Thành viên nhóm đã đăng nhập có quyền lập đề xuất; người liên quan theo điều kiện đồng ý Q-02/Q-07 |
| Điều kiện tiên quyết | Có nhóm và tập hóa đơn hợp lệ đã xác định; không có phần đang dùng trùng trong phiếu hiệu lực; thuật toán/điều kiện phát hành được chốt. |
| Kết quả | Phương án bảo toàn số dư từng thành viên; có đề xuất hoặc phiếu nhóm hiệu lực khi đủ điều kiện, chưa có giao dịch ngân hàng. |
| Kịch bản chính | 1. Thành viên mở công nợ nhóm và chọn tối ưu tất toán.<br>2. Hệ thống kiểm tra quyền và hiển thị tập hóa đơn xác nhận/phân bổ hợp lệ cùng các phần bị loại và lý do.<br>3. Người dùng kiểm tra phạm vi, chọn các hóa đơn nhóm cần tất toán và yêu cầu tính phương án.<br>4. Hệ thống tính số dư ròng từng người: phần đã ứng trừ phần thụ hưởng hợp lệ; tổng số dư toàn tập bằng 0.<br>5. Hệ thống xây dựng khoản chuyển từ người số dư âm tới người số dư dương theo thuật toán đã chốt, không có tự chuyển/số tiền không dương.<br>6. Hệ thống kiểm tra bảo toàn số dư từng người, hiển thị phương án, số lần chuyển trước/sau, số tiền và nguồn để người dùng xem lại.<br>7. Người dùng xác nhận đề xuất; backend kiểm tra phiên bản nguồn và điều kiện đồng ý/quyền phát hành như UC-22. Chưa đủ thì chỉ giữ đề xuất, chưa có phiếu hiệu lực.<br>8. Khi đủ điều kiện đã chốt, hệ thống lưu snapshot phiếu nhóm và các khoản chuyển nguyên tử, thông báo các bên; người dùng theo dõi UC-26/27 để ghi nhận trả/nhận bên ngoài. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Nhóm chưa có hóa đơn đủ điều kiện: hiển thị rỗng và các việc cần hoàn thiện, không tối ưu phần chờ duyệt.<br>4a [bước 4] Tất cả số dư 0: báo không cần chuyển, không tạo phiếu gồm khoản 0.<br>4b [bước 4] Tổng số dư khác 0 do lỗi phân bổ/làm tròn: chặn phát hành, nêu nguồn cần kiểm tra; không sửa tiền tùy ý để ép cân bằng.<br>5a [bước 5] Thuật toán chưa chứng minh tối thiểu toàn cục: chỉ trình bày phương án giảm lần chuyển và kết quả kiểm chứng theo Q-16.<br>6a [bước 6] Nợ chéo A trả B, B trả C: có thể đề xuất A trả C dù không có hóa đơn trực tiếp A–C; phải giải thích nguồn và bảo toàn số dư, điều kiện đồng ý theo Q-02.<br>7a [bước 7] Hủy hoặc thiếu sự đồng ý/quyền: không phát hành phiếu hiệu lực và không thông báo nghĩa vụ như đã chốt.<br>7b [bước 7] Một hóa đơn đã vào phiếu khác/thay đổi đồng thời: từ chối snapshot cũ, tính lại và yêu cầu rà soát.<br>8a [bước 8] Gửi lặp/lỗi mạng: đối chiếu ID yêu cầu trước khi tạo mới, không nhân đôi khoản chuyển hay phần đã tất toán. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-006, NFR-007, NFR-012. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U008. Giữ phân tích số dư ròng/bảo toàn và giới hạn tối ưu toàn cục chi tiết hơn U008.

Thiết kế liên quan chưa được duyệt: EX-05. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-24"></a>

#### 4.2.24. UC-24 – Lưu thông tin nhận tiền

FR: FR-034. NFR: NFR-001, NFR-002, NFR-011, NFR-016. Prototype V1: UI-18. Ảnh V2: FG-38 / SETTINGS.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-24 |
| Tên Use Case | Lưu thông tin nhận tiền |
| Tóm tắt | Cung cấp thông tin để người phải trả tự chuyển bên ngoài; phạm vi chia sẻ theo A-07, không tạo ví hoặc liên kết chuyển tiền tự động. |
| Tác nhân | Người dùng đã đăng nhập trong vai trò người nhận tiền |
| Điều kiện tiên quyết | Có phiên hợp lệ và quyền sửa thông tin nhận tiền của chính mình. |
| Kết quả | Thông tin ngân hàng/số tài khoản/QR được lưu và mở lại đúng chủ; không xác minh được quyền sở hữu ngân hàng chỉ từ thao tác này. |
| Kịch bản chính | 1. Người dùng mở mục thông tin nhận tiền của mình.<br>2. Hệ thống xác thực, tải dữ liệu hiện có và chỉ cho chủ cập nhật.<br>3. Người dùng nhập/chỉnh ngân hàng, số tài khoản và chọn ảnh mã QR nếu có.<br>4. Hệ thống kiểm tra trường/định dạng ở mức dữ liệu, khả năng đọc ảnh; không khẳng định tài khoản ngân hàng đã được xác thực.<br>5. Người dùng xem lại đầy đủ thông tin và chọn lưu.<br>6. Backend kiểm tra quyền, lưu thông tin gắn đúng người dùng và trả kết quả.<br>7. Hệ thống mở lại dữ liệu vừa lưu để chủ kiểm tra; bên phải trả chỉ xem trong khoản liên quan theo UC-25/A-07. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Chưa có QR: cho lưu thông tin văn bản theo lựa chọn hỗ trợ; không sinh QR giả chứa thông tin chưa được kiểm tra.<br>4a [bước 4] Số tài khoản rỗng/sai định dạng hoặc ảnh lỗi: chỉ rõ trường và yêu cầu sửa, không ghi dữ liệu sai.<br>5a [bước 5] Hủy sửa: giữ phiên bản đã lưu, không thay thông tin người nhận đang được dùng.<br>6a [bước 6] Người khác gọi API sửa hộ: từ chối, không dựa vào ID do client gửi để cấp quyền.<br>7a [bước 7] Thay thông tin khi đang có khoản chuyển: chính sách snapshot hay lấy thông tin mới cần nhóm xác nhận; hiển thị thông tin hiện hành rõ ràng, không đổi số tiền/trạng thái khoản.<br>1a [bước 1] Vào từ Cá nhân → Cài đặt → Nhận tiền: mở đúng dữ liệu của chủ phiên. Các màn sửa hồ sơ, người quen và tùy chọn khác chưa trở thành FR mới chỉ vì có nút trên Figma (EX-10). |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-011, NFR-016. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U016. Bổ sung ngữ cảnh Cài đặt → Nhận tiền và hủy giữ bản cũ; hồ sơ/tuỳ chọn khác là EX-10.

Thiết kế liên quan chưa được duyệt: EX-10. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-25"></a>

#### 4.2.25. UC-25 – Xem thông tin nhận tiền và mở ngân hàng

FR: FR-035, FR-036. NFR: NFR-001, NFR-002, NFR-011, NFR-016. Prototype V1: UI-19. Ảnh V2: chưa có ảnh riêng.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-25 |
| Tên Use Case | Xem thông tin nhận tiền và mở ngân hàng |
| Tóm tắt | Hỗ trợ thao tác chuyển tiền tại ngân hàng bên ngoài, không giữ tiền, không gọi lệnh chuyển tiền thay người dùng. |
| Tác nhân | Người phải trả đã đăng nhập; ứng dụng ngân hàng bên ngoài là tác nhân hỗ trợ |
| Điều kiện tiên quyết | Khoản chuyển thuộc quyền của người xem; người nhận có thông tin được phép chia sẻ theo A-07. |
| Kết quả | Người dùng xem/sao chép hoặc được điều hướng ra ngoài; khoản chuyển chưa tự đổi sang đã trả/đã nhận. |
| Kịch bản chính | 1. Người phải trả mở một khoản chuyển trong phiếu hợp lệ.<br>2. Hệ thống kiểm tra quyền, lấy người nhận, số tiền, trạng thái và thông tin nhận tiền được chia sẻ.<br>3. Hệ thống hiển thị ngân hàng, số tài khoản, mã QR nếu có và nhắc chuyển tiền diễn ra ngoài ExMa.<br>4. Người dùng chọn sao chép trường cần thiết hoặc xem QR để dùng tại ngân hàng.<br>5. Nếu chọn mở ngân hàng, hệ thống kiểm tra ứng dụng/đường dẫn được thiết bị hỗ trợ và yêu cầu Android điều hướng.<br>6. Người dùng tự kiểm tra thông tin và thao tác tại ứng dụng ngân hàng; ExMa không kiểm soát kết quả giao dịch đó.<br>7. Khi quay lại, ExMa tải trạng thái khoản chuyển hiện hành và cho người phải trả tự chọn báo đã trả UC-26. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Người xem không phải bên liên quan hoặc khoản không tồn tại: từ chối hiển thị thông tin nhạy cảm.<br>3a [bước 3] Người nhận chưa lưu thông tin: báo chưa có; không tạo ngân hàng/QR mặc định, cho quay lại khoản chuyển.<br>4a [bước 4] Người dùng chỉ sao chép/xem QR rồi hủy: trạng thái tài chính không đổi.<br>5a [bước 5] Không có ứng dụng hỗ trợ/deep link thất bại: giữ màn hình thông tin để sao chép thủ công, không báo đã chuyển.<br>6a [bước 6] Giao dịch bên ngoài thất bại/hủy: ExMa vẫn chưa báo trả; không suy từ việc rời ứng dụng thành công ngân hàng.<br>7a [bước 7] Khoản đã được xác nhận nhận ở thiết bị khác: lấy trạng thái mới, không cho báo trả trùng. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-011, NFR-016. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U009. Giữ fallback QR/deep link và ranh giới không chuyển tiền; chưa có ảnh riêng thông tin ngân hàng.

<a id="uc-26"></a>

#### 4.2.26. UC-26 – Báo đã trả tiền

FR: FR-037, FR-039. NFR: NFR-001, NFR-002, NFR-007, NFR-015. Prototype V1: UI-19. Ảnh V2: FG-26 / S22-WAIT.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-26 |
| Tên Use Case | Báo đã trả tiền |
| Tóm tắt | Ghi nhận tuyên bố đã trả của bên nợ, duy trì bước kiểm soát độc lập bởi người nhận. |
| Tác nhân | Người phải trả của khoản chuyển |
| Điều kiện tiên quyết | Khoản chuyển hợp lệ, đúng người phải trả và chưa hoàn tất; người dùng tự xác định đã chuyển tiền ngoài ứng dụng. |
| Kết quả | Khoản ở trạng thái đã báo trả/chờ người nhận xác nhận theo A-05; chưa được coi đã nhận hoặc có chứng thực ngân hàng. |
| Kịch bản chính | 1. Người phải trả mở khoản chuyển sau khi thực hiện giao dịch ngoài ExMa.<br>2. Hệ thống tải trạng thái hiện hành và hiển thị người nhận, số tiền, phiếu/nguồn.<br>3. Người dùng chọn báo đã trả.<br>4. Hệ thống yêu cầu người dùng kiểm tra lại khoản và giải thích thao tác là báo cáo của người dùng, đang chờ bên nhận xác nhận.<br>5. Người dùng xác nhận báo đã trả cho toàn bộ khoản theo A-05.<br>6. Backend kiểm tra đúng bên phải trả, trạng thái và phiên bản; cập nhật sang chờ xác nhận nhận một lần.<br>7. Hệ thống hiển thị trạng thái mới cho các bên và thông báo người nhận qua UC-28.<br>8. Người dùng có thể xem lại nhưng không tự xác nhận đã nhận; khoản chỉ hoàn tất qua UC-27. |
| Kịch bản phụ và ngoại lệ | 2a [bước 2] Khoản đã xác nhận nhận: hiển thị hoàn tất, không ghi thêm lần trả hoặc giảm nợ lần nữa.<br>4a [bước 4] Người dùng hủy: trạng thái giữ nguyên chưa báo trả.<br>5a [bước 5] Trả một phần/khác số tiền hoặc báo nhầm: chưa có quy tắc chính thức; giữ ngoài luồng xác nhận toàn khoản và nêu Q-10 cần chốt, không tự sửa số tiền phiếu.<br>6a [bước 6] Người không phải bên nợ gọi API: từ chối dù là thành viên nhóm/chủ hóa đơn khác.<br>6b [bước 6] Nhấn lặp hoặc mất phản hồi: trả cùng trạng thái chờ nhận, không tạo thêm bản ghi trả tiền.<br>7a [bước 7] Người nhận chưa nhận tiền/lỗi FCM: khoản vẫn chờ; không có timeout tự chuyển sang hoàn tất.<br>5b [bước 5] Nguồn/số dư đổi trong lúc người dùng chuyển bên ngoài: yêu cầu đối chiếu trạng thái mới và thông tin khoản trước khi báo; không gán lời báo cũ vào một khoản khác. Rút báo theo thiết kế Quân là EX-06 chờ Q-10. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-007, NFR-015. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U009. Làm rõ báo chuyển không giảm nợ, thông tin chưa rõ thì tải trạng thái; rút báo là EX-06.

Thiết kế liên quan chưa được duyệt: EX-06. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-27"></a>

#### 4.2.27. UC-27 – Xác nhận đã nhận tiền

FR: FR-038, FR-039. NFR: NFR-001, NFR-002, NFR-006, NFR-007, NFR-015. Prototype V1: UI-19. Ảnh V2: FG-27 / S23.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-27 |
| Tên Use Case | Xác nhận đã nhận tiền |
| Tóm tắt | Người nhận kiểm tra giao dịch ngoài ExMa trước khi hoàn tất khoản. Đây là ghi nhận của người dùng, không phải xác thực của ngân hàng. |
| Tác nhân | Người nhận của khoản chuyển |
| Điều kiện tiên quyết | Người dùng là đúng bên nhận; khoản đang chờ xác nhận theo A-05; đã tự đối chiếu tiền nhận bên ngoài. |
| Kết quả | Khoản chuyển được ghi nhận đã xác nhận nhận một lần; số tổng hợp phản ánh phần đã hoàn tất theo chính sách đã chốt. |
| Kịch bản chính | 1. Người nhận mở thông báo báo trả hoặc danh sách khoản chờ nhận.<br>2. Hệ thống kiểm tra danh tính và lấy khoản chuyển cùng người trả, số tiền, nguồn và trạng thái.<br>3. Người nhận tự đối chiếu tiền thực nhận trong tài khoản/ngoài ứng dụng.<br>4. Người nhận chọn xác nhận đã nhận toàn bộ khoản theo A-05; hệ thống cho xem lại bên trả, số tiền và khoản sẽ cập nhật. Nhận một phần không nằm trong bước chính này, xem EX-06 chờ Q-10.<br>5. Người nhận xác nhận hoàn tất.<br>6. Backend kiểm tra vai trò, trạng thái và phiên bản; ghi xác nhận nhận nguyên tử, không ghi nhận lại khoản đã hoàn tất.<br>7. Hệ thống hiển thị đã xác nhận nhận cho hai bên, cập nhật tổng hợp khoản chưa hoàn tất và thông báo người trả.<br>8. Người dùng xem lại phiếu; phiếu chỉ hiển thị hoàn tất toàn bộ khi mọi khoản cần thiết đã xác nhận theo A-05. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Chưa thấy tiền/số tiền không khớp: người nhận không xác nhận; giữ chờ nhận và nêu xử lý sai số/tranh chấp theo Q-10.<br>4a [bước 4] Người dùng hủy: không đổi trạng thái hoặc số tổng hợp.<br>6a [bước 6] Không phải người nhận: từ chối tại backend; bên trả không tự hoàn tất khoản.<br>6b [bước 6] Khoản chưa được báo trả: thứ tự thay thế cần Q-10; luồng bản thảo yêu cầu báo trả trước, không tự coi đó là quy tắc đã chốt.<br>6c [bước 6] Thao tác lặp/đã nhận ở thiết bị khác: trả trạng thái hiện hành, không giảm nợ hai lần.<br>7a [bước 7] Lỗi thông báo: xác nhận đã lưu vẫn có hiệu lực; không tạo khoản xác nhận mới khi retry thông báo.<br>3b [bước 3] Chọn “Chưa thấy tiền”: kết thúc lần đối chiếu với trạng thái chờ và công nợ giữ nguyên; không tạo bản ghi đã nhận.<br>6d [bước 6] Số dư hoặc lần ghi nhận vừa đổi: dừng ghi trên bản cũ, tải lại khoản và yêu cầu người nhận đối chiếu trước khi thử tiếp. Hai giao dịch ngoài ExMa có cùng số tiền không được gộp thành một chỉ dựa vào số tiền. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-006, NFR-007, NFR-015. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U002. Giữ xác nhận nhận theo vai trò và toàn khoản theo A-05; nhận một phần là EX-06, không nhập chính sách Quân vào MVP.

Thiết kế liên quan chưa được duyệt: EX-06, EX-07. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="uc-28"></a>

#### 4.2.28. UC-28 – Nhận và xem thông báo nghiệp vụ

FR: FR-032, FR-040, FR-041, FR-042. NFR: NFR-001, NFR-002, NFR-015, NFR-016. Prototype V1: UI-20. Ảnh V2: FG-36 / S27.

| Thuộc tính | Nội dung chi tiết |
|------------------|-----------------------------------------------------------------------------------|
| Use case ID | UC-28 |
| Tên Use Case | Nhận và xem thông báo nghiệp vụ |
| Tóm tắt | Thông báo nhu cầu nhận phần, kết quả xác nhận/duyệt và khoản phải trả/đã báo trả/đã nhận; nội dung tối thiểu theo quyền. |
| Tác nhân | Người dùng đã đăng nhập liên quan; Firebase Cloud Messaging là tác nhân hỗ trợ gửi đẩy |
| Điều kiện tiên quyết | Có sự kiện nghiệp vụ được lưu hợp lệ; người nhận đúng phạm vi. Thông báo đẩy cần token thiết bị/quyền Android phù hợp. |
| Kết quả | Người dùng xem thông tin được phép và mở trạng thái hiện hành của đối tượng; lỗi thông báo không đảo ngược dữ liệu nghiệp vụ. |
| Kịch bản chính | 1. Một thao tác nghiệp vụ lưu thành công sự kiện cần thông báo: gửi nhận phần, xác nhận hóa đơn, duyệt đề nghị hoặc khoản chuyển.<br>2. Hệ thống xác định người nhận theo vai trò/nhóm và tạo tham chiếu đối tượng, hạn chế đưa dữ liệu hóa đơn nhạy cảm vào push.<br>3. Hệ thống gửi thông báo đẩy qua FCM đến token thiết bị phù hợp; cơ chế lưu hộp thông báo là đề xuất để nhóm xác nhận theo FR-042.<br>4. Thiết bị hiển thị thông báo khi được Android cho phép.<br>5. Người nhận chọn thông báo hoặc mở danh sách thông báo trong ứng dụng theo thiết kế đề xuất.<br>6. Hệ thống xác thực phiên và quyền hiện hành của người nhận đối với đối tượng đích.<br>7. Hệ thống lấy trạng thái mới nhất, mở đúng hóa đơn/đề nghị/phiếu và cho thực hiện tác vụ phù hợp.<br>8. Người dùng xem hoặc hoàn thành tác vụ; việc mở thông báo không tự duyệt phần hay xác nhận tiền. |
| Kịch bản phụ và ngoại lệ | 3a [bước 3] Token hết hiệu lực/FCM lỗi: ghi nhận lỗi gửi phù hợp, nghiệp vụ gốc vẫn thành công; người dùng có thể mở đối tượng từ ứng dụng.<br>4a [bước 4] Tắt quyền thông báo/không có mạng: không khẳng định push đã được đọc; khi mở app phải tải dữ liệu lại.<br>5a [bước 5] Thông báo gửi trùng hoặc đến muộn: cùng tham chiếu mở trạng thái mới nhất; không tạo thêm phiếu/hóa đơn.<br>6a [bước 6] Hết phiên: yêu cầu đăng nhập trước khi lấy chi tiết; không lộ nội dung tài chính trên màn hình đăng nhập.<br>6b [bước 6] Không còn quyền: báo không truy cập được, không dùng deep link để vượt phân quyền.<br>7a [bước 7] Đối tượng đã được xử lý: hiển thị kết quả hiện hành và không cho lặp tác vụ đã hoàn tất.<br>5b [bước 5] Thiết kế hộp thông báo phân biệt chưa đọc/đã đọc và việc còn chờ/đã xử lý. Đánh dấu đã đọc không duyệt phần hưởng hoặc xác nhận tiền. Thứ tự mới trước, giữ vị trí khi quay lại và đánh dấu đọc hết là UX đề xuất Q-19, cần nhóm duyệt trước nghiệm thu giao diện. |
| Ràng buộc phi chức năng | NFR-001, NFR-002, NFR-015, NFR-016. Xem 3.2.2 để phân biệt nguồn chính thức và đề xuất. |

Căn cứ merge: U012. Bổ sung giữ ngữ cảnh, thông báo muộn và trạng thái đọc độc lập tác vụ; hộp thông báo/đánh dấu đọc là thiết kế UX cần duyệt.

Thiết kế liên quan chưa được duyệt: EX-10. Không đưa các mục EX vào luồng chính như yêu cầu đã chốt.

<a id="exma-4-3"></a>

### 4.3. Ánh xạ và sơ đồ đối chiếu nguồn Quân

| UC Quân | Mục tiêu | V2 cốt lõi / đề xuất |
|-----------|-----------------------------------------|-------------------------------------------------|
| U001 | Lập và chốt hóa đơn chia món | UC: UC-05, UC-08, UC-09, UC-10<br>EX: EX-02, EX-04 |
| U002 | Xác nhận đã nhận khoản chuyển | UC: UC-27<br>EX: EX-06 |
| U003 | Truy cập và đăng ký tài khoản | UC: UC-01, UC-02, UC-03, UC-04<br>EX: EX-01, EX-09 |
| U004 | Quét và rà soát hóa đơn | UC: UC-06, UC-07<br>EX: EX-02 |
| U005 | Gửi, chọn và duyệt phần sử dụng | UC: UC-18, UC-19, UC-20<br>EX: không có |
| U006 | Quản lý nhóm và thành viên | UC: UC-15, UC-16, UC-17<br>EX: EX-03 |
| U007 | Tìm, lọc và mở hóa đơn | UC: UC-11<br>EX: EX-10 |
| U008 | Chọn hóa đơn và lập đợt tất toán | UC: UC-21, UC-22, UC-23<br>EX: không có |
| U009 | Báo đã chuyển tiền | UC: UC-25, UC-26<br>EX: EX-06 |
| U010 | Điều chỉnh hóa đơn đã chốt | UC: không có tương đương MVP<br>EX: EX-05, EX-07 |
| U011 | Xem chi tiêu và tra cứu mặt hàng | UC: UC-12, UC-13, UC-14<br>EX: EX-07 |
| U012 | Mở và xử lý thông báo | UC: UC-28<br>EX: EX-03, EX-10 |
| U013 | Quản lý bản nháp | UC: không có tương đương MVP<br>EX: EX-02 |
| U014 | Thu hồi liên kết chia sẻ | UC: không có tương đương MVP<br>EX: EX-08 |
| U015 | Đặt lại mật khẩu | UC: không có tương đương MVP<br>EX: EX-01 |
| U016 | Quản lý hồ sơ, thông tin nhận tiền và phiên | UC: UC-03, UC-24<br>EX: EX-10 |
| U017 | Hủy hóa đơn đã chốt | UC: không có tương đương MVP<br>EX: EX-05, EX-07 |

Bảng này là ánh xạ mục tiêu, không có nghĩa mọi hành vi trong một U được duyệt. U010/U013/U014/U015/U017 chỉ vào danh mục EX. U016 chỉ nhập phần phiên và thông tin nhận tiền; hồ sơ đầy đủ còn đề xuất.

![Hình 7. Sơ đồ Quân đã cập nhật mã V2 – Tài khoản, cộng tác và tra cứu. EX nét đứt chỉ là đề xuất; phần nhận một phần của UC-27 không được chốt bởi hình này.](../images/NguyenPhuocKhang/v2-use-case-tai-khoan.png)

![Hình 8. Sơ đồ Quân đã cập nhật mã V2 – Hóa đơn và phân bổ. EX nét đứt chỉ là đề xuất; phần nhận một phần của UC-27 không được chốt bởi hình này.](../images/NguyenPhuocKhang/v2-use-case-hoa-don.png)

![Hình 9. Sơ đồ Quân đã cập nhật mã V2 – Công nợ và tất toán. EX nét đứt chỉ là đề xuất; phần nhận một phần của UC-27 không được chốt bởi hình này.](../images/NguyenPhuocKhang/v2-use-case-cong-no.png)

<a id="exma-5"></a>

## 5. Bản mẫu (Prototype)

<a id="exma-5-1"></a>

### 5.1. Tình trạng và cách đọc Prototype

V2 sử dụng đủ 38 PNG Figma thực tế do Nguyễn Lê Minh Quân cung cấp, thay cho ảnh demo Trang chủ ban đầu ở những vị trí đã có thiết kế mới. Figma là thiết kế/prototype với dữ liệu mô phỏng, không chứng minh frontend, API, OCR, xác thực, thông báo hoặc giao dịch ngân hàng đã được cài đặt và kiểm thử.

FG-xx định danh một ảnh/trạng thái; Sxx giữ mã màn Quân; UI-xx giữ hồ sơ màn hình V1. Ảnh trong phạm vi vẫn có thể minh họa quy tắc A-/Q- còn mở. Ảnh đề xuất được giữ cùng chú thích PENDING; không tự chuyển nội dung của ảnh thành yêu cầu MVP.

| FG / Screen | Filename | UC / FR / trạng thái |
|---------------|---------------------------------|-----------------------------------------------------|
| FG-01 / S01 | figma-s01-dang-nhap.png | UC-01, UC-02, UC-03<br>FR-001, FR-002, FR-003<br>THIẾT KẾ HỖN HỢP; EX-01, EX-09 |
| FG-02 / S01-ERR | figma-email-sai.png | UC-03<br>FR-003<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-03 / S04 | figma-quen-mat-khau.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-01 |
| FG-04 / S04-CODE | figma-ma-dat-lai.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-01 |
| FG-05 / S04-NEW | figma-dat-mat-khau-moi.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-01 |
| FG-06 / S04-DONE | figma-doi-mat-khau-xong.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-01 |
| FG-07 / S11 | figma-s11-ra-soat-ocr.png | UC-06, UC-07<br>FR-006, FR-007, FR-008, FR-009, FR-010<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-08 / S09-OCR | figma-sua-dong-nuoc.png | UC-05, UC-06<br>FR-005, FR-006, FR-007, FR-008, FR-009<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-09 / S12-OCR | figma-ocr-gan-nguoi.png | UC-08, UC-09<br>FR-011, FR-012, FR-013<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-10 / S13-OCR | figma-ocr-xem-lai.png | UC-10<br>FR-009, FR-014<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-11 / S07 | figma-s07-chi-tiet.png | UC-11, UC-18, UC-21<br>FR-012, FR-015, FR-025, FR-028, FR-033<br>THIẾT KẾ HỖN HỢP; EX-04, EX-05 |
| FG-12 / S12 | figma-s12-chia-mon.png | UC-08, UC-09<br>FR-011, FR-012, FR-013<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-13 / S13 | figma-s13-xem-lai.png | UC-10<br>FR-009, FR-014<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-14 / S06 | figma-s06-hoa-don.png | UC-11<br>FR-015<br>THIẾT KẾ HỖN HỢP; EX-02 |
| FG-15 / S06-DROP | figma-xac-nhan-bo-nhap.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-02 |
| FG-16 / S06-DROPPED | figma-da-bo-nhap.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-02 |
| FG-17 / S06-TRASH | figma-thung-rac-co-nhap.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-02 |
| FG-18 / S06-TRASH-DETAIL | figma-ban-nhap-da-bo.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-02 |
| FG-19 / S08-DRAFT | figma-ban-nhap-mo-lai.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-02 |
| FG-20 / S06-EMPTY | figma-thung-rac.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-02 |
| FG-21 / S14 | figma-s14-chon-mon.png | UC-19<br>FR-026<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-22 / S14-SENT | figma-da-gui-phan-dung.png | UC-19<br>FR-026<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-23 / S15 | figma-s15-duyet-phan-dung.png | UC-20<br>FR-027<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-24 / S15-APPROVED | figma-da-duyet-binh.png | UC-20<br>FR-027<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-25 / S21 | figma-s21-phuong-an.png | UC-21, UC-22, UC-23<br>FR-012, FR-028, FR-029, FR-030, FR-031, FR-032, FR-033<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-26 / S22-WAIT | figma-binh-cho-xac-nhan.png | UC-26<br>FR-037, FR-039<br>THIẾT KẾ HỖN HỢP; EX-06 |
| FG-27 / S23 | figma-s23-xac-nhan-nhan.png | UC-27<br>FR-038, FR-039<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-28 / S23-PARTIAL | figma-nhan-thieu.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-06 |
| FG-29 / S23-PARTIAL-REVIEW | figma-xem-lai-nhan-thieu.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-06 |
| FG-30 / S23-REMAIN | figma-con-khoan-mo.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-06 |
| FG-31 / S07-REFUND | figma-hoan-tien.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-07 |
| FG-32 / S22-REFUND | figma-phan-can-chuyen-lai.png | Không có UC MVP tương đương<br>Không có FR mới<br>ĐỀ XUẤT CHƯA DUYỆT; EX-07 |
| FG-33 / S05 | figma-s05-trang-chu.png | UC-05, UC-06, UC-11, UC-15, UC-17<br>FR-005, FR-006, FR-007, FR-008, FR-009, FR-015, FR-022, FR-024<br>THIẾT KẾ HỖN HỢP; EX-10 |
| FG-34 / S17 | figma-s17-nha-chung.png | UC-16, UC-17, UC-18<br>FR-015, FR-023, FR-024, FR-025<br>THIẾT KẾ HỖN HỢP; EX-03 |
| FG-35 / S25 | figma-s25-lich-su-mua.png | UC-12, UC-13<br>FR-016, FR-017, FR-018, FR-019, FR-020<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-36 / S27 | figma-s27-thong-bao.png | UC-28<br>FR-032, FR-040, FR-041, FR-042<br>THIẾT KẾ HỖN HỢP; EX-03, EX-10 |
| FG-37 / S28 | figma-s28-ca-nhan.png | UC-14, UC-21<br>FR-012, FR-021, FR-028, FR-033<br>THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT |
| FG-38 / SETTINGS | figma-cai-dat.png | UC-03, UC-24<br>FR-003, FR-034<br>THIẾT KẾ HỖN HỢP; EX-10 |

<a id="exma-5-2"></a>

### 5.2. Truy cập và khôi phục tài khoản

S01 có các lối email, khách, tạo tài khoản, Google và quên mật khẩu. Chỉ phạm vi tài khoản/khách được Proposal chốt; quy trình mã, Google và nhập nháp khách thuộc EX-01/EX-09. Cả các màn báo thành công xác thực bên dưới đều là trạng thái thiết kế mô phỏng.

<a id="fg-01"></a>

#### FG-01 – S01 / UI-02

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-01, EX-09. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 10. Thiết kế Figma mô phỏng: Người dùng chọn cách đăng nhập hoặc vào chế độ khách. (FG-01; S01).](../images/NguyenPhuocKhang/figma-s01-dang-nhap.png)

Truy vết: UC-01, UC-02, UC-03; FR: FR-001, FR-002, FR-003. Nguồn ảnh: figma-s01-dang-nhap.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6003)

<a id="fg-02"></a>

#### FG-02 – S01-ERR / UI-02

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 11. Thiết kế Figma mô phỏng: Email không hợp lệ được báo tại biểu mẫu để người dùng sửa và thử lại. (FG-02; S01-ERR).](../images/NguyenPhuocKhang/figma-email-sai.png)

Truy vết: UC-03; FR: FR-003. Nguồn ảnh: figma-email-sai.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9019)

<a id="fg-03"></a>

#### FG-03 – S04 / UI-02

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-01. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 12. Thiết kế Figma mô phỏng: Từ Quên mật khẩu, nhập email và gửi yêu cầu khôi phục. (FG-03; S04).](../images/NguyenPhuocKhang/figma-quen-mat-khau.png)

Truy vết: EX-01; FR: chưa có FR MVP mới. Nguồn ảnh: figma-quen-mat-khau.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6067)

<a id="fg-04"></a>

#### FG-04 – S04-CODE / UI-02

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-01. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 13. Thiết kế Figma mô phỏng: Sau khi gửi email khôi phục, người dùng nhập mã sáu số hoặc chọn gửi lại mã. (FG-04; S04-CODE).](../images/NguyenPhuocKhang/figma-ma-dat-lai.png)

Truy vết: EX-01; FR: chưa có FR MVP mới. Nguồn ảnh: figma-ma-dat-lai.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14515)

<a id="fg-05"></a>

#### FG-05 – S04-NEW / UI-02

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-01. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 14. Thiết kế Figma mô phỏng: Mã hợp lệ mở biểu mẫu đặt mật khẩu mới. (FG-05; S04-NEW).](../images/NguyenPhuocKhang/figma-dat-mat-khau-moi.png)

Truy vết: EX-01; FR: chưa có FR MVP mới. Nguồn ảnh: figma-dat-mat-khau-moi.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14469)

<a id="fg-06"></a>

#### FG-06 – S04-DONE / UI-02

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-01. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 15. Thiết kế Figma mô phỏng: ExMa báo đã đổi mật khẩu và cho trở về Đăng nhập. (FG-06; S04-DONE).](../images/NguyenPhuocKhang/figma-doi-mat-khau-xong.png)

Truy vết: EX-01; FR: chưa có FR MVP mới. Nguồn ảnh: figma-doi-mat-khau-xong.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14498)

<a id="exma-5-3"></a>

### 5.3. Lập hóa đơn từ ảnh và phân bổ phần dùng

Ví dụ H01: Pizza 180.000 chia An/Bình/Chi, Mì 120.000 thuộc Bình, Nước 60.000 chia An/Chi. Tổng 360.000; phần hưởng An 90.000, Bình 180.000, Chi 90.000; An ứng và cần nhận 270.000 từ hai người trước bù trừ. Cảnh báo OCR 330.000 khác tổng in 360.000 yêu cầu sửa Nước từ đơn giá 10.000 thành 20.000 với số lượng 3. Ví dụ Pizza 180.000 chia ba phần 60.000 là ca độc lập, theo A-01 đề xuất.

<a id="fg-07"></a>

#### FG-07 – S11 / UI-05

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 16. Thiết kế Figma mô phỏng: ExMa báo tổng nhận dạng 330.000 ₫ lệch 30.000 ₫ so với tổng in và đánh dấu dòng Nước. (FG-07; S11).](../images/NguyenPhuocKhang/figma-s11-ra-soat-ocr.png)

Truy vết: UC-06, UC-07; FR: FR-006, FR-007, FR-008, FR-009, FR-010. Nguồn ảnh: figma-s11-ra-soat-ocr.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6385)

<a id="fg-08"></a>

#### FG-08 – S09-OCR / UI-04

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 17. Thiết kế Figma mô phỏng: Chủ hóa đơn mở dòng Nước để sửa dữ liệu nhận dạng trước khi chia. (FG-08; S09-OCR).](../images/NguyenPhuocKhang/figma-sua-dong-nuoc.png)

Truy vết: UC-05, UC-06; FR: FR-005, FR-006, FR-007, FR-008, FR-009. Nguồn ảnh: figma-sua-dong-nuoc.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8789)

<a id="fg-09"></a>

#### FG-09 – S12-OCR / UI-06

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 18. Thiết kế Figma mô phỏng: Sau bước rà soát, chủ hóa đơn đi tiếp tới màn gán người dùng theo từng dòng. (FG-09; S12-OCR).](../images/NguyenPhuocKhang/figma-ocr-gan-nguoi.png)

Truy vết: UC-08, UC-09; FR: FR-011, FR-012, FR-013. Nguồn ảnh: figma-ocr-gan-nguoi.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8817)

<a id="fg-10"></a>

#### FG-10 – S13-OCR / UI-07

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 19. Thiết kế Figma mô phỏng: Chủ hóa đơn mở bước xem lại phần chia sau khi gán người dùng từng món trong luồng từ ảnh. (FG-10; S13-OCR).](../images/NguyenPhuocKhang/figma-ocr-xem-lai.png)

Truy vết: UC-10; FR: FR-009, FR-014. Nguồn ảnh: figma-ocr-xem-lai.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8855)

<a id="fg-11"></a>

#### FG-11 – S07 / UI-08

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-04, EX-05. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 20. Thiết kế Figma mô phỏng: Sau khi chốt, ExMa mở chi tiết H01 360.000 ₫ để đối chiếu phần chia và công nợ. (FG-11; S07).](../images/NguyenPhuocKhang/figma-s07-chi-tiet.png)

Truy vết: UC-11, UC-18, UC-21; FR: FR-012, FR-015, FR-025, FR-028, FR-033. Nguồn ảnh: figma-s07-chi-tiet.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6230)

<a id="fg-12"></a>

#### FG-12 – S12 / UI-06

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 21. Thiết kế Figma mô phỏng: Trong ví dụ chia Pizza, chủ hóa đơn chọn đúng những người đã dùng món. (FG-12; S12).](../images/NguyenPhuocKhang/figma-s12-chia-mon.png)

Truy vết: UC-08, UC-09; FR: FR-011, FR-012, FR-013. Nguồn ảnh: figma-s12-chia-mon.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6436)

<a id="fg-13"></a>

#### FG-13 – S13 / UI-07

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 22. Thiết kế Figma mô phỏng: Ở ví dụ 180.000 ₫, chủ hóa đơn kiểm tra ba phần 60.000 ₫ trước khi chốt. (FG-13; S13).](../images/NguyenPhuocKhang/figma-s13-xem-lai.png)

Truy vết: UC-10; FR: FR-009, FR-014. Nguồn ảnh: figma-s13-xem-lai.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6477)

<a id="exma-5-4"></a>

### 5.4. Bỏ và khôi phục bản nháp

Toàn bộ chuỗi bỏ/Thùng rác/khôi phục dưới đây là EX-02 chờ Q-17; không thay quy tắc hóa đơn chính thức và không tự thay đổi nợ. Ảnh S06 có cả danh sách hóa đơn cốt lõi lẫn tab Thùng rác đề xuất.

<a id="fg-14"></a>

#### FG-14 – S06 / UI-03

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 23. Thiết kế Figma mô phỏng: Kho hiển thị Nháp đi chợ và công tắc sang Thùng rác. (FG-14; S06).](../images/NguyenPhuocKhang/figma-s06-hoa-don.png)

Truy vết: UC-11; FR: FR-015. Nguồn ảnh: figma-s06-hoa-don.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6146)

<a id="fg-15"></a>

#### FG-15 – S06-DROP / UI-03

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 24. Thiết kế Figma mô phỏng: ExMa cho xem bản nháp và yêu cầu xác nhận trước khi đưa vào Thùng rác. (FG-15; S06-DROP).](../images/NguyenPhuocKhang/figma-xac-nhan-bo-nhap.png)

Truy vết: EX-02; FR: chưa có FR MVP mới. Nguồn ảnh: figma-xac-nhan-bo-nhap.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=376-11528)

<a id="fg-16"></a>

#### FG-16 – S06-DROPPED / UI-03

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 25. Thiết kế Figma mô phỏng: Sau khi bỏ, Kho phản hồi thao tác và mở lối xem bản nháp đã bỏ. (FG-16; S06-DROPPED).](../images/NguyenPhuocKhang/figma-da-bo-nhap.png)

Truy vết: EX-02; FR: chưa có FR MVP mới. Nguồn ảnh: figma-da-bo-nhap.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=379-12739)

<a id="fg-17"></a>

#### FG-17 – S06-TRASH / UI-03

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 26. Thiết kế Figma mô phỏng: Thùng rác có bản nháp đã bỏ. Chọn bản nháp để xem và khôi phục. (FG-17; S06-TRASH).](../images/NguyenPhuocKhang/figma-thung-rac-co-nhap.png)

Truy vết: EX-02; FR: chưa có FR MVP mới. Nguồn ảnh: figma-thung-rac-co-nhap.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=378-11781)

<a id="fg-18"></a>

#### FG-18 – S06-TRASH-DETAIL / UI-03

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 27. Thiết kế Figma mô phỏng: Chi tiết bản nháp đã bỏ có thao tác khôi phục. (FG-18; S06-TRASH-DETAIL).](../images/NguyenPhuocKhang/figma-ban-nhap-da-bo.png)

Truy vết: EX-02; FR: chưa có FR MVP mới. Nguồn ảnh: figma-ban-nhap-da-bo.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=376-11543)

<a id="fg-19"></a>

#### FG-19 – S08-DRAFT / UI-04

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 28. Thiết kế Figma mô phỏng: Từ thao tác khôi phục, prototype dẫn đến màn Nháp đi chợ để tiếp tục chỉnh sửa. (FG-19; S08-DRAFT).](../images/NguyenPhuocKhang/figma-ban-nhap-mo-lai.png)

Truy vết: EX-02; FR: chưa có FR MVP mới. Nguồn ảnh: figma-ban-nhap-mo-lai.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7548)

<a id="fg-20"></a>

#### FG-20 – S06-EMPTY / UI-03

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-02. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 29. Thiết kế Figma mô phỏng: Khi không có bản nháp đã bỏ, Thùng rác giải thích nơi sẽ tìm thấy nháp sau thao tác bỏ. (FG-20; S06-EMPTY).](../images/NguyenPhuocKhang/figma-thung-rac.png)

Truy vết: EX-02; FR: chưa có FR MVP mới. Nguồn ảnh: figma-thung-rac.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=489-17908)

<a id="exma-5-5"></a>

### 5.5. Thành viên gửi phần dùng, chủ hóa đơn duyệt

Đổi vai rõ ràng: Bình chọn và gửi; An là chủ duyệt. Phần dự kiến/chờ duyệt không tự thành nợ. Người chưa phản hồi khác đề nghị đã gửi. Phản hồi không dùng món, gửi lại và cửa sổ trước/sau chốt còn Q-05.

<a id="fg-21"></a>

#### FG-21 – S14 / UI-13

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 30. Thiết kế Figma mô phỏng: Thành viên chọn những món mình đã dùng. (FG-21; S14).](../images/NguyenPhuocKhang/figma-s14-chon-mon.png)

Truy vết: UC-19; FR: FR-026. Nguồn ảnh: figma-s14-chon-mon.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6521)

<a id="fg-22"></a>

#### FG-22 – S14-SENT / UI-13

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 31. Thiết kế Figma mô phỏng: Thành viên thấy xác nhận đã gửi phần sử dụng. (FG-22; S14-SENT).](../images/NguyenPhuocKhang/figma-da-gui-phan-dung.png)

Truy vết: UC-19; FR: FR-026. Nguồn ảnh: figma-da-gui-phan-dung.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8414)

<a id="fg-23"></a>

#### FG-23 – S15 / UI-14

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 32. Thiết kế Figma mô phỏng: Chủ hóa đơn xem phần thành viên gửi trước khi duyệt. (FG-23; S15).](../images/NguyenPhuocKhang/figma-s15-duyet-phan-dung.png)

Truy vết: UC-20; FR: FR-027. Nguồn ảnh: figma-s15-duyet-phan-dung.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6569)

<a id="fg-24"></a>

#### FG-24 – S15-APPROVED / UI-14

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 33. Thiết kế Figma mô phỏng: Sau khi duyệt Bình, màn phân biệt phần đã duyệt với phần còn chờ Chi. (FG-24; S15-APPROVED).](../images/NguyenPhuocKhang/figma-da-duyet-binh.png)

Truy vết: UC-20; FR: FR-027. Nguồn ảnh: figma-da-duyet-binh.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=191-7072)

<a id="exma-5-6"></a>

### 5.6. Tất toán, báo chuyển và xác nhận thực nhận

Không ghép các ca tiền thành một lịch sử. Ảnh phương án 270.000 hiển thị số ứng/dùng tổng hợp An 360.000/90.000, Bình 0/270.000, Chi 90.000/90.000, khác H01 đơn lẻ; cần đối chiếu đủ hai hóa đơn nguồn trước kiểm thử. Bản đề xuất tái dựng có H01 như trên và một hóa đơn 90.000 do Chi ứng cho Bình thì được số dư +270.000/−270.000/0; đây là fixture đề xuất, không xác nhận cấu hình dữ liệu Figma. Nút Tạo đợt còn điều kiện Q-02. Ba ảnh nhận 100.000 trên 180.000 là ca độc lập EX-06 chờ Q-10, không phải bước tiếp theo của khoản 270.000.

<a id="fg-25"></a>

#### FG-25 – S21 / UI-17

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 34. Thiết kế Figma mô phỏng: Trong phương án bù trừ, Bình cần chuyển An 270.000 ₫, còn vị thế ròng của Chi bằng 0 ₫. (FG-25; S21).](../images/NguyenPhuocKhang/figma-s21-phuong-an.png)

Truy vết: UC-21, UC-22, UC-23; FR: FR-012, FR-028, FR-029, FR-030, FR-031, FR-032, FR-033. Nguồn ảnh: figma-s21-phuong-an.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6822)

<a id="fg-26"></a>

#### FG-26 – S22-WAIT / UI-19

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-06. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 35. Thiết kế Figma mô phỏng: Sau khi báo chuyển, người trả thấy khoản chờ An xác nhận. (FG-26; S22-WAIT).](../images/NguyenPhuocKhang/figma-binh-cho-xac-nhan.png)

Truy vết: UC-26; FR: FR-037, FR-039. Nguồn ảnh: figma-binh-cho-xac-nhan.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8461)

<a id="fg-27"></a>

#### FG-27 – S23 / UI-19

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 36. Thiết kế Figma mô phỏng: Ở ví dụ 270.000 ₫, An có thể xác nhận đã nhận hoặc báo chưa thấy tiền. (FG-27; S23).](../images/NguyenPhuocKhang/figma-s23-xac-nhan-nhan.png)

Truy vết: UC-27; FR: FR-038, FR-039. Nguồn ảnh: figma-s23-xac-nhan-nhan.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6886)

<a id="fg-28"></a>

#### FG-28 – S23-PARTIAL / UI-19

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-06. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 37. Thiết kế Figma mô phỏng: Trong ca độc lập 180.000 ₫, An chọn ghi nhận số thực nhận 100.000 ₫. (FG-28; S23-PARTIAL).](../images/NguyenPhuocKhang/figma-nhan-thieu.png)

Truy vết: EX-06; FR: chưa có FR MVP mới. Nguồn ảnh: figma-nhan-thieu.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12233)

<a id="fg-29"></a>

#### FG-29 – S23-PARTIAL-REVIEW / UI-19

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-06. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 38. Thiết kế Figma mô phỏng: ExMa cho xem lại số tiền trước khi ghi nhận. (FG-29; S23-PARTIAL-REVIEW).](../images/NguyenPhuocKhang/figma-xem-lai-nhan-thieu.png)

Truy vết: EX-06; FR: chưa có FR MVP mới. Nguồn ảnh: figma-xem-lai-nhan-thieu.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12254)

<a id="fg-30"></a>

#### FG-30 – S23-REMAIN / UI-19

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-06. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 39. Thiết kế Figma mô phỏng: Sau khi ghi nhận 100.000 ₫, khoản còn mở 80.000 ₫. (FG-30; S23-REMAIN).](../images/NguyenPhuocKhang/figma-con-khoan-mo.png)

Truy vết: EX-06; FR: chưa có FR MVP mới. Nguồn ảnh: figma-con-khoan-mo.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12275)

<a id="exma-5-7"></a>

### 5.7. Điều chỉnh sau tất toán

Hai ảnh hoàn tiền là EX-07, phụ thuộc Q-03/Q-06/Q-10. Quán hoàn An 60.000 của Nước vốn An/Chi mỗi người 30.000 nên thiết kế hiển thị An hoàn Chi 30.000. Chỉ là ví dụ minh họa giữ lịch sử và khoản hoàn riêng; không suy thành chính sách hoàn cho mọi tình huống.

<a id="fg-31"></a>

#### FG-31 – S07-REFUND / UI-08

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-07. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 40. Thiết kế Figma mô phỏng: Chi tiết giữ lần thanh toán đầu, ghi quán hoàn 60.000 ₫ và hiển thị tổng sau hoàn 300.000 ₫. (FG-31; S07-REFUND).](../images/NguyenPhuocKhang/figma-hoan-tien.png)

Truy vết: EX-07; FR: chưa có FR MVP mới. Nguồn ảnh: figma-hoan-tien.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=265-12173)

<a id="fg-32"></a>

#### FG-32 – S22-REFUND / UI-19

ĐỀ XUẤT CHƯA DUYỆT. Phần cần duyệt: EX-07. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 41. Thiết kế Figma mô phỏng: Mở khoản điều chỉnh để đối chiếu nghĩa vụ An hoàn Chi 30.000 ₫. (FG-32; S22-REFUND).](../images/NguyenPhuocKhang/figma-phan-can-chuyen-lai.png)

Truy vết: EX-07; FR: chưa có FR MVP mới. Nguồn ảnh: figma-phan-can-chuyen-lai.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=265-12244)

<a id="exma-5-8"></a>

### 5.8. Điều hướng, tra cứu và quản lý tài khoản

Các ảnh là các điểm vào độc lập: Trang chủ, nhóm, lịch sử mặt hàng, thông báo, Cá nhân và Cài đặt. Nút Tìm kiếm toàn app, +Người, Google, hồ sơ và tuỳ chọn mới không tự bổ sung phạm vi ngoài Proposal (EX-09/EX-10). S28 chỉ là tổng quan, không thay ảnh thống kê chi tiết S26 chưa có.

<a id="fg-33"></a>

#### FG-33 – S05 / UI-01

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-10. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 42. Thiết kế Figma mô phỏng: Tìm toàn app hoặc mở nhóm và bạn bè từ danh sách. (FG-33; S05).](../images/NguyenPhuocKhang/figma-s05-trang-chu.png)

Truy vết: UC-05, UC-06, UC-11, UC-15, UC-17; FR: FR-005, FR-006, FR-007, FR-008, FR-009, FR-015, FR-022, FR-024. Nguồn ảnh: figma-s05-trang-chu.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6084)

<a id="fg-34"></a>

#### FG-34 – S17 / UI-12

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-03. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 43. Thiết kế Figma mô phỏng: Từ Nhà chung, đối chiếu hóa đơn và dữ liệu liên quan đến nhóm. (FG-34; S17).](../images/NguyenPhuocKhang/figma-s17-nha-chung.png)

Truy vết: UC-16, UC-17, UC-18; FR: FR-015, FR-023, FR-024, FR-025. Nguồn ảnh: figma-s17-nha-chung.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6631)

<a id="fg-35"></a>

#### FG-35 – S25 / UI-10

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 44. Thiết kế Figma mô phỏng: Từ mặt hàng Cà phê đen, xem lần mua và mở hóa đơn nguồn. (FG-35; S25).](../images/NguyenPhuocKhang/figma-s25-lich-su-mua.png)

Truy vết: UC-12, UC-13; FR: FR-016, FR-017, FR-018, FR-019, FR-020. Nguồn ảnh: figma-s25-lich-su-mua.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6929)

<a id="fg-36"></a>

#### FG-36 – S27 / UI-20

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-03, EX-10. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 45. Thiết kế Figma mô phỏng: Trong Hộp thông báo, phân biệt việc cần xử lý và cập nhật. (FG-36; S27).](../images/NguyenPhuocKhang/figma-s27-thong-bao.png)

Truy vết: UC-28; FR: FR-032, FR-040, FR-041, FR-042. Nguồn ảnh: figma-s27-thong-bao.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6997)

<a id="fg-37"></a>

#### FG-37 – S28 / UI-11

THIẾT KẾ TRONG PHẠM VI; CHƯA CHỨNG MINH CÀI ĐẶT. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 46. Thiết kế Figma mô phỏng: Cá nhân tách phần chi, Cần trả, Cần nhận và tiến độ thanh toán. (FG-37; S28).](../images/NguyenPhuocKhang/figma-s28-ca-nhan.png)

Truy vết: UC-14, UC-21; FR: FR-012, FR-021, FR-028, FR-033. Nguồn ảnh: figma-s28-ca-nhan.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7058)

<a id="fg-38"></a>

#### FG-38 – SETTINGS / UI-18

THIẾT KẾ HỖN HỢP. Phần cần duyệt: EX-10. Chỉ minh họa thiết kế, chưa chứng minh cài đặt.

![Hình 47. Thiết kế Figma mô phỏng: Mở Cài đặt từ Cá nhân để sửa hồ sơ, tùy chọn thông báo, nhận tiền hoặc đăng xuất. (FG-38; SETTINGS).](../images/NguyenPhuocKhang/figma-cai-dat.png)

Truy vết: UC-03, UC-24; FR: FR-003, FR-034. Nguồn ảnh: figma-cai-dat.png.

[Khung Figma theo report nguồn Quân](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9887)

<a id="exma-5-9"></a>

### 5.9. Màn hình chưa có PNG riêng

Danh mục nguồn có nhiều màn được mô tả hoặc có link Figma nhưng chưa xuất PNG vào workspace. Chỉ đánh dấu các màn thực sự còn thiếu; ảnh trạng thái gần giống không được gọi thành screenshot đầy đủ của màn khác. Các vị trí sau cần thay bằng ảnh thật khi có; không tự tạo screenshot.

<a id="exma-s03--ng-k-ti-khon"></a>

#### S03 – Đăng ký tài khoản

[CẦN BỔ SUNG UI – S03 – Đăng ký tài khoản]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-02 / UI-02 |
| Thành phần dự kiến | Lựa chọn khách/đăng ký/đăng nhập; trường danh tính theo A-02; mô tả dữ liệu cục bộ. |
| Luồng dự kiến | Chọn khách mở kho khách; đăng ký hợp lệ chuyển đăng nhập; đăng nhập mở kho tài khoản; kết thúc phiên trở về đầu. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s08--nhp-ha-n-th-cng-mi"></a>

#### S08 – Nhập hóa đơn thủ công mới

[CẦN BỔ SUNG UI – S08 – Nhập hóa đơn thủ công mới]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-05 / UI-04 |
| Thành phần dự kiến | Ngày/nơi mua; người trả mặc định; dòng tên/đơn giá VND/số lượng/thành tiền/phân loại; thêm/bỏ dòng đang rà soát. |
| Luồng dự kiến | Nhập và sửa dòng, xem tổng, sang gán người hưởng UI-06 và xem lại UI-07; không bắt chọn nhóm. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s10--camerachn-nh-trc-ocr"></a>

#### S10 – Camera/chọn ảnh trước OCR

[CẦN BỔ SUNG UI – S10 – Camera/chọn ảnh trước OCR]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-06 / UI-05 |
| Thành phần dự kiến | Camera/chọn ảnh; tiến trình OCR; ảnh/văn bản tham chiếu; bảng dòng chỉnh được; cảnh báo trường không nhận ra. |
| Luồng dự kiến | Chọn ảnh, nhận dạng cục bộ, đối chiếu/sửa/bỏ dòng, chuyển UI-06/07; không tự xác nhận. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s16--danh-sch-v-to-nhm"></a>

#### S16 – Danh sách và tạo nhóm

[CẦN BỔ SUNG UI – S16 – Danh sách và tạo nhóm]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-15 / UI-12 |
| Thành phần dự kiến | Danh sách/tạo nhóm; tên/bối cảnh; thành viên; thêm theo quyền A-10; danh sách hóa đơn gửi vào nhóm. |
| Luồng dự kiến | Tạo nhóm, thêm người, mở hóa đơn, nhận phần hoặc công nợ; không tự đưa hóa đơn riêng vào nhóm. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s18--danh-schqun-l-thnh-vin"></a>

#### S18 – Danh sách/quản lý thành viên

[CẦN BỔ SUNG UI – S18 – Danh sách/quản lý thành viên]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-16 / UI-12 |
| Thành phần dự kiến | Danh sách/tạo nhóm; tên/bối cảnh; thành viên; thêm theo quyền A-10; danh sách hóa đơn gửi vào nhóm. |
| Luồng dự kiến | Tạo nhóm, thêm người, mở hóa đơn, nhận phần hoặc công nợ; không tự đưa hóa đơn riêng vào nhóm. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s19--danh-sch-cng-n-y-"></a>

#### S19 – Danh sách công nợ đầy đủ

[CẦN BỔ SUNG UI – S19 – Danh sách công nợ đầy đủ]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-21 / UI-15 |
| Thành phần dự kiến | Phạm vi cá nhân/cặp/nhóm; phải trả/nhận; nguồn; trạng thái khoản đang ở phiếu/chờ nhận; lối lập tất toán. |
| Luồng dự kiến | Xem số dư, mở nguồn, chọn phạm vi tất toán UI-16/17. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s20--chn-tp-ha-n-tt-ton"></a>

#### S20 – Chọn tập hóa đơn tất toán

[CẦN BỔ SUNG UI – S20 – Chọn tập hóa đơn tất toán]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-22 / UI-16 |
| Thành phần dự kiến | Chọn hóa đơn/người; danh sách không đủ điều kiện; xem trước nợ ròng, nguồn, điều kiện đồng ý và khoản chuyển. |
| Luồng dự kiến | Chọn, tính, xem lại; chỉ phát hành sau khi Q-02 được chốt/đáp ứng; xem phiếu và đi UI-19. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s22--chi-tit-y--t-tt-ton"></a>

#### S22 – Chi tiết đầy đủ đợt tất toán

[CẦN BỔ SUNG UI – S22 – Chi tiết đầy đủ đợt tất toán]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-22, UC-23 / UI-19 |
| Thành phần dự kiến | Các bên/số tiền/nguồn/trạng thái; tài khoản/QR; sao chép/mở ngân hàng; báo trả chỉ bên nợ; xác nhận nhận chỉ bên nhận. |
| Luồng dự kiến | Xem thông tin, chuyển ở ngoài, tự báo trả, bên nhận đối chiếu rồi xác nhận; quay lại không tự đổi trạng thái. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s24--biu-mu-tra-cu-v-b-lc-mt-hng"></a>

#### S24 – Biểu mẫu tra cứu và bộ lọc mặt hàng

[CẦN BỔ SUNG UI – S24 – Biểu mẫu tra cứu và bộ lọc mặt hàng]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-12 / UI-09 |
| Thành phần dự kiến | Ô từ khóa, bộ lọc ngày/nơi/phân loại/khoảng giá, gợi ý hàng thường mua, kết quả tên gốc/giá/ngày/nơi. |
| Luồng dự kiến | Nhập tên linh hoạt, kết hợp lọc, chọn kết quả mở UI-10 hoặc hóa đơn nguồn UI-08. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-s26--thng-k-thngphn-loi-chi-tit"></a>

#### S26 – Thống kê tháng/phân loại chi tiết

[CẦN BỔ SUNG UI – S26 – Thống kê tháng/phân loại chi tiết]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-14 / UI-11 |
| Thành phần dự kiến | Chọn tháng; tổng phần chi; tổng/phân loại; mô tả cách tính A-06; danh sách nguồn khi chọn phân loại. |
| Luồng dự kiến | Chọn tháng/phân loại, xem thành phần tổng và mở hóa đơn. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

<a id="exma-ui-18-detail--thng-tin-ngn-hngqr-v-sa-thng-tin-nhn"></a>

#### UI-18-DETAIL – Thông tin ngân hàng/QR và sửa thông tin nhận

[CẦN BỔ SUNG UI – UI-18-DETAIL – Thông tin ngân hàng/QR và sửa thông tin nhận]

| Thuộc tính | Mô tả |
|---------------------|--------------------------------------------------------------------------------|
| Use Case / UI | UC-24, UC-25 / UI-18 |
| Thành phần dự kiến | Ngân hàng, số tài khoản, ảnh QR, xem trước và lưu; chú thích dữ liệu do chủ nhập. |
| Luồng dự kiến | Nhập/sửa, kiểm tra, lưu và mở lại; chia sẻ trong khoản liên quan theo A-07. |
| Tình trạng | Chưa có PNG riêng trong 38 ảnh. Nếu đã có ảnh tổng quan/biến thể, vẫn không coi là màn chi tiết hoàn chỉnh. |

Các màn quản lý link, điều chỉnh/hủy, mời/rời/lưu trữ và tuỳ chọn hồ sơ cũng chưa có đủ ảnh thao tác riêng. Vì là EX chưa duyệt, chúng được giữ trong danh mục phân tích, không biến thành yêu cầu ảnh MVP đã chốt.

<a id="exma-5-10"></a>

### 5.10. Ca kiểm chứng và giới hạn bằng chứng

| Ca | Truy vết | Kết quả cần quan sát |
|---------------------|--------------------------|------------------------------------------------------|
| H01 360.000 | FR-011/012/014; UC-08/10; FG-07–FG-13 | Đối chiếu tên/giá/số lượng và các phần 90.000/180.000/90.000. Tổng phần bằng tổng hóa đơn; không có tự nợ. Chia đều vẫn A-01. |
| OCR lỗi/quyền camera | FR-007–009; UC-06; FG-07/08 | Có lối chọn ảnh/nhập tay, không tải ảnh lên AI đám mây, tổng lệch yêu cầu người dùng sửa. Cần Android/ML Kit thật để đo. |
| Phần dùng qua nhóm | FR-025–027; UC-18–20; FG-21–24 | Chờ duyệt khác đã duyệt; không dùng đề nghị chưa duyệt làm nợ. Phản hồi không dùng món cần Q-05. |
| Theo cặp/nhóm | FR-028–033; UC-21–23; FG-25 | Bảo toàn số dư, không tự chuyển; người ngoài cặp còn mở; nguồn cũ phải tải lại. Điều kiện phát hành còn Q-02. |
| Báo trả/xác nhận nhận | FR-037–039; UC-26/27; FG-26/27 | Báo chuyển không giảm nợ, đúng bên nhận kiểm tra bên ngoài và xác nhận. Thao tác lặp chỉ ghi một lần. |
| EX-06 nhận một phần | EX-06/Q-10; FG-28–30 | Nếu được duyệt: 100.000/180.000 để lại 80.000, giữ lịch sử từng lần và không đếm lặp. Chưa là tiêu chí MVP chính thức. |
| EX-07 hoàn sau tất toán | EX-07/Q-03/Q-06/Q-10; FG-31/32 | Nếu được duyệt: giữ bản gốc/lần nhận và giải thích chiều hoàn riêng, không xoá giao dịch cũ. |
| Quyền và trạng thái UI | NFR-002/007/011/015; UC-11/28 | Mọi lối mở kiểm tra quyền hiện hành; đã đọc không có nghĩa đã xử lý. Figma không chứng minh phân quyền API. |

Markdown và Word xuất từ cùng document.json; khác bố cục nhưng không khác FR/NFR/UC, các quyết định mở hoặc ảnh. Các đường dẫn assets là tương đối để có thể chép cả MD và thư mục assets sang repository chính. Chỉ tiêu hiệu năng, bảo mật, OCR, sao lưu và đồng bộ cần nghiệm thu trên hệ thống triển khai; bộ tài liệu này không tự tuyên bố các kiểm thử đó đã đạt.
