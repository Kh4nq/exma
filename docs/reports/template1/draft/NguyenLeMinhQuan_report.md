# PHÂN TÍCH YÊU CẦU

**Mã tài liệu** NMCNPM - ExMa - 08<br>
**Đơn vị** Bộ môn Công nghệ phần mềm, Khoa Công nghệ thông tin, Trường Đại học Khoa học Tự nhiên, ĐHQG-HCM<br>
**Nhóm thực hiện** Nhóm 08

## MỤC LỤC

- [Mục tiêu tài liệu](#exma-muc-tieu)
- [1. Bảng đánh giá thành viên](#exma-muc-1)
- [2. Mô tả bài toán](#exma-muc-2)
- [3. Tổng quan yêu cầu](#exma-muc-3)
  - [3.1. Bên liên quan và vai trò nghiệp vụ](#exma-muc-3-1)
  - [3.2. Danh sách yêu cầu](#exma-muc-3-2)
  - [3.3. Trạng thái và điều kiện chuyển](#exma-muc-3-3)
  - [3.4. Ma trận quyền theo ngữ cảnh](#exma-muc-3-4)
- [4. Đặc tả yêu cầu](#exma-muc-4)
  - [4.1. Sơ đồ Use Case](#exma-muc-4-1)
  - [4.2. Đặc tả Use Case](#exma-muc-4-2)
- [5. Bản mẫu (Prototype)](#exma-muc-5)
  - [5.1. Truy cập và khôi phục tài khoản](#exma-muc-5-1)
  - [5.2. Lập hóa đơn từ ảnh và phân bổ phần dùng](#exma-muc-5-2)
  - [5.3. Bỏ và khôi phục bản nháp](#exma-muc-5-3)
  - [5.4. Thành viên gửi phần dùng, chủ hóa đơn duyệt](#exma-muc-5-4)
  - [5.5. Tất toán, báo chuyển và xác nhận thực nhận](#exma-muc-5-5)
  - [5.6. Điều chỉnh sau tất toán](#exma-muc-5-6)
  - [5.7. Điều hướng, tra cứu và quản lý tài khoản](#exma-muc-5-7)
  - [5.8. Ca nghiệm thu bổ sung và cách đối chiếu](#exma-muc-5-8)
- [Phụ lục A. Danh mục màn hình](#exma-phu-luc-a)

<a id="exma-muc-tieu"></a>

## Mục tiêu tài liệu

Tài liệu dùng để thống nhất phạm vi ExMa, xác định yêu cầu có thể nghiệm thu và đối chiếu hành vi với prototype. Người phát triển dùng mã FR và NFR để tra yêu cầu, mã U để tra luồng và mã S để tra màn hình. Phần 5 trình bày bằng chứng theo thao tác, còn Phụ lục A là danh mục màn để tra cứu.

<a id="exma-muc-1"></a>

## 1. Bảng đánh giá thành viên

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Chờ xác nhận | |
| 24120189 | Nguyễn Phước Khang | Chờ xác nhận | |
| 24120219 | Nguyễn Lê Minh Quân | Chờ xác nhận | |
| 24120234 | Võ Đình Trường | Chờ xác nhận | |

<a id="exma-muc-2"></a>

## 2. Mô tả bài toán

Người dùng thường muốn tra lại mình đã mua gì, giá bao nhiêu và mua ở đâu. Khi đi ăn, đi du lịch hoặc mua đồ cho nhà chung, một người thường ứng trước cho cả nhóm. Ảnh hóa đơn, thông tin ai dùng món nào và lịch sử báo chuyển có thể nằm ở nhiều nơi. Chia đều cả hóa đơn khiến người chỉ dùng một món phải chịu cả phần của người khác. Khi nhiều hóa đơn phát sinh qua nhiều ngày, nhóm còn phải đối chiếu các khoản nợ chéo và xác định giao dịch nào đã được xác nhận.

ExMa hỗ trợ ba phạm vi hóa đơn. Hóa đơn **Cá nhân** phục vụ ghi chép và tra cứu. Hóa đơn **Chia trực tiếp** ghi nhận phần của những người được chọn mà không cần tạo nhóm. Hóa đơn **Nhóm** gắn với danh sách thành viên và có thể gửi để từng người chọn món đã dùng. Người lập nhập hóa đơn thủ công hoặc lấy dữ liệu từ ảnh rồi rà soát từng dòng. Người lập là chủ hóa đơn và mặc định là người ứng. Chủ hóa đơn có thể đổi người ứng và duyệt phần chọn món của thành viên trước khi chốt.

Thành tiền của mỗi dòng bằng đơn giá nhân số lượng và được chia đều cho những người dùng dòng đó. Ví dụ, An ứng 180.000 ₫ cho một món ba người dùng chung. Mỗi người chịu 60.000 ₫. ExMa ghi 60.000 ₫ vào chi tiêu của An và ghi hai khoản 60.000 ₫ mà Bình và Chi cần trả An. Nếu An mở thống kê theo tháng, hệ thống cộng phần An sử dụng theo ngày mua, kể cả khi An ứng nhiều hơn phần của mình hoặc người khác ứng thay.

Khi tất toán, người dùng chọn hóa đơn đã chốt còn công nợ. ExMa cho đối chiếu hóa đơn nguồn và xem phương án bù trừ theo cặp hoặc theo nhóm. Người trả chuyển tiền qua kênh bên ngoài rồi báo đã chuyển. Người nhận kiểm tra giao dịch và xác nhận số tiền thực nhận. Nếu mới nhận một phần, phần còn lại vẫn mở. Nếu cần sửa hóa đơn sau khi đã ghi nhận tiền, ExMa giữ giao dịch gốc và lập khoản điều chỉnh hoặc khoản hoàn riêng để hai bên đối chiếu.

Người dùng có thể tìm lại hóa đơn từ danh sách, trang nhóm hoặc thông báo theo quyền hiện tại. Tra cứu mặt hàng cho phép đối chiếu đơn giá, ngày mua và nơi mua qua hóa đơn nguồn. Khi nhóm lưu trữ hoặc một người rời nhóm, quyền xử lý hóa đơn mới thay đổi theo tư cách thành viên. Hóa đơn và khoản công nợ liên quan vẫn có lối truy cập theo quyền còn hiệu lực.

### 2.1. Phạm vi và căn cứ phân tích

Báo cáo sử dụng đề xuất đã nộp để xác định mục tiêu sản phẩm, brief Template 1 để xác định các luồng phải trình bày, và Figma concept A để xác định màn hình cùng hành vi minh họa hiện hành. Khi brief và Figma khác nhau ở cách bố trí, đặc tả giao diện theo Figma. [Đề xuất dự án](../../template0/submission/project_proposal_report.md)

| Mức | Phạm vi | Cách xác minh |
| --- | --- | --- |
| Sản phẩm đề xuất | Android Flutter, OCR trên thiết bị, tài khoản, nhóm, đồng bộ, lịch sử mua và tất toán. FastAPI, PostgreSQL và thông báo đẩy thuộc kiến trúc dự kiến. | Đối chiếu proposal và nghiệm thu sau triển khai. |
| Bàn giao hiện tại | Thiết kế và frontend. Luồng được đặc tả theo vai trò, dữ liệu đầu vào, trạng thái và phản hồi cần hiển thị. | Đọc khung Figma, đối chiếu nội dung màn và luồng prototype. |
| Mô phỏng | Google, mã xác thực, OCR, đồng bộ, gửi thông báo và báo chuyển dùng dữ liệu mẫu. Giao dịch tiền diễn ra ngoài ExMa. | Kiểm tra điều hướng và thông báo mẫu. Kiểm thử tích hợp cần môi trường triển khai riêng. |

**Môi trường hoạt động và ràng buộc triển khai**

- Proposal đặt mục tiêu bàn giao Android 8.0 trở lên bằng Flutter/Dart. Chế độ khách lưu dữ liệu cục bộ. Các chức năng nhóm và đồng bộ yêu cầu tài khoản.
- Proposal đề xuất REST API Python/FastAPI và PostgreSQL cho giai đoạn triển khai. Môi trường dự kiến dùng Docker trên Linux, HTTPS, JWT và Firebase Cloud Messaging.
- Proposal chọn Google ML Kit chạy trên thiết bị để nhận dạng ảnh hóa đơn. Số tiền được lưu và tính theo đơn vị nguyên đồng Việt Nam.
- Bản mẫu Figma dùng dữ liệu minh họa để rà soát luồng và trạng thái. Các màn xác thực, OCR, đồng bộ, thông báo và thanh toán thể hiện phản hồi mô phỏng.

### 2.2. Đối tượng dữ liệu và nguồn đối chiếu

| Đối tượng | Thông tin tối thiểu | Quan hệ và ý nghĩa |
| --- | --- | --- |
| Hóa đơn | Tên, ngày mua, nơi mua, phạm vi, chủ hóa đơn, người ứng, trạng thái, ảnh nếu có | Gồm nhiều dòng hàng. Chủ hóa đơn quyết định chốt. Người ứng là bên có thể được hoàn trả. |
| Dòng hàng và phần sử dụng | Tên, số lượng, đơn giá, thành tiền, người dùng, phần tiền, trạng thái duyệt nếu có | Một dòng có thể chia cho nhiều người. Phần đã chọn chờ duyệt có thể thay đổi trước khi chốt. |
| Nhóm và lời mời | Tên nhóm, chủ nhóm, thành viên, trạng thái tư cách và lời mời | Kiểm tra quyền khi tham gia, chọn món, chốt và mở dữ liệu. Quyền hiện tại có thể khác lúc phát sinh hóa đơn. |
| Khoản phải trả hoặc nhận | Bên trả, bên nhận, hóa đơn nguồn, số phải chuyển, số thực nhận, số dư | Tách nghĩa vụ theo hóa đơn với lần chuyển bên ngoài. Một khoản có thể được xác nhận qua nhiều lần. |
| Đợt tất toán | Phạm vi, hóa đơn đã chọn, phương án theo cặp hoặc theo nhóm, danh sách khoản | Giữ căn cứ truy ngược từ khoản đến hóa đơn. Tính lại khi nguồn vừa đổi trạng thái trước lúc lập đợt. |
| Lịch sử và điều chỉnh | Bản ghi gốc, người thao tác, thời điểm, lý do và số chênh lệch | Điều chỉnh có thể phát sinh chiều trả ngược. Các lần đã thực nhận tiếp tục xuất hiện trong lịch sử. |

<a id="exma-muc-3"></a>

## 3. Tổng quan yêu cầu

<a id="exma-muc-3-1"></a>

### 3.1. Bên liên quan và vai trò nghiệp vụ

| Bên liên quan đến dự án | Trách nhiệm |
| --- | --- |
| Giảng viên hướng dẫn và đánh giá | Góp ý phạm vi, kiểm tra chất lượng đặc tả và đánh giá bản bàn giao. |
| Nhóm phân tích, thiết kế và phát triển | Làm rõ quy tắc nghiệp vụ, thiết kế luồng và triển khai frontend theo yêu cầu đã thống nhất. |
| Nhóm kiểm thử | Đối chiếu yêu cầu, Use Case và prototype; ghi nhận tình huống chưa có bằng chứng. |

**Vai trò trong ứng dụng**

| STT | Stakeholder | Mô tả |
| --- | --- | --- |
| 1 | Khách | Ghi chép hóa đơn cá nhân và chia trực tiếp bằng dữ liệu cục bộ. |
| 2 | Người dùng có tài khoản | Sử dụng hồ sơ, đồng bộ, nhóm và thông báo theo quyền. |
| 3 | Chủ hóa đơn | Chịu trách nhiệm lập, duyệt phần chọn món, chốt, điều chỉnh hoặc hủy hóa đơn theo trạng thái. |
| 4 | Người tham gia chia | Gửi phần sử dụng khi được mời và đối chiếu phần chi của mình. |
| 5 | Chủ nhóm | Quản lý lời mời, tư cách thành viên và vòng đời của nhóm. |
| 6 | Người trả và người nhận | Đối chiếu khoản phải chuyển. Người trả báo đã chuyển và người nhận xác nhận số thực nhận. |

Một tài khoản có thể giữ nhiều vai trò tùy nhóm, hóa đơn hoặc khoản thanh toán. Chủ hóa đơn và người ứng tiền có thể là hai người khác nhau.

<a id="exma-muc-3-2"></a>

### 3.2. Danh sách yêu cầu

#### 3.2.1. Đặc tả yêu cầu chức năng

Các mã FR-01–FR-11 nhận diện nhóm yêu cầu. Chữ cái sau mã xác định hành vi có thể nghiệm thu độc lập.

| Mã | Chức năng | Tác nhân và điều kiện | Phản hồi và tiêu chí nghiệm thu | Use Case |
| --- | --- | --- | --- | --- |
| FR-01a | Dùng thử | Khách mở ứng dụng ngoại tuyến. | Cho lập nháp cục bộ; khi chọn nhóm hoặc đồng bộ, dẫn đến xác thực. | U003 |
| FR-01b | Đăng nhập | Người dùng chọn email/mật khẩu hoặc Google. | Thành công mở Trang chủ; thất bại giữ email và cho thử lại. Google dùng dữ liệu mẫu trong prototype. | U003 |
| FR-01c | Đăng ký | Người dùng nhập tên, email, mật khẩu và xác thực. | Nếu có nháp cục bộ, cho chọn có nhập dữ liệu hay không. | U003 |
| FR-01d | Đặt lại mật khẩu | Người dùng gửi email rồi nhập mã sáu số. | Mã hợp lệ mở bước đặt mật khẩu mới; mã sai giữ màn nhập; mã hết hạn có lối gửi lại. | U015 |
| FR-01e | Hồ sơ và phiên | Người có phiên hợp lệ mở Cài đặt. | Lưu hồ sơ hoặc thông tin nhận tiền khi xác nhận; hủy giữ dữ liệu cũ; đăng xuất đã xác nhận đưa về màn truy cập. | U016 |
| FR-02a | Mời và tham gia nhóm | Người có quyền mời và người nhận lời mời. | Chấp nhận lời mời còn hiệu lực tạo tư cách thành viên; lời mời cũ chỉ hiện trạng thái hiện tại. | U006 |
| FR-02b | Quản lý thành viên | Chủ nhóm hoặc thành viên thao tác theo quyền. | Chủ nhóm bàn giao trước khi rời nếu còn thành viên; hiện khoản đang vướng và đường vào Công nợ. | U006 |
| FR-02c | Lưu trữ và mở lại | Chủ nhóm chọn thao tác trên nhóm. | Lưu trữ dừng hóa đơn và lời mời mới, giữ lịch sử theo quyền; mở lại cho phép tạo lời mời mới. | U006 |
| FR-03a | Tạo bản nháp | Người lập chọn Cá nhân, Nhóm hoặc Chia trực tiếp; nhập ngày, nơi mua, người ứng và dòng hàng. | Nhập dữ liệu chưa đủ vẫn giữ được tiến độ; chốt chỉ khi đủ điều kiện. | U001 |
| FR-03b | Bỏ và khôi phục nháp | Chủ bản nháp thao tác trên Kho hóa đơn hoặc Thùng rác. | Bỏ chuyển vào Thùng rác; khôi phục trả về Kho với dữ liệu đã nhập; cả hai thao tác giữ nguyên công nợ. | U013 |
| FR-03c | Phân loại mặt hàng | Người lập rà dòng hàng sau OCR. | S11 hiển thị danh mục đề xuất. Chất lượng phân loại với ảnh thật cần kiểm tra khi triển khai. | U004 |
| FR-04a | Gán người dùng món | Chủ hóa đơn chọn người dùng theo từng dòng. | Các phần cộng đúng thành tiền; phần tự dùng của người ứng không tạo khoản tự trả. | U001 |
| FR-04b | Gửi và duyệt phần dùng | Thành viên được mời chọn món; chủ hóa đơn duyệt. | Phân biệt chưa phản hồi với đã gửi phần dùng bằng 0; chỉ phần đã duyệt đi vào kết quả chốt. | U005 |
| FR-04c | Chốt hóa đơn | Chủ hóa đơn xem lại dữ liệu và tổng phân bổ. | Thiếu dữ liệu hoặc quyền thay đổi thì giữ nháp và chỉ ra phần cần rà; chốt hợp lệ tạo phần chi và công nợ. | U001 |
| FR-04d | Gợi ý người thụ hưởng | Chủ hóa đơn chia món có dữ liệu lịch sử. | Proposal yêu cầu gợi ý từ lần chia trước; tiêu chí đánh giá chất lượng gợi ý còn mở. | U001 |
| FR-05a | Tìm và lọc hóa đơn | Người có quyền nhập từ khóa hoặc chọn phạm vi lọc. | Mở đúng hóa đơn; quay lại giữ điều kiện; khoảng ngày sai cho sửa ngay. | U007 |
| FR-05b | Điều chỉnh hóa đơn | Chủ hóa đơn xem phần chia cũ/mới và nhập lý do. | Nếu đã thực nhận thì giữ giao dịch và ghi chênh lệch riêng; nếu số dư vừa đổi thì dừng và cho đối chiếu. | U010 |
| FR-05c | Hủy hóa đơn | Chủ hóa đơn xác nhận hủy cùng lý do. | Giữ bản gốc; xử lý khoản đang chờ trước; nếu đã nhận tiền thì hiển thị khoản hoàn tương ứng. | U017 |
| FR-05d | Thu hồi liên kết | Người có quyền quản lý xác nhận thu hồi. | Quyền cấp qua link hết hiệu lực; quyền độc lập của người xem vẫn áp dụng. | U014 |
| FR-06a | Chọn nguồn | Người lập đợt chọn hóa đơn đã chốt còn hiệu lực và có số dư. | Loại nháp và nguồn hết hiệu lực; các khoản ngoài cặp vẫn mở khi tất toán theo cặp. | U008 |
| FR-06b | Xem và tạo phương án | Người lập đợt xem chiều tiền, số tiền và hóa đơn nguồn. | Cho tạo đợt từ phương án hiện hành; nguồn thay đổi thì yêu cầu xem lại. | U008 |
| FR-07a | Xem thông tin nhận tiền | Người trả mở khoản và thông tin đã được chia sẻ. | Cho xem thông tin ngân hàng hoặc QR; chuyển tiền diễn ra bên ngoài ExMa. | U009 |
| FR-07b | Báo hoặc rút báo chuyển | Người trả thao tác trên khoản hợp lệ. | Báo chuyển tạo trạng thái đang thanh toán, giữ số dư; chỉ rút báo khi trạng thái cho phép. | U009 |
| FR-07c | Xác nhận thực nhận | Người nhận đối chiếu khoản đang chờ. | Nhận đủ đóng khoản; nhận 100.000 ₫ trên 180.000 ₫ để lại 80.000 ₫; lần nhận chỉ ghi một lần. | U002 |
| FR-07d | Chưa thấy tiền | Người nhận không tìm được giao dịch bên ngoài. | Hiện phản hồi để hai bên đối chiếu; số thực nhận và số dư giữ nguyên. | U002 |
| FR-08a | Chọn và nhận dạng ảnh | Người lập dùng camera hoặc thư viện. | Ảnh không đọc được có lối chụp lại, chọn ảnh khác hoặc nhập tay. | U004 |
| FR-08b | Rà kết quả OCR | Người lập so dòng nhận dạng với ảnh gốc. | Sửa tên, đơn giá hoặc số lượng thì tính lại tổng; chỉ đưa dữ liệu đã rà vào nháp. | U004 |
| FR-09a | Tổng hợp chi tiêu | Người dùng chọn kỳ và danh mục. | Tổng hợp phần sử dụng trên hóa đơn hiệu lực; hiển thị số đã ứng riêng; kỳ trống khác kỳ có phần dùng 0 ₫. | U011 |
| FR-09b | Đối chiếu chi tiêu | Người dùng mở dòng thống kê. | Hiện phần dùng theo món và mở hóa đơn nguồn theo quyền hiện tại. | U011 |
| FR-10a | Đọc thông báo | Người dùng mở Hộp thông báo hoặc đánh dấu đã đọc. | Thứ tự mới trước; trạng thái đọc độc lập với trạng thái việc cần xử lý. | U012 |
| FR-10b | Mở việc liên quan | Người dùng chọn thông báo về hóa đơn, lời mời hoặc khoản tiền. | Mở đúng đối tượng theo quyền; việc đã xử lý ở nơi khác hiển thị kết quả hiện tại. | U012 |
| FR-11a | Tìm toàn app | Người dùng tìm từ Trang chủ. | Phân loại kết quả theo đối tượng được phép xem; mở đúng nhóm, người hoặc hóa đơn. | U007 |
| FR-11b | Tra cứu mặt hàng | Người dùng tìm theo tên hoặc tên gần đúng, lọc thời gian, nơi mua, danh mục hoặc khoảng giá. | Mở lần mua, đối chiếu ngày, nơi mua, đơn vị, đơn giá và hóa đơn nguồn. | U011 |

S11 minh họa phân loại sau OCR. Độ chính xác của phân loại và chất lượng gợi ý người thụ hưởng theo lịch sử cần xác minh bằng dữ liệu thật.

#### 3.2.2. Đặc tả yêu cầu phi chức năng

| Mã | Yêu cầu | Tiêu chí kiểm tra |
| --- | --- | --- |
| NFR-01 | Kiểm soát truy cập | Kiểm tra quyền ở thời điểm đọc hoặc ghi, kể cả khi mở từ tìm kiếm, thông báo hay liên kết cũ. Người mất quyền xem lý do và dữ liệu hiển thị được làm mới. |
| NFR-02 | Toàn vẹn và truy vết | Tổng phân bổ bằng tổng cần chia. Mỗi giao dịch thực nhận được ghi một lần. Người có quyền truy được bản gốc, lý do, người thao tác, thời điểm và khoản điều chỉnh. |
| NFR-03 | Khả năng sử dụng | Màn xác nhận nêu rõ đối tượng, thay đổi về trạng thái hoặc số tiền và lối xem lại. Kiểm tra nhãn trợ năng, vùng chạm, trạng thái tab và số tiền dài ở chiều rộng 320 px. |
| NFR-04 | Khôi phục sau gián đoạn | Mở lại ứng dụng sau khi lưu nháp và kiểm tra các dòng hàng, phạm vi và phần gán. Khi kết quả thao tác chưa rõ, giữ dữ liệu đã nhập và cho kiểm tra trạng thái trước khi thử lại. |
| NFR-05 | Phản hồi OCR | Proposal đặt mục tiêu nhận dạng trong vài giây. Đo từ lúc chọn ảnh đến khi mở màn rà soát trên Android mục tiêu. Nhóm cần chốt tập ảnh, thiết bị và ngưỡng nghiệm thu. |
| NFR-06 | Riêng tư của ảnh | Xác minh quá trình nhận dạng chạy trên thiết bị và không gửi ảnh đến dịch vụ OCR đám mây. |
| NFR-07 | Tương thích Android | Khi có bản triển khai, chạy luồng đăng nhập, hóa đơn và xác nhận khoản nhận trên phiên bản Android thấp nhất mà proposal đặt mục tiêu (8.0) và một phiên bản mới hơn. Chốt thiết bị kiểm thử trước nghiệm thu. |

Ở giai đoạn thiết kế, rà nhãn, bố cục và phản hồi trên Figma. Kiểm thử Android, OCR thật, truy cập qua API và xử lý mất kết nối cần bản triển khai. Ngưỡng thời gian OCR vẫn chờ nhóm chốt cùng tập ảnh và thiết bị đo.

**Quy tắc nghiệp vụ dùng chung**

- **BR-01.** Tính phần dùng theo từng dòng hàng bằng số nguyên VND. Tổng tiền sau làm tròn bằng tổng cần chia. Thứ tự phân bổ đồng dư và quy tắc giảm giá chung trong Figma là phương án minh họa, chờ nhóm xác nhận.
- **BR-02.** Bản nháp, bản nháp đã bỏ và hóa đơn đã hủy nằm ngoài thống kê chính thức và đợt tất toán mới. Phần tự dùng của người ứng thuộc chi tiêu cá nhân. Phần ứng hộ mới tạo công nợ.
- **BR-03.** Chỉ hóa đơn đã chốt, còn hiệu lực và còn số dư mới được chọn cho đợt tất toán. Khi chọn theo cặp, công nợ của người khác vẫn mở.
- **BR-04.** Báo đã chuyển đưa khoản vào trạng thái đang thanh toán. Xác nhận thực nhận mới làm giảm số dư. Nếu nhận một phần, phần chênh lệch vẫn mở. Khi số dư đã đổi, hệ thống yêu cầu đối chiếu trước khi ghi nhận.
- **BR-05.** Hóa đơn có khoản chờ xác nhận phải đối chiếu khoản đó trước khi điều chỉnh phần liên quan. Khi đã nhận tiền, điều chỉnh hoặc hủy tạo chênh lệch phải trả hoặc hoàn riêng và giữ giao dịch gốc.
- **BR-06.** Bỏ bản nháp, hủy hóa đơn, lưu trữ nhóm, gỡ người quen và thu hồi liên kết là các thao tác thay đổi trạng thái hoặc quyền. Hệ thống giữ bản ghi tài chính và quyền truy cập còn hiệu lực.

<a id="exma-muc-3-3"></a>

### 3.3. Trạng thái và điều kiện chuyển

| Đối tượng | Chuyển trạng thái | Điều kiện và phản hồi |
| --- | --- | --- |
| Bản nháp | Đang soạn → Đã bỏ → Đang soạn | Bỏ bản nháp đưa mục sang Thùng rác. Khôi phục trả dữ liệu về kho để tiếp tục soạn. Công nợ và thống kê giữ nguyên trong cả hai lần chuyển. |
| Hóa đơn chia món | Đang soạn → Chờ phần sử dụng → Sẵn sàng chốt → Đã chốt | Bước xin chọn món là tùy chọn. Chủ hóa đơn xử lý phần cần duyệt, kiểm tra trường bắt buộc và đối chiếu tổng trước khi chốt. |
| Hóa đơn đã chốt | Đã chốt → Điều chỉnh hoặc Đã hủy | Hiển thị lý do và phần chia trước/sau. Nếu đang chờ xác nhận khoản chuyển thì xử lý khoản liên quan trước. Nếu đã nhận tiền thì tính chênh lệch riêng. |
| Khoản thanh toán | Chưa thanh toán → Đang thanh toán → Đã thanh toán hoặc Còn dư | Báo chuyển tạo việc cần đối chiếu. Xác nhận số thực nhận giảm số dư. Khi chưa thấy tiền, số dư giữ nguyên. Khi số dư đổi trong lúc xem, yêu cầu tải lại trước khi xác nhận. |
| Lời mời | Chờ → Chấp nhận, hết hạn hoặc bị thu hồi | Chỉ lời mời còn hiệu lực tạo tư cách mới. Khi mở lại lời mời đã xử lý, hiển thị kết quả hiện tại. |
| Thông báo | Chưa đọc → Đã đọc. Việc liên quan có trạng thái xử lý riêng. | Đánh dấu đã đọc thay đổi dấu hiển thị. Khi mở việc đã xử lý ở nơi khác, phản ánh kết quả mới nhất. |

**Cách kiểm tra phép tính.** Với mỗi dòng, lấy đơn giá nhân số lượng rồi đối chiếu tổng các phần dùng với thành tiền. Với mỗi người, cộng phần của họ theo dòng và ngày mua để ra chi tiêu, đồng thời tách số đã ứng. Phần người ứng tự dùng chỉ xuất hiện trong chi tiêu. Đối với tất toán nhóm, tổng vị thế ròng của tất cả người tham gia bằng 0. Mỗi lệnh chuyển trong phương án phải giải thích được từ danh sách hóa đơn nguồn. Sau mỗi xác nhận, số dư giảm đúng số thực nhận đã ghi. Quy tắc chia đồng dư, giảm giá chung và kỳ thống kê của khoản hoàn cần nhóm chốt trước khi nghiệm thu triển khai.

**Quyết định nghiệp vụ cần chốt**

| Quyết định | Ca dùng để chốt | Điều kiện cần giữ |
| --- | --- | --- |
| Chia đồng dư | Chia 100.000 ₫ cho ba người. | Các phần là số nguyên và cộng đúng 100.000 ₫. Nhóm cần thống nhất thứ tự nhận đồng dư. |
| Giảm giá toàn hóa đơn | Hai dòng 120.000 ₫ và 80.000 ₫ có giảm giá chung 10.000 ₫. | Tổng sau giảm là 190.000 ₫. Nhóm cần chốt quy tắc phân bổ giảm giá vào từng dòng. |
| Kỳ thống kê khoản hoàn | Mua tháng 11, quán hoàn tiền tháng 12. | Giữ lịch sử gốc và khoản điều chỉnh. Nhóm cần chốt kỳ hiển thị phần chi đã giảm. |

<a id="exma-muc-3-4"></a>

### 3.4. Ma trận quyền theo ngữ cảnh

| Thao tác | Người thực hiện | Kiểm tra tại thời điểm thao tác |
| --- | --- | --- |
| Tạo bản nháp cá nhân hoặc chia trực tiếp | Khách hoặc người có tài khoản | Chế độ khách sử dụng dữ liệu cục bộ. Vào chức năng nhóm hoặc đồng bộ dẫn tới xác thực. |
| Mời, gỡ thành viên, lưu trữ và mở lại nhóm | Chủ nhóm hoặc vai trò được cấp quyền theo thao tác | Kiểm tra tư cách hiện tại, lời mời còn hiệu lực và khoản đang vướng trước khi rời nhóm. |
| Chọn món và gửi phần sử dụng | Người được mời chọn | Yêu cầu còn hiệu lực, người dùng còn quyền và hóa đơn vẫn ở bước nhận lựa chọn. |
| Duyệt, chốt, điều chỉnh hoặc hủy | Chủ hóa đơn | Đúng phiên bản nguồn. Kiểm tra quyền, phân bổ, trạng thái chuyển tiền và phần chênh lệch trước khi ghi. |
| Báo đã chuyển và xác nhận thực nhận | Bên trả và bên nhận tương ứng | Kiểm tra khoản nguồn, trạng thái mới nhất và lịch sử ghi nhận. Hai giao dịch cùng số tiền cần được phân biệt bằng thông tin bổ sung. |
| Mở từ tìm kiếm, thông báo hoặc liên kết | Người còn quyền xem đối tượng | Truy xuất lại quyền hiện tại. Link hết hiệu lực ngừng cấp quyền qua link. Người có quyền độc lập vẫn mở từ đường dẫn phù hợp. |

<a id="exma-muc-4"></a>

## 4. Đặc tả yêu cầu

<a id="exma-muc-4-1"></a>

### 4.1. Sơ đồ Use Case

Ba sơ đồ UML nhóm tác nhân và mục tiêu theo nghiệp vụ. Tác nhân đứng ngoài ranh giới ExMa. Đường nối cho biết vai trò tham gia trực tiếp. Những điều kiện như chọn OCR thay cho nhập tay hoặc mở đặt lại mật khẩu từ Đăng nhập được mô tả trong các nhánh ở mục 4.2.

#### 4.1.1. Tài khoản, cộng tác và tra cứu

![Hình 4.1. Tài khoản, cộng tác và tra cứu](../images/use-case-tai-khoan.svg)

#### 4.1.2. Hóa đơn và phân bổ

![Hình 4.2. Hóa đơn và phân bổ](../images/use-case-hoa-don.svg)

#### 4.1.3. Công nợ và tất toán

![Hình 4.3. Công nợ và tất toán](../images/use-case-cong-no.svg)

<a id="exma-muc-4-2"></a>

### 4.2. Đặc tả Use Case

Nhãn nhánh như **3a** dẫn về bước 3 của luồng chính. Hậu điều kiện nêu dữ liệu đã thay đổi hoặc được giữ nguyên.

#### 4.2.1. U001 · Lập và chốt hóa đơn chia món

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U001 |
| **Tên Use Case** | Lập và chốt hóa đơn chia món |
| **Tóm tắt** | Lập hóa đơn, phân bổ từng món và ghi nhận phần chi chính thức. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Người lập có quyền tạo trong phạm vi đã chọn. Hóa đơn nhóm chỉ dùng thành viên hợp lệ. |
| **Kết quả** | Hóa đơn đã chốt, có phần chi từng người và khoản ứng hộ tương ứng. |
| **Kịch bản chính** | 1. Chủ hóa đơn mở nút **+** và chọn **Nhập thủ công**.<br>2. Hệ thống mở form. Chủ hóa đơn chọn Cá nhân, Nhóm hoặc Chia trực tiếp, rồi nhập tên, nơi mua và ngày mua.<br>3. Hệ thống lưu bản nháp. Chủ hóa đơn thêm từng dòng với tên hàng, đơn giá và số lượng.<br>4. Hệ thống tính thành tiền từng dòng. Chủ hóa đơn xác nhận hoặc đổi người ứng, sau đó gán người dùng từng món.<br>5. Hệ thống kiểm tra dữ liệu và hiện tổng hóa đơn, phần tự dùng và khoản ứng hộ theo từng người.<br>6. Chủ hóa đơn đối chiếu phần chia và chọn **Chốt hóa đơn**.<br>7. Hệ thống kiểm tra lại quyền, dữ liệu nguồn và phiên bản trước khi ghi hóa đơn chính thức.<br>8. Hệ thống mở hóa đơn đã chốt và cập nhật công nợ của người liên quan. |
| **Kịch bản phụ** | **1a. Chọn ảnh.** Hệ thống chuyển sang U004 và dùng dữ liệu đã rà soát để tiếp tục bước 4.<br>**4a. Cần hỏi thành viên.** Chủ hóa đơn gửi yêu cầu qua U005 rồi mở lại bản nháp sau khi duyệt.<br>**5a. Thiếu người dùng món hoặc trường bắt buộc.** Hệ thống chỉ rõ dòng cần sửa, giữ dữ liệu và chặn bước chốt.<br>**6a. Quay lại sửa.** Hệ thống giữ dữ liệu đã nhập và cho xem lại phần chia sau khi sửa.<br>**7a. Nhóm hoặc phiên bản đã đổi.** Hệ thống yêu cầu rà lại phần gán hoặc xem bản mới trước khi chốt.<br>**7b. Nhấn chốt lặp hoặc chưa rõ kết quả.** Hệ thống cho kiểm tra trạng thái và chỉ ghi một hóa đơn. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Áp dụng BR-01 và BR-02.<br>Thử chốt đồng thời từ hai thiết bị. Hệ thống ghi một phiên bản hiệu lực và phần chi từng người cộng đúng tổng. |
| **Yêu cầu chức năng liên quan** | FR-03a, FR-04a, FR-04c, FR-04d |

#### 4.2.2. U002 · Xác nhận đã nhận khoản chuyển

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U002 |
| **Tên Use Case** | Xác nhận đã nhận khoản chuyển |
| **Tóm tắt** | Đối chiếu khoản được báo chuyển và ghi nhận số thực nhận. |
| **Tác nhân** | Người nhận |
| **Điều kiện tiên quyết** | Có khoản chờ xác nhận và người thao tác là người nhận. |
| **Kết quả** | Lưu số thực nhận và cập nhật số dư hoặc đóng khoản đã nhận đủ. |
| **Kịch bản chính** | 1. Người nhận mở khoản đang thanh toán từ **Công nợ** hoặc **Thông báo**.<br>2. Hệ thống kiểm tra quyền nhận và hiển thị người trả, số tiền báo chuyển, số dư và hóa đơn nguồn.<br>3. Người nhận đối chiếu giao dịch bên ngoài ExMa và chọn xác nhận số thực nhận.<br>4. Hệ thống cho kiểm tra số sẽ ghi, số dư dự kiến và khoản sẽ cập nhật.<br>5. Người nhận xác nhận. Hệ thống kiểm tra lại số dư và lần ghi nhận của khoản chuyển.<br>6. Hệ thống lưu số thực nhận, cập nhật trạng thái từng khoản và mở lối xem lịch sử. |
| **Kịch bản phụ** | **3a. Chưa thấy tiền.** Người nhận chọn **Chưa thấy tiền**. Kết thúc lần đối chiếu này với số dư và số thực nhận giữ nguyên.<br>**4a. Nhận một phần.** Nhập 100.000 ₫ trên khoản 180.000 ₫, xem số còn 80.000 ₫ rồi tiếp tục bước 5. Sau bước 6, lịch sử có lần nhận 100.000 ₫ và khoản còn mở.<br>**5a. Số dư thay đổi.** Hệ thống dừng ghi và quay về bước 2 với số dư mới để người nhận đối chiếu.<br>**5b. Hai giao dịch cùng số tiền.** Đối chiếu thêm giờ, mã giao dịch nếu có và trạng thái ghi nhận trước khi xác nhận.<br>**6a. Mất kết nối sau khi xác nhận.** Cho kiểm tra trạng thái trước khi gửi lại để tránh ghi hai lần. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Áp dụng BR-04.<br>Thử gửi lặp cùng lần xác nhận. Số dư và số thực nhận chỉ thay đổi một lần. |
| **Yêu cầu chức năng liên quan** | FR-07c, FR-07d |

#### 4.2.3. U003 · Truy cập và đăng ký tài khoản

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U003 |
| **Tên Use Case** | Truy cập và đăng ký tài khoản |
| **Tóm tắt** | Chọn dùng nhanh hoặc xác thực để dùng nhóm và đồng bộ. |
| **Tác nhân** | Khách, Người có tài khoản |
| **Điều kiện tiên quyết** | Có thể mở ứng dụng. Người dùng chưa có phiên đăng nhập hợp lệ. |
| **Kết quả** | Vào phạm vi khách hoặc phiên đã xác thực. |
| **Kịch bản chính** | 1. Người dùng mở màn Đăng nhập có phần giới thiệu ExMa.<br>2. Hệ thống hiển thị ô email và mật khẩu, nút Google và các lối tạo tài khoản, quên mật khẩu, dùng thử.<br>3. Người dùng nhập thông tin và gửi yêu cầu.<br>4. Hệ thống kiểm tra đầu vào, xác thực và mở Trang chủ khi thành công. |
| **Kịch bản phụ** | **1a. Dùng thử.** Ứng dụng mở chế độ khách với dữ liệu cục bộ. Khi khách chọn tính năng nhóm hoặc đồng bộ, ứng dụng dẫn tới đăng nhập.<br>**2a. Tạo tài khoản.** Người dùng nhập tên, email và mật khẩu, hoàn tất bước xác thực rồi xem lựa chọn nhập bản nháp cục bộ nếu có.<br>**2b. Quên mật khẩu.** Chuyển sang U015.<br>**3a. Email sai hoặc xác thực thất bại.** Hệ thống chỉ trường cần sửa hoặc giữ email để thử lại.<br>**4a. Mã hoặc liên kết hết hạn.** Cho gửi lại và sửa email khi cần. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03, NFR-04.<br>Khi mất mạng, giữ email đã nhập và cho thử lại. Luồng khôi phục dùng phản hồi chung cho cả email có và chưa có tài khoản. |
| **Yêu cầu chức năng liên quan** | FR-01a, FR-01b, FR-01c |

#### 4.2.4. U004 · Quét và rà soát hóa đơn

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U004 |
| **Tên Use Case** | Quét và rà soát hóa đơn |
| **Tóm tắt** | Đưa dữ liệu từ ảnh vào bản nháp sau bước rà soát. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Người lập có quyền tạo hóa đơn và có thể chụp hoặc chọn ảnh. |
| **Kết quả** | Lưu các dòng đã rà soát vào bản nháp để tiếp tục U001. |
| **Kịch bản chính** | 1. Chủ hóa đơn mở nút **+** và chọn thêm ảnh hoặc chụp ảnh.<br>2. Ứng dụng mở thư viện hoặc camera. Người dùng chọn ảnh cần nhận dạng.<br>3. Ứng dụng xử lý ảnh trên thiết bị và mở **Rà soát hóa đơn**.<br>4. Hệ thống hiển thị tên hàng, đơn giá, số lượng và đánh dấu chênh lệch nếu tổng dòng khác tổng nhận dạng.<br>5. Chủ hóa đơn kiểm tra ảnh, mở từng dòng cần sửa và bổ sung dòng còn thiếu.<br>6. Hệ thống tính lại từng thành tiền và tổng sau mỗi lần sửa.<br>7. Chủ hóa đơn xác nhận sử dụng dữ liệu. Hệ thống đưa các dòng đã rà vào bản nháp U001. |
| **Kịch bản phụ** | **2a. Camera bị từ chối.** Cho chọn ảnh từ thư viện hoặc nhập tay.<br>**3a. Ảnh thiếu mép, quá lớn hoặc không đọc được.** Giải thích lỗi và cho chụp lại, chọn ảnh khác hoặc nhập tay.<br>**5a. Số lượng bằng 0 hoặc trường sai định dạng.** Báo tại ô cần sửa và giữ các trường hợp lệ.<br>**5b. Đổi ảnh sau khi sửa dòng.** Cho xem ảnh hưởng trước khi thay kết quả.<br>**7a. Rời khi rà soát.** Giữ tiến độ và cho mở lại đúng bản nháp. |
| **Ràng buộc phi chức năng** | NFR-04, NFR-05, NFR-06.<br>Đo từ lúc chọn ảnh đến khi mở S11. Kiểm tra quá trình nhận dạng chạy trên thiết bị và giữ bản nháp khi rời màn. |
| **Yêu cầu chức năng liên quan** | FR-03c, FR-08a, FR-08b |

#### 4.2.5. U005 · Gửi, chọn và duyệt phần sử dụng

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U005 |
| **Tên Use Case** | Gửi, chọn và duyệt phần sử dụng |
| **Tóm tắt** | Thu thập phần dùng của từng thành viên trước khi chốt. |
| **Tác nhân** | Chủ hóa đơn, Người tham gia chia |
| **Điều kiện tiên quyết** | Hóa đơn nhóm còn ở bản nháp. Thành viên liên quan có quyền truy cập. |
| **Kết quả** | Các lựa chọn đã duyệt được dùng để tính phần chia khi chốt. |
| **Kịch bản chính** | 1. Chủ hóa đơn mở hóa đơn nhóm và chọn gửi yêu cầu chọn món.<br>2. Hệ thống kiểm tra quyền của chủ hóa đơn và người nhận trước khi phát yêu cầu.<br>3. Thành viên mở thông báo hoặc hóa đơn được chia và chọn các món mình dùng.<br>4. Hệ thống cập nhật phần tiền dự kiến và cho thành viên xem lại trước khi gửi.<br>5. Thành viên gửi phần chọn. Hệ thống hiển thị trạng thái chờ duyệt.<br>6. Chủ hóa đơn mở **Duyệt phần sử dụng**, đối chiếu phần đã gửi và người còn thiếu.<br>7. Chủ hóa đơn duyệt. Hệ thống đưa phần đã duyệt vào bước xem lại của U001. |
| **Kịch bản phụ** | **2a. Quyền người nhận đã đổi.** Dừng gửi cho người đó và yêu cầu rà danh sách.<br>**4a. Không dùng món nào.** Cho gửi lựa chọn 0 và phân biệt với chưa phản hồi.<br>**6a. Thành viên gửi bản mới.** Hệ thống yêu cầu chủ hóa đơn xem bản mới trước khi duyệt.<br>**6b. Người mở không phải chủ.** Hiển thị dữ liệu theo quyền và ẩn thao tác duyệt.<br>**7a. Hóa đơn đã chốt hoặc bị khóa.** Hệ thống chặn cập nhật cũ và cho xem trạng thái mới. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04.<br>Kiểm tra lại quyền tại thời điểm gửi và duyệt. Chủ hóa đơn đang xem phiên bản cũ phải mở lại trước khi ghi. |
| **Yêu cầu chức năng liên quan** | FR-04b |

#### 4.2.6. U006 · Quản lý nhóm và thành viên

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U006 |
| **Tên Use Case** | Quản lý nhóm và thành viên |
| **Tóm tắt** | Quản lý nhóm, lời mời và tư cách thành viên. |
| **Tác nhân** | Người có tài khoản, Chủ nhóm |
| **Điều kiện tiên quyết** | Người dùng đăng nhập. Các thao tác quản lý yêu cầu quyền tương ứng. |
| **Kết quả** | Nhóm, lời mời hoặc tư cách thành viên được cập nhật theo quyền. |
| **Kịch bản chính** | 1. Người có tài khoản mở danh sách nhóm từ **Trang chủ**.<br>2. Người dùng tạo nhóm hoặc mở nhóm đã tham gia. Hệ thống hiển thị hóa đơn và thành viên được phép xem.<br>3. Chủ nhóm mở **Thành viên**, chọn người hoặc lời mời cần quản lý.<br>4. Hệ thống hiển thị người, vai trò và ảnh hưởng trước khi cập nhật.<br>5. Chủ nhóm xác nhận. Hệ thống cập nhật danh sách, quyền và trạng thái liên quan.<br>6. Người có lời mời mở lời mời. Hệ thống kiểm tra hiệu lực trước khi ghi nhận tham gia. |
| **Kịch bản phụ** | **3a. Mời trùng hoặc mời nhầm.** Hiển thị lời mời đang chờ và cho chủ nhóm thu hồi.<br>**4a. Chủ nhóm muốn rời.** Yêu cầu bàn giao nếu còn thành viên khác.<br>**4b. Thành viên còn khoản mở.** Hiển thị khoản vướng và đường đến Công nợ.<br>**5a. Lưu trữ nhóm.** Dừng hóa đơn và lời mời mới, báo lời mời đang chờ hết hiệu lực và giữ lịch sử theo quyền.<br>**5b. Mở lại nhóm.** Khôi phục hoạt động và dùng lời mời mới.<br>**6a. Lời mời đã xử lý hoặc hết hiệu lực.** Hiện kết quả hiện tại và lối quay về. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-03. Áp dụng BR-06.<br>Thử mở lại lời mời đã thu hồi và đường dẫn hóa đơn sau khi rời nhóm. Quyền mở được kiểm tra riêng cho từng bản ghi. |
| **Yêu cầu chức năng liên quan** | FR-02a, FR-02b, FR-02c |

#### 4.2.7. U007 · Tìm, lọc và mở hóa đơn

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U007 |
| **Tên Use Case** | Tìm, lọc và mở hóa đơn |
| **Tóm tắt** | Truy hồi hóa đơn hoặc mở đúng nhóm và người từ tìm kiếm. |
| **Tác nhân** | Khách, Người có tài khoản |
| **Điều kiện tiên quyết** | Có quyền truy cập dữ liệu cục bộ hoặc dữ liệu đã được cấp quyền. |
| **Kết quả** | Mở đúng bản ghi và giữ ngữ cảnh tìm kiếm khi quay lại. |
| **Kịch bản chính** | 1. Người dùng mở **Hóa đơn**. Hệ thống nhóm các hóa đơn được phép xem theo ngày, ngày mới nhất trước.<br>2. Người dùng nhập từ khóa hoặc mở **Bộ lọc**.<br>3. Hệ thống cho chọn thời gian, người hoặc nhóm và trạng thái.<br>4. Người dùng chọn **Áp dụng**. Hệ thống hiển thị kết quả và các điều kiện đang dùng.<br>5. Người dùng chọn một kết quả. Hệ thống kiểm tra lại quyền và mở đúng hóa đơn nguồn.<br>6. Khi quay lại, hệ thống giữ từ khóa và bộ lọc. |
| **Kịch bản phụ** | **1a. Tìm từ Trang chủ.** Hiển thị kết quả theo loại và mở đúng nhóm, người hoặc hóa đơn.<br>**3a. Khoảng ngày sai.** Báo ngày kết thúc phải từ ngày bắt đầu trở đi và giữ điều kiện đã chọn.<br>**4a. Không có kết quả.** Cho đổi từ khóa hoặc đặt lại bộ lọc.<br>**5a. Hai bản ghi trùng tên.** Hiển thị ngày, số tiền hoặc ngữ cảnh để phân biệt.<br>**5b. Quyền thay đổi khi đang xem.** Hệ thống hiện lý do và làm mới kết quả theo quyền hiện tại. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03.<br>Thử quay lại từ chi tiết để kiểm tra bộ lọc. Thử mất quyền giữa lúc thấy kết quả và lúc mở chi tiết. |
| **Yêu cầu chức năng liên quan** | FR-05a, FR-11a |

#### 4.2.8. U008 · Chọn hóa đơn và lập đợt tất toán

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U008 |
| **Tên Use Case** | Chọn hóa đơn và lập đợt tất toán |
| **Tóm tắt** | Đối chiếu công nợ và xem phương án thanh toán theo phạm vi được chọn. |
| **Tác nhân** | Người có tài khoản |
| **Điều kiện tiên quyết** | Có ít nhất một hóa đơn đã chốt, còn hiệu lực và còn công nợ trong phạm vi người dùng được phép xử lý. |
| **Kết quả** | Lưu đợt tất toán với phương án đã xác nhận và các hóa đơn nguồn. |
| **Kịch bản chính** | 1. Người dùng mở **Công nợ** và xem chiều cần trả, cần nhận và hóa đơn nguồn.<br>2. Người dùng chọn phạm vi theo cặp hoặc theo nhóm.<br>3. Hệ thống liệt kê hóa đơn còn công nợ hợp lệ để chọn.<br>4. Người dùng chọn các hóa đơn cần xử lý và mở **Phương án tất toán**.<br>5. Hệ thống tính bù trừ trong phạm vi đã chọn và hiển thị ai trả ai, số tiền và nguồn tương ứng.<br>6. Người dùng đối chiếu phương án và xác nhận tạo đợt.<br>7. Hệ thống kiểm tra lại nguồn, ghi đợt và mở chi tiết từng khoản. |
| **Kịch bản phụ** | **2a. Chọn theo cặp.** Các khoản của người còn lại vẫn mở.<br>**4a. Chưa chọn nguồn hoặc chỉ còn nguồn không hợp lệ.** Chặn xem phương án và giải thích điều kiện.<br>**5a. Bù trừ về 0.** Hiện kết quả không phát sinh khoản chuyển.<br>**7a. Nguồn đổi trong lúc xem.** Hệ thống loại dữ liệu không hợp lệ và yêu cầu xem phương án mới.<br>**7b. Mất mạng sau khi tạo đợt.** Cho kiểm tra trạng thái trước khi tạo lại. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Áp dụng BR-03.<br>Đối chiếu tổng nghĩa vụ theo các nguồn trước và sau bù trừ. Gửi lại sau lỗi mạng chỉ được tạo một đợt. |
| **Yêu cầu chức năng liên quan** | FR-06a, FR-06b |

#### 4.2.9. U009 · Báo đã chuyển tiền

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U009 |
| **Tên Use Case** | Báo đã chuyển tiền |
| **Tóm tắt** | Thông báo cho người nhận về khoản chuyển bên ngoài ExMa. |
| **Tác nhân** | Người trả |
| **Điều kiện tiên quyết** | Khoản cần trả còn mở và người thao tác là người trả. |
| **Kết quả** | Khoản chờ người nhận đối chiếu. Lịch sử có lần báo chuyển. |
| **Kịch bản chính** | 1. Người trả mở khoản **Cần trả** từ Công nợ hoặc chi tiết đợt tất toán.<br>2. Hệ thống kiểm tra quyền và hiển thị người nhận, số tiền, hóa đơn nguồn và thông tin nhận tiền được chia sẻ.<br>3. Người trả dùng thông tin hiển thị để chuyển tiền bên ngoài ExMa.<br>4. Người trả quay lại và chọn **Báo đã chuyển**.<br>5. Hệ thống hiển thị khoản sẽ báo để kiểm tra và ghi lần báo sau xác nhận.<br>6. Hệ thống cập nhật trạng thái đang thanh toán và cho người nhận mở khoản để đối chiếu qua U002. |
| **Kịch bản phụ** | **2a. QR hoặc lối mở ứng dụng ngân hàng không dùng được.** Cho xem thông tin nhận tiền đã được chia sẻ để nhập tay.<br>**4a. Báo nhầm.** Cho rút báo trong trạng thái cho phép và ghi lại thay đổi.<br>**5a. Khoản đã đổi trong lúc chuyển.** Yêu cầu đối chiếu số dư và lịch sử.<br>**6a. Kết quả gửi chưa rõ.** Kiểm tra trạng thái trước khi báo lại. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Áp dụng BR-04.<br>Thử bấm báo chuyển lặp và kiểm tra số dư. Báo chuyển cập nhật trạng thái, số dư giữ nguyên cho tới lần thực nhận. |
| **Yêu cầu chức năng liên quan** | FR-07a, FR-07b |

#### 4.2.10. U010 · Điều chỉnh hóa đơn đã chốt

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U010 |
| **Tên Use Case** | Điều chỉnh hóa đơn đã chốt |
| **Tóm tắt** | Điều chỉnh phần chia hóa đơn với lịch sử đối chiếu. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Hóa đơn đã chốt và người thao tác có quyền thực hiện. |
| **Kết quả** | Hóa đơn, công nợ hiệu lực và lịch sử phản ánh thay đổi. Giao dịch thực nhận trước đó vẫn truy vết được. |
| **Kịch bản chính** | 1. Chủ hóa đơn mở hóa đơn đã chốt ở chế độ xem.<br>2. Hệ thống hiển thị thao tác điều chỉnh tương ứng với quyền và trạng thái thanh toán.<br>3. Chủ hóa đơn chọn thao tác, nhập lý do và dữ liệu sửa nếu có.<br>4. Hệ thống hiển thị phần cũ, phần mới, số thực nhận và ảnh hưởng theo từng người.<br>5. Chủ hóa đơn xác nhận sau khi đối chiếu bản xem trước.<br>6. Hệ thống kiểm tra lại phiên bản và trạng thái thanh toán, sau đó ghi thay đổi.<br>7. Hệ thống mở trạng thái mới và đường dẫn tới hóa đơn gốc, lịch sử hoặc khoản điều chỉnh. |
| **Kịch bản phụ** | **2a. Muốn hủy hóa đơn.** Chuyển sang U017.<br>**2b. Có khoản chờ xác nhận.** Mở khoản liên quan để đối chiếu trước khi sửa phần bị ảnh hưởng.<br>**4a. Đã nhận một phần hoặc toàn bộ.** Tách khoản phải trả thêm hoặc hoàn khỏi giao dịch gốc.<br>**6a. Trạng thái đổi khi xem trước.** Dừng cập nhật và yêu cầu xem lại ảnh hưởng.<br>**6b. Kết quả chưa rõ.** Giữ lý do đã nhập và cho kiểm tra trạng thái. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-03, NFR-04. Áp dụng BR-05 và BR-06.<br>Kiểm tra bản gốc và lần điều chỉnh đều truy được sau khi có tiền thực nhận. Màn xác nhận phải cho thấy chênh lệch theo từng người. |
| **Yêu cầu chức năng liên quan** | FR-05b |

#### 4.2.11. U011 · Xem chi tiêu và tra cứu mặt hàng

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U011 |
| **Tên Use Case** | Xem chi tiêu và tra cứu mặt hàng |
| **Tóm tắt** | Đối chiếu phần sử dụng theo kỳ, danh mục và lịch sử mua. |
| **Tác nhân** | Khách, Người có tài khoản |
| **Điều kiện tiên quyết** | Có quyền xem dữ liệu trong phạm vi tra cứu. |
| **Kết quả** | Hiển thị tổng phần chi hoặc kết quả tra cứu có lối đến hóa đơn nguồn. |
| **Kịch bản chính** | 1. Người dùng mở **Cá nhân** và chọn tổng quan chi tiêu.<br>2. Hệ thống hiển thị kỳ đang xem, tổng phần sử dụng và phân loại.<br>3. Người dùng đổi kỳ hoặc chọn danh mục. Hệ thống cập nhật tổng và danh sách nguồn theo cùng điều kiện.<br>4. Người dùng mở một dòng để xem các món cấu thành phần chi và tiền ứng hộ nếu có.<br>5. Hệ thống hiển thị hóa đơn nguồn và phần phân bổ liên quan theo quyền. |
| **Kịch bản phụ** | **1a. Tra cứu mặt hàng.** Người dùng mở **Tra cứu**, nhập tên hoặc tên gần đúng và dùng bộ lọc thời gian, cửa hàng, danh mục hoặc khoảng giá.<br>**2a. Kỳ trống.** Hiện **Chưa có số liệu**. Nếu có hóa đơn hợp lệ nhưng phần sử dụng bằng 0 thì hiển thị **0 ₫**.<br>**3a. Không tìm thấy mặt hàng.** Giữ từ khóa và cho sửa hoặc bỏ lọc.<br>**4a. Các lần mua khác đơn vị.** Hiển thị đơn vị cạnh giá để người dùng tự đối chiếu.<br>**5a. Quyền nguồn thay đổi.** Hiện trạng thái phù hợp và quay về kết quả được phép xem. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-03. Áp dụng BR-02.<br>Đối chiếu tổng kỳ với hóa đơn nguồn và phân bổ theo món. Thử đổi kỳ để kiểm tra tổng, danh mục và danh sách cùng cập nhật. |
| **Yêu cầu chức năng liên quan** | FR-09a, FR-09b, FR-11b |

#### 4.2.12. U012 · Mở và xử lý thông báo

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U012 |
| **Tên Use Case** | Mở và xử lý thông báo |
| **Tóm tắt** | Đi đến đúng hóa đơn, lời mời hoặc khoản cần xử lý. |
| **Tác nhân** | Người có tài khoản |
| **Điều kiện tiên quyết** | Người dùng đã đăng nhập và có thông báo trong phạm vi tài khoản. |
| **Kết quả** | Cập nhật trạng thái đọc. Kết quả xử lý phản ánh trạng thái của đối tượng. |
| **Kịch bản chính** | 1. Người dùng mở tab **Thông báo**.<br>2. Hệ thống hiển thị danh sách mới nhất trước, kèm dấu chưa đọc và trạng thái xử lý nếu có.<br>3. Người dùng chọn một mục.<br>4. Hệ thống kiểm tra trạng thái và quyền trên đối tượng, đánh dấu đã đọc và mở đúng chi tiết.<br>5. Người dùng thực hiện thao tác ở use case tương ứng nếu yêu cầu còn hiệu lực.<br>6. Khi quay lại, hệ thống hiển thị trạng thái mới và giữ ngữ cảnh danh sách. |
| **Kịch bản phụ** | **2a. Danh sách trống hoặc lỗi tải.** Phân biệt từng trạng thái và hiện **Thử lại** khi tải lỗi.<br>**2b. Có sự kiện mới khi đang xem.** Giữ vị trí cuộn và cập nhật danh sách phù hợp.<br>**4a. Lời mời hết hạn hoặc quyền bị thu hồi.** Hiện lý do và lối quay về.<br>**5a. Đã xử lý trên thiết bị khác.** Hiện kết quả hiện tại và chặn lặp thao tác.<br>**6a. Đánh dấu đã đọc hết.** Bỏ dấu chưa đọc và giữ lịch sử. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03, NFR-04.<br>Thử thông báo đã đọc nhưng còn việc phải xử lý và yêu cầu đã xử lý ở thiết bị khác. Hai trạng thái đọc và xử lý thể hiện độc lập. |
| **Yêu cầu chức năng liên quan** | FR-10a, FR-10b |

#### 4.2.13. U013 · Quản lý bản nháp

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U013 |
| **Tên Use Case** | Quản lý bản nháp |
| **Tóm tắt** | Tiếp tục, bỏ hoặc khôi phục phần đang nhập. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có bản nháp thuộc phạm vi người thao tác. |
| **Kết quả** | Bản nháp tiếp tục được chỉnh sửa hoặc chuyển sang Đã bỏ theo lựa chọn. |
| **Kịch bản chính** | 1. Chủ hóa đơn mở tab **Hóa đơn** và chọn bản nháp.<br>2. Hệ thống kiểm tra quyền, mở dữ liệu đã lưu và khôi phục tiến độ.<br>3. Chủ hóa đơn tiếp tục nhập hoặc mở menu chọn **Bỏ bản nháp**.<br>4. Hệ thống hiển thị tên bản nháp, trạng thái sau thao tác và lối khôi phục.<br>5. Chủ hóa đơn xác nhận. Hệ thống chuyển bản nháp vào **Thùng rác**.<br>6. Để khôi phục, chủ hóa đơn chuyển sang **Thùng rác**, chọn bản nháp và xác nhận khôi phục.<br>7. Hệ thống đưa bản nháp về trạng thái có thể sửa. |
| **Kịch bản phụ** | **2a. Ứng dụng bị đóng khi nhập.** Mở lần lưu gần nhất, gồm dòng hàng và phần gán đã ghi.<br>**3a. Bỏ một dòng khi soạn.** Cho **Hoàn tác** ngay trong màn nhập.<br>**5a. Quyền hoặc phiên bản đã đổi.** Báo trạng thái mới và giữ dữ liệu vừa nhập khi có thể.<br>**6a. Bản nháp đã được khôi phục ở nơi khác.** Hiển thị trạng thái hiện tại và mở đúng bản ghi. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03, NFR-04. Áp dụng BR-02 và BR-06.<br>Đóng và mở ứng dụng sau khi lưu nháp. Kiểm tra đúng dòng hàng, phần gán và trạng thái sau khi bỏ hoặc khôi phục. |
| **Yêu cầu chức năng liên quan** | FR-03b |

#### 4.2.14. U014 · Thu hồi liên kết chia sẻ

| Thuộc tính | Nội dung chi tiết |
| --- | --- |
| **Use case ID** | U014 |
| **Tên Use Case** | Thu hồi liên kết chia sẻ |
| **Tóm tắt** | Kết thúc quyền xem đã cấp qua một liên kết hóa đơn. |
| **Tác nhân** | Chủ hóa đơn |
| **Điều kiện tiên quyết** | Có liên kết còn hiệu lực và người thao tác có quyền thu hồi. |
| **Kết quả** | Liên kết ngừng cấp quyền. Các quyền riêng vẫn được áp dụng. |
| **Kịch bản chính** | 1. Chủ hóa đơn mở đúng hóa đơn và vào quản lý chia sẻ.<br>2. Hệ thống kiểm tra quyền và hiển thị liên kết đang cấp quyền xem.<br>3. Chủ hóa đơn chọn liên kết cần thu hồi.<br>4. Hệ thống cho xem phạm vi quyền sẽ hết hiệu lực và bản ghi liên quan.<br>5. Chủ hóa đơn xác nhận. Hệ thống kiểm tra lại quyền rồi vô hiệu hóa liên kết.<br>6. Khi có người mở đường dẫn cũ, hệ thống kiểm tra quyền hiện tại và hiển thị kết quả phù hợp. |
| **Kịch bản phụ** | **3a. Liên kết đã thu hồi ở nơi khác.** Hiện trạng thái hiện tại và tránh ghi lặp.<br>**5a. Mất quyền quản lý trong lúc xác nhận.** Dừng thao tác và làm mới màn.<br>**6a. Người mở chỉ có quyền qua link.** Hiện lý do không còn truy cập được và làm mới bản xem trước.<br>**6b. Người mở vẫn có quyền riêng.** Cho mở hóa đơn từ lối tương ứng. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-03. Áp dụng BR-06.<br>Mở cùng một liên kết sau thu hồi bằng người chỉ có quyền qua liên kết và người có quyền riêng. Kết quả phải phản ánh nguồn cấp quyền. |
| **Yêu cầu chức năng liên quan** | FR-05d |

#### 4.2.15. U015 · Đặt lại mật khẩu

| Thuộc tính | Nội dung |
| --- | --- |
| Tác nhân | Người dùng cần khôi phục quyền truy cập. |
| Tiền điều kiện | Người dùng có thể mở màn Quên mật khẩu từ Đăng nhập. |
| Luồng chính | 1. Nhập email và gửi yêu cầu.<br>2. ExMa hiển thị phản hồi chung và mở màn nhập mã sáu số.<br>3. Người dùng nhập mã còn hiệu lực.<br>4. ExMa mở biểu mẫu đặt mật khẩu mới. Người dùng nhập và xác nhận.<br>5. Khi lưu thành công, ExMa thông báo kết quả và cho trở về Đăng nhập. |
| Luồng thay thế | **1a. Email sai định dạng.** Chỉ rõ trường cần sửa, giữ email và quay lại bước 1.<br>**3a. Mã sai.** Giữ màn nhập mã để thử lại ở bước 3.<br>**3b. Mã hết hạn.** Cho gửi lại và quay về bước 3 với mã mới.<br>**4a. Mật khẩu hoặc xác nhận chưa hợp lệ.** Giữ biểu mẫu, chỉ rõ trường cần sửa và quay lại bước 4. |
| Hậu điều kiện | Thành công thì có thể đăng nhập bằng mật khẩu mới. Khi chưa hoàn tất, mật khẩu hiện tại vẫn có hiệu lực. |
| Yêu cầu | FR-01d, NFR-01, NFR-04. Mã trong Figma là dữ liệu mẫu. |

#### 4.2.16. U016 · Quản lý hồ sơ, thông tin nhận tiền và phiên

| Thuộc tính | Nội dung |
| --- | --- |
| Tác nhân | Người có phiên đăng nhập hợp lệ. |
| Tiền điều kiện | Người dùng đang ở Cá nhân. |
| Luồng chính | 1. Mở Cài đặt.<br>2. Chọn Chỉnh sửa hồ sơ hoặc Nhận tiền.<br>3. Xem dữ liệu đang lưu, thay đổi các trường cần thiết rồi chọn lưu.<br>4. ExMa kiểm tra dữ liệu, thông báo kết quả và hiển thị thông tin đã lưu. |
| Luồng thay thế | **3a. Hủy chỉnh sửa.** Quay về Cài đặt và giữ dữ liệu cũ.<br>**4a. Dữ liệu chưa hợp lệ hoặc chưa lưu được.** Giữ biểu mẫu để sửa hoặc thử lại.<br>**2a. Đăng xuất.** Mở xác nhận. Nếu đồng ý, kết thúc phiên và về Đăng nhập. Nếu hủy, quay về Cài đặt và giữ phiên. |
| Hậu điều kiện | Thay đổi chỉ có hiệu lực sau khi lưu thành công. Đăng xuất đã xác nhận kết thúc phiên. |
| Yêu cầu | FR-01e, NFR-01, NFR-04. |

#### 4.2.17. U017 · Hủy hóa đơn đã chốt

| Thuộc tính | Nội dung |
| --- | --- |
| Tác nhân | Chủ hóa đơn. |
| Tiền điều kiện | Hóa đơn đã chốt và người thao tác còn quyền quản lý. |
| Luồng chính | 1. Mở hóa đơn và chọn Hủy.<br>2. ExMa hiển thị hóa đơn, số tiền, người bị ảnh hưởng và trạng thái chuyển tiền.<br>3. Chủ hóa đơn nhập lý do và xác nhận.<br>4. ExMa kiểm tra lại phiên bản và trạng thái tiền.<br>5. ExMa ghi trạng thái Đã hủy, giữ bản gốc và đưa hóa đơn ra khỏi nguồn đủ điều kiện cho đợt mới. |
| Luồng thay thế | **2a. Có khoản chờ xác nhận.** Mở khoản liên quan để đối chiếu, rồi quay lại bước 2 với trạng thái mới.<br>**2b. Đã thực nhận.** Xem phần cần hoàn và xác nhận ở bước 3. Bước 5 giữ các lần nhận cũ và ghi nghĩa vụ hoàn riêng.<br>**3a. Hủy xác nhận.** Quay về chi tiết; hóa đơn và công nợ giữ nguyên.<br>**4a. Nguồn vừa thay đổi.** Dừng ghi và quay lại bước 2. |
| Hậu điều kiện | Hóa đơn gốc còn trong lịch sử. Công nợ cũ hết hiệu lực theo phần bị hủy; khoản hoàn, nếu có, được theo dõi riêng. |
| Yêu cầu | FR-05c, NFR-01, NFR-02, NFR-04, BR-05. |

<a id="exma-muc-5"></a>

## 5. Bản mẫu (Prototype)

Phần này theo dõi từng thao tác qua ảnh Figma. Khi đổi vai hoặc chuyển sang ví dụ khác, chú thích ghi rõ bối cảnh. Các màn xác thực, nhận dạng ảnh, đồng bộ, thông báo và ghi nhận chuyển tiền minh họa hành vi dự kiến bằng dữ liệu mẫu.

[Mở prototype từ Trang chủ](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=102-6084) · [Mở prototype từ Đăng nhập](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=102-6003)

<a id="exma-muc-5-1"></a>

### 5.1. Truy cập và khôi phục tài khoản

**Đối chiếu yêu cầu** U003, U015 · FR-01a–FR-01d.

Người dùng mở ứng dụng. Màn truy cập có email, Google, tạo tài khoản và dùng thử. Các bước xác thực trong Figma dùng dữ liệu mô phỏng.

**Bước minh họa 1.** Người dùng chọn cách đăng nhập hoặc vào chế độ khách.

![Hình 5.1. Người dùng chọn cách đăng nhập hoặc vào chế độ khách.](../images/figma-s01-dang-nhap.png)

[Hình 5.1 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6003)

**Bước minh họa 2.** Email không hợp lệ được báo tại biểu mẫu để người dùng sửa và thử lại.

![Hình 5.2. Email không hợp lệ được báo tại biểu mẫu để người dùng sửa và thử lại.](../images/figma-email-sai.png)

[Hình 5.2 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9019)

**Bước minh họa 3.** Từ Quên mật khẩu, nhập email và gửi yêu cầu khôi phục.

![Hình 5.3. Từ Quên mật khẩu, nhập email và gửi yêu cầu khôi phục.](../images/figma-quen-mat-khau.png)

[Hình 5.3 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6067)

**Bước minh họa 4.** Sau khi gửi email khôi phục, người dùng nhập mã sáu số hoặc chọn gửi lại mã.

![Hình 5.4. Sau khi gửi email khôi phục, người dùng nhập mã sáu số hoặc chọn gửi lại mã.](../images/figma-ma-dat-lai.png)

[Hình 5.4 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14515)

**Bước minh họa 5.** Mã hợp lệ mở biểu mẫu đặt mật khẩu mới.

![Hình 5.5. Mã hợp lệ mở biểu mẫu đặt mật khẩu mới.](../images/figma-dat-mat-khau-moi.png)

[Hình 5.5 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14469)

**Bước minh họa 6.** ExMa báo đã đổi mật khẩu và cho trở về Đăng nhập.

![Hình 5.6. ExMa báo đã đổi mật khẩu và cho trở về Đăng nhập.](../images/figma-doi-mat-khau-xong.png)

[Hình 5.6 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14498)

<a id="exma-muc-5-2"></a>

### 5.2. Lập hóa đơn từ ảnh và phân bổ phần dùng

**Đối chiếu yêu cầu** U004, U001 · FR-08a–FR-08b, FR-04a–FR-04c.

Luồng chính theo H01, Bữa tối nhà mình có tổng in 360.000 ₫, từ cảnh báo OCR đến hóa đơn đã chốt. Cuối mục có một ví dụ riêng về chia đều 180.000 ₫.

**Bước minh họa 1.** ExMa báo tổng nhận dạng 330.000 ₫ lệch 30.000 ₫ so với tổng in và đánh dấu dòng Nước.

![Hình 5.7. ExMa báo tổng nhận dạng 330.000 ₫ lệch 30.000 ₫ so với tổng in và đánh dấu dòng Nước.](../images/figma-s11-ra-soat-ocr.png)

[Hình 5.7 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6385)

**Bước minh họa 2.** Chủ hóa đơn mở dòng Nước để sửa dữ liệu nhận dạng trước khi chia.

![Hình 5.8. Chủ hóa đơn mở dòng Nước để sửa dữ liệu nhận dạng trước khi chia.](../images/figma-sua-dong-nuoc.png)

[Hình 5.8 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8789)

**Bước minh họa 3.** Sau bước rà soát, chủ hóa đơn đi tiếp tới màn gán người dùng theo từng dòng.

![Hình 5.9. Sau bước rà soát, chủ hóa đơn đi tiếp tới màn gán người dùng theo từng dòng.](../images/figma-ocr-gan-nguoi.png)

[Hình 5.9 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8817)

**Bước minh họa 4.** Chủ hóa đơn mở bước xem lại phần chia sau khi gán người dùng từng món trong luồng từ ảnh.

![Hình 5.10. Chủ hóa đơn mở bước xem lại phần chia sau khi gán người dùng từng món trong luồng từ ảnh.](../images/figma-ocr-xem-lai.png)

[Hình 5.10 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8855)

**Bước minh họa 5.** Sau khi chốt, ExMa mở chi tiết H01 360.000 ₫ để đối chiếu phần chia và công nợ.

![Hình 5.11. Sau khi chốt, ExMa mở chi tiết H01 360.000 ₫ để đối chiếu phần chia và công nợ.](../images/figma-s07-chi-tiet.png)

[Hình 5.11 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6230)

#### Ví dụ độc lập. Chia đều 180.000 ₫

**Bước minh họa 6.** Trong ví dụ chia Pizza, chủ hóa đơn chọn đúng những người đã dùng món.

![Hình 5.12. Trong ví dụ chia Pizza, chủ hóa đơn chọn đúng những người đã dùng món.](../images/figma-s12-chia-mon.png)

[Hình 5.12 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6436)

**Bước minh họa 7.** Ở ví dụ 180.000 ₫, chủ hóa đơn kiểm tra ba phần 60.000 ₫ trước khi chốt.

![Hình 5.13. Ở ví dụ 180.000 ₫, chủ hóa đơn kiểm tra ba phần 60.000 ₫ trước khi chốt.](../images/figma-s13-xem-lai.png)

[Hình 5.13 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6477)

<a id="exma-muc-5-3"></a>

### 5.3. Bỏ và khôi phục bản nháp

**Đối chiếu yêu cầu** U013 · FR-03b.

Chủ bản nháp thao tác trong Kho hóa đơn. Nháp đã bỏ chuyển vào Thùng rác và vẫn có thể phục hồi.

**Bước minh họa 1.** Kho hiển thị Nháp đi chợ và công tắc sang Thùng rác.

![Hình 5.14. Kho hiển thị Nháp đi chợ và công tắc sang Thùng rác.](../images/figma-s06-hoa-don.png)

[Hình 5.14 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6146)

**Bước minh họa 2.** ExMa cho xem bản nháp và yêu cầu xác nhận trước khi đưa vào Thùng rác.

![Hình 5.15. ExMa cho xem bản nháp và yêu cầu xác nhận trước khi đưa vào Thùng rác.](../images/figma-xac-nhan-bo-nhap.png)

[Hình 5.15 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=376-11528)

**Bước minh họa 3.** Sau khi bỏ, bản nháp không còn trong Kho. Công tắc Thùng rác dẫn đến danh sách đã bỏ.

![Hình 5.16. Sau khi bỏ, Kho phản hồi thao tác và mở lối xem bản nháp đã bỏ.](../images/figma-da-bo-nhap.png)

[Hình 5.16 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=379-12739)

**Bước minh họa 4.** Thùng rác có bản nháp đã bỏ. Chọn bản nháp để xem và khôi phục.

![Hình 5.17. Thùng rác có bản nháp đã bỏ. Chọn bản nháp để xem và khôi phục.](../images/figma-thung-rac-co-nhap.png)

[Hình 5.17 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=378-11781)

**Bước minh họa 5.** Chi tiết bản nháp đã bỏ có thao tác khôi phục.

![Hình 5.18. Chi tiết bản nháp đã bỏ có thao tác khôi phục.](../images/figma-ban-nhap-da-bo.png)

[Hình 5.18 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=376-11543)

**Bước minh họa 6.** Từ thao tác khôi phục, prototype dẫn đến màn Nháp đi chợ để tiếp tục chỉnh sửa.

![Hình 5.19. Từ thao tác khôi phục, prototype dẫn đến màn Nháp đi chợ để tiếp tục chỉnh sửa.](../images/figma-ban-nhap-mo-lai.png)

[Hình 5.19 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7548)

**Bước minh họa 7.** Khi không có bản nháp đã bỏ, Thùng rác giải thích nơi sẽ tìm thấy nháp sau thao tác bỏ.

![Hình 5.20. Khi không có bản nháp đã bỏ, Thùng rác giải thích nơi sẽ tìm thấy nháp sau thao tác bỏ.](../images/figma-thung-rac.png)

[Hình 5.20 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=489-17908)

<a id="exma-muc-5-4"></a>

### 5.4. Thành viên gửi phần dùng, chủ hóa đơn duyệt

**Đối chiếu yêu cầu** U005 · FR-04b.

Hai vai trò dùng hai màn khác nhau. Thành viên khai phần của mình. Chủ hóa đơn quyết định phần nào được đưa vào kết quả chốt.

**Bước minh họa 1.** Thành viên chọn những món mình đã dùng.

![Hình 5.21. Thành viên chọn những món mình đã dùng.](../images/figma-s14-chon-mon.png)

[Hình 5.21 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6521)

**Bước minh họa 2.** Thành viên thấy xác nhận đã gửi phần sử dụng.

![Hình 5.22. Thành viên thấy xác nhận đã gửi phần sử dụng.](../images/figma-da-gui-phan-dung.png)

[Hình 5.22 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8414)

**Bước minh họa 3.** Chủ hóa đơn xem phần thành viên gửi trước khi duyệt.

![Hình 5.23. Chủ hóa đơn xem phần thành viên gửi trước khi duyệt.](../images/figma-s15-duyet-phan-dung.png)

[Hình 5.23 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6569)

**Bước minh họa 4.** Sau khi duyệt Bình, màn phân biệt phần đã duyệt với phần còn chờ Chi.

![Hình 5.24. Sau khi duyệt Bình, màn phân biệt phần đã duyệt với phần còn chờ Chi.](../images/figma-da-duyet-binh.png)

[Hình 5.24 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=191-7072)

<a id="exma-muc-5-5"></a>

### 5.5. Tất toán, báo chuyển và xác nhận thực nhận

**Đối chiếu yêu cầu** U008, U009, U002 · FR-06a–FR-07d.

Người lập đợt đối chiếu hóa đơn nguồn. Người trả báo đã chuyển, còn người nhận đối chiếu giao dịch bên ngoài ExMa. Hai ví dụ 270.000 ₫ và 180.000 ₫ có nguồn khác nhau.

**Bước minh họa 1.** Trong phương án bù trừ, Bình cần chuyển An 270.000 ₫, còn vị thế ròng của Chi bằng 0 ₫.

![Hình 5.25. Trong phương án bù trừ, Bình cần chuyển An 270.000 ₫, còn vị thế ròng của Chi bằng 0 ₫.](../images/figma-s21-phuong-an.png)

[Hình 5.25 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6822)

**Bước minh họa 2.** Sau khi báo chuyển, người trả thấy khoản chờ An xác nhận.

![Hình 5.26. Sau khi báo chuyển, người trả thấy khoản chờ An xác nhận.](../images/figma-binh-cho-xac-nhan.png)

[Hình 5.26 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8461)

**Bước minh họa 3.** Ở ví dụ 270.000 ₫, An có thể xác nhận đã nhận hoặc báo chưa thấy tiền.

![Hình 5.27. Ở ví dụ 270.000 ₫, An có thể xác nhận đã nhận hoặc báo chưa thấy tiền.](../images/figma-s23-xac-nhan-nhan.png)

[Hình 5.27 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6886)

**Bước minh họa 4.** Trong ca độc lập 180.000 ₫, An chọn ghi nhận số thực nhận 100.000 ₫.

![Hình 5.28. Trong ca độc lập 180.000 ₫, An chọn ghi nhận số thực nhận 100.000 ₫.](../images/figma-nhan-thieu.png)

[Hình 5.28 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12233)

**Bước minh họa 5.** ExMa cho xem lại số tiền trước khi ghi nhận.

![Hình 5.29. ExMa cho xem lại số tiền trước khi ghi nhận.](../images/figma-xem-lai-nhan-thieu.png)

[Hình 5.29 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12254)

**Bước minh họa 6.** Sau khi ghi nhận 100.000 ₫, khoản còn mở 80.000 ₫.

![Hình 5.30. Sau khi ghi nhận 100.000 ₫, khoản còn mở 80.000 ₫.](../images/figma-con-khoan-mo.png)

[Hình 5.30 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12275)

<a id="exma-muc-5-6"></a>

### 5.6. Điều chỉnh sau tất toán

**Đối chiếu yêu cầu** U010, U017 · FR-05b–FR-05c.

Với H01 đã tất toán, quán hoàn cho An 60.000 ₫ tiền Nước. Phần Nước trước đó chia cho An và Chi, mỗi người 30.000 ₫.

**Bước minh họa 1.** Chi tiết giữ lần thanh toán đầu, ghi quán hoàn 60.000 ₫ và hiển thị tổng sau hoàn 300.000 ₫.

![Hình 5.31. Chi tiết giữ lần thanh toán đầu, ghi quán hoàn 60.000 ₫ và hiển thị tổng sau hoàn 300.000 ₫.](../images/figma-hoan-tien.png)

[Hình 5.31 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=265-12173)

**Bước minh họa 2.** Mở khoản điều chỉnh để đối chiếu nghĩa vụ An hoàn Chi 30.000 ₫.

![Hình 5.32. Mở khoản điều chỉnh để đối chiếu nghĩa vụ An hoàn Chi 30.000 ₫.](../images/figma-phan-can-chuyen-lai.png)

[Hình 5.32 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=265-12244)

<a id="exma-muc-5-7"></a>

### 5.7. Điều hướng, tra cứu và quản lý tài khoản

**Đối chiếu yêu cầu** U006, U007, U011, U012, U016 · FR-01e, FR-02, FR-09–FR-11.

Các màn dưới đây là các điểm vào của những việc thường dùng. Mỗi ảnh minh họa một mục đích độc lập.

**Bước minh họa 1.** Tìm toàn app hoặc mở nhóm và bạn bè từ danh sách.

![Hình 5.33. Tìm toàn app hoặc mở nhóm và bạn bè từ danh sách.](../images/figma-s05-trang-chu.png)

[Hình 5.33 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6084)

**Bước minh họa 2.** Từ Nhà chung, đối chiếu hóa đơn và dữ liệu liên quan đến nhóm.

![Hình 5.34. Từ Nhà chung, đối chiếu hóa đơn và dữ liệu liên quan đến nhóm.](../images/figma-s17-nha-chung.png)

[Hình 5.34 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6631)

**Bước minh họa 3.** Từ mặt hàng Cà phê đen, xem lần mua và mở hóa đơn nguồn.

![Hình 5.35. Từ mặt hàng Cà phê đen, xem lần mua và mở hóa đơn nguồn.](../images/figma-s25-lich-su-mua.png)

[Hình 5.35 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6929)

**Bước minh họa 4.** Trong Hộp thông báo, phân biệt việc cần xử lý và cập nhật.

![Hình 5.36. Trong Hộp thông báo, phân biệt việc cần xử lý và cập nhật.](../images/figma-s27-thong-bao.png)

[Hình 5.36 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6997)

**Bước minh họa 5.** Cá nhân tách phần chi, Cần trả, Cần nhận và tiến độ thanh toán.

![Hình 5.37. Cá nhân tách phần chi, Cần trả, Cần nhận và tiến độ thanh toán.](../images/figma-s28-ca-nhan.png)

[Hình 5.37 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7058)

**Bước minh họa 6.** Mở Cài đặt từ Cá nhân để sửa hồ sơ, tùy chọn thông báo, nhận tiền hoặc đăng xuất.

![Hình 5.38. Mở Cài đặt từ Cá nhân để sửa hồ sơ, tùy chọn thông báo, nhận tiền hoặc đăng xuất.](../images/figma-cai-dat.png)

[Hình 5.38 · Mở khung Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9887)

<a id="exma-muc-5-8"></a>

### 5.8. Ca nghiệm thu bổ sung và cách đối chiếu

| Ca | Liên kết yêu cầu | Kết quả cần quan sát |
| --- | --- | --- |
| Cộng phần dùng từ hóa đơn H01 | FR-04a, FR-04c, FR-09a · U001, U011 | Pizza 180.000 ₫ chia An, Bình, Chi. Nước 60.000 ₫ chia An và Chi. Mì 120.000 ₫ thuộc Bình. Tổng phần An 90.000 ₫, Bình 180.000 ₫, Chi 90.000 ₫. An ứng 360.000 ₫ và cần nhận tổng 270.000 ₫. |
| OCR không đọc được ảnh hoặc camera bị từ chối | FR-08a · U004 | Có đường chụp lại, chọn ảnh hoặc nhập tay. Giữ tiến độ đã lưu khi người dùng quay lại. [Ca ảnh không đọc được](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=217-7831) |
| Đổi nhóm khi đã gán người | FR-04a, FR-04c · U001 | Báo phần phân bổ cần rà, giữ dữ liệu hợp lệ và chặn chốt khi còn xung đột. [Ca đổi nhóm](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=222-7961) |
| Số dư thay đổi trong lúc xác nhận | FR-07c · U002 | Dừng ghi theo số cũ, cho đối chiếu số dư hiện hành. Thử lại cùng lần ghi nhận chỉ làm giảm số dư một lần. [Ca số dư thay đổi](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=269-12242) |
| Liên kết chia sẻ bị thu hồi | FR-05d · U014 | Người chỉ có quyền qua link không còn mở được. Người còn quyền độc lập vẫn có thể mở từ danh sách tương ứng. |
| Không có dữ liệu và phần dùng bằng 0 | FR-09a · U011 | Kỳ không có hóa đơn hiện trạng thái trống. Kỳ có hóa đơn hợp lệ nhưng người dùng không có phần chi hiện 0 ₫. |

Các kết quả trên là tiêu chí nghiệm thu. Ảnh Figma xác nhận trạng thái được thiết kế. Kiểm thử dữ liệu thật, quyền máy chủ, mất kết nối và ghi nhận lặp cần bản triển khai.

<a id="exma-phu-luc-a"></a>

## Phụ lục A. Danh mục màn hình

Danh mục giữ mã màn của Figma để tra giao diện, điều hướng và các tình huống kiểm tra. S02 đã gộp vào S01.

### S01 · Đăng nhập và giới thiệu ExMa

**Thành phần màn hình.** Phần giới thiệu nằm trên biểu mẫu email và mật khẩu. Người dùng có thể đăng nhập bằng email, tiếp tục với Google, tạo tài khoản, quên mật khẩu hoặc dùng thử.

**Thao tác và điều hướng.** Đăng nhập thành công mở S05. Tạo tài khoản mở S03. Quên mật khẩu mở S04. Dùng thử vào phạm vi khách với dữ liệu cục bộ. Google và mã xác thực dùng dữ liệu mô phỏng trong prototype.

**Tình huống cần xác minh.** Sai thông tin hoặc mất mạng vẫn giữ email để thử lại. Chế độ khách mở được khi ngoại tuyến và hướng người dùng đăng nhập khi cần dùng nhóm hoặc đồng bộ. [Mở màn S01 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6003)

**Use case liên quan.** U003

### S03 · Tạo tài khoản

**Thành phần màn hình.** Form tạo tài khoản thu thập tên, email và mật khẩu trước bước xác thực.

**Thao tác và điều hướng.** Hoàn tất xác thực rồi mở ứng dụng. Nếu đi từ chế độ khách, cho người dùng quyết định có nhập bản nháp cục bộ hay không.

**Tình huống cần xác minh (03).** **03.1** Email đã đăng ký. Mời đăng nhập. **03.4** Đăng ký từ khách. Hỏi trước khi nhập bản nháp cục bộ. [Mở màn S03 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6041)

**Use case liên quan.** U003

### S04 · Quên mật khẩu

**Thành phần màn hình.** Màn tập trung vào ô email và thao tác gửi yêu cầu khôi phục.

**Thao tác và điều hướng.** Sau khi gửi email, hiển thị phản hồi chung và đưa người dùng đến màn nhập mã sáu số. Khi mã hợp lệ, người dùng đặt mật khẩu mới rồi quay về S01. [Màn nhập mã](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14515)

**Tình huống cần xác minh (04).** **04.1** Email chưa tồn tại. Cùng lời phản hồi như email hợp lệ. **04.3** Mã hết hạn. Cho gửi lại mã hoặc sửa địa chỉ email. [Mở màn S04 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6067)

**Use case liên quan.** U015

### S05 · Trang chủ

**Thành phần màn hình.** Trang chủ có thanh Tìm kiếm toàn chiều ngang, khu Nhóm, danh sách Bạn bè và người quen theo hàng dọc, thanh bốn tab và nút **+**. Mỗi hàng bạn bè có avatar, tên, số hóa đơn chung và vùng bấm trên cả hàng.

**Thao tác và điều hướng.** Chọn **Tất cả nhóm** để mở S16, chọn **Nhà chung** để mở S17 hoặc chọn một người để xem dữ liệu chung theo quyền. Nút **+** đưa vào luồng thêm ảnh hoặc nhập tay.

**Tình huống cần xác minh (05).** **05.1** Không có nhóm. Nêu cách tạo nhóm. **05.2** Hai người trùng tên. Thêm avatar và thông tin phân biệt. [Mở màn S05 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6084)

**Use case liên quan.** U006, U007, U001, U004

### S06 · Hóa đơn

**Thành phần màn hình.** Danh sách Kho hóa đơn gom theo ngày. Mỗi mục có tên, số tiền, ngữ cảnh nhóm hoặc người và trạng thái. Công tắc Kho hóa đơn / Thùng rác nằm đầu danh sách. Thùng rác chỉ chứa bản nháp đã bỏ và có màn rỗng riêng.

**Thao tác và điều hướng.** Tìm hoặc áp dụng bộ lọc rồi mở S07. Quay lại giữ từ khóa, bộ lọc và ngữ cảnh đang xem. Bản nháp mở để tiếp tục nhập. Bản nháp đã bỏ được mở từ Thùng rác để xác nhận khôi phục, sau đó trở về Kho hóa đơn.

**Tình huống cần xác minh (06).** **06.2** Kết quả rỗng. Hiện điều kiện và xóa lọc. **06.4** Tắt app khi nhập. Mở lại bản nháp đúng chỗ. [Mở màn S06 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6146)

**Use case liên quan.** U007, U013

### S07 · Bữa tối nhà mình

**Thành phần màn hình.** Chi tiết hiển thị ngày mua, nhóm, vai trò người mua và người ứng, các dòng hàng, phần chia, công nợ và ảnh gốc nếu có.

**Thao tác và điều hướng.** Mở chi tiết dòng hoặc phần phân bổ để đối chiếu. Hóa đơn đã chốt mở ở chế độ xem và có thao tác điều chỉnh hoặc hủy theo quyền.

**Tình huống cần xác minh (07).** **07.1** Người mua khác người ứng. Hiện cả hai. **07.3** Mất quyền khi mở đường dẫn cũ. Hiện màn an toàn. [Mở màn S07 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6230)

**Use case liên quan.** U007, U010, U014

### S08 · Thêm hóa đơn

**Thành phần màn hình.** Form thêm hóa đơn có phạm vi Cá nhân, Nhóm hoặc Chia trực tiếp, thông tin mua và các dòng hàng.

**Thao tác và điều hướng.** Chọn phạm vi trước khi gán người. Mở S09 để sửa dòng, tiếp tục gán ở S12 và xem lại ở S13. Rời màn có thể mở tiếp từ S06.

**Tình huống cần xác minh (08).** **08.2** Chưa chọn nhóm. Giữ tên, cửa hàng và ngày đã nhập. **08.3** Đổi nhóm. Báo nếu phần gán người bị ảnh hưởng. [Mở màn S08 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6287)

**Use case liên quan.** U001, U013

### S09 · Sửa dòng hàng

**Thành phần màn hình.** Màn sửa hiển thị tên hàng, số lượng và đơn giá cạnh nhau.

**Thao tác và điều hướng.** Áp dụng thay đổi để tính lại thành tiền và phần chia. Khi hủy, quay về hóa đơn đang nhập.

**Tình huống cần xác minh (09).** **09.1** Số lượng bằng 0. Giải thích và khóa áp dụng. **09.4** Giá đổi sau chia. Tính lại tất cả phần liên quan. [Mở màn S09 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6321)

**Use case liên quan.** U001, U004

### S10 · Quét hóa đơn

**Thành phần màn hình.** Màn quét hỗ trợ nguồn ảnh từ camera hoặc thư viện.

**Thao tác và điều hướng.** Chọn ảnh để nhận dạng rồi mở S11. Nếu ảnh không dùng được, có lối chọn lại hoặc nhập tay.

**Tình huống cần xác minh (10).** **10.1** Từ chối camera. Vào thư viện hoặc nhập tay. **10.2** Ảnh thiếu mép. Gợi ý chụp lại. [Mở màn S10 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6357)

**Use case liên quan.** U004

### S11 · Rà soát hóa đơn

**Thành phần màn hình.** Màn rà soát liệt kê dòng nhận dạng và đưa cảnh báo lệch tổng lên trước khi có chênh lệch.

**Thao tác và điều hướng.** Mở S09 để sửa, thêm dòng bị thiếu và đối chiếu lại tổng. Dùng kết quả để tiếp tục bản nháp.

**Tình huống cần xác minh (11).** **11.2** Tổng đọc lệch tổng in. Nổi cảnh báo cạnh số chênh. **11.4** Sửa đơn giá. Cập nhật thành tiền và tổng. [Mở màn S11 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6385)

**Use case liên quan.** U004

### S12 · Ai dùng Pizza?

**Thành phần màn hình.** Màn gán theo món hiển thị tên món, danh sách người và phần tiền dự kiến.

**Thao tác và điều hướng.** Chọn ít nhất một người dùng. Xem lại phân bổ trước khi chuyển S13.

**Tình huống cần xác minh (12).** **12.1** Bỏ chọn hết. Khóa xem lại. **12.3** Chia số lẻ VND. Phân bổ phần dư và giữ tổng. [Mở màn S12 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6436)

**Use case liên quan.** U001

### S13 · Xem lại hóa đơn nhóm

**Thành phần màn hình.** Màn bước 3/3 hiển thị tổng, nhóm, người ứng và phần của từng người. Dữ liệu mẫu 180.000 ₫ chia thành ba phần 60.000 ₫.

**Thao tác và điều hướng.** Chọn **Sửa phần chia** để quay về bước gán hoặc **Chốt hóa đơn** để xác nhận bản đã đối chiếu.

**Tình huống cần xác minh (13).** **13.1** Người ứng cũng dùng. Không tạo khoản tự trả. **13.4** Nguồn thay đổi trước khi chốt. Yêu cầu xem bản mới. [Mở màn S13 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6477)

**Use case liên quan.** U001

### S14 · Chọn món bạn dùng

**Thành phần màn hình.** Màn chọn món hiển thị danh sách dòng và phần chi dự kiến của thành viên.

**Thao tác và điều hướng.** Chọn hoặc bỏ món rồi gửi phần sử dụng. Sau khi gửi, xem trạng thái chờ chủ hóa đơn duyệt.

**Tình huống cần xác minh (14).** **14.1** Không dùng món nào. Vẫn gửi lựa chọn 0. **14.3** Đã gửi rồi. Trạng thái chờ duyệt rõ ràng. [Mở màn S14 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6521)

**Use case liên quan.** U005

### S15 · Duyệt phần sử dụng

**Thành phần màn hình.** Màn duyệt hiển thị phản hồi đã gửi và các thành viên còn thiếu phản hồi.

**Thao tác và điều hướng.** Chủ hóa đơn mở từng phần để đối chiếu, duyệt phần hợp lệ rồi quay lại bước xem trước S13.

**Tình huống cần xác minh (15).** **15.1** Chưa đủ phản hồi. Chỉ rõ ai còn thiếu. **15.3** Thành viên gửi bản mới khi đang duyệt. Xem lại phiên bản. [Mở màn S15 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6569)

**Use case liên quan.** U005, U001

### S16 · Nhóm của bạn

**Thành phần màn hình.** Danh sách nhóm thể hiện nhóm đã tham gia và lời mời đang chờ.

**Thao tác và điều hướng.** Chọn nhóm để mở S17. Lời mời mở theo trạng thái hiện tại.

**Tình huống cần xác minh (16).** **16.2** Tên nhóm trùng. Cho phân biệt bằng avatar và người quản lý. **16.3** Lời mời chờ. Tách khỏi nhóm đã tham gia. [Mở màn S16 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6609)

**Use case liên quan.** U006

### S17 · Nhà chung

**Thành phần màn hình.** Trang Nhà chung hiển thị hóa đơn, số tổng và công nợ của nhóm.

**Thao tác và điều hướng.** Mở hóa đơn nguồn, danh sách thành viên S18 hoặc Công nợ S19. Nhóm trống có lối thêm hóa đơn.

**Tình huống cần xác minh (17).** **17.1** Nhóm chưa có hóa đơn. Dẫn tới nút thêm. **17.4** Thành viên bị xóa. Dữ liệu mở theo quyền hiện tại. [Mở màn S17 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6631)

**Use case liên quan.** U006, U007, U008

### S18 · Thành viên Nhà chung

**Thành phần màn hình.** Danh sách thành viên hiển thị vai trò, người đang tham gia và lời mời.

**Thao tác và điều hướng.** Chọn mời, thu hồi hoặc rời nhóm theo quyền. Kiểm tra quyền quản lý và khoản mở trước khi xác nhận rời.

**Tình huống cần xác minh (18).** **18.2** Chủ nhóm muốn rời. Yêu cầu chuyển quyền trước. **18.3** Còn công nợ. Giải thích việc còn phải xử lý. [Mở màn S18 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6702)

**Use case liên quan.** U006

### S19 · Công nợ

**Thành phần màn hình.** Màn công nợ tách **Cần trả** và **Cần nhận**, kèm chiều tiền, số dư, trạng thái và hóa đơn nguồn.

**Thao tác và điều hướng.** Mở một khoản để đối chiếu hoặc đi tới S20 để lập phương án tất toán.

**Tình huống cần xác minh (19).** **19.1** Bạn cần trả và cần nhận cùng người. Tách chiều, không tự bù. **19.2** Khoản đã báo chuyển. Vẫn đang chờ. [Mở màn S19 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6740)

**Use case liên quan.** U008, U009, U002

### S20 · Chọn hóa đơn

**Thành phần màn hình.** Màn chọn hóa đơn hiển thị phạm vi và danh sách nguồn đủ điều kiện.

**Thao tác và điều hướng.** Chọn tập nguồn và đi tới S21. Khi nguồn mất hiệu lực, cập nhật danh sách trước khi tính.

**Tình huống cần xác minh (20).** **20.2** Chọn hóa đơn nháp. Không cho chọn. **20.3** Hóa đơn được thanh toán bởi thiết bị khác. Báo và bỏ lựa chọn cũ. [Mở màn S20 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6782)

**Use case liên quan.** U008

### S21 · Phương án tất toán

**Thành phần màn hình.** Phương án trình bày ai trả ai, số tiền sau bù trừ và hóa đơn nguồn.

**Thao tác và điều hướng.** Đổi tập nguồn để tính lại hoặc xác nhận tạo đợt và mở S22.

**Tình huống cần xác minh (21).** **21.1** Nợ chéo bù về 0. Hiện không phát sinh chuyển khoản. **21.4** Đổi tập nguồn. Tính lại trước khi tạo đợt. [Mở màn S21 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6822)

**Use case liên quan.** U008

### S22 · Đợt tất toán Nhà chung

**Thành phần màn hình.** Màn đợt tất toán hiển thị từng khoản, người trả, người nhận và trạng thái riêng.

**Thao tác và điều hướng.** Người trả báo chuyển. Người nhận mở khoản cần đối chiếu ở S23. Đợt hoàn tất mở ở chế độ xem lịch sử.

**Tình huống cần xác minh (22).** **22.1** Một trong hai khoản đã nhận. Giữ khoản còn mở. **22.4** Mất mạng sau khi tạo đợt. Kiểm tra trạng thái trước khi tạo lại. [Mở màn S22 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6866)

**Use case liên quan.** U008, U009, U002

### S23 · Xác nhận khoản nhận

**Thành phần màn hình.** Màn mẫu ghi **Bình đã báo chuyển**, An là người nhận và số cần đối chiếu là 270.000 ₫ từ hai hóa đơn Nhà chung.

**Thao tác và điều hướng.** Đối chiếu bên ngoài rồi chọn **Tôi đã nhận 270.000 ₫** hoặc **Chưa thấy tiền**. Kịch bản nhận một phần có bước kiểm tra số dư.

**Tình huống cần xác minh (23).** **23.1** Bấm nhầm đã nhận. Có bước kiểm tra lại. **23.2** Tiền chưa vào. Mở đối chiếu, giữ trạng thái. [Mở màn S23 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6886)

**Use case liên quan.** U002

### S24 · Tra cứu

**Thành phần màn hình.** Màn tra cứu tách ngữ cảnh tìm mặt hàng khỏi tìm hóa đơn. Kết quả cho thấy tên mặt hàng phù hợp với truy vấn.

**Thao tác và điều hướng.** Tìm theo tên hoặc tên gần đúng rồi mở S25 để xem các lần mua và nguồn.

**Tình huống cần xác minh (24).** **24.1** Gõ không dấu. Trả kết quả gần đúng. **24.4** Kết quả ngoài quyền xem. Không hiện dữ liệu. [Mở màn S24 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6906)

**Use case liên quan.** U011

### S25 · Cà phê đen

**Thành phần màn hình.** Chi tiết Cà phê đen hiển thị đơn giá gần nhất và các lần mua để so sánh.

**Thao tác và điều hướng.** Mở lần mua để xem hóa đơn nguồn. Kiểm tra ngày, nơi mua và đơn vị cạnh giá.

**Tình huống cần xác minh (25).** **25.1** Không cùng đơn vị. Ghi ly, kg, g bên cạnh giá. **25.3** Cùng ngày khác cửa hàng. Tách lần mua. [Mở màn S25 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6929)

**Use case liên quan.** U011

### S26 · Chi tiêu tháng 11

**Thành phần màn hình.** Màn chi tiêu hiển thị kỳ, tổng phần sử dụng, danh mục và hóa đơn nguồn.

**Thao tác và điều hướng.** Đổi kỳ để cập nhật đồng thời số tổng và danh sách. Mở khoản để xem phần dùng theo món và phần ứng hộ.

**Tình huống cần xác minh (26).** **26.2** Đổi kỳ. Các khoản và biểu đồ đổi cùng lúc. **26.3** Hóa đơn nháp. Không cộng vào chi tiêu. [Mở màn S26 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6963)

**Use case liên quan.** U011

### S27 · Thông báo

**Thành phần màn hình.** Danh sách thông báo có thứ tự mới nhất trước, dấu chưa đọc và trạng thái của việc cần xử lý. Hành động Đánh dấu đã đọc cùng hàng với tiêu đề Hộp thông báo.

**Thao tác và điều hướng.** Chọn mục để mở đúng hóa đơn, lời mời hoặc khoản tất toán. Quay lại danh sách sau khi xử lý.

**Tình huống cần xác minh (27).** **27.3** Bấm thông báo hết hiệu lực. Hiển thị lý do và đường về. **27.4** Hai thông báo cùng một khoản. Nhóm hoặc ghi đúng trạng thái mới nhất. [Mở màn S27 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6997)

**Use case liên quan.** U012

### S28 · Cá nhân

**Thành phần màn hình.** Cá nhân có tổng quan chi tiêu theo kỳ, hai ô Cần trả và Cần nhận cạnh nhau, và ba bộ đếm tiến độ thanh toán. Nút Cài đặt ở góc trên.

**Thao tác và điều hướng.** Mở S26 để xem chi tiêu. Bấm Cần trả hoặc Cần nhận để mở đúng chiều công nợ. Bấm Cài đặt để chỉnh sửa hồ sơ, tùy chọn thông báo, thông tin nhận tiền hoặc đăng xuất.

**Tình huống cần xác minh (28).** **28.1** Nút Cài đặt mở đúng màn. Hai vùng bấm công nợ khớp với hai ô và mở đúng chiều khoản. **28.2** Đổi ảnh rồi hủy. Giữ ảnh cũ. [Mở màn S28 trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7058)

**Use case liên quan.** U016, U011, U008

### Cài đặt · Tùy chọn tài khoản

**Thành phần màn hình.** Chỉnh sửa hồ sơ và Đăng xuất là hai hàng riêng. Thông báo và Nhận tiền nằm cạnh nhau trong khu Tùy chọn. Nhận tiền mở thông tin tài khoản ngân hàng và mã QR.

**Thao tác và điều hướng.** Vào từ biểu tượng ở Cá nhân. Quay lại về màn trước. Đăng xuất đi qua bước xác nhận phiên. [Mở Cài đặt trong Figma](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9887)
