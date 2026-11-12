# PHÂN TÍCH YÊU CẦU PHẦN MỀM (REQUIREMENTS ANALYSIS)

**Mã tài liệu:** NMCNPM - ExMa - Nhóm 08 - Template 1  
**Đơn vị đào tạo:** Bộ môn Công nghệ phần mềm, Khoa Công nghệ thông tin, Trường Đại học Khoa học Tự nhiên, ĐHQG-HCM  
**Học phần:** Nhập môn Công nghệ phần mềm  
**Học kỳ / Năm học:** HK1 - 2026-2027  
**Nhóm thực hiện:** Nhóm 08  
**Tác giả dự thảo:** Võ Đình Trường (MSSV: 24120234)

---

## MỤC LỤC

- [Mục tiêu tài liệu](#muc-tieu-tai-lieu)
- [1. Bảng đánh giá thành viên](#1-bang-danh-gia-thanh-vien)
- [2. Mô tả bài toán và giải pháp đề xuất](#2-mo-ta-bai-toan-va-giai-phap-de-xuat)
  - [2.1. Bối cảnh nghiệp vụ và vấn đề thực tiễn](#21-boi-canh-nghiep-vu-va-van-de-thuc-tien)
  - [2.2. Mục tiêu, phạm vi và các trụ cột giải pháp](#22-muc-tieu-pham-vi-va-cac-tru-cot-giai-phap)
  - [2.3. Ràng buộc môi trường và kiến trúc hệ thống](#23-rang-buoc-moi-truong-va-kien-truc-he-thong)
  - [2.4. Đối tượng dữ liệu cốt lõi và quan hệ thực thể](#24-doi-tuong-du-lieu-cot-loi-va-quan-he-thuc-the)
- [3. Tổng quan yêu cầu hệ thống](#3-tong-quan-yeu-cau-he-thong)
  - [3.1. Các bên liên quan và vai trò người dùng (Stakeholders)](#31-cac-ben-lien-quan-va-vai-tro-nguoi-dung)
  - [3.2. Yêu cầu chức năng (Functional Requirements - FR)](#32-yeu-cau-chuc-nang)
  - [3.3. Yêu cầu phi chức năng (Non-Functional Requirements - NFR)](#33-yeu-cau-phi-chuc-nang)
  - [3.4. Quy tắc nghiệp vụ nền tảng (Business Rules - BR)](#34-quy-tac-nghiep-vu-nen-tang)
  - [3.5. Vòng đời thực thể và điều kiện chuyển trạng thái](#35-vong-doi-thuc-the-va-dieu-kien-chuyen-trang-thai)
  - [3.6. Ma trận kiểm soát truy cập và phân quyền theo ngữ cảnh](#36-ma-tran-kiem-soat-truy-cap-va-phan-quyen-theo-ngu-canh)
- [4. Đặc tả yêu cầu chi tiết (Use Case Specifications)](#4-dac-ta-yeu-cau-chi-tiet)
  - [4.1. Sơ đồ Use Case tổng quát](#41-so-do-use-case-tong-quat)
  - [4.2. Đặc tả các Use Case cốt lõi](#42-dac-ta-cac-use-case-cot-loi)
    - [U001 · Lập và chốt hóa đơn chia món](#u001--lap-va-chot-hoa-don-chia-mon)
    - [U002 · Xác nhận thực nhận khoản chuyển tiền](#u002--xac-nhan-thuc-nhan-khoan-chuyen-tien)
    - [U003 · Khởi tạo truy cập và đăng ký tài khoản](#u003--khoi-tao-truy-cap-va-dang-ky-tai-khoan)
    - [U004 · Quét OCR và rà soát bóc tách dữ liệu](#u004--quet-ocr-va-ra-soat-boc-tach-du-lieu)
    - [U005 · Gửi đề nghị và duyệt phần sử dụng dòng hàng](#u005--gui-de-nghi-va-duyet-phan-su-dung-dong-hang)
    - [U006 · Thiết lập và quản lý không gian nhóm](#u006--thiet-lap-va-quan-ly-khong-gian-nhom)
    - [U007 · Tra cứu, lọc nâng cao và truy xuất hóa đơn](#u007--tra-cuu-loc-nang-cao-va-truy-xuat-hoa-don)
    - [U008 · Lập đợt tất toán và tính toán bù trừ tối ưu](#u008--lap-dot-tat-toan-va-tinh-toan-bu-tru-toi-uu)
    - [U009 · Ghi nhận báo chuyển tiền bên ngoài](#u009--ghi-nhan-bao-chuyen-tien-ben-ngoai)
    - [U010 · Điều chỉnh phân bổ trên hóa đơn đã chốt](#u010--dieu-chinh-phan-bo-tren-hoa-don-da-chot)
    - [U011 · Tổng hợp phân tích chi tiêu và tra cứu mặt hàng](#u011--tong-hop-phan-tich-chi-tieu-va-tra-cuu-mat-hang)
    - [U012 · Nhận diện và xử lý luồng thông báo](#u012--nhan-dien-va-xu-ly-luong-thong-bao)
    - [U013 · Quản lý vòng đời bản nháp và thùng rác](#u013--quan-ly-vong-doi-ban-nhap-va-thung-rac)
    - [U014 · Quản lý và thu hồi liên kết chia sẻ](#u014--quan-ly-va-thu-hoi-lien-ket-chia-se)
    - [U015 · Quy trình xác minh và đặt lại mật khẩu](#u015--quy-trinh-xac-minh-va-dat-lai-mat-khau)
    - [U016 · Cấu hình hồ sơ, phương thức thanh toán và phiên làm việc](#u016--cau-hinh-ho-so-phuong-thuc-thanh-toan-va-phien-lam-viec)
    - [U017 · Quy trình hủy hóa đơn đã chốt và ghi nhận hoàn tiền](#u017--quy-trinh-huy-hoa-don-da-chot-va-ghi-nhan-hoan-tien)
- [5. Bản mẫu giao diện (Prototype) và Đối chiếu trực quan](#5-ban-mau-giao-dien-va-doi-chieu-truc-quan)
  - [5.1. Khởi tạo truy cập và quy trình xác thực](#51-khoi-tao-truy-cap-va-quy-trinh-xac-thuc)
  - [5.2. Quét OCR, bóc tách dòng hàng và phân bổ chi phí](#52-quet-ocr-boc-tach-dong-hang-va-phan-bo-chi-phi)
  - [5.3. Vòng đời bản nháp: Hủy bỏ vào thùng rác và phục hồi](#53-vong-doi-ban-nhap-huy-bo-vao-thung-rac-va-phuc-hoi)
  - [5.4. Quy trình thành viên tự nhận món và chủ hóa đơn phê duyệt](#54-quy-trinh-thanh-vien-tu-nhan-mon-va-chu-hoa-don-phe-duyet)
  - [5.5. Lập đợt tất toán, báo chuyển tiền và xác nhận thực nhận](#55-lap-dot-tat-toan-bao-chuyen-tien-va-xac-nhan-thuc-nhan)
  - [5.6. Xử lý điều chỉnh sau tất toán và hoàn tiền](#56-xu-ly-dieu-chinh-sau-tat-toan-va-hoan-tien)
  - [5.7. Tổng quan điều hướng, tra cứu chi tiêu và cấu hình tài khoản](#57-tong-quan-dieu-huong-tra-cuu-chi-tieu-va-cau-hinh-tai-khoan)
  - [5.8. Các ca kiểm thử nghiệm thu bổ sung](#58-cac-ca-kiem-thu-nghiem-thu-bo-sung)
- [Phụ lục A. Danh mục và Quy chuẩn màn hình ứng dụng](#phu-luc-a-danh-muc-va-quy-chuan-man-hinh-ung-dung)

---

<a id="muc-tieu-tai-lieu"></a>

## Mục tiêu tài liệu

Tài liệu này xác định và chuẩn hóa toàn bộ đặc tả yêu cầu phần mềm cho dự án **ExMa (Expense Management)** thuộc phạm vi phát triển giai đoạn MVP (Minimum Viable Product). Mục đích cốt lõi bao gồm:

1. Thiết lập căn cứ kỹ thuật chính thức để nghiệm thu sản phẩm giữa nhóm phát triển và giảng viên hướng dẫn.
2. Đồng bộ hóa logic nghiệp vụ, quy tắc tính toán phân bổ công nợ, quy chuẩn an toàn dữ liệu và luồng tương tác giao diện người dùng.
3. Cung cấp hệ thống mã định danh chuẩn hóa:
   - **FR (Functional Requirements):** Yêu cầu chức năng có thể kiểm chứng độc lập.
   - **NFR (Non-Functional Requirements):** Ràng buộc kỹ thuật về hiệu năng, bảo mật và tính khả dụng.
   - **BR (Business Rules):** Các quy tắc tính toán tài chính và toàn vẹn dữ liệu bất biến.
   - **U / UC (Use Cases):** Kịch bản tương tác người dùng - hệ thống chi tiết.
   - **S (Screens):** Danh mục màn hình giao diện đối chiếu trực tiếp với Prototype Figma.

---

<a id="1-bang-danh-gia-thanh-vien"></a>

## 1. Bảng đánh giá thành viên

Toàn bộ các thành viên trong Nhóm 08 tham gia đầy đủ, chủ động và đóng góp đồng đều vào các khâu khảo sát, phân tích nghiệp vụ, thiết kế ca sử dụng và xây dựng bản mẫu giao diện.

| STT | MSSV | Họ và Tên | Vai trò chính | Tỷ lệ đóng góp | Chữ ký xác nhận |
| :---: | :---: | :--- | :--- | :---: | :---: |
| 1 | 24120063 | Nguyễn Quốc Huy | Thành viên nhóm phát triển | 100% | |
| 2 | 24120189 | Nguyễn Phước Khang | Thành viên nhóm phát triển | 100% | |
| 3 | 24120219 | Nguyễn Lê Minh Quân | Thành viên nhóm phát triển | 100% | |
| 4 | 24120234 | Võ Đình Trường | Thành viên nhóm phát triển | 100% | |

---

<a id="2-mo-ta-bai-toan-va-giai-phap-de-xuat"></a>

## 2. Mô tả bài toán và giải pháp đề xuất

<a id="21-boi-canh-nghiep-vu-va-van-de-thuc-tien"></a>

### 2.1. Bối cảnh nghiệp vụ và vấn đề thực tiễn

Trong đời sống sinh hoạt, học tập và công việc, nhu cầu theo dõi minh bạch các khoản chi tiêu là một vấn đề thiết yếu nhưng thường gặp nhiều trở ngại:
- **Thất lạc thông tin gốc:** Hóa đơn giấy (mua sắm siêu thị, nhà hàng, dịch vụ) dễ bị rách, mờ mực hoặc mất. Người dùng hiếm khi nhớ chính xác đơn giá từng mặt hàng, địa điểm và thời gian mua để so sánh chi tiêu qua các tháng.
- **Bất cập trong chi tiêu tập thể:** Khi đi ăn uống, du lịch hoặc sinh hoạt phòng trọ, một người thường phải đại diện đứng ra "ứng tiền trước" cho toàn bộ nhóm. Cách tính truyền thống là lấy tổng tiền chia đều theo đầu người ($Total / N$). Phương pháp này gây bất công lớn cho những thành viên chỉ sử dụng một vài món riêng biệt, dẫn đến sự thiếu thoải mái trong nội bộ.
- **Rối loạn công nợ chéo:** Khi phát sinh nhiều hoạt động trong một khoảng thời gian dài, các thành viên liên tục ứng tiền thay phiên nhau. Điều này tạo nên một mạng lưới công nợ chéo chằng chịt, khiến số lượng giao dịch chuyển khoản phát sinh tăng vọt.
- **Bất đồng bộ giữa trạng thái chuyển và nhận:** Việc nhắn tin "đã chuyển khoản" qua ứng dụng nhắn tin rất dễ bị lãng quên hoặc nhầm lẫn với việc người nhận "đã thực nhận được tiền trong tài khoản ngân hàng".

<a id="22-muc-tieu-pham-vi-va-cac-tru-cot-giai-phap"></a>

### 2.2. Mục tiêu, phạm vi và các trụ cột giải pháp

Ứng dụng **ExMa – Expense Management** được xây dựng nhằm giải quyết triệt để các hạn chế trên thông qua 4 trụ cột kỹ thuật:

1. **Quản lý hóa đơn cá nhân thông minh:** Hỗ trợ nhập liệu thủ công linh hoạt hoặc bóc tách tự động thông qua công nghệ nhận diện quang học (OCR). Dữ liệu được lưu trữ chi tiết đến từng dòng sản phẩm (itemized lines), phân loại danh mục và lưu vết lịch sử giá.
2. **Cơ chế phân bổ công nợ linh hoạt:** Cho phép chia chi phí chi tiết theo từng món hàng (ai dùng món nào thì chỉ chịu tiền món đó, nhiều người cùng dùng thì chia đều thành tiền của dòng đó). Hỗ trợ cả 3 ngữ cảnh: *Cá nhân*, *Chia trực tiếp* (không cần nhóm) và *Không gian Nhóm*.
3. **Bảo mật dữ liệu và xử lý On-device:** Quá trình quét và trích xuất chữ từ ảnh hóa đơn bằng Google ML Kit được thực thi hoàn toàn cục bộ trên thiết bị di động, đảm bảo hình ảnh cá nhân không bao giờ bị tải lên dịch vụ đám mây công cộng bên ngoài.
4. **Tối ưu hóa đợt tất toán công nợ (Debt Simplification):** Tích hợp thuật toán bù trừ công nợ đa phương trong nhóm, chuyển đổi các khoản nợ chéo phức tạp thành số lượng giao dịch tối thiểu cần thực hiện. ExMa giữ vai trò điều phối đối soát, tuyệt đối không can thiệp giữ tiền hay vận hành ví điện tử.

<a id="23-rang-buoc-moi-truong-va-kien-truc-he-thong"></a>

### 2.3. Ràng buộc môi trường và kiến trúc hệ thống

- **Nền tảng thiết bị di động:** Phát triển trên framework Flutter/Dart, mục tiêu tương thích tối thiểu từ Android 8.0 (API level 26) trở lên.
- **Chế độ ngoại tuyến (Guest Mode):** Người dùng có thể sử dụng đầy đủ các tính năng lập hóa đơn, quét OCR và phân bổ trên bộ nhớ cục bộ (SQLite/SharedPreferences) mà không bắt buộc tạo tài khoản.
- **Hạ tầng Backend & Dữ liệu:** Khi cần cộng tác nhóm và đồng bộ hóa đám mây, hệ thống kết nối với REST API xây dựng trên nền Python/FastAPI, cơ sở dữ liệu quan hệ PostgreSQL, định dạng giao tiếp JSON qua HTTPS, chứng thực bằng JWT (JSON Web Tokens) và đóng gói container Docker trên môi trường Linux.
- **Đẩy thông báo thời gian thực:** Ứng dụng tích hợp Firebase Cloud Messaging (FCM) để cập nhật kịp thời khi có yêu cầu nhận món, lời mời nhóm hoặc xác nhận thanh toán.
- **Quy chuẩn đơn vị tiền tệ:** Tiền tệ chuẩn hóa là Việt Nam Đồng (VND), lưu trữ và tính toán dưới dạng số nguyên (integer) để loại bỏ hoàn toàn sai số dấu phẩy động.

<a id="24-doi-tuong-du-lieu-cot-loi-va-quan-he-thuc-the"></a>

### 2.4. Đối tượng dữ liệu cốt lõi và quan hệ thực thể

| Đối tượng dữ liệu | Các trường thông tin trọng yếu | Ý nghĩa và mối quan hệ nghiệp vụ |
| :--- | :--- | :--- |
| **Hóa đơn (Receipt)** | Mã định danh, Tên hóa đơn, Ngày mua, Nơi mua/Cửa hàng, Phạm vi (Cá nhân / Chia trực tiếp / Nhóm), Chủ hóa đơn, Người ứng tiền, Trạng thái (Nháp / Chờ duyệt / Đã chốt / Đã hủy), Ảnh đính kèm. | Thực thể trung tâm chứa nhiều dòng hàng. Chủ hóa đơn có toàn quyền biên tập và chốt. Người ứng tiền là đối tượng nhận hoàn trả công nợ. |
| **Dòng hàng & Phần dùng (Receipt Item & Share)** | Tên mặt hàng, Số lượng, Đơn giá, Thành tiền, Danh mục phân loại, Danh sách người thụ hưởng, Tỷ lệ/Số tiền phân bổ của từng người, Trạng thái duyệt. | Thuộc về một hóa đơn cụ thể. Một dòng có thể được gán cho một hoặc nhiều người. Tổng các phần dùng thành phần phải cân bằng chính xác với thành tiền dòng. |
| **Nhóm & Lời mời (Group & Invitation)** | Mã nhóm, Tên nhóm, Bối cảnh/Mô tả, Chủ nhóm, Danh sách thành viên, Trạng thái hoạt động (Hoạt động / Lưu trữ), Lời mời chờ duyệt. | Không gian quản lý các hóa đơn chung. Là căn cứ kiểm tra phân quyền truy cập, duyệt đề nghị chọn món và tổng hợp công nợ đa phương. |
| **Khoản công nợ (Debt Record)** | Mã công nợ, Bên có nghĩa vụ trả, Bên thụ hưởng nhận, Hóa đơn gốc liên kết, Số tiền gốc, Số tiền đã xác nhận, Dư nợ còn lại, Trạng thái (Chưa trả / Đang thanh toán / Đã tất toán). | Tách biệt nghĩa vụ tài chính theo hóa đơn với giao dịch thực tế bên ngoài. Hỗ trợ thanh toán từng phần hoặc tất toán toàn bộ. |
| **Phiếu tất toán (Settlement Batch)** | Mã đợt, Phạm vi (Theo cặp / Toàn nhóm), Danh sách hóa đơn nguồn được chọn, Thuật toán bù trừ áp dụng, Danh sách các lệnh chuyển tiền đề xuất. | Giữ nguyên vết truy xuất ngược từ các lệnh thanh toán về hóa đơn gốc. Tự động tính toán lại nếu có hóa đơn nguồn bị thay đổi trạng thái. |
| **Lịch sử điều chỉnh (Audit & Adjustment Log)** | Bản ghi nguồn, Người thực hiện, Thời điểm, Lý do điều chỉnh, Giá trị chênh lệch phát sinh, Trạng thái khoản hoàn. | Đảm bảo tính toàn vẹn và bất biến của dữ liệu kế toán; các giao dịch đã xác nhận nhận tiền không bị xóa mà được đối soát qua khoản chênh lệch. |

---

<a id="3-tong-quan-yeu-cau-he-thong"></a>

## 3. Tổng quan yêu cầu hệ thống

<a id="31-cac-ben-lien-quan-va-vai-tro-nguoi-dung"></a>

### 3.1. Các bên liên quan và vai trò người dùng

#### 3.1.1. Các bên liên quan dự án (Project Stakeholders)
- **Giảng viên hướng dẫn & Hội đồng đánh giá:** Giám sát tiến độ học phần, thẩm định tính chuẩn xác của tài liệu kỹ thuật và đánh giá chất lượng nghiệm thu sản phẩm cuối kỳ.
- **Nhóm phân tích & Phát triển (Nhóm 08):** Đảm nhiệm làm rõ yêu cầu nghiệp vụ, mô hình hóa hệ thống, thiết kế prototype tương tác và hiện thực hóa mã nguồn ứng dụng.
- **Nhóm kiểm thử chất lượng (QA/QC):** Thiết lập kịch bản kiểm thử, đối chiếu giao diện với đặc tả Use Case, phát hiện và kiểm soát các ca biên lỗi dữ liệu.

#### 3.1.2. Các vai trò nghiệp vụ trong ứng dụng (System Actor Roles)
- **Khách (Guest User):** Người dùng trải nghiệm không cần tài khoản, ghi chép hóa đơn cá nhân hoặc chia nhanh với dữ liệu lưu trên máy cục bộ.
- **Người dùng có tài khoản (Registered Member):** Đã hoàn tất xác thực, có khả năng tham gia nhóm, đồng bộ hóa dữ liệu lên máy chủ và nhận thông báo đẩy.
- **Chủ hóa đơn (Receipt Owner):** Người khởi tạo hóa đơn, có quyền chỉnh sửa dòng hàng, duyệt phần tự chọn món của thành viên, ra quyết định chốt hoặc hủy hóa đơn.
- **Người ứng tiền (Payer):** Thành viên trực tiếp chi trả cho hóa đơn tại thực tế (mặc định là Chủ hóa đơn, nhưng có thể chỉ định người khác). Là bên có quyền đòi nợ.
- **Người thụ hưởng (Beneficiary):** Thành viên tham gia sử dụng một hoặc nhiều món hàng trong hóa đơn và có nghĩa vụ hoàn trả phần chi phí tương ứng.
- **Chủ không gian nhóm (Group Admin):** Người sáng lập nhóm, quản lý thành viên, xử lý lời mời, phân quyền và lưu trữ/mở lại nhóm.
- **Bên trả tiền (Debtor) & Bên nhận tiền (Creditor):** Hai chủ thể trong quan hệ công nợ; Bên trả thực hiện chuyển khoản ngoài app rồi "Báo đã chuyển", Bên nhận kiểm tra số dư ngân hàng và "Xác nhận thực nhận".

---

<a id="32-yeu-cau-chuc-nang"></a>

### 3.2. Yêu cầu chức năng (Functional Requirements - FR)

Hệ thống yêu cầu chức năng được phân loại theo từng nhóm nghiệp vụ, gắn mã định danh chuẩn hóa:

| Mã yêu cầu | Tên chức năng | Tác nhân chính & Điều kiện tiên quyết | Mô tả hành vi & Tiêu chí nghiệm thu | Use Case ánh xạ |
| :--- | :--- | :--- | :--- | :---: |
| **FR-01a** | Trải nghiệm chế độ khách | Khách; mở ứng dụng ngoại tuyến. | Cho phép ghi chép nháp cục bộ, tính toán phân bổ; khi chọn tính năng nhóm hoặc đồng bộ, hệ thống hiển thị dẫn hướng đăng nhập/đăng ký. | U003 |
| **FR-01b** | Đăng nhập tài khoản | Người dùng; đã có tài khoản. | Hỗ trợ xác thực qua Email/Password hoặc Google OAuth (mô phỏng trên prototype). Đăng nhập thành công mở Trang chủ; thất bại giữ email và thông báo lỗi. | U003 |
| **FR-01c** | Đăng ký tài khoản mới | Người dùng mới; thông tin hợp lệ. | Nhập Tên, Email, Mật khẩu và xác thực. Cho phép tùy chọn chuyển đổi toàn bộ dữ liệu nháp cục bộ từ chế độ khách vào tài khoản mới. | U003 |
| **FR-01d** | Khôi phục & đặt lại mật khẩu | Người dùng quên thông tin đăng nhập. | Gửi email yêu cầu, nhập mã OTP 6 số xác thực. Mã đúng cho phép nhập mật khẩu mới; mã sai giữ giao diện; mã quá hạn cho phép gửi lại. | U015 |
| **FR-01e** | Quản lý hồ sơ & thông tin thanh toán | Người dùng có phiên làm việc hợp lệ. | Cập nhật tên hiển thị, ảnh đại diện, cấu hình số tài khoản ngân hàng và mã QR nhận tiền; hỗ trợ kết thúc phiên đăng xuất an toàn. | U016 |
| **FR-02a** | Tạo nhóm & xử lý lời mời | Người dùng có tài khoản. | Khởi tạo nhóm mới, tạo mã/liên kết mời. Thành viên nhận lời mời có thể chấp nhận để gia nhập hoặc từ chối; lời mời quá hạn/bị thu hồi hiển thị trạng thái vô hiệu. | U006 |
| **FR-02b** | Quản lý nhân sự nhóm | Chủ nhóm hoặc thành viên theo quyền. | Cho phép phân quyền, xóa thành viên khỏi nhóm; chủ nhóm phải bàn giao quyền quản trị trước khi rời nhóm; cảnh báo rõ nếu thành viên còn công nợ chưa giải quyết. | U006 |
| **FR-02c** | Lưu trữ & kích hoạt lại nhóm | Chủ nhóm. | Đưa nhóm vào trạng thái lưu trữ (đóng băng việc tạo hóa đơn/lời mời mới, giữ lịch sử đọc); hỗ trợ khôi phục kích hoạt lại trạng thái hoạt động bình thường. | U006 |
| **FR-03a** | Khởi tạo bản nháp hóa đơn | Khách hoặc người dùng tài khoản. | Hỗ trợ chọn phạm vi (Cá nhân, Nhóm, Chia trực tiếp); nhập thông tin tiêu đề, thời gian, cửa hàng, chỉ định người ứng tiền và các dòng sản phẩm. | U001 |
| **FR-03b** | Bỏ vào thùng rác & phục hồi nháp | Chủ bản nháp. | Hóa đơn nháp không dùng có thể chuyển vào Thùng rác; từ Thùng rác có thể chọn khôi phục về trạng thái nháp đang soạn hoặc xóa vĩnh viễn. Không tác động đến công nợ. | U013 |
| **FR-03c** | Phân loại danh mục tự động | Chủ hóa đơn; sau bước quét OCR. | Tự động phân tích từ khóa tên sản phẩm để đề xuất danh mục chi tiêu (Ăn uống, Mua sắm, Di chuyển...); người dùng có quyền chỉnh sửa lại danh mục thủ công. | U004 |
| **FR-04a** | Gán người thụ hưởng trực tiếp | Chủ hóa đơn. | Cho phép gán một hoặc nhiều thành viên cho từng món hàng; hệ thống tự động chia đều tiền món cho số người được chọn; phần người ứng tự dùng không sinh nợ. | U001 |
| **FR-04b** | Thành viên tự chọn & chủ duyệt | Thành viên nhóm & Chủ hóa đơn. | Chủ hóa đơn gửi bản nháp vào nhóm; các thành viên tự tick chọn món đã dùng; chủ hóa đơn xem xét, phê duyệt hoặc điều chỉnh lại trước khi chốt hóa đơn. | U005 |
| **FR-04c** | Chốt hóa đơn chính thức | Chủ hóa đơn; dữ liệu đã đầy đủ. | Kiểm tra tính hợp lệ toàn vẹn của dữ liệu và phân bổ; xác nhận chuyển trạng thái thành "Đã chốt"; chính thức tạo các khoản công nợ và ghi nhận lịch sử chi tiêu. | U001 |
| **FR-04d** | Gợi ý người thụ hưởng thông minh | Chủ hóa đơn; có lịch sử chia món. | Đề xuất nhanh các thành viên thường cùng chia món hàng tương tự dựa trên lịch sử cục bộ, giúp tiết kiệm thời gian thao tác. | U001 |
| **FR-05a** | Tra cứu & bộ lọc hóa đơn | Người dùng có quyền truy cập dữ liệu. | Tìm kiếm theo từ khóa tên hóa đơn/cửa hàng; bộ lọc đa tiêu chí theo khoảng thời gian, nhóm, cá nhân liên quan và trạng thái công nợ; giữ nguyên bộ lọc khi quay lại. | U007 |
| **FR-05b** | Điều chỉnh hóa đơn sau chốt | Chủ hóa đơn. | Cho phép cập nhật lại tỷ lệ chia hoặc giá trị; hệ thống tự động tính toán chênh lệch công nợ mới so với cũ, bảo toàn các giao dịch đã thực nhận trước đó. | U010 |
| **FR-05c** | Hủy bỏ hóa đơn đã chốt | Chủ hóa đơn. | Đưa hóa đơn về trạng thái Đã hủy kèm lý do bắt buộc; vô hiệu hóa các khoản nợ chưa thanh toán; nếu đã có tiền thực nhận, hệ thống tạo nghĩa vụ hoàn tiền riêng. | U017 |
| **FR-05d** | Quản lý & thu hồi liên kết xem | Chủ hóa đơn. | Tạo liên kết chia sẻ hóa đơn dạng chỉ đọc; cho phép thu hồi hiệu lực liên kết bất kỳ lúc nào để bảo mật thông tin tài chính. | U014 |
| **FR-06a** | Lọc nguồn hóa đơn tất toán | Người dùng có tài khoản. | Hiển thị danh sách các hóa đơn đã chốt, còn dư nợ hợp lệ; cho phép chọn phạm vi tất toán theo từng cá nhân (theo cặp) hoặc toàn bộ không gian nhóm. | U008 |
| **FR-06b** | Tính toán & duyệt phương án tất toán | Người lập đợt tất toán. | Ứng dụng thuật toán bù trừ công nợ tối ưu để đưa ra danh sách các lệnh chuyển khoản tinh gọn nhất; hiển thị rõ chi tiết hóa đơn căn cứ trước khi tạo đợt. | U008 |
| **FR-07a** | Truy xuất thông tin thanh toán | Bên trả tiền (người nợ). | Hiển thị thông tin tài khoản ngân hàng, mã VietQR của người nhận để thanh toán qua app ngân hàng bên ngoài ExMa. | U009 |
| **FR-07b** | Báo đã chuyển tiền | Bên trả tiền. | Người trả đánh dấu đã chuyển khoản thành công; chuyển trạng thái khoản nợ sang "Đang thanh toán" để chờ người nhận đối soát; số dư nợ chưa giảm ở bước này. | U009 |
| **FR-07c** | Xác nhận thực nhận tiền | Bên nhận tiền. | Sau khi kiểm tra tài khoản ngân hàng, người nhận xác nhận số tiền thực nhận; hệ thống ghi nhận giảm trừ dư nợ tương ứng hoặc đóng hẳn khoản nợ nếu đã đủ. | U002 |
| **FR-07d** | Báo chưa nhận được tiền | Bên nhận tiền; chưa thấy biến động số dư. | Thông báo trạng thái chưa thấy tiền để hai bên liên hệ đối chiếu lại; bảo lưu trạng thái và giá trị công nợ hiện hữu. | U002 |
| **FR-08a** | Chụp & nhận diện ảnh hóa đơn | Chủ hóa đơn; cấp quyền máy ảnh/thư viện. | Tích hợp Google ML Kit bóc tách văn bản cục bộ trên điện thoại; nhận diện tiêu đề, danh sách dòng, số lượng, đơn giá và tổng số tiền. | U004 |
| **FR-08b** | Rà soát & hiệu chỉnh kết quả OCR | Chủ hóa đơn. | So sánh dòng nhận dạng với hình ảnh gốc; nổi cảnh báo khi tổng các dòng lệch với tổng in trên biên lai; cho phép sửa, thêm, xóa dòng trước khi nạp vào nháp. | U004 |
| **FR-09a** | Thống kê chi tiêu đa chiều | Người dùng. | Tổng hợp tổng chi phí cá nhân thực tế sử dụng theo mốc thời gian (tháng, tuần) và danh mục hàng hóa; tách bạch rõ số tiền bản thân dùng với số tiền đã ứng hộ. | U011 |
| **FR-09b** | Truy vết nguồn gốc chi tiêu | Người dùng. | Từ một danh mục chi tiêu hoặc báo cáo tháng, cho phép nhấn vào từng dòng để mở ngược lại hóa đơn nguồn gốc phát sinh chi phí. | U011 |
| **FR-10a** | Quản lý hộp thư thông báo | Người dùng có tài khoản. | Hiển thị các biến động liên quan (lời mời nhóm, yêu cầu chọn món, báo chuyển tiền, xác nhận nợ) theo trình tự mới nhất; hỗ trợ đánh dấu đã đọc. | U012 |
| **FR-10b** | Điều hướng theo ngữ cảnh thông báo | Người dùng. | Nhấp vào thông báo sẽ dẫn trực tiếp đến đúng màn hình nghiệp vụ cần xử lý, có kiểm tra lại tính hợp lệ của quyền truy cập tại thời điểm mở. | U012 |
| **FR-11a** | Tìm kiếm tổng hợp toàn ứng dụng | Người dùng. | Cho phép tìm nhanh nhóm, bạn bè, hóa đơn hoặc mặt hàng từ thanh tìm kiếm trung tâm trên Trang chủ. | U007 |
| **FR-11b** | Tra cứu lịch sử giá & mặt hàng | Người dùng. | Tìm kiếm theo tên sản phẩm (hỗ trợ gõ không dấu, gần đúng); liệt kê lịch sử các lần mua sắm trước đây kèm thời gian, địa điểm và biến động đơn giá. | U011 |

---

<a id="33-yeu-cau-phi-chuc-nang"></a>

### 3.3. Yêu cầu phi chức năng (Non-Functional Requirements - NFR)

| Mã yêu cầu | Nhóm thuộc tính | Tiêu chuẩn kỹ thuật & Tiêu chí nghiệm thu kiểm thử |
| :--- | :--- | :--- |
| **NFR-01** | **Bảo mật & Kiểm soát truy cập (Security & Authorization)** | Mọi thao tác đọc/ghi dữ liệu đều phải kiểm tra quyền hạn (Role-based & Contextual) tại thời điểm thực thi. Người dùng bị xóa khỏi nhóm hoặc mất quyền liên kết chia sẻ sẽ lập tức bị chặn xem chi tiết và nhận thông báo phù hợp; không để lộ thông tin tài chính qua API trái phép. |
| **NFR-02** | **Toàn vẹn dữ liệu tài chính (Financial Data Integrity)** | Đảm bảo tính cân bằng tuyệt đối: Tổng phần phân bổ của các cá nhân trên từng dòng phải bằng chính xác thành tiền của dòng đó; Tổng vị thế công nợ ròng trong đợt tất toán nhóm phải bằng 0. Mỗi giao dịch xác nhận tiền chỉ được ghi nhận đúng một lần (Idempotency), không xảy ra tình trạng trừ nợ kép. |
| **NFR-03** | **Khả năng sử dụng & Khả năng tiếp cận (Usability & Accessibility)** | Giao diện tối ưu hóa cho màn hình di động, đáp ứng kích thước chiều rộng tối thiểu 320px không bị vỡ layout; các nút bấm có diện tích tiếp xúc tối thiểu 48x48dp; hiển thị rõ ràng thông điệp cảnh báo nguy hiểm trước các hành động hủy/xóa; phân biệt rành mạch giữa các trạng thái màu sắc. |
| **NFR-04** | **Độ tin cậy & Chịu lỗi gián đoạn (Reliability & Fault Tolerance)** | Khi ứng dụng bị tắt đột ngột (crash/force close) hoặc mất kết nối mạng giữa lúc soạn thảo hóa đơn/rà soát OCR, dữ liệu đã nhập phải được tự động lưu vào bộ nhớ tạm cục bộ để người dùng tiếp tục công việc khi mở lại mà không bị mất tiến trình. |
| **NFR-05** | **Hiệu năng bóc tách OCR (OCR Performance)** | Tốc độ nhận diện ký tự quang học qua Google ML Kit trên thiết bị di động đạt ngưỡng trung bình dưới 3 giây đối với ảnh chụp hóa đơn tiêu chuẩn (đủ sáng, độ phân giải từ 1080p trở lên, không rung nhòe nghiêm trọng). |
| **NFR-06** | **Quyền riêng tư dữ liệu hình ảnh (Data Privacy)** | Xử lý nhận dạng hình ảnh diễn ra hoàn toàn On-device. Ảnh chụp hóa đơn không bị tải lên các máy chủ phân tích của bên thứ ba, bảo vệ tối đa thông tin tiêu dùng nhạy cảm của khách hàng. |
| **NFR-07** | **Khả năng tương thích nền tảng (Platform Compatibility)** | Ứng dụng hoạt động ổn định, mượt mà trên hệ điều hành Android từ phiên bản 8.0 (Oreo) đến Android 14 mới nhất; dung lượng cài đặt file APK tối ưu dưới 150MB; mức tiêu thụ bộ nhớ RAM vận hành dưới 250MB. |

---

<a id="34-quy-tac-nghiep-vu-nen-tang"></a>

### 3.4. Quy tắc nghiệp vụ nền tảng (Business Rules - BR)

- **BR-01 (Toàn vẹn phân bổ và xử lý làm tròn tiền VND):**
  - Mọi giá trị tiền tệ trong hệ thống được định dạng bằng số nguyên dương (đơn vị: Đồng - VND).
  - Thành tiền của một dòng hàng: $ItemTotal = UnitPrice \times Quantity$.
  - Khi một dòng hàng có giá trị $ItemTotal$ được chia cho $M$ thành viên, phần cơ sở mỗi người chịu là $BaseShare = \lfloor ItemTotal / M \rfloor$. Phần dư đồng dư $Remainder = ItemTotal - (BaseShare \times M)$ sẽ được phân bổ tuần tự cho các thành viên theo thứ tự ưu tiên xác định (ví dụ: người ứng tiền hoặc theo thứ tự danh sách ổn định) sao cho:
    $$\sum_{i=1}^{M} Share_i = ItemTotal$$
- **BR-02 (Tách biệt chi phí sử dụng và nghĩa vụ công nợ):**
  - Chi tiêu thực tế của một cá nhân là tổng giá trị các phần hàng hóa mà cá nhân đó trực tiếp thụ hưởng, cộng dồn theo ngày mua thực tế trên hóa đơn.
  - Số tiền một thành viên ứng trước cho hóa đơn không được tính là chi tiêu nếu người đó không trực tiếp dùng món. Phần người ứng tự tiêu dùng được hạch toán vào chi tiêu cá nhân; chỉ phần ứng hộ cho người khác mới phát sinh khoản công nợ cần đòi.
  - Các bản nháp, bản nháp trong thùng rác và hóa đơn đã hủy tuyệt đối không được đưa vào thống kê chi tiêu chính thức hay đợt tất toán.
- **BR-03 (Điều kiện ràng buộc của nguồn tất toán):**
  - Chỉ những hóa đơn ở trạng thái "Đã chốt", còn hiệu lực pháp lý và còn dư nợ lớn hơn 0 mới đủ điều kiện được đưa vào lập đợt tất toán.
  - Khi thực hiện tất toán theo cặp cá nhân (A và B), các nghĩa vụ nợ của A hoặc B đối với các thành viên khác ngoài cặp vẫn giữ nguyên trạng thái mở.
- **BR-04 (Quy trình hạch toán thanh toán hai bước độc lập):**
  - Thao tác "Báo đã chuyển" từ bên trả tiền chỉ có ý nghĩa chuyển trạng thái khoản nợ sang "Đang thanh toán" để phát tín hiệu đối soát, hoàn toàn không làm giảm số dư nợ của khoản nợ đó.
  - Chỉ khi bên nhận tiền thực hiện thao tác "Xác nhận thực nhận" thì số dư nợ mới được khấu trừ tương ứng với số tiền thực tế nhận được.
  - Trong trường hợp nhận thiếu (thực nhận < số tiền nợ), phần chênh lệch còn lại tiếp tục được duy trì ở trạng thái nợ để thanh toán đợt sau.
- **BR-05 (Bảo toàn lịch sử kế toán khi điều chỉnh hoặc hủy hóa đơn):**
  - Nếu hóa đơn có khoản nợ đang ở trạng thái "Đang thanh toán", hệ thống yêu cầu giải quyết dứt điểm đối soát khoản nợ đó trước khi cho phép chỉnh sửa phân bổ hóa đơn.
  - Đối với hóa đơn đã từng ghi nhận giao dịch "Đã thực nhận tiền", hành động điều chỉnh phân bổ hoặc hủy hóa đơn không được xóa đè các giao dịch cũ. Thay vào đó, hệ thống giữ nguyên chứng từ lịch sử và tự động sinh ra một khoản điều chỉnh nợ mới (hoặc khoản hoàn trả tiền) để hai bên thanh toán phần chênh lệch.
- **BR-06 (Tính kế thừa và bất biến của dữ liệu lịch sử nhóm):**
  - Khi một nhóm bị đưa vào trạng thái "Lưu trữ", toàn bộ dữ liệu lịch sử hóa đơn và công nợ vẫn được bảo lưu ở chế độ chỉ đọc.
  - Việc một thành viên rời nhóm hoặc bị chủ nhóm gỡ ra chỉ làm chấm dứt quyền tham gia vào các hóa đơn mới trong tương lai. Các hóa đơn và nghĩa vụ công nợ phát sinh trong quá khứ liên quan đến thành viên này vẫn giữ nguyên hiệu lực và có thể truy cập qua trang công nợ cá nhân.

---

<a id="35-vong-doi-thuc-the-va-dieu-kien-chuyen-trang-thai"></a>

### 3.5. Vòng đời thực thể và điều kiện chuyển trạng thái

```mermaid
stateDiagram-v2
    [*] --> SoanThao: Khởi tạo nháp (Thủ công / OCR)
    
    state "Hóa đơn nháp" as SoanThao {
        [*] --> DangNhap: Nhập thông tin & dòng hàng
        DangNhap --> ThungRac: Bỏ bản nháp
        ThungRac --> DangNhap: Khôi phục bản nháp
    }

    DangNhap --> ChoPhanDung: Gửi nhóm nhờ chọn món (Tùy chọn)
    ChoPhanDung --> SanSangChot: Đã duyệt đủ phần dùng
    DangNhap --> SanSangChot: Tự gán người dùng đủ
    
    SanSangChot --> DaChot: Chủ hóa đơn nhấn Chốt
    
    state "Hóa đơn chính thức" as ChinhThuc {
        DaChot --> DieuChinh: Chỉnh sửa phân bổ sau chốt
        DieuChinh --> DaChot: Ghi nhận chênh lệch nợ
        DaChot --> DaHuy: Chủ xác nhận Hủy hóa đơn
    }
    
    DaHuy --> [*]
```

#### Bảng chi tiết chuyển đổi trạng thái thực thể:

| Thực thể nghiệp vụ | Trạng thái hiện tại | Trạng thái đích | Sự kiện / Điều kiện kích hoạt | Phản hồi hệ thống và Hệ quả dữ liệu |
| :--- | :--- | :--- | :--- | :--- |
| **Bản nháp hóa đơn** | Đang soạn thảo | Thùng rác (Đã bỏ) | Người dùng chọn "Bỏ bản nháp" và xác nhận. | Di chuyển hóa đơn khỏi danh sách hoạt động vào Thùng rác; chưa sinh công nợ; không tính vào chi tiêu. |
| **Bản nháp hóa đơn** | Thùng rác | Đang soạn thảo | Người dùng nhấn "Khôi phục" từ chi tiết trong Thùng rác. | Trả bản nháp về Kho hóa đơn với nguyên vẹn các dòng hàng và người được gán trước đó. |
| **Hóa đơn nhóm** | Đang soạn thảo | Chờ phần sử dụng | Chủ hóa đơn nhấn "Gửi yêu cầu chọn món vào nhóm". | Khóa quyền sửa tạm thời của chủ; mở quyền tick chọn món cho các thành viên trong nhóm; gửi thông báo đẩy. |
| **Hóa đơn nhóm** | Chờ phần sử dụng | Sẵn sàng chốt | Các thành viên đã gửi xong và Chủ duyệt hết các phần. | Tổng hợp tỷ lệ phân bổ hoàn chỉnh; kiểm tra không còn dòng nào bị mồ côi người dùng. |
| **Hóa đơn** | Sẵn sàng chốt | Đã chốt (Chính thức) | Chủ hóa đơn kiểm tra bản xem trước và nhấn "Chốt hóa đơn". | Tạo các bản ghi công nợ chính thức cho người thụ hưởng; cập nhật số liệu báo cáo chi tiêu; gửi thông báo cho bên liên quan. |
| **Khoản công nợ** | Chưa thanh toán | Đang thanh toán | Bên trả tiền bấm nút "Báo đã chuyển". | Đánh dấu khoản nợ đang chờ xác nhận; gửi thông báo cho bên nhận; số dư nợ chưa thay đổi. |
| **Khoản công nợ** | Đang thanh toán | Đã tất toán (Đóng) | Bên nhận tiền xác nhận đã nhận đủ 100% số tiền. | Chuyển trạng thái khoản nợ sang hoàn tất; cập nhật tiến độ thanh toán của đợt tất toán. |
| **Khoản công nợ** | Đang thanh toán | Còn dư nợ | Bên nhận xác nhận chỉ nhận được một phần số tiền. | Ghi giảm trừ dư nợ bằng đúng số thực nhận; duy trì khoản nợ với số dư mới; lưu nhật ký thanh toán từng phần. |
| **Khoản công nợ** | Đang thanh toán | Chưa thanh toán | Bên nhận nhấn "Chưa thấy tiền" hoặc Bên trả rút lại báo chuyển. | Đưa trạng thái về lại ban đầu; bảo lưu nguyên vẹn số dư nợ để tiếp tục đối soát ngoài đời thực. |

---

<a id="36-ma-tran-kiem-soat-truy-cap-va-phan-quyen-theo-ngu-canh"></a>

### 3.6. Ma trận kiểm soát truy cập và phân quyền theo ngữ cảnh

Hệ thống áp dụng mô hình phân quyền chặt chẽ theo vai trò thực tế của người dùng đối với từng đối tượng dữ liệu cụ thể tại thời điểm phát sinh yêu cầu:

| Chức năng / Hành động | Khách (Guest) | Thành viên thường | Người thụ hưởng | Người ứng tiền | Chủ hóa đơn | Chủ không gian nhóm |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Tạo bản nháp cá nhân / Chia trực tiếp | ✓ (Cục bộ) | ✓ | ✓ | ✓ | ✓ | ✓ |
| Tạo bản nháp hóa đơn trong Nhóm | ✗ | ✓ | ✓ | ✓ | ✓ | ✓ |
| Thêm, sửa, xóa dòng hàng trên nháp | ✓ (Nháp mình) | ✗ | ✗ | ✗ | ✓ | ✗ |
| Tự chọn món mình dùng trên nháp nhóm | ✗ | ✗ | ✓ | ✗ | ✗ | ✗ |
| Phê duyệt danh sách chọn món của nhóm | ✗ | ✗ | ✗ | ✗ | ✓ | ✗ |
| Chốt hóa đơn chính thức | ✓ (Nháp mình) | ✗ | ✗ | ✗ | ✓ | ✗ |
| Điều chỉnh phân bổ hoặc Hủy sau chốt | ✗ | ✗ | ✗ | ✗ | ✓ | ✗ |
| Xem chi tiết hóa đơn | ✓ (Hóa đơn mình) | ✓ (Nếu cùng nhóm) | ✓ | ✓ | ✓ | ✓ |
| Báo đã chuyển tiền | ✗ | ✗ | ✓ (Nếu nợ) | ✗ | ✗ | ✗ |
| Xác nhận thực nhận tiền | ✗ | ✗ | ✗ | ✓ | ✗ | ✗ |
| Mời / Xóa thành viên nhóm | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ |
| Lưu trữ / Kích hoạt lại nhóm | ✗ | ✗ | ✗ | ✗ | ✗ | ✓ |
| Thu hồi liên kết chia sẻ hóa đơn | ✗ | ✗ | ✗ | ✗ | ✓ | ✗ |

---

<a id="4-dac-ta-yeu-cau-chi-tiet"></a>

## 4. Đặc tả yêu cầu chi tiết (Use Case Specifications)

<a id="41-so-do-use-case-tong-quat"></a>

### 4.1. Sơ đồ Use Case tổng quát

Hệ thống ExMa được cấu trúc thành 3 phân hệ nghiệp vụ chính:

#### 4.1.1. Phân hệ 1: Tài khoản, Định danh và Không gian nhóm
Bao gồm các chức năng từ trải nghiệm khách ngoại tuyến, đăng ký/đăng nhập, đặt lại mật khẩu, quản lý hồ sơ cá nhân, thiết lập mã QR thanh toán đến quản trị vòng đời nhóm.

![Hình 4.1. Sơ đồ Use Case Phân hệ Tài khoản và Không gian nhóm](../images/VoDinhTruong/use-case-tai-khoan.svg)

#### 4.1.2. Phân hệ 2: Quản lý Hóa đơn, Nhận diện OCR và Phân bổ chi phí
Bao gồm quy trình khởi tạo nháp, chụp quét ảnh qua Google ML Kit, đối soát sai lệch tổng tiền, gán người thụ hưởng, quy trình thành viên tự chọn món và chủ duyệt trước khi chốt.

![Hình 4.2. Sơ đồ Use Case Phân hệ Hóa đơn và Phân bổ](../images/VoDinhTruong/use-case-hoa-don.svg)

#### 4.1.3. Phân hệ 3: Công nợ, Tối ưu tất toán và Lịch sử đối soát
Bao gồm theo dõi nợ 2 chiều (Cần trả / Cần nhận), giải thuật tối ưu hóa giảm số lần chuyển tiền, quy trình báo chuyển tiền - xác nhận thực nhận hai bước và xử lý hoàn tiền điều chỉnh.

![Hình 4.3. Sơ đồ Use Case Phân hệ Công nợ và Tất toán](../images/VoDinhTruong/use-case-cong-no.svg)

---

<a id="42-dac-ta-cac-use-case-cot-loi"></a>

### 4.2. Đặc tả các Use Case cốt lõi

<a id="u001--lap-va-chot-hoa-don-chia-mon"></a>

#### U001 · Lập và chốt hóa đơn chia món

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U001** |
| **Tên Use Case** | **Lập và chốt hóa đơn chia món** |
| **Mục đích / Tóm tắt** | Cho phép chủ hóa đơn thiết lập một hóa đơn đầy đủ các dòng hàng, phân bổ người dùng cho từng món và chính thức chốt để phát sinh công nợ hợp lệ. |
| **Tác nhân chính** | Chủ hóa đơn (Khách hoặc Người dùng có tài khoản) |
| **Tiền điều kiện** | Người dùng mở ứng dụng; nếu chọn phạm vi Nhóm thì phải là thành viên hợp lệ của nhóm đó. |
| **Hậu điều kiện** | Hóa đơn chuyển sang trạng thái "Đã chốt"; các khoản công nợ của những người thụ hưởng được ghi nhận vào hệ thống; cập nhật số liệu chi tiêu. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng nhấn nút tạo mới **(+)** trên thanh điều hướng và chọn **Nhập thủ công**.<br>2. Hệ thống hiển thị biểu mẫu. Người dùng chọn phạm vi (*Cá nhân*, *Chia trực tiếp* hoặc *Nhóm*); nhập tên hóa đơn, ngày mua, địa điểm mua.<br>3. Hệ thống lưu bản nháp tạm thời. Người dùng lần lượt thêm các dòng hàng hóa: nhập tên sản phẩm, đơn giá và số lượng.<br>4. Hệ thống tự động tính thành tiền từng dòng. Người dùng xác nhận người ứng tiền (mặc định là chính mình) và tiến hành gán người thụ hưởng cho từng dòng.<br>5. Hệ thống tính toán phân bổ, hiển thị tổng tiền hóa đơn, phần tiền người ứng tự dùng và chi tiết số tiền các thành viên khác phải trả.<br>6. Người dùng kiểm tra tổng thể tại màn hình xem trước và chọn **Chốt hóa đơn**.<br>7. Hệ thống kiểm tra lại tính toàn vẹn dữ liệu, phân quyền và phiên bản nguồn trước khi xác nhận ghi nhận.<br>8. Hệ thống hiển thị chi tiết hóa đơn đã chốt và tự động cập nhật công nợ tương ứng của các thành viên liên quan. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **1a. Khởi tạo từ ảnh chụp:** Hệ thống kích hoạt U004 (Quét OCR), sau khi rà soát dữ liệu sẽ tự động điền vào bước 4 của luồng này.<br>**4a. Thu thập phần dùng từ nhóm:** Nếu chủ hóa đơn chưa rõ ai dùng món nào, chọn kích hoạt U005 để các thành viên tự tick chọn, sau đó quay lại hoàn tất luồng.<br>**5a. Dữ liệu chưa hoàn thiện:** Nếu có dòng hàng chưa có người thụ hưởng hoặc để trống trường bắt buộc, hệ thống báo đỏ tại vị trí lỗi và khóa nút Chốt.<br>**6a. Chỉnh sửa lại phân bổ:** Người dùng chọn quay lại các bước trước, hệ thống giữ nguyên các dữ liệu đã nhập để chỉnh sửa.<br>**7a. Xung đột phiên bản / Mất quyền:** Nếu thông tin nhóm bị thay đổi hoặc thành viên bị xóa trong lúc soạn thảo, hệ thống cảnh báo và yêu cầu tải lại dữ liệu mới nhất. |
| **Ràng buộc phi chức năng** | Đáp ứng NFR-01, NFR-02, NFR-04. Tuân thủ nghiêm ngặt quy tắc nghiệp vụ BR-01 và BR-02. Đảm bảo tính Idempotency: nếu bấm nút Chốt nhiều lần do mạng chậm, hệ thống chỉ tạo duy nhất 1 hóa đơn. |
| **Yêu cầu chức năng liên quan** | FR-03a, FR-04a, FR-04c, FR-04d |

---

<a id="u002--xac-nhan-thuc-nhan-khoan-chuyen-tien"></a>

#### U002 · Xác nhận thực nhận khoản chuyển tiền

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U002** |
| **Tên Use Case** | **Xác nhận thực nhận khoản chuyển tiền** |
| **Mục đích / Tóm tắt** | Cho phép người nhận tiền đối soát giao dịch ngân hàng bên ngoài và chính thức ghi giảm trừ dư nợ trong ứng dụng ExMa. |
| **Tác nhân chính** | Bên nhận tiền (Creditor - thường là người đã ứng tiền) |
| **Tiền điều kiện** | Khoản nợ đang ở trạng thái "Đang thanh toán" (Bên trả đã bấm Báo đã chuyển) hoặc Bên nhận chủ động mở khoản nợ cần thu. |
| **Hậu điều kiện** | Lưu vết số tiền thực nhận; giảm trừ dư nợ tương ứng hoặc đóng hoàn toàn khoản nợ nếu đã nhận đủ 100%. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người nhận mở mục **Công nợ (Cần nhận)** hoặc mở từ thông báo báo chuyển tiền.<br>2. Hệ thống kiểm tra quyền hạn, hiển thị tên người trả, số tiền được báo chuyển, dư nợ hiện tại và các hóa đơn gốc liên quan.<br>3. Người nhận kiểm tra tài khoản ngân hàng thực tế, đối chiếu đúng số tiền và chọn xác nhận nhận tiền.<br>4. Hệ thống hiển thị hộp thoại xác nhận số tiền sẽ ghi nhận và số dư nợ còn lại dự kiến.<br>5. Người nhận xác nhận đồng ý. Hệ thống kiểm tra phiên bản dữ liệu và ghi nhận số tiền thực nhận.<br>6. Hệ thống cập nhật trạng thái khoản nợ sang "Đã tất toán" (nếu đủ) và lưu vào lịch sử đối soát. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **3a. Chưa thấy tiền vào tài khoản:** Người nhận chọn **Chưa thấy tiền**. Hệ thống cập nhật trạng thái cảnh báo để hai bên kiểm tra lại, số dư nợ và nghĩa vụ trả tiền giữ nguyên 100%.<br>**4a. Thực nhận một phần (Nhận thiếu):** Người nhận nhập số tiền thực tế nhận được (ví dụ nhận 100.000 ₫ trên khoản nợ 180.000 ₫). Sau bước 5, hệ thống ghi nhận đã nhận 100.000 ₫ và duy trì khoản nợ mở với số dư còn lại là 80.000 ₫.<br>**5a. Dư nợ đã bị thay đổi trước đó:** Nếu khoản nợ đã được cập nhật bởi một phiên thao tác khác, hệ thống dừng xử lý và hiển thị số liệu mới nhất để người dùng đối chiếu lại.<br>**6a. Mất kết nối mạng:** Hệ thống lưu yêu cầu vào hàng đợi cục bộ và kiểm tra trạng thái máy chủ trước khi gửi lại để tránh bị trừ nợ 2 lần. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Tuân thủ quy tắc BR-04. Thao tác ghi nhận phải đảm bảo tính nguyên tử (atomic). |
| **Yêu cầu chức năng liên quan** | FR-07c, FR-07d |

---

<a id="u003--khoi-tao-truy-cap-va-dang-ky-tai-khoan"></a>

#### U003 · Khởi tạo truy cập và đăng ký tài khoản

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U003** |
| **Tên Use Case** | **Khởi tạo truy cập và đăng ký tài khoản** |
| **Mục đích / Tóm tắt** | Cung cấp lối vào linh hoạt cho người dùng: dùng thử ngay dưới chế độ khách offline hoặc đăng ký/đăng nhập tài khoản để đồng bộ hóa và làm việc nhóm. |
| **Tác nhân chính** | Khách vãng lai, Người dùng đã có tài khoản |
| **Tiền điều kiện** | Ứng dụng đã được cài đặt và khởi chạy trên thiết bị di động. |
| **Hậu điều kiện** | Người dùng bước vào không gian làm việc cục bộ (Khách) hoặc phiên làm việc đã xác thực JWT (Tài khoản). |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng mở ứng dụng, màn hình chào mừng hiển thị giới thiệu các tính năng nổi bật của ExMa.<br>2. Giao diện cung cấp các lựa chọn: Đăng nhập (Email/Password), Đăng nhập Google, Đăng ký mới hoặc Dùng thử không cần tài khoản.<br>3. Người dùng nhập thông tin đăng nhập/đăng ký tương ứng và gửi yêu cầu.<br>4. Hệ thống xác thực thông tin, cấp phát phiên làm việc và điều hướng thẳng vào **Trang chủ**. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Chọn chế độ Dùng thử (Khách):** Ứng dụng kích hoạt cơ sở dữ liệu SQLite cục bộ, người dùng vào ngay Trang chủ mà không cần internet. Khi bấm vào tính năng Nhóm/Đồng bộ, hệ thống hiển thị nhắc nhở đăng ký.<br>**2b. Chuyển đổi dữ liệu từ Khách lên Tài khoản:** Sau khi đăng ký tài khoản thành công từ chế độ khách, hệ thống hiển thị tùy chọn: "Bạn có muốn đồng bộ các hóa đơn đã tạo trước đó lên tài khoản mới không?". Nếu chọn có, toàn bộ dữ liệu cục bộ được nạp lên máy chủ.<br>**3a. Thông tin sai / Không đúng định dạng:** Hệ thống viền đỏ trường bị lỗi (email không hợp lệ, mật khẩu quá ngắn) và giữ nguyên thông tin để người dùng sửa lại. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03, NFR-04. |
| **Yêu cầu chức năng liên quan** | FR-01a, FR-01b, FR-01c |

---

<a id="u004--quet-ocr-va-ra-soat-boc-tach-du-lieu"></a>

#### U004 · Quét OCR và rà soát bóc tách dữ liệu

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U004** |
| **Tên Use Case** | **Quét OCR và rà soát bóc tách dữ liệu** |
| **Mục đích / Tóm tắt** | Bóc tách thông tin từ ảnh chụp hóa đơn bằng Google ML Kit on-device và cung cấp giao diện rà soát chỉnh sửa đối chiếu trực quan với ảnh gốc. |
| **Tác nhân chính** | Chủ hóa đơn |
| **Tiền điều kiện** | Thiết bị có camera hoặc có sẵn ảnh hóa đơn trong thư viện ảnh; đã cấp quyền truy cập phương tiện. |
| **Hậu điều kiện** | Dữ liệu dòng hàng đã qua đối soát được nạp an toàn vào bản nháp hóa đơn để chuẩn bị phân bổ. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng nhấn nút **(+)** và chọn tính năng **Quét hóa đơn**.<br>2. Ứng dụng hiển thị khung chụp ảnh hoặc cho phép chọn ảnh từ thư viện thiết bị.<br>3. Google ML Kit thực hiện trích xuất văn bản (Text Recognition) On-device và thuật toán bóc tách cấu trúc các dòng.<br>4. Hệ thống chuyển sang màn hình **Rà soát hóa đơn (S11)**, liệt kê danh sách các món đọc được gồm tên, số lượng, đơn giá và tính ra thành tiền.<br>5. Nếu tổng các dòng đọc được bị lệch so với tổng số tiền in trên hóa đơn, hệ thống làm nổi bật cảnh báo chênh lệch màu vàng ở đầu trang.<br>6. Người dùng nhấn vào dòng bị sai sót để sửa lại tên, số lượng, đơn giá hoặc bấm thêm dòng mới nếu bị thiếu.<br>7. Hệ thống tự động tính toán lại thành tiền và tổng sau mỗi lượt chỉnh sửa.<br>8. Người dùng nhấn **Tiếp tục** để chuyển toàn bộ dữ liệu đã chuẩn hóa sang bước gán người thụ hưởng (U001). |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Từ chối quyền Camera:** Hệ thống hiển thị hướng dẫn cấp quyền trong Cài đặt thiết bị hoặc gợi ý chuyển sang chọn ảnh từ thư viện/nhập tay.<br>**3a. Ảnh mờ / Không nhận diện được chữ:** Hệ thống thông báo ảnh không đạt chất lượng và đề xuất chụp lại góc thẳng hơn, đủ sáng hơn.<br>**6a. Loại bỏ dòng không phải hàng hóa (Thuế, phí dịch vụ, text rác):** Người dùng vuốt xóa dòng thừa để đảm bảo danh sách chỉ chứa các sản phẩm thực tế cần chia. |
| **Ràng buộc phi chức năng** | NFR-03, NFR-05 (xử lý dưới 3 giây), NFR-06 (ảnh không gửi lên đám mây). |
| **Yêu cầu chức năng liên quan** | FR-03c, FR-08a, FR-08b |

---

<a id="u005--gui-de-nghi-va-duyet-phan-su-dung-dong-hang"></a>

#### U005 · Gửi đề nghị và duyệt phần sử dụng dòng hàng

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U005** |
| **Tên Use Case** | **Gửi đề nghị và duyệt phần sử dụng dòng hàng** |
| **Mục đích / Tóm tắt** | Hỗ trợ quy trình tương tác dân chủ trong nhóm: các thành viên tự đánh dấu các món mình đã dùng và chủ hóa đơn kiểm tra, phê duyệt trước khi chốt nợ. |
| **Tác nhân chính** | Chủ hóa đơn, Các thành viên tham gia nhóm |
| **Tiền điều kiện** | Hóa đơn thuộc phạm vi Nhóm, đang ở trạng thái soạn nháp; các thành viên đã tham gia nhóm hợp lệ. |
| **Hậu điều kiện** | Danh sách lựa chọn của thành viên được chủ duyệt và tích hợp vào công thức tính phân bổ chính thức. |
| **Luồng sự kiện chính (Main Flow)** | 1. Chủ hóa đơn tại màn hình soạn thảo chọn chức năng **Gửi vào nhóm để thành viên tự chọn món**.<br>2. Hệ thống phát thông báo đẩy đến tất cả thành viên trong nhóm kèm liên kết mở hóa đơn.<br>3. Thành viên nhận thông báo, mở màn hình **Chọn món bạn dùng (S14)** và tick chọn những món mình có tham gia ăn/sử dụng.<br>4. Hệ thống tạm tính số tiền tương ứng của thành viên và cho phép xem lại trước khi bấm **Gửi lựa chọn**.<br>5. Hệ thống ghi nhận phản hồi và chuyển trạng thái của thành viên sang "Chờ chủ duyệt".<br>6. Chủ hóa đơn mở màn hình **Duyệt phần sử dụng (S15)**, xem danh sách lựa chọn của từng thành viên và những ai chưa phản hồi.<br>7. Chủ hóa đơn bấm **Duyệt** cho các thành viên hợp lệ; hệ thống cập nhật tỷ lệ phân bổ vào bản nháp để chuẩn bị Chốt. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **4a. Thành viên không dùng món nào:** Thành viên bấm xác nhận "Tôi không dùng món nào trong hóa đơn này", hệ thống phân biệt rõ ràng giữa "Đã phản hồi (0 ₫)" với "Chưa phản hồi".<br>**6a. Thành viên gửi lại lựa chọn mới:** Nếu thành viên chỉnh sửa lại trước khi chủ duyệt, hệ thống đánh dấu có cập nhật mới để chủ xem lại.<br>**6b. Thành viên không phản hồi:** Chủ hóa đơn có quyền chủ động tự gán người dùng thay cho thành viên vắng mặt để không làm tắc nghẽn quy trình chốt. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. |
| **Yêu cầu chức năng liên quan** | FR-04b |

---

<a id="u006--thiet-lap-va-quan-ly-khong-gian-nhom"></a>

#### U006 · Thiết lập và quản lý không gian nhóm

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U006** |
| **Tên Use Case** | **Thiết lập và quản lý không gian nhóm** |
| **Mục đích / Tóm tắt** | Quản lý vòng đời của nhóm bạn bè/phòng trọ, bao gồm tạo nhóm, mời thành viên, phân quyền, xử lý thành viên rời nhóm và lưu trữ nhóm. |
| **Tác nhân chính** | Chủ nhóm (Group Admin), Thành viên nhóm |
| **Tiền điều kiện** | Người dùng đã đăng nhập tài khoản hợp lệ. |
| **Hậu điều kiện** | Cấu trúc nhóm, danh sách nhân sự và quyền hạn được cập nhật chính xác trên hệ thống. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng mở mục **Nhóm** từ Trang chủ và chọn **Tạo nhóm mới**.<br>2. Nhập tên nhóm, chọn ảnh đại diện, bối cảnh (Du lịch, Nhà chung, Ăn uống) và lưu nhóm.<br>3. Chủ nhóm tạo mã mời hoặc liên kết mời chia sẻ cho bạn bè.<br>4. Người nhận mở liên kết, hệ thống kiểm tra tính hợp lệ và thêm người dùng vào danh sách thành viên.<br>5. Trong quá trình sinh hoạt, Chủ nhóm có thể vào màn hình quản lý thành viên để theo dõi, phân quyền hoặc xóa thành viên.<br>6. Khi sự kiện kết thúc, Chủ nhóm có thể chọn **Lưu trữ nhóm** để đóng băng các hoạt động mới. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **3a. Thu hồi lời mời:** Chủ nhóm có thể chủ động hủy liên kết mời trước đó nếu phát hiện bị lộ ra ngoài.<br>**5a. Chủ nhóm muốn rời nhóm:** Hệ thống bắt buộc Chủ nhóm phải chuyển giao quyền quản trị cho một thành viên khác trước khi rời.<br>**5b. Thành viên còn vướng công nợ:** Nếu thành viên xin rời nhóm hoặc bị xóa mà vẫn còn dư nợ chưa thanh toán, hệ thống hiển thị cảnh báo đỏ kèm danh sách các khoản nợ cần thanh toán dứt điểm trước. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03. Tuân thủ BR-06. |
| **Yêu cầu chức năng liên quan** | FR-02a, FR-02b, FR-02c |

---

<a id="u007--tra-cuu-loc-nang-cao-va-truy-xuat-hoa-don"></a>

#### U007 · Tra cứu, lọc nâng cao và truy xuất hóa đơn

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U007** |
| **Tên Use Case** | **Tra cứu, lọc nâng cao và truy xuất hóa đơn** |
| **Mục đích / Tóm tắt** | Tìm kiếm nhanh chóng các hóa đơn trong quá khứ dựa trên từ khóa tìm kiếm thông minh và bộ lọc linh hoạt đa tiêu chí. |
| **Tác nhân chính** | Khách, Người dùng có tài khoản |
| **Tiền điều kiện** | Có dữ liệu hóa đơn được lưu trong kho cục bộ hoặc tài khoản đám mây. |
| **Hậu điều kiện** | Hiển thị chính xác danh sách hóa đơn thỏa mãn điều kiện tìm kiếm; giữ ngữ cảnh lọc khi mở xem chi tiết rồi quay lại. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng mở tab **Hóa đơn**; hệ thống hiển thị danh sách hóa đơn được gom nhóm theo từng mốc thời gian.<br>2. Người dùng nhập từ khóa tìm kiếm (tên hóa đơn, tên cửa hàng) vào thanh tìm kiếm.<br>3. Người dùng mở menu **Bộ lọc** và thiết lập các tiêu chí: khoảng thời gian mua, nhóm liên quan, trạng thái công nợ.<br>4. Nhấn **Áp dụng bộ lọc**; hệ thống trả về kết quả tương ứng ngay lập tức.<br>5. Người dùng nhấn vào một hóa đơn để xem chi tiết đầy đủ.<br>6. Khi bấm quay lại, hệ thống giữ nguyên từ khóa tìm kiếm và cấu hình bộ lọc đang dùng. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **4a. Không có kết quả phù hợp:** Hệ thống hiển thị thông báo "Không tìm thấy hóa đơn nào phù hợp" kèm gợi ý xóa nhanh các tiêu chí lọc.<br>**3a. Thiết lập ngày sai logic:** Nếu ngày kết thúc nhỏ hơn ngày bắt đầu, hệ thống báo lỗi tại trường ngày và ngăn áp dụng. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03. |
| **Yêu cầu chức năng liên quan** | FR-05a, FR-11a |

---

<a id="u008--lap-dot-tat-toan-va-tinh-toan-bu-tru-toi-uu"></a>

#### U008 · Lập đợt tất toán và tính toán bù trừ tối ưu

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U008** |
| **Tên Use Case** | **Lập đợt tất toán và tính toán bù trừ tối ưu** |
| **Mục đích / Tóm tắt** | Gom các hóa đơn có công nợ còn mở, áp dụng thuật toán tối ưu hóa chuyển tiền để giảm thiểu số lượng giao dịch chuyển khoản giữa các thành viên. |
| **Tác nhân chính** | Người dùng có tài khoản (Chủ nhóm hoặc thành viên tham gia nợ) |
| **Tiền điều kiện** | Có ít nhất từ 2 hóa đơn trở lên còn dư nợ hợp lệ trong nhóm hoặc giữa cặp người dùng. |
| **Hậu điều kiện** | Khởi tạo thành công một Đợt tất toán mới kèm phương án các lệnh chuyển tiền tinh gọn nhất. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng truy cập tab **Công nợ** và chọn chức năng **Tất toán công nợ**.<br>2. Chọn phạm vi: Tất toán theo cặp cá nhân hoặc Tất toán toàn bộ không gian nhóm.<br>3. Hệ thống hiển thị danh sách các hóa đơn có nợ đủ điều kiện; người dùng tick chọn các hóa đơn muốn gom vào đợt.<br>4. Người dùng nhấn **Xem phương án tất toán (S21)**.<br>5. Hệ thống tính toán ma trận công nợ ròng ($NetBalance = Tổng\_nhận - Tổng\_trả$) của từng thành viên và giải thuật toán luồng cực tiểu để đưa ra số lượng lệnh chuyển ít nhất.<br>6. Người dùng kiểm tra chi tiết ai cần chuyển cho ai bao nhiêu tiền, bấm **Xác nhận tạo đợt tất toán**.<br>7. Hệ thống tạo đợt tất toán (S22) và phát thông báo nghĩa vụ nợ đến các thành viên liên quan. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **5a. Công nợ tự bù trừ bằng 0:** Nếu các khoản nợ chéo tự triệt tiêu lẫn nhau, hệ thống hiển thị thông báo "Không phát sinh khoản chuyển tiền nào; công nợ đã cân bằng 0 ₫".<br>**6a. Hóa đơn nguồn bị thay đổi trạng thái:** Nếu trong lúc đang lập đợt mà có một hóa đơn bị hủy hoặc ai đó vừa xác nhận trả tiền, hệ thống thông báo dữ liệu nguồn đã đổi và yêu cầu tính toán lại. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02 (Tổng nợ ròng bằng 0), NFR-04. Áp dụng BR-03. |
| **Yêu cầu chức năng liên quan** | FR-06a, FR-06b |

---

<a id="u009--ghi-nhan-bao-chuyen-tien-ben-ngoai"></a>

#### U009 · Ghi nhận báo chuyển tiền bên ngoài

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U009** |
| **Tên Use Case** | **Ghi nhận báo chuyển tiền bên ngoài** |
| **Mục đích / Tóm tắt** | Cho phép bên có nghĩa vụ nợ lấy thông tin thanh toán (QR/STK), thực hiện chuyển khoản ngoài app và đánh dấu thông báo cho bên nhận đối soát. |
| **Tác nhân chính** | Bên trả tiền (Debtor) |
| **Tiền điều kiện** | Khoản nợ đang ở trạng thái "Chưa thanh toán" và người thao tác chính là người nợ. |
| **Hậu điều kiện** | Khoản nợ chuyển sang trạng thái "Đang thanh toán"; gửi thông báo nhắc bên nhận kiểm tra biến động số dư. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người trả mở mục **Cần trả** trong Công nợ hoặc mở chi tiết từ Đợt tất toán.<br>2. Hệ thống hiển thị tên người nhận, số tiền cần chuyển, hóa đơn gốc và thông tin tài khoản ngân hàng / mã VietQR của người nhận.<br>3. Người trả quét mã QR hoặc sao chép số tài khoản để thực hiện giao dịch chuyển tiền trên ứng dụng ngân hàng bên ngoài.<br>4. Sau khi chuyển xong, người trả quay lại ExMa và nhấn nút **Báo đã chuyển tiền**.<br>5. Hệ thống hiển thị hộp thoại xác nhận lại số tiền và đối tượng nhận.<br>6. Người trả bấm đồng ý; hệ thống chuyển trạng thái khoản nợ sang "Đang thanh toán" và gửi thông báo cho bên nhận. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Người nhận chưa cấu hình thông tin ngân hàng:** Hệ thống hiển thị thông báo nhắc liên hệ người nhận gửi số tài khoản thủ công.<br>**4a. Bấm nhầm nút Báo đã chuyển:** Trong khi bên nhận chưa xác nhận, bên trả có quyền nhấn nút "Hủy báo chuyển" để đưa khoản nợ về lại trạng thái ban đầu. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Tuân thủ BR-04 (Số dư nợ chưa đổi khi mới báo chuyển). |
| **Yêu cầu chức năng liên quan** | FR-07a, FR-07b |

---

<a id="u010--dieu-chinh-phan-bo-tren-hoa-don-da-chot"></a>

#### U010 · Điều chỉnh phân bổ trên hóa đơn đã chốt

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U010** |
| **Tên Use Case** | **Điều chỉnh phân bổ trên hóa đơn đã chốt** |
| **Mục đích / Tóm tắt** | Cho phép chủ hóa đơn cập nhật lại tỷ lệ chia hoặc giá trị dòng hàng sau khi đã chốt, đảm bảo truy vết toàn vẹn lịch sử đối soát tài chính. |
| **Tác nhân chính** | Chủ hóa đơn |
| **Tiền điều kiện** | Hóa đơn đã ở trạng thái "Đã chốt" và người thao tác có quyền quản trị hóa đơn. |
| **Hậu điều kiện** | Cập nhật phân bổ mới; tự động tính toán khoản bù trừ chênh lệch công nợ; lưu nhật ký kiểm toán. |
| **Luồng sự kiện chính (Main Flow)** | 1. Chủ hóa đơn mở hóa đơn đã chốt, nhấn menu tùy chọn và chọn **Điều chỉnh hóa đơn**.<br>2. Hệ thống kiểm tra tình trạng công nợ hiện tại của hóa đơn.<br>3. Chủ hóa đơn nhập lý do điều chỉnh bắt buộc và thực hiện sửa đổi (gán lại người dùng món, sửa đơn giá/số lượng).<br>4. Hệ thống hiển thị màn hình so sánh đối chiếu: Số liệu phân bổ cũ vs Số liệu phân bổ mới, số tiền chênh lệch của từng thành viên.<br>5. Chủ hóa đơn xác nhận áp dụng điều chỉnh.<br>6. Hệ thống ghi nhận phiên bản mới, bảo toàn các giao dịch đã thực nhận trước đó và phát sinh các khoản nợ điều chỉnh bổ sung. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Đang có khoản nợ chờ đối soát:** Nếu có khoản nợ đang ở trạng thái "Đang thanh toán", hệ thống yêu cầu xử lý xong khoản đó trước khi cho sửa hóa đơn.<br>**6a. Đã từng nhận tiền đầy đủ:** Hệ thống không thu hồi số tiền đã nhận mà tự động tạo khoản "Cần hoàn tiền" để người ứng trả lại phần thu dư cho thành viên. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Áp dụng nghiêm ngặt BR-05. |
| **Yêu cầu chức năng liên quan** | FR-05b |

---

<a id="u011--tong-hop-phan-tich-chi-tieu-va-tra-cuu-mat-hang"></a>

#### U011 · Tổng hợp phân tích chi tiêu và tra cứu mặt hàng

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U011** |
| **Tên Use Case** | **Tổng hợp phân tích chi tiêu và tra cứu mặt hàng** |
| **Mục đích / Tóm tắt** | Cung cấp cái nhìn toàn diện về tài chính cá nhân theo danh mục/thời gian và cho phép tra cứu biến động đơn giá của từng mặt hàng qua các lần mua sắm. |
| **Tác nhân chính** | Khách, Người dùng có tài khoản |
| **Tiền điều kiện** | Có dữ liệu mua sắm được ghi nhận trên hệ thống. |
| **Hậu điều kiện** | Hiển thị biểu đồ/bảng số liệu thống kê chi tiêu chính xác hoặc lịch sử giá của sản phẩm tra cứu. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng mở tab **Cá nhân** và chọn mục **Báo cáo chi tiêu**.<br>2. Hệ thống hiển thị tổng chi tiêu trong tháng hiện tại, kèm tỷ lệ phần trăm phân bổ theo các danh mục hàng hóa.<br>3. Người dùng có thể chuyển đổi xem theo các tháng trước hoặc lọc theo danh mục cụ thể.<br>4. Nhấn vào một danh mục, hệ thống liệt kê chi tiết các dòng hàng hóa đã tiêu dùng cấu thành nên tổng số tiền đó.<br>5. Để tra cứu sản phẩm cụ thể, người dùng chuyển sang tính năng **Tra cứu mặt hàng**, nhập tên sản phẩm (ví dụ: "Cà phê đen").<br>6. Hệ thống hiển thị lịch sử mua của mặt hàng này qua các thời kỳ: ngày mua, nơi mua, đơn vị tính và sự thay đổi về đơn giá. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Tháng không có chi tiêu:** Hệ thống hiển thị trạng thái rỗng "Chưa có dữ liệu chi tiêu trong tháng này".<br>**5a. Sản phẩm có nhiều đơn vị đo lường khác nhau:** Hệ thống hiển thị rõ ràng đơn vị tính (ly, chai, kg, hộp) bên cạnh giá tiền để người dùng không bị nhầm lẫn khi so sánh giá. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-03. |
| **Yêu cầu chức năng liên quan** | FR-09a, FR-09b, FR-11b |

---

<a id="u012--nhan-dien-va-xu-ly-luong-thong-bao"></a>

#### U012 · Nhận diện và xử lý luồng thông báo

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U012** |
| **Tên Use Case** | **Nhận diện và xử lý luồng thông báo** |
| **Mục đích / Tóm tắt** | Quản lý danh sách các thông báo sự kiện nghiệp vụ và điều hướng người dùng trực tiếp đến đúng màn hình cần xử lý tương ứng. |
| **Tác nhân chính** | Người dùng có tài khoản |
| **Tiền điều kiện** | Đã đăng nhập tài khoản trên thiết bị. |
| **Hậu điều kiện** | Cập nhật trạng thái đã đọc của thông báo và hoàn tất hành động nghiệp vụ liên quan. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng mở tab **Thông báo (S27)** trên thanh điều hướng chính.<br>2. Hệ thống hiển thị danh sách các thông báo theo thứ tự mới nhất xếp trên đầu, có chấm xanh đánh dấu tin chưa đọc.<br>3. Người dùng chạm vào một thông báo cụ thể (ví dụ: "Bình đã báo chuyển 270.000 ₫").<br>4. Hệ thống đánh dấu thông báo đã đọc, kiểm tra tính hợp lệ của quyền truy cập và tự động điều hướng thẳng vào màn hình nghiệp vụ chi tiết (màn hình Xác nhận nhận tiền S23).<br>5. Người dùng thực hiện xử lý nghiệp vụ theo luồng tương ứng.<br>6. Khi bấm quay lại, hệ thống đưa về danh sách thông báo và cập nhật trạng thái mới nhất. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **4a. Thông báo đã được xử lý ở thiết bị khác:** Nếu yêu cầu đã được giải quyết trước đó, hệ thống hiển thị thông báo "Yêu cầu này đã được xử lý" và mở màn hình ở chế độ chỉ đọc.<br>**4b. Quyền truy cập bị mất:** Nếu đối tượng liên quan (hóa đơn, nhóm) đã bị xóa hoặc người dùng đã bị gỡ khỏi nhóm, hệ thống thông báo "Nội dung này không còn khả dụng". |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03, NFR-04. |
| **Yêu cầu chức năng liên quan** | FR-10a, FR-10b |

---

<a id="u013--quan-ly-vong-doi-ban-nhap-va-thung-rac"></a>

#### U013 · Quản lý vòng đời bản nháp và thùng rác

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U013** |
| **Tên Use Case** | **Quản lý vòng đời bản nháp và thùng rác** |
| **Mục đích / Tóm tắt** | Cung cấp cơ chế lưu trữ tạm, hủy bỏ có kiểm soát vào Thùng rác và khả năng khôi phục nguyên vẹn dữ liệu bản nháp đang soạn dở. |
| **Tác nhân chính** | Chủ bản nháp |
| **Tiền điều kiện** | Có ít nhất một bản nháp hóa đơn được tạo trên thiết bị hoặc tài khoản. |
| **Hậu điều kiện** | Bản nháp được chuyển vào Thùng rác hoặc được khôi phục trở lại kho làm việc hoạt động. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng mở tab **Hóa đơn**, công tắc chọn hiển thị **Kho hóa đơn**.<br>2. Chọn một bản nháp không còn nhu cầu sử dụng, mở menu và chọn **Bỏ bản nháp**.<br>3. Hệ thống hiển thị hộp thoại xác nhận chuyển vào Thùng rác.<br>4. Người dùng xác nhận; bản nháp biến mất khỏi Kho và chuyển vào mục **Thùng rác**.<br>5. Khi cần lấy lại, người dùng gạt công tắc sang **Thùng rác**, chọn bản nháp tương ứng và bấm **Khôi phục bản nháp**.<br>6. Hệ thống đưa bản nháp trở về Kho hóa đơn với đầy đủ các dòng hàng và người được gán như cũ. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **5a. Xóa vĩnh viễn:** Người dùng có thể chọn xóa vĩnh viễn bản nháp trong Thùng rác để giải phóng bộ nhớ. Thao tác này không thể hoàn tác. |
| **Ràng buộc phi chức năng** | NFR-03, NFR-04. Tuân thủ BR-02 (Không ảnh hưởng đến công nợ và thống kê chi tiêu). |
| **Yêu cầu chức năng liên quan** | FR-03b |

---

<a id="u014--quan-ly-va-thu-hoi-lien-ket-chia-se"></a>

#### U014 · Quản lý và thu hồi liên kết chia sẻ

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U014** |
| **Tên Use Case** | **Quản lý và thu hồi liên kết chia sẻ** |
| **Mục đích / Tóm tắt** | Cho phép chủ hóa đơn tạo đường link chia sẻ công khai chỉ đọc cho người ngoài và chủ động thu hồi hiệu lực liên kết khi cần bảo mật. |
| **Tác nhân chính** | Chủ hóa đơn |
| **Tiền điều kiện** | Hóa đơn đã được tạo hợp lệ; người thao tác là chủ hóa đơn. |
| **Hậu điều kiện** | Liên kết cũ bị vô hiệu hóa hoàn toàn; người truy cập qua link cũ sẽ bị chặn xem. |
| **Luồng sự kiện chính (Main Flow)** | 1. Chủ hóa đơn mở chi tiết hóa đơn, chọn tính năng **Chia sẻ liên kết**.<br>2. Hệ thống sinh mã token truy cập ngẫu nhiên và sao chép đường link vào bộ nhớ tạm.<br>3. Khi muốn hủy chia sẻ, chủ hóa đơn vào mục cài đặt chia sẻ của hóa đơn và chọn **Thu hồi liên kết**.<br>4. Hệ thống hiển thị cảnh báo xác nhận thu hồi.<br>5. Chủ hóa đơn bấm xác nhận; token liên kết lập tức bị hủy bỏ trên máy chủ.<br>6. Khi bất kỳ ai nhấp vào đường link cũ, hệ thống kiểm tra token và từ chối truy cập. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **6a. Người mở link là thành viên trong nhóm:** Nếu người mở link vốn dĩ đã có quyền thành viên độc lập trong nhóm chứa hóa đơn đó, hệ thống cho phép người dùng mở xem qua đường dẫn nội bộ thông thường. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02. |
| **Yêu cầu chức năng liên quan** | FR-05d |

---

<a id="u015--quy-trinh-xac-minh-va-dat-lai-mat-khau"></a>

#### U015 · Quy trình xác minh và đặt lại mật khẩu

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U015** |
| **Tên Use Case** | **Quy trình xác minh và đặt lại mật khẩu** |
| **Mục đích / Tóm tắt** | Cung cấp phương thức lấy lại quyền truy cập tài khoản khi người dùng quên mật khẩu thông qua mã xác minh OTP 6 số an toàn. |
| **Tác nhân chính** | Người dùng có tài khoản |
| **Tiền điều kiện** | Người dùng mở màn hình Đăng nhập (S01) và chọn Quên mật khẩu (S04). |
| **Hậu điều kiện** | Mật khẩu tài khoản được cập nhật mới; hủy toàn bộ phiên làm việc cũ để bảo mật. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng nhập địa chỉ email đã đăng ký và nhấn **Gửi mã xác nhận**.<br>2. Hệ thống gửi mã OTP 6 số qua email và chuyển sang màn hình nhập mã OTP.<br>3. Người dùng kiểm tra hòm thư, nhập chính xác mã OTP còn hiệu lực.<br>4. Hệ thống xác minh mã hợp lệ và hiển thị biểu mẫu **Đặt mật khẩu mới**.<br>5. Người dùng nhập mật khẩu mới, xác nhận lại mật khẩu và bấm **Cập nhật mật khẩu**.<br>6. Hệ thống lưu mật khẩu mới đã băm (hashed) an toàn, hiển thị thông báo thành công và điều hướng về màn hình Đăng nhập. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **3a. Nhập sai mã OTP:** Hệ thống báo lỗi "Mã xác thực không chính xác" và cho phép nhập lại.<br>**3b. Mã OTP hết hạn:** Người dùng nhấn nút "Gửi lại mã", hệ thống khởi tạo mã mới gửi về email.<br>**5a. Mật khẩu không đạt độ phức tạp:** Hệ thống yêu cầu độ dài tối thiểu 8 ký tự, có chữ và số trước khi cho phép lưu. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-04. |
| **Yêu cầu chức năng liên quan** | FR-01d |

---

<a id="u016--cau-hinh-ho-so-phuong-thuc-thanh-toan-va-phien-lam-viec"></a>

#### U016 · Cấu hình hồ sơ, phương thức thanh toán và phiên làm việc

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U016** |
| **Tên Use Case** | **Cấu hình hồ sơ, phương thức thanh toán và phiên làm việc** |
| **Mục đích / Tóm tắt** | Cho phép người dùng tùy chỉnh thông tin cá nhân, cập nhật tài khoản ngân hàng nhận tiền và quản lý đăng xuất an toàn. |
| **Tác nhân chính** | Người dùng có tài khoản |
| **Tiền điều kiện** | Người dùng đang trong phiên làm việc hợp lệ tại tab Cá nhân (S28). |
| **Hậu điều kiện** | Các thay đổi về hồ sơ và thông tin nhận tiền được lưu trữ thành công; hoặc phiên làm việc được chấm dứt. |
| **Luồng sự kiện chính (Main Flow)** | 1. Người dùng nhấn vào biểu tượng **Cài đặt** ở góc trên màn hình Cá nhân.<br>2. Để đổi thông tin thanh toán, chọn mục **Nhận tiền**; nhập ngân hàng thụ hưởng, số tài khoản hoặc tải lên ảnh mã VietQR cá nhân.<br>3. Người dùng nhấn **Lưu thông tin**; hệ thống cập nhật để tự động hiển thị cho người khác khi tất toán.<br>4. Khi muốn đăng xuất, người dùng nhấn nút **Đăng xuất** ở cuối danh mục Cài đặt.<br>5. Hệ thống hiển thị hộp thoại xác nhận đăng xuất.<br>6. Người dùng chọn đồng ý; hệ thống xóa JWT token lưu trữ trên máy và điều hướng về màn hình Đăng nhập ban đầu. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Hủy cập nhật thông tin:** Người dùng bấm nút quay lại; hệ thống giữ nguyên cấu hình cũ trước đó. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-03. |
| **Yêu cầu chức năng liên quan** | FR-01e |

---

<a id="u017--quy-trinh-huy-hoa-don-da-chot-va-ghi-nhan-hoan-tien"></a>

#### U017 · Quy trình hủy hóa đơn đã chốt và ghi nhận hoàn tiền

| Thuộc tính đặc tả | Nội dung chi tiết |
| :--- | :--- |
| **Mã Use Case** | **U017** |
| **Tên Use Case** | **Quy trình hủy hóa đơn đã chốt và ghi nhận hoàn tiền** |
| **Mục đích / Tóm tắt** | Cho phép chủ hóa đơn tuyên bố hủy bỏ một hóa đơn đã chốt sai lệch, tự động xử lý đóng các khoản nợ chưa thanh toán và thiết lập nghĩa vụ hoàn tiền nếu đã thu tiền. |
| **Tác nhân chính** | Chủ hóa đơn |
| **Tiền điều kiện** | Hóa đơn đang ở trạng thái "Đã chốt" và người thao tác có quyền quản trị hóa đơn. |
| **Hậu điều kiện** | Hóa đơn chuyển trạng thái "Đã hủy"; vô hiệu hóa công nợ chưa trả; phát sinh khoản hoàn trả nếu có tiền thực nhận. |
| **Luồng sự kiện chính (Main Flow)** | 1. Chủ hóa đơn mở chi tiết hóa đơn, chọn chức năng **Hủy hóa đơn**.<br>2. Hệ thống kiểm tra trạng thái thanh toán hiện tại của tất cả các khoản nợ liên đới.<br>3. Chủ hóa đơn bắt buộc nhập lý do hủy bỏ hóa đơn vào khung văn bản.<br>4. Hệ thống hiển thị tóm tắt hậu quả: Danh sách các khoản nợ chưa thanh toán sẽ bị hủy bỏ; danh sách các khoản tiền cần phải hoàn trả lại cho ai (nếu đã nhận tiền).<br>5. Chủ hóa đơn nhấn nút **Xác nhận hủy hóa đơn**.<br>6. Hệ thống chuyển trạng thái hóa đơn sang "Đã hủy", bảo lưu bản ghi gốc trong lịch sử để đối soát kiểm toán và tạo các khoản hoàn tiền riêng biệt. |
| **Các luồng thay thế / Ngoại lệ (Alternative Flows)** | **2a. Đang có khoản nợ chờ đối soát:** Hệ thống yêu cầu giải quyết dứt điểm các khoản nợ đang thanh toán trước khi cho phép hủy.<br>**5a. Hủy thao tác:** Người dùng bấm nút đóng hộp thoại, hóa đơn và các quan hệ công nợ giữ nguyên hiệu lực. |
| **Ràng buộc phi chức năng** | NFR-01, NFR-02, NFR-04. Tuân thủ triệt để BR-05. |
| **Yêu cầu chức năng liên quan** | FR-05c |

---

<a id="5-ban-mau-giao-dien-va-doi-chieu-truc-quan"></a>

## 5. Bản mẫu giao diện (Prototype) và Đối chiếu trực quan

Phần này trình bày tài liệu hóa trực quan toàn bộ các luồng tương tác thực tế của ứng dụng ExMa thông qua hệ thống ảnh chụp màn hình từ bản mẫu Figma Concept A chính thức của Nhóm 08.

- **Đường dẫn liên kết Prototype chính:** [Mở Prototype từ Trang chủ (Figma)](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=102-6084) · [Mở Prototype từ Đăng nhập (Figma)](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=102-6003)

<a id="51-khoi-tao-truy-cap-va-quy-trinh-xac-thuc"></a>

### 5.1. Khởi tạo truy cập và quy trình xác thực

**Ánh xạ nghiệp vụ:** U003, U015 · FR-01a đến FR-01d.

Quy trình chào đón người dùng mới, hỗ trợ đăng nhập đa phương thức, kiểm soát lỗi nhập liệu và quy trình 3 bước khôi phục mật khẩu bằng OTP 6 số.

| Bước minh họa | Hình ảnh giao diện thực tế | Mô tả luồng thao tác & Tiêu chí nghiệm thu |
| :--- | :---: | :--- |
| **Bước 1:** Đăng nhập & Dùng thử | ![S01 Đăng nhập](../images/VoDinhTruong/figma-s01-dang-nhap.png)<br>[Khung Figma S01](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6003) | Người dùng mở ứng dụng lần đầu. Màn hình S01 giới thiệu ngắn gọn các tính năng chính, cung cấp form Email/Mật khẩu, nút Google và liên kết "Dùng thử ngay" để vào chế độ khách offline. |
| **Bước 2:** Báo lỗi định dạng | ![Báo lỗi Email](../images/VoDinhTruong/figma-email-sai.png)<br>[Khung Figma Báo lỗi](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9019) | Khi người dùng nhập sai định dạng email hoặc mật khẩu không đúng, hệ thống làm nổi viền đỏ và hiển thị thông báo lỗi trực tiếp ngay dưới trường tương ứng, không làm mất nội dung đã gõ. |
| **Bước 3:** Yêu cầu quên mật khẩu | ![Quên mật khẩu](../images/VoDinhTruong/figma-quen-mat-khau.png)<br>[Khung Figma S04](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6067) | Tại màn hình S04, người dùng nhập địa chỉ email tài khoản cần khôi phục và nhấn nút gửi yêu cầu. Phản hồi hiển thị nhất quán để bảo vệ quyền riêng tư người dùng. |
| **Bước 4:** Xác thực mã OTP 6 số | ![Nhập mã OTP](../images/VoDinhTruong/figma-ma-dat-lai.png)<br>[Khung Figma OTP](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14515) | Màn hình hiển thị 6 ô nhập mã OTP tương ứng với mã được gửi qua hòm thư điện tử, kèm đồng hồ đếm ngược và nút "Gửi lại mã" khi quá hạn. |
| **Bước 5:** Thiết lập mật khẩu mới | ![Đặt mật khẩu mới](../images/VoDinhTruong/figma-dat-mat-khau-moi.png)<br>[Khung Figma Đặt MK](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14469) | Người dùng nhập mật khẩu mới và xác nhận lại mật khẩu. Hệ thống kiểm tra độ phức tạp của mật khẩu trước khi cho phép kích hoạt nút xác nhận. |
| **Bước 6:** Hoàn tất khôi phục | ![Đổi mật khẩu thành công](../images/VoDinhTruong/figma-doi-mat-khau-xong.png)<br>[Khung Figma Hoàn tất](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=485-14498) | Thông báo xác nhận tài khoản đã được đổi mật khẩu an toàn, cung cấp nút chuyển hướng đưa người dùng trở lại màn hình đăng nhập S01. |

---

<a id="52-quet-ocr-boc-tach-dong-hang-va-phan-bo-chi-phi"></a>

### 5.2. Quét OCR, bóc tách dòng hàng và phân bổ chi phí

**Ánh xạ nghiệp vụ:** U004, U001 · FR-08a, FR-08b, FR-04a, FR-04c.

Kịch bản trọng tâm theo hóa đơn H01 "Bữa tối nhà mình" có tổng in 360.000 ₫: phát hiện sai lệch tổng OCR, hiệu chỉnh dòng, gán người dùng món và chốt hóa đơn chính thức.

| Bước minh họa | Hình ảnh giao diện thực tế | Mô tả luồng thao tác & Tiêu chí nghiệm thu |
| :--- | :---: | :--- |
| **Bước 1:** Cảnh báo lệch tổng OCR | ![Rà soát OCR S11](../images/VoDinhTruong/figma-s11-ra-soat-ocr.png)<br>[Khung Figma S11](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6385) | Sau khi quét ảnh, màn hình S11 phát hiện tổng các dòng đọc được (330.000 ₫) bị lệch 30.000 ₫ so với tổng in trên hóa đơn (360.000 ₫); hiển thị thanh cảnh báo màu cam nổi bật và đánh dấu dòng Nước có nghi vấn. |
| **Bước 2:** Chỉnh sửa dòng sai sót | ![Sửa dòng nước](../images/VoDinhTruong/figma-sua-dong-nuoc.png)<br>[Khung Figma S09 Sửa dòng](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8789) | Chủ hóa đơn chạm vào dòng Nước, sửa lại đơn giá từ 15.000 ₫ thành 30.000 ₫ (thành tiền 60.000 ₫). Sau khi lưu, thanh cảnh báo biến mất vì tổng đã khớp chính xác 360.000 ₫. |
| **Bước 3:** Gán người dùng từng dòng | ![Gán người dùng món](../images/VoDinhTruong/figma-ocr-gan-nguoi.png)<br>[Khung Figma Gán người](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8817) | Màn hình hiển thị danh sách các món hàng; chủ hóa đơn lần lượt tick chọn những người có tham gia dùng món cho từng dòng tương ứng. |
| **Bước 4:** Xem lại phân bổ tổng thể | ![Xem lại phân bổ](../images/VoDinhTruong/figma-ocr-xem-lai.png)<br>[Khung Figma Xem lại](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8855) | Hệ thống tổng kết chi tiết nghĩa vụ tài chính: tổng tiền 360.000 ₫, An (người ứng) tự dùng 90.000 ₫, Bình cần trả 180.000 ₫, Chi cần trả 90.000 ₫. |
| **Bước 5:** Hóa đơn đã chốt (H01) | ![Chi tiết hóa đơn S07](../images/VoDinhTruong/figma-s07-chi-tiet.png)<br>[Khung Figma S07](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6230) | Sau khi bấm Chốt, hóa đơn H01 chuyển sang trạng thái chính thức; ghi nhận số tiền An cần thu là 270.000 ₫; hiển thị đầy đủ liên kết ảnh gốc và các dòng hàng. |
| **Ví dụ bổ sung:** Chia đều Pizza 180k | ![Chia món Pizza S12](../images/VoDinhTruong/figma-s12-chia-mon.png)<br>[Khung Figma S12](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6436) | Màn hình S12 minh họa việc chia 1 chiếc Pizza 180.000 ₫ cho 3 người (An, Bình, Chi); mỗi người chịu đúng 60.000 ₫ không có sai số. |
| **Kiểm tra trước khi chốt:** | ![Xem lại hóa đơn nhóm S13](../images/VoDinhTruong/figma-s13-xem-lai.png)<br>[Khung Figma S13](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6477) | Màn hình S13 cho phép rà soát lần cuối trước khi chốt nợ, hiển thị rõ phần ứng tiền và phần nợ của từng thành viên. |

---

<a id="53-vong-doi-ban-nhap-huy-bo-vao-thung-rac-va-phuc-hoi"></a>

### 5.3. Vòng đời bản nháp: Hủy bỏ vào thùng rác và phục hồi

**Ánh xạ nghiệp vụ:** U013 · FR-03b.

Minh họa quản lý an toàn các bản ghi nháp chưa hoàn thiện, tránh mất mát dữ liệu do lỡ tay xóa.

| Bước minh họa | Hình ảnh giao diện thực tế | Mô tả luồng thao tác & Tiêu chí nghiệm thu |
| :--- | :---: | :--- |
| **Bước 1:** Danh sách Kho hóa đơn | ![Kho hóa đơn S06](../images/VoDinhTruong/figma-s06-hoa-don.png)<br>[Khung Figma S06](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6146) | Tab Hóa đơn hiển thị công tắc chuyển đổi giữa "Kho hóa đơn" và "Thùng rác". Danh sách liệt kê bản nháp "Đi chợ" kèm nhãn nháp màu xám. |
| **Bước 2:** Xác nhận bỏ bản nháp | ![Xác nhận bỏ nháp](../images/VoDinhTruong/figma-xac-nhan-bo-nhap.png)<br>[Khung Figma Xác nhận bỏ](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=376-11528) | Khi người dùng nhấn biểu tượng thùng rác trên bản nháp, hộp thoại cảnh báo xuất hiện thông báo bản nháp sẽ được chuyển vào Thùng rác và có thể khôi phục lại bất kỳ lúc nào. |
| **Bước 3:** Phản hồi sau khi bỏ | ![Đã bỏ nháp](../images/VoDinhTruong/figma-da-bo-nhap.png)<br>[Khung Figma Đã bỏ nháp](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=379-12739) | Hệ thống hiển thị thanh thông báo nhanh (snackbar) báo bản nháp đã được chuyển vào Thùng rác, kèm nút chuyển nhanh sang Thùng rác. |
| **Bước 4:** Danh sách trong Thùng rác | ![Thùng rác có nháp](../images/VoDinhTruong/figma-thung-rac-co-nhap.png)<br>[Khung Figma Thùng rác có nháp](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=378-11781) | Giao diện Thùng rác hiển thị danh sách các bản nháp đã bỏ, có ghi chú rõ thời gian đã xóa. |
| **Bước 5:** Tùy chọn khôi phục | ![Chi tiết nháp đã bỏ](../images/VoDinhTruong/figma-ban-nhap-da-bo.png)<br>[Khung Figma Chi tiết nháp bỏ](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=376-11543) | Khi nhấn vào bản nháp đã bỏ, màn hình hiển thị chi tiết các dòng hàng cũ cùng nút hành động màu xanh "Khôi phục bản nháp". |
| **Bước 6:** Khôi phục về kho soạn thảo | ![Bản nháp mở lại](../images/VoDinhTruong/figma-ban-nhap-mo-lai.png)<br>[Khung Figma Mở lại nháp](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7548) | Bản nháp được đưa trở lại màn hình soạn thảo ban đầu với đầy đủ dữ liệu nguyên vẹn để tiếp tục làm việc. |
| **Bước 7:** Giao diện Thùng rác rỗng | ![Thùng rác rỗng](../images/VoDinhTruong/figma-thung-rac.png)<br>[Khung Figma Thùng rác rỗng](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=489-17908) | Khi không có mục nào bị xóa, Thùng rác hiển thị hình minh họa thân thiện và thông báo rỗng. |

---

<a id="54-quy-trinh-thanh-vien-tu-nhan-mon-va-chu-hoa-don-phe-duyet"></a>

### 5.4. Quy trình thành viên tự nhận món và chủ hóa đơn phê duyệt

**Ánh xạ nghiệp vụ:** U005 · FR-04b.

Minh họa sự cộng tác giữa thành viên nhóm (Bình) tự tick chọn món và chủ hóa đơn (An) duyệt kết quả.

| Bước minh họa | Hình ảnh giao diện thực tế | Mô tả luồng thao tác & Tiêu chí nghiệm thu |
| :--- | :---: | :--- |
| **Bước 1:** Thành viên tick chọn món | ![Thành viên chọn món S14](../images/VoDinhTruong/figma-s14-chon-mon.png)<br>[Khung Figma S14](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6521) | Thành viên mở thông báo mời chọn món, màn hình S14 cho phép tick chọn các món mình đã dùng; hệ thống tạm tính số tiền tương ứng phía dưới. |
| **Bước 2:** Đã gửi lựa chọn | ![Đã gửi phần dùng](../images/VoDinhTruong/figma-da-gui-phan-dung.png)<br>[Khung Figma Đã gửi](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8414) | Sau khi gửi, màn hình chuyển sang trạng thái "Đã gửi phần sử dụng - Đang chờ chủ hóa đơn duyệt" và khóa quyền chỉnh sửa tạm thời. |
| **Bước 3:** Chủ hóa đơn xem xét | ![Duyệt phần sử dụng S15](../images/VoDinhTruong/figma-s15-duyet-phan-dung.png)<br>[Khung Figma S15](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6569) | Chủ hóa đơn mở màn hình S15, xem chi tiết danh sách các món Bình đã chọn và số tiền tương ứng. |
| **Bước 4:** Duyệt và phân loại trạng thái | ![Đã duyệt Bình](../images/VoDinhTruong/figma-da-duyet-binh.png)<br>[Khung Figma Đã duyệt](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=191-7072) | Sau khi duyệt cho Bình, hệ thống đánh dấu thẻ Bình sang màu xanh (Đã duyệt) và tiếp tục hiển thị trạng thái chờ phản hồi đối với Chi. |

---

<a id="55-lap-dot-tat-toan-bao-chuyen-tien-va-xac-nhan-thuc-nhan"></a>

### 5.5. Lập đợt tất toán, báo chuyển tiền và xác nhận thực nhận

**Ánh xạ nghiệp vụ:** U008, U009, U002 · FR-06a đến FR-07d.

Minh họa phương án bù trừ công nợ tối ưu đa phương, quy trình báo đã chuyển khoản và đối soát thực nhận (bao gồm ca nhận đủ 270k và ca nhận thiếu 100k trên khoản 180k).

| Bước minh họa | Hình ảnh giao diện thực tế | Mô tả luồng thao tác & Tiêu chí nghiệm thu |
| :--- | :---: | :--- |
| **Bước 1:** Phương án bù trừ tối ưu | ![Phương án tất toán S21](../images/VoDinhTruong/figma-s21-phuong-an.png)<br>[Khung Figma S21](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6822) | Màn hình S21 tổng hợp các hóa đơn Nhà chung, đưa ra phương án tối ưu: Bình chỉ cần chuyển duy nhất 1 khoản 270.000 ₫ cho An; vị thế nợ ròng của Chi bằng 0 ₫ (không cần chuyển khoản). |
| **Bước 2:** Bên trả báo đã chuyển | ![Bình chờ xác nhận](../images/VoDinhTruong/figma-binh-cho-xac-nhan.png)<br>[Khung Figma Bình chờ](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-8461) | Sau khi chuyển khoản ngoài ngân hàng, Bình bấm "Báo đã chuyển". Giao diện của Bình chuyển sang trạng thái "Đang thanh toán - Chờ An xác nhận". |
| **Bước 3:** Bên nhận đối soát thực nhận | ![Xác nhận nhận tiền S23](../images/VoDinhTruong/figma-s23-xac-nhan-nhan.png)<br>[Khung Figma S23](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6886) | An mở mục Cần nhận, màn hình S23 cho phép lựa chọn: "Tôi đã nhận đủ 270.000 ₫" hoặc bấm "Chưa thấy tiền" nếu tài khoản ngân hàng chưa có biến động. |
| **Bước 4:** Ca nhận một phần (Nhận thiếu) | ![Nhận thiếu tiền](../images/VoDinhTruong/figma-nhan-thieu.png)<br>[Khung Figma Nhận thiếu](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12233) | Trong ca độc lập khoản nợ 180.000 ₫, An kiểm tra tài khoản chỉ thấy chuyển 100.000 ₫ nên nhập số tiền thực nhận là 100.000 ₫. |
| **Bước 5:** Xem lại số dư sau khấu trừ | ![Xem lại nhận thiếu](../images/VoDinhTruong/figma-xem-lai-nhan-thieu.png)<br>[Khung Figma Xem lại thiếu](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12254) | Hệ thống hiển thị hộp thoại tính toán rõ ràng: Gốc 180.000 ₫ - Thực nhận 100.000 ₫ = Dư nợ còn lại 80.000 ₫. |
| **Bước 6:** Cập nhật dư nợ còn lại | ![Còn khoản nợ mở](../images/VoDinhTruong/figma-con-khoan-mo.png)<br>[Khung Figma Khoản mở](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=267-12275) | Khoản nợ tiếp tục được duy trì mở với giá trị dư nợ còn lại đúng 80.000 ₫ để theo dõi tiếp. |

---

<a id="56-xu-ly-dieu-chinh-sau-tat-toan-va-hoan-tien"></a>

### 5.6. Xử lý điều chỉnh sau tất toán và hoàn tiền

**Ánh xạ nghiệp vụ:** U010, U017 · FR-05b, FR-05c.

Kịch bản xử lý biến động thực tế: Nhà hàng hoàn tiền món Nước 60.000 ₫ sau khi hóa đơn H01 đã tất toán xong xuôi.

| Bước minh họa | Hình ảnh giao diện thực tế | Mô tả luồng thao tác & Tiêu chí nghiệm thu |
| :--- | :---: | :--- |
| **Bước 1:** Ghi nhận khoản hoàn tiền | ![Hóa đơn hoàn tiền](../images/VoDinhTruong/figma-hoan-tien.png)<br>[Khung Figma Hoàn tiền](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=265-12173) | Chi tiết hóa đơn giữ nguyên bản ghi thanh toán ban đầu 360.000 ₫, ghi nhận thêm mục quán hoàn 60.000 ₫ và cập nhật tổng thực tế sau hoàn là 300.000 ₫. |
| **Bước 2:** Phát sinh nghĩa vụ trả lại | ![Phần cần chuyển lại](../images/VoDinhTruong/figma-phan-can-chuyen-lai.png)<br>[Khung Figma Chuyển lại](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=265-12244) | Món Nước trước đó chia cho An và Chi (mỗi người 30.000 ₫). Do An nhận tiền hoàn từ quán nên hệ thống tự động sinh ra một khoản nghĩa vụ: "An cần chuyển trả lại cho Chi 30.000 ₫". |

---

<a id="57-tong-quan-dieu-huong-tra-cuu-chi-tieu-va-cau-hinh-tai-khoan"></a>

### 5.7. Tổng quan điều hướng, tra cứu chi tiêu và cấu hình tài khoản

**Ánh xạ nghiệp vụ:** U006, U007, U011, U012, U016 · FR-01e, FR-02, FR-09, FR-10, FR-11.

Tổng hợp các điểm chạm tương tác chính yếu trên ứng dụng.

| Điểm chạm giao diện | Hình ảnh giao diện thực tế | Mô tả chi tiết & Chức năng |
| :--- | :---: | :--- |
| **Trang chủ trung tâm (S05)** | ![Trang chủ S05](../images/VoDinhTruong/figma-s05-trang-chu.png)<br>[Khung Figma S05](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6084) | Trung tâm điều hướng: thanh tìm kiếm toàn diện trên cùng, các khối truy cập nhanh Không gian nhóm, danh sách bạn bè thường xuyên tương tác, nút (+) nổi bật để quét/nhập hóa đơn. |
| **Không gian Nhà chung (S17)** | ![Không gian nhóm S17](../images/VoDinhTruong/figma-s17-nha-chung.png)<br>[Khung Figma S17](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6631) | Quản lý hóa đơn nội bộ của nhóm Nhà chung, hiển thị tổng chi tiêu của nhóm, số dư nợ hiện tại và danh sách các thành viên tham gia. |
| **Tra cứu mặt hàng (S25)** | ![Tra cứu Cà phê đen S25](../images/VoDinhTruong/figma-s25-lich-su-mua.png)<br>[Khung Figma S25](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6929) | Tra cứu mặt hàng "Cà phê đen", liệt kê biểu đồ biến động đơn giá qua các lần mua sắm tại các cửa hàng khác nhau kèm ngày tháng cụ thể. |
| **Hộp thông báo (S27)** | ![Hộp thông báo S27](../images/VoDinhTruong/figma-s27-thong-bao.png)<br>[Khung Figma S27](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-6997) | Phân loại rành mạch giữa các thông báo cần hành động (yêu cầu chọn món, duyệt tiền) và các thông báo cập nhật thông tin đơn thuần. |
| **Tổng quan cá nhân (S28)** | ![Cá nhân S28](../images/VoDinhTruong/figma-s28-ca-nhan.png)<br>[Khung Figma S28](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-7058) | Dashboard tài chính: tổng chi tiêu trong tháng, 2 ô lớn "Cần trả" và "Cần nhận", cùng các bộ đếm tiến độ hoàn thành các đợt tất toán. |
| **Cài đặt tài khoản** | ![Cài đặt](../images/VoDinhTruong/figma-cai-dat.png)<br>[Khung Figma Cài đặt](https://www.figma.com/design/gqBqlf3korF52A58nUjxSx?node-id=102-9887) | Cấu hình thông tin cá nhân, cài đặt thông báo, thiết lập số tài khoản ngân hàng / mã QR nhận tiền và nút Đăng xuất an toàn. |

---

<a id="58-cac-ca-kiem-thu-nghiem-thu-bo-sung"></a>

### 5.8. Các ca kiểm thử nghiệm thu bổ sung

| Mã ca kiểm thử | Tình huống kiểm chứng | Kết quả kỳ vọng quan sát được | Trạng thái xác thực trên Prototype |
| :---: | :--- | :--- | :---: |
| **TC-01** | Kiểm tra cộng dồn phân bổ hóa đơn H01 | Hóa đơn 360k: Pizza 180k chia 3 (An 60k, Bình 60k, Chi 60k); Nước 60k chia 2 (An 30k, Chi 30k); Mì 120k thuộc Bình. Tổng: An dùng 90k, Bình dùng 180k, Chi dùng 90k. An ứng 360k nên cần thu của Bình 180k và Chi 90k (Tổng thu 270k). Cân bằng chính xác 100%. | Khớp hoàn toàn tại S07, S11, S21 |
| **TC-02** | Xử lý ảnh OCR không đạt chuẩn | Khi ảnh mờ hoặc người dùng từ chối cấp quyền camera, ứng dụng hiển thị thông báo hướng dẫn rõ ràng, cung cấp nút chọn lại ảnh hoặc chuyển sang nhập tay, không gây crash app. | [Figma Node 217-7831](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=217-7831) |
| **TC-03** | Thay đổi không gian nhóm khi đã gán món | Khi người dùng đổi nhóm trong lúc soạn nháp, hệ thống cảnh báo các thành viên cũ không thuộc nhóm mới sẽ bị xóa khỏi phân bổ, yêu cầu người dùng xác nhận rà soát lại. | [Figma Node 222-7961](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=222-7961) |
| **TC-04** | Xung đột số dư công nợ khi xác nhận | Nếu số dư nợ bị thay đổi bởi thiết bị khác trong lúc người dùng đang mở màn hình xác nhận, hệ thống dừng ghi nhận và yêu cầu tải lại số liệu mới nhất. | [Figma Node 269-12242](https://www.figma.com/proto/gqBqlf3korF52A58nUjxSx?node-id=269-12242) |
| **TC-05** | Truy cập liên kết chia sẻ đã thu hồi | Người dùng bên ngoài bấm vào link đã bị chủ hóa đơn thu hồi sẽ nhận được thông báo "Liên kết chia sẻ đã hết hiệu lực hoặc bị xóa". | Đạt yêu cầu tại U014 |

---

<a id="phu-luc-a-danh-muc-va-quy-chuan-man-hinh-ung-dung"></a>

## Phụ lục A. Danh mục và Quy chuẩn màn hình ứng dụng

Bảng tổng hợp chi tiết toàn bộ các màn hình ứng dụng (Screens) theo mã thiết kế chuẩn hóa của Nhóm 08:

| Mã màn hình | Tên màn hình giao diện | Thành phần UI chính | Thao tác điều hướng & Hành động | Use Case ánh xạ |
| :---: | :--- | :--- | :--- | :---: |
| **S01** | Đăng nhập & Giới thiệu | Giới thiệu app, Form Email/Password, Nút Google, Nút Dùng thử, Nút Quên mật khẩu. | Đăng nhập thành công mở S05; Dùng thử mở S05 chế độ khách; Quên mật khẩu mở S04. | U003 |
| **S03** | Đăng ký tài khoản | Form Tên, Email, Mật khẩu, Checkbox điều khoản, Nút Đăng ký. | Xác thực thành công mở hộp thoại hỏi đồng bộ dữ liệu khách; sau đó chuyển vào S05. | U003 |
| **S04** | Quên mật khẩu | Ô nhập Email khôi phục, Nút Gửi mã xác nhận, Nút quay lại. | Nhấn gửi mở màn hình nhập mã OTP 6 số; sau đó chuyển sang Đặt mật khẩu mới. | U015 |
| **S05** | Trang chủ | Thanh tìm kiếm toàn app, Khối Nhóm, Danh sách Bạn bè, Nút tạo mới (+), Bottom Navigation. | Bấm vào Nhóm mở S17; bấm Bạn bè mở công nợ cặp; bấm (+) mở menu Quét/Nhập hóa đơn. | U006, U007, U001 |
| **S06** | Kho hóa đơn | Tab Công tắc Kho / Thùng rác, Danh sách hóa đơn gom theo ngày, Nhãn trạng thái. | Chạm hóa đơn mở S07; chạm bản nháp mở tiếp tục soạn; gạt Thùng rác mở nháp đã bỏ. | U007, U013 |
| **S07** | Chi tiết hóa đơn | Header tên/ngày/nơi mua, Chi tiết từng dòng hàng, Bảng phân bổ người dùng, Nút Điều chỉnh/Hủy. | Mở xem ảnh gốc; bấm Điều chỉnh mở U010; bấm Hủy mở U017; bấm Chia sẻ mở link. | U007, U010, U014, U017 |
| **S08** | Thêm hóa đơn (Soạn nháp) | Chọn phạm vi (Cá nhân/Nhóm/Trực tiếp), Tên, Ngày, Cửa hàng, Người ứng tiền, Danh sách dòng. | Thêm dòng mở S09; gán người mở S12; gửi nhóm mở S14; xem lại mở S13. | U001, U013 |
| **S09** | Chỉnh sửa dòng hàng | Ô nhập Tên mặt hàng, Ô nhập Đơn giá, Bộ tăng giảm Số lượng, Chọn danh mục. | Bấm Áp dụng tính lại thành tiền; bấm Hủy quay về màn hình trước. | U001, U004 |
| **S10** | Quét hóa đơn (Camera) | Viewfinder máy ảnh, Nút chụp, Nút bật Flash, Nút chọn ảnh từ Thư viện. | Chụp/chọn ảnh thành công chuyển sang tiến trình OCR và mở màn hình rà soát S11. | U004 |
| **S11** | Rà soát hóa đơn OCR | Thanh cảnh báo lệch tổng tiền, Danh sách dòng bóc tách được, Nút thêm dòng, Nút Tiếp tục. | Sửa dòng sai mở S09; xóa dòng thừa; sau khi khớp tổng bấm Tiếp tục để sang bước gán người. | U004 |
| **S12** | Gán người dùng theo món | Tên món, Thành tiền, Danh sách thành viên kèm Checkbox và số tiền tạm tính mỗi người. | Tick chọn thành viên; hệ thống tự chia đều; bấm Tiếp tục để chuyển sang món kế tiếp. | U001 |
| **S13** | Xem lại phân bổ hóa đơn | Tổng tiền, Người ứng, Thẻ chi tiết số tiền từng thành viên chịu, Nút Sửa, Nút Chốt hóa đơn. | Bấm Sửa quay lại bước trước; bấm Chốt hóa đơn ghi nhận chính thức và cập nhật nợ. | U001 |
| **S14** | Chọn món bạn dùng | Danh sách các món trong hóa đơn nhóm, Checkbox lựa chọn cá nhân, Tổng tiền tạm tính. | Tick chọn món đã dùng; bấm Gửi lựa chọn; chuyển sang trạng thái chờ duyệt. | U005 |
| **S15** | Duyệt phần sử dụng | Danh sách thành viên đã gửi lựa chọn, Thẻ chi tiết món họ chọn, Nút Duyệt, Nút Từ chối. | Chủ hóa đơn kiểm tra; bấm Duyệt để chốt tỷ lệ phân bổ của thành viên đó vào hóa đơn. | U005 |
| **S16** | Danh sách nhóm | Danh sách nhóm đang tham gia, Danh sách lời mời chờ chấp nhận, Nút Tạo nhóm mới. | Chọn nhóm mở S17; bấm chấp nhận lời mời để gia nhập; bấm Tạo nhóm mở form tạo. | U006 |
| **S17** | Không gian nhóm | Header nhóm, Tổng chi tiêu nhóm, Dư nợ nhóm, Danh sách hóa đơn nhóm, Nút Tất toán. | Mở hóa đơn nhóm; bấm Quản lý thành viên mở S18; bấm Tất toán chuyển sang S20. | U006, U007, U008 |
| **S18** | Quản lý thành viên | Danh sách thành viên kèm vai trò, Nút Mời bạn bè, Nút Rời nhóm, Menu quản trị. | Phân quyền; xóa thành viên; tạo mã mời; kiểm tra cảnh báo công nợ trước khi rời. | U006 |
| **S19** | Quản lý công nợ | 2 Tab lớn: Cần trả & Cần nhận, Danh sách khoản nợ theo người, Nút Lập đợt tất toán. | Chọn khoản nợ mở chi tiết thanh toán; bấm Lập đợt tất toán chuyển sang S20. | U008, U009, U002 |
| **S20** | Chọn hóa đơn tất toán | Chọn phạm vi (Cặp / Nhóm), Danh sách hóa đơn còn nợ có thể tick chọn, Nút Xem phương án. | Tick chọn hóa đơn; bấm Xem phương án chuyển sang màn hình tính toán S21. | U008 |
| **S21** | Phương án tất toán tối ưu | Danh sách các lệnh chuyển tiền tối giản (Ai trả Ai bao nhiêu), Danh sách hóa đơn căn cứ. | Bấm Xác nhận tạo đợt tất toán để chính thức tạo đợt và phát thông báo nghĩa vụ nợ. | U008 |
| **S22** | Chi tiết đợt tất toán | Tiến độ hoàn thành (Ví dụ: 1/2 khoản đã xong), Danh sách khoản nợ thành phần. | Bên trả bấm Báo chuyển; Bên nhận bấm mở màn hình Xác nhận nhận tiền S23. | U008, U009, U002 |
| **S23** | Xác nhận nhận tiền | Tên người trả, Số tiền báo chuyển, Hóa đơn gốc, Nút "Tôi đã nhận đủ", Nút "Chưa thấy tiền". | Đối soát ngân hàng; bấm Nhận đủ để đóng nợ; bấm Chưa thấy tiền để cảnh báo; hỗ trợ nhận thiếu. | U002 |
| **S24** | Tra cứu mặt hàng | Thanh tìm kiếm sản phẩm, Lịch sử từ khóa tìm kiếm gần đây, Danh sách kết quả gợi ý. | Nhập tên món (ví dụ Cà phê đen); chọn kết quả để mở màn hình lịch sử giá S25. | U011 |
| **S25** | Chi tiết lịch sử giá | Tên sản phẩm, Đơn giá gần nhất, Biểu đồ/Danh sách các lần mua (Ngày, Nơi mua, Giá, Đơn vị). | Nhấn vào một lần mua để mở ngược lại hóa đơn gốc đã mua sản phẩm đó. | U011 |
| **S26** | Báo cáo chi tiêu tháng | Bộ chọn tháng/năm, Tổng chi tiêu cá nhân, Biểu đồ tỷ lệ danh mục, Danh sách chi tiết. | Chuyển đổi tháng; nhấn vào danh mục để lọc các món hàng cấu thành. | U011 |
| **S27** | Hộp thông báo | Danh sách thông báo xếp theo thời gian, Nút Đánh dấu đã đọc tất cả, Bộ lọc tin. | Chạm vào thông báo để dẫn trực tiếp đến màn hình nghiệp vụ tương ứng cần xử lý. | U012 |
| **S28** | Dashboard Cá nhân | Avatar, Tên người dùng, Tổng chi tiêu tháng, Khối Cần trả/Cần nhận, Nút Cài đặt. | Bấm Cần trả/Cần nhận mở S19; bấm Chi tiêu mở S26; bấm Cài đặt mở trang thiết lập. | U016, U011, U008 |
| **Cài đặt** | Cài đặt & Tùy chọn | Chỉnh sửa hồ sơ, Cấu hình nhận tiền (STK/QR), Cài đặt thông báo, Nút Đăng xuất. | Cập nhật STK/QR nhận tiền để phục vụ tất toán; Đăng xuất an toàn khỏi hệ thống. | U016 |

---
*Tài liệu phân tích yêu cầu phần mềm ExMa (Template 1) được hoàn thiện bởi thành viên Võ Đình Trường, Nhóm 08 - NMCNPM.*

