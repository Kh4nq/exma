---
title: AI USAGE REPORT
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

# Các nội dung chính

Báo cáo tổng hợp việc sử dụng công cụ trí tuệ nhân tạo (AI) trong quá trình thực hiện **Phân tích yêu cầu – Template 1** của đề tài **ExMa – Expense Management**, môn **Nhập môn Công nghệ phần mềm**, **Nhóm 08**, Trường Đại học Khoa học tự nhiên, ĐHQG-HCM.

**Ngày tổng hợp:** 13/11/2026.

Báo cáo được hợp nhất từ nhật ký cá nhân của bốn thành viên. Các nội dung về công cụ, thời gian, prompt, mục đích, nội dung AI tạo và công việc sinh viên tự thực hiện được giữ theo từng nguồn.


# 1. Bảng đánh giá thành viên

| MSSV | Họ và tên | Số phiên ghi log |
| :--- | :--- | ---: |
| 24120063 | Nguyễn Quốc Huy | 4 |
| 24120189 | Nguyễn Phước Khang | 4 |
| 24120219 | Nguyễn Lê Minh Quân | 7 |
| 24120234 | Võ Đình Trường | 5 |

**Tổng cộng: 20 phiên sử dụng AI được ghi nhận; 8 đường dẫn ảnh minh chứng (4 của Huy, 4 của Khang) trong nhật ký nguồn.**

# 2. Nhật ký sử dụng AI theo thành viên

## Hướng dẫn ghi log

- Mỗi phiên ghi lại câu hỏi/yêu cầu gửi AI và mục đích sử dụng trong công việc Template 1.
- **Nội dung AI tạo** ghi kết quả thực sự được mô tả trong nhật ký cá nhân, không mặc nhiên xem các đề xuất là quyết định cuối cùng của nhóm.
- **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** giữ theo nguồn, phân biệt việc đã thực hiện với nội dung cần tiếp tục kiểm tra.
- Với các thời gian hoặc bằng chứng chưa được xác minh, báo cáo giữ nguyên dữ liệu do thành viên cung cấp.

## 2.1. Nguyễn Quốc Huy — 24120063

**Ngày cập nhật nhật ký cá nhân:** 11/11/2026

### Phiên 01 — ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox) |
| **Thời gian truy cập** | 10/11/2026 16:32 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) "Tôi định hướng ứng dụng cho nền tảng Android. Thanh ngang phía dưới màn hình để chia tab gọi là gì? Tôi phân vân giữa cho nó cố định hay tự ẩn khi trượt xuống, và có nên để chữ dưới mỗi icon hay làm icon dễ hiểu rồi đưa tên activity vào trong chính nó." (Prompt gốc ở mục Minh chứng, Q1.) |
| **Mục đích sử dụng** | Tìm hiểu tên gọi và cách thiết kế thanh điều hướng dưới (bottom navigation) cho app Android. |
| **Nội dung AI tạo** | - Gọi tên thành phần là Bottom Navigation Bar (Navigation Bar trong Material Design 3).<br>- So sánh cố định và tự ẩn, khuyến nghị cố định ở đáy kèm icon và nhãn chữ.<br>- Không khuyến khích nhét tên activity vào trong icon; bảng quy tắc đề xuất (kích thước icon, nhãn, chiều cao, trạng thái active).<br>- Cấu trúc tab gợi ý: Home, Bills, Debts, Profile (có thể thêm Groups).<br>- Lưu ý: khuyến nghị ban đầu của AI (cố định, có nhãn) chưa phù hợp với hướng sinh viên muốn theo. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự xác định nền tảng Android và các băn khoăn về thanh điều hướng (cố định hay tự ẩn, có nhãn hay không). Đọc khuyến nghị của AI và không đồng ý với hướng cố định + có nhãn, nên phản biện ở lượt sau thay vì áp dụng. |

### Phiên 02 — ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox) |
| **Thời gian truy cập** | 10/11/2026 17:02 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) "Tôi không đồng ý lắm, vì thấy auto-hiding + bỏ label đem lại cảm giác hiện đại hơn; theo thời gian label không còn nhiều ý nghĩa khi người dùng đã quen. Tôi sẽ chọn icon gợi nghĩa nhất, có thể kết hợp glassmorphism và bouncing cho trẻ trung, hiện đại. Một số app tôi tham khảo dùng fixed + label thấy hơi cứng." (Prompt gốc ở mục Minh chứng, Q2.) |
| **Mục đích sử dụng** | Phản biện khuyến nghị của AI và đánh giá hướng icon-only, tự ẩn, glassmorphism, bouncing. |
| **Nội dung AI tạo** | - Điều chỉnh khuyến nghị: chấp nhận icon-only + auto-hide.<br>- Điều kiện kèm theo: icon nhất quán, active state rõ, chỉ ẩn khi cuộn đáng kể, màn hình ngắn luôn hiện.<br>- Đề xuất floating pill/dock dạng capsule, cách phối glassmorphism và bouncing (chỉ animate icon hoặc indicator).<br>- Đưa ra 4 lựa chọn phong cách UI (Glassmorphism, Minimalism, Neumorphism, Hybrid) và 3 tông màu (Dark, Light, Adaptive). |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự đưa ra lập luận phản biện và ý tưởng glassmorphism + bouncing dựa trên các app đã tham khảo. Đối chiếu đề xuất floating dock và các điều kiện về usability của AI với ý tưởng của mình; lấy ý tưởng floating dock làm hướng tham khảo, chi tiết chỉnh sau khi dựng prototype. |

### Phiên 03 — ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox) |
| **Thời gian truy cập** | 10/11/2026 17:15 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) "Tôi chọn phong cách glass và tông màu adaptive cho ExMa. Hãy tư vấn tiếp design direction." (Prompt gốc ở mục Minh chứng, Q3.) |
| **Mục đích sử dụng** | Chốt phong cách thị giác và xây dựng design direction cho ExMa. |
| **Nội dung AI tạo** | - Hướng thiết kế Adaptive Glassmorphism + Playful Motion + Functional Minimalism.<br>- Đề xuất bảng màu semantic (blue-violet), 3 cấp glass, typography (Manrope/Inter), bảng bo góc, thông số motion, hành vi dock, gợi ý cho từng màn hình, danh sách điều cần tránh.<br>- Ví dụ mã design tokens Light/Dark (Dart).<br>- Lưu ý: các màu, thông số kích thước và thời lượng animation là giá trị khởi đầu của AI, chưa kiểm thử trên thiết bị thật. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự chọn phong cách glass và tông màu adaptive từ các lựa chọn AI nêu ở lượt trước. Đọc đề xuất design direction và dùng làm tham khảo; các giá trị cụ thể (màu, font, thời lượng animation, mã ví dụ) sẽ chọn lại khi dựng prototype và thử trên thiết bị. |

### Phiên 04 — ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox)

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (no-thinking), OpenAI, chatgpt.com (web, Firefox) |
| **Thời gian truy cập** | 10/11/2026 17:26 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) "Tôi phân vân: cài đặt, tài khoản nên là nút tròn ở góc phải hay đưa vào một activity riêng như Cá nhân, để người dùng chỉ cần tìm đúng Activity ở navigation bar. Thanh trên cùng tôi muốn hiển thị tên Activity (Hóa đơn, Cá nhân, Mọi người) cùng icon nhỏ quan trọng như kính lúp cho tìm kiếm trong Activity đó." (Prompt gốc ở mục Minh chứng, Q4.) |
| **Mục đích sử dụng** | Quyết định vị trí cài đặt/tài khoản và thiết kế Top App Bar theo từng Activity. |
| **Nội dung AI tạo** | - Đồng tình với hướng đưa Settings và Account vào Activity Cá nhân; đề xuất chia nhóm chức năng trong Cá nhân.<br>- Quy tắc Top App Bar (tiêu đề Activity, search/filter/add/overflow xuất hiện theo ngữ cảnh) và tìm kiếm theo ngữ cảnh.<br>- Cấu trúc điều hướng 4 Activity (Tổng quan, Hóa đơn, Mọi người, Cá nhân), cân nhắc thêm Debts thành tab riêng.<br>- Quy tắc kiến trúc UI: Bottom Navigation, Top App Bar, Content, Bottom Sheet, Full-screen page. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự đề xuất phương án tổ chức theo Activity (đưa cài đặt, tài khoản vào Cá nhân) và thiết kế thanh trên cùng với tên Activity cùng icon tìm kiếm. Đối chiếu cấu trúc bốn Activity AI gợi ý với ý tưởng của mình và dùng làm tham khảo cho phần điều hướng. |

### Minh chứng

- [Minh chứng 1: Tư vấn thanh điều hướng](images/NguyenQuocHuy/1.png)
- [Minh chứng 2: Phản biện hướng điều hướng và phong cách](images/NguyenQuocHuy/2.png)
- [Minh chứng 3: Chốt design direction](images/NguyenQuocHuy/3.png)
- [Minh chứng 4: Cấu trúc Activity và Top App Bar](images/NguyenQuocHuy/4.png)

---

## 2.2. Nguyễn Phước Khang — 24120189

**Ngày cập nhật nhật ký cá nhân:** 12/11/2026

### Phiên 01 — ChatGPT (GPT-6), OpenAI, ChatGPT Web

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6), OpenAI, ChatGPT Web |
| **Thời gian truy cập** | 10/11/2026 - 10:47 |
| **Câu prompt** | **Q1 – Phân tích luồng hóa đơn.** “Mình đang làm Template 1 cho ExMa và hơi rối về luồng tạo hóa đơn. Theo ý tưởng của nhóm, người dùng có thể tạo hóa đơn cá nhân trước, sau đó mới chia trực tiếp hoặc gắn vào nhóm. Nhưng mình chưa rõ nên cho thành viên khai phần sử dụng ở bước nào và khi nào hóa đơn mới tạo ra công nợ. Bạn giúp mình phân tích luồng này và chỉ ra những điểm cần quyết định trước khi viết Use Case nhé.” |
| **Mục đích sử dụng** | Làm rõ vòng đời hóa đơn, thời điểm thành viên khai phần và điều kiện phát sinh công nợ để chuẩn bị đặc tả Use Case. |
| **Nội dung AI tạo** | - Phân biệt **tạo/lưu dữ liệu hóa đơn** với **xác nhận hóa đơn chính thức**.<br>- Đề xuất chuỗi: tạo hóa đơn → chọn phạm vi cá nhân/chia trực tiếp/nhóm → xác định phần sử dụng → chủ rà soát → xác nhận.<br>- Phân tích hai cách phân bổ: chủ tự gán hoặc thành viên đề nghị rồi chủ duyệt.<br>- Đề xuất công nợ chỉ phát sinh sau xác nhận; nhận diện các câu hỏi còn cần chốt về phản hồi, quyền duyệt và sửa sau xác nhận.<br>- Phác thảo cách chia Use Case; **mã UC được AI nêu ở lượt này cần đối chiếu lại với tài liệu V2**. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự nêu luồng nghiệp vụ mà nhóm đã định hướng: **hóa đơn cá nhân được tạo trước, không bắt buộc nằm trong nhóm**. Sau khi đọc phân tích, tiếp tục chọn phương án thành viên khai phần trước khi xác nhận và đặt câu hỏi phản biện ở Q2. Chưa có bằng chứng đã sửa tài liệu từ riêng Q1. |

### Phiên 02 — ChatGPT (GPT-6), OpenAI, ChatGPT Web

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6), OpenAI, ChatGPT Web |
| **Thời gian truy cập** | 10/11/2026 - 11:30 |
| **Câu prompt** | **Q2 – Xử lý trường hợp chưa phản hồi.** “Mình muốn chọn phương án thành viên khai phần trước khi hóa đơn được xác nhận chính thức, sau đó chủ hóa đơn duyệt hoặc từ chối. Nhưng nếu có thành viên chưa phản hồi hoặc chủ tự gán toàn bộ phần dùng thì xử lý thế nào? Bạn thử đánh giá những trường hợp có thể gây sai công nợ, rồi đề xuất điều kiện tiên quyết và hậu điều kiện cho Use Case xác nhận hóa đơn nhé.” |
| **Mục đích sử dụng** | Phản biện phương án nghiệp vụ đã chọn; xác định ngoại lệ và viết tiền điều kiện/hậu điều kiện cho UC xác nhận hóa đơn. |
| **Nội dung AI tạo** | - Lập bảng các trường hợp có rủi ro: chưa phản hồi, chủ tự gán, khai trùng món, từ chối đề nghị, cập nhật đồng thời, sửa sau xác nhận.<br>- Đề xuất không suy diễn “chưa phản hồi = không dùng món”; chủ có thể tự phân bổ nếu có căn cứ và phải xử lý các yêu cầu đang mở.<br>- Đề xuất tiền điều kiện: đúng chủ; hóa đơn chưa xác nhận; dòng hàng và phân bổ hợp lệ; tổng phân bổ khớp; không còn yêu cầu chờ xử lý; phiên bản dữ liệu còn hiệu lực.<br>- Đề xuất hậu điều kiện: ghi hóa đơn chính thức, phát sinh nợ **một lần** và khóa dữ liệu tài chính; nếu thất bại thì không ghi nợ dở dang.<br>- Nhấn mạnh thao tác xác nhận và ghi công nợ cần nguyên tử. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động **chọn** cách để thành viên đề nghị phần sử dụng trước khi chủ hóa đơn xác nhận, không tiếp nhận đề xuất của AI một cách thụ động. Tự nêu hai tình huống ngoại lệ cần giải quyết (thành viên chưa phản hồi; chủ tự gán toàn bộ). Kết quả AI là cơ sở rà lại UC-10, UC-19, UC-20 và các quy tắc liên quan; chưa xác nhận đã chỉnh sửa các mục này trong tệp nhóm. |

### Phiên 03 — ChatGPT (GPT-6), OpenAI, ChatGPT Web

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6), OpenAI, ChatGPT Web |
| **Thời gian truy cập** | 10/11/2026 - 14:24 |
| **Câu prompt** | **Q3 – Kiểm tra công nợ bằng ví dụ.** “Mình muốn kiểm tra xem nghiệp vụ công nợ của ExMa có hợp lý không. Giả sử An ứng 360.000đ trong đó An dùng 90.000đ Bình dùng 180.000đ và Chi dùng 90.000đ. Nếu Chi báo đã chuyển nhưng An chưa xác nhận thì công nợ phải hiển thị thế nào. Sau khi An xác nhận nhận đủ, hệ thống phải xử lý khoản của Chi ra sao khi tất toán nhóm để tránh đòi trùng. Bạn phân tích cả hai trạng thái giúp mình nhé.” |
| **Mục đích sử dụng** | Kiểm thử logic công nợ, phân biệt báo chuyển và xác nhận nhận tiền, tránh tính trùng nghĩa vụ trong các đợt tất toán. |
| **Nội dung AI tạo** | - Tính nghĩa vụ gốc: Bình nợ An **180.000đ**, Chi nợ An **90.000đ**; An phải được nhận **270.000đ**.<br>- Khi Chi **chỉ báo đã chuyển**, khoản 90.000đ vẫn chưa được ghi là đã nhận; hiển thị **chờ An xác nhận** và không phát sinh yêu cầu thanh toán mới từ cùng nghĩa vụ.<br>- Khi An **xác nhận nhận đủ**, phần nợ của Chi giảm về **0đ** và An còn phải nhận **180.000đ** từ Bình.<br>- Đề xuất lưu nghĩa vụ nguồn, trạng thái chuyển và xác nhận; chống khấu trừ lặp, tạo nhiều phiếu từ cùng nghĩa vụ, hoặc xác nhận hai lần.<br>- Minh họa bảng số dư trước/sau và phương án chuyển còn lại. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự xây dựng **tình huống kiểm tra cụ thể có số tiền rõ ràng** và hai trạng thái cần đối chiếu. Trường hợp này có thể đưa vào kiểm chứng cho UC-21, UC-22/23, UC-26 và UC-27. Chưa có bằng chứng chạy kiểm thử trên backend; đây là kiểm tra logic ở mức phân tích nghiệp vụ, **không phải kết quả test ứng dụng**. |

### Phiên 04 — ChatGPT (GPT-6), OpenAI, ChatGPT Web

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | ChatGPT (GPT-6), OpenAI, ChatGPT Web |
| **Thời gian truy cập** | 10/11/2026 15:01 |
| **Câu prompt** | **Q4 – Rà soát Actor–Use Case.** “Mình đang hoàn thiện sơ đồ Use Case cho ExMa. Có nhiều vai trò dễ nhầm như chủ nhóm, chủ hóa đơn, thành viên nhóm, người phải trả và người nhận tiền. Một người có thể giữ nhiều vai trò cùng lúc, nhưng quyền của các vai trò không giống nhau. Bạn giúp mình lập bảng actor–Use Case, chỉ ra những association nào nên có và những lỗi UML thường gặp để mình kiểm tra lại sơ đồ trước khi đưa vào Template 1 nhé.” |
| **Mục đích sử dụng** | Đối chiếu actor với quyền thao tác và các Use Case, tránh lỗi association hoặc nhầm actor với thành phần kỹ thuật. |
| **Nội dung AI tạo** | - Lập bảng Actor–Use Case theo vai trò: người dùng đã đăng nhập, chủ/quản lý nhóm, chủ hóa đơn, thành viên nhóm, người phải trả, người nhận tiền.<br>- Nhấn mạnh **một tài khoản có thể giữ nhiều vai trò theo từng đối tượng**, nhưng chủ nhóm không tự động được duyệt hóa đơn của người khác.<br>- Phân biệt UC-19 (đề nghị nhận phần) với UC-20 (chủ hóa đơn duyệt), UC-26 (bên trả báo đã chuyển) với UC-27 (bên nhận xác nhận đã nhận).<br>- Chỉ ra lỗi UML: dùng `<<include>>` để thể hiện thứ tự; nối mọi chức năng với chủ nhóm; coi ML Kit/FastAPI/PostgreSQL là actor dù thuộc bên trong ranh giới hệ thống.<br>- Đối chiếu và **đính chính sai lệch mã UC ở Q1**: trong bản V2, UC-04 là đồng bộ dữ liệu, UC-10 là xem lại và xác nhận hóa đơn. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự xác định vấn đề phân quyền khi **một người giữ nhiều vai trò** và yêu cầu rà association trước khi đưa sơ đồ vào Template 1. Nhận được danh sách điểm cần kiểm tra, trong đó có lỗi mã UC ở phản hồi trước của AI; cần đối chiếu với 5 sơ đồ Use Case và bản đặc tả hiện hành trước khi kết luận sơ đồ đã đúng. |

### Minh chứng

- [Minh chứng 1: Phân tích luồng tạo và chia hóa đơn](images/NguyenPhuocKhang/1.png)
- [Minh chứng 2: Phản biện điều kiện xác nhận hóa đơn](images/NguyenPhuocKhang/2.png)
- [Minh chứng 3: Kiểm tra công nợ và tránh tất toán trùng](images/NguyenPhuocKhang/3.png)
- [Minh chứng 4: Rà soát Actor–Use Case và lỗi UML](images/NguyenPhuocKhang/4.png)

---

## 2.3. Nguyễn Lê Minh Quân — 24120219

**Ngày cập nhật nhật ký cá nhân:** 12/11/2026

### Phiên 01 — **OpenAI Codex** — Ứng dụng desktop, tích hợp Figma.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, tích hợp Figma. |
| **Thời gian truy cập** | 8/11/2026 |
| **Câu prompt** | Tóm tắt: Dựa trên bản sketch do tôi phác thảo để dựng giao diện ExMa trong Figma. |
| **Mục đích sử dụng** | Chuyển ý tưởng bố cục thành bản mẫu có thể chỉnh sửa và rà soát. |
| **Nội dung AI tạo** | Dựng giao diện theo sketch được cung cấp, đề xuất điều chỉnh khoảng cách, căn chỉnh và cách bố trí thành phần. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự sketch bản thảo để xác định bố cục và các thành phần chính; cung cấp bản phác thảo làm đầu vào và phản hồi các phương án cần chỉnh trong quá trình dựng Figma. |

### Phiên 02 — **OpenAI Codex** — Ứng dụng desktop, tích hợp Figma.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, tích hợp Figma. |
| **Thời gian truy cập** | 09–10/11/2026 |
| **Câu prompt** | Tóm tắt: Tiếp tục làm việc từ Figma concept A và bản bàn giao ExMa, tập trung vào thiết kế và frontend. |
| **Mục đích sử dụng** | Thống nhất nguồn đối chiếu và phạm vi trước khi rà thiết kế. |
| **Nội dung AI tạo** | Tổng hợp bối cảnh được cung cấp và xác định điểm cần kiểm tra về vùng bấm Cá nhân. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Cung cấp bản bàn giao và chọn concept A làm thiết kế chuẩn; xác định phạm vi công việc cùng các nguyên tắc giữ lịch sử hóa đơn, khôi phục nháp và xác nhận thực nhận. |

### Phiên 03 — **OpenAI Codex** — Ứng dụng desktop, tích hợp Figma.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, tích hợp Figma. |
| **Thời gian truy cập** | 10/11/2026 |
| **Câu prompt** | Tóm tắt: Giao diện đang lặp nhiều box cùng chiều dài. Thử bố cục khác nhưng phải hợp lý với từng màn. |
| **Mục đích sử dụng** | So sánh phương án bố trí nội dung và cải thiện khả năng đọc. |
| **Nội dung AI tạo** | Đề xuất và chỉnh thử hai ô Thông báo/Nhận tiền trong Cài đặt, hai ô Cần trả/Cần nhận trong Cá nhân và khay bạn bè ngang ở Trang chủ. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự phát hiện vấn đề lặp bố cục, cung cấp ảnh minh họa và đặt tiêu chí chọn bố cục theo chức năng. Sau khi xem phương án, bác bỏ cách chia ô ở Trang chủ và yêu cầu danh sách giống Messenger. AI điều chỉnh Trang chủ theo phản hồi này. |

### Phiên 04 — **OpenAI Codex** — Ứng dụng desktop, tích hợp Figma.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, tích hợp Figma. |
| **Thời gian truy cập** | 10/11/2026 |
| **Câu prompt** | Tóm tắt: Tinh gọn file Figma và rà các màn có thể lược bỏ. |
| **Mục đích sử dụng** | Tổ chức lại canvas để thuận tiện kiểm tra và bàn giao. |
| **Nội dung AI tạo** | Rà đường vào các màn, tách 19 màn kiểm tra nghiệp vụ và 61 trạng thái menu Thêm sang khu riêng; giữ các đích prototype. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Xác định nhu cầu dọn file sau các vòng chỉnh sửa và yêu cầu xem xét những màn không cần thiết. Kết quả xử lý là tách các khu phục vụ mục đích khác nhau trong file. |

### Phiên 05 — **OpenAI Codex** — Ứng dụng desktop, đọc Markdown và Figma.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc Markdown và Figma. |
| **Thời gian truy cập** | 10/11/2026 |
| **Câu prompt** | Tóm tắt: Bản nháp báo cáo chưa đủ chi tiết. Dựa trên proposal đã nộp và Figma để phân tích lại yêu cầu, lưu ảnh ở thư mục images của Template 1. |
| **Mục đích sử dụng** | Làm rõ nội dung cần đặc tả và cập nhật báo cáo theo thiết kế hiện hành. |
| **Nội dung AI tạo** | Soạn và sửa bản Markdown, bổ sung ma trận quyền, trạng thái, điều kiện nghiệm thu và các ví dụ tính tiền; chụp ảnh Figma minh họa. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đánh giá mức độ chi tiết của bản nháp, chọn proposal Template 0 làm căn cứ phạm vi và Figma làm căn cứ giao diện; chỉ định vị trí lưu báo cáo và ảnh. |

### Phiên 06 — **OpenAI Codex** — Ứng dụng desktop, đọc PDF.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc PDF. |
| **Thời gian truy cập** | 10/11/2026 |
| **Câu prompt** | Tóm tắt: Tham khảo báo cáo LinkTree của nhóm năm trước, đặc biệt phần prototype; kiểm tra cả các mục còn lại. |
| **Mục đích sử dụng** | Học cách trình bày yêu cầu và minh họa luồng nghiệp vụ trong báo cáo. |
| **Nội dung AI tạo** | Phân tích cấu trúc yêu cầu, Use Case và cách dùng chuỗi ảnh trước/sau thao tác, nhánh lỗi, nhánh hủy và góc nhìn của các vai trò. Đề xuất các điểm cần bổ sung cho ExMa. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động cung cấp tài liệu tham khảo. Nhận thấy lần nhận xét đầu còn dựa trên ít trang, yêu cầu AI đọc kỹ lại toàn bộ phần 5 và tiếp tục rà các mục 1–4 trước khi đề xuất sửa báo cáo. |

### Phiên 07 — **OpenAI Codex** — Ứng dụng desktop, đọc và chỉnh file local, tích hợp Figma.

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | **OpenAI Codex**<br>Ứng dụng desktop, đọc và chỉnh file local, tích hợp Figma. |
| **Thời gian truy cập** | 10/11/2026 |
| **Câu prompt** | Tóm tắt: Áp dụng các điểm phù hợp từ mẫu tham khảo để viết lại báo cáo, có thể bỏ ảnh không dùng. |
| **Mục đích sử dụng** | Hoàn thiện cấu trúc đặc tả và cách trình bày prototype theo luồng. |
| **Nội dung AI tạo** | Viết lại báo cáo thành 33 yêu cầu con và 17 Use Case; tạo ba sơ đồ SVG, ghép 38 ảnh Figma theo trình tự thao tác và chuyển danh mục màn sang phụ lục. Kiểm tra đường dẫn ảnh, mục lục và đích Figma. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chọn hướng chỉnh sửa sau khi trao đổi về mẫu: tăng độ cụ thể của yêu cầu và trình bày thao tác cùng kết quả trong phần prototype. Yêu cầu áp dụng vào báo cáo ExMa và cho phép dọn các ảnh không còn dùng. |

---

## 2.4. Võ Đình Trường — 24120234

**Ngày cập nhật nhật ký cá nhân:** 12/11/2026

### Phiên 01 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 08/11/2026 14:15 |
| **Câu prompt** | "Tôi đang thiết kế giao diện trên Figma cho màn hình Rà soát hóa đơn sau OCR (S11) của app ExMa (hóa đơn mẫu 'Bữa tối nhà mình' tổng 360.000 ₫). Giả sử hệ thống nhận diện được tổng các món là 330.000 ₫, bị lệch 30.000 ₫ do dòng món Nước bị đọc sai đơn giá từ 30k thành 15k. Hãy tư vấn luồng UX và thành phần giao diện để người dùng dễ phát hiện sự chênh lệch này, chạm vào để mở màn hình Sửa dòng hàng (S09) chỉnh lại số lượng/đơn giá, và thấy cảnh báo tự động biến mất khi tổng đã khớp." |
| **Mục đích sử dụng** | Thiết kế màn hình rà soát OCR (S11) và xây dựng cơ chế cảnh báo trực quan khi tổng bóc tách bị lệch so với hóa đơn gốc. |
| **Nội dung AI tạo** | - Đề xuất banner cảnh báo nổi bật màu cam ở đầu màn hình S11 hiển thị rõ số chênh lệch (+30.000 ₫).<br>- Gắn badge cảnh báo viền cam cạnh dòng hàng nghi vấn có độ tin cậy thấp (dòng Nước).<br>- Thiết kế bottom sheet S09 cho phép sửa nhanh tên, đơn giá và stepper số lượng.<br>- Cơ chế tính toán real-time: khi đơn giá Nước được sửa thành 30.000 ₫ (thành tiền 60.000 ₫), tổng dòng đạt 360.000 ₫ thì banner cảnh báo tự động chuyển xanh hoặc ẩn đi. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự đánh giá và chọn giải pháp banner cảnh báo kết hợp highlight dòng lỗi; trực tiếp vẽ và căn chỉnh khung S11 và S09 trên Figma; bổ sung quy tắc khóa nút 'Tiếp tục' nếu người dùng chưa sửa hoặc chưa xác nhận bỏ qua cảnh báo lệch tổng. |

### Phiên 02 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 09/11/2026 09:30 |
| **Câu prompt** | "Trong nghiệp vụ chia hóa đơn nhóm của ExMa, chủ hóa đơn có thể gửi yêu cầu vào nhóm để thành viên tự tick chọn món đã dùng. Hãy gợi ý thiết kế giao diện cho: (1) Màn hình thành viên chọn món (S14) và (2) Màn hình chủ hóa đơn duyệt phần sử dụng (S15). Cần giải quyết vấn đề UX: Làm thế nào để phân biệt rõ giữa trường hợp một thành viên thực sự không dùng món nào (tiền = 0 ₫) với trường hợp thành viên đó quên chưa phản hồi?" |
| **Mục đích sử dụng** | Thiết kế tương tác phân bổ dân chủ giữa thành viên và chủ hóa đơn; giải quyết tình huống ngoại lệ khi thành viên không tham gia dùng món. |
| **Nội dung AI tạo** | - Đề xuất màn hình S14 với danh sách checkbox từng món kèm tạm tính tiền, bổ sung nút 'Tôi không dùng món nào trong hóa đơn này' để gửi xác nhận 0 ₫ rõ ràng.<br>- Đề xuất màn hình S15 phân tách thành hai danh sách: 'Đã gửi phản hồi' (thẻ xanh, có nút Duyệt từng người) và 'Chưa phản hồi' (hiển thị nút Nhắc nhở gửi lại thông báo).<br>- Gợi ý chủ hóa đơn có quyền tự gán thay thế cho thành viên vắng mặt nếu quá hạn chốt nợ. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Thống nhất với nhóm đưa nút xác nhận không dùng món vào S14 để phân biệt rõ với trạng thái bỏ quên; tự dựng prototype tương tác cho S14 và S15 trên Figma; phản biện loại bỏ đề xuất của AI về việc 'tự động chia đều cho thành viên chưa phản hồi' vì vi phạm nguyên tắc chỉ chia theo đúng thực tế sử dụng. |

### Phiên 03 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 10/11/2026 15:45 |
| **Câu prompt** | "Hãy gợi ý cách bố cục màn hình Phương án tất toán (S21) và màn hình Xác nhận nhận tiền (S23) trong Figma. Giao diện cần thể hiện trực quan phương án bù trừ nợ tối ưu (giảm từ nhiều khoản nợ chéo thành số lệnh chuyển ít nhất). Ở màn hình S23, hãy thiết kế quy trình đối soát 2 bước: bên trả bấm Báo đã chuyển, bên nhận kiểm tra biến động tài khoản ngân hàng rồi bấm Xác nhận đã nhận. Đặc biệt, nếu bên nhận chỉ nhận được một phần số tiền (ví dụ nhận 100k trên khoản nợ 180k), giao diện cần xử lý đối soát và cập nhật số dư như thế nào?" |
| **Mục đích sử dụng** | Trực quan hóa giải thuật bù trừ công nợ tối ưu và thiết kế quy trình đối soát thanh toán thực tế ngoài đời thực (bao gồm ca nhận thiếu tiền). |
| **Nội dung AI tạo** | - Đề xuất thẻ card trực quan thể hiện luồng chuyển tiền tối giản (Avatar A chuyển Avatar B số tiền sau bù trừ, ví dụ Bình chuyển An 270k, vị thế Chi bằng 0k).<br>- Thiết kế màn hình S23 với hai nút hành động độc lập: 'Tôi đã nhận đủ' và 'Chưa thấy tiền'.<br>- Thiết kế modal cho kịch bản nhận thiếu: cho phép nhập số tiền thực nhận (100.000 ₫), hệ thống hiển thị công thức khấu trừ trực quan (180k - 100k = 80k) và duy trì khoản nợ với trạng thái 'Còn nợ một phần'. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Trực tiếp vẽ các khung S21, S22, S23 và các trạng thái nhận thiếu trên Figma; kiểm chứng logic tính toán với hai ví dụ số liệu mẫu; tối ưu hóa kích thước phông chữ số tiền và khoảng cách padding để giao diện hiển thị trọn vẹn trên màn hình nhỏ 320px mà không bị vỡ bố cục. |

### Phiên 04 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 11/11/2026 10:20 |
| **Câu prompt** | "Dựa trên đề xuất dự án Proposal và thiết kế prototype Figma Concept A hiện hành của ExMa, hãy giúp tôi chuẩn hóa danh mục yêu cầu kỹ thuật cho báo cáo Phân tích yêu cầu (Template 1 - NMCNPM). Yêu cầu gồm: (1) Danh sách yêu cầu chức năng có thể nghiệm thu độc lập theo định dạng FR-01a đến FR-11b, (2) Các yêu cầu phi chức năng NFR (kiểm soát truy cập, toàn vẹn tài chính, độ tin cậy crash/offline, hiệu năng OCR dưới 3s, bảo mật riêng tư ảnh on-device, tương thích Android 8.0+), (3) Các quy tắc nghiệp vụ nền tảng BR (công thức làm tròn tiền VND, tách chi tiêu cá nhân khỏi nợ ứng hộ, điều kiện tất toán, nguyên tắc bất biến của giao dịch đã nhận tiền)." |
| **Mục đích sử dụng** | Chuẩn hóa toàn bộ hệ thống yêu cầu kỹ thuật (FR, NFR, BR) làm xương sống cho tài liệu phân tích yêu cầu phần mềm SRS. |
| **Nội dung AI tạo** | - Bảng tổng hợp chi tiết 33 mã yêu cầu chức năng con (FR-01a đến FR-11b) phân loại theo 11 nhóm chức năng.<br>- 7 yêu cầu phi chức năng NFR với đầy đủ tiêu chí đo lường và phương pháp kiểm thử.<br>- 6 quy tắc nghiệp vụ nền tảng BR (BR-01 đến BR-06) định nghĩa chính xác toán học về phân bổ chi phí, làm tròn số nguyên VND, quy trình thanh toán hai bước và tính bất biến của lịch sử kế toán. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đối chiếu từng yêu cầu chức năng với bản đề xuất ban đầu (Template 0) để bảo đảm phạm vi phát triển không bị mở rộng quá mức; tinh chỉnh quy tắc phân bổ đồng dư trong BR-01 để luôn bảo toàn tổng tiền; chuẩn hóa các chỉ số hiệu năng OCR (dưới 3s) và độ phân giải màn hình tối thiểu (320px). |

### Phiên 05 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :--- | :--- |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 12/11/2026 14:00 |
| **Câu prompt** | "Hãy giúp tôi viết đặc tả Use Case chi tiết theo bảng chuẩn (Mã, Tên, Tóm tắt, Tác nhân, Tiền điều kiện, Hậu điều kiện, Luồng sự kiện chính từng bước, Các luồng ngoại lệ/thay thế, Ràng buộc NFR) cho các ca sử dụng trọng tâm của ExMa: U001 (Lập và chốt hóa đơn chia món), U002 (Xác nhận thực nhận tiền), U010 (Điều chỉnh phân bổ sau chốt), U013 (Quản lý bản nháp & Thùng rác), U017 (Hủy hóa đơn và xử lý hoàn tiền). Cần mô tả kỹ các kịch bản ngoại lệ: mất mạng, xung đột phiên bản dữ liệu, và trường hợp quán hoàn lại tiền sau khi đã tất toán." |
| **Mục đích sử dụng** | Hoàn thiện bản đặc tả chi tiết các Use Case cốt lõi trong báo cáo, tập trung vào việc xử lý các tình huống biên và kịch bản bất thường trong thực tế. |
| **Nội dung AI tạo** | - Cấu trúc bảng đặc tả Use Case hoàn chỉnh theo chuẩn môn học NMCNPM.<br>- Xây dựng kịch bản luồng chính mạch lạc từ thao tác người dùng đến phản hồi hệ thống.<br>- Phân tích sâu các nhánh ngoại lệ: 1a (chuyển sang quét ảnh OCR), 4a (xử lý nhận thiếu tiền), 2a (kiểm tra khoản nợ chờ đối soát trước khi sửa/hủy), 6a (tự động tạo khoản hoàn tiền khi nhà hàng hoàn tiền sau tất toán), 5a (khôi phục nháp từ thùng rác).<br>- Tích hợp các ràng buộc NFR và mã FR tương ứng vào cuối mỗi Use Case. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự rà soát đối chiếu từng bước trong kịch bản chính với các màn hình S tương ứng trong Prototype Figma để bảo đảm tính thống nhất tuyệt đối; bổ sung nghiệp vụ hoàn tiền 60.000 ₫ tiền Nước vào U010 và U017; liên kết chính xác với Phụ lục A danh mục màn hình trong báo cáo `VoDinhTruong_report.md`. |
