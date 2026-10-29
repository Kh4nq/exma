**NMCNPM \- ExMa \- 8**

**MỤC LỤC**

**[Các nội dung chính 1](#các-nội-dung-chính)**

[**1**  **Bảng đánh giá thành viên  2**](#bảng-đánh-giá-thành-viên)

[**2**  **Phát biểu bài toán sơ lược  3**](#phát-biểu-bài-toán-sơ-lược)

[**3**  **Giải pháp đề xuất 5**](#giải-pháp-đề-xuất)

[**4**  **Kế hoạch phát triển 8**](#kế-hoạch-phát-triển)

[**5**  **Kế hoạch nhân sự & chi phí  11**](#kế-hoạch-nhân-sự-&-chi-phí)

**Project Proposal**

# **Các nội dung chính** {#các-nội-dung-chính}

Mục tiêu tài liệu tập trung vào các chủ đề:

- Tạo ra tài liệu Project Proposal.
- Hoàn chỉnh tài liệu Project Proposal với các nội dung:
  * Phát biểu bài toán sơ lược
  * Giải pháp đề xuất
  * Kế hoạch phát triển
  * Kế hoạch nhân sự & chi phí
- Đọc hiểu tài liệu Project Proposal.

1. # **Bảng đánh giá thành viên** {#bảng-đánh-giá-thành-viên}

| MSSV | Họ Tên | % đóng góp (tối đa 100%) | Chữ ký |
| :---- | :---- | :---- | :---- |
| 24120063 | Nguyễn Quốc Huy | 100% |  |
| 24120189 | Nguyễn Phước Khang | 100% |  |
| 24120219 | Nguyễn Lê Minh Quân | 100% |  |
| 24120234 | Võ Đình Trường | 100% |  |

2. # **Phát biểu bài toán sơ lược** {#phát-biểu-bài-toán-sơ-lược}

**Bối cảnh.** Trong mua sắm cá nhân hằng ngày, người dùng thường ít khi giữ lại hóa đơn giấy nên rất khó kiểm tra lại giá cũ hoặc tìm một món hàng đã mua trước đó. Bất cập này càng rõ hơn khi đi chơi theo nhóm, ở trọ chung hoặc ăn uống tập thể, khi một người đứng ra ứng tiền trước nhưng mỗi thành viên lại sử dụng các món khác nhau. Nếu chỉ ghi chép tạm qua tin nhắn hay bảng tính thủ công, việc tính toán số tiền mỗi người cần đóng góp rất dễ bị nhầm lẫn hoặc bỏ sót. Hơn nữa, khi có nhiều khoản ứng trước đan xen nhau, các thành viên sẽ phải chuyển khoản qua lại nhiều lần rất rắc rối.

**Mục tiêu.** ExMa là ứng dụng quản lý chi tiêu trên thiết bị di động (phát triển bằng Flutter), tập trung giải quyết bốn mục tiêu chính:

- **Quản lý chi tiêu cá nhân:** Theo dõi các khoản chi riêng, lưu trữ hóa đơn và tra cứu lại mặt hàng, cửa hàng hoặc mức giá đã mua trước đó.

- **Quản lý tập thể:** Chia sẻ hóa đơn trong nhóm, ghi nhận rõ người ứng tiền và người sử dụng thực tế, đồng thời hỗ trợ gộp các khoản nợ cần thanh toán lại với nhau.

- **Hỗ trợ thao tác lặp lại như đọc chữ từ hóa đơn, gợi ý phân loại và tính số tiền cần thanh toán.**

- **Bảo mật dữ liệu:** Hạn chế việc đưa dữ liệu nhạy cảm lên mạng bằng cách ưu tiên xử lý hình ảnh và tìm kiếm trực tiếp ngay trên điện thoại.

ExMa không đóng vai trò là ví điện tử hay ứng dụng ngân hàng. Sản phẩm chỉ tập trung vào việc ghi nhận hóa đơn, tra cứu lịch sử mua sắm, chia tiền sinh hoạt chung và đối chiếu công nợ. Trong phạm vi môn học, nhóm dự kiến xây dựng ứng dụng Flutter trên nền tảng Android kết hợp với REST API viết bằng FastAPI và cơ sở dữ liệu PostgreSQL. Các chức năng sẽ được sắp xếp độ ưu tiên theo hướng MVP để đảm bảo hoàn thiện trong 8 tuần.

**Nghiệp vụ chính.**

- **Quản lý hóa đơn:** Người dùng có thể tự nhập tay hoặc chụp ảnh hóa đơn để lấy danh sách mặt hàng, đơn giá, số lượng, ngày giờ và địa điểm mua. Sau đó, người tạo chọn người đã trả tiền và đánh dấu những ai cùng sử dụng từng món (một món có thể chia cho nhiều người). Trước khi lưu chính thức, chủ hóa đơn sẽ kiểm tra lại tổng số tiền và phần chia của từng thành viên.

- **Lịch sử mua hàng:** Hỗ trợ tìm kiếm theo tên mặt hàng ngay cả khi người dùng gõ không dấu hoặc sai chính tả nhẹ, kèm theo bộ lọc theo ngày, cửa hàng, danh mục và khoảng giá. Mỗi kết quả tìm được đều liên kết về hóa đơn gốc để người dùng tiện so sánh giá giữa các lần mua. Ngoài ra, màn hình thống kê sẽ tổng hợp tổng chi tiêu theo từng tháng và theo các nhóm danh mục phổ biến.

- **Dùng thử không tài khoản:** Người dùng mới có thể ghi chép hóa đơn cá nhân ngay ở chế độ khách với dữ liệu lưu trực tiếp trên máy. Khi cần đồng bộ dữ liệu hoặc tham gia vào các nhóm chi tiêu chung thì người dùng mới phải đăng nhập. Ở phiên bản MVP này, nhóm chưa đặt mục tiêu đồng bộ dữ liệu từ chế độ khách sang nhiều thiết bị khác nhau.

- **Nhóm chi tiêu:** Mỗi nhóm đại diện cho một chuyến đi, một phòng trọ hoặc một buổi ăn uống đông người. Chủ hóa đơn có thể tự chia tiền nếu đã nắm rõ phần của từng người, hoặc gửi bản nháp hóa đơn vào nhóm để các thành viên tự tích chọn món mình dùng. Mọi thay đổi do thành viên tự đánh dấu đều cần chủ hóa đơn xác nhận lại trước khi chốt.

- **Tất toán và tổng kết khoản nợ:** Người dùng có thể chọn một hoặc nhiều hóa đơn đã chốt để xem số dư nợ giữa các thành viên. Đối với các nhóm có nhiều khoản trả chéo phức tạp, hệ thống sẽ tính toán phương án bù trừ nợ nhằm rút gọn số lần phải chuyển tiền. Kết quả này đóng vai trò là gợi ý để các thành viên tự chuyển khoản cho nhau bên ngoài ứng dụng.

- **Thông tin nhận tiền:** Mỗi thành viên có thể lưu sẵn tên ngân hàng, số tài khoản hoặc ảnh mã QR để người khác tiện sao chép khi cần trả nợ. Ứng dụng hoàn toàn không lưu số dư tài khoản thật, không giữ tiền của người dùng và không can thiệp vào giao dịch chuyển khoản.

**Môi trường hoạt động và ràng buộc thiết kế & triển khai.**

- Ứng dụng: Phát triển bằng Flutter/Dart, hỗ trợ chế độ khách lưu dữ liệu cục bộ trên thiết bị.

- OCR: Sử dụng thư viện Google ML Kit chạy trực tiếp trên điện thoại để nhận diện chữ từ ảnh chụp hóa đơn, giúp tiết kiệm chi phí và không phải tải ảnh lên các dịch vụ đám mây bên ngoài.

- Backend: Xây dựng REST API bằng Python/FastAPI, cơ sở dữ liệu PostgreSQL, đóng gói bằng Docker trên máy chủ Linux và dùng Firebase Cloud Messaging (FCM) để gửi thông báo đẩy.

- Dữ liệu tiền tệ được lưu thống nhất bằng kiểu số nguyên (đơn vị VND). Quá trình giao tiếp API được bảo mật qua HTTPS và xác thực phiên đăng nhập bằng JWT. Ứng dụng chỉ ghi nhận trạng thái thanh toán dựa trên xác nhận thủ công từ phía người dùng. Tổng thời gian thực hiện dự kiến là 8 tuần, tập trung ưu tiên cho luồng tạo hóa đơn, chia tiền theo nhóm và tính toán công nợ.

3. # **Giải pháp đề xuất** {#giải-pháp-đề-xuất}

   1. #### ***Phần mềm***

      1. #### ***Danh sách các chức năng phần mềm***

Bảng user story dưới đây chuyển đổi các nhu cầu thực tế của người dùng thành những yêu cầu chức năng cụ thể để triển khai và kiểm thử trong phiên bản đầu tiên.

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
| Là người dùng, tôi muốn lập nhóm tạm thời cho chuyến đi hoặc tiền nhà | Tạo và quản lý nhóm |
| Là chủ hóa đơn không nhớ ai dùng món nào, tôi muốn gửi hóa đơn vào nhóm để mọi người tự xác nhận phần của mình | Gửi hóa đơn vào nhóm, thành viên xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn duyệt các xác nhận thụ hưởng để đảm bảo thông tin đúng | Duyệt xác nhận thụ hưởng |
| Là chủ hóa đơn, tôi muốn xem gợi ý chia dựa trên lần trước nhưng vẫn tự sửa được | Gợi ý người thụ hưởng |
| Là người dùng, tôi muốn chọn nhiều hóa đơn để biết ai nợ ai bao nhiêu | Tất toán theo hóa đơn / theo cặp |
| Là thành viên, tôi muốn biết phương án bù trừ nào cần ít lần chuyển khoản hơn | Bù trừ khoản nợ theo nhóm |
| Là người liên quan, tôi muốn nhận thông báo khi có hóa đơn cần xác nhận thụ hưởng, hóa đơn được xác nhận hoặc có khoản phải trả | Thông báo |
| Là hai bên liên quan, tôi muốn đối chiếu trạng thái đã chuyển/đã nhận | Theo dõi trạng thái chuyển tiền |
| Là người nhận tiền, tôi muốn lưu thông tin tài khoản để người nợ chuyển nhanh, kể cả mở thẳng ứng dụng ngân hàng | Lưu thông tin thanh toán, điều hướng tới app ngân hàng |
| Là người dùng, tôi muốn có thể nhập và xem hóa đơn cá nhân khi mất mạng | Xử lý AI on-device, hỗ trợ ngoại tuyến cơ bản |
| Là người dùng, tôi muốn được báo nếu OCR đọc thiếu hoặc sai tổng tiền | Phản hồi nhanh, cảnh báo cần kiểm tra OCR |
| Là người dùng, tôi muốn dữ liệu tài chính chỉ người liên quan mới xem được | Bảo mật và phân quyền theo người dùng / nhóm |

**Quy tắc nghiệp vụ chính.**

- Người tạo hóa đơn sẽ được gán mặc định là người thanh toán nhưng vẫn có thể thay đổi lại trước khi bấm xác nhận chốt.

- Thành tiền của từng dòng hàng được tính bằng đơn giá nhân với số lượng, sau đó chia đều (hoặc theo tỷ lệ) cho những thành viên được đánh dấu sử dụng món hàng đó.

- Nếu người sử dụng món hàng đồng thời cũng là người đã ứng tiền thanh toán hóa đơn thì phần đó sẽ không tính vào khoản nợ.

- Mọi chỉnh sửa hoặc đánh dấu phần chi tiêu từ phía thành viên trong nhóm đều phải chờ chủ hóa đơn duyệt mới chính thức được áp dụng.

- Hệ thống chỉ đưa những hóa đơn đã được kiểm tra và xác nhận hoàn tất vào bảng tính toán tổng kết nợ.

- Giao dịch chuyển trả tiền thực tế diễn ra bên ngoài hệ thống, ứng dụng chỉ hỗ trợ ghi nhận lại trạng thái "đã chuyển" và "đã nhận" khi người dùng tự bấm xác nhận.

- Hình ảnh chụp hóa đơn mặc định chỉ xử lý ngay trên điện thoại của người dùng chứ không tải lên các dịch vụ AI đám mây.

   2. #### ***Kiến trúc tổng thể phần mềm***

Hệ thống được xây dựng theo mô hình client-server. Phía ứng dụng di động đảm nhận phần giao diện người dùng, lưu trữ dữ liệu cho chế độ khách và chạy nhận diện chữ OCR. Phía backend cung cấp các REST API giao tiếp qua HTTPS/JSON, kiểm soát phân quyền truy cập và thao tác dữ liệu với hệ quản trị cơ sở dữ liệu PostgreSQL.

- **Ứng dụng Flutter:** Đảm nhận giao diện nhập và quét hóa đơn, tìm kiếm, xem thống kê cá nhân, quản lý nhóm, xác nhận phần chi tiêu, xem bảng tất toán và nhận thông báo đẩy.

- **Chế độ khách:** Lưu trữ dữ liệu trực tiếp trên bộ nhớ thiết bị giúp người dùng trải nghiệm nhanh các tính năng cá nhân mà chưa cần đăng ký tài khoản.

- **Expense Service:** Xử lý nghiệp vụ liên quan đến hóa đơn, từng dòng mặt hàng, danh sách người thụ hưởng, phân loại danh mục, tìm kiếm lịch sử mua sắm (lọc dữ liệu, so khớp tên gần đúng, tra cứu giá lần mua gần nhất) và tổng hợp thống kê.

- **Group Service:** Quản lý thông tin nhóm, danh sách thành viên, luồng gửi hóa đơn nháp vào nhóm và xử lý yêu cầu xác nhận phần chi tiêu.

- **Settlement Service:** Phụ trách tính toán công nợ ròng, chạy thuật toán tối ưu số lần chuyển tiền theo cặp hoặc theo nhóm, cập nhật trạng thái trả nợ và lưu thông tin tài khoản nhận tiền.

- **Notification Service:** Khởi tạo các sự kiện thông báo và đẩy về thiết bị người dùng thông qua Firebase Cloud Messaging.

- **PostgreSQL:** Lưu trữ toàn bộ dữ liệu định danh người dùng, hóa đơn, chi tiết dòng hàng, thông tin nhóm, đợt tất toán và lịch sử xác nhận chuyển tiền.

**Cơ chế tra cứu và xử lý hóa đơn:** Nhóm ưu tiên thiết kế dựa trên các tập quy tắc rõ ràng và dễ viết kiểm thử tự động, không phụ thuộc vào việc vận hành mô hình AI nặng trên máy chủ:

- **Nhận diện chữ (OCR):** Tích hợp ML Kit Text Recognition để đọc văn bản trực tiếp trên thiết bị Android (độ chính xác thực tế sẽ phụ thuộc vào độ nét của ảnh chụp).

- **Bóc tách dòng hàng:** Kết hợp bộ quy tắc cố định và biểu thức chính quy (Regex) để tách tên món, số lượng và đơn giá. Do bố cục hóa đơn ở mỗi cửa hàng mỗi khác nên kết quả luôn được đưa về dạng bản nháp để người dùng rà soát lại.

- **Phân loại và gợi ý:** Sử dụng bộ từ khóa để tự động gắn nhãn danh mục và dựa vào thống kê lịch sử chia tiền cục bộ để gợi ý người thụ hưởng mà không cần huấn luyện mô hình học máy phức tạp.

- **Tìm kiếm lịch sử:** Chuẩn hóa chuỗi ký tự (chữ hoa/thường, bỏ dấu tiếng Việt, cắt khoảng trắng thừa) kết hợp đo độ tương đồng tên mặt hàng để sắp xếp kết quả. Người dùng có thể bấm vào từng kết quả để mở lại hóa đơn gốc và đối chiếu mức giá theo thời gian.

   2. #### ***Phần cứng***

Hệ thống bao gồm ứng dụng chạy trên thiết bị Android và máy chủ backend với các yêu cầu phần cứng cơ bản như sau:

- **Điện thoại người dùng:** Thiết bị Android có camera hỗ trợ lấy nét tự động, khuyến nghị dung lượng RAM từ 3 GB trở lên và còn trống tối thiểu 150 MB bộ nhớ trong. Các tính năng quét OCR và ghi chép cá nhân có thể hoạt động khi mất mạng, riêng tính năng nhóm và đồng bộ dữ liệu yêu cầu có kết nối Internet.

- **Máy chủ demo:** Sử dụng một máy chủ ảo (Linux VPS) cấu hình khoảng 2 vCPU, 2-4 GB RAM và 40 GB ổ cứng SSD để chạy Docker, FastAPI và PostgreSQL, kèm theo cấu hình chứng chỉ bảo mật HTTPS khi public ra môi trường ngoài.

- **Máy tính phát triển:** Máy cá nhân của các thành viên trong nhóm cài đặt sẵn Flutter SDK, Android Studio, Python, Docker... Ngoài ra nhóm trang bị ít nhất một điện thoại Android vật lý để kiểm thử trực tiếp tính năng chụp ảnh camera, tốc độ xử lý OCR và nhận thông báo đẩy.

4. # **Kế hoạch phát triển** {#kế-hoạch-phát-triển}

Dự án dự kiến thực hiện trong vòng 8 tuần và được chia nhỏ thành các sprint ngắn. Giai đoạn phân tích yêu cầu và thiết kế hệ thống sẽ được triển khai ngay từ đầu, trong khi hoạt động kiểm thử sẽ diễn ra song song ngay khi có các chức năng đầu tiên thay vì chờ đến cuối dự án mới thực hiện.

Phạm vi bản MVP bao gồm: chế độ khách và tài khoản đăng nhập, tạo hóa đơn thủ công và quét OCR, tra cứu lịch sử mua hàng, thống kê cơ bản, quản lý nhóm, xác nhận người thụ hưởng, tính toán công nợ, cập nhật trạng thái thanh toán, gửi thông báo đẩy và triển khai backend lên server. Các tính năng nâng cao như hỗ trợ đa tiền tệ, đồng bộ dữ liệu ngoại tuyến khi xung đột phức tạp hoặc kết nối trực tiếp cổng thanh toán ngân hàng sẽ nằm ngoài phạm vi đồ án.

| Giai đoạn | Thời gian | Thành phẩm chính |
| :---- | :---- | :---- |
| **Phân tích yêu cầu** | Tuần 1 | Đặc tả yêu cầu, user story, use case, tiêu chí nghiệm thu và wireframe sơ bộ |
| **Thiết kế phần mềm** | Tuần 1-2 | ERD, activity diagram, kiến trúc, đặc tả REST API/OpenAPI và thiết kế giao diện |
| **Cài đặt** | Tuần 2-7 | Ứng dụng Flutter cho Android và backend FastAPI/PostgreSQL, triển khai theo 4 sprint |
| **Kiểm thử** | Tuần 5-8 | Unit/API/UI/integration test, bộ ảnh OCR mẫu, báo cáo và danh sách lỗi đã xử lý |
| **Triển khai, nghiệm thu** | Tuần 7-8 | Backend chạy bằng Docker, APK Android, sao lưu, tài liệu hướng dẫn và demo |

1. #### ***Phân tích yêu cầu***

**Thời gian:** tuần 1\.

- Cả nhóm cùng họp bàn để chốt các trường thông tin cần có của một hóa đơn, quy tắc chia tiền món dùng chung, cơ chế hoạt động giữa chế độ khách và tài khoản, logic tìm kiếm cũng như quy trình duyệt phần chi tiêu trong nhóm. Bạn phụ trách điều phối sẽ tổng hợp lại các vấn đề còn vướng mắc để cả nhóm thảo luận và chốt phương án sớm.

- Tiến hành viết danh sách user story, mô tả use case và các tiêu chí nghiệm thu ngắn gọn. Từng thành viên sẽ tự rà soát kỹ phần việc liên quan trực tiếp đến mảng mình phụ trách như giao diện, API, cơ sở dữ liệu hoặc xử lý OCR.

- Thống nhất hướng xử lý cho các trường hợp ngoại lệ (edge cases) như: hóa đơn bị chỉnh sửa lại sau khi đã duyệt, thành viên trong nhóm quên không vào xác nhận phần tiền của mình, hoặc cách xử lý số tiền lẻ bị lệch vài đồng khi chia đều cho nhiều người.

**Thành phẩm:** danh sách yêu cầu, use case chính, tiêu chí nghiệm thu và wireframe ban đầu.

2. #### ***Thiết kế phần mềm***

**Thời gian:** tuần 1 - 2\.

- Thiết kế sơ đồ thực thể liên kết (ERD) cho các bảng tài khoản, nhóm, hóa đơn, chi tiết dòng hàng, người thụ hưởng và lịch sử thanh toán, đồng thời đánh chỉ mục (index) cho các trường phục vụ tìm kiếm theo tên mặt hàng và ngày tháng.

- Vẽ sơ đồ hoạt động (activity diagram) mô tả các luồng nghiệp vụ chính: nhập hóa đơn mới, kiểm tra và sửa kết quả quét OCR, gửi hóa đơn vào nhóm và xác nhận hoàn tất thanh toán.

- Xây dựng tài liệu đặc tả các endpoint và cấu trúc dữ liệu API theo chuẩn OpenAPI. Nhóm cũng thống nhất chung định dạng trả về khi có lỗi, cơ chế phân trang dữ liệu và cách kiểm tra phân quyền ở phía backend. Riêng thuật toán bù trừ nợ sẽ được chuẩn bị sẵn các bộ dữ liệu đầu vào và đầu ra mẫu để làm cơ sở viết unit test.

- Phác thảo giao diện (wireframe) cho các màn hình chính của ứng dụng, tập trung tối ưu trải nghiệm ở luồng nhập hóa đơn và màn hình theo dõi số tiền của từng thành viên.

**Thành phẩm:** ERD, sơ đồ luồng, tài liệu API và bộ wireframe.

3. #### ***Cài đặt (implement) phần mềm***

**Thời gian:** tuần 2 - 7, chia thành 4 sprint theo thứ tự ưu tiên.

- **Sprint 0 (tuần 2 - 3):** Khởi tạo cấu trúc thư mục dự án, dựng schema cơ sở dữ liệu, làm chức năng đăng nhập/đăng ký và chế độ khách, xây dựng luồng nhập hóa đơn thủ công cùng màn hình danh sách lịch sử cơ bản. Các tính năng lọc nâng cao, tìm kiếm tên gần đúng và biểu đồ thống kê sẽ được hoàn thiện nối tiếp ngay sau đó.

- **Sprint 1 (tuần 4):** Xây dựng chức năng tạo và quản lý nhóm, gửi hóa đơn vào nhóm để thành viên tự đánh dấu phần sử dụng và luồng chủ hóa đơn phê duyệt.

- **Sprint 2 (tuần 5 - 6):** Cài đặt thuật toán tính số dư nợ theo cặp và tối ưu bù trừ nợ trong nhóm, đồng thời bổ sung tính năng đánh dấu trạng thái đã trả/đã nhận, lưu thông tin tài khoản ngân hàng và gửi thông báo đẩy.

- **Sprint 3 (tuần 7):** Tích hợp thư viện OCR chạy cục bộ trên máy, viết bộ lọc tách văn bản thành từng dòng hàng và gợi ý phân loại danh mục. Kết quả sau khi quét xong sẽ luôn nằm ở trạng thái bản nháp để người dùng kiểm tra và chỉnh sửa trước khi bấm lưu chính thức.

Vào cuối mỗi sprint, nhóm đều tổ chức chạy thử một bản demo nội bộ. Toàn bộ tuần thứ 8 sẽ được dành riêng cho việc kiểm thử hồi quy, sửa các lỗi nghiêm trọng còn tồn đọng, đóng gói file cài đặt và chuẩn bị báo cáo nghiệm thu.

4. #### ***Kiểm thử phần mềm***

**Thời gian:** tuần 5-8, thực hiện song song với quá trình phát triển. Thành viên điều phối chịu trách nhiệm tổng hợp kết quả chạy test và theo dõi các lỗi phát sinh khi tích hợp, trong khi mỗi thành viên tự viết unit test cho module mình đảm nhận.

- Kiểm thử kỹ logic tính toán số dư và thuật toán bù trừ nợ thông qua các kịch bản: nợ chéo nhiều vòng, một món hàng chia cho nhiều người dùng chung, chia tiền bị lẻ số nguyên và trường hợp nhóm chỉ có đúng hai thành viên.

- Kiểm thử các đầu mục API và khả năng kết nối đồng bộ dữ liệu giữa ứng dụng Flutter trên Android với máy chủ backend.

- Kiểm thử giao diện và trải nghiệm xuyên suốt từ lúc tạo hóa đơn cho đến bước tất toán cuối cùng. Nhóm sẽ sử dụng một bộ ảnh chụp hóa đơn mẫu có độ sáng và độ nét khác nhau, kết hợp thử nghiệm tìm kiếm với cả từ khóa có dấu, không dấu và cố tình gõ sai chính tả.

- Kiểm tra chặt chẽ cơ chế phân quyền bằng cả thao tác trên màn hình ứng dụng lẫn việc gửi request trực tiếp tới API để đảm bảo người ngoài không thể xem trộm các hóa đơn riêng tư hoặc dữ liệu của nhóm khác.

**Thành phẩm:** test plan, bộ ca kiểm thử, báo cáo lỗi và trạng thái sửa lỗi trước buổi demo.

5. #### ***Triển khai, bảo trì***

**Thời gian:** tuần 7 - 8\.

- Đóng gói và triển khai hệ thống backend bằng Docker lên máy chủ VPS, thiết lập giao thức bảo mật HTTPS và cấu hình cơ chế tự động sao lưu cơ sở dữ liệu định kỳ.

- Xuất file cài đặt APK để cả nhóm cài đặt thử nghiệm, tiến hành chạy smoke test trực tiếp trên điện thoại Android thật, ghi nhận các điểm chưa mượt và rà soát lại danh sách công việc trước khi phát hành.

- Soạn tài liệu hướng dẫn cài đặt, hướng dẫn sử dụng phần mềm và chuẩn bị kịch bản cho buổi thuyết trình demo cuối kỳ.

- Trong suốt giai đoạn hoàn thiện đồ án, mọi lỗi phát sinh đều được ghi nhận thành các issue và gắn nhãn ưu tiên rõ ràng. Thành viên phụ trách module nào sẽ trực tiếp xử lý lỗi ở module đó và phải chạy lại toàn bộ các bài test liên quan trước khi đóng issue.

5. # **Kế hoạch nhân sự & chi phí** {#kế-hoạch-nhân-sự-&-chi-phí}

Nhóm thực hiện gồm 4 thành viên với sự phân chia vai trò rõ ràng: một người chuyên trách giao diện và luồng nghiệp vụ trên Flutter, một người đảm nhận vai trò điều phối chung kiêm xây dựng khung nền tảng ứng dụng, một người phụ trách toàn bộ phía backend và cơ sở dữ liệu, và người còn lại tập trung vào mảng nhận diện OCR cùng thuật toán tra cứu thông minh. Mỗi cá nhân có trách nhiệm tự kiểm thử kỹ phần code của mình trước khi ghép nối, sau đó cả nhóm sẽ thực hiện kiểm thử tích hợp và kiểm thử chéo lẫn nhau.

| Vai trò | Số người | Trách nhiệm chính |
| :---- | :---- | :---- |
| **Điều phối & Flutter hỗ trợ** | 1 | Điều phối tiến độ sprint và quản lý backlog, duy trì quy trình tạo issue và PR checklist, dựng khung kiến trúc Flutter, cấu hình điều hướng (routing) và tầng gọi API, thiết lập GitHub Actions CI để tự động kiểm tra format/lint/test, phụ trách một số màn hình phụ, kiểm thử tích hợp toàn hệ thống, chuẩn bị kịch bản demo và hoàn thiện tài liệu báo cáo. |
| **Lập trình Flutter chính** | 1 | Xây dựng giao diện UI/UX cho toàn bộ các luồng nghiệp vụ cốt lõi: tạo và chỉnh sửa hóa đơn, tra cứu lịch sử mua sắm, biểu đồ thống kê, quản lý nhóm, xác nhận phần chi tiêu và màn hình tất toán công nợ. Thực hiện ghép nối dữ liệu từ API, viết widget test và xử lý các trạng thái hiển thị lỗi trên màn hình. |
| **Lập trình backend & cơ sở dữ liệu** | 1 | Thiết kế cơ sở dữ liệu PostgreSQL, quản lý migration, xây dựng hệ thống REST API bằng FastAPI, xử lý xác thực đăng nhập JWT và kiểm soát phân quyền. Trực tiếp cài đặt các API phục vụ quản lý hóa đơn, nhóm, truy vấn lịch sử, thuật toán bù trừ nợ và viết đầy đủ unit test cũng như API test. |
| **AI & tính năng thông minh** | 1 | Tích hợp thư viện Google ML Kit để nhận diện chữ trên thiết bị, xây dựng bộ quy tắc bóc tách văn bản OCR thành danh sách mặt hàng, làm tính năng gợi ý danh mục phân loại và gợi ý người thụ hưởng. Chuẩn bị bộ dữ liệu ảnh hóa đơn mẫu, đánh giá tỷ lệ nhận diện chính xác và phối hợp kiểm thử chức năng tìm kiếm. |

**Phân bổ nhân sự theo từng giai đoạn:** Ở hai tuần đầu tiên, cả 4 thành viên cùng tham gia phân tích yêu cầu nghiệp vụ và thiết kế hệ thống. Bước sang giai đoạn lập trình, bạn làm Flutter chính sẽ dồn sức cho các màn hình cốt lõi (hóa đơn, lịch sử, nhóm, tất toán), trong khi bạn điều phối lo phần khung ứng dụng, các màn hình phụ, thiết lập CI và kiểm tra luồng dữ liệu chạy xuyên suốt các module. Thành viên backend tập trung hoàn thiện API, cấu trúc bảng và bảo mật phân quyền, còn thành viên phụ trách AI sẽ thu thập bộ ảnh hóa đơn thực tế và tinh chỉnh thuật toán bóc tách dòng hàng. Bắt đầu từ tuần thứ 5 trở đi, toàn bộ nhóm sẽ dành nhiều thời gian hơn cho việc kiểm thử chéo và khắc phục lỗi phát sinh.

**Phân công chi tiết theo module:** Khối lượng công việc được chia thành 5 nhóm module lớn để cả nhóm dễ dàng theo dõi tiến độ hàng tuần. Các ký hiệu viết tắt trong bảng bao gồm: **ĐP** (Điều phối, nền tảng Flutter, CI và kiểm thử tích hợp), **FE** (Giao diện và luồng tương tác người dùng), **BE** (Hệ thống API, cơ sở dữ liệu và thuật toán tính nợ), **AI** (Nhận diện OCR, bóc tách dòng hàng và gợi ý thông minh).

| Module | Action chi tiết | Phụ trách - Thời điểm |
| :---- | :---- | :---- |
| **M1. Nền tảng, tài khoản & chế độ khách** | Thiết lập khung dự án FastAPI, PostgreSQL, thiết kế ERD, cấu hình migration, tổ chức cấu trúc thư mục và viết tài liệu đặc tả API/OpenAPI. | BE (ĐP rà soát hợp đồng API/luồng dữ liệu) - Tuần 1-2, S0 |
|  | Dựng khung dự án Flutter, thiết lập điều hướng, viết các widget dùng chung và lớp gọi API, cấu hình workflow CI cơ bản để chạy format/lint/test mỗi khi tạo pull request. | ĐP (FE phối hợp tích hợp) - S0, duy trì CI xuyên suốt |
|  | Xây dựng luồng đăng ký/đăng nhập, xác thực JWT và phân quyền người dùng, đồng thời hoàn thiện chế độ khách cho phép lưu dữ liệu cá nhân cục bộ trên điện thoại. | BE \+ ĐP (màn hình đăng nhập/chế độ khách), FE phối hợp luồng - S0 |
| **M2. Hóa đơn, OCR, chi tiêu cá nhân & tra cứu thông minh** | Xây dựng API và giao diện nhập hóa đơn thủ công, thêm sửa dòng hàng, số lượng, đơn giá, gán người thụ hưởng, xem lại và xác nhận chốt hóa đơn, thống nhất tiêu chí nghiệm thu cho luồng tạo mới. | BE \+ FE, ĐP xây dựng ca kiểm thử tích hợp - S0-S1 |
|  | Làm chức năng tra cứu món hàng đã mua: chuẩn hóa dấu tiếng Việt/hoa-thường/khoảng trắng, tìm kiếm gần đúng và sắp xếp theo độ giống nhau, lọc theo ngày, nơi mua, danh mục, khoảng giá, mở xem lại hóa đơn gốc và thống kê chi tiêu theo tháng. | BE \+ FE, AI hỗ trợ bộ dữ liệu kiểm thử, ĐP bổ sung test E2E cho luồng tìm kiếm/lọc - S0-S1 |
|  | Tích hợp nhận diện OCR on-device bằng ML Kit, viết hàm bóc tách văn bản thành từng dòng hàng, tự động gắn nhãn danh mục theo từ khóa và gợi ý người thụ hưởng để người dùng rà soát trước khi lưu. | AI (OCR/bóc tách) \+ FE (màn hình và luồng xác nhận), ĐP kiểm thử tích hợp - S3 |
| **M3. Nhóm, xác nhận thụ hưởng & thông báo** | Xây dựng API và màn hình tạo nhóm, thêm thành viên, chia sẻ hóa đơn nháp vào nhóm để thành viên tự tích chọn phần mình dùng và luồng chủ hóa đơn duyệt lại. | BE \+ FE, ĐP kiểm tra tích hợp và đối chiếu tiêu chí nghiệm thu - S1 |
|  | Thiết lập cơ chế tạo sự kiện và gửi thông báo đẩy qua Firebase Cloud Messaging mỗi khi có hóa đơn mới cần xác nhận, hóa đơn đã được duyệt hoặc nhắc nhở khoản tiền cần thanh toán. | BE \+ ĐP (tích hợp/hiển thị thông báo), FE kiểm tra điều hướng liên kết với các màn hình nghiệp vụ - S1-S2 |
| **M4. Tất toán & thông tin thanh toán** | Cài đặt thuật toán tính số dư công nợ ròng và tối ưu hóa số lần chuyển tiền khi tất toán chung trong nhóm, viết unit test bao phủ các trường hợp nợ chéo và chia món phức tạp. | BE phụ trách thuật toán/unit test, ĐP rà soát bộ kịch bản và viết test tích hợp - S2 |
|  | Xây dựng giao diện theo dõi các khoản phải trả và phải nhận, nút đánh dấu trạng thái "đã trả/đã nhận", màn hình lưu thông tin tài khoản ngân hàng/mã QR và hỗ trợ mở nhanh ứng dụng ngân hàng trên máy. | FE (giao diện) \+ BE (API), ĐP kiểm thử E2E cho toàn bộ luồng tất toán - S2 |
| **M5. Kiểm thử, CI/CD, triển khai & tài liệu** | Vận hành hệ thống CI tự động kiểm tra định dạng code, chạy unit test, API test và kiểm tra build mỗi khi có code mới đẩy lên kho lưu trữ, duy trì bảng quản lý công việc và nhật ký kiểm thử. | ĐP (BE, FE, AI cung cấp và duy trì test cho module mình phụ trách) - S0-S3 |
|  | Xây dựng kế hoạch kiểm thử (test plan) và bộ kịch bản E2E/regression cho các luồng chính: nhập/quét hóa đơn → xác nhận → tra cứu, tạo nhóm → duyệt phần chi, và tất toán nợ. Kiểm tra kỹ phân quyền bảo mật, khả năng tìm kiếm tiếng Việt và độ ổn định của OCR. | ĐP phụ trách test tích hợp và phân loại lỗi, BE test API/quyền, FE test UI, AI test OCR, cả nhóm thực hiện kiểm thử chéo - Tuần 5-8 |
|  | Đóng gói toàn bộ backend bằng Docker, cài đặt chứng chỉ HTTPS, thiết lập lịch sao lưu PostgreSQL và chạy thử quy trình khôi phục dữ liệu, xuất file cài đặt APK Android, chạy smoke test trên máy thật và hoàn thiện tài liệu báo cáo, slide demo. | BE \+ ĐP (FE/AI hỗ trợ chạy smoke test) - Tuần 7-8 |

**Dự toán chi phí phát triển và vận hành:** Toàn bộ chi phí dưới đây được tính theo đơn vị đồng Việt Nam (VND). Đây là bảng ước tính sơ bộ nhằm giúp nhóm hình dung và so sánh các phương án hạ tầng kỹ thuật chứ chưa phải là báo giá thương mại cố định. Trong phạm vi môn học, nhóm ưu tiên tận dụng tối đa các công cụ mã nguồn mở miễn phí và chỉ chi trả cho việc thuê máy chủ ảo (VPS) phục vụ triển khai thực tế.

| Khoản chi | Chi tiết | Chi phí dự kiến |
| :---- | :---- | :---- |
| **Nhân công** | 4 thành viên làm việc trung bình 12-15 giờ/người/tuần trong suốt 8 tuần (đồ án môn học nên không tính chi phí lương) | 0 |
| **Máy chủ VPS/Cloud** | Thuê 1 máy chủ VPS cấu hình cơ bản khoảng 300.000đ/tháng × 2 tháng để chạy demo API và cơ sở dữ liệu | 600.000 |
| **Công cụ phát triển** | Tận dụng các nền tảng mã nguồn mở và gói miễn phí: Flutter, FastAPI, PostgreSQL, Docker, GitHub Actions | 0 |
| **Tổng chi phí phát triển** |  | **600.000** |

**Ước tính chi phí vận hành thực tế (Production):** Giả định sau khi hoàn thành đồ án, hệ thống được đưa vào vận hành thực tế trong năm đầu tiên ở quy mô nhỏ với khoảng 1.000 người dùng hoạt động hàng tháng (MAU). Nhờ việc đưa toàn bộ quá trình nhận diện chữ OCR về xử lý trực tiếp trên điện thoại người dùng, hệ thống hoàn toàn không tốn chi phí thuê API AI đám mây đắt đỏ. Các khoản chi phí duy trì lúc này chủ yếu nằm ở tiền thuê máy chủ, lưu trữ bản sao lưu dữ liệu, dịch vụ gửi email và công cụ giám sát lỗi hệ thống.

| Khoản chi | Chi tiết và giả định | Năm đầu |
| :---- | :---- | :---- |
| **Máy chủ production** | Thuê VPS chạy chính thức cấu hình khoảng 4 vCPU, 4 GB RAM, 80 GB SSD với mức giá dự trù 780.000đ/tháng | 9.360.000 |
| **Máy chủ staging** | Thuê một VPS nhỏ làm môi trường kiểm thử trước khi cập nhật, chi phí khoảng 220.000đ/tháng | 2.640.000 |
| **Cơ sở dữ liệu & sao lưu** | Chi phí lưu trữ các bản sao lưu tự động hằng ngày ở một vùng lưu trữ tách biệt với máy chủ chính, dự trù 180.000đ/tháng | 2.160.000 |
| **Email giao dịch** | Dịch vụ gửi email xác thực tài khoản và khôi phục mật khẩu (ưu tiên dùng gói miễn phí, dự phòng chi phí khi vượt hạn mức) | 300.000 |
| **Thông báo đẩy** | Sử dụng dịch vụ Firebase Cloud Messaging (FCM) hoàn toàn nằm trong hạn mức miễn phí của Google | 0 |
| **Giám sát & log** | Công cụ theo dõi thời gian hoạt động (uptime), cảnh báo lỗi API và lưu trữ log cơ bản với chi phí khoảng 60.000đ/tháng | 720.000 |
| **CI/CD** | Sử dụng GitHub Actions để chạy kiểm tra code tự động, dự kiến nằm trong số phút miễn phí hằng tháng | 0 |
| **Tên miền & chứng chỉ** | Chi phí duy trì 1 tên miền riêng trong năm đầu, kết hợp sử dụng chứng chỉ bảo mật HTTPS miễn phí từ Let’s Encrypt | 300.000 |
| **Dự phòng phát sinh (12%)** | Khoản dự phòng tương đương 12% tổng chi phí hạ tầng để sẵn sàng nâng cấp dung lượng lưu trữ hoặc xử lý sự cố đột xuất | 1.857.600 |
| **Tổng chi phí tiền mặt vận hành năm đầu** |  | **17.337.600** |

**Kịch bản mở rộng chi phí theo quy mô người dùng:** Khi lượng người dùng thực tế tăng lên theo thời gian, nhóm có thể linh hoạt nâng cấp cấu hình máy chủ VPS hiện tại trước, sau đó mới tính đến phương án tách riêng máy chủ cơ sở dữ liệu hoặc đặt thêm bộ cân bằng tải (Load Balancer). Bảng dưới đây đưa ra mức chi phí hạ tầng ước tính hằng tháng tương ứng với từng cột mốc phát triển (con số thực tế có thể dao động tùy theo lưu lượng truy cập và bảng giá của nhà cung cấp dịch vụ Cloud).

| Quy mô | Cấu hình và các khoản chính | Hạ tầng/tháng |
| :---- | :---- | :---- |
| **Khởi đầu: khoảng 1.000 người dùng hoạt động/tháng** | Duy trì 1 máy chủ production và 1 máy chủ staging, tự cài đặt và quản lý PostgreSQL, kèm theo dịch vụ sao lưu, gửi email và giám sát cơ bản (OCR chạy trực tiếp trên thiết bị người dùng). | Khoảng 1.600.000-2.000.000 |
| **Tăng trưởng: khoảng 10.000 người dùng/tháng** | Nâng cấp cấu hình VPS chính, bắt đầu tách riêng máy chủ cơ sở dữ liệu, mở rộng dung lượng lưu trữ backup và nâng gói công cụ theo dõi lỗi. | Khoảng 4.800.000-6.500.000 |
| **Mở rộng: khoảng 50.000 người dùng/tháng** | Triển khai nhiều instance chạy ứng dụng song song, thiết lập cơ sở dữ liệu dự phòng (Replica), bổ sung Load Balancer và nâng cấp hệ thống giám sát/sao lưu chuyên sâu. | Khoảng 13.000.000-20.000.000 |

Toàn bộ phạm vi chức năng trên đã được nhóm cân nhắc kỹ để vừa sức với lịch học trên trường và quỹ thời gian 8 tuần của môn học. Nhóm sẽ ưu tiên tập trung làm thật chắc chắn các luồng nghiệp vụ cốt lõi bao gồm tạo hóa đơn, chia tiền nhóm, tra cứu lịch sử giá và tính toán tất toán công nợ. Song song đó, hệ thống kiểm thử tự động cũng sẽ xoáy sâu vào việc kiểm tra phân quyền bảo mật, độ chính xác của phép tính chia tiền và khả năng bóc tách dữ liệu từ ảnh chụp OCR. Bảng dự toán chi phí vận hành sẽ tiếp tục được nhóm rà soát và cập nhật sát thực tế hơn sau khi đo đạc được dung lượng dữ liệu phát sinh trong quá trình chạy thử nghiệm.