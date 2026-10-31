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

Báo cáo ghi nhận việc sử dụng công cụ trí tuệ nhân tạo (AI) trong quá trình thực hiện **Project Proposal – Template 0** của đề tài **ExMa**, thuộc môn **Nhập môn Công nghệ phần mềm (CSC13002)**, **Nhóm 08**, Trường Đại học Khoa học tự nhiên, ĐHQG-HCM.

**Ngày tổng hợp:** 30/10/2026.

**Minh chứng:** [Thư mục evidence của nhóm trên Google Drive](https://drive.google.com/drive/folders/1sXydM9l5y6WZG5WVIDt15NPTEi1e-Dd7?usp=sharing).

Các bảng ghi lại **công cụ, thời gian, prompt, mục đích, nội dung AI tạo và công việc sinh viên tự thực hiện**, có dẫn liên kết minh chứng theo từng thành viên. Nội dung log cá nhân được giữ nguyên; cách bố trí được chuẩn hóa để dễ đọc khi render PDF.

# 1. Bảng đánh giá thành viên

| MSSV | Họ và tên | Số phiên ghi log |
| :--- | :--- | ---: |
| 24120063 | Nguyễn Quốc Huy | 4 |
| 24120189 | Nguyễn Phước Khang | 5 |
| 24120219 | Nguyễn Lê Minh Quân | 6 |
| 24120234 | Võ Đình Trường | 3 |

**Tổng cộng: 18 phiên sử dụng AI, 18 ảnh minh chứng và 2 tài liệu bổ trợ.**

# 2. Nhật ký sử dụng AI theo thành viên

## Hướng dẫn ghi log

- Thêm một dòng cho mỗi phiên sử dụng AI có ảnh hưởng đến đồ án.
- Cột **Câu prompt** ghi prompt gốc hoặc bản tóm tắt trung thực; nếu dài, giữ lại nội dung cốt lõi.
- Cột **Nội dung AI tạo** chỉ ghi phần do AI thực sự sinh ra.
- Cột **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** phải nêu hành động cụ thể, không ghi chung chung "đã kiểm tra".
- Liên kết minh chứng ở cuối tài liệu khi có.


## 2.1. Nguyễn Quốc Huy — 24120063

**Ngày cập nhật:** 29/10/2026


### Phiên 01 — Claude Sonnet 5.5 (Medium)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox) |
| **Thời gian truy cập** | 29/10/2026 16:50 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) "Tôi đang phát triển một app quản lý chi tiêu cá nhân và nhóm. Hãy đọc mô hình bên dưới, đánh giá xem ý tưởng đã rõ ràng và hợp lý chưa, có vấn đề gì trong nghiệp vụ hoặc cách tổ chức dữ liệu không, và đề xuất cải thiện." Kèm mô tả: hóa đơn nhiều item, mỗi item có người thanh toán và một hoặc nhiều người thụ hưởng; tất toán nhiều hóa đơn, tối ưu số giao dịch, bù trừ công nợ trong nhóm; người dùng ẩn danh; không làm chat hay quản lý tài khoản ngân hàng. Yêu cầu đề xuất phạm vi MVP cho dự án sinh viên. (Prompt gốc ở mục Minh chứng, Q1.) |
| **Mục đích sử dụng** | Đánh giá ý tưởng ban đầu về nghiệp vụ, tổ chức dữ liệu và phạm vi MVP. |
| **Nội dung AI tạo** | - Bản đánh giá 10 vấn đề nghiệp vụ/dữ liệu: payer ở cấp hóa đơn, tách chi tiêu cá nhân khỏi tiền ứng hộ, nhóm là container, tách Member khỏi User, tất toán là thực thể riêng, VAT/phí, làm tròn, cơ chế tự đánh dấu, tối ưu giao dịch, quyền sửa đổi.<br>- Schema đề xuất ban đầu và phạm vi MVP.<br>- Lưu ý: một số đề xuất dựa trên giả định AI tự suy ra (nhiều người cùng thanh toán một bill, nhóm là container bắt buộc, tất toán ở cấp bill) và không đúng ý sinh viên. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Toàn bộ ý tưởng, luồng nghiệp vụ và phạm vi (không làm chat/ngân hàng) do sinh viên tự nghĩ ra. Đọc bản đánh giá, đối chiếu với ý tưởng của mình và phát hiện AI hiểu sai ba giả định nêu trên nên không áp dụng nguyên trạng; chuyển sang làm rõ ở lượt sau. Lượt này chủ yếu để brainstorming. |


### Phiên 02 — Claude Sonnet 5.5 (Medium)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox) |
| **Thời gian truy cập** | 29/10/2026 17:15 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) "Tôi nghĩ bạn đang hiểu sai một số giả định nghiệp vụ, hãy đọc kỹ những điểm tôi làm rõ": (1) mỗi hóa đơn có một owner đã trả toàn bộ, phân bổ người thụ hưởng ở cấp item; (2) theo dõi tất toán ở cấp item; (3) tách dòng tiền thực, chi tiêu cá nhân và tiền ứng hộ (ví dụ bill 300k: A dùng 100k, ứng hộ 200k); (4) nhóm chỉ là scope tùy chọn, không phải container bắt buộc. Yêu cầu xác nhận đã hiểu đúng, chỉ ra mâu thuẫn thật, và phân biệt quy tắc nghiệp vụ với quyết định triển khai. (Prompt gốc ở mục Minh chứng, Q2.) |
| **Mục đích sử dụng** | Sửa các điểm AI hiểu sai ở Q1 và yêu cầu đánh giá lại đúng mô hình của sinh viên. |
| **Nội dung AI tạo** | - Xác nhận lại mô hình đã hiểu.<br>- Chỉ ra 4 điểm mâu thuẫn/còn hở: tất toán cấp item so với bù trừ chéo, việc ghi đè trường payer, quy tắc chia phần và làm tròn, hai trạng thái độc lập.<br>- Phân tích nhóm như scope tùy chọn, bảng dòng tiền/chi tiêu/ứng hộ, phân loại việc cần chốt ngay và việc để sau, 3 câu hỏi cần sinh viên trả lời. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Toàn bộ quy tắc nghiệp vụ trong prompt (một owner/payer mỗi bill, tất toán theo dõi ở cấp item, ba góc nhìn dòng tiền – chi tiêu – ứng hộ với ví dụ 300k/100k/200k, nhóm là scope tùy chọn) do sinh viên tự xác định. Chủ động bác bỏ đề xuất sai của AI ở Q1; các phân tích mới của AI chỉ dùng để tham khảo và suy nghĩ thêm, không áp dụng nguyên trạng. |


### Phiên 03 — Claude Sonnet 5.5 (Medium)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox) |
| **Thời gian truy cập** | 29/10/2026 17:21 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) Trả lời 5 câu hỏi mở của AI: (1) bù trừ chéo thực hiện khi gom nhóm nhiều hóa đơn; lưu theo item nhưng tất toán theo hóa đơn, không tất toán từng món riêng lẻ; (2) đồng ý đề xuất trạng thái theo từng người thụ hưởng; (3) logic chi tiết tinh chỉnh khi thực hiện; (4) khách ẩn danh dùng được các chức năng bình thường với giới hạn vừa phải, không là loại đối tượng quá khác biệt; (5) VAT là một item đặc biệt, giảm giá có logic riêng nếu không tái sử dụng được logic hiện có. (Prompt gốc ở mục Minh chứng, Q3.) |
| **Mục đích sử dụng** | Chốt các câu hỏi mở (bù trừ chéo, tất toán theo hóa đơn, khách ẩn danh, VAT) để AI viết lại schema. |
| **Nội dung AI tạo** | - Cách hiểu "tất toán từng phần" và schema cập nhật (Participant, Group, Bill, BillItem, ItemShare, Settlement, SettlementTransfer).<br>- Công thức công nợ, bù trừ, làm tròn; bảng ba góc nhìn tài chính; phạm vi MVP; 3 chỗ còn hở.<br>- Lưu ý: các ngưỡng, quy tắc làm tròn và cách khóa phần chia là đề xuất của AI, chưa kiểm thử. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Các quyết định nghiệp vụ trong prompt do sinh viên tự chọn: bù trừ chéo khi gom nhóm, đơn vị lưu là item nhưng đơn vị tất toán là hóa đơn, khách ẩn danh dùng chung loại đối tượng, VAT là item đặc biệt. Đối chiếu schema AI viết lại với các quyết định này; các chi tiết logic để lại tinh chỉnh khi cài đặt. |


### Phiên 04 — Claude Sonnet 5.5 (Medium)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox) |
| **Thời gian truy cập** | 29/10/2026 17:24 |
| **Câu prompt** | (Tóm tắt, giữ nguyên ý) Trả lời 3 chỗ còn hở: (1) người liên quan là tất cả chủ thể có nhiệm vụ chuyển khoản sau tính toán; (2) khi đang tất toán, các hóa đơn tạm khóa, không cho chỉnh sửa hay tất toán ở nơi khác; khi toàn bộ người liên quan tất toán xong thì nhả khóa dù hóa đơn chưa tất toán hết (ví dụ item mua cho người ngoài nhóm không làm cả hóa đơn phải chờ), phần còn sót tiếp tục tất toán ở nơi khác; (3) đồng ý, có thể cân nhắc thêm. (Prompt gốc ở mục Minh chứng, Q4.) |
| **Mục đích sử dụng** | Chốt phạm vi người liên quan và cơ chế khóa/nhả khóa hóa đơn khi tất toán. |
| **Nội dung AI tạo** | - Tổng hợp các quyết định: người liên quan suy ra từ kết quả bù trừ; khóa theo lần tất toán, nhả khóa theo người liên quan.<br>- Đề xuất khóa ở cấp phần chia thay vì cấp hóa đơn; lưu ý khi sửa bill đang khóa và khi chia VAT theo tỷ lệ.<br>- Đề xuất viết trước ba hàm thuần: chia tiền có phần dư, chia VAT theo tỷ lệ, tính số dư ròng và gợi ý giao dịch. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Quyết định người liên quan và quy tắc khóa/nhả khóa do sinh viên tự đưa ra, lấy tình huống item mua cho người ngoài nhóm để kiểm tra và mở rộng đề xuất của AI. Đề xuất ba hàm của AI chỉ dùng để tham khảo cho bước cài đặt sau. |

### Minh chứng

- [Minh chứng 1: Nhận xét ý tưởng ban đầu](<https://drive.google.com/file/d/1nxzHUeSolWTWKpmMDZhBUptIpdIMONyt/view?usp=drivesdk>)
- [Minh chứng 2: Phản biện 1](<https://drive.google.com/file/d/19offkOHP4gLpGCSXncZnmSpPDzhuriWa/view?usp=drivesdk>)
- [Minh chứng 3: Phản biện 2](<https://drive.google.com/file/d/1b1POOlHMN8_GKv-D6FRhmqd1rFXaiWbZ/view?usp=drivesdk>)
- [Minh chứng 4: Chốt ý tưởng](<https://drive.google.com/file/d/1WixygsoW3gQMrSTqJSzE1JuYwqRNECgV/view?usp=drivesdk>)
- [Minh chứng 5: Bản lưu nhật ký trò chuyện](<https://drive.google.com/file/d/1VMf_D17KXn5hlFKqzvaeBf-Rwd605-LG/view?usp=drivesdk>)

---



## 2.2. Nguyễn Phước Khang — 24120189

**Ngày cập nhật:** 30/10/2026


### Phiên 01 — ChatGPT — GPT-6 Sol (High)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | ChatGPT — GPT-6 Sol (High), OpenAI, Web |
| **Thời gian truy cập** | 22/10/2026, 19:29 |
| **Câu prompt** | (Tóm tắt prompt thực tế) "Nhóm 4 người đang cân nhắc app quản lý chi tiêu cá nhân, gia đình và đi chơi với bạn bè. Vì đã có nhiều ứng dụng tương tự, hãy phân tích khó khăn thực tế của người dùng, đề xuất vấn đề nên tập trung giải quyết và đánh giá phạm vi phù hợp cho đồ án khoảng 8 tuần." |
| **Mục đích sử dụng** | Brainstorm ý tưởng, nhận diện bài toán thực tế và giá trị khác biệt của sản phẩm. |
| **Nội dung AI tạo** | Phân tích khó khăn khi ghi chép thủ công, chia chi phí không đều, tìm lại lịch sử mua hàng và đối soát công nợ nhiều người; gợi ý hướng kết hợp quản lý chi tiêu cá nhân và chia sẻ chi phí theo hóa đơn, tránh làm app thu chi chung chung. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động đưa ra ba bối cảnh sử dụng (cá nhân, gia đình, chuyến đi), giới hạn thời gian và lo ngại về tính trùng lặp với ứng dụng có sẵn. Từ các phương án được gợi ý, tiếp tục yêu cầu làm rõ phạm vi MVP thay vì triển khai toàn bộ tính năng ngay. |


### Phiên 02 — ChatGPT — GPT-6 Sol (High)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | ChatGPT — GPT-6 Sol (High), OpenAI, Web |
| **Thời gian truy cập** | 24/10/2026, 20:02 |
| **Câu prompt** | (Tóm tắt prompt thực tế) "App có quản lý chi tiêu cá nhân, hóa đơn, chia tiền nhóm và lịch sử mua hàng; thầy yêu cầu không quá 5 nhóm chức năng, thời gian chỉ khoảng 8 tuần. Hãy phân nhóm chức năng, xác định phần cần ưu tiên cho MVP và phần có thể làm sau." |
| **Mục đích sử dụng** | Thu hẹp phạm vi dự án và cấu trúc nhóm chức năng chính của Template 0. |
| **Nội dung AI tạo** | Đề xuất 5 nhóm: (1) tài khoản/người dùng, (2) quản lý hóa đơn, (3) chi tiêu cá nhân, (4) chia sẻ chi phí nhóm, (5) công nợ và tất toán. Phân biệt chức năng cốt lõi với OCR, tìm kiếm gần đúng, thống kê nâng cao và tích hợp ngân hàng; gợi ý lộ trình triển khai sơ bộ 8 tuần. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Đặt ràng buộc số nhóm chức năng và tiến độ thực tế để kiểm soát phạm vi. Đối chiếu đề xuất với định hướng ExMa: hóa đơn cá nhân là điểm bắt đầu, có thể chia sẻ chi phí khi cần; không biến OCR hoặc ngân hàng thành điều kiện bắt buộc để hoàn thành luồng cốt lõi. Các chức năng cuối cùng vẫn phải theo bản Proposal nhóm thống nhất. |


### Phiên 03 — ChatGPT — GPT-6 Sol (High)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | ChatGPT — GPT-6 Sol (High), OpenAI, Web |
| **Thời gian truy cập** | 26/10/2026, 18:37 |
| **Câu prompt** | (Tóm tắt prompt thực tế) "Nhóm cần Activity Diagram, ERD và Architecture Diagram để mô tả ý tưởng ExMa. Hãy đề xuất ba sơ đồ dựa trên các chức năng đã trao đổi, giải thích thành phần và luồng chính; nếu được, hỗ trợ định dạng draw.io để nhóm chỉnh sửa." |
| **Mục đích sử dụng** | Tham khảo cấu trúc sơ đồ, rà soát tính nhất quán của luồng nghiệp vụ và kiến trúc ở mức Proposal. |
| **Nội dung AI tạo** | Mô tả luồng tạo hóa đơn cá nhân → chia/gán người thụ hưởng → xác nhận → tổng hợp công nợ; liệt kê các thực thể sơ bộ như User, Bill, BillItem, Allocation, Group, Settlement; đề xuất kiến trúc Flutter (ứng dụng/OCR) ↔ FastAPI (nghiệp vụ) ↔ PostgreSQL (lưu trữ). **Trong phiên trao đổi này AI chỉ trình bày phác thảo bằng văn bản, không xuất file `.drawio`.** |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chủ động xác định ba loại sơ đồ cần thảo luận; đối chiếu gợi ý với ba sơ đồ draw.io đã chuẩn bị cho nhóm, đặc biệt nguyên tắc hóa đơn tồn tại độc lập với nhóm. Các thực thể và quan hệ ở bước này là đề xuất sơ bộ, cần tiếp tục được nhóm rà soát trước khi chốt thiết kế. |


### Phiên 04 — ChatGPT — GPT-6 Sol (High)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | ChatGPT — GPT-6 Sol (High), OpenAI, Web |
| **Thời gian truy cập** | 28/10/2026, 22:52 |
| **Câu prompt** | (Tóm tắt prompt thực tế) "Nhóm có 4 người, dự kiến dùng Flutter, FastAPI và AI/OCR. Muốn chia 3 mảng Flutter, Backend, AI nhưng cần phân công hợp lý và bảo đảm cả 4 người đều tham gia các giai đoạn phát triển. Hãy gợi ý phân công và kế hoạch 8 tuần ở mức Proposal." |
| **Mục đích sử dụng** | Tham khảo cách tổ chức nhân sự và kế hoạch thực hiện theo SDLC (quy trình phát triển phần mềm). |
| **Nội dung AI tạo** | Đề xuất 4 vai trò chính phân bổ trên 3 mảng (Flutter chức năng; Flutter nền tảng/tích hợp; Backend & Database; AI/OCR), giải thích cách phối hợp và nguy cơ quá tải backend; phác thảo 8 tuần từ yêu cầu, thiết kế, cài đặt đến kiểm thử, hoàn thiện demo. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự xác định ràng buộc nhóm 4 người, công nghệ dự kiến và yêu cầu tất cả thành viên tham gia SDLC. Dùng gợi ý để tham khảo khi đối chiếu bảng phân công nhân sự trong Proposal, không coi việc AI đề xuất vai trò là phân công cá nhân đã được nhóm phê duyệt. |


### Phiên 05 — OpenAI Codex — GPT-6.1-Sol (xhigh)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | OpenAI Codex — GPT-6.1-Sol (xhigh), VS Code |
| **Thời gian truy cập** | 26/10/2026, 21:17 |
| **Câu prompt** | (Tóm tắt trung thực; [prompt gốc đầy đủ](https://drive.google.com/file/d/1aEbe7ciS3Ixdc09ulyXzL0ZB1nsGQ4lh/view?usp=drivesdk)) "Đọc trực tiếp XML của 3 sơ đồ draw.io (Activity, ERD, Architecture); dựa trên quy tắc nghiệp vụ để xây dựng, chạy và kiểm thử một MVP full-stack quản lý chi tiêu và chia hóa đơn bằng Next.js, TypeScript, Prisma, SQLite. Cần các luồng tạo hóa đơn, phân bổ từng món, xác nhận, nhóm, khóa hóa đơn, tổng hợp nhiều hóa đơn và đề xuất tất toán; có dữ liệu demo A/B/C và các phép kiểm tra." |
| **Mục đích sử dụng** | Kiểm chứng tính khả thi của các quy trình, giả định và sơ đồ trước khi nhóm phát triển ứng dụng Flutter chính thức. |
| **Nội dung AI tạo** | Sinh mã nguồn web MVP có lưu trữ dữ liệu, xác thực, phân chia hóa đơn và tất toán; tài liệu hướng dẫn, dữ liệu demo và các bài kiểm thử. Theo kết quả Codex hiển thị trong ảnh, có 17 bài kiểm thử tự động đạt, cùng kiểm tra type/lint/build. OCR, retrieval và ngân hàng không thuộc phạm vi MVP web. Codex cũng ghi nhận kiểm thử giao diện bằng trình duyệt chưa được xác minh. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Chuẩn bị bộ 3 sơ đồ làm đầu vào, tự xác định phạm vi và các bất biến nghiệp vụ trong prompt (một người trả mỗi hóa đơn, không tính trùng chi tiêu, nhiều bill mới tất toán, ví dụ Chi → An 150.000 VND). Theo dõi kết quả chạy local và đối chiếu ví dụ Chi → An 150.000 VND với quy tắc đã đặt ra; ghi nhận các giới hạn do Codex báo cáo. Đây là prototype kiểm chứng, **không phải bản Flutter/FastAPI chính thức**. |

### Minh chứng

- [Minh chứng 1: Brainstorm bài toán và định hướng ExMa](https://drive.google.com/file/d/1G_t4GZzBCI5CAreconNhd593N6oDAkFn/view?usp=drivesdk)
- [Minh chứng 2: Phân nhóm chức năng và phạm vi MVP](https://drive.google.com/file/d/1qqoX6-yTO1Jb58_A37qGhUNTPEXElnVe/view?usp=drivesdk)
- [Minh chứng 3: Thảo luận 3 sơ đồ Activity, ERD, Architecture](https://drive.google.com/file/d/10enXBC_qJGNWuHhIdPho0CIeTTkunJRe/view?usp=drivesdk)
- [Minh chứng 4: Phân công 4 thành viên và kế hoạch 8 tuần](https://drive.google.com/file/d/1T5ebSpZGbcTe4znUshY-sIIKR_HtrzKT/view?usp=drivesdk)
- [Minh chứng 5: Codex xây dựng web MVP từ 3 sơ đồ](https://drive.google.com/file/d/14NgApAvRVBPD7qhtLm0fDYBQSavNPKyP/view?usp=drivesdk)
- [Prompt Codex gốc — đầy đủ, không rút gọn](https://drive.google.com/file/d/1aEbe7ciS3Ixdc09ulyXzL0ZB1nsGQ4lh/view?usp=drivesdk)

---



## 2.3. Nguyễn Lê Minh Quân — 24120219

**Ngày cập nhật:** 29/10/2026


### Phiên 01 — **Gemini 3.8 Flash** Google (Nền tảng: Antigravity IDE)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | **Gemini 3.8 Flash**<br>Google (Nền tảng: Antigravity IDE) |
| **Thời gian truy cập** | 23/10/2026 21:56 |
| **Câu prompt** | "Hiện tại ý tưởng chưa được chốt và sắp họp nhưng có các lưu ý sau trước khi làm: 4. Đề xuất ý tưởng project... 5. Phạm vi và độ phức tạp... 6. Quản lý công việc và mã nguồn... 7. Yêu cầu về sự tham gia... 8. Tài liệu, biểu mẫu và quy định nộp bài... 9. Quy định về sử dụng AI... hãy ghi ngắn gọn những gì cần làm cho template 0 deadline 31/10 sắp tới cho 4 người" |
| **Mục đích sử dụng** | Tìm hiểu cấu trúc tổng thể, danh mục các đầu việc bắt buộc cho Template 0 và các ràng buộc quy chế môn học trước buổi họp nhóm đầu tiên. |
| **Nội dung AI tạo** | • Tóm tắt 5 nhóm nội dung bắt buộc: (1) Phát biểu bài toán, (2) Giải pháp đề xuất dưới 5 nhóm chức năng, (3) Kế hoạch phát triển SDLC, (4) Phân công nhân sự & chi phí, (5) Hồ sơ nộp bài.<br>• Gợi ý giữ đề tài đã trao đổi với giảng viên (chia tiền nhóm thông minh), chia thành 4 nhóm chức năng cốt lõi.<br>• Nhắc nhở quy định nộp bài: Định dạng Markdown render sang PDF/HTML, báo cáo AI và log Git commit của từng người. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | • Tự đối chiếu với tài liệu `Template0-ProjectProposal.docx` của Bộ môn để xác minh các mục bắt buộc.<br>• Nhận thấy phân công sơ bộ của AI theo từng phần tài liệu chưa đúng quy trình SDLC nên sinh viên không áp dụng chia việc này, chỉ giữ lại danh mục đầu việc.<br>• Trực tiếp đưa ý tưởng "Guest Mode / Không bắt bạn bè tải app" ra bảo vệ trong buổi họp nhóm để giải quyết case thực tế. |


### Phiên 02 — **Gemini 3.8 Flash** Google (Nền tảng: Antigravity IDE)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | **Gemini 3.8 Flash**<br>Google (Nền tảng: Antigravity IDE) |
| **Thời gian truy cập** | 24/10/2026 10:35 |
| **Câu prompt** | "thành viên trong nhóm có đề xuất thay vì bắt đầu từ nhóm -> người dùng thì làm ngược lại, ví dụ như mỗi người có account, khi quét hóa đơn nó sẽ được lưu về account đó, khi xử lý hóa đơn có thể gắn hóa đơn này cho người nào đó sau đó chuyển qua cho người kia theo mô hình giống messenger, nếu hóa đơn phức tạp thì có thể gom nhóm nhiều người để giải quyết tuy nhiên tôi thấy nó không hợp lí?"<br><br>*(Prompt bổ sung lúc 10:45 & 10:50)*: "không hề có hệ thống chat nhé" / "chính xác là bill box trước đó, người kia nghĩ theo hướng này vì mong muốn vừa có thể quản lý nợ cho nhóm vừa có tác dụng gì đó cho cá nhân như xem lại mình đã mua gì mua bao nhiêu" |
| **Mục đích sử dụng** | Phân tích, đánh giá phản biện tính khả thi giữa hai mô hình kiến trúc nghiệp vụ: "Group-first" (tạo nhóm trước rồi chia bill) và "P2P Bill Routing" (lưu tài khoản cá nhân rồi bắn qua lại) về mặt UX, state machine và thuật toán tất toán. |
| **Nội dung AI tạo** | • Phân tích 4 rủi ro kỹ thuật của mô hình P2P: (1) Ép 100% người dùng phải tạo tài khoản làm mất lợi thế Guest Mode; (2) Phá vỡ bối cảnh đóng (Context) khiến thuật toán gom nợ Min-Cash-Flow không tính được Net Balance; (3) Gây phức tạp hóa State Machine của hóa đơn (Pending, Accepted, Rejected); (4) Nguy cơ phình to phạm vi (Scope Creep) trong 8 tuần.<br>• Đề xuất giải pháp kiến trúc dung hòa: Mô hình "Bill Box" là cổng vào $\rightarrow$ Chi tiêu cá nhân thì lưu vào thống kê tháng của bản thân; Chi tiêu chung thì đưa vào Nhóm để chia tiền và chạy Min-Cash-Flow. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | • Sinh viên sử dụng trực tiếp các luận điểm phản biện về tính toán số dư ròng và trải nghiệm người dùng để thuyết phục bạn trong nhóm không làm cơ chế bàn giao bill P2P rườm rà.<br>• Cùng nhóm thống nhất giữ lại insight cốt lõi của bạn thành viên ("quản lý chi tiêu cá nhân để xem mình đã mua gì") và tích hợp thành luồng 2 nhánh: Hóa đơn cá nhân (Personal Ledger) và Hóa đơn nhóm (Group Settlement). |


### Phiên 03 — **Gemini 3.8 Flash** Google (Nền tảng: Antigravity IDE)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | **Gemini 3.8 Flash**<br>Google (Nền tảng: Antigravity IDE) |
| **Thời gian truy cập** | 26/10/2026 13:29 |
| **Câu prompt** | "giờ hãy vẽ sơ đồ trên mermaid: (1) ERD (Thực thể - Quan hệ), (2) Activity Diagram (Luồng hoạt động), (3) Architecture Diagram (Kiến trúc tổng quát)" |
| **Mục đích sử dụng** | Tham khảo gợi ý cú pháp Mermaid và cấu trúc thiết kế sơ đồ CSDL quan hệ, luồng xử lý và kiến trúc phân tầng hệ thống 3-tier. |
| **Nội dung AI tạo** | • Sinh mã Mermaid ERD gồm 7 thực thể: `USERS`, `BILLS`, `BILL_ITEMS`, `ITEM_SPLITS`, `GROUPS`, `GROUP_MEMBERS`, `SETTLEMENTS`.<br>• Sinh mã Mermaid Activity Diagram thể hiện luồng quét bill, trích xuất dữ liệu, chia tiền và tất toán.<br>• Sinh mã Mermaid Architecture Diagram 4 tầng. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | • **Phát hiện lỗi thiết kế của AI:** Sơ đồ ERD do AI tạo liên kết cứng `BILL` với `GROUP` qua khóa ngoại, khiến một hóa đơn không thể vừa là hóa đơn cá nhân vừa có thể đưa vào nhóm; bảng `ITEM_SPLITS` chưa hỗ trợ việc thành viên tự chọn món.<br>• **Sinh viên và nhóm tự thiết kế lại hoàn toàn:** Tách độc lập `BILL` và `BILL_GROUP` thông qua bảng trung gian `GROUP_BILL`; bổ sung bảng `ITEM_BENEFICIARY` có cờ `is_confirmed` để hỗ trợ cơ chế tự tick món (Self-ticking); tự vẽ lại sơ đồ chuẩn bằng công cụ thiết kế chuyên dụng. |


### Phiên 04 — **Gemini 3.8 Flash** Google (Nền tảng: Antigravity IDE)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | **Gemini 3.8 Flash**<br>Google (Nền tảng: Antigravity IDE) |
| **Thời gian truy cập** | 27/10/2026 13:32 |
| **Câu prompt** | "nhóm chúng tôi dự định dùng flutter làm nền tảng vào nhiệm vụ bây giờ là set up để chuẩn bị cho các phase sau" |
| **Mục đích sử dụng** | Tham khảo phương pháp tổ chức cấu trúc mã nguồn Flutter (Feature-First) và quy chuẩn làm việc Git/Jira để tránh xung đột code giữa 4 thành viên. |
| **Nội dung AI tạo** | • Đề xuất kiến trúc thư mục Feature-First: `lib/core/` (theme, utils, services) và `lib/features/` chia theo từng mảng chức năng (`auth/`, `bill/`, `group/`, `settlement/`).<br>• Gợi ý các package Flutter cốt lõi: `sqflite`, `image_picker`, `google_mlkit_text_recognition`, `intl`.<br>• Đề xuất quy ước phân nhánh `feature/<MSSV>-<tên_task>` và cú pháp commit message `[MSSV] <loại>: <mô tả>`. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | • Nghiên cứu tài liệu Flutter, tự tay tạo project `mobile_app` trong thư mục `/src/` của nhóm.<br>• Thiết lập cây thư mục theo mô hình Feature-First; cấu hình file `pubspec.yaml` với các thư viện cần thiết.<br>• Thống nhất với 3 thành viên còn lại về quy ước đặt tên nhánh và commit message có gắn MSSV để phục vụ việc trích xuất log nộp bài. |


### Phiên 05 — **Gemini 3.8 Flash** Google (Nền tảng: Antigravity IDE)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | **Gemini 3.8 Flash**<br>Google (Nền tảng: Antigravity IDE) |
| **Thời gian truy cập** | 28/10/2026 22:44 |
| **Câu prompt** | "chia theo module rồi sao có người làm csdl frontend" |
| **Mục đích sử dụng** | Tìm hiểu phương pháp phân chia công việc theo lát cắt dọc (Vertical Slice) trong kỹ nghệ phần mềm để đảm bảo tuân thủ Mục 7 quy chế (mỗi thành viên đều trực tiếp viết code CSDL, API, giao diện và kiểm thử). |
| **Nội dung AI tạo** | • Giải thích bản chất của phân chia lát cắt dọc (Vertical Slice): mỗi thành viên là chủ sở hữu (Owner) của một luồng nghiệp vụ từ CSDL $\rightarrow$ API $\rightarrow$ Giao diện người dùng.<br>• Làm rõ sự phối hợp: một thành viên dựng khung nền tảng chung (theme, router, docker kết nối DB), sau đó các thành viên tự viết bảng CSDL, endpoint API và màn hình UI cho module của mình. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | • Hiểu rõ yêu cầu SDLC của Bộ môn để loại bỏ cách phân chia sai (1 người chỉ làm CSDL, 1 người chỉ vẽ UI).<br>• Cùng nhóm tái cấu trúc toàn bộ bảng phân công nhân sự M1–M5 trong bản Proposal, chuyển thành mô hình "Chủ trì Module nghiệp vụ + Kiêm nhiệm điều phối kỹ thuật", bảo đảm ai cũng có commit code Backend và Frontend. |


### Phiên 06 — **Gemini 3.8 Flash** Google (Nền tảng: Antigravity IDE)

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | **Gemini 3.8 Flash**<br>Google (Nền tảng: Antigravity IDE) |
| **Thời gian truy cập** | 28/10/2026 22:56 |
| **Câu prompt** | "vậy còn sercurity" |
| **Mục đích sử dụng** | Rà soát các yêu cầu phi chức năng về an toàn thông tin và bảo mật dữ liệu tài chính cá nhân trong tài liệu Proposal. |
| **Nội dung AI tạo** | • Đề xuất 5 trụ cột an toàn thông tin: (1) Xử lý AI On-device bảo vệ quyền riêng tư ảnh bill; (2) Chống tấn công IDOR/BOLA bằng UUID v4 thay cho số tự tăng; (3) Phân quyền theo ngữ cảnh; (4) Khóa trạng thái bất biến (`SETTLED`) cho hóa đơn đã tất toán; (5) App Sandbox và mã hóa HTTPS. |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | • Đối chiếu với phạm vi MVP của nhóm: do ứng dụng **không giữ tiền** và **không lưu số thẻ ngân hàng** nên nhóm chủ động loại trừ các quy chuẩn thanh toán phức tạp (PCI-DSS) để tránh quá tải phạm vi.<br>• Đưa giải pháp **UUID v4** và **khóa cứng trạng thái `SETTLED`** vào mục 2.5 và quy tắc nghiệp vụ 3.1.2 trong tài liệu Proposal của nhóm.<br>• Chốt dứt khoát việc **chỉ chạy OCR trên thiết bị (Android ML Kit)**, không gửi ảnh lên Cloud để giữ cam kết bảo mật 100%. |

### Minh chứng

- [Minh chứng 1: Thảo luận cấu trúc Template 0 và phân tích quy chế môn học (23/10)](<https://drive.google.com/file/d/1QWHCAItyB87lWzHcQ9qh_AopckUCSMEq/view?usp=drivesdk>)
- [Minh chứng 2: Phản biện kiến trúc nghiệp vụ Group-first vs Peer-to-Peer Bill Box (24/10)](<https://drive.google.com/file/d/1PXQ-jqFdjAXESlLSCF6xX4o9yIACUHr4/view?usp=drivesdk>)
- [Minh chứng 3: Tham khảo cú pháp Mermaid và tự thiết kế lại ERD 8 bảng (26/10)](<https://drive.google.com/file/d/1UxQ2hc1jNWB04svvW46JqXYecwV009xd/view?usp=drivesdk>)
- [Minh chứng 4: Khảo sát cấu trúc thư mục Flutter Feature-First và Git convention (27/10)](<https://drive.google.com/file/d/1sScxT7kJipk3MaF-GW8SWDPez5DHMpWy/view?usp=drivesdk>)
- [Minh chứng 5: Thảo luận phương pháp phân công lát cắt dọc Vertical Slice SDLC (28/10)](<https://drive.google.com/file/d/1r76Le2i1Psduj_-qxTV6LXxh-0YAXivv/view?usp=drivesdk>)
- [Minh chứng 6: Rà soát các trụ cột bảo mật, chống IDOR và khóa trạng thái tất toán (28/10)](<https://drive.google.com/file/d/1WBCv5bFzNrLzGfG8Tvy1j2Tkp2FEaOiy/view?usp=drivesdk>)

---



## 2.4. Võ Đình Trường — 24120234

**Ngày cập nhật:** 30/10/2026


### Phiên 01 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 30/10/2026 11:10 |
| **Câu prompt** | Hãy đặt ra 5 câu hỏi về những khó khăn thực sự của người dùng khi phải ứng tiền trước và đòi nợ chéo |
| **Mục đích sử dụng** | Tìm hiểu những bất cập thật sự trong vấn đề chia hóa đơn |
| **Nội dung AI tạo** | - Tổn thương dòng tiền cá nhân<br> - Ranh giới của sự tinh tế và tự ái<br> - Áp lực từ ma trận nợ chéo<br> - Cái giá ngầm của sự nhiệt tình<br> - Gánh nặng của người kế toán bất đắc dĩ |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Tự kiểm tra những khó khăn này có thật không bằng cách xem lại những khó khăn đó có xảy ra với mình không và từ những câu hỏi đó để tìm ra giải pháp và hướng đi cho phần mềm |


### Phiên 02 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 30/10/2026 11:35 |
| **Câu prompt** | Tôi muốn xây dựng app quản lý chi tiêu cá nhân, hóa đơn, chia tiền nhóm và lịch sử mua hàng, yêu cầu chia thành không quá 5 module, thời gian khoảng 8 tuần. Hãy phân nhóm chức năng và chia việc cho 4 thành viên trong nhóm |
| **Mục đích sử dụng** | Tìm hiểu cách chia chức năng theo nhóm và chia công việc 1 cách hợp lý |
| **Nội dung AI tạo** | Phân nhóm 5 Module chức năng và Giao việc:<br> - M1. Nền tảng, tài khoản & chế độ khách (Tuần 1-3)<br> - M2. Hóa đơn, OCR & Tra cứu thông minh (Tuần 2-7)<br>M3. Quản lý nhóm & Thông báo (Tuần 4-6)<br>M4. Tất toán tối ưu & Thanh toán (Tuần 5-6)<br>M5. Kiểm thử, Triển khai & Tài liệu (Tuần 5-8)<br>Phân bổ 4 vai trò nhân sự<br> - Điều phối & Flutter hỗ trợ(DP)<br> - Lập trình Flutter chính(FE)<br> - Lập trình Backend & Database (BE)<br> - AI & Tính năng thông minh (AI) |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra và xác nhận tính hợp lý của phân chia nhóm chức năng, tự đánh giá năng lực lại của từng thành viên để phân bổ chính xác các công việc, vai trò cụ thể |


### Phiên 03 — Gemini 3.1 Pro

| Trường thông tin | Nội dung |
| :------------------- | :------------------------------------------------------ |
| **Công cụ, phiên bản, nền tảng** | Gemini 3.1 Pro |
| **Thời gian truy cập** | 30/10/2026 15:07 |
| **Câu prompt** | Viết lại file report này thành 1 file markdown (Có đính kèm 1 tệp .docx) |
| **Mục đích sử dụng** | Chuyển nội dung của file template0.docx thành 1 file markdown |
| **Nội dung AI tạo** | Nội dung của file markdown được chuyển từ file docx sang |
| **Nội dung sinh viên tự thực hiện, chỉnh sửa và kiểm chứng** | Kiểm tra lại nội dung và cách trình bày của toàn bộ file markdown, chỉnh sửa lại bố cục và cách trình bày của file |

### Minh chứng

[Ảnh 1](https://drive.google.com/file/d/1bBDISvhSRl5Xn2jW3MXfTMvFV244_iF7/view?usp=drivesdk) · [Ảnh 2](https://drive.google.com/file/d/1ZsJlJM7MMpYSWK3Ro1s8CBjhB1ufgY9-/view?usp=drivesdk) · [Ảnh 3](https://drive.google.com/file/d/1zNo5-snMhjplwdbRIEIGHorP63GSq1m3/view?usp=drivesdk)
