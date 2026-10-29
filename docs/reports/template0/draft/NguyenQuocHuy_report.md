**NMCNPM \- ExMa \- 8**

**MỤC LỤC**

**[Các nội dung chính	1](#các-nội-dung-chính)**

[**1**	**Bảng đánh giá thành viên	2**](#bảng-đánh-giá-thành-viên)

[**2**	**Phát biểu bài toán sơ lược	3**](#phát-biểu-bài-toán-sơ-lược)

[**3**	**Giải pháp đề xuất	5**](#giải-pháp-đề-xuất)

[**4**	**Kế hoạch phát triển	8**](#kế-hoạch-phát-triển)

[**5**	**Kế hoạch nhân sự & chi phí	11**](#kế-hoạch-nhân-sự-&-chi-phí)

**Project Proposal**

# **Các nội dung chính** {#các-nội-dung-chính}

Mục tiêu tài liệu tập trung vào các chủ đề:

* Tạo ra tài liệu Project Proposal.
* Hoàn chỉnh tài liệu Project Proposal với các nội dung:
  * Phát biểu bài toán sơ lược
  * Giải pháp đề xuất
  * Kế hoạch phát triển
  * Kế hoạch nhân sự & chi phí
* Đọc hiểu tài liệu Project Proposal.

1. # **Bảng đánh giá thành viên** {#bảng-đánh-giá-thành-viên}

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| :---- | :---- | :---- | :---- |
| 24120063 | Nguyễn Quốc Huy | 100% |  |
| 24120189 | Nguyễn Phước Khang | 100% |  |
| 24120219 | Nguyễn Lê Minh Quân | 100% |  |
| 24120234 | Võ Đình Trường | 100% |  |

2. # **Phát biểu bài toán sơ lược** {#phát-biểu-bài-toán-sơ-lược}

**Bối cảnh.** Khi mua sắm cá nhân, người dùng thường không lưu lại đầy đủ hóa đơn nên khó kiểm tra giá cũ hoặc tìm món hàng đã mua. Vấn đề rõ hơn khi nhiều người đi chơi, thuê nhà hoặc ăn uống chung: một người có thể trả tiền cho cả nhóm, nhưng mỗi người chỉ sử dụng một phần. Nếu ghi chép bằng tin nhắn hay bảng tính, việc xác định phần đóng góp dễ bị sót; khi các khoản nợ đan xen, mọi người còn phải chuyển tiền qua lại nhiều lần.

**Mục tiêu.** ExMa là ứng dụng quản lý chi tiêu Mobile (Flutter), hướng tới bốn mục tiêu:

* **Quản lý chi tiêu cá nhân:** Quản lý chi tiêu riêng, lưu hóa đơn và tìm lại mặt hàng, cửa hàng hoặc mức giá đã mua trước đó.

* **Quản lý tập thể:** Chia sẻ hóa đơn theo nhóm, ghi nhận người trả và người sử dụng, đồng thời gộp các khoản cần hoàn lại.

* **Hỗ trợ thao tác lặp lại như đọc chữ từ hóa đơn, gợi ý phân loại và tính số tiền cần thanh toán.**

* **Bảo mật dữ liệu:** Hạn chế chia sẻ dữ liệu nhạy cảm bằng cách ưu tiên xử lý ảnh và tìm kiếm ngay trên điện thoại.

ExMa không phải ví điện tử hay ứng dụng ngân hàng. Sản phẩm hỗ trợ ghi nhận hóa đơn, xem lịch sử mua hàng, chia chi phí sinh hoạt và đối chiếu khoản nợ. Trong phạm vi đồ án, nhóm dự kiến xây dựng ứng dụng Flutter cho Android cùng API FastAPI và PostgreSQL; các chức năng sẽ được ưu tiên theo một MVP có thể hoàn thành trong khoảng 8 tuần.

**Nghiệp vụ chính.**

* Hóa đơn. Người dùng có thể nhập dữ liệu hoặc chụp hóa đơn để tạo danh sách mặt hàng, đơn giá, số lượng, ngày và địa điểm mua. Họ chọn người đã thanh toán và đánh dấu ai dùng từng món; một món có thể được chia cho nhiều người. Trước khi lưu chính thức, chủ hóa đơn kiểm tra lại tổng tiền và các phần được phân bổ.

* Lịch sử mua hàng. Người dùng tìm theo tên mặt hàng, kể cả khi gõ thiếu dấu hoặc sai nhẹ; có thể lọc theo ngày, cửa hàng, nhóm hàng và mức giá. Mỗi kết quả dẫn về hóa đơn ban đầu, giúp so sánh giá lần này với lần trước. Trang thống kê tổng hợp khoản chi theo tháng và một số nhóm phổ biến.

* Dùng thử không tài khoản. Người dùng có thể ghi hóa đơn cá nhân ở chế độ khách, dữ liệu nằm trên thiết bị. Muốn đồng bộ hoặc tham gia nhóm thì cần đăng nhập; bản MVP chưa đặt mục tiêu đồng bộ dữ liệu khách giữa nhiều máy.

* Nhóm chi tiêu. Nhóm có thể đại diện cho một chuyến đi, căn hộ hoặc bữa ăn đông người. Chủ hóa đơn có thể tự phân chia nếu đã biết ai dùng gì, hoặc gửi bản nháp vào nhóm để thành viên đánh dấu phần của mình. Các thay đổi do thành viên đề xuất vẫn cần chủ hóa đơn chấp thuận.

* Tất toán. Tổng kết khoản nợ. Người dùng chọn một hoặc nhiều hóa đơn đã xác nhận để xem số dư giữa các thành viên. Với nhóm có nhiều khoản trả chéo, hệ thống tính phương án bù trừ nhằm giảm số giao dịch; kết quả chỉ là đề xuất để mọi người thực hiện chuyển khoản bên ngoài ứng dụng.

* Thông tin nhận tiền. Thành viên có thể lưu ngân hàng, số tài khoản hoặc mã QR để người khác tiện sao chép. Ứng dụng không lưu số dư, không giữ tiền và không tự thực hiện chuyển khoản.

**Môi trường hoạt động và ràng buộc thiết kế & triển khai.**

* Ứng dụng: Flutter/Dart; chế độ khách lưu dữ liệu trên máy.

* OCR: dùng Google ML Kit trên thiết bị để trích xuất văn bản hóa đơn, tránh phải gửi ảnh lên dịch vụ bên ngoài.

* Backend: REST API bằng Python/FastAPI, PostgreSQL và Docker trên máy Linux; Firebase Cloud Messaging dùng cho thông báo đẩy.

* Dữ liệu tiền tệ dùng VND dạng số nguyên. API trao đổi qua HTTPS và dùng JWT cho phiên đăng nhập; ứng dụng chỉ cập nhật trạng thái thanh toán do người dùng khai báo. Thời lượng dự kiến là 8 tuần, với ưu tiên cho luồng tạo hóa đơn, chia nhóm và tính số dư.

3. # **Giải pháp đề xuất** {#giải-pháp-đề-xuất}

   1. #### ***Phần mềm***

      1. #### ***Danh sách các chức năng phần mềm***

Bảng user story chuyển nhu cầu sử dụng thành các yêu cầu có thể triển khai và kiểm thử trong phiên bản đầu.

| Nhu cầu | Yêu cầu |
| :---- | :---- |
| Là người mới, tôi muốn thử nhập một hóa đơn trước khi tạo tài khoản | Chế độ khách |
| Là người dùng, tôi muốn đăng ký và đăng nhập để dữ liệu được lưu lâu dài, dùng được trên nhiều thiết bị và tham gia nhóm | Đăng ký, đăng nhập |
| Là người dùng, tôi muốn thêm hoặc sửa từng món, số lượng và đơn giá | Nhập/sửa hóa đơn thủ công |
| Là người dùng, tôi muốn chụp hóa đơn và nhận bản nháp để kiểm tra | OCR hóa đơn |
| Là người dùng, tôi muốn gắn nhãn nhanh cho các khoản chi thường gặp | Gợi ý phân loại |
| Là người dùng, tôi muốn tìm lại món đã mua và so sánh giá theo thời gian | Tra cứu thông minh lịch sử mua sắm |
| Là người tạo hóa đơn, tôi muốn chia một món cho nhiều người | Gán người thụ hưởng |
| Là chủ hóa đơn, tôi muốn xem lại và xác nhận trước khi hóa đơn được tạo chính thức | Xác nhận hóa đơn |
| Là người dùng, tôi muốn lập nhóm tạm thời cho chuyến đi hoặc tiền nhà | Tạo và quản lý nhómQuản lý nhóm |
| Là chủ hóa đơn không nhớ ai dùng món nào, tôi muốn gửi hóa đơn vào nhóm để mọi người tự xác nhận phần của mình | Gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn duyệt các xác nhận thụ hưởng để đảm bảo thông tin đúng | Duyệt xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn xem gợi ý chia dựa trên lần trước nhưng vẫn tự sửa được | Gợi ý người thụ hưởng |
| Là người dùng, tôi muốn chọn nhiều hóa đơn để biết ai nợ ai bao nhiêu | Tất toán theo hóa đơn / theo cặp |
| Là thành viên, tôi muốn biết phương án bù trừ nào cần ít lần chuyển khoản hơn | Bù trừ khoản nợ theo nhóm |
| Là người liên quan, tôi muốn nhận thông báo khi có hóa đơn cần xác nhận thụ hưởng, hóa đơn được xác nhận hoặc có khoản phải trả | Thông báo |
| Là hai bên liên quan, tôi muốn đối chiếu trạng thái đã chuyển/đã nhận | Theo dõi trạng thái chuyển tiền |
| Là người nhận tiền, tôi muốn lưu thông tin tài khoản để người nợ chuyển nhanh, kể cả mở thẳng ứng dụng ngân hàng | Lưu thông tin thanh toán, điều hướng tới app ngân hàng |
| Là người dùng, tôi muốn có thể nhập và xem hóa đơn cá nhân khi mất mạng | Xử lý AI on-deviceHỗ trợ ngoại tuyến cơ bản |
| Là người dùng, tôi muốn được báo nếu OCR đọc thiếu hoặc sai tổng tiền | Phản hồi nhanh  Cảnh báo cần kiểm tra OCR |
| Là người dùng, tôi muốn dữ liệu tài chính chỉ người liên quan mới xem được | Bảo mật và phân quyền theo người dùng / nhóm |

**Quy tắc nghiệp vụ chính.**

* Người tạo hóa đơn được đặt làm người thanh toán mặc định, nhưng có thể sửa trước khi xác nhận.

* Tổng dòng hàng được tính từ đơn giá nhân số lượng; phần tiền được chia theo những người được đánh dấu là đã sử dụng món đó.

* Dòng hàng mà người thụ hưởng chính là người thanh toán thì không phát sinh khoản nợ.

* Các đề xuất phân chia từ thành viên phải được chủ hóa đơn chấp thuận trước khi có hiệu lực.

* Chỉ những hóa đơn đã được rà soát và xác nhận mới được đưa vào bảng tổng kết nợ.

* Việc chuyển tiền diễn ra ngoài hệ thống; ứng dụng chỉ lưu hai trạng thái do người dùng xác nhận là đã trả và đã nhận.

* Ảnh hóa đơn mặc định được xử lý cục bộ; không gửi ảnh tới dịch vụ AI đám mây.

  2. #### ***Kiến trúc tổng thể phần mềm***

Phần mềm sử dụng mô hình client–server. Ứng dụng đảm nhiệm giao diện, lưu dữ liệu khách và xử lý OCR; backend cung cấp REST API qua HTTPS/JSON, kiểm tra quyền truy cập và làm việc với PostgreSQL.

* **Ứng dụng Flutter:** giao diện nhập/quét hóa đơn, tìm kiếm và thống kê cá nhân, quản lý nhóm, xác nhận thụ hưởng, xem kết quả tất toán, nhận thông báo đẩy.

* **Chế độ khách:** lưu dữ liệu cục bộ trên thiết bị để dùng nhanh không cần tài khoản.

* **Expense Service:** hóa đơn, dòng hàng, người thụ hưởng, phân loại, tra cứu thông minh (lọc, khớp tên gần đúng, lần mua/đơn giá gần nhất) và thống kê chi tiêu.

* **Group Service:** nhóm, thành viên, gửi hóa đơn vào nhóm, xác nhận thụ hưởng.

* **Settlement Service:** tính toán khoản nợ, tối ưu tất toán theo cặp hoặc theo nhóm, theo dõi trạng thái chuyển tiền, lưu thông tin thanh toán.

* **Notification Service:** tạo thông báo và gửi qua Firebase Cloud Messaging.

* **PostgreSQL:** lưu người dùng, hóa đơn, dòng hàng, nhóm, phiếu tất toán và các khoản chuyển tiền.

Tra cứu và xử lý hóa đơn. Thiết kế ưu tiên các quy tắc dễ kiểm thử, không yêu cầu mô hình AI chạy trên máy chủ:

* OCR: ML Kit Text Recognition nhận dạng chữ trực tiếp trên Android; chất lượng ảnh đầu vào ảnh hưởng đến kết quả.

* Tách dòng hàng: dùng quy tắc và biểu thức chính quy để suy đoán tên món, số lượng, đơn giá; người dùng phải xem lại vì định dạng hóa đơn giữa các cửa hàng không đồng nhất.

* Phân loại và gợi ý: phân loại bằng từ khóa và gợi ý người thụ hưởng dựa trên thống kê lịch sử cục bộ, không cần huấn luyện mô hình.

* Tìm kiếm: chuẩn hóa chữ hoa/thường, dấu tiếng Việt và khoảng trắng, sau đó xếp hạng tên gần giống. Kết quả có thể mở hóa đơn gốc để người dùng tự đối chiếu giá và ngày mua.

  2. #### ***Phần cứng***

Hệ thống gồm ứng dụng Android và máy chủ backend; yêu cầu thiết bị như sau:

* Điện thoại: camera có thể lấy nét; khuyến nghị RAM từ 3 GB và khoảng 150 MB dung lượng trống. OCR và nhập hóa đơn cá nhân có thể dùng ngoại tuyến; nhóm và đồng bộ cần Internet.

* Máy chủ demo: Linux VPS khoảng 2 vCPU, RAM 2–4 GB và SSD từ 40 GB; chạy Docker, FastAPI và PostgreSQL, có HTTPS khi triển khai ra ngoài.

* Máy phát triển: máy tính của thành viên có Flutter SDK, Android Studio, Python…; nên có ít nhất một điện thoại Android thật để thử camera, OCR và thông báo.

4. # **Kế hoạch phát triển** {#kế-hoạch-phát-triển}

Dự án dự kiến kéo dài 8 tuần, chia thành các sprint ngắn. Phân tích và thiết kế được thực hiện sớm, còn kiểm thử bắt đầu ngay khi có các luồng đầu tiên thay vì đợi đến khi toàn bộ chức năng hoàn tất.

MVP gồm chế độ khách/tài khoản, tạo hóa đơn bằng tay và OCR, tìm kiếm lịch sử, thống kê cơ bản, nhóm, xác nhận người thụ hưởng, tính số dư, trạng thái thanh toán, thông báo và triển khai backend. Những tính năng như đa tiền tệ, đồng bộ ngoại tuyến phức tạp và tích hợp chuyển tiền được để ngoài phạm vi.

| Giai đoạn | Thời gian | Thành phẩm chính |
| :---- | :---- | :---- |
| **Phân tích yêu cầu** | Tuần 1 | Đặc tả yêu cầu, user story, use case, tiêu chí nghiệm thu và wireframe sơ bộ |
| **Thiết kế phần mềm** | Tuần 1–2 | ERD, activity diagram, kiến trúc, đặc tả REST API/OpenAPI và thiết kế giao diện |
| **Cài đặt** | Tuần 2–7 | Ứng dụng Flutter cho Android và backend FastAPI/PostgreSQL; triển khai theo 4 sprint |
| **Kiểm thử** | Tuần 5–8 | Unit/API/UI/integration test, bộ ảnh OCR mẫu, báo cáo và danh sách lỗi đã xử lý |
| **Triển khai, nghiệm thu** | Tuần 7–8 | Backend chạy bằng Docker, APK Android, sao lưu, tài liệu hướng dẫn và demo |

1. #### ***Phân tích yêu cầu***

**Thời gian:** tuần 1\.

* Cả nhóm thống nhất các trường dữ liệu của hóa đơn, cách chia món dùng chung, quy tắc khách/tài khoản, tìm kiếm và quy trình duyệt phần chi tiêu. Điều phối ghi lại các điểm chưa rõ để cả nhóm quyết định sớm.

* Tạo user story, use case và tiêu chí nghiệm thu ngắn gọn; từng người rà soát phần liên quan đến giao diện, API, dữ liệu hoặc OCR.

* Chốt các tình huống nhỏ: hóa đơn bị sửa sau khi duyệt, thành viên không phản hồi yêu cầu xác nhận, và cách xử lý sai lệch do làm tròn tiền.

**Thành phẩm:**Thành phẩm: danh sách yêu cầu, use case chính, tiêu chí nghiệm thu và wireframe ban đầu.

2. #### ***Thiết kế phần mềm***

**Thời gian:** tuần 1 – 2\.

* Thiết kế ERD cho tài khoản, nhóm, hóa đơn, dòng hàng, người thụ hưởng và khoản thanh toán; bổ sung chỉ mục cho tìm kiếm theo tên và ngày.

* Vẽ activity diagram cho nhập hóa đơn, sửa kết quả OCR, gửi hóa đơn vào nhóm và xác nhận thanh toán.

* Đặc tả endpoint và schema API bằng OpenAPI; thống nhất định dạng lỗi, phân trang và cách backend kiểm tra quyền. Thuật toán bù trừ nợ cần có ví dụ đầu vào/đầu ra để kiểm thử.

* Phác thảo các màn hình chính, chú trọng luồng nhập hóa đơn và xem phần tiền của từng thành viên.

**Thành phẩm:** ERD, sơ đồ luồng, tài liệu API và bộ wireframe.

3. #### ***Cài đặt (implement) phần mềm***

**Thời gian:** tuần 2 – 7, chia thành 4 sprint theo thứ tự ưu tiên.

* **Sprint 0 (tuần 2 – 3):** tạo cấu trúc dự án, schema, đăng nhập/chế độ khách, nhập hóa đơn thủ công và trang lịch sử đơn giản. Tiếp tục bổ sung lọc, tìm tên gần đúng và thống kê ở sprint kế tiếp.

* **Sprint 1 (tuần 4):** quản lý nhóm, gửi hóa đơn, thành viên đề xuất phần sử dụng và chủ hóa đơn duyệt.

* **Sprint 2 (tuần 5 – 6):** tính số dư theo cặp và bù trừ theo nhóm; bổ sung trạng thái trả/nhận, thông tin thanh toán và thông báo.

* **Sprint 3 (tuần 7):** tích hợp OCR cục bộ, tách dòng hàng và gợi ý phân loại. Kết quả nhận dạng luôn ở trạng thái nháp cho đến khi người dùng sửa và xác nhận.

Cuối mỗi sprint cần có bản demo nhỏ. Tuần 8 dành cho kiểm thử hồi quy, xử lý lỗi ưu tiên cao, đóng gói và nghiệm thu.

4. #### ***Kiểm thử phần mềm***

**Thời gian:** tuần 5–8, thực hiện song song với phát triển. Điều phối tổng hợp kết quả và lỗi tích hợp; mỗi người viết unit test cho phần mình phụ trách.

* Kiểm tra tính số dư và thuật toán bù trừ bằng các ca nợ chéo, chia một món cho nhiều người, số tiền lẻ và nhóm chỉ có hai thành viên.

* Kiểm thử API và tích hợp giữa ứng dụng Flutter trên Android và backend.

* Kiểm thử giao diện và luồng từ tạo hóa đơn đến tất toán; dùng bộ ảnh OCR rõ/mờ khác nhau, tên hàng có dấu/không dấu và một số lỗi gõ phổ biến.

* Thử phân quyền bằng cả giao diện lẫn gọi API trực tiếp, bảo đảm người ngoài nhóm không đọc được hóa đơn riêng tư.

**Thành phẩm:** test plan, bộ ca kiểm thử, báo cáo lỗi và trạng thái sửa lỗi trước buổi demo.

5. #### ***Triển khai, bảo trì***

**Thời gian:** tuần 7 – 8\.

* Triển khai backend bằng Docker lên máy chủ, cấu hình HTTPS và sao lưu cơ sở dữ liệu.

* Đóng gói APK cho nhóm thử nghiệm; chạy smoke test trên thiết bị thật, ghi nhận phản hồi và cập nhật checklist phát hành.

* Viết tài liệu hướng dẫn sử dụng và chuẩn bị buổi demo.

* Trong thời gian đồ án, theo dõi issue theo mức độ ưu tiên; người phụ trách module sửa lỗi và chạy lại các test liên quan trước khi đóng issue.

5. # **Kế hoạch nhân sự & chi phí** {#kế-hoạch-nhân-sự-&-chi-phí}

Nhóm có 4 thành viên: một người tập trung Flutter/UI, một người điều phối và hỗ trợ nền tảng ứng dụng, một người phụ trách backend/dữ liệu, và một người đảm nhiệm OCR cùng các chức năng hỗ trợ tìm kiếm. Mỗi thành viên tự kiểm thử module của mình; phần tích hợp và hồi quy được thực hiện chéo.

| Vai trò | Số người | Trách nhiệm chính |
| :---- | :---- | :---- |
| **Điều phối & Flutter hỗ trợ** | 1 | Điều phối sprint và backlog; duy trì issue/PR checklist; dựng cấu trúc Flutter, điều hướng và lớp gọi API; viết workflow CI cho format/lint/test; xây một số màn hình đơn giản, kiểm thử tích hợp, chuẩn bị bản demo và tài liệu. |
| **Lập trình Flutter chính** | 1 | Phụ trách UI/UX các luồng chính: tạo và sửa hóa đơn, lịch sử mua hàng, thống kê, nhóm, xác nhận phần chi và tất toán; kết nối API, viết widget test và xử lý lỗi hiển thị. |
| **Lập trình backend & cơ sở dữ liệu** | 1 | Xây dựng FastAPI, PostgreSQL, migration, đăng nhập/JWT và phân quyền; triển khai API hóa đơn/nhóm/tất toán, truy vấn lịch sử và thuật toán bù trừ; viết unit test và API test. |
| **AI & tính năng thông minh** | 1 | Tích hợp ML Kit, tách văn bản OCR thành dòng hàng, gợi ý phân loại và người thụ hưởng; chuẩn bị ảnh mẫu, đo tỷ lệ cần sửa thủ công và phối hợp kiểm thử tìm kiếm. |

Nhân sự theo giai đoạn. Cả nhóm cùng phân tích và thiết kế. Khi cài đặt, người làm Flutter chính tập trung vào hóa đơn, lịch sử, nhóm và tất toán; người điều phối phụ trách khung ứng dụng, màn hình đơn giản, CI và kiểm thử luồng xuyên module. Backend chịu trách nhiệm API, dữ liệu và quyền truy cập; người phụ trách OCR xây dựng bộ ảnh mẫu và cải thiện bước tách dòng hàng. Từ tuần 5, cả nhóm dành thời gian kiểm thử chéo và sửa lỗi.

Phân công theo module. Công việc được chia thành các nhóm nghiệp vụ để dễ theo dõi tiến độ. ĐP: điều phối, nền tảng Flutter, CI và kiểm thử tích hợp; FE: giao diện và luồng người dùng; BE: API, cơ sở dữ liệu và tính toán khoản nợ; AI: OCR, phân tích dòng hàng và gợi ý.

| Module | Action chi tiết | Phụ trách – Thời điểm |
| :---- | :---- | :---- |
| **M1. Nền tảng, tài khoản & chế độ khách** | Thiết lập khung FastAPI, PostgreSQL, ERD, migration, cấu trúc thư mục và đặc tả API/OpenAPI. | BE (ĐP rà soát hợp đồng API/luồng dữ liệu) – Tuần 1–2; S0 |
|  | Dựng khung Flutter, điều hướng, widget dùng chung, lớp gọi API; tạo workflow CI cơ bản cho format/lint/test và kiểm tra pull request. | ĐP (FE phối hợp tích hợp) – S0; CI xuyên suốt |
|  | Đăng ký/đăng nhập, JWT và phân quyền; chế độ khách lưu dữ liệu cá nhân cục bộ trên thiết bị. | BE \+ ĐP (màn hình đăng nhập/chế độ khách); FE phối hợp luồng – S0 |
| **M2. Hóa đơn, OCR, chi tiêu cá nhân & tra cứu thông minh** | API và giao diện nhập hóa đơn thủ công, dòng hàng, số lượng/đơn giá, người thụ hưởng, xem lại và xác nhận hóa đơn; thống nhất tiêu chí nghiệm thu cho luồng tạo hóa đơn. | BE \+ FE; ĐP xây ca kiểm thử tích hợp – S0–S1 |
|  | Tra cứu hàng đã mua: chuẩn hóa dấu/hoa-thường/khoảng trắng, khớp tên gần đúng và xếp hạng tương đồng; lọc thời gian, nơi mua, phân loại, khoảng giá; mở hóa đơn gốc và xem đơn giá/lần mua gần nhất; thống kê tháng/phân loại. | BE \+ FE; AI hỗ trợ bộ ca kiểm thử; ĐP bổ sung E2E cho tìm kiếm/lọc/lịch sử giá – S0–S1 |
|  | Tích hợp OCR on-device bằng ML Kit; tách văn bản thành dòng hàng, phân loại theo quy tắc và gợi ý người thụ hưởng; người dùng xem/sửa trước khi lưu. | AI (OCR/phân tích) \+ FE (màn hình và luồng xác nhận); ĐP kiểm thử tích hợp – S3 |
| **M3. Nhóm, xác nhận thụ hưởng & thông báo** | API và giao diện tạo nhóm/thành viên, gửi hóa đơn vào nhóm, thành viên xác nhận phần thụ hưởng và chủ hóa đơn duyệt. | BE \+ FE; ĐP kiểm tra tích hợp và tiêu chí nghiệm thu – S1 |
|  | Tạo sự kiện và gửi/hiển thị thông báo qua Firebase Cloud Messaging khi cần xác nhận, được duyệt hoặc có khoản phải trả. | BE \+ ĐP (tích hợp/hiển thị thông báo); FE kiểm tra liên kết với các luồng nghiệp vụ – S1–S2 |
| **M4. Tất toán & thông tin thanh toán** | Tính số dư ròng và tối ưu số lần chuyển tiền khi tất toán theo nhóm; kiểm thử unit cho nợ chéo và dòng hàng nhiều người thụ hưởng. | BE phụ trách thuật toán/unit test; ĐP rà soát bộ tình huống và viết test tích hợp – S2 |
|  | Giao diện xem khoản phải trả/nhận, đánh dấu “đã trả/đã nhận”, lưu thông tin ngân hàng/QR và mở ứng dụng ngân hàng; không xử lý giao dịch tiền. | FE (giao diện) \+ BE (API); ĐP kiểm thử E2E cho luồng tất toán – S2 |
| **M5. Kiểm thử, CI/CD, triển khai & tài liệu** | CI tự động chạy formatter/linter, unit test, API test và build kiểm tra khi push/pull request; duy trì PR checklist, issue board, trạng thái sprint và log kết quả kiểm thử. | ĐP (BE, FE, AI cung cấp/duy trì test thuộc module) – S0–S3 |
|  | Lập test plan và bộ E2E/regression cho các luồng: nhập/quét hóa đơn → xác nhận → tra cứu; nhóm → xác nhận thụ hưởng; tất toán. Kiểm tra phân quyền, tên có dấu/không dấu và OCR; tổng hợp, phân loại lỗi và theo dõi đến khi sửa xong. | ĐP phụ trách test tích hợp/triage; BE test API/quyền, FE test UI, AI test OCR; cả nhóm kiểm thử chéo – Tuần 5–8 |
|  | Đóng gói backend bằng Docker, cấu hình HTTPS, sao lưu PostgreSQL và thử khôi phục; kiểm tra health/log cơ bản; đóng gói APK Android, smoke test, checklist phát hành, hướng dẫn sử dụng và demo. | BE \+ ĐP (FE/AI hỗ trợ smoke test) – Tuần 7–8 |

Chi phí phát triển và vận hành. Đơn vị tính là VND; các con số dưới đây là dự toán sơ bộ để so sánh phương án, chưa phải báo giá cam kết. Nhóm ưu tiên công cụ miễn phí và chỉ trả tiền cho máy chủ demo hoặc dịch vụ cần thiết.

| Khoản chi | Chi tiết | Chi phí dự kiến |
| :---- | :---- | :---- |
| **Nhân công** | 4 thành viên, trung bình 12–15 giờ/người/tuần trong 8 tuần; không tính lương | 0 |
| **Máy chủ VPS/Cloud** | Một VPS cấu hình nhỏ khoảng 300.000đ/tháng × 2 tháng để demo API và database | 600.000 |
| **Công cụ phát triển** | Công cụ mã nguồn mở và các gói miễn phí: Flutter, FastAPI, PostgreSQL, Docker, GitHub Actions | 0 |
| **Tổng chi phí phát triển** |  | **600.000** |

Chi phí vận hành (production). Ước tính năm đầu cho quy mô nhỏ, khoảng 1.000 người dùng hoạt động mỗi tháng. Vì OCR chạy trên điện thoại nên chưa tính phí AI đám mây; các khoản chính là máy chủ, sao lưu, email và theo dõi lỗi.

| Khoản chi | Chi tiết và giả định | Năm đầu |
| :---- | :---- | :---- |
| **Máy chủ production** | VPS production khoảng 4 vCPU, 4 GB RAM, 80 GB SSD; dự trù 780.000đ/tháng | 9.360.000 |
| **Máy chủ staging** | Môi trường staging nhỏ, khoảng 220.000đ/tháng | 2.640.000 |
| **Cơ sở dữ liệu & sao lưu** | Sao lưu hằng ngày và bản sao ngoài máy chủ; dự trù 180.000đ/tháng | 2.160.000 |
| **Email giao dịch** | Email xác thực/đặt lại mật khẩu; ưu tiên gói miễn phí, dự phòng khi vượt giới hạn | 300.000 |
| **Thông báo đẩy** | Firebase Cloud Messaging; giả định dùng trong hạn mức miễn phí | 0 |
| **Giám sát & log** | Theo dõi uptime, lỗi API và lưu log ở mức cơ bản; khoảng 60.000đ/tháng | 720.000 |
| **CI/CD** | GitHub Actions cho lint/test; giả định dự án nằm trong quota miễn phí | 0 |
| **Tên miền & chứng chỉ** | Một tên miền; HTTPS dùng chứng chỉ Let’s Encrypt miễn phí | 300.000 |
| **Dự phòng phát sinh (15%)** | Dự phòng 12% cho tăng dung lượng, tài nguyên hoặc khoản phí ngoài dự kiến | 1.857.600 |
| **Tổng chi phí tiền mặt vận hành năm đầu** |  | **17.337.600** |

Chi phí theo quy mô. Khi lượng người dùng tăng, có thể nâng cấu hình VPS trước rồi mới tách cơ sở dữ liệu hoặc bổ sung cân bằng tải. Đây là ước lượng theo tháng, sai số có thể lớn tùy lưu lượng và chính sách nhà cung cấp.

| Quy mô | Cấu hình và các khoản chính | Hạ tầng/tháng |
| :---- | :---- | :---- |
| **Khởi đầu: khoảng 1.000 người dùng hoạt động/tháng** | Một máy production và một máy staging; PostgreSQL tự quản; sao lưu, email và giám sát cơ bản; OCR chạy trên thiết bị. | Khoảng 1.600.000–2.000.000 |
| **Tăng trưởng: khoảng 10.000 người dùng/tháng** | Nâng VPS, cân nhắc tách database, tăng dung lượng backup và theo dõi lỗi. | Khoảng 4.800.000–6.500.000 |
| **Mở rộng: khoảng 50.000 người dùng/tháng** | Nhiều instance ứng dụng, database dự phòng, load balancer và giám sát/sao lưu nâng cao. | Khoảng 13.000.000–20.000.000 |

Phạm vi được giữ ở mức phù hợp với lịch học và thời gian 8 tuần. Nhóm tập trung hoàn thiện các luồng tạo hóa đơn, chia chi phí, tra cứu và tất toán; kiểm thử tự động ưu tiên phân quyền, phép tính số dư và xử lý OCR. Dự toán vận hành sẽ cần cập nhật khi biết rõ lượng dữ liệu và số người dùng thực tế.
