---
title: Phân tích yêu cầu phần mềm
project: ExMa – Expense Management
course: Nhập môn Công nghệ phần mềm
render:
  cover: false
  toc: false
  paper: Letter
---

# ExMa – Expense Management

**Phân tích yêu cầu phần mềm — Nhóm 8**

ExMa – Expense Management, Nhóm 8

## Mục lục

- [1. Bảng đánh giá thành viên](#chuong-1)
- [2. Mô tả bài toán](#chuong-2)
- [3. Tổng quan yêu cầu](#chuong-3)
- [4. Đặc tả yêu cầu](#chuong-4)
- [5. Bản mẫu Prototype](#chuong-5)

Tài liệu xác định phạm vi và hành vi MVP để làm cơ sở thiết kế, cài đặt và kiểm thử. Nội dung gồm yêu cầu, quy tắc tài chính, quyền truy cập, mô hình và đặc tả Use Case, cùng Prototype minh họa. Chuyển tiền diễn ra ngoài ExMa; báo chuyển chưa giảm nghĩa vụ. Khoản chuyển được khấu trừ khi bên nhận xác nhận đủ; phần nghĩa vụ triệt tiêu do bù trừ được hoàn tất riêng, không tạo sự kiện nhận tiền giả.

Cơ sở nghiệp vụ là ExMa Project Proposal và các quy tắc nghiệp vụ thống nhất. Các chính sách thiết kế MVP được nêu rõ trong tài liệu để phân biệt với ràng buộc chính thức. Các hình Prototype là thiết kế, không phải báo cáo kết quả triển khai hoặc kiểm thử.

<a id="chuong-1"></a>

# 1. Bảng đánh giá thành viên

MSSV, họ tên và mức đóng góp dưới đây theo bảng đánh giá trong ExMa Project Proposal. Cột chữ ký để trống để từng thành viên ký xác nhận.

| MSSV | Họ tên | % đóng góp (tối đa 100%) | Chữ ký |
| --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | 100% |  |
| 24120189 | Nguyễn Phước Khang | 100% |  |
| 24120219 | Nguyễn Lê Minh Quân | 100% |  |
| 24120234 | Võ Đình Trường | 100% |  |

<a id="chuong-2"></a>

# 2. Mô tả bài toán

**Bối cảnh và vấn đề**

Trong sinh hoạt cá nhân, thông tin mua sắm thường nằm rải rác trên hóa đơn giấy, ảnh chụp và tin nhắn. Người mua khó nhớ đã mua mặt hàng nào, tại đâu, vào ngày nào và với đơn giá bao nhiêu. Việc tìm lại tên viết khác nhau hoặc không dấu làm lịch sử mua sắm càng khó tra cứu. Một sổ ghi tổng tiền đơn thuần chưa cho phép đối chiếu về từng món và hóa đơn nguồn.

Khi đi du lịch, ở chung hoặc ăn uống theo nhóm, một người thường ứng tiền cho nhiều món nhưng mỗi món có thể được sử dụng bởi những người khác nhau. Người ứng tiền không phải lúc nào cũng nhớ đủ người hưởng. Cộng lại theo trí nhớ dễ bỏ sót, chia sai và tạo tranh luận. Nếu các thành viên ứng tiền qua nhiều lần mua, thanh toán từng cặp còn tạo nhiều lượt chuyển không cần thiết. Thông báo đã chuyển cũng chưa đủ chứng minh bên nhận thực sự nhận tiền.

**Mục tiêu và giải pháp**

ExMa – Expense Management là ứng dụng Android giúp quản lý hóa đơn và chi tiêu cá nhân, tra cứu lịch sử mua sắm, chia chi phí theo từng dòng hàng và đối soát công nợ giữa những người liên quan. Người dùng có thể tạo hóa đơn cá nhân trước, không cần tạo nhóm. Khi có nhu cầu cộng tác, hóa đơn được gắn nhóm phù hợp hoặc chia trực tiếp cho các tài khoản đã định danh.

Hóa đơn được nhập tay hoặc nhận dạng bằng Google ML Kit trên thiết bị. Bộ quy tắc, biểu thức chính quy và heuristic tách kết quả thành tên hàng, đơn giá và số lượng. Người dùng luôn kiểm tra, sửa và xác nhận dữ liệu. Phân loại mặt hàng dùng từ khóa; gợi ý người hưởng dựa vào lịch sử cục bộ. Nếu cần, thành viên nhóm khai phần sử dụng để chủ duyệt trước khi hóa đơn được xác nhận chính thức.

Từ các phần hưởng đã được xác nhận, hệ thống tính nghĩa vụ còn lại, hỗ trợ bù trừ theo nhóm nhằm giảm số lần chuyển nhưng bảo toàn số dư. ExMa cung cấp thông tin tài khoản, QR và điều hướng mở ứng dụng ngân hàng; người dùng tự thực hiện chuyển tiền bên ngoài. Báo chuyển chưa giảm khoản phải trả; xác nhận thực nhận đủ mới hoàn tất khoản chuyển và khấu trừ nghĩa vụ còn lại. Khoản nguồn đã đưa vào đợt không bị đòi song song; nếu nghĩa vụ ròng triệt tiêu, phần bù trừ có thể hoàn tất mà không tạo sự kiện nhận tiền giả. ExMa không giữ tiền, không chuyển tiền và không hoạt động như ví điện tử.

**Phạm vi và người dùng**

Đối tượng chính là cá nhân muốn lưu và tra cứu hóa đơn, bạn bè đi chung, người ở chung hoặc nhóm sinh hoạt có nhiều khoản ứng hộ. MVP gồm chế độ khách cục bộ; tài khoản và đồng bộ; nhập/quét, phân loại và xác nhận hóa đơn; chia món; nhóm và duyệt phần sử dụng; tra cứu gần đúng, bộ lọc và lịch sử đơn giá; thống kê tháng/phân loại; tất toán; báo chuyển, xác nhận nhận đủ và thông báo nghiệp vụ.

Phạm vi chưa gồm ngân sách phức tạp, đầu tư, tài sản thật, đa tiền tệ, chatbot, LLM hoặc OCR đám mây. Các quy trình sửa nghĩa vụ sau xác nhận, hoàn tiền, nhận một phần, khôi phục mật khẩu, chuyển kho khách sang tài khoản và quản lý Thùng rác không thuộc MVP được đặc tả. Các chính sách thiết kế đã xác nhận sử dụng được phân biệt với ràng buộc đã có trong Proposal ở Chương 3.

**Môi trường và ràng buộc**

Ứng dụng được phát triển bằng Flutter/Dart, bàn giao và kiểm thử mục tiêu trên Android 8.0 trở lên. Chế độ khách lưu tại máy; OCR chạy trên thiết bị và không cần tải ảnh lên dịch vụ AI bên ngoài. Camera lấy nét tự động được khuyến nghị; Proposal khuyến nghị camera từ 8 MP, RAM từ 3 GB và khoảng 150 MB dung lượng trống, không coi các cấu hình khuyến nghị là bảo đảm độ chính xác OCR.

Backend dùng Python/FastAPI, PostgreSQL, REST API qua HTTPS với JWT, đóng gói Docker trên Linux. Firebase Cloud Messaging chuyển thông báo đẩy. Chức năng tài khoản, nhóm và đồng bộ cần kết nối mạng; khách và OCR tại máy có thể dùng ngoại tuyến. Quy mô phát triển là bốn thành viên trong khoảng tám tuần. Triển khai cần có sao lưu, thử khôi phục và log cơ bản; các mục tiêu định lượng vận hành phải được xác định qua thiết kế và đo thử, không suy ra từ Prototype.

<a id="chuong-3"></a>

# 3. Tổng quan yêu cầu

## 3.1. Danh sách các stakeholder

Stakeholder là bên có lợi ích hoặc trách nhiệm đối với sản phẩm. Actor là vai trực tiếp tương tác trong một Use Case; không phải mọi stakeholder đều là actor.

| STT | Stakeholder | Vai trò và quyền lợi |
| --- | --- | --- |
| 1 | Cá nhân sử dụng | Lưu hóa đơn, tra cứu lịch sử giá và hiểu phần chi tiêu của mình; có thể dùng khách hoặc tài khoản. |
| 2 | Những người cùng chia chi phí | Khai phần sử dụng, xem nguồn nghĩa vụ và đối chiếu khoản phải trả/nhận một cách rõ ràng. |
| 3 | Chủ hóa đơn | Bảo đảm dòng hàng và phân bổ chính xác; chịu trách nhiệm duyệt trước xác nhận. |
| 4 | Chủ nhóm | Tổ chức bối cảnh chung, thành viên và phương án tất toán theo quyền; không thay quyền nhận tiền của cá nhân. |
| 5 | Nhóm phát triển và kiểm thử | Chuyển yêu cầu thành thiết kế/ứng dụng, kiểm tra quyền, OCR, tra cứu và tính tiền. |
| 6 | Người triển khai/vận hành | Triển khai backend, HTTPS, sao lưu, log và hỗ trợ phục hồi theo phạm vi đồ án. |
| 7 | Giảng viên và người đánh giá | Đánh giá độ đầy đủ, nhất quán, khả kiểm chứng của đặc tả và sản phẩm bàn giao. |
| 8 | Nhà cung cấp nền tảng hỗ trợ | Android, ML Kit và FCM cung cấp môi trường/quyền thiết bị, nhận dạng tại máy và chuyển thông báo; ứng dụng ngân hàng do người dùng tự sử dụng. |

**Actors và quyền tối thiểu**

| Vai tương tác | Quyền trong MVP | Giới hạn |
| --- | --- | --- |
| Khách | Ghi/chia cục bộ, xem kho, tra cứu và thống kê tại máy. | Không tham gia nhóm, nhận push tài khoản, phát hành hoặc xác nhận khoản máy chủ. |
| Người chưa đăng nhập | Chọn chế độ khách, đăng ký; đăng nhập nếu đã có tài khoản. | Chưa có phiên tài khoản; không được dùng quyền nhóm hoặc dữ liệu tài khoản trước xác thực. |
| Người có tài khoản | Quản lý phiên, đồng bộ và dùng kho tài khoản theo quyền sau đăng nhập. | Có danh tính tài khoản không đồng nghĩa luôn có phiên hợp lệ hoặc được xem mọi dữ liệu. |
| Chủ hóa đơn | Soạn, gán, yêu cầu khai, duyệt và xác nhận hóa đơn của mình. | Không sửa phần tài chính sau xác nhận; không nhận tiền thay người khác. |
| Người được mời | Xem, chấp nhận hoặc từ chối lời mời dành cho đúng tài khoản của mình. | Chưa là thành viên chỉ vì có lời mời; chưa được xem dữ liệu nhóm trước khi gia nhập. |
| Thành viên nhóm | Xem dữ liệu nhóm trong quyền; khai phần khi có yêu cầu còn hiệu lực. | Không duyệt phần thay chủ hóa đơn; không tự phát hành tất toán nhóm. |
| Chủ nhóm | Sửa tên/mô tả, mời bằng email và phát hành phương án nhóm mà không cần mọi thành viên đồng ý trước. | Quyền chủ nhóm không thay quyền chủ hóa đơn hoặc quyền xác nhận nhận tiền của bên nhận. |
| Bên phải trả | Xem nguồn/khoản liên quan, đọc/copy thông tin nhận, báo đã chuyển. | Không sửa tài khoản bên nhận và không tự giảm nghĩa vụ. |
| Bên được nhận / chủ thông tin nhận | Sửa thông tin nhận của mình; đối chiếu và xác nhận nhận đủ. | Chỉ xác nhận khoản có mình là bên nhận. |
| FCM / ứng dụng ngân hàng | Chuyển push / mở ứng dụng ngoài qua Android. | Không quyết định trạng thái tài chính trong ExMa. |

![Hình 3.1. Ranh giới ExMa và các bên tương tác.](images/context.png)

Hình 3.1. Ranh giới ExMa và các bên tương tác.

## 3.2. Danh sách yêu cầu

### 3.2.1. Đặc tả yêu cầu chức năng

**Quy tắc nghiệp vụ**

| Mã và quy tắc | Điều kiện, hành vi và căn cứ |
| --- | --- |
| BR-01 — Vòng đời hóa đơn | Hóa đơn bắt đầu Chưa xác nhận; nhập/rà soát → chọn phạm vi → gán hoặc thu thập phần sử dụng → chủ duyệt → kiểm tra tổng → chủ xác nhận → ghi nghĩa vụ → đủ điều kiện tất toán. Chủ tự gán đủ có thể xác nhận ngay, không bắt buộc chờ nhóm. Phần Chờ duyệt không tạo nợ. Gửi bản đã xác nhận chỉ là chia sẻ xem, không mở lại khai phần.<br>Căn cứ: Proposal và quy tắc nghiệp vụ thống nhất. |
| BR-02 — Chia tiền theo dòng | Chỉ dùng VND nguyên. Thành tiền = đơn giá × số lượng, phải nguyên VND. Mỗi dòng có tập ID người hưởng không trùng; chia đều bằng thương nguyên, phần dư 1đ lần lượt theo ID tăng dần ổn định. Tổng phần hưởng bằng thành tiền; phần chủ tự dùng không tạo tự nợ. Chia tỷ lệ/chiết khấu phức tạp ngoài MVP.<br>Căn cứ: Proposal và quy tắc nghiệp vụ thống nhất. |
| BR-03 — Xác nhận và khóa dữ liệu | Chủ được sửa nội dung/phần hưởng trước xác nhận; sau xác nhận khóa giá, số lượng, người hưởng, người ứng và hủy nghĩa vụ trong MVP. Mỗi nhánh hủy phải kết thúc trước điểm commit muốn hủy. Sau commit, rời màn không hoàn tác; sửa lịch sử/hoàn tiền/đảo nhận thuộc phát triển sau.<br>Căn cứ: Quy tắc nghiệp vụ thống nhất. |
| BR-04 — Nghĩa vụ còn lại và bù trừ | Chỉ dùng hóa đơn xác nhận và trừ khoản bên nhận đã xác nhận nhận đủ. Trên nguồn chọn, số dư của người i bằng tiền ứng trừ phần dùng, cộng đã trả và trừ đã nhận theo sổ nguồn. Bù trừ xác định nghĩa vụ ròng, bảo toàn số dư, giảm số lần chuyển và không tạo quyền đòi song song khoản nguồn đã đưa vào đợt. Không dùng trùng nguồn trong đợt khác. Nếu mọi nghĩa vụ ròng triệt tiêu, có thể hoàn tất do bù trừ mà không tạo khoản chuyển hay sự kiện nhận tiền giả; không cam kết cực tiểu toàn cục về số lần chuyển.<br>Căn cứ: Proposal và quy tắc nghiệp vụ thống nhất. |
| BR-05 — Phát hành phương án | Chính sách thiết kế MVP: chỉ chủ nhóm phát hành phương án nhóm; theo cặp, một bên liên quan được phát hành sau xem trước; không chờ mọi bên đồng ý. Người liên quan xem khoản/nguồn trong quyền. Phát hành giữ chỗ nghĩa vụ và không phải chuyển tiền hay xác nhận đã thanh toán.<br>Căn cứ: Chính sách thiết kế GT-01 đã được người phụ trách tài liệu xác nhận sử dụng. |
| BR-06 — Báo chuyển và nhận đủ | ExMa không chuyển/giữ tiền. Bên trả báo đã chuyển đủ chỉ tạo Chờ xác nhận, chưa giảm khoản phải trả. Bên nhận kiểm tra thực nhận ngoài ứng dụng và xác nhận đủ mới hoàn tất khoản chuyển, khấu trừ nghĩa vụ còn lại đúng một lần. Cần đối chiếu không khấu trừ. MVP không nhận một phần/nhận vượt. Hoàn tất do triệt tiêu bù trừ không được ghi thành sự kiện nhận tiền.<br>Căn cứ: Proposal và quy tắc nghiệp vụ thống nhất. |
| BR-07 — Tài khoản và quyền | Email/mật khẩu và JWT là hướng xác thực cốt lõi. Khách có kho cục bộ riêng; nhóm/đồng bộ cần tài khoản. Chủ nhóm quản lý nhóm/thành viên theo chính sách tối thiểu; chủ hóa đơn quản lý khai/duyệt. Chỉ người có quyền xem được dữ liệu liên quan; chủ thông tin nhận được sửa, bên trả liên quan chỉ đọc/sao chép.<br>Căn cứ: Proposal và quy tắc nghiệp vụ thống nhất. |
| BR-08 — Thông minh và nền tảng | OCR bằng ML Kit on-device; regex/heuristic tách dòng; người dùng rà/sửa trước xác nhận. Phân loại bằng từ khóa, gợi ý người hưởng từ lịch sử cục bộ. Tra cứu chuẩn hóa tên/khớp gần/xếp hạng, có lọc/lịch sử giá; thống kê, thông báo, tài khoản/QR/mở ngân hàng trong phạm vi. Flutter Android, FastAPI/PostgreSQL/HTTPS/JWT/FCM theo Proposal; không LLM/OCR cloud/ví điện tử.<br>Căn cứ: Proposal và quy tắc nghiệp vụ thống nhất. |

**Chính sách thiết kế MVP**

Các phương án GT-01–GT-10 đã được người phụ trách tài liệu xác nhận sử dụng làm chính sách thiết kế cho bản đặc tả này. Các thông số chưa xác định, như TTL cụ thể, ngưỡng hiệu năng hay RPO/RTO, vẫn thuộc thiết kế triển khai; không được coi là SLA hoặc số liệu đã đo.

| Mã | Lựa chọn thiết kế |
| --- | --- |
| GT-01 — Quyền phát hành tất toán | Nhóm do chủ nhóm phát hành; theo cặp do một bên liên quan. Không thêm cổng đồng ý của tất cả thành viên. Phát hành tạo phương án có hiệu lực và giữ chỗ nghĩa vụ, không đồng nghĩa đã chuyển hoặc nhận tiền. |
| GT-02 — Cơ sở thống kê | Chi tiêu là tổng phần hưởng của người dùng trong hóa đơn xác nhận, theo ngày mua và phân loại; tiền ứng và hoàn trả nợ được trình bày riêng. Đây là lựa chọn thiết kế dựa trên mục tiêu chi tiêu cá nhân. |
| GT-03 — Định danh và thành viên | Trong tài khoản, chia trực tiếp dùng tài khoản đã định danh; trong khách dùng ID cục bộ ổn định. Chủ nhóm mời tài khoản qua email; người được mời chấp nhận mới thành thành viên. Chỉ chủ sửa tên/mô tả, mời người và phát hành nhóm. Rời/gỡ/bàn giao/lưu trữ nhóm ngoài MVP. |
| GT-04 — Kho khách và đồng bộ | Kho khách giữ riêng, không tự chuyển sang tài khoản. MVP ghi dữ liệu tài khoản khi có mạng; xung đột phải tải lại/rà soát, không ghi đè cuối cùng cho dữ liệu tài chính. |
| GT-05 — Phiên và mật khẩu | Mật khẩu tối thiểu 8 ký tự; băm mật khẩu tại máy chủ, JWT có hạn dùng theo cấu hình triển khai. Phiên hết hạn đăng nhập lại; đăng xuất xóa phiên tại thiết bị. Không cam kết thu hồi mọi JWT từ xa; SSO/xác minh email/reset ngoài MVP hiện đặc tả. |
| GT-06 — Điều kiện nhận đủ | Chỉ bên nhận xác nhận khoản đã có báo chuyển, kể cả đang Cần đối chiếu. Bên trả kiểm tra rồi báo lại nếu cần; không cho thu hồi báo hoặc đảo nhận đủ sau commit trong MVP. |
| GT-07 — Tra cứu và số lượng | Ngưỡng khớp gần là tham số cấu hình, hòa điểm theo ngày mua mới hơn rồi ID; phải đánh giá trên tập mẫu. Số lượng là số thập phân dương có biểu diễn chính xác, chỉ chấp nhận khi tích với đơn giá nguyên cho ra nguyên VND; không dùng số thực nhị phân cho tiền. |
| GT-08 — Ảnh và thông tin nhận | MVP đồng bộ dữ liệu cấu trúc hóa đơn; ảnh hóa đơn gốc ở thiết bị. Ảnh QR nhận tiền là tài nguyên chủ động cung cấp để bên trả liên quan đọc theo quyền, không là ảnh hóa đơn gửi cho OCR cloud và không xác thực giao dịch ngân hàng. |
| GT-09 — Mục tiêu đo và vận hành | OCR vài giây là định hướng Proposal; tập mẫu, thiết bị, ngưỡng thời gian, độ chính xác, retention, RPO/RTO chưa được chốt thành SLA. Sao lưu và thử khôi phục vẫn là yêu cầu triển khai; kết quả đo phải được ghi riêng. |
| GT-10 — Sổ nguồn và đợt hiệu lực | Phát hành giữ chỗ nghĩa vụ nguồn, lưu liên kết nguồn với khoản bù trừ và khóa tái sử dụng song song. Nhận đủ cập nhật khoản/sổ khấu trừ/tiến độ nguyên tử. Đợt đã phát hành không hủy/tái phân bổ trong MVP; sau hoàn tất, chỉ nghĩa vụ thật sự còn lại mới được chọn tiếp. |

**Danh sách yêu cầu chức năng**

Mỗi yêu cầu nêu điều kiện áp dụng và tiêu chí quan sát được. FR-001–FR-043 là nghĩa vụ MVP trong phạm vi đã mô tả; FR-044 là khả năng tùy chọn gợi ý mặt hàng thường mua theo Proposal, không phải điều kiện nghiệm thu bắt buộc. Tiêu chí dưới đây là cơ sở kiểm thử, không phải kết quả kiểm thử ứng dụng.

**Truy cập**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-001 | Hệ thống cho phép bắt đầu ở chế độ khách và lưu kho hóa đơn riêng trên thiết bị.<br>Điều kiện: Chưa đăng nhập; bộ nhớ cục bộ khả dụng. | Tạo và mở lại hóa đơn khi ngoại tuyến; không xuất hiện dữ liệu khách trong tài khoản hay nhóm. | UC-01 |
| FR-002 | Hệ thống cho phép đăng ký tài khoản bằng tên hiển thị, email và mật khẩu.<br>Điều kiện: Email hợp lệ và chưa được sử dụng. | Dữ liệu hợp lệ tạo đúng một tài khoản; email trùng hoặc dữ liệu sai trả lỗi và không tạo tài khoản khác. | UC-02 |
| FR-003 | Hệ thống xác thực email/mật khẩu, cấp phiên JWT và cho phép đăng xuất.<br>Điều kiện: Tài khoản tồn tại; có kết nối máy chủ. | Thông tin sai không cấp phiên; JWT thiếu/hết hạn bị từ chối; sau đăng xuất không tiếp tục dùng phiên tại thiết bị. | UC-03 |
| FR-004 | Hệ thống đồng bộ dữ liệu cấu trúc của tài khoản trên các thiết bị theo quyền hiện hành.<br>Điều kiện: Đã đăng nhập; có mạng. | Thay đổi được chấp nhận xuất hiện khi tải lại trên thiết bị khác; gửi lại không tạo bản ghi trùng; không nhập tự động kho khách. | UC-03, UC-04, UC-05 |

**Hóa đơn**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-005 | Hệ thống cho phép soạn hóa đơn có tên, ngày mua, nơi mua và người ứng tiền mặc định là chủ hóa đơn.<br>Điều kiện: Khách hoặc tài khoản đang tạo hóa đơn. | Không bắt buộc có nhóm; hóa đơn thiếu dữ liệu bắt buộc không được xác nhận; người ứng tiền bằng chủ trong MVP. | UC-04 |
| FR-006 | Hệ thống hỗ trợ phạm vi Cá nhân, Chia trực tiếp hoặc một nhóm mà chủ hóa đơn có quyền tham gia.<br>Điều kiện: Hóa đơn chưa xác nhận. | Cá nhân gán chủ làm người hưởng; chia trực tiếp chọn người hưởng không cần nhóm; nhóm ngoài quyền bị từ chối. | UC-04 |
| FR-007 | Hệ thống cho phép thêm, sửa và bỏ dòng hàng trước xác nhận, với tên, đơn giá, số lượng và thành tiền.<br>Điều kiện: Chủ hóa đơn; hóa đơn chưa xác nhận. | Thành tiền bằng đơn giá nhân số lượng; từ chối tên rỗng, giá âm, số lượng không hợp lệ hoặc tích không nguyên VND. | UC-04 |
| FR-008 | Hệ thống cho phép chọn ảnh camera/thư viện và nhận dạng bằng Google ML Kit trên thiết bị.<br>Điều kiện: Được cấp quyền cần thiết; ảnh đọc được. | Không gửi ảnh tới dịch vụ OCR đám mây; lỗi quyền/ảnh có thông báo và có thể chuyển nhập tay. | UC-04 |
| FR-009 | Hệ thống tách dòng hàng, giá và số lượng từ văn bản OCR bằng quy tắc, biểu thức chính quy và heuristic.<br>Điều kiện: OCR trả văn bản. | Kết quả được đưa vào bản đang soạn; trường không chắc chắn được nhận diện để người dùng rà; không tự xác nhận hóa đơn. | UC-04 |
| FR-010 | Hệ thống hiển thị kết quả nhận dạng và cho chủ kiểm tra, sửa trước xác nhận.<br>Điều kiện: Có dữ liệu OCR hoặc nhập tay. | Có thể sửa tên, số lượng và giá; tổng được tính lại; tổng không khớp phải được xử lý bằng dữ liệu dòng hợp lệ trước xác nhận. | UC-04 |
| FR-011 | Hệ thống đề xuất phân loại mặt hàng bằng từ khóa và cho chủ điều chỉnh trước xác nhận.<br>Điều kiện: Dòng hàng có tên. | Tên có từ khóa cho ra phân loại theo bộ quy tắc; không khớp thì Chưa phân loại; lựa chọn thủ công được giữ. | UC-04 |
| FR-012 | Hệ thống cho chọn một hoặc nhiều người hưởng cho từng dòng và chia đều theo VND nguyên.<br>Điều kiện: Chủ hóa đơn; tập người hưởng hợp lệ, không rỗng. | 100.000đ chia ba cho kết quả 33.334/33.333/33.333 theo ID tăng dần; tổng luôn bằng 100.000đ và không tự nợ. | UC-04, UC-12 |
| FR-013 | Hệ thống gợi ý người hưởng từ lịch sử chia đã xác nhận trên thiết bị và chỉ áp dụng khi chủ chọn.<br>Điều kiện: Có lịch sử phù hợp trong quyền. | Không có lịch sử thì không gợi ý; không đưa người ngoài phạm vi nhóm; gợi ý không tự thay phần đã gán. | UC-04 |
| FR-014 | Hệ thống cho chủ xem lại, kiểm tra phân bổ và xác nhận hóa đơn chính thức một lần.<br>Điều kiện: Có ít nhất một dòng hợp lệ, đủ người hưởng; không còn đề nghị chờ duyệt hoặc yêu cầu khai chưa xử lý. | Hóa đơn rỗng không được xác nhận. Chỉ sau commit mới chuyển Đã xác nhận và tạo nghĩa vụ; gửi lặp không tạo lại nợ; lỗi không để hóa đơn xác nhận dở dang. | UC-04 |
| FR-015 | Hệ thống khóa thay đổi ảnh hưởng số tiền, người ứng và phần hưởng sau xác nhận trong MVP.<br>Điều kiện: Hóa đơn đã xác nhận. | Sửa qua giao diện hoặc API đều bị từ chối; xem/chia sẻ chỉ đọc không mở lại khai phần hoặc thay đổi nợ. | UC-04, UC-05, UC-10 |
| FR-016 | Hệ thống cung cấp kho, chi tiết hóa đơn và nguồn phân bổ trong phạm vi người dùng được xem.<br>Điều kiện: Kho khách tại máy hoặc tài khoản có quyền với hóa đơn. | Mở đúng hóa đơn, dòng, phân loại, phần hưởng và trạng thái; đoán ID ngoài quyền không trả dữ liệu. | UC-05 |
| FR-017 | Hệ thống hỗ trợ lọc kho hóa đơn theo thời gian, phạm vi nhóm/người và trạng thái thanh toán được suy từ nghĩa vụ còn lại.<br>Điều kiện: Đang xem kho được cấp quyền. | Áp dụng/xóa lọc cho kết quả tương ứng; thiếu kết quả hiển thị rỗng; không đánh Đã thanh toán từ báo chuyển. | UC-05 |

**Tra cứu**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-018 | Hệ thống chuẩn hóa hoa/thường, dấu tiếng Việt và khoảng trắng để tìm tên mặt hàng chính xác hoặc gần đúng.<br>Điều kiện: Có lịch sử hóa đơn được xác nhận trong kho được xem. | Các biến thể cà phê/CA PHE/trắng thừa tìm được mẫu tương ứng; khớp gần được xếp theo độ tương đồng và gắn nguồn. | UC-06 |
| FR-019 | Hệ thống cho kết hợp bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và khoảng đơn giá.<br>Điều kiện: Đang tra cứu mặt hàng. | Mỗi kết quả thỏa toàn bộ điều kiện; khoảng giá sai bị từ chối; xóa lọc khôi phục tập kết quả trong quyền. | UC-06 |
| FR-020 | Hệ thống hiển thị lịch sử mua, lần gần nhất, nơi mua, số lượng/đơn vị và đơn giá, đồng thời mở được hóa đơn nguồn.<br>Điều kiện: Người dùng chọn kết quả tra cứu. | Dữ liệu khớp dòng nguồn và thứ tự ngày; không gộp sai đơn vị; hóa đơn mất quyền không mở được. | UC-06 |
| FR-044 | Hệ thống có thể gợi ý mặt hàng thường mua từ lịch sử được phép xem khi chưa có từ khóa.<br>Điều kiện: Có lịch sử cục bộ đủ để xếp tần suất; hành vi tùy chọn, không phải điều kiện nghiệm thu bắt buộc. | Nếu lựa chọn triển khai: không có lịch sử thì bỏ qua; gợi ý không tạo dòng hàng hoặc hóa đơn tự động và không lộ lịch sử người khác. | UC-06 |

**Thống kê**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-021 | Hệ thống tổng hợp chi tiêu theo tháng và phân loại từ phần hưởng trong hóa đơn đã xác nhận.<br>Điều kiện: Khách hoặc tài khoản có phần hưởng trong kỳ được chọn. | Phần hưởng 90.000đ và 60.000đ cho tổng 150.000đ; không lấy toàn bộ tiền ứng và không cộng lại tiền chuyển trả. | UC-07 |

**Nhóm**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-022 | Hệ thống cho tài khoản tạo nhóm bằng tên và mô tả, đồng thời trở thành chủ nhóm.<br>Điều kiện: Đã đăng nhập; tên nhóm hợp lệ. | Commit thành công tạo một nhóm và tư cách chủ; hủy trước commit không tạo nhóm; gửi lặp không tạo nhóm thứ hai. | UC-08 |
| FR-023 | Hệ thống hiển thị nhóm, thành viên và vai trò; chủ nhóm được sửa tên/mô tả và mời thêm tài khoản bằng email.<br>Điều kiện: Người xem là thành viên; người mời/sửa là chủ nhóm. | Thành viên thường không sửa/mời; lời mời không tự tạo thành viên; người được mời chấp nhận mới gia nhập theo chính sách thiết kế MVP. | UC-08, UC-09 |
| FR-024 | Hệ thống cho chủ gửi yêu cầu khai phần đối với hóa đơn chưa xác nhận trong nhóm.<br>Điều kiện: Chủ có quyền nhóm; hóa đơn còn soạn, dòng hàng hợp lệ. | Tạo yêu cầu cho đúng thành viên; chưa tạo nợ; bản xác nhận chỉ chia sẻ xem và không mở vòng nhận phần mới. | UC-10 |
| FR-025 | Hệ thống cho thành viên chọn các dòng đã sử dụng và gửi đề nghị cho chủ hóa đơn.<br>Điều kiện: Có yêu cầu khai phần còn hiệu lực; tài khoản là thành viên liên quan. | Gửi thành công tạo đề nghị Chờ duyệt; phần gửi không được tính vào nợ; hóa đơn đã xác nhận từ chối đề nghị muộn. | UC-11 |
| FR-026 | Hệ thống cho chủ duyệt hoặc từ chối đề nghị, tính lại phần chia và thông báo kết quả.<br>Điều kiện: Chủ hóa đơn; đề nghị còn chờ, hóa đơn chưa xác nhận. | Duyệt cập nhật phân bổ tạm; từ chối không thêm người hưởng; không ghi nợ trước xác nhận hóa đơn; phiên bản cũ yêu cầu tải lại. | UC-12 |

**Công nợ**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-027 | Hệ thống tính khoản phải trả/được nhận từ hóa đơn đã xác nhận và trừ số tiền đã được bên nhận xác nhận.<br>Điều kiện: Người dùng là bên liên quan hoặc chủ nhóm trong phạm vi quản lý. | Sau Chi trả 90.000đ được An xác nhận, số dư An +180.000đ, Bình −180.000đ, Chi 0đ; không đòi lại 90.000đ. | UC-13, UC-14 |
| FR-028 | Hệ thống cho xem nguồn nghĩa vụ, khoản còn lại, khoản đã báo chuyển và khoản đã nhận theo quyền.<br>Điều kiện: Mở công nợ cá nhân hoặc nhóm. | Báo chuyển còn chờ không làm giảm nghĩa vụ; khoản đã bù trừ trong đợt không hiển thị thành khoản đòi song song. | UC-13 |

**Tất toán**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-029 | Hệ thống cho chọn các hóa đơn xác nhận đủ quyền để tính và xem trước tất toán theo hóa đơn/theo cặp.<br>Điều kiện: Các nguồn còn nghĩa vụ và chưa bị giữ chỗ trong đợt khác. | Loại nguồn chưa xác nhận/ngoài quyền/đã hết nợ; xem trước không ghi nhận nhận tiền hoặc khóa nguồn. | UC-14 |
| FR-030 | Hệ thống bù trừ trên các nguồn được chọn của một nhóm và đề xuất các khoản chuyển bảo toàn số dư.<br>Điều kiện: Chủ nhóm chọn nguồn thuộc cùng nhóm. | Tổng số dư bằng 0; mỗi người trả/nhận đúng ròng; số lần chuyển không tăng so với danh sách nợ còn lại ban đầu; không tuyên bố cực tiểu toàn cục. | UC-14 |
| FR-031 | Hệ thống cho phát hành một phương án đã rà soát và thông báo các bên liên quan.<br>Điều kiện: Chủ nhóm phát hành nhóm; một bên liên quan phát hành cặp. Nguồn/phiên bản không đổi; không cần mọi thành viên đồng ý trước. | Giữ chỗ nguồn và ghi phương án trong một commit; nếu còn khoản chuyển thì tạo khoản chưa trả, không ghi nhận tiền đã chuyển. Nếu triệt tiêu hết do bù trừ thì hoàn tất mà không tạo sự kiện nhận giả. | UC-14 |
| FR-032 | Hệ thống chặn dùng trùng nghĩa vụ trong nhiều đợt và kiểm tra lại số dư tại thời điểm phát hành.<br>Điều kiện: Nguồn có thể đã thay đổi do thiết bị/đợt khác. | Hai yêu cầu đồng thời chỉ một giữ chỗ thành công; số dư cũ bị từ chối và yêu cầu xem trước lại; nguồn đã nhận đủ không tham gia lại. | UC-14, UC-18 |

**Nhận tiền**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-033 | Hệ thống cho chủ tài khoản lưu/sửa ngân hàng, tên chủ tài khoản, số tài khoản và ảnh QR nhận tiền của mình.<br>Điều kiện: Đã đăng nhập với đúng chủ dữ liệu. | Validation trước lưu; người khác không sửa; QR mẫu không được mô tả là kiểm chứng tích hợp ngân hàng. | UC-15 |
| FR-034 | Hệ thống cho bên có khoản phải trả xem và sao chép thông tin nhận tiền liên quan.<br>Điều kiện: Khoản phải trả còn quyền truy cập. | Hiển thị đúng bên nhận; sao chép đúng số tài khoản, có phản hồi; bên trả không có quyền lưu/sửa thông tin nhận của người khác. | UC-16 |
| FR-035 | Hệ thống hiển thị QR nhận tiền và hỗ trợ mở ứng dụng ngân hàng khả dụng.<br>Điều kiện: Người dùng chọn xem QR/mở ngân hàng trong khoản liên quan. | Không có app phù hợp thì giữ thông tin để sao chép; quay lại ExMa không tự đổi trạng thái thành đã chuyển hoặc đã nhận. | UC-16 |

**Thanh toán**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-036 | Hệ thống cho đúng bên phải trả báo đã chuyển toàn bộ giá trị một khoản đang mở.<br>Điều kiện: Có khoản đã phát hành; bên trả đã thực hiện chuyển ngoài ExMa. | Sau xác nhận báo trả, trạng thái Chờ xác nhận; không khấu trừ nợ; báo lặp trả lại cùng kết quả. | UC-17 |
| FR-037 | Hệ thống cho bên nhận xác nhận đã nhận đủ giá trị khoản được báo chuyển.<br>Điều kiện: Đúng bên nhận; khoản chưa được ghi nhận đủ trước đó. | Một commit ghi sự kiện nhận và khấu trừ nghĩa vụ; khi mọi khoản trong đợt được xác nhận đủ thì đợt hoàn tất. | UC-18 |
| FR-038 | Hệ thống cho bên nhận đánh dấu cần đối chiếu khi chưa nhận đủ hoặc chưa tìm thấy tiền.<br>Điều kiện: Khoản đang Chờ xác nhận; không có sự kiện nhận đủ. | Chuyển Cần đối chiếu, thông báo bên trả; số dư không giảm; không ghi nhận một phần/nhận vượt/đảo sự kiện nhận trong MVP. | UC-18 |
| FR-039 | Hệ thống áp dụng mỗi xác nhận nhận đủ tối đa một lần với dấu vết và phiên bản giao dịch.<br>Điều kiện: Gửi lặp, timeout hoặc hai thiết bị cùng xác nhận. | Chỉ một sự kiện nhận hợp lệ cho khoản; gửi lại không giảm nợ hai lần; kết quả không rõ cho phép tải lại đối chiếu. | UC-17, UC-18 |

**Thông báo**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-040 | Hệ thống tạo thông báo cho yêu cầu khai phần, kết quả duyệt, xác nhận hóa đơn, lời mời và khoản thanh toán liên quan.<br>Điều kiện: Một sự kiện hợp lệ đã commit; người nhận có quyền. | Thông báo tham chiếu đúng đối tượng; lỗi FCM không đảo giao dịch; không gửi dữ liệu nhạy cảm đầy đủ trong nội dung push. | UC-09, UC-10, UC-12, UC-14, UC-17, UC-18, UC-19 |
| FR-041 | Hệ thống cho xem danh sách và mở đối tượng từ thông báo sau khi kiểm tra lại quyền và trạng thái.<br>Điều kiện: Tài khoản đăng nhập; thông báo thuộc người đó. | Thông báo trễ/mất quyền không mở được dữ liệu; đánh dấu đọc không đồng nghĩa đã duyệt phần hoặc đã nhận tiền. | UC-19 |

**Phân quyền**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-042 | Hệ thống kiểm tra quyền tài nguyên tại API, đồng bộ, tra cứu, liên kết hóa đơn và thông tin nhận tiền.<br>Điều kiện: Mọi truy cập dữ liệu tài khoản. | Đổi ID hóa đơn/nhóm/khoản/QR không vượt quyền; đăng nhập không tự cấp quyền xem toàn bộ dữ liệu tài chính. | UC-03, UC-05, UC-06, UC-09, UC-13, UC-16, UC-19 |

**Nhất quán**

| Mã | Yêu cầu và điều kiện | Tiêu chí kiểm chứng | Use Case |
| --- | --- | --- | --- |
| FR-043 | Hệ thống lưu các thay đổi tài chính nguyên tử, kiểm tra phiên bản và trả lại trạng thái bền vững khi người dùng tải lại.<br>Điều kiện: Xác nhận hóa đơn/phát hành tất toán/nhận đủ hoặc mất mạng sau gửi. | Không có nợ thiếu nguồn hay khoản nhận thiếu sổ khấu trừ; hủy trước gửi không ghi dữ liệu; rời màn sau lưu không hoàn tác. | UC-04, UC-12, UC-14, UC-18 |

**Phạm vi phát triển sau**

| Nhóm | Giới hạn ngoài MVP |
| --- | --- |
| Tài khoản | Google SSO; xác minh email/khôi phục mật khẩu chi tiết; chuyển kho khách sang tài khoản; danh bạ/mạng xã hội, tìm kiếm toàn ứng dụng và sửa hồ sơ nâng cao. |
| Hóa đơn | Đổi người ứng khác chủ; chia tùy chỉnh/tỷ lệ; giảm giá/thuế/phí phức tạp; sửa/hủy nghĩa vụ sau xác nhận; quản lý nháp nâng cao, Thùng rác, khôi phục/xóa vĩnh viễn. |
| Nhóm và chia sẻ | Rời/gỡ thành viên, bàn giao chủ, lưu trữ/xóa nhóm; public link cấp quyền độc lập, hết hạn và thu hồi liên kết. |
| Thanh toán | Ghi một phần/nhận vượt; thu hồi báo đã lưu; đảo nhận đủ, hoàn tiền và điều chỉnh sau tất toán; hủy/tái phân bổ đợt đã phát hành. |
| Sản phẩm | Giữ/chuyển tiền, ví điện tử, ngân sách phức tạp, đầu tư, đa tiền tệ, LLM/chatbot và OCR đám mây. |

### 3.2.2. Đặc tả yêu cầu phi chức năng

| Mã và miền | Yêu cầu | Kiểm chứng và căn cứ |
| --- | --- | --- |
| NFR-01 — Xác thực và đường truyền | API tài khoản dùng HTTPS và JWT; mật khẩu không lưu/ghi log ở dạng rõ. Phiên thiếu, không hợp lệ hoặc hết hạn phải bị từ chối. | Thử API có/không JWT, JWT hết hạn, đăng xuất và kiểm tra cấu hình HTTPS, dữ liệu mật khẩu/log.<br>Căn cứ: Proposal; cơ chế băm và vòng đời phiên là thiết kế bảo mật tối thiểu. |
| NFR-02 — Phân quyền tài nguyên | Mỗi điểm vào phải kiểm tra quyền hiện hành đối với hóa đơn, nhóm, phần khai, khoản trả và thông tin nhận. Bên trả chỉ đọc dữ liệu nhận liên quan. | Chạy ma trận vai trò và thử truy cập trực tiếp ID/URL/API, kể cả sau khi quyền thay đổi.<br>Căn cứ: Proposal và BR-07. |
| NFR-03 — Riêng tư trên thiết bị | ML Kit, tách OCR, phân loại và gợi ý lịch sử hoạt động tại thiết bị; không gửi ảnh hóa đơn tới AI đám mây. Kho khách tách khỏi tài khoản. | Theo dõi lưu lượng khi OCR, thử ngoại tuyến, đổi tài khoản và kiểm tra dữ liệu cục bộ.<br>Căn cứ: Proposal; thiết kế MVP chỉ đồng bộ dữ liệu cấu trúc, ảnh gốc giữ tại thiết bị. |
| NFR-04 — Toàn vẹn số tiền | Giá trị tiền lưu và tính bằng số nguyên VND; tổng phân bổ bằng tổng dòng; không tự nợ; số dư toàn phạm vi bằng 0. | Ca chia có dư, nhiều dòng, số lượng thập phân hợp lệ, tự hưởng và bù trừ nợ chéo; từ chối tích ra phần lẻ VND.<br>Căn cứ: Proposal và BR-02/BR-04. |
| NFR-05 — Nhất quán và gửi lặp | Xác nhận hóa đơn, phát hành đợt và nhận đủ phải có commit nguyên tử, kiểm tra phiên bản và định danh yêu cầu; không tác động tiền hai lần. | Double tap, retry sau timeout, hai thiết bị cùng ghi; kiểm tra số sự kiện nhận và số dư sau lỗi giả lập.<br>Căn cứ: BR-03/BR-06; chi tiết cơ chế thuộc thiết kế. |
| NFR-06 — Tương thích Android | Bản bàn giao là ứng dụng Flutter trên Android 8.0 trở lên; backend FastAPI/PostgreSQL đóng gói Docker trên Linux. | Cài APK trên thiết bị Android mục tiêu, kiểm tra luồng chính; khởi động backend từ cấu hình Docker được bàn giao.<br>Căn cứ: Proposal. |
| NFR-07 — Ngoại tuyến và mạng | Khách và OCR trên máy sử dụng được khi không có mạng; nhóm, tài khoản, đồng bộ, phát hành và xác nhận nhận yêu cầu dịch vụ trực tuyến. | Ngắt mạng tại từng điểm lưu; kiểm tra thông báo kết quả chưa rõ; không báo giao dịch máy chủ thành công khi chưa có xác nhận.<br>Căn cứ: Proposal; không cam kết ghi tài khoản ngoại tuyến trong MVP. |
| NFR-08 — Hiệu năng và khả năng phản hồi | OCR hướng tới kết quả trong vài giây theo Proposal. Tìm kiếm và các thao tác dài phải báo đang xử lý, tránh gửi trùng và cho biết khi thất bại. | Đo thời gian OCR và tra cứu trên tập ảnh/lịch sử, thiết bị, điều kiện mạng được ghi rõ; báo phân vị và lỗi. Ngưỡng định lượng nghiệm thu cần xác nhận riêng.<br>Căn cứ: Proposal; không coi thời gian trên Prototype là số đo hay SLA. |
| NFR-09 — Khả dụng và diễn giải trạng thái | Giao diện nêu rõ người ứng, người hưởng, tổng, trạng thái hóa đơn và khoản trả; lỗi gắn trường cần sửa; xem lại trước hành động tài chính. | Rà walkthrough khách/cá nhân/nhóm; kiểm tra hủy trước lưu và rời màn sau lưu; phân biệt Chờ xác nhận, Cần đối chiếu và Đã nhận đủ.<br>Căn cứ: BR-01/BR-03/BR-06 và yêu cầu rà soát trong Proposal. |
| NFR-10 — Chất lượng xử lý thông minh | OCR có bước người kiểm tra; phân loại theo từ khóa, gợi ý theo lịch sử, tìm gần đúng có thứ tự tái lập khi dữ liệu và cấu hình không đổi. | Bộ mẫu có/không dấu, khoảng trắng, tên gần, sai OCR, không có lịch sử và đơn vị khác nhau; không tự gộp dữ liệu nguồn.<br>Căn cứ: Proposal; ngưỡng tương đồng và tiêu chuẩn tập mẫu thuộc cấu hình thiết kế. |
| NFR-11 — Thông báo đáng tin cậy | FCM chỉ hỗ trợ chuyển thông báo; cơ sở dữ liệu nghiệp vụ là nguồn trạng thái. Push trễ/trùng/lỗi không đổi quyền hay ghi nhận tiền. | Giả lập mất/trùng push; tải lại danh sách; mở thông báo đã cũ; kiểm tra payload không chứa tài khoản đầy đủ hoặc ảnh hóa đơn.<br>Căn cứ: Proposal; nguyên tắc nhất quán suy ra từ BR-06/BR-07. |
| NFR-12 — Sao lưu và khôi phục | Backend có sao lưu PostgreSQL và quy trình thử phục hồi; kế hoạch vận hành gồm sao lưu hằng ngày và bản sao ngoài máy chủ. | Tạo bản sao trong môi trường thử, phục hồi và so dữ liệu/sổ tài chính; ghi thời gian và lượng dữ liệu có thể mất. RPO/RTO/retention là mục tiêu vận hành cần duyệt.<br>Căn cứ: Proposal phần triển khai và dự toán; chưa phải bằng chứng sao lưu đã vận hành. |
| NFR-13 — Vận hành và quan sát | Backend có kiểm tra tình trạng và log lỗi cơ bản, không ghi mật khẩu, JWT, ảnh hoặc số tài khoản đầy đủ vào log/push. | Kiểm tra khởi động, health, lỗi API và log khi nghiệp vụ thất bại; đối chiếu mã lỗi với yêu cầu để điều tra mà không lộ dữ liệu.<br>Căn cứ: Proposal; chi tiết che dữ liệu là thiết kế riêng tư tối thiểu. |
| NFR-14 — Khả kiểm chứng và bảo trì | Các mô-đun hóa đơn, OCR, nhóm, tra cứu và tất toán có tiêu chí kiểm thử truy vết; quy tắc chia/khấu trừ/phiên bản được dùng thống nhất. | Kiểm thử unit/API/UI/integration các luồng rủi ro; truy từ yêu cầu đến UC và ca kiểm thử; thay cấu hình không làm mất dữ liệu cũ.<br>Căn cứ: Proposal kế hoạch phát triển và kiểm thử. |

<a id="chuong-4"></a>

# 4. Đặc tả yêu cầu

## 4.1. Sơ đồ Use Case

**Ranh giới và cách đọc mô hình**

Mô hình gồm 19 Use Case cấp mục tiêu người dùng. Nhận dạng OCR và đồng bộ là hai quy trình hỗ trợ HT-01/HT-02, được đặc tả để không bỏ sót bước xử lý nhưng không tăng số mục tiêu người dùng. Actor thể hiện vai tương tác; một tài khoản có thể đồng thời là chủ nhóm, chủ một hóa đơn và bên trả/nhận ở các khoản khác nhau. Vai trò đó không cấp quyền thay thế nhau: chủ nhóm không xác nhận nhận tiền thay bên nhận và không duyệt phần thay chủ hóa đơn.

Google ML Kit là thành phần xử lý bên trong ứng dụng, không là actor AI đám mây. FastAPI và PostgreSQL thuộc ranh giới ExMa; Firebase Cloud Messaging và ứng dụng ngân hàng là các hệ thống hỗ trợ bên ngoài. Hình tổng thể là bản đồ nhóm 19 Use Case, không phải sơ đồ UML phân quyền. Ba hình tiếp theo là sơ đồ UML con với từng association riêng; không dùng include/extend để biểu diễn thứ tự trước sau. Hình công nợ gồm ba khung con của ExMa: bên trả và bên nhận khái quát hóa đúng ký hiệu về vai Bên liên quan để dùng chung quyền xem công nợ/tất toán theo cặp; chủ nhóm dùng nhánh tất toán nhóm. Actor lặp tên giữa các khung vẫn giữ cùng vai và quyền, không tạo actor hay Use Case nghiệp vụ mới.

**Trạng thái và điểm có hiệu lực**

Hóa đơn có hai trạng thái tài chính: Chưa xác nhận và Đã xác nhận. Trong Chưa xác nhận có các giai đoạn Soạn, Thu thập phần hưởng và Chờ chủ rà soát. Đề nghị của thành viên có Chờ duyệt, Đã duyệt hoặc Từ chối; trạng thái đề nghị không phải trạng thái nợ. Chỉ commit xác nhận hóa đơn mới sinh nghĩa vụ. Thành viên không khai phần mới sau đó; chia sẻ bản chốt chỉ đọc.

Khoản chuyển của đợt có Chưa báo chuyển, Chờ xác nhận, Cần đối chiếu và Đã nhận đủ. Chưa báo chuyển → Chờ xác nhận do đúng bên trả báo đủ. Chờ xác nhận → Cần đối chiếu do bên nhận chưa thấy/không khớp tiền; hai trạng thái đều chưa khấu trừ. Cần đối chiếu → Chờ xác nhận khi bên trả kiểm tra rồi báo lại. Chờ xác nhận hoặc Cần đối chiếu → Đã nhận đủ do đúng bên nhận xác nhận đủ, ghi đúng một sự kiện nhận. Đã nhận đủ là trạng thái kết thúc trong MVP.

Phương án xem trước chưa có hiệu lực giữ chỗ. Đợt Phát hành giữ chỗ nghĩa vụ và lưu dấu vết bù trừ; mỗi khoản vẫn chưa có tiền được ghi nhận nhận. Đợt Hoàn tất khi mọi khoản chuyển đã được bên nhận xác nhận đủ; riêng phạm vi có nghĩa vụ ròng triệt tiêu được ghi Hoàn tất do bù trừ, không tạo khoản chuyển 0đ hay sự kiện nhận tiền giả. Đợt chưa hoàn tất không được nhân bản qua nguồn cũ. Thiết kế MVP không hủy đợt đã phát hành và không đảo sự kiện nhận; các thay đổi đó cần quy trình điều chỉnh riêng ở phiên bản sau.

**Bất biến tài chính và ví dụ đối chiếu**

Với dòng có thành tiền T và n người hưởng, mỗi người nhận phần cơ sở là thương nguyên của T chia n; r người đầu theo ID tăng dần nhận thêm 1đ, với r là số dư. Ví dụ T = 100.000đ, n = 3 cho 33.334đ + 33.333đ + 33.333đ = 100.000đ. ID là định danh bền vững, không dùng thứ tự tên hiển thị hoặc thứ tự bấm chọn.

Trên tập nguồn chọn, số dư i = ứng của i − phần dùng của i + khoản i đã trả được xác nhận − khoản i đã nhận được xác nhận. Số dư dương là được nhận, âm là phải trả. Sổ nguồn lưu phần nghĩa vụ đã bù trừ/giữ chỗ và sự kiện nhận theo đợt để không cộng đồng thời nợ nguồn cũ và khoản bù trừ mới. Các nguồn trong đợt hiệu lực không được chọn song song; khi tải lại phải dùng cả sổ nguồn và sự kiện nhận, không chỉ cộng lại phần hưởng gốc.

Hóa đơn 360.000đ do An ứng, phần An 90.000đ, Bình 180.000đ, Chi 90.000đ ban đầu cho An +270.000đ, Bình −180.000đ, Chi −90.000đ. Sau Chi chuyển 90.000đ và An xác nhận nhận đủ: An +180.000đ, Bình −180.000đ, Chi 0đ. Báo chuyển của Chi nếu chưa được An xác nhận thì chưa đổi ba số dư ban đầu. Phương án tiếp theo không được đòi Chi thêm 90.000đ.

Thuật toán nhóm có thể ghép bên ròng âm và dương theo số tiền còn lại, có thứ tự ID ổn định khi hòa; mỗi bước chuyển số nhỏ hơn giữa nhu cầu trả và nhu cầu nhận. Kết quả phải bảo toàn số dư và không tăng số khoản so với danh sách nợ còn lại trước tối ưu; nếu không đạt kiểm tra thì không phát hành. Yêu cầu là giảm số lần chuyển hợp lý, không phải chứng minh số lần cực tiểu toàn cục.

![Hình 4.1. Bản đồ 19 Use Case theo nhóm chức năng; các sơ đồ UML con thể hiện actor và quyền.](images/uc_overall.png)

Hình 4.1. Bản đồ 19 Use Case theo nhóm chức năng; các sơ đồ UML con thể hiện actor và quyền.

![Hình 4.2. Truy cập, hóa đơn và chi tiêu cá nhân.](images/uc_personal.png)

Hình 4.2. Truy cập, hóa đơn và chi tiêu cá nhân.

![Hình 4.3. Nhóm, yêu cầu khai phần và chủ hóa đơn duyệt.](images/uc_group.png)

Hình 4.3. Nhóm, yêu cầu khai phần và chủ hóa đơn duyệt.

![Hình 4.4. Công nợ, tất toán và đối soát; ngân hàng chỉ là ứng dụng ngoài.](images/uc_payment.png)

Hình 4.4. Công nợ, tất toán và đối soát; ngân hàng chỉ là ứng dụng ngoài.

## 4.2. Đặc tả Use Case

### 4.2.1. UC-01 Bắt đầu sử dụng ở chế độ khách

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-01 |
| Tên Use Case | Bắt đầu sử dụng ở chế độ khách |
| Tóm tắt | Người dùng mở kho cục bộ để ghi, chia và tra cứu hóa đơn mà chưa đăng ký tài khoản. |
| Tác nhân | Người chưa đăng nhập. |
| Điều kiện tiên quyết | Ứng dụng mở được trên Android; chưa có phiên tài khoản đang hoạt động. |
| Kết quả | Thành công: kho khách trên thiết bị được mở, không phát sinh tài khoản, tư cách thành viên hay dữ liệu máy chủ. Thất bại: kho cũ được giữ nguyên, không báo lưu thành công. |
| Ràng buộc phi chức năng | NFR-03, NFR-06, NFR-07, NFR-09 |
| Yêu cầu chức năng liên quan | FR-001, FR-005, FR-006 |

**Kịch bản chính**

1. Người dùng chọn sử dụng ở chế độ khách tại màn truy cập.
2. Hệ thống kiểm tra khả năng mở kho cục bộ và tải dữ liệu khách đã có trên thiết bị.
3. Hệ thống hiển thị phạm vi khách: ghi hóa đơn, chia cục bộ, xem kho, tra cứu và thống kê; nhóm/đồng bộ cần tài khoản.
4. Người dùng chọn tiếp tục vào kho khách.
5. Hệ thống mở không gian khách, dùng định danh cục bộ ổn định cho chủ và các nhãn người hưởng, kết thúc Use Case.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Bộ nhớ không khả dụng hoặc kho hỏng: hệ thống báo không mở được, không tạo kho mới đè kho cũ; người dùng thử lại hoặc thoát.
- 2b [bước 2] Không có mạng: tiếp tục mở kho tại máy, không coi thiếu mạng là lỗi của chế độ khách.
- 3a [bước 3] Người dùng chọn nhóm: hệ thống yêu cầu đăng nhập; chưa gửi dữ liệu khách hay thêm người dùng vào nhóm.
- 4a [bước 4] Người dùng quay lại trước khi vào kho: kết thúc, không tạo hóa đơn hoặc nghĩa vụ.
- 5a [bước 5] Người dùng chuyển sang tài khoản về sau: kho khách vẫn riêng; việc nhập/chuyển kho sang tài khoản nằm ngoài MVP.

### 4.2.2. UC-02 Đăng ký tài khoản

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-02 |
| Tên Use Case | Đăng ký tài khoản |
| Tóm tắt | Người dùng tạo tài khoản để sử dụng đồng bộ và nghiệp vụ cộng tác theo quyền. |
| Tác nhân | Người chưa đăng nhập. |
| Điều kiện tiên quyết | Có kết nối máy chủ; người dùng chưa có phiên tài khoản cần sử dụng. |
| Kết quả | Thành công: một tài khoản được lưu với email duy nhất và tên hiển thị; người dùng có thể đăng nhập. Thất bại/hủy trước gửi: không có tài khoản mới. Không tự chuyển kho khách hoặc tham gia nhóm. |
| Ràng buộc phi chức năng | NFR-01, NFR-02, NFR-03, NFR-09 |
| Yêu cầu chức năng liên quan | FR-002, FR-042 |

**Kịch bản chính**

1. Người dùng mở Đăng ký và nhập tên hiển thị, email, mật khẩu cùng xác nhận mật khẩu.
2. Hệ thống kiểm tra trường bắt buộc, định dạng email và sự khớp mật khẩu theo chính sách được hiển thị.
3. Người dùng chọn tạo tài khoản sau khi rà soát dữ liệu.
4. Hệ thống gửi yêu cầu qua HTTPS, kiểm tra email duy nhất và băm mật khẩu trước khi lưu.
5. Hệ thống commit tài khoản và trả kết quả có định danh bền vững; không lưu mật khẩu rõ vào log.
6. Hệ thống thông báo tạo thành công và đưa người dùng tới đăng nhập; Use Case kết thúc.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Thiếu tên/email, email sai hoặc mật khẩu không đạt chính sách: báo ngay trường lỗi, giữ dữ liệu không nhạy cảm và quay lại bước 1.
- 3a [bước 3] Hủy trước gửi: trở về màn truy cập, không tạo tài khoản.
- 4a [bước 4] Email đã tồn tại: không tạo thêm; báo thông tin không thể đăng ký và cho quay về đăng nhập.
- 4b [bước 4] Mất mạng trước máy chủ nhận yêu cầu: giữ form để thử lại, không thông báo thành công.
- 5a [bước 5] Timeout sau gửi: kết quả chưa rõ; hệ thống tra trạng thái theo yêu cầu/email và tính duy nhất trước thử lại, không tạo hai tài khoản.
- 6a [bước 6] Người dùng rời màn sau khi tài khoản đã lưu: tài khoản vẫn tồn tại; rời màn không hoàn tác đăng ký.
- 6b [bước 6] Google SSO, xác minh email và khôi phục mật khẩu không thuộc luồng MVP này.

### 4.2.3. UC-03 Đăng nhập và quản lý phiên

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-03 |
| Tên Use Case | Đăng nhập và quản lý phiên |
| Tóm tắt | Người có tài khoản xác thực để truy cập kho được phân quyền, đồng bộ và đăng xuất an toàn. |
| Tác nhân | Người chưa đăng nhập đã có tài khoản; Người có tài khoản đang có phiên. |
| Điều kiện tiên quyết | Tài khoản đã tồn tại; ứng dụng có thể kết nối dịch vụ xác thực. |
| Kết quả | Thành công: phiên JWT hợp lệ được thiết lập, chỉ dữ liệu đúng tài khoản được nạp. Khi đăng xuất: thông tin phiên tại thiết bị bị xóa và kho tài khoản không còn mở trong phiên đó. Không ảnh hưởng kho khách riêng. |
| Ràng buộc phi chức năng | NFR-01, NFR-02, NFR-03, NFR-05, NFR-07 |
| Yêu cầu chức năng liên quan | FR-003, FR-004, FR-042 |

**Kịch bản chính**

1. Người dùng nhập email và mật khẩu rồi chọn Đăng nhập.
2. Hệ thống kiểm tra đầu vào và gửi yêu cầu xác thực qua HTTPS.
3. Hệ thống kiểm tra thông tin và trả JWT cùng danh tính tài khoản nếu hợp lệ.
4. Hệ thống lưu phiên trong vùng lưu trữ phù hợp, mở không gian tài khoản và tải dữ liệu theo HT-02.
5. Người dùng thực hiện chức năng trong phạm vi được cấp quyền.
6. Khi muốn kết thúc phiên, người dùng chọn Đăng xuất.
7. Hệ thống xác nhận ý định, xóa phiên tại thiết bị, đóng kho tài khoản và trở về truy cập; Use Case kết thúc.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Email sai định dạng hoặc trường rỗng: hiển thị lỗi và trở về bước 1, không gửi xác thực.
- 3a [bước 3] Sai email/mật khẩu: trả thông báo đăng nhập không thành công, không cấp JWT và không mở kho tài khoản khác.
- 3b [bước 3] Máy chủ không phản hồi: báo lỗi kết nối; người dùng thử lại hoặc chọn kho khách riêng.
- 4a [bước 4] Đồng bộ lỗi sau khi xác thực: giữ trạng thái phiên rõ ràng, báo chưa tải đủ; cho tải lại, không thay bằng dữ liệu của tài khoản trước.
- 5a [bước 5] JWT hết hạn/không hợp lệ: chặn thao tác máy chủ và yêu cầu đăng nhập lại; không báo thao tác tài chính đã lưu.
- 5b [bước 5] Một yêu cầu ngoài quyền bị từ chối: thông báo không truy cập được; đăng nhập hợp lệ không vượt quyền tài nguyên.
- 7a [bước 7] Người dùng hủy xác nhận đăng xuất trước xóa phiên: quay lại phiên hiện tại.
- 7b [bước 7] Không có mạng khi đăng xuất: vẫn xóa phiên tại máy; không hứa thu hồi ngay mọi JWT trên thiết bị khác.

### 4.2.4. UC-04 Lập và xác nhận hóa đơn

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-04 |
| Tên Use Case | Lập và xác nhận hóa đơn |
| Tóm tắt | Chủ hóa đơn nhập tay hoặc OCR, xác định phạm vi và phần hưởng rồi xác nhận chính thức; đây là điểm duy nhất phát sinh nghĩa vụ hóa đơn. |
| Tác nhân | Chủ hóa đơn ở chế độ khách hoặc tài khoản; thành viên nhóm hỗ trợ qua UC-11/UC-12. |
| Điều kiện tiên quyết | Kho khách mở hoặc phiên tài khoản hợp lệ; chủ có quyền với nhóm nếu chọn nhóm; hóa đơn mới hoặc bản chưa xác nhận thuộc chủ. |
| Kết quả | Thành công: hóa đơn Đã xác nhận, các dòng/phần hưởng và nghĩa vụ được lưu nguyên tử; khóa thay đổi tài chính. Nếu chưa đủ điều kiện: hóa đơn vẫn Chưa xác nhận, không phát sinh nợ. Hủy trước lưu không tạo dữ liệu; rời sau lưu không đảo commit. |
| Ràng buộc phi chức năng | NFR-02, NFR-03, NFR-04, NFR-05, NFR-07, NFR-08, NFR-09, NFR-10 |
| Yêu cầu chức năng liên quan | FR-005, FR-006, FR-007, FR-008, FR-009, FR-010, FR-011, FR-012, FR-013, FR-014, FR-015, FR-043 |

**Kịch bản chính**

1. Chủ hóa đơn chọn Thêm hóa đơn; hệ thống khởi tạo bản Chưa xác nhận và mặc định chủ là người ứng tiền.
2. Chủ nhập tên, ngày mua, nơi mua và chọn Cá nhân, Chia trực tiếp hoặc nhóm được phép.
3. Hệ thống kiểm tra thông tin và quyền phạm vi; chọn Cá nhân không yêu cầu nhóm hoặc tài khoản.
4. Chủ nhập từng dòng gồm tên, đơn giá, số lượng; có thể điều chỉnh phân loại do hệ thống gợi ý theo từ khóa.
5. Hệ thống tính thành tiền từng dòng và tổng, kiểm tra dữ liệu không âm, số lượng dương và tích là VND nguyên.
6. Chủ chọn người hưởng cho từng dòng; hệ thống có thể gợi ý từ lịch sử, nhưng chỉ áp dụng khi chủ chọn.
7. Hệ thống chia đều theo ID người hưởng ổn định, phân dư VND, hiển thị phần mỗi người và tổng để chủ rà soát.
8. Nếu cần thành viên tự khai, chủ thực hiện UC-10, thành viên thực hiện UC-11 và chủ xử lý UC-12 khi hóa đơn vẫn chưa xác nhận.
9. Hệ thống kiểm tra có ít nhất một dòng hàng, mọi dòng đã có phân bổ hợp lệ, không còn đề nghị chờ duyệt hoặc yêu cầu khai chưa xử lý và tổng phần hưởng bằng tổng hóa đơn.
10. Chủ xem lại các dòng, người hưởng, tổng và nghĩa vụ dự kiến, rồi chọn Xác nhận hóa đơn.
11. Hệ thống kiểm tra lại quyền, trạng thái và phiên bản; commit hóa đơn chính thức, phần hưởng đã duyệt và nghĩa vụ tài chính một lần.
12. Hệ thống hiển thị hóa đơn Đã xác nhận, khoản phải trả/nhận liên quan và phát thông báo phù hợp; Use Case hoàn thành.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Chia trực tiếp không có nhóm: tài khoản chọn người hưởng đã định danh; khách dùng nhãn cục bộ ổn định, chỉ nhận kết quả chia tại thiết bị, không phát sinh yêu cầu máy chủ cho người khác.
- 3a [bước 3] Chủ chọn nhóm ngoài quyền hoặc khách chọn nhóm: chặn, yêu cầu chọn lại/đăng nhập, không tự tải kho khách lên máy chủ.
- 4a [bước 4] Chủ chọn quét: thực hiện HT-01, nhận bản dữ liệu OCR để rà/sửa rồi tiếp tục bước 5; OCR không tự xác nhận.
- 4b [bước 4] Không có từ khóa phân loại phù hợp: giữ Chưa phân loại và cho chọn tay; không bịa nhãn.
- 5a [bước 5] Tên rỗng, số lượng không dương, giá âm, tràn miền số hoặc tích lẻ VND: chỉ rõ dòng lỗi, chưa cho bước 9; chủ sửa về bước 4.
- 5b [bước 5] Tổng dòng khác tổng in trên ảnh: hiển thị chênh lệch, chủ kiểm tra và sửa dòng; không tự thêm dòng điều chỉnh hay giảm giá phức tạp.
- 6a [bước 6] Không có lịch sử hoặc người gợi ý ngoài phạm vi: không dùng gợi ý; chủ chọn thủ công. Thay phạm vi trước xác nhận buộc kiểm tra và gán lại người hưởng không còn hợp lệ.
- 7a [bước 7] Dòng có một người hưởng là chủ: vẫn ghi chi tiêu của chủ nhưng không tạo khoản tự nợ. Chủ có thể hoàn tất hóa đơn cá nhân ngay.
- 8a [bước 8] Chủ nhớ đủ phần sử dụng: tự gán và bỏ qua các UC khai/duyệt; không bắt buộc gửi nhóm.
- 8b [bước 8] Có người chưa phản hồi: tạm dừng xác nhận, giữ Chưa xác nhận; chủ tiếp tục đợi hoặc đóng yêu cầu khai và tự gán đủ sau rà soát. Không biến im lặng thành phần đã duyệt.
- 9a [bước 9] Hóa đơn rỗng, còn đề nghị chờ hoặc dòng chưa gán: hiển thị danh sách cần xử lý và quay về bước 4/6/8; không tạo nghĩa vụ.
- 10a [bước 10] Chủ hủy trước commit xác nhận: giữ bản đã lưu ở trạng thái chưa xác nhận hoặc bỏ phần chưa lưu theo lựa chọn; không có nợ chính thức. Quản lý Thùng rác/khôi phục nằm ngoài MVP.
- 11a [bước 11] Phiên bản đã đổi hoặc hóa đơn đã xác nhận từ nơi khác: tải trạng thái mới; không ghi đè phân bổ và không tạo nợ lại.
- 11b [bước 11] Lỗi lưu: rollback toàn bộ phần tài chính. Timeout sau gửi thì tra lại theo ID yêu cầu/hóa đơn trước thử; không kết luận thất bại đồng nghĩa chưa lưu.
- 12a [bước 12] Khách xác nhận tại máy: chỉ lưu hóa đơn và kết quả chia cục bộ; nhóm, đối soát trực tuyến và thông báo tới tài khoản khác không được kích hoạt.
- 12b [bước 12] Chủ muốn sửa sau xác nhận: hệ thống từ chối thay đổi tài chính; hoàn tiền, điều chỉnh và đổi người ứng ngoài MVP.

### 4.2.5. UC-05 Xem kho và chi tiết hóa đơn

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-05 |
| Tên Use Case | Xem kho và chi tiết hóa đơn |
| Tóm tắt | Người dùng xem hóa đơn theo quyền, lọc danh sách và mở dữ liệu nguồn mà không thay đổi nghĩa vụ. |
| Tác nhân | Khách; Người có tài khoản; Chủ hóa đơn; Thành viên có quyền xem. |
| Điều kiện tiên quyết | Có kho khách hoặc phiên tài khoản; đối tượng yêu cầu thuộc phạm vi được phép đọc. |
| Kết quả | Danh sách/chi tiết và nguồn phân bổ được hiển thị đúng; không thay trạng thái hóa đơn hoặc tiền. Truy cập bị từ chối không tiết lộ dữ liệu ngoài quyền. |
| Ràng buộc phi chức năng | NFR-02, NFR-03, NFR-07, NFR-09 |
| Yêu cầu chức năng liên quan | FR-016, FR-017, FR-015, FR-042 |

**Kịch bản chính**

1. Người dùng mở kho hóa đơn cá nhân hoặc nhóm đang tham gia.
2. Hệ thống xác định kho/quyền hiện hành và tải danh sách có ngày, tên, tổng và trạng thái.
3. Người dùng chọn bộ lọc thời gian, nhóm/người hoặc trạng thái thanh toán và áp dụng.
4. Hệ thống lọc trên tập dữ liệu được phép, hiển thị kết quả và điều kiện đang áp dụng.
5. Người dùng mở một hóa đơn.
6. Hệ thống kiểm tra quyền lại, hiển thị dòng hàng, người ứng, phần hưởng, phân loại, trạng thái và nguồn công nợ phù hợp.
7. Người dùng xem chi tiết hoặc chia sẻ bản đã chốt trong phạm vi quyền hiện có; Use Case kết thúc khi rời chi tiết.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Kho trống: hiển thị trạng thái rỗng và điểm vào tạo hóa đơn theo UC-04.
- 3a [bước 3] Người dùng đặt lại bộ lọc: bỏ điều kiện và tải lại danh sách trong quyền.
- 4a [bước 4] Không có kết quả hoặc khoảng ngày sai: hiển thị rỗng hoặc lỗi điều kiện; không đổi dữ liệu gốc.
- 5a [bước 5] Hóa đơn đã mất quyền/không tồn tại: từ chối mở và làm mới danh sách.
- 6a [bước 6] Ảnh gốc không có trên thiết bị: vẫn hiển thị dữ liệu cấu trúc được đồng bộ; không giả ảnh đã sao lưu máy chủ.
- 6b [bước 6] Người xem không phải chủ: không cho sửa, duyệt hoặc xác nhận; chủ cũng không sửa phần tài chính của hóa đơn đã xác nhận.
- 6c [bước 6] Hóa đơn chưa xác nhận: chủ tiếp tục UC-04; thành viên chỉ thao tác khai phần nếu có yêu cầu hiệu lực.
- 7a [bước 7] Chia sẻ bản Đã xác nhận: chỉ mở chế độ xem theo quyền hiện có, không tạo public link cấp quyền và không mở lại nhận phần.
- 7b [bước 7] Người dùng rời màn sau lần lưu trước: không xem hành động rời là hủy hóa đơn đã commit.

### 4.2.6. UC-06 Tra cứu và đối chiếu lịch sử mua sắm

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-06 |
| Tên Use Case | Tra cứu và đối chiếu lịch sử mua sắm |
| Tóm tắt | Người dùng tìm mặt hàng bằng tên gần đúng, kết hợp bộ lọc và đối chiếu lần mua/đơn giá qua hóa đơn nguồn. |
| Tác nhân | Khách; Người có tài khoản. |
| Điều kiện tiên quyết | Kho được mở; có quyền với lịch sử cần tìm. Chỉ dùng dữ liệu hóa đơn đã xác nhận trong phạm vi đó. |
| Kết quả | Kết quả có thứ tự, lịch sử và nguồn được hiển thị; không tự gộp mặt hàng, sửa hóa đơn hoặc tiết lộ kho khác. |
| Ràng buộc phi chức năng | NFR-02, NFR-03, NFR-08, NFR-10 |
| Yêu cầu chức năng liên quan | FR-018, FR-019, FR-020, FR-044, FR-042 |

**Kịch bản chính**

1. Người dùng mở Tra cứu và nhập tên mặt hàng.
2. Hệ thống chuẩn hóa hoa/thường, dấu tiếng Việt và khoảng trắng, giữ tên gốc để hiển thị.
3. Người dùng chọn thời gian, nơi mua, phân loại và khoảng đơn giá nếu cần rồi áp dụng.
4. Hệ thống kiểm tra điều kiện, tìm trong dữ liệu được xem, khớp gần đúng và xếp theo độ tương đồng; hòa điểm dùng ngày mua mới hơn rồi ID ổn định.
5. Hệ thống hiển thị kết quả cùng tên gốc, nơi/ngày mua, đơn giá, số lượng/đơn vị và hóa đơn nguồn.
6. Người dùng chọn mặt hàng để xem lịch sử mua và lần gần nhất.
7. Hệ thống hiển thị các dòng nguồn theo ngày, phân biệt đơn vị, nơi mua và không khẳng định hai tên gần giống là cùng sản phẩm.
8. Người dùng mở hóa đơn nguồn; hệ thống kiểm tra lại quyền và thực hiện phần xem của UC-05, hoàn thành Use Case.

**Kịch bản phụ và ngoại lệ**

- 1a [bước 1] Chưa nhập từ khóa: có thể hiển thị gợi ý mặt hàng thường mua trong kho; nếu không đủ lịch sử thì không gợi ý.
- 3a [bước 3] Khoảng ngày/giá không hợp lệ hoặc giá dưới lớn hơn giá trên: báo lỗi điều kiện, chưa thực hiện tìm và giữ dữ liệu để sửa.
- 3b [bước 3] Người dùng xóa bộ lọc: thực hiện lại tìm trên cùng quyền, không dùng bộ lọc hóa đơn thay bốn bộ lọc mặt hàng.
- 4a [bước 4] Không có kết quả: hiển thị rỗng và gợi ý sửa từ khóa/giảm điều kiện; không gửi truy vấn cho LLM hoặc AI đám mây.
- 4b [bước 4] Không có khớp chính xác nhưng có tên gần: hiển thị tên thật và thứ tự; không sửa tên nguồn cho giống từ khóa.
- 4c [bước 4] Mất mạng: khách tìm tại máy; tài khoản chỉ xem dữ liệu đã tải còn phù hợp, báo chưa làm mới, không khẳng định lịch sử là mới nhất.
- 7a [bước 7] Các dòng khác đơn vị/nơi mua: trình bày riêng, không so giá thẳng khi thiếu cơ sở quy đổi.
- 8a [bước 8] Nguồn đã mất quyền: không mở hóa đơn; cập nhật kết quả tương ứng, không dùng cache vượt quyền.

### 4.2.7. UC-07 Xem thống kê chi tiêu

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-07 |
| Tên Use Case | Xem thống kê chi tiêu |
| Tóm tắt | Người dùng xem tổng phần đã sử dụng theo tháng và phân loại, tách biệt tiền đã ứng và tiền trả nợ. |
| Tác nhân | Khách; Người có tài khoản. |
| Điều kiện tiên quyết | Kho người dùng được mở; hóa đơn xác nhận có ngày mua và phân loại/phần hưởng hợp lệ. |
| Kết quả | Tổng chi tiêu và phân rã có thể đối chiếu về dòng nguồn; không tính hóa đơn chưa xác nhận hoặc cộng lại khoản chuyển tiền. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-08, NFR-09 |
| Yêu cầu chức năng liên quan | FR-021, FR-020 |

**Kịch bản chính**

1. Người dùng mở Thống kê và chọn tháng muốn xem.
2. Hệ thống lấy các phần hưởng của người dùng trong hóa đơn đã xác nhận có ngày mua trong kỳ.
3. Hệ thống cộng phần hưởng theo phân loại, đưa mục chưa có phân loại vào nhóm Chưa phân loại.
4. Hệ thống hiển thị tổng tháng, tổng từng phân loại và cơ sở tính theo phần sử dụng.
5. Người dùng chọn một phân loại hoặc khoản chi để đối chiếu.
6. Hệ thống hiển thị danh sách dòng/hóa đơn nguồn theo quyền; tổng danh sách khớp tổng đã chọn, hoàn thành Use Case.

**Kịch bản phụ và ngoại lệ**

- 1a [bước 1] Người dùng đổi tháng: tính lại trên kỳ mới, không cộng dồn nhầm vào kỳ cũ.
- 2a [bước 2] Không có chi tiêu trong kỳ: hiển thị 0đ và trạng thái rỗng, không báo lỗi dữ liệu.
- 2b [bước 2] Chỉ có hóa đơn chưa xác nhận: không tính các phần đang khai/chờ duyệt.
- 3a [bước 3] Người dùng ứng 360.000đ nhưng dùng 90.000đ: chỉ tính 90.000đ vào chi tiêu; 270.000đ được nhận là công nợ, không phải thu nhập/chi tiêu mới.
- 3b [bước 3] Một khoản trả nợ đã nhận: không cộng vào chi tiêu lần nữa; việc trả nợ không thay phần hưởng gốc.
- 6a [bước 6] Nguồn không còn quyền hoặc dữ liệu vừa thay đổi: làm mới tổng và danh sách, không hiển thị nguồn ngoài quyền.
- 6b [bước 6] Không làm mới được qua mạng: báo dữ liệu chưa cập nhật; không gắn nhãn số liệu thời gian thực.

### 4.2.8. UC-08 Tạo và xem thông tin nhóm

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-08 |
| Tên Use Case | Tạo và xem thông tin nhóm |
| Tóm tắt | Tài khoản tạo nhóm cho một bối cảnh chung, trở thành chủ và quản lý tên/mô tả tối thiểu. |
| Tác nhân | Người có tài khoản; Chủ nhóm. |
| Điều kiện tiên quyết | Phiên hợp lệ và có mạng; tạo nhóm không đòi hỏi đã có hóa đơn. |
| Kết quả | Thành công: một nhóm và tư cách chủ được tạo cùng lúc; chủ có thể mời thành viên. Hủy trước gửi không tạo nhóm; nhóm đã tạo không bị xóa khi rời màn. |
| Ràng buộc phi chức năng | NFR-01, NFR-02, NFR-05, NFR-09 |
| Yêu cầu chức năng liên quan | FR-022, FR-023, FR-042 |

**Kịch bản chính**

1. Người dùng mở Nhóm và chọn Tạo nhóm.
2. Hệ thống hiển thị form tên nhóm và mô tả.
3. Người dùng nhập thông tin và chọn tạo.
4. Hệ thống kiểm tra tên bắt buộc, quyền tài khoản và định danh yêu cầu.
5. Hệ thống commit nhóm cùng tư cách chủ của người tạo.
6. Hệ thống mở thông tin nhóm mới và hiển thị người dùng là chủ.
7. Chủ chọn mời thành viên qua UC-09 hoặc trở về danh sách; Use Case hoàn thành.

**Kịch bản phụ và ngoại lệ**

- 3a [bước 3] Hủy trước gửi: đóng form và không tạo nhóm.
- 4a [bước 4] Tên rỗng/toàn khoảng trắng: báo lỗi, giữ mô tả và trở về bước 3.
- 4b [bước 4] Khách hoặc phiên hết hạn: yêu cầu đăng nhập, không tự đưa dữ liệu khách vào nhóm.
- 5a [bước 5] Mất mạng/timeout sau gửi: tra lại theo ID yêu cầu trước khi thử; không tạo nhóm trùng do nhấn lặp.
- 6a [bước 6] Mở nhóm đã có từ danh sách: kiểm tra tư cách thành viên trước khi hiển thị tên, mô tả, danh sách và vai trò.
- 6b [bước 6] Chủ sửa tên/mô tả: kiểm tra vai trò và phiên bản, lưu rồi hiển thị lại; thành viên thường bị từ chối sửa.
- 7a [bước 7] Người dùng rời sau khi tạo: nhóm vẫn tồn tại. Lưu trữ, xóa nhóm, bàn giao chủ và rời nhóm thuộc phạm vi phát triển sau.

### 4.2.9. UC-09 Mời và tiếp nhận thành viên nhóm

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-09 |
| Tên Use Case | Mời và tiếp nhận thành viên nhóm |
| Tóm tắt | Chủ nhóm mời một tài khoản bằng email; người được mời quyết định tham gia theo chính sách thiết kế MVP. |
| Tác nhân | Chủ nhóm; Người được mời có tài khoản; Thành viên xem danh sách. |
| Điều kiện tiên quyết | Nhóm tồn tại; chủ có phiên hợp lệ; người nhận lời mời có email tài khoản xác định. Chính sách lời mời được nêu tại mục thiết kế MVP. |
| Kết quả | Lời mời hợp lệ được lưu; chỉ khi đúng người nhận chấp nhận mới tạo tư cách thành viên. Từ chối/hủy trước gửi không thêm người. Không làm thay đổi nghĩa vụ cũ. |
| Ràng buộc phi chức năng | NFR-01, NFR-02, NFR-05, NFR-11 |
| Yêu cầu chức năng liên quan | FR-023, FR-040, FR-042 |

**Kịch bản chính**

1. Chủ mở danh sách thành viên và chọn Mời thành viên.
2. Hệ thống kiểm tra quyền chủ, hiển thị nhóm và trường email.
3. Chủ nhập email rồi chọn gửi lời mời.
4. Hệ thống kiểm tra định dạng, tài khoản đích và tình trạng thành viên/lời mời hiện có.
5. Hệ thống lưu lời mời Chờ phản hồi, tạo thông báo cho đúng tài khoản; người đó chưa là thành viên.
6. Người được mời mở thông báo và xem nhóm/người mời rồi chọn chấp nhận.
7. Hệ thống kiểm tra danh tính người nhận, lời mời còn hiệu lực và nhóm còn tồn tại; commit tư cách thành viên một lần.
8. Hệ thống cập nhật danh sách/role và thông báo kết quả cho các bên, kết thúc Use Case.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Thành viên thường chỉ mở danh sách: được xem trong nhóm nhưng không có quyền gửi lời mời hoặc sửa vai trò.
- 3a [bước 3] Chủ hủy trước gửi: không có lời mời mới. Rời màn sau bước 5 giữ lời mời đã lưu.
- 4a [bước 4] Email sai/không có tài khoản hợp lệ: báo không gửi được, không tự đăng ký tài khoản hoặc gửi quyền qua public link.
- 4b [bước 4] Người nhận đã là thành viên: hiển thị trạng thái hiện tại, không thêm lần nữa.
- 4c [bước 4] Đã có lời mời đang chờ: trả lại lời mời hiện có, không tạo thêm do retry.
- 6a [bước 6] Người được mời từ chối: lưu Đã từ chối và không tạo tư cách thành viên; không xóa dữ liệu nhóm.
- 7a [bước 7] Sai tài khoản nhận, lời mời đã xử lý hoặc nhóm không còn khả dụng: không cấp quyền; làm mới trạng thái hiện hành.
- 7b [bước 7] Hai thiết bị chấp nhận đồng thời: chỉ một tư cách thành viên được tạo, lần gửi lại nhận cùng kết quả.
- 8a [bước 8] FCM lỗi: lời mời/tư cách thành viên vẫn theo dữ liệu đã commit; người nhận tải lại thông báo để kiểm tra.

### 4.2.10. UC-10 Yêu cầu nhóm khai phần sử dụng

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-10 |
| Tên Use Case | Yêu cầu nhóm khai phần sử dụng |
| Tóm tắt | Chủ hóa đơn chưa xác nhận gửi các dòng hàng tới nhóm để thu thập đề nghị phần sử dụng trước khi chốt. |
| Tác nhân | Chủ hóa đơn là thành viên nhóm. |
| Điều kiện tiên quyết | Hóa đơn thuộc chủ, Chưa xác nhận và liên kết đúng nhóm; có ít nhất một dòng hợp lệ; chủ có quyền nhóm. |
| Kết quả | Yêu cầu khai phần gắn đúng hóa đơn/phiên bản và các thành viên được tạo; hóa đơn vẫn chưa xác nhận, chưa phát sinh nghĩa vụ. Bản đã xác nhận chỉ có thể chia sẻ xem. |
| Ràng buộc phi chức năng | NFR-02, NFR-05, NFR-09, NFR-11 |
| Yêu cầu chức năng liên quan | FR-024, FR-015, FR-040 |

**Kịch bản chính**

1. Chủ mở hóa đơn đang soạn và chọn yêu cầu nhóm khai phần sử dụng.
2. Hệ thống kiểm tra chủ, nhóm, trạng thái và phiên bản, hiển thị các dòng sẽ gửi cùng thành viên liên quan.
3. Chủ rà soát và chọn gửi yêu cầu.
4. Hệ thống lưu yêu cầu khai phần còn hiệu lực, đưa hóa đơn vào giai đoạn Thu thập phần hưởng thuộc trạng thái Chưa xác nhận.
5. Hệ thống tạo thông báo để thành viên thực hiện UC-11; không ghi nợ từ lời mời khai.
6. Hệ thống hiển thị tình trạng phản hồi để chủ chờ hoặc thực hiện UC-12; Use Case hoàn thành việc gửi.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Hóa đơn đã xác nhận: không cho khai phần mới; chỉ cho chia sẻ xem qua UC-05, giữ nguyên phân bổ và nợ.
- 2b [bước 2] Người gửi không phải chủ hoặc không còn quyền nhóm: từ chối, không tiết lộ dữ liệu cho người nhận mới.
- 2c [bước 2] Chủ đổi nhóm trong bản đang soạn: kiểm tra lại người hưởng/yêu cầu cũ; yêu cầu khai cũ không được tiếp tục áp dụng cho phiên bản mới.
- 3a [bước 3] Chủ hủy trước lưu: không có yêu cầu hoặc thông báo mới.
- 4a [bước 4] Yêu cầu giống đã tồn tại cho phiên bản này: trả trạng thái hiện có, không gửi trùng do double tap.
- 4b [bước 4] Hóa đơn bị thay đổi đồng thời: chặn gửi, tải bản mới để chủ rà soát lại.
- 5a [bước 5] Thông báo đẩy không đến: yêu cầu vẫn tồn tại, thành viên có quyền xem trong ứng dụng; không tự đánh thành viên đã phản hồi.
- 6a [bước 6] Chủ không cần thu thập nữa: đóng yêu cầu còn mở, xử lý mọi đề nghị đã gửi và tự gán đủ tại UC-04; thành viên gửi muộn bị từ chối.

### 4.2.11. UC-11 Gửi đề nghị phần thụ hưởng

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-11 |
| Tên Use Case | Gửi đề nghị phần thụ hưởng |
| Tóm tắt | Thành viên khai những dòng mình sử dụng và gửi chủ hóa đơn duyệt, chưa làm phát sinh nợ. |
| Tác nhân | Thành viên nhóm nhận yêu cầu khai phần. |
| Điều kiện tiên quyết | Phiên hợp lệ, có quyền với nhóm/yêu cầu; hóa đơn chưa xác nhận và yêu cầu còn mở. |
| Kết quả | Thành công: đề nghị Chờ duyệt được lưu theo người gửi và phiên bản hóa đơn. Hóa đơn/nghĩa vụ chính thức chưa đổi. Từ chối quyền hoặc hủy trước gửi không tạo đề nghị. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-05, NFR-09 |
| Yêu cầu chức năng liên quan | FR-025, FR-040, FR-042 |

**Kịch bản chính**

1. Thành viên mở yêu cầu từ nhóm hoặc thông báo.
2. Hệ thống kiểm tra quyền, trạng thái, phiên bản và hiển thị các dòng cho phép khai.
3. Thành viên chọn các dòng đã sử dụng và xem phần dự kiến theo tập người hưởng hiện tại.
4. Hệ thống hiển thị lựa chọn, số tiền dự kiến và thông báo cần chủ duyệt, chưa là khoản nợ chính thức.
5. Thành viên rà soát và chọn gửi đề nghị.
6. Hệ thống kiểm tra lại hiệu lực và lưu đề nghị Chờ duyệt một lần.
7. Hệ thống thông báo chủ và hiển thị Đã gửi, chờ duyệt cho thành viên; Use Case kết thúc.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Hóa đơn đã xác nhận/yêu cầu đã đóng: không nhận khai mới, hiển thị trạng thái hiện tại.
- 2b [bước 2] Người dùng không thuộc nhóm/người nhận yêu cầu: từ chối, không cho khai thay thành viên khác.
- 3a [bước 3] Thành viên không dùng dòng nào: cho gửi phản hồi Không sử dụng để chủ biết đã phản hồi; không tạo phần hưởng bằng tiền.
- 4a [bước 4] Người hưởng khác thay đổi làm phần dự kiến đổi: tính lại và nhắc đây là dự kiến; không dùng số cũ như cam kết tài chính.
- 5a [bước 5] Hủy trước gửi: bỏ lựa chọn chưa lưu, yêu cầu vẫn mở và không có đề nghị mới.
- 6a [bước 6] Dòng bị sửa hoặc phiên bản cũ: không áp đề nghị lên bản mới, yêu cầu tải và chọn lại.
- 6b [bước 6] Đã có đề nghị chờ duyệt của lần gửi này: trả đúng đề nghị đó; sửa đề nghị đã gửi phải quay về chủ xử lý, không âm thầm ghi đè.
- 6c [bước 6] Timeout sau gửi: truy vấn lại đề nghị theo định danh yêu cầu trước retry; không gửi hai phần.

### 4.2.12. UC-12 Duyệt đề nghị thụ hưởng

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-12 |
| Tên Use Case | Duyệt đề nghị thụ hưởng |
| Tóm tắt | Chủ kiểm tra đề nghị của thành viên, chấp nhận hoặc từ chối rồi tính lại phân bổ trước khi xác nhận hóa đơn. |
| Tác nhân | Chủ hóa đơn. |
| Điều kiện tiên quyết | Hóa đơn Chưa xác nhận thuộc chủ; có đề nghị Chờ duyệt tương ứng phiên bản còn hiệu lực. |
| Kết quả | Đề nghị được chuyển Đã duyệt hoặc Từ chối có dấu vết; nếu duyệt, phần hưởng tạm được tính lại đúng tổng. Chưa phát sinh nghĩa vụ cho tới UC-04 xác nhận. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-05, NFR-09, NFR-11 |
| Yêu cầu chức năng liên quan | FR-026, FR-012, FR-014, FR-043 |

**Kịch bản chính**

1. Chủ mở danh sách đề nghị của hóa đơn.
2. Hệ thống kiểm tra quyền và hiển thị người gửi, dòng đã chọn, thời điểm và tình trạng phản hồi.
3. Chủ chọn một đề nghị để đối chiếu với dữ liệu dòng và phần đã gán.
4. Hệ thống hiển thị phân bổ dự kiến sau duyệt và các thay đổi đối với người hưởng cùng dòng.
5. Chủ chọn duyệt sau khi rà soát.
6. Hệ thống kiểm tra lại phiên bản/trạng thái, lưu kết quả duyệt và cập nhật tập người hưởng một lần.
7. Hệ thống chia lại theo BR-02, giữ tổng từng dòng, hiển thị đề nghị Đã duyệt và các phản hồi còn thiếu.
8. Chủ tiếp tục xử lý đề nghị khác hoặc trở về UC-04 để xác nhận khi đủ điều kiện; hệ thống thông báo kết quả, kết thúc Use Case.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Người xem không phải chủ: không cho duyệt dù là chủ nhóm; quyền quản lý nhóm không thay quyền chủ hóa đơn.
- 3a [bước 3] Chủ thấy đề nghị sai: chọn từ chối và ghi lý do ngắn; hệ thống kiểm tra phiên bản rồi lưu Từ chối, không thêm người hưởng, chuyển bước 8.
- 4a [bước 4] Cùng người đã được gán trên dòng: không thêm trùng ID hoặc chia thành hai phần cho một người; đối chiếu tập người hưởng.
- 5a [bước 5] Chủ hủy trước lưu quyết định: đề nghị vẫn Chờ duyệt; không thay phần hưởng.
- 6a [bước 6] Hóa đơn đã xác nhận hoặc đề nghị đã xử lý: từ chối thay đổi, tải trạng thái hiện tại.
- 6b [bước 6] Người khác/thiết bị khác đã sửa phiên bản: không ghi đè; hiển thị thay đổi để chủ xem lại từ bước 3.
- 6c [bước 6] Lỗi lưu/timeout: rollback nếu chưa commit; tra lại kết quả nếu chưa rõ, không áp người hưởng hoặc chia tiền hai lần.
- 7a [bước 7] Còn người chưa phản hồi/đề nghị chờ: hóa đơn vẫn chưa xác nhận; chủ xử lý hết hoặc đóng yêu cầu và tự gán tại UC-04, không tính nợ từ phần đang chờ.
- 8a [bước 8] Chủ rời màn sau duyệt: quyết định đã lưu giữ nguyên; rời màn không hủy kết quả duyệt.

### 4.2.13. UC-13 Xem công nợ và nguồn nghĩa vụ

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-13 |
| Tên Use Case | Xem công nợ và nguồn nghĩa vụ |
| Tóm tắt | Người liên quan xem phải trả/được nhận còn lại, các nguồn tạo số dư và trạng thái đối soát. |
| Tác nhân | Người phải trả; Người được nhận; Chủ nhóm trong phạm vi nhóm. |
| Điều kiện tiên quyết | Đã đăng nhập; có quyền xem nghĩa vụ được yêu cầu; dữ liệu nguồn đã xác nhận. |
| Kết quả | Số dư còn lại và nguồn được hiển thị nhất quán; không tạo đợt, báo chuyển hoặc ghi nhận nhận tiền chỉ vì mở màn. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-05, NFR-08, NFR-09 |
| Yêu cầu chức năng liên quan | FR-027, FR-028, FR-042 |

**Kịch bản chính**

1. Người dùng mở Công nợ và chọn cá nhân, cặp hoặc nhóm được phép.
2. Hệ thống kiểm tra quyền và lấy nghĩa vụ từ hóa đơn xác nhận, các bù trừ đã phát hành và sự kiện nhận đủ đã lưu.
3. Hệ thống xác định nghĩa vụ ròng và số dư còn lại theo từng nguồn/phạm vi, không trừ khoản chỉ mới báo chuyển; phần triệt tiêu do bù trừ không được ghi thành tiền đã thực nhận.
4. Hệ thống hiển thị Cần trả, Cần nhận, khoản đang chờ, cần đối chiếu và đã nhận đủ, kèm tổng.
5. Người dùng mở một khoản để xem hóa đơn nguồn, phần hưởng và khoản nhận đã khấu trừ.
6. Hệ thống kiểm tra quyền nguồn, hiển thị dữ liệu đối chiếu và đợt đang giữ chỗ nếu có.
7. Người dùng chọn xem khoản thanh toán hoặc lập tất toán theo UC-14; Use Case xem kết thúc.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Nguồn chưa xác nhận hoặc phần khai chưa duyệt: không đưa vào công nợ chính thức.
- 3a [bước 3] Chi đã trả 90.000đ và An xác nhận: với hóa đơn 360.000đ, hiển thị An +180.000đ, Bình −180.000đ, Chi 0đ; không dùng lại nợ Chi 90.000đ.
- 3b [bước 3] Chỉ có báo chuyển: giữ số dư còn lại, trình bày Chờ xác nhận, không đồng nhất với đã thanh toán.
- 3c [bước 3] Nguồn đang trong đợt đã phát hành: hiển thị khoản của đợt và dấu vết bù trừ, không tạo yêu cầu đòi trùng từ khoản nguồn ban đầu.
- 4a [bước 4] Không có nợ hoặc người dùng ròng bằng 0: hiển thị 0đ; không tạo khoản tự trả hoặc chuyển 0đ.
- 6a [bước 6] Người dùng không còn quyền với nguồn: không mở dữ liệu chi tiết; tải lại phạm vi được phép.
- 6b [bước 6] Không thể tải số dư mới: báo chưa làm mới và vô hiệu hành động tài chính cần phiên bản mới, không coi cache là căn cứ phát hành.

### 4.2.14. UC-14 Lập và phát hành phương án tất toán

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-14 |
| Tên Use Case | Lập và phát hành phương án tất toán |
| Tóm tắt | Người có quyền chọn nguồn còn nghĩa vụ, xem phương án theo cặp/nhóm rồi phát hành các khoản cần chuyển ngoài ExMa. |
| Tác nhân | Chủ nhóm đối với nhóm; Một bên liên quan đối với cặp; Các bên trả/nhận xem phương án. |
| Điều kiện tiên quyết | Phiên hợp lệ; nguồn xác nhận thuộc quyền và còn nghĩa vụ. Chính sách thiết kế MVP: chủ nhóm phát hành nhóm, một bên liên quan phát hành cặp; không yêu cầu mọi bên đồng ý trước. |
| Kết quả | Thành công: đợt được phát hành, nguồn/phiên bản được giữ chỗ một lần, dấu vết bù trừ được lưu; nếu còn khoản chuyển thì tạo Chưa báo chuyển, nếu nghĩa vụ ròng triệt tiêu thì hoàn tất do bù trừ. Không tạo sự kiện chuyển/nhận tiền giả. Xem trước/hủy trước phát hành không giữ chỗ hoặc khấu trừ tiền. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-05, NFR-08, NFR-09 |
| Yêu cầu chức năng liên quan | FR-027, FR-029, FR-030, FR-031, FR-032, FR-043 |

**Kịch bản chính**

1. Người dùng chọn tất toán theo hóa đơn/cặp hoặc nhóm.
2. Hệ thống kiểm tra quyền và liệt kê nguồn xác nhận còn nghĩa vụ, chưa bị giữ chỗ trong đợt hiệu lực khác.
3. Người dùng chọn nguồn, kiểm tra phạm vi và yêu cầu tính phương án.
4. Hệ thống lấy số dư còn lại sau các khoản đã được nhận đủ, gồm số dư ứng trừ phần dùng, cộng đã trả và trừ đã nhận theo sổ nguồn.
5. Với nhóm, hệ thống bù trừ toàn phạm vi nguồn chọn và ghép bên số dư âm với bên số dư dương để giảm lần chuyển, giữ tổng số dư bằng 0.
6. Hệ thống hiển thị xem trước: nguồn, tổng giá trị hóa đơn riêng với tổng cần chuyển, bên trả/nhận, số tiền, quyền phát hành và trạng thái chưa có tiền chuyển.
7. Người dùng có quyền chọn phát hành phương án sau rà soát.
8. Hệ thống kiểm tra lại quyền, phiên bản, nghĩa vụ còn lại và giữ chỗ nguồn; commit đợt, khoản chuyển và liên kết sổ nguồn trong một giao dịch.
9. Hệ thống thông báo các bên, mở đợt với tiến độ nhận đủ 0/n nếu còn khoản chuyển; nếu chỉ bù trừ và không còn khoản chuyển, ghi Hoàn tất do bù trừ. Các bên có khoản tiếp tục UC-16–UC-18, kết thúc Use Case lập đợt.

**Kịch bản phụ và ngoại lệ**

- 1a [bước 1] Theo cặp: chỉ chọn nghĩa vụ còn lại giữa hai bên, không thay đối tác ngoài cặp; một bên liên quan được phát hành theo chính sách thiết kế MVP đã xác nhận sử dụng.
- 2a [bước 2] Thành viên thường yêu cầu phát hành nhóm: không cho phép; vẫn xem được các khoản của mình và nguồn được cấp quyền.
- 2b [bước 2] Nguồn chưa xác nhận, ngoài quyền, khác nhóm hoặc đã giữ chỗ: loại khỏi lựa chọn và giải thích; có đợt hiệu lực thì dẫn tới đợt đó.
- 3a [bước 3] Không chọn nguồn: không tính hoặc phát hành, yêu cầu chọn ít nhất một nguồn hợp lệ.
- 4a [bước 4] Chi đã được An xác nhận nhận 90.000đ: tính trên An +180.000đ/Bình −180.000đ/Chi 0đ, không tái tạo khoản Chi trả.
- 5a [bước 5] Số dư mọi bên bằng 0 nhưng còn nợ chéo nguồn: hiển thị không cần chuyển; người có quyền vẫn có thể phát hành để commit dấu vết bù trừ và hoàn tất, không tạo khoản 0đ hay sự kiện nhận tiền giả. Nếu nguồn thực sự đã hết nghĩa vụ trước đó thì không lập đợt mới.
- 5b [bước 5] Bộ tính không bảo toàn số dư hoặc làm tăng số khoản so với danh sách nợ còn lại: không phát hành kết quả lỗi; giữ dữ liệu và báo tính thất bại.
- 6a [bước 6] Người dùng hủy xem trước: không có đợt mới, nguồn vẫn chưa bị giữ chỗ; khoản đã nhận trong các nghiệp vụ khác không bị hoàn tác.
- 8a [bước 8] Số dư/nguồn đã thay đổi: từ chối phát hành theo bản cũ, tải lại và yêu cầu xem trước từ bước 3.
- 8b [bước 8] Gửi lặp hoặc hai người cùng chọn nguồn: ràng buộc giữ chỗ chỉ cho một đợt; trả đợt đã tạo hoặc xung đột, không nhân đôi nghĩa vụ.
- 8c [bước 8] Lỗi commit/timeout: không lưu đợt dở dang; kết quả chưa rõ thì truy vấn theo ID yêu cầu trước retry.
- 9a [bước 9] Người dùng rời sau phát hành: đợt đã lưu vẫn hiệu lực; hủy/tái phân bổ đợt sau phát hành nằm ngoài MVP, không dùng rời màn để nhả nguồn.

### 4.2.15. UC-15 Quản lý thông tin nhận tiền

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-15 |
| Tên Use Case | Quản lý thông tin nhận tiền |
| Tóm tắt | Người dùng lưu ngân hàng, tài khoản và QR của chính mình để bên có khoản phải trả tra cứu theo quyền. |
| Tác nhân | Chủ thông tin nhận tiền. |
| Điều kiện tiên quyết | Đã đăng nhập; đang sửa tài nguyên nhận tiền thuộc chính tài khoản đó. |
| Kết quả | Thông tin hợp lệ được lưu đúng chủ và có thể dùng cho khoản liên quan. Không tạo giao dịch ngân hàng, không kiểm chứng QR mẫu là tài khoản thật. |
| Ràng buộc phi chức năng | NFR-01, NFR-02, NFR-03, NFR-05, NFR-09 |
| Yêu cầu chức năng liên quan | FR-033, FR-042 |

**Kịch bản chính**

1. Người dùng mở Thông tin nhận tiền của mình.
2. Hệ thống kiểm tra chủ dữ liệu, tải ngân hàng, tên chủ tài khoản, số tài khoản và QR đã lưu nếu có.
3. Người dùng nhập/sửa ngân hàng, tên và số tài khoản; có thể chọn ảnh QR từ thiết bị.
4. Hệ thống kiểm tra trường bắt buộc, định dạng đầu vào và khả năng đọc ảnh, hiển thị bản xem lại.
5. Người dùng kiểm tra thông tin và chọn Lưu.
6. Hệ thống kiểm tra lại chủ/phiên bản rồi commit dữ liệu cấu trúc và QR nhận tiền theo quyền chủ.
7. Hệ thống hiển thị thông tin đã lưu; bên trả liên quan chỉ xem qua UC-16, kết thúc Use Case.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Chưa có thông tin nhận: mở form trống, không tự tạo số tài khoản hay ngân hàng mẫu làm dữ liệu thật.
- 3a [bước 3] Không chọn QR: vẫn lưu thông tin ngân hàng hợp lệ; bên trả có thể sao chép tài khoản.
- 3b [bước 3] Quyền thư viện bị từ chối/ảnh không đọc được: báo lỗi, giữ thông tin văn bản và cho chọn lại hoặc bỏ QR.
- 4a [bước 4] Thiếu ngân hàng/tên/tài khoản hoặc định dạng sai: gắn lỗi với trường, không lưu một phần dữ liệu.
- 5a [bước 5] Hủy trước commit: bỏ thay đổi chưa lưu; dữ liệu cũ không đổi.
- 6a [bước 6] Người dùng đổi ID để sửa dữ liệu người khác: từ chối ở API, không phụ thuộc việc có nút Lưu hay không.
- 6b [bước 6] Timeout hoặc xung đột phiên bản: tải lại trạng thái bền vững và cho đối chiếu, không ghi đè âm thầm.
- 7a [bước 7] Đổi thông tin nhận không đổi người nhận/số tiền của khoản đã phát hành; bên trả phải kiểm tra thông tin thực tế trước chuyển ngoài ExMa.

### 4.2.16. UC-16 Xem thông tin chuyển khoản và mở ngân hàng

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-16 |
| Tên Use Case | Xem thông tin chuyển khoản và mở ngân hàng |
| Tóm tắt | Bên phải trả xem/sao chép tài khoản hoặc QR liên quan và điều hướng sang ứng dụng ngân hàng để tự chuyển tiền. |
| Tác nhân | Người phải trả; Ứng dụng ngân hàng trên thiết bị. |
| Điều kiện tiên quyết | Đã đăng nhập với đúng bên phải trả; có khoản được phát hành và quyền đọc thông tin bên nhận. |
| Kết quả | Thông tin đúng bên nhận được hiển thị/sao chép hoặc ứng dụng ngoài được mở. Nghĩa vụ và trạng thái báo chuyển/nhận tiền không thay đổi. |
| Ràng buộc phi chức năng | NFR-02, NFR-03, NFR-06, NFR-09 |
| Yêu cầu chức năng liên quan | FR-034, FR-035, FR-042 |

**Kịch bản chính**

1. Bên trả mở khoản cần trả và chọn thông tin nhận tiền.
2. Hệ thống kiểm tra tài khoản, khoản còn quyền và danh tính bên nhận.
3. Hệ thống hiển thị ngân hàng, tên chủ tài khoản, số tài khoản cùng số cần chuyển; không cung cấp thao tác sửa của bên nhận.
4. Người dùng chọn Sao chép số tài khoản hoặc Xem QR.
5. Hệ thống sao chép đúng chuỗi tài khoản và phản hồi, hoặc hiển thị QR đã được chủ lưu với thông tin đối chiếu.
6. Người dùng chọn Mở ứng dụng ngân hàng.
7. Hệ thống yêu cầu Android mở ứng dụng phù hợp; việc nhập/xác nhận giao dịch do người dùng thực hiện ở ứng dụng đó.
8. Người dùng quay lại ExMa; hệ thống giữ nguyên trạng thái khoản cho tới UC-17 và UC-18, kết thúc Use Case.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Sai bên trả/không có quyền với khoản: từ chối thông tin, không cho đọc bằng cách đoán ID QR/tài khoản.
- 3a [bước 3] Bên nhận chưa lưu tài khoản/QR: báo chưa có dữ liệu, không tạo QR giả; người dùng có thể liên hệ bên nhận ngoài ứng dụng.
- 4a [bước 4] Người dùng quay lại trước sao chép/mở app: kết thúc, không có hành động tài chính.
- 5a [bước 5] QR lỗi hoặc không mở được: giữ thông tin văn bản để sao chép; không coi ảnh mẫu là QR có thể chuyển thật.
- 5b [bước 5] Sao chép không thành công: báo chưa sao chép, cho thử lại; không giả phản hồi thành công.
- 7a [bước 7] Không có ứng dụng phù hợp hoặc Android không cho mở: báo không mở được, giữ số tài khoản/QR để người dùng dùng cách khác.
- 8a [bước 8] Ứng dụng ngân hàng trả về hoặc người dùng hủy ở ngân hàng: ExMa không suy ra thành công/thất bại giao dịch; vẫn không khấu trừ nghĩa vụ.

### 4.2.17. UC-17 Báo đã chuyển tiền

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-17 |
| Tên Use Case | Báo đã chuyển tiền |
| Tóm tắt | Bên phải trả báo đã chuyển đủ giá trị khoản ngoài ExMa để bên nhận kiểm tra; đây chưa phải sự kiện thanh toán được khấu trừ. |
| Tác nhân | Người phải trả. |
| Điều kiện tiên quyết | Phiên hợp lệ; khoản thuộc bên trả, đã phát hành, chưa được ghi nhận nhận đủ; người dùng đã tự chuyển ngoài ứng dụng. |
| Kết quả | Khoản được ghi Chờ xác nhận cùng dấu vết báo; bên nhận được thông báo. Số dư còn lại không giảm và đợt chưa hoàn tất chỉ vì báo chuyển. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-05, NFR-09, NFR-11 |
| Yêu cầu chức năng liên quan | FR-036, FR-039, FR-040 |

**Kịch bản chính**

1. Bên trả mở khoản cần trả và xem đúng bên nhận, số tiền và nguồn.
2. Hệ thống tải trạng thái/phiên bản hiện hành, xác nhận khoản chưa nhận đủ.
3. Bên trả chọn báo đã chuyển toàn bộ số tiền của khoản.
4. Hệ thống hiển thị xác nhận rằng người dùng đã chuyển bên ngoài và cần bên nhận kiểm tra.
5. Bên trả xác nhận gửi báo.
6. Hệ thống kiểm tra lại quyền, phiên bản và ID yêu cầu, lưu báo chuyển một lần, chuyển khoản sang Chờ xác nhận.
7. Hệ thống thông báo bên nhận, hiển thị đang chờ và số tiền chưa được khấu trừ; Use Case hoàn thành.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Khoản đã nhận đủ: hiển thị kết quả đã lưu, không báo trả hoặc tạo khoản mới.
- 2b [bước 2] Sai bên trả hoặc khoản không thuộc quyền: từ chối thao tác.
- 3a [bước 3] Người dùng chưa chuyển ngoài ExMa: có thể quay về UC-16; không tự gọi API chuyển tiền.
- 3b [bước 3] Người dùng muốn báo một phần hoặc số vượt: không hỗ trợ trong MVP; không chia nhỏ khoản hoặc tự điều chỉnh nghĩa vụ.
- 5a [bước 5] Hủy trước commit báo: khoản giữ trạng thái cũ, không tạo thông báo mới.
- 6a [bước 6] Đã có báo đang chờ cùng khoản: trả lại trạng thái đó; không phát thêm tác động tiền hoặc báo trùng do retry.
- 6b [bước 6] Khoản Cần đối chiếu: bên trả kiểm tra giao dịch ngoài ứng dụng rồi báo lại đủ; hệ thống giữ lịch sử đối chiếu và đưa về Chờ xác nhận, không đổi số tiền.
- 6c [bước 6] Timeout/xung đột: tải trạng thái khoản theo ID yêu cầu trước gửi lại; không thông báo chắc chắn chưa lưu khi kết quả chưa rõ.
- 7a [bước 7] Bên trả rời màn sau báo: trạng thái chờ giữ nguyên. Thu hồi báo sau commit không nằm trong MVP; người nhận có thể chọn Cần đối chiếu.

### 4.2.18. UC-18 Xác nhận nhận đủ hoặc yêu cầu đối chiếu

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-18 |
| Tên Use Case | Xác nhận nhận đủ hoặc yêu cầu đối chiếu |
| Tóm tắt | Bên nhận kiểm tra tiền thực tế và xác nhận nhận đủ để khấu trừ nghĩa vụ đúng một lần; nếu chưa nhận thì đưa vào đối chiếu. |
| Tác nhân | Người được nhận tiền. |
| Điều kiện tiên quyết | Phiên hợp lệ; khoản thuộc bên nhận, có báo chuyển và chưa có sự kiện nhận đủ; số tiền khoản cố định theo đợt đã phát hành. |
| Kết quả | Nhận đủ: sự kiện nhận, sổ khấu trừ và trạng thái khoản được commit nguyên tử một lần; đợt hoàn tất khi mọi khoản đã nhận đủ. Cần đối chiếu: số dư không đổi. Không ghi một phần/nhận vượt/hoàn tác nhận đủ trong MVP. Phần nghĩa vụ triệt tiêu do bù trừ được hoàn tất tại UC-14, không ghi thành sự kiện thực nhận trong Use Case này. |
| Ràng buộc phi chức năng | NFR-02, NFR-04, NFR-05, NFR-09, NFR-11 |
| Yêu cầu chức năng liên quan | FR-027, FR-037, FR-038, FR-039, FR-043 |

**Kịch bản chính**

1. Bên nhận mở báo chuyển từ công nợ hoặc thông báo.
2. Hệ thống kiểm tra quyền và hiển thị bên trả, số tiền, nguồn, trạng thái cùng lịch sử báo/đối chiếu.
3. Bên nhận kiểm tra số tiền thực tế trong tài khoản/ngân hàng bên ngoài ExMa.
4. Bên nhận chọn Đã nhận đủ.
5. Hệ thống hiển thị số tiền sẽ được ghi nhận và tác động giảm nghĩa vụ, yêu cầu xác nhận.
6. Bên nhận xác nhận thao tác.
7. Hệ thống kiểm tra lại quyền, phiên bản và tính duy nhất; commit sự kiện nhận đủ, khấu trừ vào đúng sổ nguồn và chuyển khoản sang Đã nhận đủ trong một giao dịch.
8. Hệ thống cập nhật số dư còn lại, tiến độ đợt và trạng thái Hoàn tất nếu tất cả khoản đã nhận đủ; thông báo các bên, hoàn thành Use Case.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] Sai bên nhận hoặc chỉ là chủ nhóm: không được xác nhận thay người nhận; từ chối thao tác.
- 2b [bước 2] Khoản đã Đã nhận đủ: hiển thị sự kiện đã lưu, không áp dụng lại dù đến từ thiết bị khác.
- 2c [bước 2] Chưa có báo chuyển: hiển thị khoản Chưa báo chuyển, chưa cho ghi nhận nhận đủ theo chính sách thiết kế MVP.
- 3a [bước 3] Chưa thấy tiền, thiếu tiền hoặc số tiền không khớp: người nhận chọn Cần đối chiếu; hệ thống lưu trạng thái/lý do và thông báo bên trả, giữ nguyên nghĩa vụ, không ghi nhận một phần.
- 4a [bước 4] Khoản đang Cần đối chiếu nhưng bên nhận sau đó kiểm tra đã đủ: cho tiếp tục bước 5; chỉ sự kiện nhận đủ mới giảm nghĩa vụ.
- 6a [bước 6] Hủy trước commit: giữ trạng thái trước đó, không lưu sự kiện nhận và không giảm nợ.
- 7a [bước 7] Gửi lặp/hai thiết bị: ràng buộc duy nhất chỉ cho một sự kiện nhận đủ của khoản; trả cùng kết quả đã ghi.
- 7b [bước 7] Phiên bản cũ/số dư không khớp: từ chối commit, tải dữ liệu mới để người nhận kiểm tra, không tự tăng/giảm số tiền.
- 7c [bước 7] Lỗi ghi bất kỳ bước nào: rollback sự kiện nhận, số dư và trạng thái cùng nhau; timeout sau gửi phải tra kết quả trước thử lại.
- 8a [bước 8] Một khoản nhận đủ nhưng đợt còn khoản khác: chỉ cập nhật tiến độ m/n, chưa đánh Hoàn tất.
- 8b [bước 8] Người dùng rời sau thành công hoặc muốn đảo nhận nhầm: rời không hoàn tác; sửa/đảo/hoàn tiền thuộc phát triển sau với quy trình phê duyệt riêng.

### 4.2.19. UC-19 Nhận và mở thông báo nghiệp vụ

| Trường | Nội dung |
| --- | --- |
| Use Case ID | UC-19 |
| Tên Use Case | Nhận và mở thông báo nghiệp vụ |
| Tóm tắt | Tài khoản xem thông báo liên quan và điều hướng tới đối tượng có quyền; đọc thông báo không thực hiện nghiệp vụ thay người dùng. |
| Tác nhân | Người có tài khoản; Firebase Cloud Messaging là hệ thống hỗ trợ chuyển push. |
| Điều kiện tiên quyết | Sự kiện nghiệp vụ hợp lệ đã lưu và chỉ định người nhận; để đọc chi tiết cần phiên tài khoản hợp lệ. |
| Kết quả | Thông báo được xem/đánh dấu đã đọc nếu mở thành công; đối tượng được mở theo trạng thái hiện hành. Không tự duyệt phần, phát hành đợt, báo chuyển hoặc nhận tiền. |
| Ràng buộc phi chức năng | NFR-01, NFR-02, NFR-03, NFR-09, NFR-11 |
| Yêu cầu chức năng liên quan | FR-040, FR-041, FR-042 |

**Kịch bản chính**

1. Hệ thống nhận sự kiện đã commit như yêu cầu khai phần, kết quả duyệt, xác nhận hóa đơn, lời mời hoặc trạng thái khoản trả.
2. Hệ thống xác định người nhận theo quyền, lưu thông báo và yêu cầu FCM gửi payload tối thiểu.
3. Người dùng mở push hoặc danh sách thông báo trong ExMa.
4. Hệ thống kiểm tra phiên và tải thông báo thuộc đúng tài khoản.
5. Người dùng chọn thông báo.
6. Hệ thống kiểm tra lại quyền và trạng thái đối tượng được tham chiếu.
7. Hệ thống mở đối tượng tương ứng và ghi đã đọc; người dùng tiếp tục UC liên quan bằng thao tác riêng, Use Case kết thúc.

**Kịch bản phụ và ngoại lệ**

- 2a [bước 2] FCM lỗi/quyền push bị tắt: thông báo đã lưu vẫn có trong danh sách; nghiệp vụ nguồn không rollback.
- 2b [bước 2] Sự kiện trùng được chuyển lại: dùng định danh sự kiện/người nhận để tránh nhân bản thông báo tác vụ.
- 4a [bước 4] Chưa đăng nhập/hết phiên: yêu cầu đăng nhập và kiểm tra lại trước mở, không đưa dữ liệu nhạy cảm vào push.
- 4b [bước 4] Không có mạng: báo chưa tải mới; không dựa push cũ để xác nhận thành công thao tác tài chính.
- 6a [bước 6] Đối tượng đã xử lý/đóng: mở trạng thái hiện tại nếu còn quyền, không chạy lại hành động từ thông báo cũ.
- 6b [bước 6] Đối tượng mất quyền/không còn tồn tại: không mở dữ liệu, hiển thị không khả dụng; không cấp quyền chỉ vì còn thông báo.
- 7a [bước 7] Đánh đã đọc: chỉ đổi trạng thái đọc, không coi thành viên đã khai phần hay bên nhận đã nhận tiền.

## 4.3. Quy trình hỗ trợ

**HT-01 Nhận dạng và rà soát dữ liệu OCR**

Được gọi từ bước 4a của UC-04, không phải mục tiêu độc lập bắt buộc của người dùng. Tiền điều kiện: có ảnh hóa đơn, quyền camera/thư viện phù hợp và ML Kit trên thiết bị. Hậu điều kiện: dữ liệu đề xuất trở về bản đang soạn; không tạo hóa đơn chính thức hoặc nghĩa vụ.

1. Chủ chọn chụp ảnh hoặc ảnh từ thư viện.
2. Ứng dụng kiểm tra quyền và khả năng đọc ảnh; ảnh được xử lý trên thiết bị.
3. Google ML Kit nhận dạng văn bản tại máy.
4. Bộ phân tích dùng regex/heuristic tách dòng, tên, giá và số lượng, đánh dấu trường chưa chắc chắn.
5. Ứng dụng hiển thị ảnh/kết quả và chênh lệch tổng để chủ kiểm tra, sửa hoặc bổ sung dòng; phân loại theo từ khóa chỉ là đề xuất.
6. Chủ chấp nhận dữ liệu đã rà soát để quay về bước 5 của UC-04; bước này chưa xác nhận hóa đơn.

Ngoại lệ tại bước 2: thiếu quyền/ảnh không đọc được thì báo lỗi và cho chọn lại hoặc nhập tay. Tại bước 3: OCR thất bại/không có chữ thì không tạo dữ liệu giả. Tại bước 4: thiếu trường hoặc số không hợp lệ thì để trạng thái cần sửa, không thay bằng 0 để vượt validation. Tại bước 5: chủ hủy thì bỏ kết quả OCR chưa áp dụng; dữ liệu đã nhập trước đó được giữ theo lựa chọn có xác nhận. Mất mạng không làm OCR trên máy phụ thuộc dịch vụ đám mây. Liên kết: FR-008–FR-011; NFR-03/NFR-07/NFR-08/NFR-10.

**HT-02 Đồng bộ dữ liệu tài khoản**

Được dùng sau đăng nhập và các thao tác tài khoản, không phải nghiệp vụ khách. Tiền điều kiện: JWT hợp lệ và có mạng. Hậu điều kiện: dữ liệu cấu trúc theo quyền được tải/lưu nhất quán; kho khách và ảnh hóa đơn gốc không tự tải lên.

1. Ứng dụng xác định tài khoản, quyền và phiên bản dữ liệu đang giữ.
2. Ứng dụng tải dữ liệu qua HTTPS/JWT, tách namespace tài khoản khỏi kho khách.
3. Máy chủ kiểm tra quyền từng tài nguyên và trả phiên bản hiện hành.
4. Với thay đổi, ứng dụng gửi định danh yêu cầu và phiên bản đã đọc; máy chủ kiểm tra trước commit.
5. Khi commit thành công, ứng dụng lưu lại định danh/phiên bản bền vững và cập nhật giao diện.
6. Khi người dùng tải lại ở thiết bị khác, máy chủ trả trạng thái đã lưu, gồm các sự kiện tài chính áp dụng đúng một lần.

Ngoại lệ tại bước 2: mất mạng thì báo chưa làm mới; không hứa ghi tài khoản ngoại tuyến. Tại bước 3: JWT hết hạn hoặc mất quyền thì không trả cache vượt quyền. Tại bước 4: xung đột phiên bản yêu cầu tải lại và rà soát, không dùng ghi đè cuối cùng cho tiền. Tại bước 5: timeout sau gửi phải tra kết quả theo định danh trước retry. Liên kết: FR-004/FR-042/FR-043; NFR-01/NFR-02/NFR-05/NFR-07.

## 4.4. Truy vết yêu cầu

Bảng sau liên kết quy tắc, yêu cầu và Use Case với hình minh họa. Không có hình riêng không đồng nghĩa yêu cầu bị loại; các bước và hậu điều kiện của Use Case là căn cứ khi Prototype chưa thể hiện trạng thái đó.

| FR | Quy tắc | Use Case | Prototype liên quan |
| --- | --- | --- | --- |
| FR-001 | BR-07 | UC-01 | UI-01 |
| FR-002 | BR-07 | UC-02 | UI-01, UI-02 |
| FR-003 | BR-07 | UC-03 | UI-01, UI-03 |
| FR-004 | BR-07, BR-08 | UC-03, UC-04, UC-05 | UI-01, UI-03, UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13, UI-38 |
| FR-005 | BR-01, BR-03 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-006 | BR-01, BR-07 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-007 | BR-02, BR-03 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-008 | BR-08 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-009 | BR-08 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-010 | BR-01, BR-08 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-011 | BR-08 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-012 | BR-02 | UC-04, UC-12 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13, UI-16, UI-17 |
| FR-013 | BR-08 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-014 | BR-01, BR-02, BR-03 | UC-04 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13 |
| FR-015 | BR-03 | UC-04, UC-05, UC-10 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13, UI-38 |
| FR-016 | BR-07 | UC-05 | UI-04, UI-38 |
| FR-017 | BR-04, BR-06 | UC-05 | UI-04, UI-38 |
| FR-018 | BR-08 | UC-06 | UI-36, UI-37 |
| FR-019 | BR-08 | UC-06 | UI-36, UI-37 |
| FR-020 | BR-08 | UC-06 | UI-36, UI-37 |
| FR-021 | BR-02, BR-08 | UC-07 | UI-39 |
| FR-022 | BR-07 | UC-08 | UI-04, UI-18, UI-19 |
| FR-023 | BR-07 | UC-08, UC-09 | UI-04, UI-18, UI-19, UI-20, UI-21 |
| FR-024 | BR-01 | UC-10 | Luồng được đặc tả bằng Use Case; không có hình riêng. |
| FR-025 | BR-01 | UC-11 | UI-14, UI-15 |
| FR-026 | BR-01, BR-02 | UC-12 | UI-16, UI-17 |
| FR-027 | BR-04, BR-06 | UC-13, UC-14 | UI-22, UI-23, UI-24, UI-25 |
| FR-028 | BR-04, BR-07 | UC-13 | UI-22 |
| FR-029 | BR-04 | UC-14 | UI-23, UI-24, UI-25 |
| FR-030 | BR-04, BR-05 | UC-14 | UI-23, UI-24, UI-25 |
| FR-031 | BR-05 | UC-14 | UI-23, UI-24, UI-25 |
| FR-032 | BR-04, BR-06 | UC-14, UC-18 | UI-23, UI-24, UI-25, UI-34, UI-35 |
| FR-033 | BR-07, BR-08 | UC-15 | UI-26, UI-27, UI-28 |
| FR-034 | BR-07, BR-08 | UC-16 | UI-29, UI-30, UI-31, UI-32 |
| FR-035 | BR-06, BR-08 | UC-16 | UI-29, UI-30, UI-31, UI-32 |
| FR-036 | BR-06 | UC-17 | UI-30, UI-33 |
| FR-037 | BR-04, BR-06 | UC-18 | UI-34, UI-35 |
| FR-038 | BR-06 | UC-18 | UI-34, UI-35 |
| FR-039 | BR-06 | UC-17, UC-18 | UI-30, UI-33, UI-34, UI-35 |
| FR-040 | BR-07, BR-08 | UC-09, UC-10, UC-12, UC-14, UC-17, UC-18, UC-19 | UI-16, UI-17, UI-20, UI-21, UI-23, UI-24, UI-25, UI-30, UI-33, UI-34, UI-35, UI-40 |
| FR-041 | BR-07 | UC-19 | UI-40 |
| FR-042 | BR-07 | UC-03, UC-05, UC-06, UC-09, UC-13, UC-16, UC-19 | UI-01, UI-03, UI-04, UI-20, UI-21, UI-22, UI-29, UI-30, UI-31, UI-32, UI-36, UI-37, UI-38, UI-40 |
| FR-043 | BR-03, BR-04, BR-06 | UC-04, UC-12, UC-14, UC-18 | UI-04, UI-05, UI-06, UI-07, UI-08, UI-09, UI-10, UI-11, UI-12, UI-13, UI-16, UI-17, UI-23, UI-24, UI-25, UI-34, UI-35 |
| FR-044 | BR-08 | UC-06 | UI-36, UI-37 |

<a id="chuong-5"></a>

# 5. Bản mẫu Prototype

**Phạm vi minh họa**

Các hình trong chương là Prototype Figma của ExMa, dùng để minh họa thành phần và luồng tương tác dự kiến. Chúng không chứng minh ứng dụng đã được cài đặt, đo kiểm hoặc tích hợp dịch vụ ngân hàng. QR và tên/ngân hàng/tài khoản trên hình là dữ liệu minh họa; người dùng phải kiểm tra thông tin thật khi chuyển ngoài ExMa.

Hình được chọn theo mục tiêu và trạng thái, ưu tiên bản có độ phân giải cao và tránh lặp màn tương đương. Phần chức năng không có ảnh trạng thái riêng vẫn được quy định bằng Use Case, tiền/hậu điều kiện và quy tắc nghiệp vụ; không suy diễn đã có màn hoặc tạo ảnh thay thế.

**Quy ước dữ liệu và trạng thái**

Ca hóa đơn 360.000đ có An/Bình/Chi sử dụng lần lượt 90.000/180.000/90.000đ. Ca tất toán nhóm có thể chọn thêm hóa đơn 90.000đ, nên tổng giá trị nguồn 450.000đ khác tổng khoản chuyển ròng 270.000đ. Không ghép màn từ hai ca này thành một phép tính. Ca Chi đã trả 90.000đ trong Chương 4 là ca kiểm chứng nghĩa vụ còn lại, không khẳng định tất cả ảnh Prototype đã thể hiện lần nhận đó.

Thứ tự hình mô tả các điểm tương tác theo nghiệp vụ, không khẳng định đã kiểm tra hotspot trên Figma. Các nhãn hoặc nút ngoài phạm vi MVP trong một hình chỉ là phương án giao diện. Đặc tả ở Chương 3–4 quyết định quyền, trạng thái và thời điểm có hiệu lực: Chờ xác nhận/Cần đối chiếu không phải Đã nhận đủ; nhóm khai và chủ duyệt trước khi hóa đơn chính thức.

## 5.1. Tài khoản và truy cập

**UI-01 — UC-01, UC-02, UC-03**

Email/mật khẩu và khách thuộc MVP; nút Google/Quên mật khẩu là hướng mở rộng, không nằm trong luồng xác thực được đặc tả.

![Hình 5.1. Truy cập bằng tài khoản hoặc chế độ khách.](images/ui-01.png)

Hình 5.1. Truy cập bằng tài khoản hoặc chế độ khách.

**UI-02 — UC-02**

Thông tin gợi ý nhập dữ liệu khách trên hình không mở rộng MVP: kho khách được giữ riêng, không tự chuyển vào tài khoản.

![Hình 5.2. Form tạo tài khoản bằng tên hiển thị, email và mật khẩu.](images/ui-02.png)

Hình 5.2. Form tạo tài khoản bằng tên hiển thị, email và mật khẩu.

**UI-03 — UC-03**

Đây là validation định dạng, không phải bằng chứng xác thực tài khoản hoặc gửi email thực tế.

![Hình 5.3. Thông báo email chưa hợp lệ tại form đăng nhập.](images/ui-03.png)

Hình 5.3. Thông báo email chưa hợp lệ tại form đăng nhập.

## 5.2. Tạo hóa đơn, nhập tay và OCR

**UI-04 — UC-04, UC-05, UC-08**

Nội dung bạn bè/người quen là phương án giao diện; không tạo chức năng mạng xã hội hoặc danh bạ ngoài phạm vi.

![Hình 5.4. Trang chủ với điểm vào hóa đơn và nhóm.](images/ui-04.png)

Hình 5.4. Trang chủ với điểm vào hóa đơn và nhóm.

**UI-05 — UC-04**

Bản đang soạn chưa tạo nghĩa vụ. Đổi người ứng không được triển khai như luồng MVP chỉ từ nhãn giao diện.

![Hình 5.5. Nhập thông tin ban đầu của hóa đơn, người ứng mặc định là chủ.](images/ui-05.png)

Hình 5.5. Nhập thông tin ban đầu của hóa đơn, người ứng mặc định là chủ.

**UI-06 — UC-04**

Cá nhân không bắt buộc có nhóm; chia trực tiếp chọn người hưởng mà không tạo nhóm. Chọn phạm vi chưa xác nhận hóa đơn.

![Hình 5.6. Chọn phạm vi Nhóm, Cá nhân hoặc Chia trực tiếp.](images/ui-06.png)

Hình 5.6. Chọn phạm vi Nhóm, Cá nhân hoặc Chia trực tiếp.

**UI-07 — UC-04**

Đặc tả còn yêu cầu nhập đơn giá hợp lệ, tính tích nguyên VND và báo lỗi trước xác nhận; một trạng thái form không bao phủ mọi trường hợp nhập tay.

![Hình 5.7. Chỉnh tên, số lượng và lựa chọn giá cho một dòng hàng.](images/ui-07.png)

Hình 5.7. Chỉnh tên, số lượng và lựa chọn giá cho một dòng hàng.

**UI-08 — UC-04**

Camera/thư viện yêu cầu quyền thiết bị; nhận dạng dùng ML Kit tại máy, không gửi ảnh đến AI đám mây.

![Hình 5.8. Chọn nguồn ảnh quét hoặc chuyển sang nhập thủ công.](images/ui-08.png)

Hình 5.8. Chọn nguồn ảnh quét hoặc chuyển sang nhập thủ công.

**UI-09 — UC-04**

Người dùng phải sửa/kiểm tra dòng; cảnh báo chênh lệch không tự tạo dòng điều chỉnh hoặc xác nhận hóa đơn.

![Hình 5.9. Rà soát dữ liệu OCR khi tổng nhận dạng khác tổng in trên ảnh.](images/ui-09.png)

Hình 5.9. Rà soát dữ liệu OCR khi tổng nhận dạng khác tổng in trên ảnh.

**UI-10 — UC-04**

Ví dụ 3 × 20.000đ = 60.000đ; thay đổi lúc này chưa tác động nghĩa vụ chính thức.

![Hình 5.10. Sửa dòng Nước trước khi chốt dữ liệu OCR.](images/ui-10.png)

Hình 5.10. Sửa dòng Nước trước khi chốt dữ liệu OCR.

## 5.3. Phần hưởng, khai phần và duyệt

**UI-11 — UC-04**

Mỗi dòng có thể có nhiều người hưởng; tập ID không trùng, gợi ý lịch sử chỉ áp dụng khi chủ chọn.

![Hình 5.11. Gán người sử dụng cho từng dòng của hóa đơn 360.000đ.](images/ui-11.png)

Hình 5.11. Gán người sử dụng cho từng dòng của hóa đơn 360.000đ.

**UI-12 — UC-04**

Ví dụ chia hết; khi có dư VND, quy tắc BR-02 quyết định người nhận phần dư theo ID ổn định.

![Hình 5.12. Chia món Pizza 180.000đ cho ba người, mỗi người 60.000đ.](images/ui-12.png)

Hình 5.12. Chia món Pizza 180.000đ cho ba người, mỗi người 60.000đ.

**UI-13 — UC-04**

Chỉ commit xác nhận ở UC-04 mới ghi nghĩa vụ; không dùng nút xem lại như bằng chứng đã xác nhận.

![Hình 5.13. Chủ xem lại phân bổ An 90.000đ, Bình 180.000đ, Chi 90.000đ trước xác nhận.](images/ui-13.png)

Hình 5.13. Chủ xem lại phân bổ An 90.000đ, Bình 180.000đ, Chi 90.000đ trước xác nhận.

**UI-14 — UC-11**

Luồng áp dụng khi hóa đơn chưa xác nhận; số tiền đang hiển thị là phần dự kiến.

![Hình 5.14. Bình chọn các món đã sử dụng để gửi chủ xem xét.](images/ui-14.png)

Hình 5.14. Bình chọn các món đã sử dụng để gửi chủ xem xét.

**UI-15 — UC-11**

Chờ duyệt không phát sinh nợ; thành viên không được thay đổi hóa đơn chính thức.

![Hình 5.15. Đề nghị đã gửi và đang chờ chủ hóa đơn duyệt.](images/ui-15.png)

Hình 5.15. Đề nghị đã gửi và đang chờ chủ hóa đơn duyệt.

**UI-16 — UC-12**

Chủ nhóm không đương nhiên là chủ hóa đơn. Còn đề nghị chờ hoặc yêu cầu chưa xử lý thì chưa được xác nhận tài chính.

![Hình 5.16. Chủ rà đề nghị của Bình và tình trạng phản hồi của Chi.](images/ui-16.png)

Hình 5.16. Chủ rà đề nghị của Bình và tình trạng phản hồi của Chi.

**UI-17 — UC-12**

Duyệt cập nhật phân bổ tạm; chủ chờ hoặc đóng yêu cầu và tự gán đủ trước UC-04, không coi im lặng là đã duyệt.

![Hình 5.17. Bình đã được duyệt, Chi chưa phản hồi.](images/ui-17.png)

Hình 5.17. Bình đã được duyệt, Chi chưa phản hồi.

## 5.4. Nhóm và thành viên

**UI-18 — UC-08**

Các lựa chọn lưu trữ nhóm nếu xuất hiện là hướng phát triển sau, không thuộc quyền MVP được đặc tả.

![Hình 5.18. Danh sách nhóm với điểm vào tạo nhóm mới.](images/ui-18.png)

Hình 5.18. Danh sách nhóm với điểm vào tạo nhóm mới.

**UI-19 — UC-08**

Chỉ sau commit mới có nhóm và tư cách chủ; không tạo nhóm khi hủy trước gửi.

![Hình 5.19. Form tên nhóm và mô tả trước khi tạo.](images/ui-19.png)

Hình 5.19. Form tên nhóm và mô tả trước khi tạo.

**UI-20 — UC-09**

Chỉ dùng để minh họa thành viên/vai trò; gỡ/rời nhóm và vòng đời nâng cao trên hình nằm ngoài MVP.

![Hình 5.20. Danh sách thành viên Nhà chung và vai trò chủ của Chi.](images/ui-20.png)

Hình 5.20. Danh sách thành viên Nhà chung và vai trò chủ của Chi.

**UI-21 — UC-09**

Theo chính sách thiết kế, người nhận chấp nhận mới trở thành thành viên. Hình gửi lời mời chưa minh họa trạng thái gia nhập thành công.

![Hình 5.21. Chủ nhóm nhập email để mời tài khoản tham gia.](images/ui-21.png)

Hình 5.21. Chủ nhóm nhập email để mời tài khoản tham gia.

## 5.5. Công nợ và tất toán

**UI-22 — UC-13**

Ví dụ trước khi khấu trừ khoản nhận. Khi đã nhận đủ, hệ thống phải tính lại nghĩa vụ còn lại theo sổ nguồn.

![Hình 5.22. Danh sách khoản An cần nhận từ các phần sử dụng liên quan.](images/ui-22.png)

Hình 5.22. Danh sách khoản An cần nhận từ các phần sử dụng liên quan.

**UI-23 — UC-14**

Tổng giá trị nguồn 450.000đ không phải tổng số tiền cần chuyển sau bù trừ.

![Hình 5.23. Chọn hai hóa đơn đã xác nhận làm nguồn tất toán.](images/ui-23.png)

Hình 5.23. Chọn hai hóa đơn đã xác nhận làm nguồn tất toán.

**UI-24 — UC-14**

Đây là ca có hai nguồn; Chi là chủ nhóm theo danh sách vai trò. Xem trước chưa phát hành, chưa chuyển tiền.

![Hình 5.24. Xem trước bù trừ nhóm với khoản Bình trả An 270.000đ.](images/ui-24.png)

Hình 5.24. Xem trước bù trừ nhóm với khoản Bình trả An 270.000đ.

**UI-25 — UC-14**

Nguồn được giữ chỗ, không tái tạo đợt song song. Tiến độ 0/1 chưa phải hoàn tất thanh toán.

![Hình 5.25. Đợt đã phát hành với khoản cần chuyển và tiến độ nhận đủ 0/1.](images/ui-25.png)

Hình 5.25. Đợt đã phát hành với khoản cần chuyển và tiến độ nhận đủ 0/1.

## 5.6. Thông tin ngân hàng và đối soát

**UI-26 — UC-15**

Đây là góc nhìn chủ dữ liệu được lưu/sửa; bên trả chỉ có quyền đọc thông tin liên quan qua UC-16.

![Hình 5.26. Chủ thông tin nhận thiết lập ngân hàng, tài khoản và QR.](images/ui-26.png)

Hình 5.26. Chủ thông tin nhận thiết lập ngân hàng, tài khoản và QR.

**UI-27 — UC-15**

QR minh họa không phải bằng chứng tạo QR ngân hàng, xác minh tài khoản hay tích hợp chuyển tiền.

![Hình 5.27. Chọn ảnh QR nhận tiền từ thiết bị.](images/ui-27.png)

Hình 5.27. Chọn ảnh QR nhận tiền từ thiết bị.

**UI-28 — UC-15**

Hình dùng QR mẫu; hệ thống kiểm tra quyền truy cập QR, không tự xác thực nội dung tài khoản ngân hàng từ hình.

![Hình 5.28. Chủ xem lại QR trước khi lưu thông tin nhận.](images/ui-28.png)

Hình 5.28. Chủ xem lại QR trước khi lưu thông tin nhận.

**UI-29 — UC-16**

Góc nhìn chỉ đọc; tên/số tiền thuộc khoản liên quan, không có quyền sửa tài khoản An.

![Hình 5.29. Bên trả xem thông tin chuyển khoản của An.](images/ui-29.png)

Hình 5.29. Bên trả xem thông tin chuyển khoản của An.

**UI-30 — UC-16, UC-17**

Nút báo đủ chỉ được dùng sau chuyển ngoài ExMa; không coi bấm mở ngân hàng là đã trả.

![Hình 5.30. Bình xem khoản cần trả, sao chép tài khoản và điểm vào báo chuyển.](images/ui-30.png)

Hình 5.30. Bình xem khoản cần trả, sao chép tài khoản và điểm vào báo chuyển.

**UI-31 — UC-16**

QR ghi rõ minh họa; mở app và quay lại không tự đổi nghĩa vụ hoặc trạng thái nhận tiền.

![Hình 5.31. Bên trả xem QR của An và điểm mở ngân hàng.](images/ui-31.png)

Hình 5.31. Bên trả xem QR của An và điểm mở ngân hàng.

**UI-32 — UC-16**

Màn mô phỏng không chứng minh ứng dụng ngân hàng đã được tích hợp hay giao dịch thành công.

![Hình 5.32. Mô phỏng điều hướng từ ExMa sang ứng dụng ngân hàng.](images/ui-32.png)

Hình 5.32. Mô phỏng điều hướng từ ExMa sang ứng dụng ngân hàng.

**UI-33 — UC-17**

Nghĩa vụ chưa được khấu trừ. Nút Hủy báo trên Prototype là hướng ngoài MVP, không dùng để đảo trạng thái sau commit.

![Hình 5.33. Bình đã báo chuyển, đang chờ An kiểm tra.](images/ui-33.png)

Hình 5.33. Bình đã báo chuyển, đang chờ An kiểm tra.

**UI-34 — UC-18**

Chỉ An là bên nhận được xác nhận; báo chuyển của Bình chưa phải kết quả ngân hàng hoặc nhận đủ.

![Hình 5.34. An kiểm tra báo chuyển và chọn đã nhận đủ hoặc chưa thấy tiền.](images/ui-34.png)

Hình 5.34. An kiểm tra báo chuyển và chọn đã nhận đủ hoặc chưa thấy tiền.

**UI-35 — UC-18**

Cần đối chiếu giữ nguyên nghĩa vụ. Trạng thái kết thúc Đã nhận đủ/đợt Hoàn tất được quy định ở UC-18, không suy ra từ hình này.

![Hình 5.35. Khoản cần kiểm tra lại khi An chưa thấy tiền.](images/ui-35.png)

Hình 5.35. Khoản cần kiểm tra lại khi An chưa thấy tiền.

## 5.7. Tra cứu, thống kê và thông báo

**UI-36 — UC-06**

Yêu cầu MVP còn có bốn bộ lọc mặt hàng: thời gian, nơi mua, phân loại, khoảng đơn giá; hình này không bao phủ đủ bộ lọc đó.

![Hình 5.36. Tra cứu tên hàng và ví dụ tên không dấu.](images/ui-36.png)

Hình 5.36. Tra cứu tên hàng và ví dụ tên không dấu.

**UI-37 — UC-06**

Giữ đơn vị/ngày/nơi mua và hóa đơn nguồn để đối chiếu; không tự gộp các sản phẩm chỉ vì tên gần giống.

![Hình 5.37. Lịch sử mua và đơn giá của Cà phê đen.](images/ui-37.png)

Hình 5.37. Lịch sử mua và đơn giá của Cà phê đen.

**UI-38 — UC-05**

Đây là lọc hóa đơn, không thay bộ lọc mặt hàng của UC-06; Đã thanh toán phải suy từ nhận đủ, không từ báo chuyển.

![Hình 5.38. Bộ lọc kho hóa đơn theo thời gian, nhóm/người và trạng thái thanh toán.](images/ui-38.png)

Hình 5.38. Bộ lọc kho hóa đơn theo thời gian, nhóm/người và trạng thái thanh toán.

**UI-39 — UC-07**

Ví dụ 90.000đ phần H01 + 60.000đ cà phê = 150.000đ; không tính toàn bộ tiền ứng hoặc tiền hoàn trả nợ.

![Hình 5.39. Chi tiêu tháng theo phần sử dụng và phân loại.](images/ui-39.png)

Hình 5.39. Chi tiêu tháng theo phần sử dụng và phân loại.

**UI-40 — UC-19**

Mở/đánh đã đọc không đồng nghĩa duyệt phần hoặc đã nhận tiền; quyền đối tượng phải được kiểm tra lại.

![Hình 5.40. Danh sách tác vụ và thông báo nghiệp vụ.](images/ui-40.png)

Hình 5.40. Danh sách tác vụ và thông báo nghiệp vụ.

## 5.8. Các trạng thái được đặc tả bằng hành vi

Cá nhân có thể hoàn tất hóa đơn chỉ có chủ sử dụng mà không chờ nhóm. Khi xác nhận thành công, màn chi tiết phải hiển thị Đã xác nhận và khóa thay đổi tài chính. Các hình chưa thể hiện trọn trạng thái này không thay đổi hậu điều kiện UC-04.

Sau bên nhận xác nhận đủ, khoản phải chuyển sang Đã nhận đủ, số dư được khấu trừ đúng một lần và đợt hoàn tất nếu đã nhận đủ tất cả khoản. Ảnh Chờ xác nhận/Cần đối chiếu không thay hình kết thúc. Trạng thái thành công, retry và lỗi đồng thời được quy định ở UC-17/UC-18; không có screenshot riêng của đợt hoàn tất trong bộ hình được chọn.

Bộ lọc mặt hàng cần đầy đủ thời gian, nơi mua, phân loại và khoảng đơn giá dù ảnh tra cứu chưa thể hiện toàn bộ. Lỗi OCR không đọc được, quyền thiết bị bị từ chối, xung đột số dư/phiên bản, chấp nhận lời mời và mất quyền khi mở thông báo được đặc tả trong các Use Case; không dùng ảnh bình thường làm minh họa sai cho ngoại lệ.

Yêu cầu nhóm khai phần do chủ gửi khi hóa đơn chưa xác nhận được quy định ở UC-10. Bộ hình chọn minh họa các phía thành viên khai và chủ duyệt, chưa có hình riêng của thao tác chủ phát yêu cầu; điều này không cho phép gửi bản đã chốt để mở lại việc khai phần.
