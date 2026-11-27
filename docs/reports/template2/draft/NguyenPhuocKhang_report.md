---
title: SOFTWARE DESIGN
project: ExMa — Nhóm 08
cover-project: NMCNPM - ExMa - 08
course: Nhập môn Công nghệ phần mềm
render:
  paper: A4
  landscape: false
  cover: true
  toc: true
  toc-depth: 2
  section-page-breaks: true
---

<style>
figure img { max-height: 6.6in; }
.flow-label { break-after: avoid; }
td:first-child { overflow-wrap: normal; word-break: normal; min-width: 54pt; }
</style>

# ExMa – Expense Management

**RP1 Template 2 — Nguyễn Phước Khang (24120189), vai trò AI.** Báo cáo thiết kế ExMa kế thừa Template 0 và Template 1. Các chương dùng chung giữ phân công của nhóm. Phần AI đặc tả kiến trúc, dữ liệu, luồng rà và mức kiểm chứng của bản bàn giao.

# 1. Bảng đánh giá thành viên {#chuong-1}

Tỷ lệ đóng góp và chữ ký để trống chờ các thành viên xác nhận.

| MSSV | Họ tên | Vai trò | % đóng góp | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối & Flutter hỗ trợ (DP) | | |
| 24120189 | Nguyễn Phước Khang | AI on-device (AI) | | |
| 24120219 | Nguyễn Lê Minh Quân | Lập trình Flutter chính (FE) | | |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu (BE) | | |

# 2. Mô hình quan niệm {#chuong-2}

## 2.1. Sơ đồ EER ngữ nghĩa (BE)

**Chờ BE cung cấp sơ đồ nguồn.** EER thể hiện thực thể, quan hệ, lực lượng tham gia và ràng buộc ngữ nghĩa; phân biệt với ERD vật lý ở 4.1.1. DP rà ranh giới Khách/Cache; FE và AI rà dữ liệu dùng trên thiết bị.

| Nhóm thực thể | Quan hệ và bất biến cần diễn giải | Nguồn |
| --- | --- | --- |
| Tài khoản, challenge email, nhóm, thành viên, lời mời | Chấp nhận lời mời mới tạo thành viên; chủ nhóm không có quyền thay chủ hóa đơn | HD04 |
| Hóa đơn, dòng hàng, phần phân bổ | Một người ứng bằng chủ trong MVP; tổng phân bổ bằng tổng dòng; PERSONAL chỉ chủ hưởng | HD01, HD03 |
| Yêu cầu khai, đề nghị khai phần | Request OPEN/CLOSED; submission PENDING/APPROVED/REJECTED/SUPERSEDED; chờ duyệt chưa tạo nợ | HD03, HD04 |
| Sổ nguồn nghĩa vụ | Chỉ sinh sau xác nhận, không tự nợ; phần bù trừ tách tiền thực nhận | HD06 |
| Đợt tất toán, nguồn giữ chỗ, khoản chuyển, phân bổ nguồn, ghi nhận nhận đủ | Một nguồn chỉ có một giữ chỗ ACTIVE; báo chuyển chưa giảm nợ; nhận đủ khấu trừ đúng một lần | HD06 |
| Hồ sơ nhận tiền, thông báo | QR private theo quyền; thông báo không thay trạng thái nghiệp vụ | HD04, HD06 |
| Kho khách, cache tài khoản, ảnh hóa đơn, dữ liệu AI | Namespace độc lập, ảnh giữ cục bộ; OCR và gợi ý không tự xác nhận | HD02, HD05, HD07 |

# 3. Thiết kế kiến trúc {#chuong-3}

**C4 Model là chuẩn tham khảo theo mẫu Template 2.** Nhóm chọn Cây phân rã dọc + C4 Level 1–3 và bảng Design Patterns để trình bày. Bốn service trong Proposal được ánh xạ thành bốn module logic trong **một Modular Monolith FastAPI**, dùng chung PostgreSQL; không mặc định có bốn dịch vụ triển khai độc lập.

| Proposal | Module FastAPI | Trách nhiệm | Nguồn |
| --- | --- | --- | --- |
| Expense Service | `expense` | Hóa đơn, dòng, phân bổ, tra cứu và thống kê | HD03, HD07 |
| Group Service | `group` | Nhóm, lời mời, khai và duyệt phần | HD04 |
| Settlement Service | `settlement` | Ledger, giữ chỗ, bù trừ, khoản chuyển, nhận đủ, hồ sơ QR | HD06 |
| Notification Service | `notification` | Thông báo lưu DB và adapter FCM sau commit | HD06 |

Auth/OTP và phân quyền là năng lực dùng chung. BE bổ sung sơ đồ phụ thuộc module, ranh giới transaction và cấu hình triển khai Docker/HTTPS; không suy ra kiến trúc từ tên service.

## 3.1. Cây phân rã dọc (DP)

**DP phụ trách cây phân rã dọc.** Từ hệ thống → Flutter/FastAPI/PostgreSQL → bốn module nghiệp vụ → các thành phần; tách kho khách, cache đọc tài khoản và AI on-device. Ghi chủ sở hữu và đường truy vết sang 3.2, 4 và Phụ lục A.

## 3.2. C4 Model

### 3.2.1. C4 L1 Context (DP)

**DP phụ trách sơ đồ ngữ cảnh.** Actor Khách, chủ hóa đơn, thành viên/chủ nhóm, bên trả/nhận; hệ thống ExMa, email, FCM và ứng dụng ngân hàng bên ngoài. ExMa không giữ/chuyển tiền; ngân hàng không tự xác nhận giao dịch cho ExMa.

### 3.2.2. C4 L2 Container (DP)

**DP phụ trách sơ đồ container.** Flutter Android 8+, SQLite/ảnh cục bộ, FastAPI, PostgreSQL, QR private và adapter email/FCM. Ghi REST HTTPS/JWT, dữ liệu cấu trúc đồng bộ và ranh giới mạng. Bổ sung môi trường dev/staging/production, secret ngoài repo, sao lưu ngoài máy chủ.

### 3.2.3. C4 L3 Backend (BE)

**BE phụ trách sơ đồ thành phần backend.** Router → xác thực/quyền → service nghiệp vụ → repository/transaction PostgreSQL; idempotency, hai version, ledger và khóa cấp đợt. Gửi email/FCM sau transaction; ghi cách xử lý lỗi gửi và tải lại trạng thái.

### 3.2.4. C4 L3 ứng dụng Flutter (FE + DP)

**FE và DP phụ trách kiến trúc Flutter.** GoRouter điều hướng theo trạng thái phiên. Riverpod cung cấp bộ điều khiển và chọn nguồn dữ liệu qua giao diện repository. Trong thiết kế, chế độ khách ghi vào kho SQLite cục bộ. Chế độ tài khoản ưu tiên dữ liệu từ máy chủ và có lớp cache đọc. `DataEnvelope` chuyển dữ liệu và thông tin độ mới cho giao diện.

### 3.2.5. C4 L3 AI On-Device (AI) {#ai-kien-truc}

Mô-đun AI hỗ trợ luồng nhập hóa đơn UC-04. FE6 là luồng quét và rà dòng hàng từ một ảnh. FE2 là luồng soạn nháp, hỗ trợ phân loại theo tên món và đề xuất tổ hợp người hưởng. Nhánh OCR thật xử lý ảnh bằng OpenCV, ML Kit Latin và parser trên thiết bị. Từ điển và gợi ý cũng được xử lý cục bộ. Việc lưu nháp, kiểm tra quyền nghiệp vụ, phân bổ và xác nhận hóa đơn thuộc luồng hóa đơn theo HD02 và HD03.

Trong T2, mỗi lượt OCR nhận một ảnh. Sửa ở FE6 cập nhật dòng đang rà để đưa vào nháp. Nhận xét Template 1 về nhận dạng nhiều hóa đơn và học từ chỉnh sửa được xem xét ở [mục 3.2.6](#ai-mvp-de-xuat).

![Hình 3.1 — C4 L3 của AI trong ứng dụng Flutter](../images/NguyenPhuocKhang/ai_c4_l3.png)

Hình 3.1 dùng nền xanh cho thành phần đã triển khai trong Dart/FE và asset, nền vàng cho nhánh native dùng trong lab, viền đứt cho nguồn DP chờ tích hợp. Các mức bằng chứng của từng nhánh được ghi ở [Phụ lục B](#phu-luc-b).

#### Thành phần và hợp đồng

Bảng dưới đây mô tả cách các thành phần trao đổi dữ liệu trong luồng quét và luồng nhập tay. Kiểu dữ liệu và điều kiện hợp lệ được đặc tả ở [mục 4.2.4](#ai-du-lieu).

| Thành phần | Trách nhiệm và giao diện | Đầu vào → đầu ra và quan hệ |
| --- | --- | --- |
| Chọn ảnh | `ReceiptImagePicker.pickImage`. `CorrectingReceiptImagePicker` bọc bộ chọn ảnh để gọi bước chỉnh phối cảnh. | Nguồn camera hoặc thư viện → đường dẫn ảnh dành cho OCR, hoặc `null` nếu hủy. Wrapper giữ cả thông tin ảnh gốc và ảnh đã chọn cho OCR. |
| Chỉnh phối cảnh | Plugin Android điều phối `ReceiptPerspective` dùng OpenCV. | Đường dẫn ảnh gốc → quyết định chỉnh và JPEG nếu đạt. Wrapper dùng ảnh gốc khi bước chỉnh từ chối hoặc lỗi. |
| Nhận dạng chữ | `MlKitOcrEngine` triển khai `OcrEngine.recognizeImage` qua adapter Android. | Đường dẫn ảnh → `OcrRawResult` chứa chữ hoặc mã lỗi. Kết quả thành công có thể kèm tọa độ, dùng cho parser bố cục. |
| Parser văn bản | `VietnameseReceiptParser` triển khai `ReceiptParser.parse` và giữ ghi chú nội bộ. | Chữ OCR theo dòng → `OcrParseResult` gồm dòng hàng, cờ rà và tổng. Parser bố cục gọi parser văn bản khi thiếu bằng chứng vị trí. |
| Parser bố cục v3 | `LayoutReceiptParser` triển khai `ReceiptParser.parse`. `analyze` cung cấp thêm bằng chứng và đối soát. | Chữ và tọa độ → dòng/cột đã dựng, dữ liệu rà cho FE6 và thông tin đối soát cấp hóa đơn. |
| Phân loại | `KeywordCategoryClassifier` triển khai `CategoryClassifier.classify`. | Tên món → `CategorySuggestion` theo từ điển đóng gói. FE2 và hai parser có thể dùng cùng bộ phân loại. |
| Gợi ý người hưởng | `HistoryBeneficiarySuggester` triển khai `BeneficiarySuggester.suggest`. | Tên món, namespace, nhóm và ID được phép → tổ hợp người hưởng, số hóa đơn ủng hộ và lý do, hoặc `null`. |
| Nguồn lịch sử | `BeneficiaryHistorySource.load` cung cấp lịch sử theo quyền đọc. DP phụ trách nguồn thật. | Namespace, nhóm → danh sách `BeneficiaryHistoryItem` cho bộ gợi ý. `InMemoryBeneficiaryHistory` cung cấp nguồn thử. |
| Ghép thành phần (composition) | Riverpod cung cấp cùng giao diện cho FE2 và FE6. | Cấu hình chọn ngăn xếp mock hoặc ngăn xếp OCR thật và cấp bộ phân loại, nguồn lịch sử khi có. |
| Rà và soạn nháp | `OcrReviewController` quản lý vùng rà. FE2 quản lý dòng hàng của nháp. | FE6 nhận `OcrParseResult` và chỉ trả `BillItemInput` sau khi áp dụng. FE2 nhận dòng mới và để người dùng quyết định người hưởng. |

![Hình 3.2 — Các interface và lớp thực hiện AI](../images/NguyenPhuocKhang/ai_class.png)

Mũi tên tam giác nét đứt chỉ quan hệ triển khai giao diện. Hai parser có thể dùng chung `CategoryClassifier` và đều trả `OcrParseResult` theo cùng hợp đồng với FE6.

#### AI2 — Phát hiện giấy, chỉnh phối cảnh và nhận dạng

**OpenCV.** Mục đích là đưa vùng giấy nghiêng về mặt phẳng chữ nhật khi có đủ bằng chứng biên. Đầu vào là đường dẫn ảnh. Wrapper lấy ảnh từ picker, thử giữ một bản nguyên byte với `retainOriginal`, rồi gọi `correctImage` qua `exma.ai/receipt`. Kotlin giải mã theo EXIF với giới hạn kích thước, thu nhỏ khung dò, chuyển xám, làm mờ và tìm cạnh Canny. Contour và xấp xỉ đa giác tạo ứng viên tứ giác. Bộ lọc kiểm tra hình học, phần biên được hỗ trợ và tương phản ở hai phía cạnh. Phần xếp hạng gộp các ứng viên chồng lấp và từ chối khi hai ứng viên tốt nhất quá sát điểm. Với ứng viên được chấp nhận, bốn góc được ánh xạ về bitmap nguồn, tính phép biến đổi phối cảnh và ghi JPEG riêng vào cache. Với ảnh không có vùng giấy đủ tin cậy, vùng giấy mơ hồ, OpenCV thiếu hoặc xử lý lỗi, wrapper trả ảnh gốc khả dụng. Lỗi từ picker được chuyển lên FE6.

**ML Kit.** Mục đích là lấy chữ và tọa độ từ đường dẫn ảnh do picker trả. `MlKitOcrEngine` gọi `recognizeLatin` trên cùng channel. Plugin Android giải mã ảnh theo EXIF, chạy bộ nhận dạng Latin đóng gói trên worker tuần tự và trả toàn văn, danh sách dòng, cây block–line–element. Adapter kiểm kiểu phản hồi. Chữ hợp lệ kèm geometry hợp lệ cho `PositionedOcrResult`; chữ hợp lệ thiếu geometry vẫn cho `OcrRawResult` thành công. Chữ rỗng hoặc chỉ có khoảng trắng trả `noTextDetected`. Đường dẫn rỗng hoặc ảnh hỏng trả `imageUnreadable`; lỗi quyền trả `permissionDenied`; plugin hoặc engine thiếu trả `engineUnavailable`; phản hồi sai kiểu hoặc lỗi không ánh xạ trả `unknown`. FE6 cho chọn lại hoặc nhập tay khi lỗi.

#### AI3 — Từ kết quả nhận dạng đến dữ liệu rà

**Parser văn bản.** Mục đích là trích dòng hàng từ `fullText` hoặc `lines` khi thiếu toàn văn. Parser chỉ phân tích lượt nhận dạng thành công và bỏ đầu vào JSON dạng fixture. Nó tách tiêu đề, siêu dữ liệu, tổng in, điều chỉnh và thanh toán trước khi diễn giải dòng món. Các quy tắc nhận dạng cột tab/dấu đứng, biểu thức `SL × giá`, hoặc hậu tố số theo cấu trúc dòng. Tên đang chờ có thể nối với dòng số ngay sau đó. Sau khi đọc số và phân loại tên món, parser tạo từng `ParsedReceiptItem` cùng lý do rà và giữ dòng gốc; trường không đủ bằng chứng để xác định nhận `null`. Ví dụ mẫu HD05 dạng chữ `Pizza 1x180.000 180.000` cho SL `"1"`, đơn giá 180.000 VND, thành tiền 180.000 VND. Với tên kéo dài qua nhiều dòng hoặc văn bản đã bị xếp theo cột, quy tắc nối có thể mất tên hay không dựng được món, như các ca ở Phụ lục B.

**Parser bố cục v3.** Mục đích là tận dụng vị trí ô trên ảnh thay vì phụ thuộc thứ tự đọc do SDK trả. Đầu vào ưu tiên `PositionedOcrResult`. Nếu hình học không dựng được hoặc thiếu cả nhãn cột lẫn bằng chứng số ở các hàng ứng viên, `LayoutReceiptParser` dùng đường văn bản. Các bước chính:

1. Duyệt vùng chữ, ưu tiên element đủ tọa độ hoặc lấy cả line; ước lượng độ nghiêng từ góc dòng, gom token theo tung độ đã bù nghiêng và sắp theo hoành độ trong mỗi dải. Dải cạnh tranh giữ dấu mơ hồ.
2. Nhận diện nhãn tên, SL, đơn giá, thành tiền và các vai trò phụ như đơn vị hoặc STT. Tách siêu dữ liệu, vùng món, tổng in và ghi chú. Ghép tên xuống dòng khi vị trí và khoảng cách cung cấp đủ bằng chứng.
3. Gán cột theo vị trí nhãn và các trục số lặp theo hàng. Khi thiếu nhãn, chỉ suy vai trò nếu có bằng chứng độc lập như nhiều hàng đồng dạng và tích SL × giá khớp số in. Trường hợp tranh cột, trùng cột hoặc chưa gán được số giữ bằng chứng để rà. Ví dụ, nếu `14,000` và `14 000` nằm ở hai cột tiền nên SL vẫn `null`, đơn giá là 14.000 VND, có cờ `missingQuantity`. Ở ca khác, `1,250` nằm trong cột SL được xác nhận nên đọc là `"1.250"` và nhân 12.000 thành 15.000 VND.
4. Tách thành tiền quan sát với thành tiền tính. Nếu cả hai có và khác nhau, gắn `totalMismatch`; số, vị trí hoặc vai trò chưa rõ có thể sinh `priceLowConfidence`. Xuất DTO HD05 cho FE6; `analyze()` giữ riêng `evidence`, `notes` và `balance` cho kiểm chứng.

**Quy tắc số và tổng.** Cả hai parser dùng SL thập phân dương theo `ExactQuantity` (tối đa 8 chữ số nguyên, 4 chữ số lẻ) và tiền VND nguyên không âm trong miền int64. Tiền có dấu phân nhóm hợp lệ được đọc thành số nguyên; đơn giá hoặc SL thiếu vẫn `null`. Tích có phần lẻ VND sinh `nonIntegerLineTotal`; tràn miền sinh cờ cần rà. Tổng tính chỉ cộng các tích hợp lệ. Với layout, `lineTotalVnd` có thể giữ thành tiền in khi thiếu tích; khi đó FE6 vẫn yêu cầu sửa dữ liệu thiếu. Parser văn bản giữ tổng in nếu các ứng viên số nhất quán. Layout ưu tiên nhãn tổng thanh toán hơn tổng thường và giữ `null` nếu các ứng viên cùng hạng xung đột. `discrepancyVnd` bằng tổng in trừ tổng tính, có dấu. Đối soát nội bộ của layout xét riêng các khoản điều chỉnh đọc được như chiết khấu hoặc phụ thu trước tổng in. Khoản mơ hồ có thể khiến đối soát chưa kết luận được. Các khoản điều chỉnh được giữ làm ghi chú, tách khỏi dòng hàng.

**Đầu ra và giới hạn.** Không có dòng cho `failedNoItems`. Dòng cần rà, chênh tổng hoặc ghi chú có vấn đề có thể đưa kết quả về `partialReviewRequired`; các dòng đọc đủ điều kiện cho `readyForReview`. Ghi chú cấp hóa đơn nằm ở chi tiết phân tích của AI. Bản FE6 hiện hiển thị cảnh báo dòng, tổng in và chênh lệch, nên một ghi chú riêng cấp hóa đơn có thể chưa hiện thành cảnh báo cụ thể trên màn. Giá trị sai ngay từ OCR, ảnh mất chữ, nhãn bị biến dạng hoặc bố cục ít hàng vẫn có thể làm kết quả thiếu/lệch.

#### AI4 — Phân loại từ khóa

Mục đích là gợi ý một mã nhóm HD01 từ tên món. Loader nhận asset và kiểm phiên bản, đủ mã nhóm, mã duy nhất, nhãn hiển thị và danh sách từ khóa hợp lệ. Cả từ khóa lẫn tên món được chuyển thường, bỏ dấu tiếng Việt (kể cả dấu kết hợp), đổi đ thành d, thay chuỗi ký tự ngoài `[a-z0-9]` bằng một khoảng trắng và trim theo HD07. So khớp cụm nguyên từ bằng khoảng trắng ở hai biên. Khi nhiều cụm khớp, chọn cụm nhiều từ nhất, sau đó cụm chuẩn hóa dài hơn. Nếu vẫn hòa, giữ cụm gặp trước theo thứ tự nhóm và từ khóa trong asset. Ví dụ, cụm `nước rửa chén` khớp `UTILITIES` vì có nhiều từ hơn từ khóa `nước`. `taxi giày` và `giày taxi` cùng chọn `TRANSPORT` theo thứ tự asset. Tên ngoài từ điển trả `UNCATEGORIZED`; asset sai schema làm loader báo `FormatException`. Phương pháp phụ thuộc độ phủ từ khóa và độ đúng của tên. FE2 gợi ý khi nhập tên mới và giữ lựa chọn thủ công hoặc phân loại của dòng đã có. FE6 cho sửa phân loại do parser đưa ra; màn sửa OCR giữ lựa chọn đó khi người dùng chỉnh tên.

#### AI5 — Gợi ý tổ hợp người hưởng theo lịch sử

Mục đích là đưa ra một tổ hợp từng xuất hiện cho đúng món và phạm vi hiện hành. FE2 truyền tên, namespace phiên, `groupId` và danh sách `allowedParticipantIds`. Thuật toán thực hiện như sau:

1. Chuẩn hóa tên theo HD07 và lập tập ID cho phép. Trả `null` sớm nếu tên chuẩn hóa, namespace hoặc tập ID không có dữ liệu dùng được.
2. Gọi `source.load` với namespace và nhóm. Chỉ giữ dòng có namespace và nhóm khớp chính xác (`null` là hóa đơn không nhóm), `BillStatus.confirmed`, `billId` khác trắng, tên chuẩn hóa khớp chính xác và tập người hưởng khác rỗng. Mọi ID trong tổ hợp phải thuộc tập cho phép. Tổ hợp có ID ngoài phạm vi bị loại cả tổ hợp.
3. Bỏ ID trùng, sắp tăng dần theo `String.compareTo` và nhóm theo tổ hợp. Mỗi `billId` chỉ góp một lượt cho mỗi tổ hợp. Chọn tổ hợp có nhiều hóa đơn nhất. Khi hòa, so lần lượt ID đã sắp tăng dần; nếu cùng tiền tố thì tổ hợp ngắn hơn đứng trước.
4. Trả `BeneficiarySuggestion` với ID được chọn, số hóa đơn ủng hộ và lý do hiển thị. Không có ứng viên thì trả `null`. Nếu nguồn ném lỗi, FE2 báo chưa tải được gợi ý và giữ thao tác chọn tay.

Ví dụ, hóa đơn `1` có hai dòng cùng tổ hợp An–Chi và hóa đơn `2` dùng tên biến thể `CÀ  PHÊ, ĐEN`. Hai hóa đơn đóng góp hai lượt, nên `[an, chi]` thắng tổ hợp của hóa đơn `3` có một lượt. FE2 nhận gợi ý mà chưa đổi danh sách đã chọn. Chỉ khi người dùng bấm **Dùng gợi ý**, hộp thoại lọc lại theo các ID đang được phép, cập nhật lựa chọn rồi chờ **Lưu món**. Nút gợi ý áp dụng cho phạm vi ngoài PERSONAL; dòng OCR đến cùng hộp thoại FE2 sau khi đưa vào nháp.

#### Composition và quyền quyết định của người dùng

| Composition | Thành phần được chọn | Trạng thái ở T2 |
| --- | --- | --- |
| `aiManualEntryOverrides` | Dùng bộ phân loại từ khóa cho FE2 và bộ gợi ý người hưởng khi có nguồn. FE6 dùng `MockOcrService` cho cả nhận dạng và phân tích, cùng đọc kết quả mẫu có sẵn. | App chính dùng cấu hình demo với OCR mock và bộ gợi ý người hưởng giả lập. |
| `aiReceiptOverrides` | Dùng lại cấu hình nhập tay. FE6 chọn bộ chỉnh ảnh, ML Kit và parser bố cục v3. | OpenCV và ML Kit chạy trong lab Android. App chính chờ tích hợp plugin. AI5 có bộ gợi ý, chờ DP cung cấp lịch sử thật. |

FE6 giữ kết quả tách khỏi nháp và cho sửa hoặc xóa từng dòng. `canApply` yêu cầu còn ít nhất một dòng và tất cả dòng qua kiểm tra, gồm cờ rà đã xử lý và thành tiền khớp phép nhân. Chênh tổng in vẫn được hiển thị khi có và riêng chênh tổng không khóa nút áp dụng. Khi người dùng áp dụng, `appendOcrItems` nối các dòng vào cuối bản nháp còn chỉnh được và chuyển bước gán người hưởng. PERSONAL gán chủ hóa đơn theo quy tắc FE2/HD03; các phạm vi khác bắt đầu với tập người hưởng rỗng. Hủy OCR hoặc rời màn trước khi áp dụng giữ nháp đang soạn. Luồng OCR kết thúc ở nháp; xác nhận hóa đơn là thao tác riêng. [Activity và trạng thái](#ai-luong-ocr)

### 3.2.6. Thiết kế đề xuất cho MVP {#ai-mvp-de-xuat}

Phần này là đề xuất chờ nhóm thống nhất, chưa triển khai hoặc kiểm chứng. Phạm vi T2 vẫn theo [mục 3.2.5](#ai-kien-truc). Hai hướng bổ sung là dùng nhiều ảnh nguồn cho một nháp và ghi nhớ phân loại do người dùng chủ động sửa.

#### Nhiều ảnh nguồn cho một nháp hóa đơn

Người dùng tạo một nháp, chọn ảnh đầu và có thể thêm ảnh chụp các đoạn của cùng một hóa đơn dài. Phương án này xử lý nhiều ảnh của **một hóa đơn**. Yêu cầu nhận dạng và tự phân nhóm cả một đợt ảnh của nhiều hóa đơn còn cần làm rõ với nhóm. Việc kiểm ảnh lặp và vùng chồng lấn chỉ xét trong nháp hiện hành. Người dùng có thể dùng lại ảnh cũ để tạo nháp mới mà không nhận cảnh báo trùng từ lịch sử.

![Hình 3.3 — Bổ sung ảnh nguồn cho một nháp. Đề xuất MVP — chưa triển khai](../images/NguyenPhuocKhang/ai_mvp_activity_multi_image.png)

1. **Kiểm ảnh đã thêm.** Cùng hash trong nháp là dấu hiệu của cùng tệp. Với ảnh chụp lại hoặc hai đoạn chồng nhau, chỉ gợi ý dựa trên bằng chứng trong chữ và vị trí. Người dùng xem các vùng nguồn được gợi ý trước khi quyết định.
2. **Rà và tổng hợp nguồn.** Lấy OCR còn hạn từ bộ nhớ đệm hoặc nhận dạng ảnh mới để gợi ý thứ tự và phần chồng lấn. Người dùng có thể bỏ ảnh, đổi thứ tự, quyết định phần nào chỉ xuất hiện một lần hoặc giữ riêng phần chưa chắc. Mỗi dòng tổng hợp giữ liên kết với ảnh và vùng nguồn để đối chiếu. Hai dòng cùng tên và giá vẫn có thể là hai món thật nên cần được giữ nếu chưa có căn cứ chúng là cùng một dòng in.
3. **Tách dòng, đối chiếu và áp dụng.** Parser nhận kết quả đã tổng hợp để tách dòng và đối chiếu tổng. Tổng in lặp trên các ảnh được dùng làm bằng chứng cho cùng một tổng, không được cộng nhiều lần. Nếu các tổng khác nhau mà chưa rõ nguyên nhân, người dùng cần rà. Khi áp dụng, đối chiếu từng ảnh và vùng nguồn với phần đã áp dụng trong nháp. Với phần đã có, người dùng chọn giữ hoặc xác nhận cập nhật. Mỗi lần bổ sung chỉ nối phần mới đã được rà và xác nhận. Hủy bước bổ sung giữ dữ liệu nháp trước đó.

Tiêu chí gợi ý thứ tự, thuật toán ghép và ngưỡng phát hiện phần chồng lấn còn chờ thử nghiệm trên ảnh hóa đơn dài.

#### Cache OCR

Bộ nhớ đệm dự kiến giữ kết quả trong **6 tiếng**. Thời hạn có thể cấu hình và điều chỉnh sau khi đo. Khóa kết hợp namespace phiên, hash ảnh và phiên bản nhận dạng, tiền xử lý. Khóa cũng phân biệt ảnh gốc với biến thể đã chỉnh có thể cho kết quả khác. Mục lưu chứa văn bản nhận dạng gốc và thông tin hình học tương ứng với ảnh đã đưa vào OCR. Dữ liệu người dùng đã sửa thuộc bản nháp.

Lấy được mục còn hạn chỉ bỏ qua bước nhận dạng. Người dùng vẫn quyết định có đưa kết quả vào nháp hay không, kể cả khi tạo hóa đơn mới từ ảnh đã dùng. Mục thiếu hoặc hết hạn phải nhận dạng lại. Thời hạn cache chỉ quyết định khả năng tái sử dụng kết quả OCR. Kiểm trùng tệp trong nháp dùng quy tắc ở Hình 3.3. Bộ nhớ đệm cần giới hạn dung lượng, dọn mục hết hạn hoặc vượt giới hạn và cách ly dữ liệu theo namespace. Mức dung lượng và cách dọn cụ thể còn chờ thử nghiệm.

#### Ghi nhớ chỉnh sửa phân loại

Khi người dùng chủ động đổi phân loại trong màn nhập hoặc rà, hệ thống đề nghị lưu tên món và phân loại mới thành quy tắc cá nhân. Chỉ lần **xác nhận lưu quy tắc** mới tạo hoặc cập nhật quy tắc. Việc gõ tên, chỉnh tạm hoặc hủy thao tác chưa xác nhận không cập nhật kho quy tắc.

![Hình 3.4 — Lưu và dùng quy tắc phân loại cá nhân. Đề xuất MVP — chưa triển khai](../images/NguyenPhuocKhang/ai_mvp_sequence_category_rule.png)

Quy tắc tra theo namespace phiên và tên đã chuẩn hóa HD07 như ở mục AI4. Lần nhập sau dùng quy tắc cá nhân hợp lệ để gợi ý trước từ điển chung. Người dùng vẫn có thể chọn phân loại khác cho dòng đang nhập, sửa hoặc xóa quy tắc đã lưu. Kho khách và từng tài khoản có tập quy tắc riêng, mỗi phiên chỉ đọc tập của mình.

Ghi nhớ ở mức này chỉ tiếp nhận phản hồi về phân loại có xác nhận. Số lượng, đơn giá, thành tiền và tổng giữ theo dữ liệu đang nhập hoặc rà. Đề xuất không yêu cầu huấn luyện lại model OCR. AI5 hiện chỉ đề xuất người hưởng từ lịch sử hóa đơn đã xác nhận và không tham gia lưu hay tra quy tắc phân loại.

## 3.3. Các điểm đặc biệt & Design Patterns

| Điểm / Pattern | Áp dụng và lý do | Minh chứng RP1 cần bổ sung |
| --- | --- | --- |
| Repository + Dependency Injection | Tách nguồn khách khỏi nguồn từ máy chủ. Riverpod chọn nguồn phù hợp với phiên hoặc cấp nguồn giả lập. | Cần minh chứng đổi nguồn đúng khi chuyển chế độ. |
| Adapter / Strategy | AI dùng interface cho OCR và parser. ML Kit có adapter Dart/Android. Adapter email và FCM thuộc BE. | AI xem 3.3.1; phần BE chờ chủ trì bổ sung. |
| Transaction / Unit of Work | Nghiệp vụ và idempotency commit/rollback cùng nhau | Migration, DB test tranh key, payload mismatch |
| Optimistic Concurrency | `expected_version`, `expected_content_version` tránh ghi đè và khai sai nội dung | Ca hai thiết bị, duyệt Bình/gửi Chi |
| State Machine + khóa DB | Khóa bills; khóa batch → transfer → ledger theo ID; Partial Unique Index | Sequence và DB concurrency test |
| Cache-aside, namespace isolation | Cache đọc có stale flag; kho khách không tự nhập vào tài khoản | HT-02, logout/đổi user/mất quyền |
| Rà và áp dụng có chủ đích | OCR trả dòng để rà; người dùng giữ hoặc sửa phân loại và quyết định dùng gợi ý người hưởng. | Fixture HD05 và widget test ở Phụ lục B. |

Đây là các quyết định thiết kế; cột minh chứng phải ghi implementation thật và giới hạn, không mặc định mọi pattern đã được cài đặt.

### 3.3.1. Interface, provider injection và adapter AI

`OcrEngine` và `ReceiptParser` là hai điểm thay chiến lược thực thi. Cấu hình mock cấp cùng một `MockOcrService` cho cả hai vai trò. `aiReceiptOverrides` đổi đồng thời cặp phụ thuộc để mỗi kiểu kết quả được đưa đến đúng parser. Màn quét lấy bộ chọn ảnh, engine và parser trước khi chờ người dùng chọn ảnh.

`MlKitOcrEngine` là adapter chuyển phản hồi và lỗi Kotlin qua `MethodChannel` sang HD05. `CorrectingReceiptImagePicker` bọc một `ReceiptImagePicker`, dùng đường dẫn gốc nếu bước chỉnh không có kết quả và giữ thông tin bản đã chọn cho caller. Cả hai vẫn theo interface mà FE6 sử dụng.

### 3.3.2. Tách nhận dạng, diễn giải và rà soát

Engine trả chữ và tọa độ. Parser diễn giải trường, tạo cờ rà, giữ chuỗi nguồn và đưa gợi ý phân loại. `OcrReviewController` giữ bản sao danh sách để sửa và để FE6 tính lại tổng sau mỗi thay đổi. Chỉ thao tác áp dụng mới trả dữ liệu sang FE2. Điều này cho phép kiểm riêng lỗi OCR, lỗi phân tích và hành vi khi người dùng chỉnh hoặc hủy.

### 3.3.3. Phép tính chính xác và biểu diễn trường thiếu

`ExactQuantity` dùng BigInt theo đơn vị 1/10000 để kiểm tích có chia hết cho 10.000 và nằm trong miền int64. Parser giữ `null` cho trường không xác định. Số 0 chỉ có nghĩa số học, ví dụ tổng của tập dòng rỗng hoặc giá 0 đọc được. Cờ rà và bằng chứng của thành tiền in cho phép kiểm tra trường hợp các số đọc được chưa đủ cơ sở để áp dụng.

### 3.3.4. Cách ly lịch sử theo phiên và nhóm

HD02 tách kho khách `guest:local` khỏi kho của từng tài khoản `user:<id>`. Theo HD03, nguồn chỉ trả hóa đơn mà chủ phiên có quyền đọc theo vai trò trong hóa đơn hoặc nhóm. `HistoryBeneficiarySuggester` kiểm lại namespace, nhóm, trạng thái xác nhận và tập ID cho phép trước khi đếm. Kiểm quyền đọc thực tế, vòng đời cache khi đổi phiên và cung cấp dữ liệu cho AI5 thuộc tích hợp DP.

## 3.4. Ngưỡng NFR nhóm chọn áp dụng

Các ngưỡng dưới đây là mục tiêu nhóm chọn theo Template 1, mục 4.5.3. Các cột minh chứng ghi riêng những gì đã đo và những gì còn chờ.

| NFR | Bộ mẫu / cách đo | Ngưỡng áp dụng | Kết quả và minh chứng |
| --- | --- | --- | --- |
| NFR-08 | Android 8+, RAM 3GB; 30 ảnh rõ/nghiêng/thiếu dòng; từ chọn ảnh đến màn rà; tra cứu 1.000 dòng cùng máy | OCR p95 ≤ 8 giây; tìm kiếm p95 ≤ 1 giây; tác vụ dài có trạng thái xử lý | Có số đo lab riêng ở B.1.2. Chờ đo app chính trên thiết bị mục tiêu và tra cứu qua BE/DP. |
| NFR-10 | 30 ảnh có ground truth; 50 truy vấn có/không dấu, khoảng trắng và tên gần | ≥90% trường tên/giá/số lượng đúng trên ảnh rõ trước rà; ≥90% truy vấn tương đương đúng trong top 5 | Có 30 ca văn bản và 50 truy vấn có đáp án. Chờ số đo trên ảnh thật có nhãn và lượt chạy tra cứu của BE/DP. |
| NFR-12 | Sao lưu ngoài máy chủ và phục hồi môi trường thử; so bản ghi/tổng ledger | RPO ≤24 giờ; RTO ≤4 giờ; giữ 30 bản hằng ngày | Chờ BE/DP log backup và restore |

# 4. Thiết kế dữ liệu {#chuong-4}

## 4.1. Sơ đồ dữ liệu

### 4.1.1. PostgreSQL ERD (BE)

**BE phụ trách ERD PostgreSQL và tệp nguồn.** Thể hiện PK/FK, nullability, CHECK, UNIQUE, index và hành vi xóa; đối chiếu năm nhóm bảng ở 4.2.2. Schema dưới đây là thiết kế cần hiện thực bằng migration, chưa phải xác nhận backend đã tồn tại.

### 4.1.2. SQLite Khách & Cache tài khoản — HT-02, GT-08 (DP)

**DP phụ trách sơ đồ SQLite.** Kho `guest_*` là dữ liệu ghi offline độc lập; `account_read_cache` chỉ cache đọc theo `user:<id>`, chính sách stale theo HD02; `local_bill_images` giữ đường dẫn ảnh theo `(scope_namespace, bill_id)`. Không đồng bộ ảnh hóa đơn lên server, không tự trộn kho khách khi đăng nhập, không trả cache ngoài quyền.

## 4.2. Đặc tả dữ liệu

### 4.2.1. Quy ước kiểu dữ liệu

| Kiểu | PostgreSQL | SQLite / JSON / Dart | Quy tắc |
| --- | --- | --- | --- |
| ID | `VARCHAR(36) COLLATE "C"`, UUIDv7 chữ thường | TEXT / string / String; guest ID ASCII ổn định | Thứ tự chia đồng dư theo ASCII; không dùng tên hiển thị |
| Tiền VND | BIGINT | INTEGER / integer / int 64-bit | Hậu tố `_vnd`; không float/double; số âm chỉ ở số dư ròng |
| Số lượng | NUMERIC(12,4) | TEXT / chuỗi thập phân / Decimal | Dương, tối đa 4 số lẻ; tích đơn giá phải nguyên VND |
| Ngày mua | DATE | TEXT `YYYY-MM-DD` | Không múi giờ; dùng lọc và thống kê |
| Thời điểm | TIMESTAMPTZ | ISO-8601 UTC kết thúc Z | Không nhầm DATE với timestamp |
| Phiên bản | INTEGER NOT NULL DEFAULT 1 | INTEGER / int | version mọi lần ghi; content_version chỉ đổi nội dung/phạm vi |

### 4.2.2. Khung đặc tả năm nhóm bảng PostgreSQL (BE)

Tên chuẩn `claim_submissions` / `payment_receipts` theo HD01 v1.0.1; `claim_proposals` / `receipt_confirmations` ở bản v1.0 là cùng thực thể, không tạo thêm bảng song song. URL `/claim-proposals/{proposal_id}/review` vẫn ánh xạ tới submission. `scope_type` ở mô hình quan niệm ánh xạ trường `scope` của API/bảng dưới đây.

| Nhóm | Bảng / trường cốt lõi | Ràng buộc và phần BE cần hoàn thiện |
| --- | --- | --- |
| 1. Tài khoản & nhóm | `users`, `email_challenges`, `groups`, `group_members`, `group_invitations` | Email duy nhất; mật khẩu băm; OTP 6 số/300s/5 lần/60s; unique thành viên; quyền HD04. BE chốt tên vật lý bảng auth/lời mời và đầy đủ cột/FK/index trong RP1 |
| 2. Hóa đơn & khai phần | `bills` (`version`, `content_version`), `bill_items`, `item_allocations`, `claim_requests`, `claim_submissions` | Submission PENDING/APPROVED/REJECTED/SUPERSEDED, snapshot `bill_content_version`; sửa nội dung/bỏ nháp đóng request và vô hiệu pending nguyên tử; đóng tay vẫn được duyệt pending hiện hành |
| 3. Sổ nguồn | `obligation_ledger` | original − paid_settled − netted_settled = remaining ≥0; không tự nợ; OPEN/RESERVED/SETTLED/VOIDED; sinh sau confirm |
| 4. Tất toán & nhận đủ | `settlement_batches`, `settlement_batch_sources` (`source_status`), `transfer_items`, `transfer_source_allocations`, `payment_receipts` | `uq_active_source_reservation` UNIQUE(obligation_id) WHERE source_status='ACTIVE'; receipt UNIQUE(transfer_id); allocations tổng bằng khoản chuyển; khấu trừ ngay, khóa batch trước transfer/ledger |
| 5. Hồ sơ nhận tiền & hạ tầng | `payment_profiles`, `notifications`, `idempotency_records` | QR private không public URL; thông báo sau commit; idempotency UNIQUE(actor_user_id,http_method,request_path,idempotency_key), SHA-256, snapshot 2xx, expires_at ≥7 ngày |

Mỗi bảng trong RP1 cần: mục đích; cột/kiểu/độ dài; PK/FK; NULL/default; CHECK/UNIQUE/index; nguồn FR/UC; migration và test. Ràng buộc tổng liên bảng thực thi trong transaction, không giả lập bằng CHECK chỉ đọc một dòng.

**Bảng mẫu đầy đủ — `bills` (thiết kế BE3, đối chiếu HD01/HD03):**

| Cột | Kiểu PostgreSQL | NULL / mặc định | Khóa, kiểm tra, ý nghĩa |
| --- | --- | --- | --- |
| id | VARCHAR(36) COLLATE "C" | NOT NULL | PK; UUIDv7 chữ thường |
| owner_id | VARCHAR(36) COLLATE "C" | NOT NULL | FK users.id; chủ có quyền soạn/hủy |
| payer_id | VARCHAR(36) COLLATE "C" | NOT NULL | FK users.id; CHECK payer_id = owner_id trong MVP |
| scope | VARCHAR(16) | NOT NULL | CHECK PERSONAL/DIRECT/GROUP |
| group_id | VARCHAR(36) COLLATE "C" | NULL | FK groups.id; GROUP bắt buộc có, PERSONAL/DIRECT bắt buộc NULL |
| title | TEXT | NOT NULL | Tên sau trim không rỗng; BE chốt độ dài validation |
| merchant_name | TEXT | NULL | Nơi mua, không dùng làm ID |
| purchase_date | DATE | NOT NULL | Ngày dùng tra cứu/thống kê |
| total_amount_vnd | BIGINT | NOT NULL DEFAULT 0 | CHECK ≥0; bằng tổng thành tiền các dòng trong transaction |
| status | VARCHAR(16) | NOT NULL DEFAULT 'DRAFT' | CHECK DRAFT/TRASHED/CONFIRMED/CANCELLED |
| claim_status | VARCHAR(16) | NOT NULL DEFAULT 'NONE' | CHECK NONE/COLLECTING/CLOSED; đồng bộ vòng đời request |
| version | INTEGER | NOT NULL DEFAULT 1 | CHECK ≥1; so expected_version và tăng mỗi lần ghi |
| content_version | INTEGER | NOT NULL DEFAULT 1 | CHECK ≥1; chỉ tăng khi đổi dòng/phạm vi |
| created_at | TIMESTAMPTZ | NOT NULL DEFAULT now() | Thời điểm tạo |
| updated_at | TIMESTAMPTZ | NOT NULL DEFAULT now() | Thiết kế dấu vết cập nhật, BE chốt migration |
| confirmed_at | TIMESTAMPTZ | NULL | Ghi khi xác nhận, giữ lịch sử khi hủy |
| trashed_at | TIMESTAMPTZ | NULL | Thiết kế dấu vết bỏ nháp, BE chốt migration |
| cancel_reason | TEXT | NULL | Bắt buộc không rỗng khi CANCELLED |
| cancelled_by | VARCHAR(36) COLLATE "C" | NULL | FK users.id; chủ hủy |
| cancelled_at | TIMESTAMPTZ | NULL | Thời điểm hủy nguyên tử |

CHECK phạm vi: `(scope = 'GROUP' AND group_id IS NOT NULL) OR (scope IN ('PERSONAL','DIRECT') AND group_id IS NULL)`. FK không cascade xóa lịch sử tài chính; BE chốt RESTRICT/soft delete theo nghiệp vụ. Index đề xuất `(owner_id, status, purchase_date)` và `(group_id, status)`; BE kiểm chứng bằng truy vấn và migration. `group_name`, `items`, `participant_summaries`, `obligations`, `payment_status`, `active_settlement_batch_id` trong response là dữ liệu join/tổng hợp, không tự coi là cột của bills.

### 4.2.3. Khung bảng SQLite cục bộ (DP)

| Bảng | Khóa / dữ liệu | Bất biến / kiểm chứng |
| --- | --- | --- |
| guest_bills, guest_bill_items, guest_item_allocations | ID ASCII bền vững, tiền nguyên VND, quantity TEXT, hai version | Chia đồng dư khớp server; nháp/thùng rác/khôi phục offline |
| guest_participants | ID và nhãn người hưởng cục bộ | Không suy thành tài khoản/nhóm máy chủ |
| account_read_cache | user_id, entity_type, entity_id, payload_json, version, fetched_at; namespace user | Chính sách stale/đồng bộ và quyền HD02; không ghi nghiệp vụ server khi offline |
| local_bill_images | UNIQUE(scope_namespace,bill_id), local_file_path | Ảnh tại máy GT-08; đổi tài khoản không đọc lẫn |

**Chờ DP:** chốt toàn bộ cột, khóa ngoại, transaction, migration SQLite, chính sách hết hạn/làm mới cache theo HD02 và ca restart/logout/đổi user. JWT thuộc secure storage, không lưu rõ trong cache. Bảng trên là khung đặc tả, không xác nhận đã có implementation.

### 4.2.4. Tệp JSON cấu trúc và dữ liệu AI (AI) {#ai-du-lieu}

#### Asset phân loại `category_keywords.json`

Từ điển JSON đóng gói cùng ứng dụng. Khi nạp, bộ phân loại kiểm cấu trúc rồi tạo danh sách quy tắc chỉ đọc. Thứ tự trong mảng quyết định kết quả khi hai từ khóa hòa điểm.

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `schema_version` | string | Bắt buộc | Chính xác `"1.0.0"`, phiên bản cấu trúc asset. |
| `categories` | `array<object>` | Bắt buộc | Mỗi mã HD01 xuất hiện đúng một lần, gồm `UNCATEGORIZED`. |
| `categories[].code` | string | Bắt buộc | Mã thuộc `ItemCategory.jsonValue` (HD01). |
| `categories[].display_name` | string | Bắt buộc | Sau trim phải khác rỗng, dùng làm nhãn trong kết quả classifier. |
| `categories[].keywords` | `array<string>` | Bắt buộc | Rỗng đúng với `UNCATEGORIZED`. Các nhóm khác có từ khóa khác rỗng và duy nhất sau chuẩn hóa trong từng nhóm. |

Ví dụ rút gọn từ asset, mỗi nhóm có một từ khóa đại diện và giữ đủ chín mã theo thứ tự của từ điển.

```json
{
  "schema_version": "1.0.0",
  "categories": [
    {"code": "TRAVEL", "display_name": "Du lịch", "keywords": ["vé máy bay"]},
    {"code": "HEALTH", "display_name": "Sức khỏe", "keywords": ["nhà thuốc"]},
    {"code": "UTILITIES", "display_name": "Sinh hoạt", "keywords": ["nước rửa chén"]},
    {"code": "TRANSPORT", "display_name": "Di chuyển", "keywords": ["taxi"]},
    {"code": "ENTERTAINMENT", "display_name": "Giải trí", "keywords": ["vé xem phim"]},
    {"code": "SHOPPING", "display_name": "Mua sắm", "keywords": ["áo khoác"]},
    {"code": "GROCERIES", "display_name": "Đi chợ", "keywords": ["cà phê hạt"]},
    {"code": "FOOD_DRINK", "display_name": "Ăn uống", "keywords": ["bánh mì"]},
    {"code": "UNCATEGORIZED", "display_name": "Chưa phân loại", "keywords": []}
  ]
}
```

#### DTO OCR chia sẻ với FE6 (HD05)

Các bảng dùng tên trường Dart. Một số trường khi khởi tạo phải được truyền dù giá trị có thể là `null`. OCR mock đọc các mẫu JSON đóng gói sẵn, gồm ca đọc đủ, lệch tổng, thiếu trường và không tìm thấy món. Parser thật trả trực tiếp các đối tượng dữ liệu trong bộ nhớ cho FE6.

**`OcrRawResult`**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `success` | `bool` | Bắt buộc | Trạng thái nhận dạng, độc lập với việc parser tìm được món. |
| `fullText` | `String` | Bắt buộc | Chữ SDK trả về; engine thật trả chuỗi rỗng khi lỗi. Mock dùng JSON fixture trong trường này. |
| `lines` | `List<String>` | Bắt buộc | Dòng theo thứ tự SDK hoặc fixture; danh sách rỗng khi engine báo lỗi. |
| `elapsedMs` | `int` | Bắt buộc | Thời gian adapter đo theo mili giây, từ khi gọi nhận dạng đến khi kết thúc. Mock dùng 0. |
| `errorCode` | `OcrErrorCode?` | `null` | Mã lỗi chuẩn hóa của engine; thành công để trống. |
| `errorMessage` | `String?` | `null` | Chi tiết lỗi tùy chọn, ví dụ thông báo từ platform. FE6 chọn thông báo theo mã. |

**`ParsedReceiptItem`**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `name` | `String?` | Bắt buộc truyền; có thể `null` | Tên món trích được, thiếu tên cần rà. |
| `unit` | `String` | Bắt buộc; parser dùng `phần` khi thiếu | Đơn vị dòng hàng. |
| `quantity` | `String?` | Bắt buộc truyền; có thể `null` | Số thập phân dương, dấu chấm, theo `ExactQuantity`. |
| `unitPriceVnd` | `int?` | Bắt buộc truyền; có thể `null` | Đơn giá VND nguyên không âm trong miền int64. |
| `lineTotalVnd` | `int?` | Bắt buộc truyền; có thể `null` | Tích hợp lệ; layout có thể giữ số in nếu chưa tính được. |
| `suggestedCategoryCode` | `String` | Bắt buộc; parser dùng `UNCATEGORIZED` nếu thiếu kết quả | Mã HD01 do classifier đề xuất hoặc lựa chọn được giữ sau khi sửa. |
| `needsReview` | `bool` | Bắt buộc | Đánh dấu dòng phải kiểm tra trước khi áp dụng. |
| `reviewReasons` | `List<ReviewReason>` | Bắt buộc; có thể rỗng | Các lý do rà cấp dòng. |
| `rawLine` | `String` | Bắt buộc | Văn bản nguồn của dòng, có thể ghép từ nhiều hàng thị giác. |

**`OcrParseResult`**

| Trường | Kiểu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `schemaVersion` | `String` | Bắt buộc | Hai parser trả `"1.0.0"`. |
| `status` | `OcrParseStatus` | Bắt buộc | Mức sẵn sàng rà hoặc không có dòng hàng. |
| `merchantGuess` | `String?` | `null` | Tên nơi mua suy được từ đầu hóa đơn. |
| `purchaseDateGuess` | `String?` | `null` | Ngày hợp lệ dạng `YYYY-MM-DD` khi xác định được. |
| `printedTotalVnd` | `int?` | `null` | Tổng tiền nhận diện từ nhãn trên hóa đơn. |
| `computedTotalVnd` | `int` | Bắt buộc; tổng rỗng bằng 0 | Tổng các tích hợp lệ, chưa cộng khoản điều chỉnh. |
| `discrepancyVnd` | `int?` | `null` khi thiếu tổng in | Tổng in trừ tổng tính. Có thể âm, dương hoặc bằng 0. |
| `items` | `List<ParsedReceiptItem>` | Bắt buộc; có thể rỗng | Dòng theo thứ tự parser dựng được. |

| Enum | Giá trị Dart | Ý nghĩa / ánh xạ fixture |
| --- | --- | --- |
| `OcrErrorCode` | `permissionDenied`, `imageUnreadable`, `noTextDetected`, `engineUnavailable`, `unknown` | Lỗi quyền, ảnh, thiếu chữ, thiếu engine, lỗi khác. Dùng trực tiếp trong Dart. |
| `OcrParseStatus` | `readyForReview`, `partialReviewRequired`, `failedNoItems` | Có dòng để rà, có vấn đề cần rà, không có món. Fixture dùng `READY_FOR_REVIEW`, `PARTIAL_REVIEW_REQUIRED`, `FAILED_NO_ITEMS`. |
| `ReviewReason` | `missingName`, `missingQuantity`, `missingUnitPrice`, `nonIntegerLineTotal`, `priceLowConfidence`, `totalMismatch` | Thiếu trường, thành tiền không nguyên, giá/số chưa tin cậy hoặc thành tiền dòng không khớp. Fixture dùng tương ứng `MISSING_NAME`, `MISSING_QUANTITY`, `MISSING_UNIT_PRICE`, `NON_INTEGER_LINE_TOTAL`, `PRICE_LOW_CONFIDENCE`, `TOTAL_MISMATCH`. |

#### Geometry và bằng chứng nội bộ

Plugin dùng map qua `MethodChannel` để chuyển kết quả native. `OcrPageGeometry.fromWire` đọc map `layout` và bỏ các vùng không hợp lệ. Geometry thuộc `PositionedOcrResult`, lớp con của `OcrRawResult`; FE6 nhận kết quả phân tích qua DTO HD05 ở trên. Tọa độ tính theo pixel của bitmap thật sự cấp cho ML Kit, có thể đã xoay, giảm mẫu hoặc chỉnh phối cảnh, với gốc ở góc trên trái.

| Kiểu / trường | Kiểu dữ liệu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `PositionedOcrResult.geometry` | `OcrPageGeometry` | Bắt buộc với lớp con | Kèm kết quả nhận dạng thành công khi đọc được geometry. |
| `OcrPageGeometry.width`, `height` | `int` | Bắt buộc | Mỗi chiều dương. |
| `OcrPageGeometry.blocks` | `List<OcrTextRegion>` | Bắt buộc | Có ít nhất một block hợp lệ để tạo geometry từ native. |
| `OcrTextRegion.text` | `String` | Bắt buộc | Chữ ở block, line hoặc element. |
| `OcrTextRegion.box` | `OcrBox?` | `null` | Bốn số hữu hạn `left`, `top`, `right`, `bottom`, có diện tích dương. |
| `OcrTextRegion.corners` | `List<OcrPoint>` | Rỗng | Nếu có, đúng bốn điểm `(x, y)` hữu hạn. |
| `OcrTextRegion.confidence` | `double?` | `null` | Giá trị SDK hợp lệ trong [0, 1], không phải độ tin cậy của món. |
| `OcrTextRegion.children` | `List<OcrTextRegion>` | Rỗng | Thứ tự block chứa line, line chứa element. |
| `LayoutParseDetails.layout`, `balance` | `ReceiptLayout?`, `ReceiptBalance?` | Có thể `null` | Dải hàng dựng được; đối soát tổng in, thành tiền dòng và khoản điều chỉnh. |
| `LayoutParseDetails.evidence`, `notes` | `List<ReceiptRowEvidence>`, `List<ReceiptNote>` | Có thể rỗng | Dải nguồn, thành tiền quan sát/tính và vấn đề cấp dòng. Ghi chú có loại `adjustment`, `payment`, `unparsed` hoặc `conflictingMetadata`. |

#### DTO gợi ý và lịch sử

| Kiểu / trường | Kiểu dữ liệu | Nullable / mặc định | Ràng buộc và ý nghĩa |
| --- | --- | --- | --- |
| `BeneficiaryHistoryItem.billId` | `String` | Bắt buộc | ID khác trắng để đếm mỗi hóa đơn một lần cho mỗi tổ hợp. |
| `BeneficiaryHistoryItem.scopeNamespace` | `String` | Bắt buộc | Khớp đúng namespace phiên `guest:local` hoặc `user:<id>`. |
| `BeneficiaryHistoryItem.groupId` | `String?` | Bắt buộc truyền; có thể `null` | ID nhóm hoặc `null` đúng với hóa đơn ngoài nhóm. |
| `BeneficiaryHistoryItem.status` | `BillStatus` | Bắt buộc | Chỉ `confirmed` (`CONFIRMED` theo HD01) đủ điều kiện gợi ý. |
| `BeneficiaryHistoryItem.itemName` | `String` | Bắt buộc | Tên dòng lịch sử, khớp chính xác sau chuẩn hóa HD07. |
| `BeneficiaryHistoryItem.beneficiaryIds` | `List<String>` | Bắt buộc | Bản sao chỉ đọc của tập người hưởng gốc. AI5 loại dòng rỗng hoặc có ID ngoài tập cho phép. |
| `BeneficiarySuggestion.beneficiaryIds` | `List<String>` | Bắt buộc | Lõi trả danh sách chỉ đọc, ID duy nhất đã sắp tăng dần. |
| `BeneficiarySuggestion.matchCount` | `int` | Bắt buộc | Số hóa đơn khác nhau ủng hộ tổ hợp được chọn, lớn hơn 0 khi AI5 trả gợi ý. |
| `BeneficiarySuggestion.reasonText` | `String` | Bắt buộc | Lý do hiển thị, nêu số hóa đơn đã xác nhận. |
| `CategorySuggestion.categoryCode`, `displayName` | `String`, `String` | Bắt buộc | Mã HD01 và nhãn từ dictionary. |
| `CategorySuggestion.matchedKeyword` | `String?` | `null` | Từ khóa gốc khớp đã chọn, trống ở fallback. |
| `CategorySuggestion.isFallback` | `bool` | Bắt buộc | Đúng nếu dùng kết quả dự phòng `UNCATEGORIZED`. |

**Vị trí và vòng đời dữ liệu ở T2.** Ứng dụng đóng gói từ điển và mẫu dành cho OCR mock. Văn bản, tọa độ, dữ liệu rà và gợi ý tồn tại trong bộ nhớ khi xử lý. Lab giữ bản sao ảnh gốc và JPEG đã chỉnh nếu có trong vùng tạm Android. Khi hủy, FE6 bỏ kết quả rà. Việc nối thao tác dọn ảnh tạm và lưu tham chiếu ảnh cục bộ thuộc phần tích hợp. AI5 dùng lịch sử hóa đơn mà DP có quyền cung cấp qua giao diện nguồn. Bản T2 dùng nguồn trong bộ nhớ để kiểm thử.

# 5. Thiết kế giao diện người dùng (FE) {#chuong-5}

## 5.1. Điều hướng GoRouter

**FE phụ trách sơ đồ điều hướng và bảng route ↔ UI chi tiết.** Luồng: chọn Khách/đăng nhập–OTP → Kho → nhập tay/OCR → gán phần → rà → xác nhận → chi tiết; tài khoản có nhánh nhóm/khai phần, công nợ/tất toán/chuyển tiền, tra cứu/thống kê và thông báo. Guards theo HD02, backend kiểm quyền lại theo HD04. Khách được vào thùng rác; `/bills/:id/cancel` hiện bị guard chặn. Ghi rõ phần route mới là placeholder, không đánh dấu hoàn tất chỉ vì đã đăng ký URL.

## 5.2. Ánh xạ 82 màn Prototype, hợp đồng và trạng thái

Tên màn hình và ca sử dụng kế thừa từ Template 1, Chương 5. Bảng ghi trực tiếp các route và tình huống của từng màn hình, kể cả những màn được đề xuất mở rộng. Năm trạng thái chuẩn của giao diện là thành công, đang tải, rỗng, lỗi và ngoại tuyến, áp dụng theo ngữ cảnh.

| UI | Màn / tình huống từ Prototype | UC / hợp đồng | Route / nhóm tích hợp | Trạng thái UI cần mô tả |
| --- | --- | --- | --- | --- |
| UI-01 | Người dùng đăng nhập bằng email và mã sáu số hoặc chọn dùng thử. Google và khôi phục mật khẩu thuộc phần mở rộng. | UC-01, UC-02, UC-03 · HD02, HD04 | `/guest-home; /register; /login` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-02 | Người dùng tạo tài khoản để sử dụng nhóm và đồng bộ. Kho dùng thử vẫn giữ riêng trên thiết bị theo GT-04. | UC-02 · HD04 | `/register` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-03 | Email sai định dạng được đánh dấu tại ô nhập để người dùng sửa trước khi gửi. | UC-03 · HD02, HD04 | `/login` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-04 | Từ Trang chủ, người dùng mở nhóm hoặc xem các hóa đơn chung với một người quen. | UC-04, UC-05, UC-08 · HD02, HD03, HD05, HD04 | `/bills/new; /bills/:id/edit; /bills/:id/ocr; /bills; /bills/:id; /groups; /groups/new` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-05 | Chủ hóa đơn nhập thông tin ban đầu. Trong MVP, người ứng mặc định là chủ; đổi người ứng được mô tả riêng tại MR-02. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-06 | Người lập chọn Cá nhân, Chia trực tiếp hoặc Nhóm. Hóa đơn tiếp tục ở trạng thái nháp cho tới khi xác nhận. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-07 | Người dùng sửa tên, số lượng và đơn giá. Hệ thống kiểm tra dữ liệu và tính lại thành tiền. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-08 | Người dùng cấp quyền camera hoặc thư viện để chọn ảnh. ML Kit nhận dạng ngay trên thiết bị. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-09 | Tổng nhận dạng lệch 30.000đ so với tổng in. Người dùng cần kiểm tra dòng Nước và sửa trước khi tiếp tục. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Nhập/rà/sửa; loading, thiếu trường/validation, hủy giữ nháp |
| UI-10 | Sửa dòng Nước thành 3 × 20.000đ đưa thành tiền về 60.000đ. Các thay đổi được giữ trong bản nháp. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Nhập/rà/sửa; loading, thiếu trường/validation, hủy giữ nháp |
| UI-11 | Chủ chọn một hoặc nhiều người hưởng cho từng dòng. Gợi ý lịch sử chỉ áp dụng sau khi chủ đồng ý. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-12 | Pizza 180.000đ chia cho ba người, mỗi người 60.000đ. Dòng chia có dư áp dụng thứ tự ID theo BR-02. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-13 | Chủ kiểm tra tổng và phần của từng người rồi chọn xác nhận. Hệ thống ghi hóa đơn cùng các nghĩa vụ phát sinh. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-14 | Thành viên chọn món trong hóa đơn chưa xác nhận. Phần tiền dự kiến thay đổi theo danh sách người hưởng được duyệt. | UC-11 · HD03, HD04 | `/claims/:requestId` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-15 | Đề nghị đã gửi được giữ ở trạng thái Chờ duyệt. Chủ hóa đơn cần duyệt trước khi dùng phần này để chốt. | UC-11 · HD03, HD04 | `/claims/:requestId` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-16 | Chủ hóa đơn kiểm tra phần Bình khai và tình trạng phản hồi của Chi. Quyền duyệt thuộc chủ hóa đơn. | UC-12 · HD03, HD04 | `/bills/:id/claims` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-17 | Sau khi duyệt Bình, chủ tiếp tục chờ Chi hoặc tự gán đủ phần dùng. Hóa đơn chỉ được xác nhận khi các yêu cầu đã xử lý. | UC-12 · HD03, HD04 | `/bills/:id/claims` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-18 | Người dùng mở nhóm hiện có hoặc chọn tạo nhóm mới. Các thao tác lưu trữ và bàn giao nằm trong MR-07. | UC-08 · HD04 | `/groups; /groups/new` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-19 | Người dùng nhập tên, mô tả rồi xác nhận tạo nhóm. Khi lưu thành công, người tạo trở thành chủ nhóm. | UC-08 · HD04 | `/groups; /groups/new` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-20 | Danh sách cho biết thành viên và chủ nhóm. Các thao tác gỡ, rời, bàn giao và lưu trữ được mô tả tại MR-07. | UC-09 · HD04 | `/groups/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-21 | Chủ nhóm gửi lời mời qua email. Người nhận phản hồi tại UI-52; chấp nhận mới tạo tư cách thành viên. | UC-09 · HD04 | `/groups/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-22 | An xem các khoản cần nhận và mở từng khoản để đối chiếu hóa đơn nguồn. Số dư giảm sau khi xác nhận thực nhận. | UC-13 · HD06 | `/debts` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-23 | Hai hóa đơn có tổng 450.000đ được chọn làm nguồn. Hệ thống dùng phần hưởng và số dư còn lại để tính khoản cần chuyển. | UC-14 · HD06 | `/settlements/new; /settlements/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-24 | Chủ nhóm Chi xem phương án hai nguồn với khoản Bình trả An 270.000đ trước khi phát hành. | UC-14 · HD06 | `/settlements/new; /settlements/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-25 | Đợt đã phát hành giữ các nguồn đang sử dụng. Tiến độ 0/1 cho biết khoản chuyển vẫn chờ được hoàn tất. | UC-14 · HD06 | `/settlements/new; /settlements/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-26 | Chủ tài khoản cập nhật thông tin nhận tiền. Bên trả liên quan được xem thông tin này qua UC-16. | UC-15 · HD06 | `/payment-profile` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-27 | Người dùng chọn ảnh QR từ thiết bị để bổ sung thông tin nhận tiền. Prototype sử dụng mã mẫu. | UC-15 · HD06 | `/payment-profile` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-28 | Chủ xem lại QR trước khi lưu. Ứng dụng chỉ chia sẻ ảnh trong phạm vi quyền của người trả liên quan. | UC-15 · HD06 | `/payment-profile` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-29 | Bình xem thông tin chuyển khoản của An để thực hiện thanh toán. Chỉ An được sửa thông tin nhận của mình. | UC-16 · HD06 | `/transfers/:id/qr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-30 | Sau khi chuyển tiền bên ngoài ExMa, Bình chọn báo đã chuyển để An kiểm tra. | UC-16, UC-17 · HD06 | `/transfers/:id/qr; /transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-31 | Người trả mở mã QR và chuyển sang ngân hàng. Khi quay lại ExMa, khoản vẫn giữ trạng thái hiện tại cho tới bước báo chuyển và xác nhận. | UC-16 · HD06 | `/transfers/:id/qr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-32 | Người dùng tiếp tục thanh toán trong ứng dụng ngân hàng rồi quay về ExMa để báo chuyển. | UC-16 · HD06 | `/transfers/:id/qr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-33 | Khoản của Bình đang chờ An xác nhận nên số dư vẫn giữ nguyên. Rút báo chuyển là luồng mở rộng MR-05. | UC-17 · HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-34 | An kiểm tra tài khoản ngân hàng trước khi chọn đã nhận đủ hoặc chưa thấy tiền. | UC-18 · HD01, HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-35 | Chọn Cần đối chiếu giữ nguyên số dư và thông báo cho bên trả kiểm tra lại. Khi đã xác minh đủ, bên nhận tiếp tục xác nhận theo UC-18. | UC-18 · HD01, HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-36 | Người dùng tra cứu tên món có hoặc không dấu. Bộ lọc thời gian, nơi mua, phân loại và đơn giá nằm tại UI-44. | UC-06 · HD07 | `/search; /search/history` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-37 | Chi tiết mặt hàng cho xem các lần mua, đơn vị, đơn giá và hóa đơn nguồn. Các lần mua khác đơn vị được trình bày riêng. | UC-06 · HD07 | `/search; /search/history` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-38 | Người dùng lọc kho theo thời gian, nhóm hoặc người và trạng thái thanh toán. Trạng thái đã thanh toán dựa trên kết quả nhận đủ. | UC-05 · HD02, HD03 | `/bills; /bills/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-39 | Chi tiêu của An gồm 90.000đ phần H01 và 60.000đ cà phê, tổng 150.000đ. Số này được tính theo phần sử dụng. | UC-07 · HD07 | `/stats` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-40 | Thông báo dẫn tới yêu cầu hoặc khoản tiền liên quan. Đánh dấu đã đọc chỉ cập nhật trạng thái đọc; việc duyệt hoặc nhận tiền được thực hiện ở màn tương ứng. | UC-19 · HD02, HD06 | `/notifications` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-41 | Nhập mã email sáu số trước khi cấp phiên. | UC-02, UC-03 · HD04, HD02 | `/register; /login` | OTP: đang gửi, sai/hết hạn, cooldown, thành công |
| UI-42 | Chủ hóa đơn gửi yêu cầu khai phần cho nháp H02. | UC-10 · HD03, HD04 | `/bills/:id/claims` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-43 | Nháp H02 đang chờ thành viên, chưa phát sinh nghĩa vụ. | UC-10 · HD03, HD04 | `/bills/:id/claims` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-44 | Bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và đơn giá. | UC-06 · HD07 | `/search; /search/history` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-45 | Kết quả thỏa các điều kiện lọc mặt hàng. | UC-06 · HD07 | `/search; /search/history` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-46 | Hóa đơn cá nhân đã xác nhận, chủ dùng hết và không phát sinh nợ. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-47 | Chia trực tiếp hoàn tất với người liên quan, không cần nhóm. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-48 | Danh sách sau khi lưu hóa đơn chia trực tiếp. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-49 | Đợt 1/1 hoàn tất, còn 0đ; về Trang chủ sau tất toán. | UC-18 · HD01, HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-50 | Đã nhận đủ một trong hai khoản; khoản còn lại vẫn mở. | UC-18 · HD01, HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-51 | Hoàn tất các khoản trong đợt; phân biệt với nhận một phần tiền. | UC-18 · HD01, HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-52 | Người nhận có thể chấp nhận hoặc từ chối lời mời. | UC-09 · HD04 | `/groups/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-53 | Chấp nhận tạo tư cách thành viên nhóm. | UC-09 · HD04 | `/groups/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-54 | Nhập dòng hàng thủ công. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Nhập/rà/sửa; loading, thiếu trường/validation, hủy giữ nháp |
| UI-55 | Người lập kiểm tra và đổi phân loại dòng hàng. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Nhập/rà/sửa; loading, thiếu trường/validation, hủy giữ nháp |
| UI-56 | Đề xuất An, Bình, Chi từ lịch sử chỉ áp dụng khi chủ chọn. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Nhập/rà/sửa; loading, thiếu trường/validation, hủy giữ nháp |
| UI-57 | Trang chủ khách dùng dữ liệu trên thiết bị. | UC-01 · HD02 | `/guest-home` | Guest offline; chặn tính năng tài khoản |
| UI-58 | Tạo hóa đơn trong phạm vi khách. | UC-01 · HD02 | `/guest-home` | Guest offline; chặn tính năng tài khoản |
| UI-59 | Chức năng nhóm yêu cầu tài khoản. | UC-01 · HD02 | `/guest-home` | Guest offline; chặn tính năng tài khoản |
| UI-60 | Kết quả chưa rõ phải kiểm tra trạng thái trước gửi lại. | UC-04 · HD02, HD03, HD05 | `/bills/new; /bills/:id/edit; /bills/:id/ocr` | Uncertain → kiểm tra trạng thái, giữ key; loading/error/offline |
| UI-61 | Kiểm tra kết quả xác nhận trên máy chủ. | UC-18 · HD01, HD06 | `/transfers/:id` | Uncertain → kiểm tra trạng thái, giữ key; loading/error/offline |
| UI-62 | Tải lại kết quả trước gửi lại cùng giao dịch. | UC-18 · HD01, HD06 | `/transfers/:id` | Uncertain → kiểm tra trạng thái, giữ key; loading/error/offline |
| UI-63 | Bình ứng tiền nhưng An có ID nhỏ nhất nhận đồng dư 1đ. | BR-02 · HD03 | `/bills/new` | Rà phân bổ đồng dư, success/validation |
| UI-64 | Cá nhân sau tất toán không còn khoản cần nhận 270.000đ. | UC-18 · HD01, HD06 | `/transfers/:id` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-65 | Lời mời bị từ chối; người nhận chưa gia nhập nhóm. | UC-09 · HD04 | `/groups/:id` | Từ chối/có lý do; loading, validation/error |
| UI-66 | Chủ nhập lý do và gửi yêu cầu chọn lại phần dùng. | UC-12 · HD03, HD04 | `/bills/:id/claims` | Từ chối/có lý do; loading, validation/error |
| UI-67 | Thành viên nhận yêu cầu chọn lại cùng lý do. | UC-12 · HD03, HD04 | `/bills/:id/claims` | Từ chối/có lý do; loading, validation/error |
| UI-68 | Mở bản nháp H05 trước khi bỏ. | UC-20 · HD02, HD03 | `/bills/trash` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-69 | Xác nhận bỏ nháp; chưa tác động công nợ và chi tiêu. | UC-20 · HD02, HD03 | `/bills/trash` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-70 | Thùng rác chỉ giữ bản nháp đã bỏ. | UC-20 · HD02, HD03 | `/bills/trash` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-71 | Khôi phục trở về chính bản nháp H05 để tiếp tục soạn. | UC-20 · HD02, HD03 | `/bills/trash` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-72 | Chủ hóa đơn nhập lý do hủy H01. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-73 | Xem trước Bình 180.000đ và Chi 90.000đ về 0đ. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-74 | Hóa đơn đã hủy giữ tổng gốc, lý do, người thao tác và thời điểm. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-75 | Kho vẫn mở được H01 đã hủy với nghĩa vụ 0đ. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-76 | Cá nhân sau hủy có Cần nhận 0đ và chi tiêu tháng 60.000đ. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-77 | Chi tiêu giữ Cà phê 60.000đ, loại phần tự dùng H01 90.000đ. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Success/loading/error; empty/offline khi đọc dữ liệu |
| UI-78 | H01 đã có đợt hiệu lực phải kiểm tra đợt trước. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Bị chặn hủy; nguyên nhân/quyền, mở nguồn hoặc đối chiếu |
| UI-79 | Chặn hủy nguồn trong đợt; giữ nghĩa vụ và mở đợt tất toán. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Bị chặn hủy; nguyên nhân/quyền, mở nguồn hoặc đối chiếu |
| UI-80 | Có báo chuyển đang chờ thì đối chiếu trước, chưa hủy H01. | UC-21 · HD03, HD06 | `/bills/:id/cancel` | Bị chặn hủy; nguyên nhân/quyền, mở nguồn hoặc đối chiếu |
| UI-81 | Hủy sau nhận đủ cần xem trước hoàn An trả Bình 180.000đ, trả Chi 90.000đ. | MR-01 · ngoài MVP | `Chỉ Prototype mở rộng` | Không triển khai MVP |
| UI-82 | Đã hủy và chờ hoàn; giữ lịch sử thực nhận ban đầu. | MR-01 · ngoài MVP | `Chỉ Prototype mở rộng` | Không triển khai MVP |

# Phụ lục A. Endpoint, State Machine và Sequence Diagram {#phu-luc-a}

## A.1. Danh mục nhóm Endpoint `/api/v1`

| Nhóm | Endpoint / thao tác | Hợp đồng và người bổ sung |
| --- | --- | --- |
| Auth/OTP & users | POST `/auth/register`, `/auth/login`, `/auth/verify-otp`, `/auth/resend-otp`; GET `/users/me`, `/users/lookup` | HD04; BE2 + DP3; logout tại thiết bị, POST `/auth/logout` tùy chọn |
| Bills | GET/POST `/bills`; GET/PUT `/bills/{id}`; POST confirm/trash/restore/cancel; GET cancel-preview | HD03; BE3, FE2/FE8 |
| Groups/invitations | `/groups`, `/groups/{id}`, lời mời và phản hồi | HD04; BE5 chốt path/method từ OpenAPI |
| Claims | POST `/bills/{id}/claim-requests`, `/bills/{id}/claim-requests/close`, `/claim-requests/{id}/proposals`, `/claim-proposals/{proposal_id}/review` | HD04; request/submission snapshot content_version |
| Search/stats | `/items/search`, `/items/price-history`, `/stats/monthly` | HD07; BE6 rà query, quyền và tách đơn vị |
| Debts/settlements | GET `/debts/summary`, POST `/settlements/preview`, POST `/settlements`, GET `/settlements/{id}` | HD06; BE4 rà snapshot nguồn và quyền |
| Payment/transfers | GET/PUT `/users/me/payment-profile`; POST/DELETE `/users/me/payment-profile/qr`; GET `/transfers/{id}/payment-info`, `/transfers/{id}/recipient-qr`; POST report-paid/confirm-received/dispute dưới `/transfers/{id}` | HD06; BE4/BE7, FE5; QR private |
| Notifications | GET `/notifications`, POST `/notifications/{id}/read`, POST `/devices/fcm-token` | HD06; BE7 + DP5 |

Đây là mục lục, không thay OpenAPI/HD01–HD07. BE bổ sung request/response/error, quyền, version, Idempotency-Key cho từng endpoint; những tên ghi "rà/chốt" phải được đối chiếu trước implementation. Ảnh bytes/QR theo hợp đồng riêng; không tự giả định DELETE/204 đã được ApiClient hỗ trợ.

## A.2. Khung State Machine

| Đối tượng | Trạng thái / chuyển trạng thái cần vẽ | File nguồn / chủ trì |
| --- | --- | --- |
| Bill | DRAFT → TRASHED → DRAFT; DRAFT → CONFIRMED → CANCELLED có guard; không hồi sinh nợ | BE3 |
| Claim | Request OPEN → CLOSED; submission PENDING → APPROVED/REJECTED/SUPERSEDED; SUPERSEDED terminal | BE5 |
| Transfer / batch | UNREPORTED → PENDING_CONFIRMATION → DISPUTED hoặc CONFIRMED; batch ISSUED → COMPLETED; nhánh COMPLETED_BY_NETTING | BE4 |
| OCR / client | OCR có trạng thái chọn nguồn, xử lý, lỗi, rà/sửa và kết thúc khi áp dụng hoặc hủy. Timeout ghi → uncertain là luồng FE riêng. | [Trạng thái OCR](#ai-luong-ocr); FE chủ trì trạng thái timeout ghi. |

## A.3. Khung Sequence Diagram cho đồng thời

| Ca | Lifeline và điểm khóa bắt buộc | Kết quả / minh chứng cần bổ sung |
| --- | --- | --- |
| Cùng Idempotency-Key | Client A/B → FastAPI → unique index idempotency_records → nghiệp vụ cùng transaction | Replay nguyên status/body; khác hash 409; quá 3s 409; rollback không giữ kết quả dở |
| Khai đua sửa/bỏ nháp | Thành viên → chủ → bills FOR UPDATE → requests/submissions | Nội dung đổi/bỏ nháp vô hiệu PENDING nguyên tử; không gửi được đề nghị cũ sau đó |
| Đóng request rồi duyệt | Chủ → close → review với version/content_version | PENDING hiện hành vẫn được duyệt/từ chối; confirm chặn đến khi hết OPEN/PENDING |
| Hai khoản nhận đủ cùng đợt | Hai thiết bị → batch → transfer → ledger ORDER BY id | Mỗi receipt một lần; nguồn khấu trừ ngay; đợt 2/2 chuyển COMPLETED |
| Hai đợt cùng nguồn | Hai lệnh issue → ledger lock → partial unique source_status ACTIVE | Một đợt thành công, bên kia SOURCE_ALREADY_RESERVED |
| Hủy đua phát hành | cancel/issue → bills và ledger theo thứ tự HD03/HD06 | Chỉ một chuyển hợp lệ; không vừa VOIDED vừa được giữ chỗ |

**BE phụ trách** sơ đồ, tệp nguồn và minh chứng unit/DB/tích hợp. Activity HT-01 ở A.4; DP bổ sung HT-02 mất mạng/logout. Không ghi concurrency đã đạt khi chỉ chạy fixture tuần tự.

## A.4. Activity và trạng thái OCR (AI) {#ai-luong-ocr}

![Hình A.1 — Hoạt động từ chọn ảnh đến áp dụng các dòng đã rà](../images/NguyenPhuocKhang/ai_activity_ocr.png)

FE6 dùng cùng luồng rà cho cả hai composition. Nhánh màu vàng là luồng native của lab. Lỗi chọn ảnh và lỗi OCR dẫn đến thông báo và cho phép thử lại hoặc chuyển nhập tay. Hủy picker quay lại màn chọn nguồn; hủy OCR rời vùng rà.

![Hình A.2 — Trạng thái của phiên OCR phía FE6](../images/NguyenPhuocKhang/ai_state_ocr.png)

Màn FE6 phân biệt đang xử lý, lỗi và đang rà. Hình A.2 dùng READY/PARTIAL cho kết quả có thể rà và FAILED_NO_ITEMS khi không tìm thấy món. Điều kiện áp dụng được tính lại sau khi sửa hoặc xóa. Nếu người dùng rời màn trong lúc xử lý, kết quả trả về muộn không cập nhật màn đã đóng.

## A.5. Sequence gợi ý người hưởng (AI)

![Hình A.3 — Gợi ý tổ hợp người hưởng và quyết định của người dùng](../images/NguyenPhuocKhang/ai_sequence_beneficiary.png)

FE2 gửi phạm vi hiện hành khi người dùng yêu cầu gợi ý. Khi tên đã đổi trong lúc chờ, FE2 bỏ qua kết quả của tên cũ. Chỉ thao tác **Dùng gợi ý** mới cập nhật tập chọn của hộp thoại, rồi **Lưu món** mới cập nhật dòng đang soạn. Hình A.3 thể hiện hợp đồng nguồn đã có và điểm chờ DP nối lịch sử thật.

# Phụ lục B. Ma trận truy vết FR-001–FR-047 {#phu-luc-b}

## B.1. Baseline và mức bằng chứng

Phần T2 mô tả bản bàn giao `166a74e` ngày 27/11/2026. Các kết quả dưới đây được ghi nhận ở lần kiểm chứng của bản bàn giao. Kết quả lab và đánh giá được trình bày theo điều kiện thực hiện tương ứng.

| Mức | Phạm vi và phương pháp | Kết quả và giới hạn |
| --- | --- | --- |
| Thiết kế và triển khai T2 | Đối chiếu luồng rà, điều kiện áp dụng và giao diện nguồn lịch sử với HD02, HD03, HD05 và HD07. | App chính dùng OCR mock và bộ gợi ý giả lập. OpenCV và ML Kit ở lab Android. AI5 có bộ gợi ý và nguồn thử trong bộ nhớ, chờ DP nối lịch sử thật. |
| Kiểm thử Flutter toàn ứng dụng | Kiểm thử đơn vị và kiểm thử giao diện trên phạm vi toàn ứng dụng. | **148/148** ca đạt. Tích hợp với OCR thật và lịch sử thật còn chờ. |
| Kiểm thử nhóm AI/FE2/FE6 | Kiểm parser văn bản và bố cục, phân loại, lọc đúng phạm vi và tập ID cho phép của AI5, chuyển tiếp qua kênh Android giả lập và luồng rà. Các ca rà bao gồm thiếu trường, lệch tổng, sửa/xóa, hủy giữ nháp và áp dụng. | **78/78** ca đạt. Kiểm thử xác nhận cách xử lý khi vùng chỉnh ảnh mơ hồ và khi OCR không có chữ. Nguồn giả lập cho phép kiểm riêng cách ly namespace, nhóm và giữ lựa chọn của người dùng. |
| Phân tích tĩnh | Phân tích dự án Flutter ở bản bàn giao. | **23** thông báo mức thông tin về việc Flutter Material đã đánh dấu một số thành phần sẽ bị loại bỏ, ở phần nền và kiểm thử giao diện. Phần AI không có lỗi hoặc cảnh báo. |
| Kiểm chuẩn văn bản | Chấm 30 mẫu tổng hợp có đáp án theo từng trường, ghi riêng dòng thiếu/thừa. | Ba ca có sai lệch. Phương pháp và giới hạn ở B.1.1. |
| Lab và tích hợp | Quan sát OpenCV và ML Kit chạy ngoại tuyến trên emulator ở bản lab cũ. | Kết quả và cấu hình ở B.1.2. Còn chờ kiểm chứng trên app chính, thiết bị mục tiêu và với dữ liệu thật từ DP/BE. |

### B.1.1. Bộ kiểm chuẩn văn bản và tra cứu (AI6)

Bộ phát triển có 8 ca tổng hợp và 4 ca văn bản đối chiếu HD05. Tập đánh giá riêng có **30 ca văn bản tổng hợp**, chỉ dùng văn bản đầu vào. Bộ chấm so từng trường với đáp án theo thứ tự dòng in, đếm dòng thiếu hoặc thừa và kiểm bộ phân loại độc lập trên tên tham chiếu. Kết quả có hai dòng thiếu và một dòng thừa. Trong các trường có đáp án, số khớp là 36/39 tên, 36/38 số lượng và 34/36 đơn giá. Classifier khớp 38/39 nhãn trên tên tham chiếu. Đây là kết quả xử lý văn bản, tách khỏi độ đúng nhận dạng chữ trên ảnh.

| Ca | Sai lệch quan sát | Dấu hiệu rá và giới hạn |
| --- | --- | --- |
| `evaluation-05` | `Gross 34.000` thành dòng món thừa. | Dòng có `missingQuantity` và `missingUnitPrice`. |
| `evaluation-27` | Mất phần tên “Cơm gà”, chỉ giữ “xối mỡ”, dẫn đến sai phân loại. | Có ghi chú `unparsed` và trạng thái cần rà cấp hóa đơn trong parser, thiếu cờ trên dòng. Phần ghi chú chưa được chiếu thành cảnh báo riêng của FE6. |
| `evaluation-28` | Chữ được sắp theo từng cột, parser văn bản không tái dựng được hai món. | Trả `failedNoItems`; FE6 cho chọn lại hoặc nhập tay. |

Trong ba ca sai lệch được rà, chưa thấy trường số bị gán sai mà thiếu cảnh báo. Nhận xét này chỉ giới hạn ở ba ca văn bản trên. Bộ kiểm chuẩn tra cứu có 50 truy vấn (20 phát triển, 30 đánh giá) và bốn ca lịch sử giá riêng. Dữ liệu bao phủ tên có/không dấu, khoảng trắng, sai nhẹ, thứ tự, bộ lọc và hàng ngoài quyền/trạng thái. Ca lịch sử giá kiểm tách `ly`, `túi`, lọc một đơn vị và đơn vị không tồn tại. BE6/DP4 chưa cung cấp kết quả chạy đối chiếu hoặc đo trên kho 1.000 dòng tại baseline được mô tả.

### B.1.2. Kết quả lab ở phiên bản trước và giới hạn

Bản Android lab `receipts-real-layout-v1` chạy trên Pixel 6 AVD x86_64, Android 17/API 37, ngoại tuyến, với ML Kit Latin 16.0.1 và OpenCV 4.13.0. Lượt này dùng bản lab riêng trước khi bàn giao T2. Hồ sơ lab ghi 30/30 ảnh hoàn tất lượt xử lý, một ảnh được chỉnh và 29 ảnh giữ gốc. Một ảnh đã nhận dạng chữ nhưng parser không trả món. Sau làm nóng, trung vị từ picker giả lập qua giữ/chỉnh ảnh, OCR và parser bố cục là 1.410,94 ms (30 ảnh, chưa gồm tương tác hoặc kết xuất màn rà). Tập này chưa có đáp án văn bản/dòng hàng đầy đủ để đo độ đúng. Replay v3 về sau dùng chữ và geometry đã lưu để đối chiếu parser trên 8 ảnh hồi quy và 4 ảnh tách riêng có nhãn mức món. Hai lượt lab này có cấu hình và mục đích đo riêng với tập văn bản của bản bàn giao và với phép đo ảnh → màn rà trên thiết bị đích.

Ngoài smoke test bằng tensor tổng hợp, nhóm đã thử huấn luyện Linear và MLP trên 19 ảnh hóa đơn thật, gồm 4 ảnh có nhãn được người xác minh và 15 ảnh có nhãn máy đã được kiểm lại. Tập huấn luyện, xác thực và kiểm tra lần lượt có 13, 4 và 2 ảnh. Thử nghiệm chưa cải thiện đầu ra trích xuất món so với parser quy tắc. Tập đánh giá nhỏ và tập kiểm tra chỉ có nhãn máy nên chưa cho phép đánh giá độc lập. Nhóm giữ các model trên nhánh thực nghiệm, chưa tích hợp vào T2. Cấu hình OCR thật của T2 tiếp tục dùng parser quy tắc v3 để trích xuất dòng hàng.

### B.1.3. Minh chứng còn thiếu

- **AI2/AI7 và DP:** kiểm camera, thư viện, EXIF, hủy, offline và đường ảnh trong app chính có plugin Android. Đo p95 từ chọn ảnh đến màn rà trên thiết bị mục tiêu và độ đúng trường trước khi rà trên bộ ảnh thật có đáp án, ghi riêng ảnh không đọc được.
- **AI5 và DP:** nối nguồn lịch sử `CONFIRMED` thật theo quyền, kiểm đổi phiên và đổi nhóm qua luồng ứng dụng.
- **AI6 với BE6/DP4:** chạy 50 truy vấn và các ca lịch sử giá, kiểm độ đúng top 5 và đo p95 trên kho 1.000 dòng. Thống kê tháng cần minh chứng riêng từ phần hưởng đủ quyền theo HD07.

## B.2. Ma trận FR-001–FR-047

Phạm vi RP1 này cập nhật bằng chứng thuộc AI. FR-044 giữ trạng thái tùy chọn, hoãn theo phân công nhóm.

| FR | Yêu cầu Template 1 | UC | Hợp đồng | Task phụ trách | Trạng thái / minh chứng tại 28/11 |
| --- | --- | --- | --- | --- | --- |
| FR-001 | Vào kho cục bộ ở chế độ khách; nhóm cần tài khoản. | UC-01. Kiểm mất mạng và cách ly kho khách/tài khoản. | HD02 | DP4, FE2/FE7/FE8 | Chờ cập nhật minh chứng từ người phụ trách. |
| FR-002 | BR-07 | UI-02, UI-41 | HD02, HD04 | BE2, DP2/DP3/DP4 | Chờ minh chứng từ người phụ trách. |
| FR-003 | BR-07 | UI-01, UI-03, UI-41 | HD02, HD04 | BE2, DP2/DP3/DP4 | Chờ minh chứng từ người phụ trách. |
| FR-004 | BR-07, BR-08 | UI-60, UI-61, UI-62 | HD02, HD04 | BE2, DP2/DP3/DP4 | Chờ minh chứng từ người phụ trách. |
| FR-005 | BR-01, BR-03 | UI-05, UI-06 | HD03 | BE3, FE2, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-006 | BR-01, BR-07 | UI-06, UI-46, UI-47, UI-48 | HD03 | BE3, FE2, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-007 | BR-02, BR-03 | UI-07, UI-54 | HD03 | BE3, FE2, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-008 | Chọn ảnh và nhận dạng trên thiết bị | UC-04 · UI-08 | HD05 | AI1–AI3, FE6 | Có picker, adapter và plugin. Unit/widget kiểm lỗi quyền, ảnh và thiếu chữ. Có lab native ở bản cũ. App chính dùng mock, chờ tích hợp và kiểm Android thật. |
| FR-009 | Trích tên, số lượng, giá và dòng hàng | UC-04 · UI-09 | HD05 | AI1–AI3, FE6 | Hai parser, test text/layout và 30 ca văn bản tổng hợp. Kết quả ảnh qua app chính còn chờ. |
| FR-010 | Rà, sửa, đối chiếu tổng trước khi xác nhận | UC-04 · UI-09, UI-10 | HD05 | AI1–AI3, FE6 | Widget kiểm lệch 30.000 VND, trường thiếu, sửa/xóa, hủy giữ nháp và áp dụng chỉ nối dòng. Ghi chú nội bộ cấp hóa đơn chưa có hiển thị riêng. |
| FR-011 | Gợi ý phân loại và giữ lựa chọn tay | UC-04 · UI-55 | HD05 | AI4, FE2/FE6 | Asset và classifier; unit kiểm thứ tự và fallback, widget kiểm giữ sửa tay. App chính chờ chọn composition AI4. |
| FR-012 | Chia 100.000đ, đồng dư theo ID; An ID01 nhận dư dù Bình ứng. | UC-04. Kết quả ổn định theo ID. | HD03 | BE3, FE2/FE3, DP4 | Chờ cập nhật minh chứng từ người phụ trách. |
| FR-013 | Gợi ý người hưởng từ lịch sử đã xác nhận | UC-04 · UI-56 | HD05, HD02, HD03 | AI5, FE2/FE6, DP4 | Unit kiểm phạm vi, đếm và hòa điểm. Widget in-memory kiểm giữ lựa chọn tay khi có gợi ý; widget FE2 với suggester giả kiểm thao tác Dùng gợi ý. Chờ DP nối kho thật. |
| FR-014 | BR-01, BR-02, BR-03 | UI-13, UI-46, UI-47 | HD03 | BE3, FE2/FE8, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-015 | BR-03 | UI-13, UI-42, UI-43 | HD03 | BE3, FE2/FE8, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-016 | BR-07 | UI-04, UI-48 | HD03 | BE3, FE2/FE8, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-017 | BR-04, BR-06 | UI-38 | HD03 | BE3, FE2/FE8, DP4 | Chờ minh chứng từ người phụ trách. |
| FR-018 | Tra cứu tên chuẩn hóa hoặc gần đúng | UC-06 · UI-36 | HD07 | BE6, FE7, AI6, DP4 | AI6 có tên biến thể, truy vấn gần đúng và đáp án xếp hạng trong bộ 50 truy vấn. Chờ kết quả BE/DP. |
| FR-019 | Bộ lọc kết hợp và dữ liệu trong quyền | UC-06 · UI-44, UI-45 | HD07 | BE6, FE7, AI6, DP4 | AI6 có ca tổ hợp lọc, khoảng không hợp lệ và mẫu ngoài quyền/trạng thái. Chờ kết quả BE/DP. |
| FR-020 | Lịch sử giá và hóa đơn nguồn | UC-06 · UI-37 | HD07 | BE6, FE7, AI6, DP4 | AI6 có bốn ca đối chiếu ID/thứ tự theo đơn vị. Kiểm kho thật và mở hóa đơn trong quyền thuộc BE/DP/FE. |
| FR-021 | Thống kê tháng theo phân loại từ phần hưởng | UC-07 · UI-39 | HD07 | BE6, FE7, AI6, DP4 | AI6 cung cấp dữ liệu món, mã loại và quy ước HD07. Bộ truy vấn kiểm tra cứu/lịch sử giá. Thống kê phần hưởng cần bộ kết quả riêng của BE/DP. |
| FR-022 | BR-07 | UI-18, UI-19 | HD03, HD04 | BE5, FE3 | Chờ minh chứng từ người phụ trách. |
| FR-023 | Chấp nhận và từ chối lời mời có kết quả khác nhau. | UC-09. Chỉ chấp nhận tạo thành viên; gửi lại không trùng. | HD03, HD04 | BE5, FE3 | Chờ cập nhật minh chứng từ người phụ trách. |
| FR-024 | BR-01 | UI-42, UI-43 | HD03, HD04 | BE5, FE3 | Chờ minh chứng từ người phụ trách. |
| FR-025 | BR-01 | UI-14, UI-15 | HD03, HD04 | BE5, FE3 | Chờ minh chứng từ người phụ trách. |
| FR-026 | BR-01, BR-02 | UI-16, UI-17, UI-66, UI-67 | HD03, HD04 | BE5, FE3 | Chờ minh chứng từ người phụ trách. |
| FR-027 | BR-04, BR-06 | UI-22 | HD06 | BE4, FE4 | Chờ minh chứng từ người phụ trách. |
| FR-028 | BR-04, BR-07 | UI-23 | HD06 | BE4, FE4 | Chờ minh chứng từ người phụ trách. |
| FR-029 | BR-04 | UI-24 | HD06 | BE4, FE4 | Chờ minh chứng từ người phụ trách. |
| FR-030 | BR-04, BR-05 | UI-24, UI-25 | HD06 | BE4, FE4 | Chờ minh chứng từ người phụ trách. |
| FR-031 | BR-05 | UI-25 | HD06 | BE4, FE4 | Chờ minh chứng từ người phụ trách. |
| FR-032 | BR-04, BR-06 | UI-26 | HD06 | BE4, FE4 | Chờ minh chứng từ người phụ trách. |
| FR-033 | BR-07, BR-08 | UI-27, UI-28 | HD06 | BE7, FE5 | Chờ minh chứng từ người phụ trách. |
| FR-034 | BR-07, BR-08 | UI-29, UI-30, UI-31 | HD06 | BE7, FE5 | Chờ minh chứng từ người phụ trách. |
| FR-035 | BR-06, BR-08 | UI-32 | HD06 | BE7, FE5 | Chờ minh chứng từ người phụ trách. |
| FR-036 | BR-06 | UI-33 | HD01, HD06 | BE4, FE5, DP2 | Chờ minh chứng từ người phụ trách. |
| FR-037 | BR-04, BR-06 | UI-34, UI-49, UI-50, UI-51, UI-64 | HD01, HD06 | BE4, FE5, DP2 | Chờ minh chứng từ người phụ trách. |
| FR-038 | BR-06 | UI-35 | HD01, HD06 | BE4, FE5, DP2 | Chờ minh chứng từ người phụ trách. |
| FR-039 | BR-06 | UI-61, UI-62 | HD01, HD06 | BE4, FE5, DP2 | Chờ minh chứng từ người phụ trách. |
| FR-040 | BR-07, BR-08 | UI-40, UI-42, UI-43 | HD02, HD06 | BE7, DP5 | Chờ minh chứng từ người phụ trách. |
| FR-041 | BR-07 | UI-40 | HD02, HD06 | BE7, DP5 | Chờ minh chứng từ người phụ trách. |
| FR-042 | BR-07 | UI-59, UI-60 | HD02, HD03, HD04, HD06, HD07 | BE2 và mọi API/client | Chờ minh chứng từ người phụ trách. |
| FR-043 | Kiểm tra kết quả trước khi gửi lại thao tác bị timeout. | UC-04, UC-18 | HD01, HD03, HD04, HD06 | BE3/BE4/BE5, DP2/DP6, FE | Chờ minh chứng mô phỏng timeout sau khi ghi nhận và kiểm tra idempotency. |
| FR-044 | BR-08 | UI-36 | HD07 | BE6, FE7, DP4 (Defer) | Tùy chọn — Defer, ngoài nghiệm thu mốc 28/11 |
| FR-045 | UC-20, 1–5 | Bỏ/khôi phục giữ ID, nội dung và công nợ; bản vừa xác nhận không còn được bỏ như nháp. | HD02, HD03 | BE3, DP4, FE8 | Chờ minh chứng từ người phụ trách. |
| FR-046 | UC-21, 1–5 | H01 giữ bản gốc, số dư về 0, tổng chi An còn 60.000đ; danh sách và Cá nhân mở đúng trạng thái mới. | HD03, HD06 | BE3/BE4, FE8 | Chờ minh chứng từ người phụ trách. |
| FR-047 | UC-21, 2a–2c | Trong đợt/chờ nhận bị chặn; đã thực nhận chỉ đi luồng hoàn mở rộng. | HD03, HD06 | BE3/BE4, FE8 | Chờ minh chứng từ người phụ trách. |

RP2 chỉ đổi trạng thái sau khi có minh chứng, rà chéo và xác nhận của người phụ trách. Chữ ký và % đóng góp ở Chương 1 cũng cần xác nhận riêng.

## B.3. Nguồn tham khảo trình bày

Ba mẫu được dùng để chọn cách đặt sơ đồ lớp cạnh bảng đặc tả thành phần và trình bày kiểu, ràng buộc, ý nghĩa của trường trên từng dòng. [Group06-Template2.pdf](https://drive.google.com/file/d/19TstPNvSUClyqFPEjKUJ1iMtFPBvb5fH/view) · [Template2-G3.pdf](https://drive.google.com/file/d/1aAIcqdKt7B2_Nb32HmazCDQm0rgV-Ad5/view) · [10-Team Template2-ThietKe-en.docx(2).pdf](https://drive.google.com/file/d/1VPZ3OEhihHYnSGvyNQbCGCWU-GFoJlXP/view)
