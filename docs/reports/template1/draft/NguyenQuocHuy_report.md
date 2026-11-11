# PHÂN TÍCH YÊU CẦU

**Mã tài liệu** NMCNPM - ExMa - 08 (bản draft cá nhân: Nguyễn Quốc Huy - 24120063)<br>
**Đơn vị** Bộ môn Công nghệ phần mềm, Khoa Công nghệ thông tin, Trường Đại học Khoa học Tự nhiên, ĐHQG-HCM<br>
**Nhóm thực hiện** Nhóm 08

## MỤC LỤC

- [Mục tiêu tài liệu](#muc-tieu)
- [1. Bảng đánh giá thành viên](#muc-1)
- [2. Mô tả bài toán](#muc-2)
  - [2.1. Phạm vi và căn cứ phân tích](#muc-2-1)
  - [2.2. Đối tượng dữ liệu chính](#muc-2-2)
- [3. Tổng quan yêu cầu](#muc-3)
  - [3.1. Bên liên quan và vai trò nghiệp vụ](#muc-3-1)
  - [3.2. Danh sách yêu cầu](#muc-3-2)
  - [3.3. Trạng thái và điều kiện chuyển](#muc-3-3)
  - [3.4. Ma trận quyền theo ngữ cảnh](#muc-3-4)
- [4. Đặc tả yêu cầu](#muc-4)
  - [4.1. Sơ đồ Use Case](#muc-4-1)
  - [4.2. Đặc tả Use Case](#muc-4-2)
- [5. Bản mẫu (Prototype)](#muc-5)
- [Phụ lục A. Đối chiếu Use Case với màn hình](#phu-luc-a)

<a id="muc-tieu"></a>

## Mục tiêu tài liệu

Tài liệu thống nhất phạm vi MVP của ExMa, nêu các yêu cầu có thể kiểm chứng và mô tả luồng nghiệp vụ dưới dạng Use Case. Khi tra cứu, người đọc dùng mã **FR/NFR** cho yêu cầu, mã **BR** cho quy tắc nghiệp vụ, mã **UC** cho luồng xử lý và mã **Q** cho các quyết định nhóm còn phải chốt. Giao diện được nhóm thảo luận và thiết kế chung nên mục 5 và Phụ lục A chỉ dẫn sang báo cáo của Nguyễn Lê Minh Quân.

<a id="muc-1"></a>

## 1. Bảng đánh giá thành viên

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Chờ xác nhận | |
| 24120189 | Nguyễn Phước Khang | Chờ xác nhận | |
| 24120219 | Nguyễn Lê Minh Quân | Chờ xác nhận | |
| 24120234 | Võ Đình Trường | Chờ xác nhận | |

<a id="muc-2"></a>

## 2. Mô tả bài toán

Người dùng thường khó nhớ mình đã mua một mặt hàng khi nào, ở đâu và với giá bao nhiêu. Hóa đơn giấy dễ mất, còn việc gõ lại toàn bộ nội dung rất mất công. Khi đi du lịch, ở chung hoặc ăn uống cùng bạn bè, một người thường trả trước cho cả nhóm nhưng không phải ai cũng dùng mọi món. Nếu chỉ ghi tổng tiền mà không ghi ai hưởng từng dòng, chi tiêu cá nhân bị sai lệch và việc đối chiếu về sau rất khó.

Có lúc người trả cũng không nhớ ai đã dùng món nào, và tự phân bổ khi chưa có xác nhận thì kết quả thiếu căn cứ. Khi nợ chéo tích lại, số lần chuyển tiền tăng lên. Lời “tôi đã chuyển” cũng dễ bị hiểu nhầm thành “bên kia đã nhận”. ExMa cần một nguồn dữ liệu rõ ràng đi từ hóa đơn, qua phần thụ hưởng, đến trạng thái tất toán.

![Hình 2.1. Bối cảnh ExMa và các hệ thống bên ngoài.](../images/nqh_boi-canh.svg)

ExMa (Expense Management) là ứng dụng Android do Nhóm 08 thực hiện. Người dùng ghi hóa đơn và chi tiêu cá nhân trước, rồi chia sẻ với người liên quan khi cần. Họ nhập tay hoặc quét ảnh, rà soát từng dòng hàng, gán một hay nhiều người thụ hưởng cho mỗi dòng và xác nhận để tạo hóa đơn chính thức. Người quét hoặc nhập là **chủ hóa đơn** và mặc định cũng là người thanh toán. Nhóm chỉ là bối cảnh gom hóa đơn, không bắt buộc khi tạo hóa đơn.

Khi chủ hóa đơn cần biết ai dùng món nào, họ gửi hóa đơn vào nhóm. Mỗi thành viên đề nghị phần của mình và chủ hóa đơn duyệt. Chỉ phần đã duyệt mới được dùng làm căn cứ tính nợ. Thành tiền mỗi dòng bằng đơn giá nhân số lượng, được chia cho những người hưởng dòng đó và không phát sinh khoản người trả tự nợ chính mình.

**Ví dụ.** Huy ứng 180.000 ₫ cho một dòng ăn chung mà Huy và Khang cùng dùng. Mỗi người hưởng 90.000 ₫. Chỉ Khang nợ Huy 90.000 ₫ và Huy không tự nợ. Nếu hóa đơn có thêm dòng 30.000 ₫ chỉ Khang dùng, tổng hóa đơn là 210.000 ₫, phần của Huy là 90.000 ₫ và phần của Khang là 120.000 ₫.

Khi tất toán, người dùng chọn hóa đơn đã xác nhận theo hóa đơn hoặc theo cặp. Với tất toán toàn nhóm, ExMa tính số dư ròng của từng người và đề xuất các khoản chuyển để giảm số lần chuyển. Tiền được chuyển ở ngoài ExMa. Ứng dụng chỉ hiển thị thông tin nhận tiền, mã QR hoặc mở ứng dụng ngân hàng, rồi ghi nhận hai thao tác độc lập: bên trả **báo đã trả** và bên nhận **xác nhận đã nhận**.

Người dùng cũng tra lại lịch sử mua sắm bằng tên gần đúng (kể cả gõ không dấu), lọc theo thời gian, nơi mua, phân loại hoặc khoảng giá, đối chiếu đơn giá các lần mua trước và xem thống kê chi tiêu theo tháng và phân loại.

<a id="muc-2-1"></a>

### 2.1. Phạm vi và căn cứ phân tích

Tài liệu dựa trên ExMa Project Proposal làm nguồn nghiệp vụ chính và Template 1 của giảng viên làm biểu mẫu. Các tài liệu nhóm khác chỉ tham khảo cách viết. Những điểm Proposal chưa chốt được ghi thành mã **Q** ở mục 3.2.3. Phương án tạm đi kèm chỉ để viết luồng và kiểm thử, chưa phải cam kết nghiệm thu.

| Mức | Phạm vi | Cách xác minh |
| --- | --- | --- |
| Trong phạm vi MVP | Chế độ khách và tài khoản; hóa đơn nhập tay hoặc OCR; phân loại và gợi ý theo lịch sử; tra cứu và thống kê; nhóm, đề nghị và duyệt thụ hưởng; công nợ và tất toán; thông tin nhận tiền; thông báo. | Đối chiếu Proposal; nghiệm thu bằng bộ ca kiểm thử sau khi có bản triển khai. |
| Ngoài phạm vi | Giữ tiền hay thực hiện giao dịch ngân hàng; quản lý đầu tư; ví tài chính; ngân sách phức tạp; chatbot; dự báo; giao diện quản trị. | Không có yêu cầu hay Use Case tương ứng. |
| Mô phỏng ở giai đoạn thiết kế | Đăng nhập, OCR, đồng bộ, thông báo đẩy và báo chuyển trong Figma dùng dữ liệu mẫu. | Kiểm tra điều hướng; kiểm thử tích hợp cần môi trường triển khai. |

**Môi trường và ràng buộc**

- Ứng dụng viết bằng Flutter/Dart, bàn giao và kiểm thử trên Android 8.0 trở lên. Khuyến nghị camera tự lấy nét, RAM từ 3 GB, dung lượng khoảng 150 MB.
- Chế độ khách lưu dữ liệu trên thiết bị. Nhóm và đồng bộ cần tài khoản và kết nối mạng. OCR và chế độ khách có thể chạy ngoại tuyến.
- OCR dùng Google ML Kit trên thiết bị. Việc tách dòng dùng regex/heuristic, phân loại bằng từ khóa và gợi ý dựa trên lịch sử cục bộ. Ảnh hóa đơn không gửi lên dịch vụ AI đám mây và người dùng luôn được sửa kết quả trước khi xác nhận.
- Backend dùng FastAPI/Python, PostgreSQL, REST API qua HTTPS/JSON, xác thực JWT, đóng gói Docker trên Linux VPS/Cloud, thông báo đẩy qua Firebase Cloud Messaging.
- Tiền tệ MVP là VND nguyên. Bản bàn giao trong 8 tuần gồm APK Android, backend Docker và tài liệu, kiểm thử liên quan.

<a id="muc-2-2"></a>

### 2.2. Đối tượng dữ liệu chính

| Đối tượng | Thông tin tối thiểu | Quan hệ và ý nghĩa |
| --- | --- | --- |
| Hóa đơn | Mã, chủ hóa đơn (mặc định là người trả), ngày và nơi mua, trạng thái, ảnh nếu có | Gồm nhiều dòng hàng. Chỉ trở thành chính thức sau khi chủ xác nhận. |
| Dòng hàng | Tên gốc, tên chuẩn hóa để tra cứu, đơn giá, số lượng, thành tiền, phân loại, người hưởng | Một dòng có thể có nhiều người hưởng. Tổng phần hưởng bằng thành tiền. |
| Đề nghị thụ hưởng | Người đề nghị, dòng được chọn, trạng thái, quyết định của chủ | Chưa duyệt thì chưa là căn cứ tính nợ. |
| Nhóm | Tên, bối cảnh, người tạo, thành viên, các hóa đơn đã chia sẻ | Kiểm tra quyền khi xem, gửi, nhận phần và mở dữ liệu. |
| Phiếu tất toán | Tập hóa đơn nguồn, phiên bản phân bổ dùng để tính, các khoản chuyển | Mỗi khoản có bên trả, bên nhận, số tiền và trạng thái. Truy ngược được về hóa đơn nguồn. |
| Thông tin nhận tiền | Ngân hàng, số tài khoản, ảnh QR | Do chủ tài khoản nhập; chỉ chia sẻ trong khoản chuyển liên quan. |
| Thông báo | Loại sự kiện, tham chiếu đối tượng, người nhận | Mở ra phải lấy trạng thái hiện hành và kiểm tra lại quyền. |

<a id="muc-3"></a>

## 3. Tổng quan yêu cầu

<a id="muc-3-1"></a>

### 3.1. Bên liên quan và vai trò nghiệp vụ

*Stakeholder* là bên có quyền lợi hoặc trách nhiệm với dự án. *Actor* là vai trò tương tác trực tiếp với hệ thống trong một Use Case. Giảng viên, nhóm phát triển và người vận hành là stakeholder, chưa phải actor chức năng vì Proposal không có yêu cầu giao diện quản trị.

| STT | Bên liên quan | Vai trò và quyền lợi |
| --- | --- | --- |
| 1 | Người dùng cá nhân và khách | Ghi hóa đơn, tìm lại hàng và giá, xem phần chi của mình. Cần thao tác nhanh, dữ liệu riêng tư và không mất bản ghi cục bộ. |
| 2 | Chủ hóa đơn và người thanh toán | Tạo, rà soát, xác nhận hóa đơn; gán và duyệt người hưởng; đối chiếu khoản đã ứng. Mặc định là cùng một người. |
| 3 | Người thụ hưởng và thành viên nhóm | Nhận phần dùng thực tế, kiểm tra phân bổ và khoản nợ; phần chưa duyệt không được thành nợ. |
| 4 | Bên phải trả và bên nhận tiền | Xem thông tin nhận tiền, báo đã trả, xác nhận đã nhận; phân biệt lời khai của người dùng với giao dịch ngân hàng bên ngoài. |
| 5 | Người tạo hoặc quản lý nhóm | Tổ chức bối cảnh và thành viên; quyền được xác định rõ, không làm mất lịch sử khi thành viên thay đổi. |
| 6 | Nhóm phát triển ExMa (Nhóm 08) | Phân tích, thiết kế, cài đặt, kiểm thử Flutter, backend và OCR trong 8 tuần. |
| 7 | Giảng viên và đơn vị đào tạo | Cung cấp template, hướng dẫn và đánh giá đồ án. |
| 8 | Người vận hành backend | Triển khai Docker/Linux, kiểm tra health và log, sao lưu và khôi phục; hạn chế tiếp cận nội dung hóa đơn. |
| 9 | Nền tảng Android và dịch vụ tích hợp | Android cấp camera, quyền và khả năng mở app ngân hàng; ML Kit chạy trên máy; FCM chuyển thông báo. Các bên này không tự có quyền xem dữ liệu tài chính. |

Một tài khoản có thể đồng thời là chủ hóa đơn, thành viên nhóm, bên trả hay bên nhận tùy đối tượng đang thao tác. Chủ hóa đơn và người ứng tiền mặc định là một người nhưng có thể khác nhau.

<a id="muc-3-2"></a>

### 3.2. Danh sách yêu cầu

#### 3.2.1. Đặc tả yêu cầu chức năng

Các mã FR-001 đến FR-042 là những hành vi có thể kiểm chứng độc lập. Cột Use Case cho biết luồng đặc tả hành vi đó.

| Mã | Chức năng | Tác nhân và điều kiện | Phản hồi và tiêu chí nghiệm thu | UC |
| --- | --- | --- | --- | --- |
| FR-001 | Dùng chế độ khách | Người chưa đăng nhập. | Tạo và mở lại hóa đơn khi không có mạng; dữ liệu còn sau khi mở lại ứng dụng. | UC-01 |
| FR-002 | Đăng ký | Người chưa có tài khoản. | Tạo tài khoản hợp lệ, từ chối danh tính trùng. Phương thức cụ thể theo Q-09. | UC-02 |
| FR-003 | Phiên đăng nhập | Người có tài khoản. | JWT hợp lệ truy cập đúng dữ liệu; token hết hạn không cho ghi vào tài khoản; kết thúc phiên xóa token cục bộ. | UC-03 |
| FR-004 | Đồng bộ tài khoản | Người đã đăng nhập. | Hóa đơn lưu thành công ở thiết bị A xuất hiện ở thiết bị B cùng tài khoản và không bị nhân bản. | UC-04 |
| FR-005 | Nhập hóa đơn | Chủ hóa đơn nhập ngày, nơi mua và các dòng. | Màn xem lại phản ánh đúng dữ liệu nhập; chưa xác nhận thì chưa là hóa đơn chính thức. | UC-05 |
| FR-006 | Người thanh toán mặc định | Người nhập hoặc quét. | Người tạo hiển thị là chủ và người trả mặc định; đổi người trả theo Q-04. | UC-05, UC-06 |
| FR-007 | Nhận dạng ảnh | Chủ hóa đơn chụp hoặc chọn ảnh. | Ảnh mẫu được xử lý bằng ML Kit trên thiết bị, trả văn bản hoặc lỗi xử lý được. | UC-06 |
| FR-008 | Phân tích dòng OCR | Hệ thống sau khi nhận dạng. | Tách tên hàng, đơn giá, số lượng bằng regex/heuristic; hiện trong bảng kiểm tra, sửa được từng trường. | UC-06 |
| FR-009 | Rà soát kết quả OCR | Chủ hóa đơn. | Sửa, thêm, bỏ dòng sai; dòng sửa được tính lại; bỏ kết quả OCR không tạo hóa đơn chính thức. | UC-06, UC-10 |
| FR-010 | Phân loại từ khóa | Chủ hóa đơn. | Dòng có từ khóa được gợi ý phân loại; không khớp thì yêu cầu xem lại chứ không khẳng định. | UC-07 |
| FR-011 | Gán người thụ hưởng | Chủ hóa đơn, không bắt buộc có nhóm. | Dòng dùng riêng và dòng dùng chung có danh sách người hưởng khác nhau trong cùng hóa đơn. | UC-08 |
| FR-012 | Phân bổ dòng hàng | Chủ hóa đơn. | Thành tiền bằng đơn giá nhân số lượng; tổng phân bổ bằng thành tiền; phần người trả tự hưởng không thành khoản tự nợ. Quy tắc chia theo Q-01. | UC-08, UC-21 |
| FR-013 | Gợi ý người hưởng | Chủ hóa đơn chia mặt hàng đã có lịch sử. | Hiện gợi ý từ các lần chia trước; chỉ áp dụng khi chủ chọn. | UC-09 |
| FR-014 | Xem lại và xác nhận | Chủ hóa đơn. | Xác nhận hợp lệ lưu đúng một hóa đơn chính thức; OCR không tự kích hoạt nút xác nhận. | UC-10 |
| FR-015 | Xem hóa đơn | Người có quyền truy cập. | Mở đúng dòng hàng, ngày, nơi mua; người ngoài phạm vi bị từ chối kể cả ở API. | UC-11, UC-17 |
| FR-016 | Tra cứu tên gần đúng | Người dùng nhập từ khóa. | Chuẩn hóa hoa/thường, dấu tiếng Việt, khoảng trắng; các biến thể tên trong bộ kiểm thử trả về mặt hàng liên quan. | UC-12 |
| FR-017 | Xếp hạng tương đồng | Hệ thống tra cứu. | Kết quả sắp theo độ tương đồng tên đã chuẩn hóa; điểm hòa và ngưỡng theo Q-11. | UC-12 |
| FR-018 | Bộ lọc lịch sử | Người dùng. | Lọc đồng thời theo thời gian, nơi mua, phân loại, khoảng giá và từ khóa; khoảng đảo ngược báo lỗi. | UC-12 |
| FR-019 | Lịch sử mua và giá | Người dùng chọn một mặt hàng. | Truy được hóa đơn nguồn; hiện lần mua gần nhất, nơi mua, đơn giá trước đây thay vì tổng dòng. | UC-13 |
| FR-020 | Mặt hàng thường mua | Người dùng có lịch sử. | Gợi ý theo lịch sử trong quyền xem; lịch sử rỗng không sinh gợi ý giả. | UC-12 |
| FR-021 | Thống kê cá nhân | Người dùng chọn tháng. | Tổng theo tháng và phân loại đối chiếu được hóa đơn nguồn; cách quy chiếu phần chi theo Q-06. | UC-14 |
| FR-022 | Tạo nhóm | Người đã đăng nhập. | Nhóm mới xuất hiện trong danh sách của người tạo với tên và bối cảnh đã nhập. | UC-15 |
| FR-023 | Thành viên nhóm | Người tạo hoặc quản lý nhóm. | Thêm tài khoản hợp lệ đúng một lần; tài khoản không có quyền không đổi được danh sách. | UC-16 |
| FR-024 | Hóa đơn nhóm | Thành viên nhóm. | Chỉ thấy hóa đơn được gửi vào nhóm mình tham gia; không lộ hóa đơn cá nhân chưa chia sẻ. | UC-17 |
| FR-025 | Gửi hóa đơn vào nhóm | Chủ hóa đơn. | Hóa đơn xuất hiện ở nhóm được chọn, chủ vẫn giữ quyền duyệt. | UC-18 |
| FR-026 | Đề nghị thụ hưởng | Thành viên nhóm. | Đề nghị ở trạng thái chờ duyệt, chưa là phân bổ có hiệu lực. | UC-19 |
| FR-027 | Duyệt thụ hưởng | Chủ hóa đơn. | Chấp thuận hoặc từ chối từng đề nghị; chỉ phần đã duyệt đi vào căn cứ công nợ. | UC-20 |
| FR-028 | Tổng hợp nợ | Người liên quan. | Dòng chủ tự hưởng không tạo nợ; hóa đơn chưa xác nhận không vào tất toán. | UC-21 |
| FR-029 | Chọn phạm vi hóa đơn | Người lập tất toán. | Bản xem trước chỉ tính hóa đơn đã chọn và nêu rõ hóa đơn không đủ điều kiện. | UC-22 |
| FR-030 | Tất toán theo cặp | Người lập tất toán. | Bù trừ nợ giữa hai người trong phạm vi đã chọn; khoản ròng đối chiếu được từng hóa đơn; điều kiện đồng ý theo Q-02. | UC-22 |
| FR-031 | Tối ưu theo nhóm | Thành viên nhóm. | Tính số dư ròng và đề xuất khoản chuyển để giảm số lần chuyển; bảo toàn số dư từng người và tổng tiền. | UC-23 |
| FR-032 | Thông báo tất toán | Hệ thống. | Mỗi người chỉ nhận tham chiếu khoản thuộc phạm vi được xem khi phiếu được ghi nhận hợp lệ. | UC-22, UC-23, UC-28 |
| FR-033 | Chi tiết phiếu | Người liên quan. | Xem nguồn hóa đơn, các bên, số tiền, trạng thái từng khoản; mở lại phiếu cho cùng kết quả. | UC-21, UC-22, UC-23 |
| FR-034 | Thông tin nhận tiền | Người nhận tiền. | Lưu ngân hàng, số tài khoản, mã QR; mở lại được; người khác không sửa thay. | UC-24 |
| FR-035 | Xem và sao chép | Bên phải trả. | Sao chép đúng số tài khoản và số tiền hiển thị; quyền xem theo Q-12. | UC-25 |
| FR-036 | Mở ứng dụng ngân hàng | Bên phải trả. | Điều hướng ra app ngân hàng nếu thiết bị hỗ trợ; nếu không vẫn xem và sao chép được; quay lại không tự đánh dấu đã trả. | UC-25 |
| FR-037 | Báo đã trả | Bên phải trả. | Khoản chuyển sang chờ xác nhận nhận; không tự hoàn tất tất toán. | UC-26 |
| FR-038 | Xác nhận đã nhận | Bên nhận tiền. | Khoản chỉ hoàn tất khi bên nhận xác nhận; thao tác lặp không ghi hai lần. | UC-27 |
| FR-039 | Theo dõi trạng thái | Hai bên của khoản chuyển. | Phân biệt chưa báo trả, đã báo trả, đã xác nhận nhận; hai bên cùng thấy trạng thái hiện hành. Không trình bày đây là xác thực giao dịch ngân hàng. | UC-26, UC-27 |
| FR-040 | Sự kiện nghiệp vụ | Hệ thống. | Tạo thông báo khi cần nhận phần, hóa đơn được xác nhận, đề nghị được duyệt hoặc có khoản phải trả; mở đúng đối tượng nếu người nhận còn quyền. | UC-28 |
| FR-041 | Gửi qua FCM | Hệ thống. | Thiết bị có quyền thông báo nhận sự kiện thử; lỗi FCM không đảo ngược hóa đơn hay tất toán đã lưu. | UC-28 |
| FR-042 | Xem thông báo | Người nhận thông báo. | Xem nội dung và vào đối tượng liên quan; kiểm tra quyền lại khi mở, không lộ dữ liệu nhóm đã mất quyền. | UC-28 |

#### 3.2.2. Đặc tả yêu cầu phi chức năng

Các yêu cầu có nguồn chính thức từ Proposal được nêu thẳng. Số liệu hiệu năng và độ chính xác là **tiêu chí đề xuất**, cần nhóm chốt cấu hình đo trước nghiệm thu.

| Mã | Yêu cầu | Tiêu chí kiểm tra |
| --- | --- | --- |
| NFR-001 | Xác thực và truyền tin: REST API dùng HTTPS và JWT; token không hợp lệ không truy cập được nghiệp vụ cần tài khoản. | Gọi API với token thiếu hoặc hết hạn; kiểm tra bị từ chối và dữ liệu không đổi. |
| NFR-002 | Phân quyền dữ liệu: chỉ người liên quan xem dữ liệu cá nhân và nhóm; backend kiểm tra quyền kể cả khi gọi API trực tiếp. | Dùng tài khoản khác gọi mã hóa đơn, nhóm, phiếu và truy vấn tìm kiếm; không trả dữ liệu ngoài quyền. |
| NFR-003 | Quyền riêng tư OCR: OCR và tách dòng chạy trên thiết bị, không gửi ảnh lên dịch vụ AI đám mây. | Theo dõi lưu lượng mạng khi OCR; kiểm tra cấu hình SDK; quét được ngoại tuyến. |
| NFR-004 | Dữ liệu khách lưu cục bộ; các chức năng khách và OCR hoạt động ngoại tuyến. | Tạo, xem, tra cứu dữ liệu khách ở chế độ máy bay và sau khi mở lại ứng dụng. |
| NFR-005 | Tương thích Android: kiểm thử mục tiêu trên Android 8.0 trở lên. | Cài APK và chạy luồng chính trên Android 8.0 và một phiên bản mới hơn do nhóm chọn. |
| NFR-006 | Tiền tệ và bảo toàn tổng: lưu VND nguyên; thành tiền bằng đơn giá nhân số lượng; tổng phần hưởng bằng tổng dòng; không có tự nợ. | Kiểm thử dòng nhiều người hưởng, tiền lẻ VND, đối chiếu tổng. Cách chia theo Q-01. |
| NFR-007 | Nhất quán trạng thái (đề xuất): ghi hóa đơn, duyệt phân bổ và cập nhật khoản chuyển là nguyên tử; yêu cầu gửi lặp không tạo bản ghi tài chính trùng. | Gửi lặp, gửi đồng thời, ngắt mạng lúc ghi; chỉ có một kết quả hợp lệ, không ghi dở. |
| NFR-008 | Phản hồi OCR: Proposal yêu cầu kết quả trong vài giây. Đề xuất p95 ≤ 5 giây cho ảnh rõ trên Android RAM 3 GB, chưa phải SLA. | Chốt tập từ 30 ảnh trở lên và thiết bị đo; ghi thời gian từ lúc nhận dạng đến bảng kiểm tra, tách riêng thời gian tải mô hình lần đầu. |
| NFR-009 | Hiệu năng tra cứu (đề xuất): p95 ≤ 2 giây với 10.000 dòng hàng trong quyền. | Chạy bộ truy vấn có dấu, không dấu, gần đúng và có bộ lọc; báo cấu hình, thời gian, tỷ lệ lỗi. |
| NFR-010 | Chất lượng nhận dạng: cho xem và sửa mọi trường trước xác nhận; độ chính xác đo trên bộ ảnh mẫu, Proposal chưa chốt ngưỡng đạt. | So tên, giá, số lượng với dữ liệu chuẩn; báo tỷ lệ từng trường, không tự khẳng định kết quả đúng. |
| NFR-011 | Khả năng sử dụng (dẫn xuất): nhãn rõ, tổng tiền và trạng thái dễ phân biệt, lỗi chỉ đúng trường và cách sửa. | Chạy kịch bản tác vụ trên Android, ghi nhận người thử hoàn thành và điểm nhầm lẫn. |
| NFR-012 | Tối ưu tất toán: phương án nhóm bảo toàn số dư ròng từng người, không có số tiền âm hay tự chuyển, hướng đến giảm số lần chuyển; không khẳng định tối thiểu toàn cục khi chưa chốt thuật toán. | Kiểm thử nợ chéo, số dư 0, dòng nhiều người; so số lần chuyển trước và sau; chứng minh bảo toàn tổng. |
| NFR-013 | Triển khai và vận hành: FastAPI/PostgreSQL đóng gói Docker trên Linux, có health check, log cơ bản và APK thử nghiệm. | Khởi động môi trường sạch, gọi health và API chính, xem log lỗi không cần đọc nội dung hóa đơn. |
| NFR-014 | Sao lưu và khôi phục: có sao lưu PostgreSQL và thử khôi phục; lịch lưu, RPO/RTO chưa chốt. | Khôi phục bản sao vào môi trường riêng, đối chiếu số bản ghi và liên kết hóa đơn, phiếu. |
| NFR-015 | Thông báo tin cậy (đề xuất): lỗi hoặc mất quyền FCM không làm mất dữ liệu nghiệp vụ; mở đối tượng phải lấy trạng thái hiện hành và kiểm tra quyền lại. | Tắt quyền thông báo, ngắt mạng, hoàn thành nghiệp vụ rồi mở lại; dữ liệu đúng và không tạo phiếu trùng. |
| NFR-016 | Bảo vệ thông tin xác thực (đề xuất): không lưu mật khẩu dạng rõ; không ghi JWT, mật khẩu hay tài khoản đầy đủ vào log; lưu token bằng cơ chế an toàn của Android. | Rà soát lưu trữ, log, phản hồi lỗi; tài khoản khác trên cùng thiết bị không thấy dữ liệu phiên trước. |

**Quy tắc nghiệp vụ dùng chung**

- **BR-01.** Một hóa đơn gồm nhiều dòng (tên, đơn giá, số lượng). Người trả mặc định là người nhập hoặc quét, tức chủ hóa đơn.
- **BR-02.** Mỗi dòng có một hoặc nhiều người hưởng. Thành tiền bằng đơn giá nhân số lượng và tổng phần hưởng phải bằng thành tiền.
- **BR-03.** Phần người trả tự hưởng không sinh khoản nợ với chính mình.
- **BR-04.** Hóa đơn chỉ chính thức sau khi chủ xác nhận. OCR, phân loại và gợi ý không tự xác nhận.
- **BR-05.** Hóa đơn có thể tạo ở phạm vi cá nhân. Chỉ khi cần thành viên nhận phần mới gửi vào nhóm; phần thành viên đề nghị phải được chủ duyệt.
- **BR-06.** Chỉ hóa đơn đã xác nhận mới vào tất toán. Đề nghị chưa duyệt không phải căn cứ đã chấp thuận.
- **BR-07.** Tất toán nhóm tính trên toàn nhóm nhằm giảm số lần chuyển và bảo toàn khoản phải trả, phải nhận của mọi người.
- **BR-08.** ExMa không giữ tiền hay thực hiện giao dịch. Báo đã trả và xác nhận đã nhận là hai thao tác do hai bên tự thực hiện.
- **BR-09.** Khách dùng dữ liệu cục bộ. Nhóm và đồng bộ yêu cầu tài khoản.
- **BR-10.** MVP dùng VND nguyên. OCR, phân tích và gợi ý chạy trên thiết bị, không dùng AI đám mây.

#### 3.2.3. Các quyết định cần nhóm chốt

Những điểm dưới đây Proposal chưa quyết hoặc chưa đủ chi tiết. Cột “Phương án tạm” là cách đặc tả luồng để kiểm thử, nhóm cần duyệt hoặc thay thế trước khi đóng yêu cầu.

| Mã | Câu hỏi | Phương án tạm | Ảnh hưởng |
| --- | --- | --- | --- |
| Q-01 | Chia tiền từng dòng theo cách nào, dư VND xử lý ra sao? | Chia đều cho người hưởng, chia nguyên VND, phần dư 1 VND phân theo thứ tự định danh ổn định. | FR-012; UC-08, 10, 21, 22, 23 |
| Q-02 | Tất toán theo cặp có cần cả hai bên đồng ý trước khi lập phiếu? | Người lập xem và xác nhận đề xuất; chỉ phát hành phiếu khi điều kiện đồng ý được chốt và đáp ứng. | UC-22, 23 |
| Q-03 | Sửa hoặc xóa hóa đơn đã xác nhận, đã vào phiếu thì xử lý thế nào? | Chưa đặc tả sửa/xóa chính thức; phiếu giữ snapshot; nguồn đổi khi đang lập phiếu thì tính lại. | UC-10, 18, 20, 22, 23 |
| Q-04 | Có cho đổi người trả mặc định? Người hưởng chưa có tài khoản được định danh ra sao? | Chủ là người trả; khách dùng nhãn cục bộ, không tự liên kết với tài khoản. | UC-01, 05, 08 |
| Q-05 | Gửi hóa đơn vào nhóm trước hay sau khi xác nhận? Khi nào coi phân bổ đầy đủ? | Gửi bản đang rà soát để thu thập đề nghị; chỉ tính nợ khi chủ xác nhận và phần dùng đã duyệt. | UC-18, 19, 20, 21 |
| Q-06 | Thống kê chi tiêu tính theo người trả hay người hưởng? | Mặc định là phần hưởng đã xác nhận của chính người dùng theo ngày mua; số ứng trả hiện riêng, không cộng chung. | UC-14 |
| Q-07 | Ai được thêm, xóa thành viên, rời nhóm và xem dữ liệu cũ? | Người tạo thêm tài khoản có sẵn; lời mời, xóa, rời nhóm chưa chốt và không tự tạo tính năng. | UC-15, 16, 17, 18 |
| Q-08 | Dữ liệu khách chuyển sang tài khoản và xung đột đồng bộ giải quyết thế nào? | Không tự nhập dữ liệu khách; từ chối ghi phiên bản cũ và cho tải lại; ngoại tuyến chỉ đọc. | UC-03, 04 |
| Q-09 | Định danh đăng ký, yêu cầu mật khẩu, vòng đời JWT? | Email và mật khẩu, tên hiển thị; xác minh email và khôi phục mật khẩu chưa thuộc MVP đã chốt. | UC-02, 03 |
| Q-10 | Có cho trả một phần, báo nhầm, từ chối đã nhận? | Mỗi khoản chuyển nguyên số tiền: chưa báo trả → chờ xác nhận → đã nhận. | UC-26, 27 |
| Q-11 | Ngưỡng khớp tên, xử lý điểm hòa, tần suất gợi ý? | Chỉ chốt phương pháp chuẩn hóa, khớp gần, xếp hạng; tham số do nhóm chọn cùng bộ dữ liệu nghiệm thu. | UC-09, 12, 13; NFR-009, 010 |
| Q-12 | Ai được xem toàn bộ hóa đơn nhóm và thông tin ngân hàng? | Nhóm đang tham gia xem hóa đơn đã chia sẻ; thông tin nhận tiền chỉ lộ trong khoản liên quan. | UC-11, 17, 25 |
| Q-13 | Có đa tiền tệ? | Chỉ VND nguyên. | Mọi phép tính và giao diện tiền |
| Q-14 | Ảnh hóa đơn có sao lưu máy chủ không, giữ bao lâu? | Ảnh lưu cục bộ; đồng bộ chỉ bảo đảm dữ liệu có cấu trúc. | UC-04, 06, 11; NFR-003, 014 |
| Q-15 | Chỉ tiêu hiệu năng, độ chính xác, RPO/RTO, lịch backup? | Số trong NFR chỉ là đề xuất, đo thử và thống nhất trước nghiệm thu. | NFR-008, 009, 010, 014 |
| Q-16 | Thuật toán nhóm có phải tìm số lần chuyển nhỏ nhất toàn cục? | Ghép người số dư âm với số dư dương để giảm lần chuyển; chưa cam kết tối ưu toàn cục. | UC-23; NFR-012 |

<a id="muc-3-3"></a>

### 3.3. Trạng thái và điều kiện chuyển

![Hình 3.1. Vòng đời trạng thái của hóa đơn, đề nghị, khoản chuyển và phiếu tất toán.](../images/nqh_trang-thai.svg)

| Đối tượng | Chuyển trạng thái | Điều kiện và phản hồi |
| --- | --- | --- |
| Hóa đơn | Đang rà soát → Đã xác nhận | Chủ kiểm tra dòng, tổng phân bổ và quyền, rồi chủ động xác nhận. Thiếu dữ liệu thì giữ ở bước rà soát và chỉ ra chỗ cần sửa. Sửa hoặc hủy sau xác nhận chưa đặc tả (Q-03). |
| Đề nghị thụ hưởng | Chờ duyệt → Chấp thuận hoặc Từ chối | Chỉ chủ hóa đơn quyết định. Chỉ đề nghị đã chấp thuận mới vào phân bổ làm căn cứ nợ. |
| Khoản chuyển | Chưa báo trả → Đã báo trả (chờ xác nhận) → Đã xác nhận nhận | Chỉ bên trả báo và chỉ bên nhận xác nhận. Mở app ngân hàng hoặc nhận push không đổi trạng thái. Thao tác lặp không ghi hai lần. |
| Phiếu tất toán | Đề xuất → Hiệu lực → Hoàn tất | Phát hành khi điều kiện đồng ý (Q-02) được chốt và đáp ứng. Hoàn tất khi mọi khoản trong phiếu đã được xác nhận nhận. |
| Thông báo | Gửi → Mở | Không tự thay đổi dữ liệu nghiệp vụ. Khi mở phải lấy trạng thái mới nhất và kiểm tra quyền lại. |

**Cách kiểm tra phép tính.** Với mỗi dòng, lấy đơn giá nhân số lượng rồi đối chiếu tổng các phần hưởng với thành tiền. Phần người trả tự hưởng chỉ nằm trong chi tiêu cá nhân, không thành nợ. Số dư ròng của một người bằng tổng đã ứng trừ tổng phần hưởng hợp lệ, và tổng số dư của cả tập phải bằng 0. Mỗi khoản chuyển trong phiếu phải giải thích được từ danh sách hóa đơn nguồn.

![Hình 3.2. Tối ưu tất toán nhóm: A nợ B 100.000 ₫, B nợ C 100.000 ₫.](../images/nqh_vi-du-bu-tru.svg)

<a id="muc-3-4"></a>

### 3.4. Ma trận quyền theo ngữ cảnh

| Thao tác | Người thực hiện | Kiểm tra tại thời điểm thao tác |
| --- | --- | --- |
| Nhập hoặc quét hóa đơn, gán người hưởng cục bộ | Khách hoặc người có tài khoản (vai chủ hóa đơn) | Khách dùng dữ liệu cục bộ; vào nhóm hoặc đồng bộ thì chuyển sang xác thực. |
| Tạo nhóm, thêm thành viên | Người đã đăng nhập; người tạo hoặc quản lý nhóm khi thêm người | Kiểm tra phiên, quyền thêm (Q-07), tài khoản tồn tại và chưa là thành viên. |
| Gửi hóa đơn vào nhóm | Chủ hóa đơn là thành viên nhóm đích | Chủ đúng là chủ; nhóm hợp lệ; phiên bản hóa đơn chưa đổi. |
| Đề nghị nhận phần | Thành viên nhóm, chỉ cho phần của chính mình | Hóa đơn còn nhận đề nghị; người gửi còn quyền; dòng chưa bị khóa. |
| Duyệt, xác nhận hóa đơn | Chủ hóa đơn | Quyền chủ độc lập với quyền thành viên nhóm; kiểm tra đúng phiên bản nguồn. |
| Xem tổng hợp công nợ, lập tất toán | Người liên quan có quyền với hóa đơn | Chỉ hóa đơn đã xác nhận, chưa nằm trong phiếu hiệu lực; tính lại khi nguồn đổi. |
| Lưu thông tin nhận tiền | Chính chủ tài khoản | Không dựa vào mã người dùng do client gửi để cấp quyền. |
| Báo đã trả | Bên phải trả của khoản | Đúng bên trả; trạng thái và phiên bản khoản còn hợp lệ. |
| Xác nhận đã nhận | Bên nhận của khoản | Đúng bên nhận; khoản đang chờ; chưa ghi nhận lần nào. |
| Mở từ thông báo, tìm kiếm, liên kết cũ | Người còn quyền với đối tượng | Truy xuất lại quyền hiện tại; người mất quyền thấy lý do và không thấy dữ liệu. |

<a id="muc-4"></a>

## 4. Đặc tả yêu cầu

<a id="muc-4-1"></a>

### 4.1. Sơ đồ Use Case

Ranh giới ExMa gồm ứng dụng Android, dữ liệu cục bộ, OCR trên thiết bị và backend nghiệp vụ. FastAPI, PostgreSQL và ML Kit nằm trong ranh giới nên không vẽ như tác nhân. FCM và ứng dụng ngân hàng là hệ thống bên ngoài, vẽ bằng nét đứt vì chỉ hỗ trợ. Mô hình có 28 Use Case chia thành bốn nhóm nghiệp vụ. Sơ đồ không dùng include/extend để diễn tả thứ tự nhập, gán, xác nhận, tất toán. Trình tự được viết trong đặc tả ở mục 4.2, và các đường nối không thay cho kiểm tra quyền tại từng Use Case.

#### 4.1.1. Khách và tài khoản

![Hình 4.1. Khách và tài khoản (UC-01 đến UC-04).](../images/nqh_uc-khach-tai-khoan.svg)

#### 4.1.2. Hóa đơn, tính năng thông minh và tra cứu

![Hình 4.2. Hóa đơn, tính năng thông minh và tra cứu (UC-05 đến UC-14).](../images/nqh_uc-hoa-don-tra-cuu.svg)

#### 4.1.3. Nhóm và thụ hưởng

![Hình 4.3. Nhóm và thụ hưởng (UC-15 đến UC-20).](../images/nqh_uc-nhom-thu-huong.svg)

#### 4.1.4. Công nợ, tất toán và thanh toán bên ngoài

![Hình 4.4. Công nợ, tất toán và thanh toán bên ngoài (UC-21 đến UC-28).](../images/nqh_uc-cong-no-tat-toan.svg)

<a id="muc-4-2"></a>

### 4.2. Đặc tả Use Case

Nhãn nhánh như **3a** dẫn về bước 3 của luồng chính. Mã **Q** trỏ về bảng quyết định ở mục 3.2.3. Kết quả nêu rõ dữ liệu thay đổi khi thành công và dữ liệu được giữ nguyên khi thất bại hoặc hủy.

| Use Case | Mục tiêu | FR liên quan |
| --- | --- | --- |
| UC-01 | Sử dụng chế độ khách | FR-001 |
| UC-02 | Đăng ký tài khoản | FR-002 |
| UC-03 | Quản lý phiên đăng nhập | FR-003 |
| UC-04 | Đồng bộ dữ liệu tài khoản | FR-004 |
| UC-05 | Nhập hóa đơn thủ công | FR-005, FR-006 |
| UC-06 | Quét và kiểm tra hóa đơn bằng OCR | FR-006 – FR-009 |
| UC-07 | Kiểm tra phân loại hàng hóa | FR-010 |
| UC-08 | Gán người thụ hưởng và xem phân bổ | FR-011, FR-012 |
| UC-09 | Chọn gợi ý người thụ hưởng | FR-013 |
| UC-10 | Xem lại và xác nhận hóa đơn | FR-009, FR-014 |
| UC-11 | Xem danh sách và chi tiết hóa đơn | FR-015 |
| UC-12 | Tra cứu thông minh lịch sử mua sắm | FR-016 – FR-018, FR-020 |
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
| UC-23 | Tối ưu tất toán theo nhóm | FR-031 – FR-033 |
| UC-24 | Lưu thông tin nhận tiền | FR-034 |
| UC-25 | Xem thông tin nhận tiền và mở ngân hàng | FR-035, FR-036 |
| UC-26 | Báo đã trả tiền | FR-037, FR-039 |
| UC-27 | Xác nhận đã nhận tiền | FR-038, FR-039 |
| UC-28 | Nhận và xem thông báo nghiệp vụ | FR-032, FR-040 – FR-042 |

#### 4.2.1. UC-01 · Sử dụng chế độ khách

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-01 |
| **Tên Use Case** | Sử dụng chế độ khách |
| **Tóm tắt** | Bắt đầu dùng ExMa ngay, không cần tài khoản, với dữ liệu lưu trên thiết bị. |
| **Tác nhân** | Người dùng chưa đăng nhập |
| **Điều kiện tiên quyết** | Ứng dụng đã cài và còn vùng lưu trữ cục bộ. |
| **Kết quả** | Phiên khách được mở, hóa đơn lưu trên thiết bị và chưa chia sẻ lên máy chủ. |
| **Kịch bản chính** | 1. Người dùng mở ứng dụng và chọn chế độ khách.<br>2. Hệ thống nói rõ dữ liệu lưu tại máy, nhóm và đồng bộ cần tài khoản, rồi mở kho dữ liệu khách.<br>3. Người dùng nhập hoặc quét hóa đơn qua UC-05 hoặc UC-06.<br>4. Hệ thống cho gán người hưởng cục bộ (UC-08), không yêu cầu nhóm.<br>5. Người dùng kiểm tra và xác nhận theo UC-10.<br>6. Hệ thống ghi hóa đơn vào kho khách trong một lần lưu hợp lệ.<br>7. Người dùng mở lại danh sách hoặc tra cứu và thấy dữ liệu đã lưu. |
| **Kịch bản phụ** | **2a. Không mở được bộ nhớ.** Báo không lưu được, không báo tạo thành công; người dùng giải phóng dung lượng rồi thử lại.<br>**3a. Không có mạng.** Vẫn nhập và OCR được khi thiết bị đủ tài nguyên; không gọi chức năng nhóm.<br>**4a. Chọn nhóm hoặc đồng bộ.** Yêu cầu đăng ký hoặc đăng nhập; người dùng hủy thì quay về chế độ khách, không tự chuyển dữ liệu.<br>**5a. Hủy bản đang nhập.** Không tạo hóa đơn chính thức; chính sách lưu nháp bền vững chờ nhóm chốt.<br>**7a. Đăng nhập sau khi dùng khách.** Dữ liệu khách không tự gắn vào tài khoản (Q-08). |
| **Ràng buộc phi chức năng** | NFR-003, NFR-004, NFR-005, NFR-016. Kiểm tra bằng cách tạo, đóng, mở lại ứng dụng ở chế độ máy bay. |
| **Yêu cầu chức năng liên quan** | FR-001 |

#### 4.2.2. UC-02 · Đăng ký tài khoản

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-02 |
| **Tên Use Case** | Đăng ký tài khoản |
| **Tóm tắt** | Tạo danh tính để dùng nhóm, đồng bộ và dữ liệu tài khoản. Email và mật khẩu là phương án tạm, chưa chốt trong Proposal (Q-09). |
| **Tác nhân** | Người dùng chưa có tài khoản |
| **Điều kiện tiên quyết** | Thiết bị kết nối được backend. Phương thức định danh đã chọn theo Q-09. |
| **Kết quả** | Một tài khoản duy nhất được tạo, chưa có quyền xem dữ liệu của ai khác và chưa nhập dữ liệu khách. |
| **Kịch bản chính** | 1. Người dùng chọn đăng ký từ màn hình bắt đầu hoặc khi vào chức năng cần tài khoản.<br>2. Hệ thống hiển thị các trường tên hiển thị, email, mật khẩu và nhập lại mật khẩu.<br>3. Người dùng nhập và gửi yêu cầu.<br>4. Hệ thống kiểm tra trường bắt buộc, định dạng email và độ khớp mật khẩu.<br>5. Backend chuẩn hóa định danh, kiểm tra chưa tồn tại và bảo vệ thông tin xác thực trước khi lưu.<br>6. Hệ thống tạo tài khoản đúng một lần, thông báo kết quả và chuyển sang đăng nhập (UC-03). |
| **Kịch bản phụ** | **3a. Hủy.** Quay về màn trước, không lưu mật khẩu hay tài khoản dở dang.<br>**4a. Thiếu hoặc sai dữ liệu.** Chỉ rõ trường cần sửa, giữ các trường không nhạy cảm, quay lại bước 3.<br>**5a. Email đã tồn tại hoặc hai yêu cầu đồng thời.** Từ chối tạo trùng, gợi ý đăng nhập, không lộ dữ liệu tài khoản.<br>**6a. Mất phản hồi.** Báo kết quả chưa rõ; thử lại phải kiểm tra danh tính thay vì tạo hai tài khoản.<br>**6b. Nhóm chọn xác minh email.** Thêm trạng thái chờ xác minh trước khi cho đăng nhập (Q-09). |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-016. |
| **Yêu cầu chức năng liên quan** | FR-002 |

#### 4.2.3. UC-03 · Quản lý phiên đăng nhập

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-03 |
| **Tên Use Case** | Quản lý phiên đăng nhập |
| **Tóm tắt** | Xác thực để vào dữ liệu tài khoản, xử lý phiên hết hạn và kết thúc phiên mà không lẫn dữ liệu giữa các người dùng. |
| **Tác nhân** | Người dùng có tài khoản |
| **Điều kiện tiên quyết** | Tài khoản tồn tại và có kết nối khi xác thực. Kết thúc phiên cần một phiên hiện hành. |
| **Kết quả** | Đăng nhập thành công có phiên JWT đúng chủ thể. Kết thúc phiên xóa thông tin phiên trên thiết bị. |
| **Kịch bản chính** | 1. Người dùng chọn đăng nhập, nhập email và mật khẩu.<br>2. Hệ thống kiểm tra đầu vào và gửi qua HTTPS tới backend.<br>3. Backend xác thực và chỉ cấp JWT khi hợp lệ.<br>4. Ứng dụng lưu phiên bằng cơ chế an toàn của Android và gắn kho tài khoản đúng danh tính.<br>5. Hệ thống mở không gian tài khoản, không tự nhập dữ liệu khách.<br>6. Người dùng vào một chức năng cần tài khoản. Hệ thống gửi JWT và backend kiểm tra quyền trên tài nguyên đích.<br>7. Hệ thống trả kết quả trong phạm vi được cấp quyền. |
| **Kịch bản phụ** | **2a. Thiếu dữ liệu.** Báo trường cần nhập, không gửi yêu cầu rỗng.<br>**3a. Sai thông tin.** Thông báo chung, không tiết lộ tài khoản có tồn tại; cho thử lại hoặc dùng khách.<br>**3b. Không kết nối được.** Không tạo phiên giả; cho tiếp tục ở chế độ khách.<br>**6a. JWT hết hạn.** Từ chối ghi, yêu cầu đăng nhập lại; không tự phát lại lệnh tài chính chưa rõ kết quả.<br>**7a. Kết thúc phiên.** Xóa token cục bộ, ẩn kho tài khoản, về màn bắt đầu; thu hồi phía máy chủ theo Q-09.<br>**7b. Đổi tài khoản.** Tách cache, không hiển thị hóa đơn của người trước. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-016. |
| **Yêu cầu chức năng liên quan** | FR-003 |

#### 4.2.4. UC-04 · Đồng bộ dữ liệu tài khoản

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-04 |
| **Tên Use Case** | Đồng bộ dữ liệu tài khoản |
| **Tóm tắt** | Truy cập hóa đơn, nhóm và phiếu của tài khoản trên nhiều thiết bị, phân biệt dữ liệu đã lưu máy chủ với dữ liệu cục bộ. |
| **Tác nhân** | Người dùng đã đăng nhập |
| **Điều kiện tiên quyết** | JWT hợp lệ, backend khả dụng, dữ liệu cần đồng bộ đã thuộc tài khoản. Ảnh và dữ liệu khách theo Q-08, Q-14. |
| **Kết quả** | Thiết bị hiển thị trạng thái mà máy chủ đã xác nhận, không nhân bản và không ghi đè mù dữ liệu mới hơn. |
| **Kịch bản chính** | 1. Người dùng mở dữ liệu tài khoản hoặc yêu cầu làm mới.<br>2. Hệ thống xác định danh tính phiên và phạm vi cần đồng bộ.<br>3. Ứng dụng xin trạng thái mới từ backend qua HTTPS và JWT.<br>4. Backend kiểm tra quyền, lấy các bản ghi thuộc tài khoản hoặc nhóm được phép và trả trạng thái hiện hành.<br>5. Ứng dụng đối chiếu theo mã bản ghi, cập nhật cache tách theo tài khoản, không tạo bản sao cho cùng mã.<br>6. Hệ thống hiển thị thời điểm và kết quả cập nhật.<br>7. Người dùng mở cùng tài khoản trên thiết bị khác và thấy bản ghi đã lưu đúng quyền. |
| **Kịch bản phụ** | **3a. Mất mạng.** Báo dữ liệu có thể chưa mới, cho đọc cache nếu có, không khẳng định nhóm hay phiếu vừa cập nhật.<br>**4a. Mất quyền nhóm.** Không trả dữ liệu mới của nhóm; cache không dùng tiếp để thực hiện lệnh có quyền.<br>**5a. Bản ghi bị sửa đồng thời.** Từ chối ghi phiên bản cũ, yêu cầu tải lại, chưa tự động hợp nhất dữ liệu tài chính (Q-08).<br>**6a. Dữ liệu khách.** Giữ kho riêng, chờ quy trình chuyển do nhóm chốt, không tự tải lên.<br>**6b. Thiết bị khác chưa có ảnh gốc.** Vẫn xem dữ liệu có cấu trúc, báo ảnh chưa sẵn sàng (Q-14). |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-007, NFR-015. |
| **Yêu cầu chức năng liên quan** | FR-004 |

#### 4.2.5. UC-05 · Nhập hóa đơn thủ công

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-05 |
| **Tên Use Case** | Nhập hóa đơn thủ công |
| **Tóm tắt** | Nhập thông tin hóa đơn và các dòng hàng, đặt chủ là người trả mặc định, chuẩn bị gán người hưởng và xác nhận. |
| **Tác nhân** | Chủ hóa đơn (khách hoặc người đã đăng nhập) |
| **Điều kiện tiên quyết** | Có kho khách hoặc phiên tài khoản hợp lệ. Chưa cần có nhóm. |
| **Kết quả** | Có dữ liệu hóa đơn đang rà soát (chưa chính thức), thành tiền tính lại từ các dòng hợp lệ. |
| **Kịch bản chính** | 1. Người dùng chọn tạo hóa đơn bằng nhập tay.<br>2. Hệ thống mở biểu mẫu ngày mua, nơi mua, danh sách dòng và đặt người dùng hiện tại là chủ và người trả mặc định.<br>3. Người dùng thêm dòng với tên hàng, đơn giá VND và số lượng.<br>4. Hệ thống kiểm tra tên không rỗng, giá không âm, số lượng dương rồi tính thành tiền từng dòng.<br>5. Người dùng sửa hoặc bỏ dòng, kiểm tra ngày và nơi mua, xem phân loại gợi ý (UC-07).<br>6. Hệ thống tính tổng, hiển thị lỗi còn lại và cho chuyển sang gán người hưởng (UC-08) hoặc gửi nhóm (UC-18).<br>7. Người dùng chọn xem lại và đi tiếp tới UC-10. Cuối use case này chưa có hóa đơn chính thức. |
| **Kịch bản phụ** | **3a. Giá hoặc số lượng sai.** Đánh dấu ô, không đưa giá trị lỗi vào tổng.<br>**4a. Phép nhân vượt miền lưu trữ hoặc số lượng lẻ.** Chặn xác nhận và yêu cầu sửa (số lượng lẻ theo Q-01).<br>**5a. Hủy toàn bộ.** Hỏi bỏ dữ liệu nếu đã có thay đổi; sau khi đồng ý không sinh hóa đơn hay công nợ.<br>**6a. Không có nhóm.** Vẫn cho gán trực tiếp và xem lại, không ép tạo nhóm.<br>**7a. Muốn đổi người trả hoặc sửa hóa đơn đã chính thức.** Báo quy tắc đang chờ Q-03, Q-04, không âm thầm đổi nguồn công nợ. |
| **Ràng buộc phi chức năng** | NFR-004, NFR-006, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-005, FR-006 |

#### 4.2.6. UC-06 · Quét và kiểm tra hóa đơn bằng OCR

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-06 |
| **Tên Use Case** | Quét và kiểm tra hóa đơn bằng OCR |
| **Tóm tắt** | Nhận chữ ngay trên thiết bị, tách dòng bằng regex/heuristic và để chủ sửa trước khi gán người hưởng hoặc xác nhận. |
| **Tác nhân** | Chủ hóa đơn (khách hoặc người đã đăng nhập) |
| **Điều kiện tiên quyết** | Có ảnh hóa đơn hoặc camera được cấp quyền. ML Kit và tài nguyên liên quan sẵn sàng. |
| **Kết quả** | Dữ liệu đã được rà soát ở trạng thái đang rà soát. Ảnh không gửi lên AI đám mây và chưa có hóa đơn chính thức. |
| **Kịch bản chính** | 1. Người dùng chọn quét hóa đơn, chụp hoặc chọn ảnh.<br>2. Hệ thống kiểm tra quyền, khả năng đọc ảnh và hiển thị ảnh để người dùng bắt đầu nhận dạng.<br>3. ML Kit nhận văn bản trên thiết bị, ứng dụng hiện trạng thái đang xử lý.<br>4. Bộ phân tích tách tên hàng, giá, số lượng; phần chưa xác định để người dùng bổ sung.<br>5. Hệ thống hiện ảnh hoặc văn bản tham chiếu cùng bảng dòng hàng, tổng tính được và các trường cần kiểm tra.<br>6. Người dùng đối chiếu, sửa tên, giá, số lượng, ngày, nơi mua, thêm hoặc bỏ dòng không phải hàng hóa. Hệ thống tính lại và cho kiểm tra phân loại (UC-07).<br>7. Người dùng chấp nhận dữ liệu và chuyển sang gán người hưởng (UC-08) hoặc thu thập qua nhóm.<br>8. Hóa đơn chính thức chỉ được tạo khi người dùng thực hiện UC-10. |
| **Kịch bản phụ** | **2a. Từ chối camera hoặc ảnh không đọc được.** Hướng dẫn cấp quyền, chọn ảnh khác hoặc nhập tay; không đưa ảnh đi xử lý ở nơi khác.<br>**3a. Thiếu tài nguyên nhận dạng.** Báo rõ, cho thử lại hoặc nhập tay; không giả kết quả thành công.<br>**4a. Không nhận được dòng, hoặc nhầm tổng, thuế, giảm giá.** Hiện dữ liệu thô và yêu cầu sửa; Proposal chưa chốt phân bổ thuế hay chiết khấu nên không tự thêm tiền.<br>**5a. Tổng OCR khác tổng các dòng.** Cảnh báo để chủ đối chiếu, không tự sửa đơn giá cho khớp.<br>**6a. Trường tiền hoặc số lượng sai.** Giữ dữ liệu đang sửa, chưa cho xác nhận chính thức.<br>**7a. Hủy hoặc quét lại.** Cho bỏ dữ liệu chưa xác nhận, không nhân bản hóa đơn hay công nợ. |
| **Ràng buộc phi chức năng** | NFR-003, NFR-004, NFR-008, NFR-010, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-006 – FR-009 |

#### 4.2.7. UC-07 · Kiểm tra phân loại hàng hóa

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-07 |
| **Tên Use Case** | Kiểm tra phân loại hàng hóa |
| **Tóm tắt** | Gợi ý phân loại bằng từ khóa để chủ kiểm tra và chỉnh trước khi xác nhận. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có dòng hàng đang rà soát và bộ từ khóa phân loại cục bộ. |
| **Kết quả** | Mỗi dòng có phân loại đã được chủ xem hoặc ở trạng thái chưa phân loại. Tổng tiền không đổi. |
| **Kịch bản chính** | 1. Người dùng nhập hoặc nhận dạng tên dòng hàng trong UC-05 hoặc UC-06.<br>2. Hệ thống chuẩn hóa tên và đối chiếu bộ từ khóa trên thiết bị.<br>3. Dòng có từ khóa phù hợp được gợi ý phân loại và gắn nhãn “gợi ý”.<br>4. Người dùng xem phân loại từng dòng trong biểu mẫu kiểm tra.<br>5. Người dùng giữ phân loại hoặc chọn loại khác trong danh sách hỗ trợ.<br>6. Hệ thống cập nhật phân loại, giữ nguyên tên gốc, giá, số lượng và tổng.<br>7. Phân loại được lưu chính thức cùng UC-10. |
| **Kịch bản phụ** | **2a. Tên rỗng hoặc OCR chưa sửa.** Yêu cầu hoàn chỉnh tên, không phân loại từ dữ liệu lỗi.<br>**3a. Không khớp hoặc khớp nhiều loại.** Để chưa phân loại hoặc để người dùng chọn; không khẳng định độ chính xác chưa đo.<br>**5a. Hủy đổi.** Giữ phân loại trước đó.<br>**6a. Tên đổi sau khi phân loại.** Cho rà soát lại, không ghi đè lựa chọn thủ công mà không báo.<br>**7a. Muốn tự tạo bộ từ khóa.** Ngoài phạm vi, không thêm màn quản lý phân loại. |
| **Ràng buộc phi chức năng** | NFR-003, NFR-010, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-010 |

#### 4.2.8. UC-08 · Gán người thụ hưởng và xem phân bổ

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-08 |
| **Tên Use Case** | Gán người thụ hưởng và xem phân bổ |
| **Tóm tắt** | Gán trực tiếp một hoặc nhiều người hưởng cho mỗi dòng và bảo toàn tổng phân bổ. Nhóm không phải điều kiện tiên quyết. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có dòng hàng hợp lệ đang rà soát. Chủ có quyền chỉnh phần hưởng. Nhãn người liên quan theo Q-04. |
| **Kết quả** | Danh sách người hưởng và số tiền từng người được chủ xem lại. Chưa tạo nợ có hiệu lực khi hóa đơn chưa xác nhận. |
| **Kịch bản chính** | 1. Chủ mở mục người thụ hưởng của một dòng.<br>2. Hệ thống hiển thị tên hàng, đơn giá, số lượng, thành tiền và danh sách người liên quan.<br>3. Chủ chọn một hoặc nhiều người hưởng (kể cả chính mình), có thể tham khảo gợi ý ở UC-09.<br>4. Hệ thống loại lựa chọn trùng và tính phần hưởng theo Q-01.<br>5. Hệ thống hiện số tiền từng người, phần chủ tự hưởng và tổng kiểm tra so với thành tiền dòng.<br>6. Chủ điều chỉnh rồi áp dụng; lặp lại cho các dòng khác.<br>7. Hệ thống hiện tổng phân bổ cả hóa đơn, dòng chưa đủ người hưởng và phần nợ dự kiến. Phần người trả tự hưởng không sinh khoản tự nợ.<br>8. Chủ đi tiếp tới UC-10 hoặc gửi nhóm (UC-18) để làm rõ phần chưa nhớ. |
| **Kịch bản phụ** | **3a. Không nhớ người hưởng.** Để phần chờ xác định và gửi nhóm nếu đã đăng nhập; không tự chia cho cả nhóm.<br>**3b. Khách chọn người chưa có tài khoản.** Dùng nhãn cục bộ, không hứa người đó nhận thông báo hay quyền truy cập.<br>**4a. Dòng 100.000 ₫ chia ba.** Theo Q-01 đề xuất 33.334 / 33.333 / 33.333 theo thứ tự ổn định; nhóm cần xác nhận trước nghiệm thu.<br>**5a. Tổng phân bổ lệch hoặc không có người hưởng.** Báo lỗi, không đưa dòng vào phép tính nợ hợp lệ.<br>**6a. Không phải chủ hoặc nguồn đã khóa (Q-03).** Từ chối ghi, yêu cầu tải trạng thái mới.<br>**8a. Hủy sửa.** Khôi phục lựa chọn trước đó, không tạo đề nghị hay thông báo ngoài ý muốn. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-006, NFR-007, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-011, FR-012 |

#### 4.2.9. UC-09 · Chọn gợi ý người thụ hưởng

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-09 |
| **Tên Use Case** | Chọn gợi ý người thụ hưởng |
| **Tóm tắt** | Dùng thống kê lịch sử cục bộ để bớt thao tác khi chia mặt hàng quen thuộc, không huấn luyện mô hình và không gọi AI đám mây. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có dòng hàng đang rà soát. Lịch sử chia của kho hiện tại được phép dùng cục bộ. |
| **Kết quả** | Chỉ người do chủ chọn mới được gán. Gợi ý không tự duyệt phần hưởng hay đổi số tiền. |
| **Kịch bản chính** | 1. Chủ mở danh sách người hưởng của dòng và yêu cầu xem gợi ý.<br>2. Hệ thống lấy tên hàng đã chuẩn hóa và lịch sử chia cục bộ của người dùng.<br>3. Hệ thống thống kê những người từng hưởng hàng tương tự, loại danh tính không còn dùng được.<br>4. Hệ thống trình bày gợi ý kèm dấu hiệu “dựa trên lịch sử”, không coi là người hưởng đã xác nhận.<br>5. Chủ chọn hoặc bỏ gợi ý, có thể thêm người khác.<br>6. Danh sách được chọn chuyển cho UC-08 tính phần hưởng.<br>7. Chủ áp dụng; gợi ý không được chọn không ảnh hưởng hóa đơn. |
| **Kịch bản phụ** | **2a. Chưa có lịch sử.** Hiện trạng thái không có gợi ý, tiếp tục gán tay, không tạo dữ liệu giả.<br>**3a. Nhiều tên giống nhưng khác đơn vị.** Để chủ tự quyết; ngưỡng ghép tên theo Q-11.<br>**4a. Đổi tài khoản hoặc khách.** Chỉ dùng lịch sử của kho hiện tại.<br>**5a. Từ chối hết gợi ý.** Danh sách hiện có giữ nguyên.<br>**6a. Thành viên đổi quyền.** Tải lại danh sách hợp lệ, không dùng gợi ý cũ để vượt quyền nhóm. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-003, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-013 |

#### 4.2.10. UC-10 · Xem lại và xác nhận hóa đơn

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-10 |
| **Tên Use Case** | Xem lại và xác nhận hóa đơn |
| **Tóm tắt** | Điểm kiểm soát bắt buộc giữa dữ liệu nhập hoặc nhận dạng và hóa đơn chính thức. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có dữ liệu nhập tay hoặc OCR và phần hưởng đang rà soát. Chủ có quyền xác nhận. Nếu thu thập qua nhóm, đề nghị dùng trong phép tính đã được duyệt (Q-05). |
| **Kết quả** | Thành công tạo đúng một hóa đơn chính thức có căn cứ phân bổ. Thất bại hoặc hủy giữ dữ liệu chưa chính thức và không phát sinh công nợ. |
| **Kịch bản chính** | 1. Chủ chọn xem lại hóa đơn sau khi nhập hoặc quét và xử lý phần hưởng.<br>2. Hệ thống tổng hợp ngày, nơi mua, người trả, từng dòng, phân loại, người hưởng và tổng tiền.<br>3. Hệ thống kiểm tra dữ liệu dòng, tổng phân bổ, quyền chủ và tình trạng các đề nghị cần dùng.<br>4. Chủ đối chiếu, quay lại sửa nếu cần và đọc phần nợ dự kiến.<br>5. Chủ chủ động chọn xác nhận hóa đơn chính thức.<br>6. Hệ thống kiểm tra lại nguồn rồi lưu hóa đơn, dòng và phân bổ trong một thao tác nguyên tử.<br>7. Hệ thống hiển thị hóa đơn đã xác nhận, đưa vào lịch sử và tra cứu. Chỉ phần hợp lệ được dùng tính công nợ (UC-21).<br>8. Nếu có người liên quan dùng tài khoản, hệ thống tạo thông báo theo UC-28. |
| **Kịch bản phụ** | **3a. Thiếu dòng, tên, số lượng hoặc tiền hợp lệ.** Chỉ rõ lỗi và đưa về nơi sửa, không lưu.<br>**3b. Phần hưởng chưa rõ hoặc chờ duyệt.** Cho quay về UC-08 hoặc UC-20; phần chờ duyệt không dùng tính nợ (cách xác nhận một phần theo Q-05).<br>**4a. Chủ hủy.** Không có trạng thái đã xác nhận, không tạo sự kiện hay nợ.<br>**6a. Nhấn lặp hoặc mất phản hồi.** Tra theo mã yêu cầu và tải kết quả, không tạo hai hóa đơn.<br>**6b. Hóa đơn đổi hoặc mất quyền.** Từ chối xác nhận bản cũ, yêu cầu tải và rà soát lại.<br>**7a. Muốn sửa sau xác nhận.** Đưa vào Q-03, không trình bày như chức năng đã duyệt.<br>**8a. Lỗi gửi thông báo.** Hóa đơn vẫn đã xác nhận; không lưu lại để thử gửi. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-006, NFR-007, NFR-010, NFR-011. Thử xác nhận đồng thời từ hai thiết bị: chỉ một hóa đơn được tạo. |
| **Yêu cầu chức năng liên quan** | FR-009, FR-014 |

#### 4.2.11. UC-11 · Xem danh sách và chi tiết hóa đơn

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-11 |
| **Tên Use Case** | Xem danh sách và chi tiết hóa đơn |
| **Tóm tắt** | Xem lại nguồn chi tiêu và phần hưởng. Hóa đơn của nhóm được mở qua UC-17. |
| **Tác nhân** | Người dùng khách hoặc đã đăng nhập có quyền xem |
| **Điều kiện tiên quyết** | Có kho khách hoặc phiên tài khoản. Hóa đơn nằm trong phạm vi được truy cập. |
| **Kết quả** | Hiển thị đúng dữ liệu và trạng thái hiện hành. Việc xem không xác nhận hay sửa hóa đơn. |
| **Kịch bản chính** | 1. Người dùng mở danh sách hóa đơn cá nhân hoặc chọn một hóa đơn từ kết quả tra cứu.<br>2. Hệ thống xác định kho hiện hành, lấy danh sách đúng quyền và hiển thị ngày, nơi mua, tổng, trạng thái.<br>3. Người dùng chọn hóa đơn.<br>4. Hệ thống kiểm tra quyền ngay lúc mở và lấy bản ghi hiện hành.<br>5. Hệ thống hiển thị tên gốc từng dòng, đơn giá, số lượng, thành tiền, phân loại và phần hưởng được phép xem.<br>6. Người dùng đối chiếu người trả, tổng tiền, tình trạng duyệt hoặc xác nhận. Ảnh gốc hiện nếu còn trên thiết bị và được phép.<br>7. Người dùng quay lại danh sách hoặc mở chức năng phù hợp với quyền và trạng thái. |
| **Kịch bản phụ** | **2a. Chưa có dữ liệu.** Hiện danh sách rỗng và lối tạo hóa đơn, không hiện mẫu như dữ liệu thật.<br>**4a. Không tồn tại hoặc không có quyền.** Báo không truy cập được, không lộ chi tiết qua đường dẫn hay API.<br>**5a. Hóa đơn đang rà soát.** Ghi rõ chưa chính thức và không cho tất toán.<br>**6a. Ảnh mất hoặc ở thiết bị khác.** Báo ảnh chưa sẵn sàng (Q-14), dữ liệu cấu trúc vẫn xem được.<br>**7a. Mất mạng.** Dữ liệu cache có dấu hiệu có thể cũ; lệnh cộng tác kiểm tra lại máy chủ. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-004, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-015 |

#### 4.2.12. UC-12 · Tra cứu thông minh lịch sử mua sắm

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-12 |
| **Tên Use Case** | Tra cứu thông minh lịch sử mua sắm |
| **Tóm tắt** | Tìm hàng đã mua bằng tên gần đúng, tên khác dấu hoặc hoa thường, kết hợp các bộ lọc và gợi ý hàng thường mua. |
| **Tác nhân** | Người dùng khách hoặc đã đăng nhập |
| **Điều kiện tiên quyết** | Có lịch sử trong kho được phép truy cập. Cơ chế chuẩn hóa và khớp gần đã cấu hình. |
| **Kết quả** | Trả danh sách được xếp hạng, thỏa bộ lọc, trong phạm vi quyền. Lịch sử gốc không đổi. |
| **Kịch bản chính** | 1. Người dùng mở tra cứu, nhập tên hàng hoặc xem gợi ý mặt hàng thường mua nếu có lịch sử.<br>2. Hệ thống nhận từ khóa và các bộ lọc thời gian, nơi mua, phân loại, khoảng giá.<br>3. Hệ thống kiểm tra khoảng thời gian và giá, chuẩn hóa hoa thường, dấu tiếng Việt, khoảng trắng.<br>4. Hệ thống tìm trong lịch sử thuộc quyền, áp dụng mọi bộ lọc và tính độ tương đồng tên.<br>5. Hệ thống xếp hạng theo độ tương đồng, hiển thị tên gốc, ngày, nơi mua, đơn giá và hóa đơn nguồn.<br>6. Người dùng đổi từ khóa, bộ lọc hoặc chọn một mặt hàng.<br>7. Người dùng mở lịch sử mặt hàng (UC-13) hoặc hóa đơn gốc (UC-11). |
| **Kịch bản phụ** | **1a. Chưa có lịch sử.** Không gợi ý hàng giả, hướng dẫn tạo hóa đơn.<br>**3a. Khoảng ngày hoặc giá đảo ngược, giá không hợp lệ.** Đánh dấu bộ lọc, không chạy truy vấn lỗi.<br>**4a. Khác dấu, hoa thường, khoảng trắng.** Khớp bằng dạng chuẩn hóa nhưng hiển thị tên gốc.<br>**5a. Không có kết quả.** Hiện bộ lọc đang dùng, gợi ý nới lọc; không mở rộng quyền để tìm thêm.<br>**5b. Điểm hòa hoặc khớp không chắc.** Xếp theo Q-11; không gộp các sản phẩm khác đơn vị thành một.<br>**6a. Gõ truy vấn mới khi phản hồi cũ chưa về.** Chỉ hiển thị phản hồi khớp truy vấn hiện hành.<br>**7a. Quyền nhóm đã đổi.** Kiểm tra lại khi mở hóa đơn, không dùng kết quả cũ để đọc dữ liệu bị thu hồi. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-009, NFR-010, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-016, FR-017, FR-018, FR-020 |

#### 4.2.13. UC-13 · Đối chiếu lần mua và lịch sử đơn giá

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-13 |
| **Tên Use Case** | Đối chiếu lần mua và lịch sử đơn giá |
| **Tóm tắt** | Giúp nhớ mua ở đâu và giá trước đây, giữ tên gốc, số lượng, đơn vị để so sánh đúng. |
| **Tác nhân** | Người dùng khách hoặc đã đăng nhập có quyền xem |
| **Điều kiện tiên quyết** | Đã chọn một mặt hàng hoặc tên cần đối chiếu từ UC-12. |
| **Kết quả** | Thấy lần mua gần nhất, nơi mua và các đơn giá có hóa đơn nguồn. Không suy ra các sản phẩm khác là tương đương. |
| **Kịch bản chính** | 1. Người dùng chọn xem lịch sử một mặt hàng trong kết quả tra cứu.<br>2. Hệ thống giữ từ khóa, bộ lọc và xác định các dòng phù hợp được phép xem (Q-11).<br>3. Hệ thống sắp theo ngày mua và xác định lần mua gần nhất.<br>4. Hệ thống hiển thị từng lần mua: tên gốc, ngày, nơi, đơn giá, số lượng hoặc thành tiền, mã hóa đơn nguồn.<br>5. Người dùng so sánh hoặc chọn một lần mua.<br>6. Hệ thống kiểm tra quyền và mở hóa đơn gốc (UC-11), chỉ rõ dòng đã chọn.<br>7. Người dùng quay lại lịch sử. Hóa đơn không bị thay đổi. |
| **Kịch bản phụ** | **2a. Chỉ có một lần mua.** Hiện lần duy nhất, không tính xu hướng hay giá trước không có.<br>**3a. Nhiều hóa đơn cùng ngày.** Hiện các bản ghi cùng ngày, không khẳng định thứ tự giờ khi không có giờ mua.<br>**4a. Thiếu nơi, khác đơn vị, hàng chỉ gần giống.** Ghi rõ dữ liệu thiếu, để người dùng tự phân biệt, không quy đổi tự động.<br>**6a. Hóa đơn không còn truy cập được.** Báo không mở được nguồn, không hiện cache nhạy cảm.<br>**7a. Không còn dòng sau khi lọc lại.** Hiện trạng thái rỗng, giữ điều kiện để sửa. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-009, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-019 |

#### 4.2.14. UC-14 · Xem thống kê chi tiêu cá nhân

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-14 |
| **Tên Use Case** | Xem thống kê chi tiêu cá nhân |
| **Tóm tắt** | Tổng hợp chi tiêu theo tháng và phân loại, mặc định lấy phần hưởng đã xác nhận của người dùng (Q-06). |
| **Tác nhân** | Người dùng khách hoặc đã đăng nhập |
| **Điều kiện tiên quyết** | Có dữ liệu hợp lệ của chính người dùng. Cách tính phần chi đã chốt theo Q-06. |
| **Kết quả** | Tổng theo tháng và phân loại đối chiếu được với nguồn, không đếm trùng phần ứng trả và phần hưởng. |
| **Kịch bản chính** | 1. Người dùng mở thống kê cá nhân và chọn tháng.<br>2. Hệ thống xác định hóa đơn và phần hưởng hợp lệ có ngày mua thuộc tháng.<br>3. Hệ thống cộng phần chi của người dùng theo phân loại và tính tổng tháng; không cộng cả hóa đơn ứng hộ vào phần dùng cá nhân.<br>4. Hệ thống hiển thị tổng, các nhóm phân loại, cách tính đang áp dụng; hàng chưa phân loại thành nhóm riêng.<br>5. Người dùng chọn một phân loại để xem các hóa đơn và dòng đóng góp.<br>6. Hệ thống trả danh sách nguồn được phép xem và cho mở chi tiết (UC-11).<br>7. Người dùng đổi tháng, tổng được tính lại theo cùng quy tắc. |
| **Kịch bản phụ** | **2a. Tháng không có dữ liệu.** Hiện 0 và danh sách rỗng, không dùng dữ liệu demo.<br>**3a. Có đề nghị chưa duyệt.** Loại khỏi phần hợp lệ hoặc hiển thị tách riêng (Q-05), không cộng như đã chốt.<br>**3b. Vừa trả vừa hưởng một phần.** Tổng phần hưởng và tổng ứng trả có nhãn riêng, không cộng hai lần.<br>**4a. Mất mạng hoặc cache cũ.** Nêu phạm vi cập nhật, yêu cầu làm mới trước khi đối chiếu.<br>**6a. Nguồn đổi hoặc mất quyền.** Lấy trạng thái mới và tính lại, không giữ tổng cũ. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-006, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-021 |

#### 4.2.15. UC-15 · Tạo nhóm chi tiêu

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-15 |
| **Tên Use Case** | Tạo nhóm chi tiêu |
| **Tóm tắt** | Tạo bối cảnh cho chuyến đi hoặc nhà chung. Nhóm hỗ trợ cộng tác nhưng không bắt buộc với chức năng cá nhân. |
| **Tác nhân** | Người dùng đã đăng nhập |
| **Điều kiện tiên quyết** | JWT hợp lệ, thiết bị kết nối được backend. |
| **Kết quả** | Một nhóm mới gắn với người tạo được lưu. Chưa tự thêm hóa đơn cá nhân vào nhóm. |
| **Kịch bản chính** | 1. Người dùng mở danh sách nhóm và chọn tạo nhóm.<br>2. Hệ thống mở biểu mẫu tên nhóm và mô tả bối cảnh (nếu có).<br>3. Người dùng nhập tên và yêu cầu tạo.<br>4. Hệ thống xác thực phiên và kiểm tra tên không rỗng.<br>5. Backend tạo mã nhóm duy nhất, đưa người tạo vào danh sách thành viên (Q-07).<br>6. Hệ thống hiển thị nhóm mới với danh sách thành viên và hóa đơn còn trống.<br>7. Người dùng thêm thành viên (UC-16) hoặc quay về danh sách. |
| **Kịch bản phụ** | **1a. Đang ở chế độ khách.** Yêu cầu đăng ký hoặc đăng nhập; hủy thì về chế độ khách, không tự tải dữ liệu lên.<br>**4a. Tên rỗng hoặc sai.** Báo lỗi và cho nhập lại, không tạo nhóm trống tên.<br>**5a. Nhấn lặp hoặc mất phản hồi.** Tra kết quả theo mã yêu cầu, không tạo hai nhóm vì thử lại.<br>**6a. Chưa thêm ai.** Nhóm vẫn có người tạo; không chia hóa đơn cá nhân vào nhóm mặc định.<br>**7a. Hủy biểu mẫu.** Không sinh nhóm hay thông báo. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-007, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-022 |

#### 4.2.16. UC-16 · Xem và thêm thành viên nhóm

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-16 |
| **Tên Use Case** | Xem và thêm thành viên nhóm |
| **Tóm tắt** | Xem thành viên và thêm người liên quan. Lời mời, chấp nhận, xóa và rời nhóm chưa được chốt (Q-07). |
| **Tác nhân** | Thành viên nhóm; người tạo hoặc quản lý khi thêm người |
| **Điều kiện tiên quyết** | Nhóm tồn tại, người dùng có phiên và quyền xem. Quyền thêm theo Q-07. |
| **Kết quả** | Danh sách phản ánh thành viên hợp lệ. Thêm một tài khoản không tự phân bổ hóa đơn cũ cho họ. |
| **Kịch bản chính** | 1. Người dùng mở nhóm và chọn danh sách thành viên.<br>2. Backend kiểm tra tư cách thành viên và trả danh sách được phép xem.<br>3. Người có quyền chọn thêm thành viên và nhập định danh tài khoản.<br>4. Hệ thống tra đúng tài khoản và hiện thông tin tối thiểu để người thao tác xác nhận.<br>5. Người quản lý xác nhận. Backend kiểm tra lại quyền, tài khoản tồn tại và chưa là thành viên.<br>6. Backend ghi tư cách thành viên đúng một lần và trả danh sách mới. Phạm vi lịch sử cho người mới theo Q-07, Q-12.<br>7. Hệ thống hiển thị kết quả, phân bổ hóa đơn trước đó giữ nguyên. |
| **Kịch bản phụ** | **2a. Không còn là thành viên hoặc không có quyền.** Từ chối xem hoặc thêm.<br>**4a. Không tìm thấy hoặc định danh không rõ.** Yêu cầu kiểm tra, không tạo tài khoản hộ.<br>**5a. Đã là thành viên.** Thông báo đã tồn tại, không nhân bản.<br>**5b. Hủy.** Danh sách không đổi, không sinh phân bổ mới.<br>**6a. Nhóm chọn cơ chế lời mời.** Thêm trạng thái chờ trước khi cấp quyền (Q-07).<br>**7a. Yêu cầu xóa hoặc rời nhóm.** Không tự xóa lịch sử hay nợ; cần quy tắc xử lý dữ liệu cũ trước triển khai. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-007. |
| **Yêu cầu chức năng liên quan** | FR-023 |

#### 4.2.17. UC-17 · Xem hóa đơn trong nhóm

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-17 |
| **Tên Use Case** | Xem hóa đơn trong nhóm |
| **Tóm tắt** | Xem các hóa đơn cùng bối cảnh, nhận phần hoặc xem nợ theo quyền, không lộ hóa đơn cá nhân chưa chia sẻ. |
| **Tác nhân** | Thành viên nhóm đã đăng nhập |
| **Điều kiện tiên quyết** | Có quyền vào nhóm. Phạm vi hóa đơn chia sẻ theo Q-12. |
| **Kết quả** | Chỉ hiển thị hóa đơn của nhóm mà người dùng được phép xem, với trạng thái hiện hành. |
| **Kịch bản chính** | 1. Thành viên chọn một nhóm trong danh sách của mình.<br>2. Hệ thống kiểm tra quyền nhóm và tải danh sách hóa đơn đã gửi vào nhóm.<br>3. Hệ thống hiển thị chủ, ngày, nơi mua, tổng, trạng thái hóa đơn và trạng thái đề nghị liên quan.<br>4. Thành viên chọn một hóa đơn.<br>5. Hệ thống kiểm tra quyền hiện hành và hiển thị chi tiết theo UC-11, phân biệt phần đã duyệt và phần đang đề nghị.<br>6. Thành viên chọn nhận phần (UC-19) nếu được, hoặc xem phần đã duyệt và công nợ (UC-21).<br>7. Hệ thống điều hướng tới tác vụ hợp lệ, thao tác chỉ xem không đổi dữ liệu. |
| **Kịch bản phụ** | **2a. Nhóm chưa có hóa đơn.** Hiện trạng thái rỗng và lối gửi hóa đơn cho chủ; không tự gom hóa đơn cá nhân.<br>**3a. Hóa đơn chưa chính thức.** Ghi rõ đang rà soát, không hiện nút tất toán.<br>**5a. Bị thu hồi quyền.** Từ chối mở và làm mới danh sách, đường dẫn trực tiếp không vượt quyền.<br>**6a. Muốn sửa phần người khác.** Không cấp quyền; chỉ đề nghị phần của mình hoặc để chủ duyệt.<br>**7a. Lỗi mạng.** Cho tải lại, không coi cache là trạng thái mới nhất. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-011. |
| **Yêu cầu chức năng liên quan** | FR-015, FR-024 |

#### 4.2.18. UC-18 · Gửi hóa đơn vào nhóm để nhận phần

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-18 |
| **Tên Use Case** | Gửi hóa đơn vào nhóm để nhận phần |
| **Tóm tắt** | Thu thập người hưởng khi chủ không nhớ đầy đủ, không bắt người dùng tạo hóa đơn ngay trong nhóm. |
| **Tác nhân** | Chủ hóa đơn đã đăng nhập và là thành viên nhóm đích |
| **Điều kiện tiên quyết** | Có hóa đơn thuộc quyền chủ và nhóm đích hợp lệ. Thời điểm gửi theo Q-05; hóa đơn đã vào phiếu theo Q-03. |
| **Kết quả** | Hóa đơn được chia sẻ vào nhóm và yêu cầu nhận phần được tạo. Không tự duyệt hay tự sinh nợ từ phần chưa rõ. |
| **Kịch bản chính** | 1. Chủ mở hóa đơn đã tạo ở phạm vi cá nhân và chọn gửi vào nhóm.<br>2. Hệ thống kiểm tra quyền chủ, trạng thái hóa đơn và tải các nhóm chủ đang tham gia.<br>3. Chủ chọn nhóm đích, xem trước dữ liệu sẽ chia sẻ và các dòng cần nhận phần.<br>4. Hệ thống cảnh báo phạm vi chia sẻ (Q-05, Q-12) để chủ kiểm tra.<br>5. Chủ xác nhận gửi. Backend kiểm tra lại quyền nhóm, phiên bản hóa đơn và điều kiện chia sẻ.<br>6. Hệ thống liên kết hóa đơn với nhóm, tạo yêu cầu nhận phần và thông báo thành viên (UC-28).<br>7. Thành viên thấy hóa đơn qua UC-17 và gửi đề nghị (UC-19); chủ theo dõi để duyệt (UC-20).<br>8. Vai trò chủ và các phần đã xác định được giữ nguyên; chỉ phần được chủ xác nhận hoặc duyệt mới đủ căn cứ tính nợ. |
| **Kịch bản phụ** | **2a. Chưa có nhóm.** Cho tạo nhóm (UC-15) hoặc quay lại gán trực tiếp, không chặn hóa đơn cá nhân.<br>**3a. Hủy.** Không chia sẻ dữ liệu, không gửi thông báo.<br>**5a. Không phải chủ hoặc không còn trong nhóm.** Từ chối, kể cả gọi API trực tiếp.<br>**5b. Hóa đơn đã xác nhận hoặc đã có phiếu mà yêu cầu sửa phân bổ.** Không áp dụng âm thầm; cần Q-03, Q-05.<br>**6a. Gửi lại vào cùng nhóm.** Không nhân bản liên kết hay yêu cầu, hiện yêu cầu hiện hành.<br>**6b. Lỗi FCM.** Liên kết đã lưu vẫn có hiệu lực, thành viên mở nhóm để xem. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-007, NFR-015. |
| **Yêu cầu chức năng liên quan** | FR-025 |

#### 4.2.19. UC-19 · Đề nghị nhận phần thụ hưởng

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-19 |
| **Tên Use Case** | Đề nghị nhận phần thụ hưởng |
| **Tóm tắt** | Thành viên tự chọn các dòng mình dùng và gửi chủ kiểm tra. Một dòng có thể có nhiều người hưởng. |
| **Tác nhân** | Thành viên nhóm (chỉ cho phần của chính mình) |
| **Điều kiện tiên quyết** | Hóa đơn đã chia sẻ vào nhóm và còn nhận đề nghị (Q-05). Người dùng là thành viên có quyền. |
| **Kết quả** | Đề nghị ở trạng thái chờ chủ duyệt, chưa là phân bổ có hiệu lực. |
| **Kịch bản chính** | 1. Thành viên mở yêu cầu nhận phần từ nhóm hoặc thông báo.<br>2. Hệ thống kiểm tra quyền, tải dòng hàng và trạng thái đề nghị hiện có của người đó.<br>3. Thành viên chọn các dòng mình dùng. Dòng đã có người hưởng khác vẫn có thể dùng chung.<br>4. Hệ thống hiện lựa chọn cùng phần tiền dự kiến (Q-01) và nhắc cần chủ duyệt.<br>5. Thành viên kiểm tra và gửi đề nghị.<br>6. Backend kiểm tra quyền, phiên bản dòng, trạng thái còn nhận đề nghị rồi lưu đề nghị gắn đúng người gửi.<br>7. Hệ thống hiện trạng thái chờ duyệt và thông báo chủ (UC-28). Công nợ chưa dùng phần này.<br>8. Thành viên xem kết quả tại hóa đơn khi chủ xử lý (UC-20). |
| **Kịch bản phụ** | **2a. Mất quyền hoặc hóa đơn không còn trong nhóm.** Từ chối, không lộ dòng qua thông báo cũ.<br>**3a. Không chọn dòng nào.** Nhắc chọn ít nhất một dòng, không tạo đề nghị rỗng.<br>**4a. Nhiều người cùng nhận một dòng.** Tạo các đề nghị riêng cho chủ rà soát, không tự chốt chia đều vào sổ nợ.<br>**5a. Hủy.** Không lưu, phân bổ chính thức giữ nguyên.<br>**6a. Gửi lại cùng lựa chọn.** Trả đề nghị hiện có; thay hoặc rút sau khi gửi cần chính sách nhóm, không ghi đè đề nghị đã duyệt.<br>**6b. Chủ đã xác nhận hoặc khóa, dòng đã đổi.** Từ chối bản cũ, yêu cầu tải lại. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-006, NFR-007. |
| **Yêu cầu chức năng liên quan** | FR-026 |

#### 4.2.20. UC-20 · Duyệt đề nghị thụ hưởng

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-20 |
| **Tên Use Case** | Duyệt đề nghị thụ hưởng |
| **Tóm tắt** | Chủ đối chiếu các thành viên nhận phần, xử lý dòng dùng chung và bảo toàn tổng trước khi làm căn cứ công nợ. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có đề nghị chờ xử lý trên hóa đơn thuộc quyền chủ. Phân bổ còn được phép thay đổi (Q-03, Q-05). |
| **Kết quả** | Đề nghị có kết quả duyệt hoặc từ chối. Chỉ phần được chấp thuận vào bản phân bổ để chủ xác nhận. |
| **Kịch bản chính** | 1. Chủ mở danh sách đề nghị của hóa đơn từ nhóm hoặc thông báo.<br>2. Hệ thống kiểm tra vai trò chủ, tải đề nghị theo dòng, người gửi, trạng thái, phiên bản.<br>3. Chủ đối chiếu người nhận phần với các dòng, chú ý dòng có nhiều đề nghị hoặc chưa ai nhận.<br>4. Chủ chấp thuận hoặc từ chối từng đề nghị theo thực tế.<br>5. Hệ thống xem trước phân bổ sau lựa chọn, chỉ rõ tổng mỗi dòng và phần chưa giải quyết.<br>6. Chủ xác nhận. Backend kiểm tra lại quyền và phiên bản rồi ghi kết quả nguyên tử.<br>7. Hệ thống cập nhật trạng thái đề nghị, bản phân bổ được chấp thuận và thông báo người liên quan.<br>8. Chủ kiểm tra phần còn thiếu và thực hiện UC-10 khi đủ điều kiện. |
| **Kịch bản phụ** | **2a. Người mở không phải chủ.** Từ chối; quyền thành viên không thay quyền chủ.<br>**3a. Nhiều người cùng hưởng.** Cho duyệt nhiều người nếu đúng, tính lại tổng (Q-01), không loại người khác chỉ vì đã có người nhận.<br>**5a. Tổng sai hoặc dòng chưa xác định.** Không chốt phần đó, dòng chờ không được coi là nợ.<br>**6a. Đề nghị vừa xử lý ở thiết bị khác.** Báo trạng thái hiện hành, không ghi hai quyết định trái nhau.<br>**6b. Hóa đơn đã vào phiếu hoặc phân bổ đã khóa.** Dừng thay đổi, áp dụng Q-03 trước khi sửa.<br>**7a. Từ chối.** Ghi kết quả từ chối; phần đó không thành phân bổ có hiệu lực.<br>**8a. Chủ hủy trước khi lưu.** Lựa chọn chưa gửi không đổi trạng thái trên máy chủ. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-006, NFR-007, NFR-015. |
| **Yêu cầu chức năng liên quan** | FR-027 |

#### 4.2.21. UC-21 · Xem tổng hợp công nợ

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-21 |
| **Tên Use Case** | Xem tổng hợp công nợ |
| **Tóm tắt** | Từ thành tiền và phần hưởng, xác định ai phải hoàn lại cho người trả, để đối chiếu trước khi lập phiếu tất toán. |
| **Tác nhân** | Người dùng đã đăng nhập có liên quan; khách chỉ tính cục bộ |
| **Điều kiện tiên quyết** | Có hóa đơn đã xác nhận và phân bổ hợp lệ. Người dùng được phép xem phạm vi đang chọn. |
| **Kết quả** | Hiển thị khoản phải trả và phải nhận kèm hóa đơn nguồn. Việc xem không tạo phiếu hay chuyển tiền. |
| **Kịch bản chính** | 1. Người dùng mở công nợ và chọn phạm vi cá nhân, cặp người hoặc nhóm được phép xem.<br>2. Hệ thống xác định hóa đơn đã xác nhận và phần hưởng hợp lệ; tách bản chưa xác nhận hoặc còn tranh chấp (Q-03, Q-05).<br>3. Hệ thống tính tiền từng dòng, lấy phần mỗi người hưởng; phần người trả tự hưởng không sinh khoản tự nợ.<br>4. Hệ thống tổng hợp khoản phải trả, phải nhận và trừ các khoản đã xác nhận nhận để không tính lại.<br>5. Hệ thống hiển thị các bên, số tiền, trạng thái, hóa đơn hoặc dòng nguồn và phần đang nằm trong phiếu.<br>6. Người dùng mở nguồn hoặc đổi phạm vi để kiểm tra.<br>7. Người dùng chọn lập tất toán (UC-22 hoặc UC-23). Hệ thống chỉ điều hướng, chưa phát hành phiếu. |
| **Kịch bản phụ** | **2a. Chỉ có dữ liệu chưa xác nhận hoặc chờ duyệt.** Báo chưa có nợ đủ điều kiện, nêu việc cần hoàn thiện.<br>**3a. Dòng dùng chung hoặc dư VND.** Áp dụng Q-01 và kiểm tra tổng phần bằng tổng dòng trước khi cộng.<br>**4a. Chỉ có phần tự hưởng hoặc các khoản bù hết.** Hiện số dư 0, không tạo khoản chuyển 0.<br>**4b. Đã báo trả nhưng chưa xác nhận nhận.** Hiện đang chờ, không coi đã xong và không phát hành khoản trùng.<br>**5a. Mất quyền xem nguồn.** Từ chối phạm vi đó và tính lại theo dữ liệu được phép.<br>**7a. Khách muốn tất toán cộng tác.** Yêu cầu tài khoản; kết quả chia cục bộ không thành phiếu máy chủ. |
| **Ràng buộc phi chức năng** | NFR-002, NFR-006, NFR-007, NFR-012. |
| **Yêu cầu chức năng liên quan** | FR-012, FR-028, FR-033 |

#### 4.2.22. UC-22 · Lập tất toán theo hóa đơn hoặc theo cặp

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-22 |
| **Tên Use Case** | Lập tất toán theo hóa đơn hoặc theo cặp |
| **Tóm tắt** | Chọn một hoặc nhiều hóa đơn, xem nợ ròng theo người hoặc theo cặp và ghi nhận phiếu theo điều kiện đã phê duyệt. |
| **Tác nhân** | Người dùng đã đăng nhập có quyền với hóa đơn; các bên liên quan khi cần đồng ý (Q-02) |
| **Điều kiện tiên quyết** | Có hóa đơn đã xác nhận, phân bổ hợp lệ, chưa nằm trong phiếu đang hiệu lực. Điều kiện đồng ý đã được nhóm chốt. |
| **Kết quả** | Có bản đề xuất hoặc phiếu hiệu lực tùy điều kiện đồng ý. Các khoản chuyển truy được nguồn và chưa coi là đã thanh toán. |
| **Kịch bản chính** | 1. Người dùng chọn tất toán theo hóa đơn hoặc theo cặp từ màn công nợ.<br>2. Hệ thống liệt kê hóa đơn đủ quyền và điều kiện, nêu lý do với những hóa đơn không thể chọn.<br>3. Người dùng chọn một hoặc nhiều hóa đơn; với theo cặp thì chọn hai người trong phạm vi đó.<br>4. Hệ thống tính phần phải trả, phải nhận từ nguồn, bù trừ theo cặp khi được yêu cầu, kiểm tra tổng và hiện phương án.<br>5. Người dùng kiểm tra nguồn, số tiền, các bên, điều kiện đồng ý rồi xác nhận đề xuất.<br>6. Hệ thống kiểm tra lại phiên bản nguồn, khoản đang trong phiếu và điều kiện đồng ý. Chưa đủ điều kiện thì chỉ giữ đề xuất.<br>7. Đủ điều kiện, backend lưu phiếu và các khoản chuyển nguyên tử, đặt trạng thái chưa báo trả và thông báo người liên quan.<br>8. Hệ thống hiển thị mã, nguồn, trạng thái phiếu. Bên phải trả xem thông tin nhận tiền (UC-25) rồi báo đã trả (UC-26). |
| **Kịch bản phụ** | **2a. Hóa đơn chưa xác nhận hoặc đề nghị chưa duyệt.** Không đưa vào phiếu, nêu việc chủ cần làm.<br>**3a. Không chọn hóa đơn hoặc cặp không có khoản.** Không cho lập phiếu rỗng.<br>**4a. Bù trừ về 0.** Báo không cần chuyển, không tạo khoản 0.<br>**5a. Hủy.** Không có phiếu hay thông báo.<br>**6a. Cần cả hai bên đồng ý.** Đề xuất chờ đủ đồng ý trước bước 7; từ chối và hết hạn bổ sung theo Q-02.<br>**6b. Nguồn đổi hoặc đã vào phiếu ở thiết bị khác.** Từ chối phát hành trên dữ liệu cũ, tải và tính lại.<br>**7a. Thử lại sau mất phản hồi.** Trả cùng kết quả theo mã yêu cầu, không nhân đôi khoản.<br>**8a. Mở ngân hàng rồi quay lại.** Trạng thái vẫn chưa báo trả cho đến khi người dùng tự chọn (UC-26). |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-006, NFR-007, NFR-012. |
| **Yêu cầu chức năng liên quan** | FR-029, FR-030, FR-032, FR-033 |

#### 4.2.23. UC-23 · Tối ưu tất toán theo nhóm

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-23 |
| **Tên Use Case** | Tối ưu tất toán theo nhóm |
| **Tóm tắt** | Tổng hợp trên toàn nhóm để giảm các khoản chuyển vòng. Việc giảm số lần chuyển không được nâng thành cam kết tối thiểu toàn cục (Q-16). |
| **Tác nhân** | Thành viên nhóm đã đăng nhập có quyền lập đề xuất; người liên quan theo điều kiện đồng ý (Q-02, Q-07) |
| **Điều kiện tiên quyết** | Có nhóm và tập hóa đơn hợp lệ, không có phần đang nằm trong phiếu hiệu lực. Thuật toán và điều kiện phát hành đã chốt. |
| **Kết quả** | Phương án bảo toàn số dư từng thành viên. Có đề xuất hoặc phiếu nhóm khi đủ điều kiện, chưa có giao dịch ngân hàng. |
| **Kịch bản chính** | 1. Thành viên mở công nợ nhóm và chọn tối ưu tất toán.<br>2. Hệ thống kiểm tra quyền, hiển thị tập hóa đơn hợp lệ cùng phần bị loại và lý do.<br>3. Người dùng chọn các hóa đơn cần tất toán và yêu cầu tính phương án.<br>4. Hệ thống tính số dư ròng từng người (đã ứng trừ phần hưởng hợp lệ); tổng số dư toàn tập bằng 0.<br>5. Hệ thống lập khoản chuyển từ người số dư âm sang người số dư dương theo thuật toán đã chốt, không có tự chuyển hay số tiền không dương.<br>6. Hệ thống kiểm tra bảo toàn số dư và hiển thị phương án, số lần chuyển trước và sau, số tiền, nguồn.<br>7. Người dùng xác nhận. Backend kiểm tra phiên bản nguồn và điều kiện đồng ý như UC-22; chưa đủ thì chỉ giữ đề xuất.<br>8. Đủ điều kiện, hệ thống lưu snapshot phiếu nhóm và khoản chuyển nguyên tử, thông báo các bên. Người dùng theo dõi qua UC-26 và UC-27. |
| **Kịch bản phụ** | **2a. Chưa có hóa đơn đủ điều kiện.** Hiện trạng thái rỗng và việc cần hoàn thiện, không tối ưu phần chờ duyệt.<br>**4a. Mọi số dư bằng 0.** Báo không cần chuyển, không tạo phiếu có khoản 0.<br>**4b. Tổng số dư khác 0 do lỗi phân bổ hoặc làm tròn.** Chặn phát hành, nêu nguồn cần kiểm tra; không sửa tiền để ép cân bằng.<br>**5a. Thuật toán chưa chứng minh tối thiểu toàn cục.** Chỉ nói giảm số lần chuyển và kết quả kiểm chứng (Q-16).<br>**6a. Nợ chéo A trả B, B trả C.** Có thể đề xuất A trả C dù không có hóa đơn A–C; phải giải thích nguồn và bảo toàn số dư (Hình 3.2).<br>**7a. Hủy hoặc thiếu đồng ý, thiếu quyền.** Không phát hành phiếu, không thông báo nghĩa vụ như đã chốt.<br>**7b. Hóa đơn đã vào phiếu khác hoặc đổi đồng thời.** Từ chối snapshot cũ, tính lại và yêu cầu rà soát.<br>**8a. Gửi lặp hoặc lỗi mạng.** Đối chiếu mã yêu cầu trước khi tạo mới, không nhân đôi khoản chuyển. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-006, NFR-007, NFR-012. |
| **Yêu cầu chức năng liên quan** | FR-031, FR-032, FR-033 |

#### 4.2.24. UC-24 · Lưu thông tin nhận tiền

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-24 |
| **Tên Use Case** | Lưu thông tin nhận tiền |
| **Tóm tắt** | Cung cấp thông tin để bên phải trả tự chuyển ngoài ExMa. Phạm vi chia sẻ theo Q-12; không tạo ví hay liên kết chuyển tiền tự động. |
| **Tác nhân** | Người dùng đã đăng nhập trong vai bên nhận tiền |
| **Điều kiện tiên quyết** | Có phiên hợp lệ và quyền sửa thông tin của chính mình. |
| **Kết quả** | Ngân hàng, số tài khoản, mã QR được lưu và mở lại đúng chủ. Thao tác này không xác minh được quyền sở hữu tài khoản ngân hàng. |
| **Kịch bản chính** | 1. Người dùng mở mục thông tin nhận tiền của mình.<br>2. Hệ thống xác thực, tải dữ liệu hiện có và chỉ cho chủ cập nhật.<br>3. Người dùng nhập hoặc chỉnh ngân hàng, số tài khoản, chọn ảnh QR nếu có.<br>4. Hệ thống kiểm tra định dạng dữ liệu và khả năng đọc ảnh, không khẳng định tài khoản đã được ngân hàng xác thực.<br>5. Người dùng xem lại và chọn lưu.<br>6. Backend kiểm tra quyền, lưu gắn đúng người dùng và trả kết quả.<br>7. Hệ thống mở lại dữ liệu vừa lưu. Bên phải trả chỉ thấy trong khoản liên quan (UC-25). |
| **Kịch bản phụ** | **3a. Chưa có QR.** Cho lưu thông tin văn bản, không sinh QR giả.<br>**4a. Số tài khoản rỗng, sai định dạng hoặc ảnh lỗi.** Chỉ rõ trường cần sửa, không ghi dữ liệu sai.<br>**5a. Hủy sửa.** Giữ phiên bản đã lưu.<br>**6a. Người khác gọi API sửa hộ.** Từ chối, không dựa vào mã người dùng do client gửi.<br>**7a. Đổi thông tin khi đang có khoản chuyển.** Dùng snapshot hay thông tin mới cần nhóm chốt; số tiền và trạng thái khoản không đổi. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-011, NFR-016. |
| **Yêu cầu chức năng liên quan** | FR-034 |

#### 4.2.25. UC-25 · Xem thông tin nhận tiền và mở ngân hàng

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-25 |
| **Tên Use Case** | Xem thông tin nhận tiền và mở ngân hàng |
| **Tóm tắt** | Hỗ trợ chuyển tiền tại ngân hàng bên ngoài; ExMa không giữ tiền và không gửi lệnh chuyển thay người dùng. |
| **Tác nhân** | Bên phải trả đã đăng nhập; ứng dụng ngân hàng là tác nhân hỗ trợ |
| **Điều kiện tiên quyết** | Khoản chuyển thuộc quyền của người xem. Bên nhận có thông tin được phép chia sẻ (Q-12). |
| **Kết quả** | Người dùng xem, sao chép hoặc được điều hướng ra ngoài. Khoản chuyển chưa tự đổi sang đã trả hay đã nhận. |
| **Kịch bản chính** | 1. Bên phải trả mở một khoản chuyển trong phiếu hợp lệ.<br>2. Hệ thống kiểm tra quyền, lấy người nhận, số tiền, trạng thái và thông tin nhận tiền được chia sẻ.<br>3. Hệ thống hiển thị ngân hàng, số tài khoản, QR nếu có và nhắc việc chuyển tiền diễn ra ngoài ExMa.<br>4. Người dùng sao chép trường cần thiết hoặc xem QR.<br>5. Nếu chọn mở ngân hàng, hệ thống kiểm tra thiết bị có app hỗ trợ rồi nhờ Android điều hướng.<br>6. Người dùng tự thao tác tại ứng dụng ngân hàng. ExMa không kiểm soát kết quả giao dịch.<br>7. Khi quay lại, ExMa tải trạng thái hiện hành và để người dùng tự chọn báo đã trả (UC-26). |
| **Kịch bản phụ** | **2a. Người xem không liên quan hoặc khoản không tồn tại.** Từ chối hiện thông tin nhạy cảm.<br>**3a. Bên nhận chưa lưu thông tin.** Báo chưa có, không tạo ngân hàng hay QR mặc định.<br>**4a. Chỉ sao chép hoặc xem QR rồi hủy.** Trạng thái tài chính không đổi.<br>**5a. Không có app hỗ trợ hoặc mở thất bại.** Giữ màn thông tin để sao chép thủ công, không báo đã chuyển.<br>**6a. Giao dịch ngoài thất bại hoặc bị hủy.** ExMa vẫn chưa ghi báo trả; không suy ra thành công từ việc rời ứng dụng.<br>**7a. Khoản đã được xác nhận nhận ở thiết bị khác.** Lấy trạng thái mới, không cho báo trả trùng. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-011, NFR-016. |
| **Yêu cầu chức năng liên quan** | FR-035, FR-036 |

#### 4.2.26. UC-26 · Báo đã trả tiền

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-26 |
| **Tên Use Case** | Báo đã trả tiền |
| **Tóm tắt** | Ghi nhận lời khai đã trả của bên nợ; bên nhận vẫn là bước kiểm soát độc lập. |
| **Tác nhân** | Bên phải trả của khoản chuyển |
| **Điều kiện tiên quyết** | Khoản chuyển hợp lệ, đúng người trả, chưa hoàn tất. Người dùng tự xác định đã chuyển tiền ngoài ứng dụng. |
| **Kết quả** | Khoản ở trạng thái đã báo trả, chờ bên nhận xác nhận. Chưa coi là đã nhận và chưa có chứng thực của ngân hàng. |
| **Kịch bản chính** | 1. Bên phải trả mở khoản chuyển sau khi đã chuyển tiền ngoài ExMa.<br>2. Hệ thống tải trạng thái hiện hành, hiển thị người nhận, số tiền và phiếu hay nguồn.<br>3. Người dùng chọn báo đã trả.<br>4. Hệ thống yêu cầu kiểm tra lại khoản và giải thích đây là lời báo của người dùng, đang chờ bên nhận xác nhận.<br>5. Người dùng xác nhận báo cho toàn bộ khoản (Q-10).<br>6. Backend kiểm tra đúng bên trả, trạng thái, phiên bản và cập nhật sang chờ xác nhận nhận đúng một lần.<br>7. Hệ thống hiển thị trạng thái mới cho hai bên và thông báo bên nhận (UC-28).<br>8. Người dùng chỉ xem lại, không tự xác nhận đã nhận; khoản chỉ hoàn tất qua UC-27. |
| **Kịch bản phụ** | **2a. Khoản đã xác nhận nhận.** Hiện hoàn tất, không ghi thêm lần trả.<br>**4a. Hủy.** Trạng thái giữ nguyên chưa báo trả.<br>**5a. Trả một phần, khác số tiền hoặc báo nhầm.** Chưa có quy tắc; không tự sửa số tiền phiếu (Q-10).<br>**6a. Người không phải bên nợ gọi API.** Từ chối dù là thành viên nhóm hay chủ hóa đơn.<br>**6b. Nhấn lặp hoặc mất phản hồi.** Trả cùng trạng thái chờ nhận, không tạo thêm bản ghi.<br>**7a. Bên nhận chưa nhận tiền hoặc lỗi FCM.** Khoản vẫn chờ, không có thời hạn tự chuyển sang hoàn tất. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-007, NFR-015. |
| **Yêu cầu chức năng liên quan** | FR-037, FR-039 |

#### 4.2.27. UC-27 · Xác nhận đã nhận tiền

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-27 |
| **Tên Use Case** | Xác nhận đã nhận tiền |
| **Tóm tắt** | Bên nhận kiểm tra giao dịch ngoài ExMa trước khi hoàn tất khoản. Đây là ghi nhận của người dùng, không phải xác thực của ngân hàng. |
| **Tác nhân** | Bên nhận của khoản chuyển |
| **Điều kiện tiên quyết** | Người dùng đúng là bên nhận. Khoản đang chờ xác nhận. Người dùng đã tự đối chiếu tiền nhận bên ngoài. |
| **Kết quả** | Khoản được ghi nhận đã nhận đúng một lần. Số tổng hợp phản ánh phần đã hoàn tất. |
| **Kịch bản chính** | 1. Bên nhận mở thông báo báo trả hoặc danh sách khoản chờ nhận.<br>2. Hệ thống kiểm tra danh tính, lấy khoản chuyển cùng người trả, số tiền, nguồn, trạng thái.<br>3. Bên nhận tự đối chiếu tiền thực nhận trong tài khoản.<br>4. Bên nhận chọn xác nhận đã nhận; hệ thống yêu cầu kiểm tra đúng khoản và số tiền.<br>5. Bên nhận xác nhận hoàn tất.<br>6. Backend kiểm tra vai trò, trạng thái, phiên bản và ghi nhận nguyên tử, không ghi lại khoản đã hoàn tất.<br>7. Hệ thống hiển thị đã xác nhận nhận cho hai bên, cập nhật tổng hợp khoản chưa hoàn tất và thông báo bên trả.<br>8. Phiếu chỉ hiện hoàn tất toàn bộ khi mọi khoản cần thiết đã được xác nhận. |
| **Kịch bản phụ** | **3a. Chưa thấy tiền hoặc số tiền không khớp.** Không xác nhận, khoản giữ chờ nhận; xử lý sai số và tranh chấp theo Q-10.<br>**4a. Hủy.** Trạng thái và số tổng hợp không đổi.<br>**6a. Không phải bên nhận.** Từ chối ở backend; bên trả không tự hoàn tất khoản.<br>**6b. Khoản chưa được báo trả.** Thứ tự thay thế chờ Q-10; luồng tạm yêu cầu báo trả trước.<br>**6c. Thao tác lặp hoặc đã nhận ở thiết bị khác.** Trả trạng thái hiện hành, không giảm nợ hai lần.<br>**7a. Lỗi gửi thông báo.** Xác nhận đã lưu vẫn có hiệu lực, thử lại thông báo không tạo xác nhận mới. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-006, NFR-007, NFR-015. |
| **Yêu cầu chức năng liên quan** | FR-038, FR-039 |

#### 4.2.28. UC-28 · Nhận và xem thông báo nghiệp vụ

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | UC-28 |
| **Tên Use Case** | Nhận và xem thông báo nghiệp vụ |
| **Tóm tắt** | Báo cần nhận phần, kết quả xác nhận hoặc duyệt, khoản phải trả, đã báo trả, đã nhận; nội dung tối thiểu theo quyền. |
| **Tác nhân** | Người dùng đã đăng nhập có liên quan; FCM là tác nhân hỗ trợ gửi đẩy |
| **Điều kiện tiên quyết** | Có sự kiện nghiệp vụ đã lưu hợp lệ và người nhận đúng phạm vi. Thông báo đẩy cần token thiết bị và quyền Android. |
| **Kết quả** | Người dùng xem được thông tin cho phép và mở trạng thái hiện hành. Lỗi thông báo không đảo ngược dữ liệu nghiệp vụ. |
| **Kịch bản chính** | 1. Một thao tác nghiệp vụ lưu thành công sự kiện cần báo: gửi nhận phần, xác nhận hóa đơn, duyệt đề nghị, khoản chuyển.<br>2. Hệ thống xác định người nhận theo vai trò hoặc nhóm và tạo tham chiếu đối tượng, hạn chế đưa dữ liệu hóa đơn nhạy cảm vào nội dung push.<br>3. Hệ thống gửi push qua FCM tới token thiết bị phù hợp. Hộp thông báo trong ứng dụng là đề xuất cần nhóm xác nhận (FR-042).<br>4. Thiết bị hiển thị thông báo nếu Android cho phép.<br>5. Người nhận chọn thông báo hoặc mở danh sách trong ứng dụng.<br>6. Hệ thống xác thực phiên và kiểm tra quyền hiện hành của người nhận trên đối tượng đích.<br>7. Hệ thống lấy trạng thái mới nhất, mở đúng hóa đơn, đề nghị hoặc phiếu và cho thực hiện tác vụ phù hợp.<br>8. Việc mở thông báo không tự duyệt phần hay xác nhận tiền. |
| **Kịch bản phụ** | **3a. Token hết hiệu lực hoặc FCM lỗi.** Ghi nhận lỗi gửi, nghiệp vụ gốc vẫn thành công; người dùng mở đối tượng từ ứng dụng.<br>**4a. Tắt quyền thông báo hoặc không có mạng.** Không khẳng định push đã được đọc; mở ứng dụng thì tải lại dữ liệu.<br>**5a. Gửi trùng hoặc đến muộn.** Cùng tham chiếu mở trạng thái mới nhất, không tạo thêm phiếu hay hóa đơn.<br>**6a. Hết phiên.** Yêu cầu đăng nhập trước khi lấy chi tiết, không lộ nội dung tài chính ở màn đăng nhập.<br>**6b. Không còn quyền.** Báo không truy cập được, đường dẫn trực tiếp không vượt quyền.<br>**7a. Đối tượng đã được xử lý.** Hiện kết quả hiện hành, không cho lặp tác vụ đã hoàn tất. |
| **Ràng buộc phi chức năng** | NFR-001, NFR-002, NFR-015, NFR-016. |
| **Yêu cầu chức năng liên quan** | FR-032, FR-040, FR-041, FR-042 |

<a id="muc-5"></a>

## 5. Bản mẫu (Prototype)

Bản mẫu giao diện do cả nhóm thảo luận và thống nhất, nên draft này không dựng lại mà dẫn sang **báo cáo của Nguyễn Lê Minh Quân** (mục 5 “Bản mẫu” và Phụ lục A “Danh mục màn hình”). Hình ảnh Figma, liên kết prototype và mã màn **S01–S28** đều lấy theo báo cáo đó. Phần này chỉ cho biết mỗi Use Case trong draft được minh họa ở màn nào, bước nào của báo cáo Quân.

Các màn xác thực, nhận dạng ảnh, đồng bộ, thông báo và ghi nhận chuyển tiền trong Figma dùng dữ liệu mô phỏng. Hình Figma xác nhận trạng thái được thiết kế, không thay cho kiểm thử trên bản triển khai.

### 5.1. Đối chiếu Use Case với bản mẫu

| Nhóm | Use Case (draft này) | Màn hình (báo cáo Quân) | Vị trí minh họa |
| --- | --- | --- | --- |
| Khách và tài khoản | UC-01, UC-02, UC-03 | S01 Đăng nhập, S03 Tạo tài khoản, Cài đặt (đăng xuất) | Quân §5.1, Hình 5.1–5.6; §5.7, Hình 5.38 |
| | UC-04 Đồng bộ | Chưa có màn riêng; trạng thái dữ liệu hiện qua S06, S27 | Cần nhóm bàn thêm |
| Nhập và quét hóa đơn | UC-05 Nhập thủ công | S08 Thêm hóa đơn, S09 Sửa dòng | Quân §5.2, Hình 5.8, 5.9 |
| | UC-06 Quét OCR | S10 Quét, S11 Rà soát, S09 | Quân §5.2, Hình 5.7, 5.8 |
| | UC-07 Phân loại | S11 (phân loại sau OCR) | Quân §3.2.1 (FR-03c) |
| Gán và xác nhận | UC-08 Gán người hưởng | S12 Ai dùng Pizza, S13 Xem lại | Quân §5.2, Hình 5.9, 5.12, 5.13 |
| | UC-09 Gợi ý người hưởng | Chưa có màn riêng (Quân FR-04d còn mở tiêu chí) | Cần nhóm bàn thêm |
| | UC-10 Xác nhận | S13 Xem lại, S07 Chi tiết sau chốt | Quân §5.2, Hình 5.10, 5.11, 5.13 |
| Xem và tra cứu | UC-11 Xem hóa đơn | S06 Hóa đơn, S07 Chi tiết | Quân §5.3, Hình 5.14; §5.2, Hình 5.11 |
| | UC-12 Tra cứu | S05 Trang chủ (tìm toàn app), S24 Tra cứu | Quân §5.7, Hình 5.33 |
| | UC-13 Lịch sử đơn giá | S25 Cà phê đen | Quân §5.7, Hình 5.35 |
| | UC-14 Thống kê | S26 Chi tiêu tháng, S28 Cá nhân | Quân §5.7, Hình 5.37 |
| Nhóm | UC-15, UC-16 | S05, S16 Nhóm của bạn, S17 Nhà chung, S18 Thành viên | Quân §5.7, Hình 5.33, 5.34 |
| | UC-17 Hóa đơn trong nhóm | S16, S17, S07 | Quân §5.7, Hình 5.34 |
| | UC-18 Gửi hóa đơn vào nhóm | S08 (phạm vi Nhóm), S07 | Quân §5.4 |
| | UC-19 Đề nghị nhận phần | S14 Chọn món bạn dùng | Quân §5.4, Hình 5.21, 5.22 |
| | UC-20 Duyệt đề nghị | S15 Duyệt phần sử dụng | Quân §5.4, Hình 5.23, 5.24 |
| Công nợ và tất toán | UC-21 Tổng hợp công nợ | S19 Công nợ, S17 | Quân §5.5, §5.7 |
| | UC-22 Tất toán theo hóa đơn/cặp | S20 Chọn hóa đơn, S21 Phương án, S22 Đợt tất toán | Quân §5.5, Hình 5.25 |
| | UC-23 Tối ưu theo nhóm | S21 (phương án theo nhóm), S22 | Quân §5.5, Hình 5.25 |
| Thanh toán ngoài ExMa | UC-24 Lưu thông tin nhận tiền | Cài đặt, mục Nhận tiền | Quân §5.7, Hình 5.38 |
| | UC-25 Xem thông tin, mở ngân hàng | S22, S19 | Quân §5.5, Hình 5.26 |
| | UC-26 Báo đã trả | S22 | Quân §5.5, Hình 5.26 |
| | UC-27 Xác nhận đã nhận | S23 Xác nhận khoản nhận | Quân §5.5, Hình 5.27 |
| Thông báo | UC-28 Thông báo | S27 Thông báo | Quân §5.7, Hình 5.36 |

### 5.2. Ca đối chiếu dùng chung với bản mẫu

Các ca dưới đây rút từ phần Mô tả bài toán và mục 3.3. Khi xem bản mẫu, người đọc có thể thay số liệu minh họa của Figma bằng các ca này để kiểm tra cùng một quy tắc.

| Ca | Liên kết yêu cầu | Kết quả cần quan sát |
| --- | --- | --- |
| Hai người cùng hưởng một dòng 180.000 ₫ do một người ứng | FR-012, FR-028 · UC-08, UC-21 | Mỗi người hưởng 90.000 ₫. Người ứng không tự nợ. Người còn lại nợ 90.000 ₫. |
| Dòng 100.000 ₫ chia ba người | FR-012, NFR-006 · UC-08 | Ba phần là số nguyên VND, cộng đúng 100.000 ₫. Thứ tự nhận phần dư chờ Q-01. |
| A nợ B 100.000 ₫, B nợ C 100.000 ₫ | FR-031, NFR-012 · UC-23 | Số dư A −100.000, B 0, C +100.000. Phương án nhóm có thể chỉ còn một khoản A trả C 100.000 ₫ kèm giải thích nguồn. |
| Báo đã trả nhưng bên nhận chưa xác nhận | FR-037, FR-039 · UC-26, UC-27 | Khoản ở trạng thái chờ, số dư chưa giảm. Mở app ngân hàng rồi quay lại không đổi trạng thái. |
| Đề nghị thụ hưởng chưa được duyệt | FR-026, FR-027, BR-06 · UC-19, UC-20 | Phần chưa duyệt không vào công nợ và không vào thống kê chính thức. |
| Người mất quyền mở lại thông báo cũ | FR-042, NFR-002 · UC-28 | Hiện lý do không truy cập được, không lộ dữ liệu nhóm. |

<a id="phu-luc-a"></a>

## Phụ lục A. Đối chiếu Use Case với màn hình

Danh mục chi tiết từng màn (thành phần, thao tác, tình huống cần xác minh, liên kết Figma) nằm ở Phụ lục A của báo cáo Nguyễn Lê Minh Quân. Bảng dưới chỉ cho biết mỗi mã màn **S** phục vụ Use Case nào trong draft này.

| Màn hình | Tên màn | Use Case trong draft này |
| --- | --- | --- |
| S01 | Đăng nhập và giới thiệu ExMa | UC-01, UC-02, UC-03 |
| S03 | Tạo tài khoản | UC-01, UC-02 |
| S04 | Quên mật khẩu | Ngoài phạm vi draft (Q-09) |
| S05 | Trang chủ | UC-05, UC-06, UC-12, UC-15, UC-17 |
| S06 | Hóa đơn | UC-05, UC-11 |
| S07 | Chi tiết hóa đơn | UC-10, UC-11, UC-17, UC-18 |
| S08 | Thêm hóa đơn | UC-05, UC-18 |
| S09 | Sửa dòng hàng | UC-05, UC-06 |
| S10 | Quét hóa đơn | UC-06 |
| S11 | Rà soát hóa đơn | UC-06, UC-07 |
| S12 | Chọn người dùng món | UC-08 |
| S13 | Xem lại hóa đơn nhóm | UC-08, UC-10 |
| S14 | Chọn món bạn dùng | UC-19 |
| S15 | Duyệt phần sử dụng | UC-20, UC-10 |
| S16 | Nhóm của bạn | UC-15, UC-16, UC-17 |
| S17 | Nhà chung | UC-17, UC-21 |
| S18 | Thành viên nhóm | UC-16 |
| S19 | Công nợ | UC-21, UC-25, UC-26, UC-27 |
| S20 | Chọn hóa đơn | UC-22 |
| S21 | Phương án tất toán | UC-22, UC-23 |
| S22 | Đợt tất toán | UC-22, UC-25, UC-26 |
| S23 | Xác nhận khoản nhận | UC-27 |
| S24 | Tra cứu | UC-12 |
| S25 | Lịch sử mặt hàng | UC-13 |
| S26 | Chi tiêu theo kỳ | UC-14 |
| S27 | Thông báo | UC-28 |
| S28 | Cá nhân | UC-14, UC-21 |
| Cài đặt | Tùy chọn tài khoản | UC-03 (đăng xuất), UC-24 |
