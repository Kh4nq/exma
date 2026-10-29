# AI Usage Notes — 24120063 - Nguyễn Quốc Huy

## 1. Thông tin công cụ

| Mục | Nội dung |
|---|---|
| Tool name | Claude |
| Version | Claude Sonnet 5.5 (chế độ Medium) |
| Nhà cung cấp | Anthropic |
| Platform | claude.ai (web), truy cập bằng trình duyệt Firefox |
| Ngày truy cập | 29/10/2026 (UTC+07:00) |
| Giờ truy cập | 16:50, 17:15, 17:21, 17:24 |
| Số lượt prompt | 4 (Q1–Q4), cùng một cuộc hội thoại |

**Mục đích sử dụng chung:** Dùng AI làm người phản biện để đánh giá mô hình nghiệp vụ và cách tổ chức dữ liệu của app quản lý chi tiêu cá nhân và nhóm; chốt phạm vi MVP và các quy tắc nghiệp vụ trước khi thiết kế schema và viết code. Sử dụng cho phần phân tích nghiệp vụ, nhằm hình thành một mô hình hợp lý cho ứng dụng.

**Tính chất sử dụng:** Chủ yếu là brainstorming. Toàn bộ ý tưởng ban đầu về ứng dụng do sinh viên tự nghĩ ra; các lượt thảo luận sau đó là sinh viên vừa tham khảo ý kiến AI vừa tự suy nghĩ để chọn lọc và quyết định.

## 2. Nhật ký sử dụng theo từng lượt

- **Claude.** *Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox)*, accessed 16:50 on October 29, 2026, prompt: "Tôi đang phát triển một app quản lý chi tiêu cá nhân và nhóm. Tôi muốn bạn đọc mô hình bên dưới, đánh giá xem ý tưởng đã rõ ràng và hợp lý chưa…", used to đánh giá nghiệp vụ, tổ chức dữ liệu và phạm vi MVP của ý tưởng ban đầu.
  - **Mục đích:** Đánh giá ý tưởng ban đầu về nghiệp vụ, tổ chức dữ liệu và phạm vi MVP.
  - **AI sinh ra:** 10 vấn đề nghiệp vụ/dữ liệu, schema đề xuất ban đầu, phạm vi MVP.
  - **Sinh viên thực hiện:** Toàn bộ ý tưởng, luồng nghiệp vụ và phạm vi; đối chiếu với ý tưởng của mình, phát hiện AI hiểu sai ba giả định nên không dùng nguyên trạng (chủ yếu là brainstorming).
  - **Xem:** Mục 3, Q1 → A1.
- **Claude.** *Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox)*, accessed 17:15 on October 29, 2026, prompt: "Tôi nghĩ bạn đang hiểu sai một số giả định nghiệp vụ của mô hình ban đầu, nên trước khi tiếp tục đề xuất schema hay kiến trúc, hãy đọc kỹ những điểm tôi làm rõ dưới đây…", used to sửa các giả định AI hiểu sai và yêu cầu đánh giá lại đúng mô hình của sinh viên.
  - **Mục đích:** Sửa các điểm AI hiểu sai ở Q1 và yêu cầu đánh giá lại.
  - **AI sinh ra:** Xác nhận mô hình, chỉ ra 4 điểm mâu thuẫn/còn hở, phân tích nhóm như scope tùy chọn, bảng dòng tiền/chi tiêu/ứng hộ, 3 câu hỏi cần chốt.
  - **Sinh viên thực hiện:** Toàn bộ quy tắc nghiệp vụ trong prompt (một owner/payer mỗi bill, tất toán theo dõi ở cấp item, ba góc nhìn tài chính, nhóm là scope tùy chọn); chỉ tham khảo đề xuất của AI, không áp dụng nguyên trạng.
  - **Xem:** Mục 3, Q2 → A2.
- **Claude.** *Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox)*, accessed 17:21 on October 29, 2026, prompt: "Bù trừ chéo sẽ thực hiện khi người dùng gom nhóm nhiều hóa đơn, và lúc đó ảnh hưởng đến tất cả item luôn chứ không riêng lẻ từng cái một…", used to trả lời các câu hỏi mở để AI viết lại schema theo quy tắc của sinh viên.
  - **Mục đích:** Chốt các câu hỏi mở (bù trừ chéo, tất toán theo hóa đơn, khách ẩn danh, VAT).
  - **AI sinh ra:** Schema cập nhật (Participant, Bill, BillItem, ItemShare, Settlement…), công thức công nợ/bù trừ, bảng ba góc nhìn, phạm vi MVP, 3 chỗ còn hở.
  - **Sinh viên thực hiện:** Các quyết định nghiệp vụ trong prompt; đối chiếu schema của AI với các quyết định này.
  - **Xem:** Mục 3, Q3 → A3.
- **Claude.** *Claude Sonnet 5.5 (Medium), Anthropic, claude.ai (web, Firefox)*, accessed 17:24 on October 29, 2026, prompt: "Tất cả chủ thể có nhiệm vụ chuyển khoản sau tính toán sẽ là người liên quan. Có thể là khi đang tất toán thì các hóa đơn sẽ tạm khóa…", used to chốt phạm vi người liên quan và cơ chế khóa/nhả khóa hóa đơn khi tất toán.
  - **Mục đích:** Chốt người liên quan trong tất toán và cơ chế khóa/nhả khóa.
  - **AI sinh ra:** Tổng hợp mô hình cuối, đề xuất khóa ở cấp phần chia, lưu ý khi sửa bill đang khóa và chia VAT, đề xuất ba hàm cần viết trước.
  - **Sinh viên thực hiện:** Quyết định người liên quan và quy tắc khóa/nhả khóa (ví dụ item mua cho người ngoài nhóm); phần cài đặt và kiểm thử (nếu có) do sinh viên tự làm.
  - **Xem:** Mục 3, Q4 → A4.

## 3. Lịch sử trò chuyện

### Q1 → A1 (16:50, 29/10/2026)

**Q1:**

> Tôi đang phát triển một app quản lý chi tiêu cá nhân và nhóm. Tôi muốn bạn đọc mô hình bên dưới, đánh giá xem ý tưởng đã rõ ràng và hợp lý chưa, có vấn đề gì trong nghiệp vụ hoặc cách tổ chức dữ liệu không, đồng thời đưa ra các đề xuất cải thiện thực tế.
>
> App của tôi xoay quanh hóa đơn và các khoản chi. Người dùng có thể nhập hóa đơn thủ công hoặc quét bằng camera, có thể hỗ trợ AI nhận diện các mặt hàng. Sau khi kiểm tra và xác nhận, hệ thống tạo hóa đơn gồm nhiều item. Mỗi item có người thanh toán và một hoặc nhiều người thụ hưởng. Người tạo hoặc quét hóa đơn sẽ quản lý hóa đơn đó và phân bổ người thụ hưởng cho từng món hàng. Nếu không nhớ chính xác ai đã dùng món nào, họ có thể chia sẻ hóa đơn cho những người liên quan tự đánh dấu các item của mình rồi người quản lý xác nhận lại.
>
> Một hóa đơn được xem là đầy đủ khi tất cả item đã có người thụ hưởng. Sau đó, người dùng có thể chọn tất toán một hoặc nhiều hóa đơn cùng lúc. Hệ thống tổng hợp công nợ giữa các thành viên và tối ưu số giao dịch cần thực hiện. Việc chuyển tiền vẫn diễn ra bên ngoài app, chủ yếu qua ngân hàng; người dùng xác nhận thủ công trong ứng dụng, cùng lắm có thêm tính năng lưu mã thanh toán để tiện sử dụng. Tôi cũng muốn phân biệt rõ trạng thái đã phân bổ đầy đủ với trạng thái đã thanh toán xong.
>
> Với các tình huống như một nhóm bạn đi du lịch, tôi muốn có thêm nhóm hoặc quỹ chung để tập hợp các hóa đơn. Đây chủ yếu là một phạm vi quản lý chi tiêu chung, không nhất thiết là quỹ tiền thực tế. Nhóm giúp mọi người cùng xác nhận các khoản chi và tổng hợp công nợ của tất cả thành viên, thay vì xử lý từng cặp hoặc từng hóa đơn riêng lẻ. Ví dụ, nếu ba người lần lượt trả tiền cho nhau, hệ thống có thể bù trừ công nợ để giảm số lần chuyển khoản thực tế.
>
> Các khoản chi do A thanh toán vẫn được lưu trong lịch sử chi tiêu của A, để sau này có thể truy vấn theo cá nhân hoặc theo nhóm. Tôi cũng muốn hỗ trợ người dùng ẩn danh cho các nhóm tạm thời, chẳng hạn có người chưa từng sử dụng app nhưng vẫn cần tham gia chuyến đi. Họ vẫn có danh tính để hoạt động trong nhóm được chỉ định, nhưng không có phần quản lý chi tiêu cá nhân. Khi nhóm giải tán, danh tính này có thể bị thu hồi.
>
> Tôi không định phát triển app thành một nền tảng chat hay hệ thống quản lý tài khoản ngân hàng thực sự. Trọng tâm chỉ là ghi nhận chi tiêu, phân chia trách nhiệm, tính toán công nợ và hỗ trợ tất toán.
>
> Hãy đánh giá mô hình hiện tại, tập trung vào tính hợp lý của nghiệp vụ, cách tổ chức dữ liệu và khả năng triển khai thực tế. Đặc biệt, hãy xem xét liệu nhóm nên được xây dựng trên các thực thể hiện có hay cần một mô hình nền tảng khác; cách tổ chức hóa đơn, item, người thanh toán, người thụ hưởng và trạng thái tất toán có hợp lý không; đồng thời xác định những khái niệm hoặc quan hệ còn thiếu, dễ gây lỗi.
>
> Với một dự án sinh viên có nguồn lực và thời gian giới hạn, hãy đề xuất phạm vi MVP phù hợp, phân biệt rõ những vấn đề nền tảng cần giải quyết ngay với những tính năng có thể bổ sung sau. Ưu tiên lập luận cụ thể, tránh làm mô hình phức tạp không cần thiết hoặc đề xuất thêm tính năng chỉ để sản phẩm đầy đủ.

**A1:**

> # Đánh giá mô hình quản lý chi tiêu cá nhân và nhóm
>
> ## Nhận định chung
>
> Ý tưởng rõ và phạm vi hợp lý. Bạn đã chọn đúng trọng tâm (ghi nhận, phân bổ, tính công nợ, hỗ trợ tất toán), loại bỏ chat và ngân hàng, và tách "đã phân bổ đủ" khỏi "đã thanh toán". Đây là các quyết định đúng. Vấn đề nằm ở một số khái niệm đang bị gộp và vài ràng buộc chưa được nêu, những chỗ sẽ gây lỗi khi viết code.
>
> ## Các vấn đề nghiệp vụ và dữ liệu
>
> **1. Người thanh toán không nên nằm ở cấp item.**
> Thực tế người trả tiền thuộc về hóa đơn (A quẹt thẻ cả bill). Nếu gắn payer vào từng item, bạn phải xử lý trường hợp tổng tiền các payer không khớp tổng hóa đơn. Nên có bảng `BillPayment(bill, member, amount)` với ràng buộc tổng payment = tổng hóa đơn. Cách này vẫn hỗ trợ trường hợp hai người cùng trả một bill. Nếu bạn thật sự cần payer theo item (mỗi món một người trả), hãy xem đó là bill riêng.
>
> **2. "Chi tiêu của A" đang bị hiểu lẫn.**
> Bạn viết rằng khoản do A thanh toán lưu trong lịch sử của A. Nhưng nếu A trả 1.000.000đ cho 5 người, chi tiêu cá nhân của A là phần của A (200.000đ), còn 800.000đ là khoản A đã ứng, tức một khoản phải thu. Nếu thống kê cá nhân tính theo "đã trả" thì số liệu và biểu đồ sẽ sai. Cần hai góc nhìn tách bạch:
> - **Chi tiêu của tôi** = tổng phần tôi thụ hưởng (dùng cho thống kê, danh mục).
> - **Tôi đã ứng / còn nợ** = dùng cho công nợ.
>
> Bill chỉ lưu một bản. Lịch sử cá nhân là truy vấn theo quan hệ participant, không sao chép dữ liệu.
>
> **3. Nhóm nên là container nền tảng, không phải lớp phủ.**
> Mỗi hóa đơn thuộc đúng một nhóm. Với chi tiêu cá nhân, tạo sẵn một "nhóm cá nhân" một thành viên cho mỗi user. Cách này loại bỏ `group_id` nullable và các nhánh phân quyền đặc biệt, và công nợ trong nhóm một người tự về 0. Đừng làm "quỹ" là tiền thật. Nếu sau này cần quỹ chung, mô hình hóa nó như một thành viên ảo nhận và chi tiền.
>
> **4. Tách Member khỏi User (quan trọng nhất cho người ẩn danh).**
> Đừng tạo "loại user ẩn danh" riêng. Hãy tạo `Member` là tư cách thành viên trong nhóm, với `user_id` có thể null. Hóa đơn, payer, beneficiary đều tham chiếu `member_id`, không tham chiếu `user_id`. Lợi ích:
> - Người chưa dùng app chỉ là một member tên "Nam", do người tạo nhóm quản lý, không cần đăng nhập gì.
> - Sau này họ đăng ký thì liên kết vào member đó, lịch sử không mất.
> - Khi nhóm giải tán, không xóa member (sẽ vỡ khóa ngoại và mất lịch sử tiền). Hãy chuyển nhóm sang `closed`, thu hồi token truy cập. Chỉ cho đóng khi không còn công nợ chưa tất toán.
>
> **5. Tất toán cần là thực thể riêng, và "đã thanh toán" thuộc về nó, không thuộc về hóa đơn.**
> Khi bù trừ, A trả cho C có thể không gắn với hóa đơn cụ thể nào, nên không thể nói "hóa đơn X đã trả". Mô hình hợp lý:
> - `Settlement` (một lần tất toán trong nhóm, gồm các bill được chọn)
> - `SettlementTransfer` (từ ai, đến ai, bao nhiêu, trạng thái: `pending → sent → confirmed`)
> - Trạng thái bill "đã tất toán" được suy ra từ settlement chứa nó.
>
> Bill thuộc một settlement phải bị khóa, không cho sửa. Muốn chỉnh thì tạo bill điều chỉnh. Tất toán một tập con bill vẫn nhất quán, vì mỗi bill riêng lẻ đã có tổng đại số bằng 0. Người nhận tiền nên là bên xác nhận cuối (người gửi chỉ đánh dấu đã chuyển).
>
> **6. Các khoản làm tổng lệch.**
> Hóa đơn thật có VAT, phí phục vụ, giảm giá, phí ship, tip, nên tổng item hiếm khi bằng tổng bill. Cần cách xử lý rõ ràng: coi chúng là dòng điều chỉnh, phân bổ theo tỷ lệ phần của mỗi người. Ràng buộc cần kiểm tra: `tổng item + điều chỉnh = tổng bill`.
>
> **7. Làm tròn và kiểu tiền.**
> Chia 100.000đ cho 3 người không ra số nguyên. Dùng số nguyên (BIGINT, VND không có đơn vị lẻ), không dùng float. Phần dư gán theo quy tắc cố định. Quan trọng hơn: khi xác nhận bill, lưu số tiền đã tính cho từng người thụ hưởng thay vì tính lại từ tỷ lệ mỗi lần xem, để kết quả ổn định và tổng khớp tuyệt đối.
>
> **8. Cơ chế "tự đánh dấu" nên dùng chung bảng phân bổ.**
> Dùng `ItemShare(item, member, weight/amount, status: claimed | confirmed)`. Người được chia sẻ đánh dấu ở trạng thái `claimed`, quản lý xác nhận thì thành `confirmed`. Không cần thêm khái niệm thứ hai. Một item được nhiều người đánh dấu là hợp lệ (ăn chung), quản lý chốt cách chia.
>
> **9. Tối ưu số giao dịch.**
> Tính số dư ròng của mỗi thành viên (đã trả − phần phải chịu), rồi ghép người nợ lớn nhất với người được nợ lớn nhất. Cách tham lam này cho tối đa n−1 giao dịch và đủ tốt (bài toán tối ưu tuyệt đối là NP-hard, không cần theo đuổi). Lưu ý thực tế: bù trừ có thể bắt A chuyển tiền cho C dù A chỉ nợ B, và nhiều người ngại điều này. Nên có công tắc "gộp tối ưu" và "trả trực tiếp".
>
> **10. Quyền và sửa đổi sau xác nhận.**
> Người tạo bill có thể khác người trả. Cần quy tắc rõ: ai sửa được bill đã xác nhận (quản lý bill, hoặc admin nhóm), sửa thì bill quay về trạng thái chưa đầy đủ, và hoàn toàn không sửa khi đã vào settlement. Tối thiểu lưu `created_by`, `updated_at`, và xóa mềm.
>
> ## Mô hình dữ liệu đề xuất (tối thiểu)
>
> ```
> User(id, name, email...)
> Group(id, name, currency, status[active|closed])
> Member(id, group_id, user_id NULL, display_name, role, status)
> Bill(id, group_id, created_by_member, title, date, total, source[manual|ocr],
>      image_url NULL, status[draft|confirmed], settlement_id NULL)
> BillItem(id, bill_id, name, quantity, amount, category)
> BillAdjustment(id, bill_id, type[tax|tip|discount|fee], amount)
> BillPayment(id, bill_id, member_id, amount)
> ItemShare(id, item_id, member_id, amount, status[claimed|confirmed])
> Settlement(id, group_id, status, created_at)
> SettlementTransfer(id, settlement_id, from_member, to_member, amount,
>                    status[pending|sent|confirmed])
> ```
>
> Hai trục trạng thái độc lập: **phân bổ** (suy ra từ ItemShare: đủ khi mọi item có tổng share = amount và ít nhất một người) và **tất toán** (suy ra từ settlement). Không lưu thừa thông tin có thể suy ra.
>
> Các bất biến cần kiểm tra khi code: tổng payment = tổng bill; tổng item + điều chỉnh = tổng bill; tổng share của mỗi item = amount item; bill thuộc settlement thì bất biến; chỉ tất toán bill đã phân bổ đủ.
>
> ## Phạm vi MVP
>
> **Cần làm ngay (nền tảng, khó sửa về sau):**
> 1. Group + Member (có member khách không tài khoản) và nhóm cá nhân tự tạo.
> 2. Nhập bill thủ công: item, điều chỉnh, payer, chia đều cho người được chọn (cho phép nhập số tiền riêng).
> 3. Tiền là số nguyên, lưu số tiền đã tính khi xác nhận, đủ các bất biến ở trên.
> 4. Số dư ròng theo nhóm và gợi ý chuyển khoản tối ưu.
> 5. Settlement với xác nhận thủ công và khóa bill.
> 6. Hai góc nhìn cá nhân: "chi tiêu của tôi" và "tôi đã ứng / còn nợ".
>
> **Nếu còn thời gian:**
> - Tự đánh dấu item bằng link trong nhóm (cho thành viên có tài khoản trước).
> - Lưu thông tin ngân hàng / mã QR để hiển thị khi chuyển tiền.
> - OCR, nhưng cắm vào như bộ sinh ra bill `draft` kèm ảnh gốc để người dùng duyệt, nên không đổi schema. Nó rủi ro và tốn công nhất (hóa đơn Việt Nam đa dạng, độ chính xác thấp), nên làm sau khi lõi chạy ổn.
>
> **Để sau:**
> - Đăng nhập ẩn danh bằng token/link cho khách.
> - Nhiều loại tiền và tỷ giá (chuyến đi nước ngoài sẽ cần, nên giữ trường `currency` trên nhóm).
> - Quỹ ảo, thanh toán từng phần, tranh chấp / khiếu nại phân bổ, lịch sử chỉnh sửa đầy đủ, thông báo, báo cáo nâng cao.
>
> ## Câu hỏi bạn nên chốt sớm
>
> - Một item có thật sự cần nhiều người trả riêng không, hay payer chỉ ở cấp bill?
> - Mặc định gộp tối ưu hay trả trực tiếp?
> - Người tự đánh dấu item có cần đăng nhập không, hay chỉ cần link trong nhóm?
>
> Nếu bạn muốn, tôi có thể vẽ sơ đồ ER hoặc viết thuật toán tính số dư và gợi ý chuyển khoản.

### Q2 → A2 (17:15, 29/10/2026)

**Q2:**

> Tôi nghĩ bạn đang hiểu sai một số giả định nghiệp vụ của mô hình ban đầu, nên trước khi tiếp tục đề xuất schema hay kiến trúc, hãy đọc kỹ những điểm tôi làm rõ dưới đây.
>
> 1. Về hóa đơn và người thanh toán
>
> Một hóa đơn chỉ có duy nhất một người sở hữu. Người quét hoặc tạo hóa đơn mặc định là người đã trả tiền cho toàn bộ hóa đơn đó. Tôi không có nhu cầu hỗ trợ nhiều người cùng thanh toán một hóa đơn.
>
> Tuy nhiên, người thanh toán cho từng item không nhất thiết là người thụ hưởng tất cả các item. Mỗi item có thể có một hoặc nhiều người thụ hưởng khác nhau. Đây chính là lý do tôi cần phân bổ ở cấp item, chứ không đơn giản chia tổng hóa đơn cho các thành viên.
>
> 2. Về tất toán từng item
>
> Ý tưởng của tôi là theo dõi việc tất toán ở cấp item. Ban đầu, người thanh toán có thể khác người thụ hưởng. Khi người thụ hưởng trả lại tiền cho người đã ứng, khoản đó được xem là đã giải quyết. Trường hợp người thanh toán và người thụ hưởng trùng nhau thì item không phát sinh công nợ giữa hai người và có thể xem là đã hoàn tất ngay. Khi người thụ hưởng trả tiền lại, thì lúc này Payer gán bằng Beneficiary nên hai trường bằng nhau, item đã tất toán. Vẫn biết ai thanh toán cho item đầu tiên và trường Owner của Bill.
>
> 3. Về lịch sử chi tiêu cá nhân
>
> Mình muốn có hai góc nhìn riêng trong phần cá nhân:
>
> * Dòng tiền vào/ra: ghi nhận các khoản tiền thực tế mình đã trả hoặc nhận lại. Ví dụ, A thanh toán bill 300k, trong đó A thực sự sử dụng 100k và ứng hộ người khác 200k. Ban đầu, A có dòng tiền ra 300k. Khi người khác hoàn lại 200k, A có dòng tiền vào 200k. Đây là khoản thu hồi tiền ứng hộ, không phải thu nhập thông thường.
> * Các hóa đơn có liên quan: bao gồm bill mình sở hữu và bill do người khác sở hữu nhưng có item mình hưởng lợi hoặc có nghĩa vụ thanh toán. Nhờ đó, mình có thể theo dõi các khoản chi tiêu, ứng hộ và nghĩa vụ thanh toán kể cả khi không phải người tạo bill.
>
> Cần phân biệt tiền thực tế vào/ra, chi tiêu cá nhân và khoản ứng hộ. Trong ví dụ trên, chi tiêu cá nhân của A là 100k, còn 200k là tiền ứng hộ. Khi nhận lại 200k, đó là thu hồi khoản đã ứng chứ không phải thu nhập mới.
>
> Trong lịch sử dòng tiền của A, toàn bộ 300.000đ vẫn được ghi nhận. Tuy nhiên, dữ liệu có thể được thể hiện thành phần chi tiêu của bản thân và phần ứng tiền cho X, Y. Khi thống kê chi tiêu cá nhân, chỉ 100.000đ được tính là chi tiêu thực của A; phần còn lại là tiền ứng hộ hoặc khoản phải thu. Tôi không muốn chỉ lưu phần người dùng thụ hưởng, vì như vậy sẽ mất góc nhìn về dòng tiền thực tế của người thanh toán.
>
> 4. Về nhóm
>
> Tôi không muốn nhóm trở thành container nền tảng mà mọi hóa đơn bắt buộc phải thuộc về. Hóa đơn tồn tại độc lập, được quản lý bởi người tạo hoặc quét hóa đơn. Nhóm chỉ là một scope tùy chọn để:
>
> - Chia sẻ hóa đơn cho những người liên quan hỗ trợ xác định người thụ hưởng.
> - Tập hợp nhiều hóa đơn có liên quan.
> - Tổng hợp và bù trừ công nợ giữa các thành viên khi tất toán.
>
> Ví dụ, trong một chuyến du lịch, mỗi người có thể tạo hóa đơn riêng. Các hóa đơn sau đó được đưa vào cùng một nhóm để hoàn thiện thông tin và tính công nợ chung. Nhóm không nhất thiết sở hữu hóa đơn hay thay đổi cấu trúc gốc của hóa đơn. Tôi cũng không có ý định xây dựng quỹ tiền thực tế ở giai đoạn này.
>
> Bạn có thể đề xuất cách tổ chức dữ liệu khác nếu có lý do thuyết phục, nhưng đừng mặc định rằng mọi hóa đơn phải thuộc một nhóm hoặc mỗi người phải có một nhóm cá nhân.
>
> 5. Hãy đánh giá lại mô hình
>
> Dựa trên các giả định trên, hãy:
>
> - Xác nhận bạn đã hiểu đúng mô hình chưa và chỉ ra những điểm còn mâu thuẫn thực sự.
> - Đánh giá cách tổ chức dữ liệu và trạng thái của hóa đơn, item, người thanh toán, người thụ hưởng và tất toán.
> - Đề xuất cách biểu diễn lịch sử dòng tiền, chi tiêu cá nhân, tiền ứng hộ và công nợ sao cho không mất thông tin gốc.
> - Đánh giá nhóm như một scope phối hợp và tất toán tùy chọn, thay vì áp đặt nhóm làm container nền tảng.
> - Chỉ ra các vấn đề cần giải quyết ngay cho MVP và các chi tiết có thể quyết định trong quá trình phát triển.
>
> Hãy phân biệt rõ giữa quy tắc nghiệp vụ mà tôi đã chủ động xác định và những quyết định triển khai còn có thể thay đổi. Nếu không đồng ý với một giả định của tôi, hãy giải thích bằng tình huống cụ thể và hệ quả thực tế, thay vì tự thay đổi giả định rồi đánh giá mô hình khác. Chưa cần viết lại toàn bộ schema ngay; trước tiên hãy xác nhận và phân tích đúng mô hình nghiệp vụ.

**A2:**

> # Đánh giá lại mô hình theo các làm rõ của bạn
>
> ## 1. Xác nhận tôi đã hiểu đúng chưa
>
> Tôi xin nhận ba điểm hiểu sai ở lượt trước:
>
> - **Payer ở cấp bill, một người duy nhất.** Tôi đã đề xuất `BillPayment` nhiều người trả, trong khi bạn đã loại trừ nhu cầu này. Đề xuất đó bỏ đi. (Câu "payer của item" trong mô tả ban đầu của bạn thực chất là payer của bill, được hiểu là áp dụng cho mọi item. Tôi hiểu đúng ý đó ở lượt này.)
> - **Nhóm không phải container.** Tôi đã áp đặt `Bill.group_id` bắt buộc và nhóm cá nhân tự tạo. Bạn muốn hóa đơn tồn tại độc lập, nhóm chỉ là scope tùy chọn.
> - **Tất toán ở cấp item.** Tôi đã đề xuất tất toán ở cấp bill/settlement. Bạn muốn theo dõi ở cấp item.
>
> Mô hình tôi hiểu bây giờ:
>
> - Bill có một owner, owner đã trả toàn bộ.
> - Item thuộc bill, có một hoặc nhiều người thụ hưởng.
> - Với mỗi (item, người thụ hưởng) mà người đó khác owner, phát sinh một khoản nợ đối với owner. Khi người thụ hưởng trả lại, khoản đó chuyển sang trạng thái đã giải quyết. Nếu người thụ hưởng chính là owner thì không có nợ.
> - Nhóm là scope tùy chọn để chia sẻ, gom bill và bù trừ khi tất toán.
> - Dòng tiền thực, chi tiêu cá nhân và tiền ứng hộ là ba góc nhìn khác nhau trên cùng dữ liệu.
>
> ## 2. Những điểm tôi giữ nguyên quan điểm hoặc cần bạn chốt
>
> Phần lớn mô hình của bạn nhất quán. Có bốn chỗ tôi thấy mâu thuẫn thật hoặc còn hở.
>
> ### 2.1. "Tất toán ở cấp item" mâu thuẫn với "bù trừ công nợ" (mâu thuẫn thật)
>
> Đây là điểm quan trọng nhất. Bạn muốn hai thứ cùng lúc:
>
> 1. Mỗi item có trạng thái tất toán riêng, "người thụ hưởng trả lại thì item đã giải quyết".
> 2. Hệ thống bù trừ công nợ để giảm số giao dịch, ví dụ A→B→C→A.
>
> Tình huống cụ thể: B nợ A 100k (item 1), C nợ B 100k (item 2), A nợ C 100k (item 3). Sau bù trừ không ai chuyển gì cả, và cả ba item đều coi như xong. Nhưng khoản "B trả A 100k" **chưa từng xảy ra**. Nếu trạng thái item được định nghĩa là "người thụ hưởng đã trả lại cho người ứng", thì item 1 sai về mặt dữ kiện. Ví dụ phức tạp hơn: A nợ B 300k, B nợ A 100k, bù trừ thành A chuyển B 200k. A chuyển 200k đó "thuộc về" item nào? Không item nào cả.
>
> Hệ quả thực tế nếu không xử lý: bạn sẽ không biết đánh dấu item nào là đã trả khi chỉ có một giao dịch gộp, hoặc người dùng thấy item mình đã trả nhưng không có giao dịch nào tương ứng.
>
> Cách tôi đề xuất để giữ đúng ý bạn mà vẫn nhất quán: **giữ trạng thái ở cấp item, nhưng định nghĩa "item đã giải quyết" là "nghĩa vụ của item đó đã được đưa vào một lần tất toán đã hoàn tất"**, chứ không phải "người này đã chuyển tiền cho người kia". Tức là item vẫn là đơn vị công nợ và đơn vị trạng thái, còn việc chuyển tiền thực tế là một bản ghi riêng (một lần tất toán gồm nhiều giao dịch). Khi tất toán xác nhận xong, tất cả item thuộc lần đó chuyển sang đã giải quyết. Cách này giữ nguyên "tất toán một hoặc nhiều hóa đơn cùng lúc" mà bạn đã nêu ở mô tả đầu.
>
> Nếu bạn không muốn bù trừ chéo, chỉ trả trực tiếp từng cặp, thì ý tưởng "item đã giải quyết khi người thụ hưởng trả owner" đúng nguyên văn, và bạn không cần bản ghi tất toán trung gian. Nhưng khi đó tính năng bù trừ mà bạn mô tả cho nhóm sẽ không thực hiện được. Đây là một quyết định nghiệp vụ bạn cần chốt, vì nó đổi hẳn cách lưu dữ liệu.
>
> ### 2.2. "Payer gán bằng Beneficiary" là cách làm mất thông tin
>
> Bạn mô tả: khi người thụ hưởng trả tiền lại, payer được gán bằng beneficiary, hai trường bằng nhau nên item đã tất toán, và "vẫn biết ai thanh toán đầu tiên nhờ Owner của Bill".
>
> Tôi hiểu ý và nó chạy được, nhưng tôi không đồng ý dùng cách này làm cách biểu diễn lưu trữ, với tình huống cụ thể sau: item 150k, hai người thụ hưởng B và C, owner là A. B trả lại 75k, C chưa trả. Nếu "payer" là một trường duy nhất của item, bạn gán nó bằng ai? Item vừa đã giải quyết một phần vừa chưa. Một trường payer ghi đè không đủ biểu diễn trạng thái từng người thụ hưởng.
>
> Quy tắc đúng hơn là: **trạng thái giải quyết thuộc về từng cặp (item, người thụ hưởng)**, không thuộc về item. Item chỉ "đã tất toán hoàn toàn" khi mọi người thụ hưởng của nó đã giải quyết phần của mình. Cách này vẫn tương thích với ý bạn ("hai trường bằng nhau" thành "phần này đã được thanh toán lại"), chỉ là không ghi đè payer. Nó cũng giúp việc truy vấn "ai đã trả cho ai" luôn lấy được từ dữ liệu gốc mà không phải suy ngược.
>
> Đây là quyết định lưu trữ, không phải quy tắc nghiệp vụ của bạn. Bạn vẫn có thể hiển thị trên giao diện đúng như cách bạn mô tả.
>
> ### 2.3. Phân chia phần của mỗi người thụ hưởng chưa được nói rõ
>
> "Một hoặc nhiều người thụ hưởng" chưa nói ai chịu bao nhiêu. Chia đều là mặc định hợp lý, nhưng item 100k cho 3 người cho ra 33.333,33. Nếu không có quy tắc, tổng các phần có thể lệch tổng item và công nợ không khớp. Bạn cần chọn: chia đều và dồn phần dư cho một người theo quy tắc cố định, hoặc cho nhập số tiền riêng. Quan trọng là **lưu số tiền đã tính** cho mỗi (item, người thụ hưởng), không tính lại từ tỷ lệ mỗi lần hiển thị.
>
> Tương tự, hóa đơn có VAT, phí phục vụ, giảm giá, ship thì tổng item không bằng tổng bill. Bạn chưa đề cập; nếu không có chỗ cho các khoản này, số tiền A đã trả (dòng tiền ra) sẽ không khớp tổng các phần của mọi người. Có thể quyết định trong quá trình phát triển, nhưng phải quyết định trước khi tính công nợ.
>
> ### 2.4. Một chỗ nhỏ: "đủ phân bổ" và "đã thanh toán" nên là hai trạng thái độc lập
>
> Bạn đã tách đúng ở mô tả đầu. Chỉ cần lưu ý rằng item chưa có người thụ hưởng thì chưa thể phát sinh nợ, nên không thể giải quyết. Vì vậy "đã giải quyết" chỉ có nghĩa với item đã phân bổ. Điều kiện bạn đặt (chỉ tất toán khi tất cả item đã có người thụ hưởng) là hợp lý và nên giữ.
>
> ## 3. Điều tôi đồng ý hoàn toàn với bạn
>
> - **Bill độc lập, không bắt buộc thuộc nhóm.** Lý lẽ của bạn đúng: bill do mỗi người tạo, đưa vào nhóm sau. Đây là mô hình tự nhiên hơn so với việc tôi đề xuất. Tôi rút lại đề xuất nhóm cá nhân.
> - **Một owner, một payer mỗi bill.** Đơn giản hơn và đủ cho nhu cầu của bạn.
> - **Ba góc nhìn: dòng tiền, chi tiêu cá nhân, ứng hộ.** Ví dụ 300k/100k/200k của bạn rõ và nhất quán.
>
> ## 4. Nhóm như scope tùy chọn
>
> Cách bạn mô tả (bill tồn tại độc lập, nhóm gom bill để phối hợp và bù trừ) là khả thi. Quan hệ phù hợp là **bill thuộc 0 hoặc nhiều nhóm**, hoặc đơn giản hơn là 0 hoặc 1 nhóm, thông qua một bảng liên kết thay vì khóa ngoại trên bill. Hai hệ quả bạn cần chấp nhận:
>
> 1. **Bill của người A được đưa vào nhóm mà A là một thành viên, nhưng bill có người thụ hưởng không phải thành viên nhóm.** Cần quy tắc: chỉ cho thêm bill vào nhóm khi mọi người thụ hưởng đều là thành viên, hoặc tự động mời họ. Nếu không, bù trừ sẽ thiếu người.
> 2. **Một bill vào nhiều nhóm cùng lúc sẽ làm công nợ bị tính hai lần.** Với MVP, nên giới hạn một bill thuộc tối đa một nhóm tại một thời điểm.
>
> Về quyền sở hữu: nhóm không sở hữu bill, nên owner vẫn là người sửa bill. Câu hỏi còn lại là admin nhóm có sửa được bill của người khác hay không. Tôi nghiêng về không, chỉ owner sửa, và người thụ hưởng chỉ đánh dấu phần của mình. Đây là quyết định bạn có thể đổi sau.
>
> Phần người dùng ẩn danh vẫn hoạt động trong mô hình này, nhưng tôi vẫn giữ một điều từ lượt trước vì nó độc lập với việc nhóm có là container hay không: **người thụ hưởng và owner nên tham chiếu một thực thể "người tham gia" chứ không tham chiếu thẳng tài khoản**, để người chưa có tài khoản vẫn là người thụ hưởng hợp lệ. Nếu không, một bill ngoài nhóm có người thụ hưởng là khách sẽ không biểu diễn được.
>
> ## 5. Biểu diễn dòng tiền, chi tiêu cá nhân, ứng hộ
>
> Không mất thông tin gốc khi chỉ lưu hai loại dữ kiện và suy ra ba góc nhìn từ đó:
>
> 1. **Dữ kiện chi:** bill có owner và tổng tiền đã trả (đây là dòng tiền ra 300k của A).
> 2. **Dữ kiện phần chịu:** mỗi (item, người thụ hưởng) có số tiền phần của người đó.
> 3. **Dữ kiện hoàn trả:** bản ghi tiền thực tế người này trả lại người kia (đây là dòng tiền vào của A).
>
> Từ đó, theo ví dụ của bạn:
>
> | Góc nhìn | Cách tính cho A |
> |---|---|
> | Dòng tiền ra | 300k (tổng bill A đã trả) |
> | Chi tiêu cá nhân | 100k (tổng phần A thụ hưởng) |
> | Tiền ứng hộ | 200k (tổng phần của người khác trên bill A đã trả) |
> | Dòng tiền vào | tổng các khoản hoàn trả A nhận được |
> | Còn phải thu | ứng hộ trừ hoàn trả đã nhận |
>
> Điểm cần quyết định: **"dòng tiền vào" phải là bản ghi tiền thực tế**, không suy từ trạng thái item, thì mới đúng khi có bù trừ. Với bù trừ, A có thể nhận 0đ dù các khoản ứng đã "giải quyết". Nếu bạn chọn định nghĩa ở mục 2.1 (giải quyết qua tất toán), thì dòng tiền thật nằm ở các giao dịch của lần tất toán, còn trạng thái item là hệ quả logic. Hai khái niệm này không được trộn.
>
> Phần "các hóa đơn có liên quan" là truy vấn theo quan hệ (là owner hoặc là người thụ hưởng), không cần sao chép dữ liệu.
>
> ## 6. Phân loại: cần giải quyết ngay và có thể để sau
>
> **Quy tắc nghiệp vụ bạn đã xác định (tôi giữ nguyên):** một owner/payer mỗi bill; item có nhiều người thụ hưởng; nhóm là scope tùy chọn; ba góc nhìn tài chính; đủ phân bổ rồi mới tất toán; chuyển tiền bên ngoài, xác nhận thủ công.
>
> **Cần chốt ngay vì đổi cấu trúc dữ liệu:**
> 1. Có bù trừ chéo hay chỉ trả trực tiếp (mục 2.1). Đây là quyết định lớn nhất.
> 2. Trạng thái giải quyết nằm ở (item, người thụ hưởng), không ghi đè payer (mục 2.2).
> 3. Lưu số tiền phần đã tính, tiền là số nguyên, quy tắc dồn phần dư (mục 2.3).
> 4. Người tham gia tách khỏi tài khoản, để khách hợp lệ.
> 5. Cách xử lý VAT, phí, giảm giá, tối thiểu là dòng điều chỉnh để tổng khớp.
>
> **Có thể quyết định trong quá trình phát triển:**
> - Bill thuộc đúng một nhóm hay nhiều nhóm (nên bắt đầu bằng một).
> - Admin nhóm có sửa bill của người khác không.
> - Sửa bill đã xác nhận: cho phép tới đâu, chặn sau khi có tất toán.
> - Cơ chế tự đánh dấu qua link và cần đăng nhập hay không.
> - OCR, QR thanh toán, thông báo, quyền truy cập của người ẩn danh.
>
> ## Điều cần bạn trả lời trước khi tôi viết lại schema
>
> 1. Bạn có muốn bù trừ chéo (A→B→C→A) không, hay chỉ trả trực tiếp theo từng cặp? Nếu có bù trừ, bạn chấp nhận định nghĩa "item giải quyết khi lần tất toán chứa nó hoàn tất" không?
> 2. Khi hai người thụ hưởng cùng một item và chỉ một người trả lại, bạn muốn item hiển thị thế nào? Tôi đề xuất trạng thái theo từng người.
> 3. Người thụ hưởng không phải thành viên nhóm thì xử lý ra sao khi bill được đưa vào nhóm: chặn hay tự mời?
>
> Khi bạn chốt ba điểm này, tôi sẽ viết lại schema bám đúng các giả định của bạn.

### Q3 → A3 (17:21, 29/10/2026)

**Q3:**

> 1. Bù trừ chéo sẽ thực hiện khi người dùng gom nhóm nhiều hóa đơn, và lúc đó ảnh hưởng đến tất cả item luôn chứ không riêng lẻ từng cái một. Từ ban đầu, đơn vị lưu trữ là từng item nhưng đơn vị tất toán khi vận hành là các hóa đơn, ví dụ có người trả trước, trả sau thì hóa đơn sẽ được tất toán từng phần, không thể lưu trữ theo toàn bộ hóa đơn được, nhưng cũng không cho tất toán theo từng món hàng riêng lẻ.
> 2. Hợp lý, bạn đề xuất tốt.
> 3. Logic chi tiết sẽ phát triển, tinh chỉnh trong quá trình thực hiện.
> 4. Khách ẩn danh vẫn dùng được các chức năng bình thường, chỉ giới hạn vừa phải thôi, không nên làm một loại đối tượng quá khác biệt.
> 5. Sẽ thêm thành một Item đặc biệt cho VAT và logic riêng cho giảm giá nếu không tái sử dụng được các logic hiện có.

**A3:**

> # Mô hình cập nhật theo các câu trả lời của bạn
>
> Các câu trả lời của bạn khớp với đề xuất của tôi, và có một ràng buộc mới hữu ích: **đơn vị lưu là phần chia (item, người thụ hưởng), đơn vị thao tác tất toán là hóa đơn, nhưng trạng thái tất toán vẫn ở cấp phần chia**. Tôi viết lại schema theo đó, rồi nêu những chỗ còn hở.
>
> ## 1. Cách hiểu "tất toán từng phần" để mô hình nhất quán
>
> - Người dùng chọn một hoặc nhiều hóa đơn, không chọn từng item.
> - Hệ thống lấy **tất cả phần chia chưa tất toán** của các hóa đơn đó (trừ phần của chính owner, vì không có nợ) và đóng băng danh sách này vào một lần tất toán.
> - Trạng thái hóa đơn không được lưu mà **suy ra** từ các phần chia: chưa tất toán, tất toán một phần, hoặc đã tất toán hết.
> - Một hóa đơn "tất toán một phần" xảy ra khi B tất toán trước còn C tất toán sau. Để điều này khả thi, một lần tất toán phải có thể giới hạn theo người tham gia. Nếu không, chọn hóa đơn sẽ luôn kéo theo mọi người.
>
> ## 2. Schema đề xuất
>
> ```
> User(id, name, email, ...)
>
> Participant(id, user_id NULL, display_name, created_by_user,
>             access_token NULL, status[active|revoked])
>   -- khách ẩn danh = Participant có user_id NULL, cùng một thực thể, không phải loại riêng
>
> Group(id, name, status[active|closed])
> GroupMember(group_id, participant_id, role)
>
> Bill(id, owner_participant_id, group_id NULL, title, date, total,
>      source[manual|ocr], image_url NULL,
>      status[draft|confirmed])
>   -- group_id nullable: bill độc lập, nhóm chỉ là scope (một bill tối đa một nhóm)
>
> BillItem(id, bill_id, name, amount,           -- amount có dấu (giảm giá âm)
>          kind[normal|tax|fee|discount],
>          allocation[direct|proportional],      -- proportional: tự suy ra từ item khác
>          parent_item_id NULL)                  -- giảm giá gắn vào một item cụ thể
>
> ItemShare(id, item_id, participant_id, amount,  -- số nguyên, đã tính, đã lưu
>           claim_status[claimed|confirmed],
>           settlement_id NULL, settled_at NULL)
>
> Settlement(id, group_id NULL, mode[netted|direct], status[draft|pending|completed|cancelled])
> SettlementTransfer(id, settlement_id, from_participant, to_participant, amount,
>                    status[pending|sent|confirmed])
> ```
>
> Một vài điều cần lưu ý trong schema này:
>
> - **Bill không có trường người thụ hưởng hay trạng thái tất toán**, chỉ có owner. Mọi thứ còn lại suy ra.
> - **Phần của owner trên bill của chính mình** vẫn lưu trong `ItemShare` (để tính chi tiêu cá nhân) nhưng không phát sinh nợ và không cần tất toán.
> - **VAT, phí, giảm giá** là `BillItem` đặc biệt, đúng như bạn đề xuất. Với `allocation = proportional`, hệ thống chia theo tỷ lệ phần của mỗi người trên các item còn lại rồi **ghi ra `ItemShare` bình thường**, nên logic công nợ và tất toán không cần biết VAT là gì. Điều kiện "đủ phân bổ" chỉ kiểm tra các item `direct`.
> - Giảm giá gắn với item (`parent_item_id`) thừa hưởng người thụ hưởng của item đó. Giảm giá toàn bill dùng cách chia theo tỷ lệ như VAT. Vì số tiền có dấu, bù trừ vẫn chạy đúng mà không cần nhánh riêng.
>
> ## 3. Công nợ, bù trừ và tính tiền
>
> - **Nợ** của (B → A) trên một phần chia = số tiền phần đó, khi B ≠ owner của bill.
> - **Bù trừ**: số dư ròng mỗi người trong lần tất toán = tổng phần chia người khác nợ họ (trên bill họ sở hữu) trừ tổng phần chia họ nợ. Ghép người nợ nhiều nhất với người được nợ nhiều nhất cho tối đa n−1 giao dịch.
> - Khi tạo tất toán, gán `settlement_id` cho các phần chia liên quan để khóa chúng. Một phần chia chỉ thuộc tối đa một tất toán chưa hủy.
> - Khi tất toán hoàn tất, các phần chia đó nhận `settled_at`. Với bù trừ, một giao dịch gộp không tương ứng với phần chia nào, nên **trạng thái phần chia chuyển theo cả lần tất toán, không theo từng giao dịch**.
> - Số tiền dùng số nguyên (VND). Dồn phần dư theo quy tắc cố định (đề xuất: phương pháp phần dư lớn nhất, ổn định theo thứ tự id) rồi lưu kết quả vào `ItemShare.amount` khi xác nhận.
>
> ## 4. Dòng tiền, chi tiêu cá nhân, ứng hộ
>
> Ba góc nhìn đều suy ra từ ba nguồn dữ kiện: tổng bill, `ItemShare` và giao dịch tất toán đã xác nhận. Với ví dụ 300k của bạn:
>
> | Góc nhìn | Nguồn | Giá trị của A |
> |---|---|---|
> | Chi tiêu cá nhân | tổng `ItemShare` của A | 100k |
> | Ứng hộ | `ItemShare` của người khác trên bill A sở hữu | 200k |
> | Ứng hộ còn phải thu | phần trên chưa có `settled_at` | 200k → 0 |
> | Dòng tiền ra | `Bill.total` A sở hữu, cộng giao dịch A chuyển đi | 300k |
> | Dòng tiền vào | giao dịch A nhận (xác nhận) | theo thực tế |
>
> Có hai điểm cần chốt vì chúng làm số liệu có thể "sai" nếu hiểu nhầm.
>
> **Dòng tiền vào không bằng ứng hộ được thu hồi khi bù trừ.** Giả sử A ứng 200k cho B, nhưng C ứng 200k cho A, B ứng 100k cho C. Sau bù trừ, A nhận 0đ, dù khoản ứng 200k của A đã giải quyết. Vì vậy giao diện nên có hai dòng riêng: "đã thu hồi ứng hộ" (theo `settled_at`) và "tiền thực nhận" (theo giao dịch). Gộp hai thứ này thành một con số sẽ khiến người dùng thấy không khớp.
>
> **Cần chọn hai cơ sở thời gian cho hai góc nhìn.** Chi tiêu cá nhân tính theo ngày bill (dồn tích). Dòng tiền thực tính theo ngày trả thật. Với bill của người khác, A có chi tiêu 100k ngay ngày bill, nhưng tiền ra chỉ phát sinh khi A chuyển. Nếu hai thứ này không được ghi nhãn rõ trong giao diện, người dùng sẽ hiểu nhầm.
>
> ## 5. Nhóm và khách ẩn danh
>
> - Nhóm chỉ gom bill để phối hợp (chia sẻ, tự đánh dấu) và tạo tất toán, đúng như bạn mô tả. Nhóm không sở hữu bill nên không đổi cấu trúc bill.
> - Khách ẩn danh là `Participant` với `user_id` NULL, dùng chung mọi bảng như người khác. "Giới hạn vừa phải" nằm ở tầng quyền (không có thống kê cá nhân, truy cập bằng token), không ở schema. Sau này liên kết `user_id` thì lịch sử còn nguyên.
> - Khi nhóm đóng: đặt `status = revoked` cho token, không xóa `Participant`, vì còn khóa ngoại từ `ItemShare`. Chỉ cho đóng khi không còn phần chia chưa tất toán.
>
> ## 6. Việc cần làm ngay cho MVP
>
> 1. `Participant`, `Bill`, `BillItem`, `ItemShare` với số tiền nguyên và bất biến: tổng share của một item = amount item; tổng item = tổng bill.
> 2. Item đặc biệt cho VAT/phí/giảm giá, chia theo tỷ lệ, ghi ra `ItemShare`.
> 3. `Settlement` với khóa phần chia, bù trừ, `SettlementTransfer`, xác nhận thủ công.
> 4. Ba góc nhìn cá nhân như bảng ở mục 4.
>
> **Để sau:** nhiều nhóm cho một bill, quyền admin sửa bill của người khác, tự đánh dấu qua link (có thể làm trong MVP nếu còn thời gian), OCR, QR, hợp nhất `Participant` trùng tên, hủy và hoàn tác tất toán.
>
> ## 7. Những chỗ còn hở thật sự
>
> 1. **Giới hạn tất toán theo người.** Để "B trả trước, C trả sau" hoạt động, một lần tất toán phải có thể chọn bill và người tham gia. Tôi đề xuất mặc định "tất cả người liên quan" và cho người dùng bỏ bớt người. Bạn có đồng ý không?
> 2. **Giao dịch bù trừ chưa xác nhận hết.** Nếu 2 trong 3 giao dịch đã xác nhận mà giao dịch thứ ba chưa, các phần chia vẫn mở. Đề xuất: giữ nguyên trạng thái chờ cho đến khi xong cả lần, cộng với khả năng hủy. Chế độ trả trực tiếp (`direct`) thì mỗi giao dịch ứng với một cặp, nên có thể đóng phần chia sớm hơn.
> 3. **Sửa bill sau khi có phần chia đã tất toán.** Đề xuất: được thêm item mới (bill chuyển về "tất toán một phần"), nhưng không sửa hoặc xóa phần chia đã khóa hoặc đã tất toán.
>
> Nếu bạn đồng ý với ba đề xuất này, bước tiếp theo hợp lý là tôi viết thuật toán tính số dư, bù trừ và chia theo tỷ lệ kèm phần dư, vì đó là phần dễ sai nhất khi code.

### Q4 → A4 (17:24, 29/10/2026)

**Q4:**

> 1. Tất cả chủ thể có nhiệm vụ chuyển khoản sau tính toán sẽ là người liên quan.
> 2. Có thể là khi đang tất toán thì các hóa đơn sẽ tạm khóa, không cho phép chỉnh sửa hay tất toán ở nơi khác. Có thể mở rộng thêm nếu không muốn phải chờ toàn bộ item được tất toán thì chọn theo số người liên quan, khi toàn bộ người liên quan tất toán hết rồi thì hóa đơn được nhả khóa, dù có thể chưa được tất toán toàn bộ, ví dụ 1 item riêng lẻ mua cho một người không ở trong nhóm không nên làm toàn bộ hóa đơn phải chờ người này. Khi nhả khóa thì hóa đơn còn sót item đó có thể tiếp tục tất toán ở nơi khác.
> 3. Đồng ý, có thể cân nhắc thêm.

**A4:**

> # Chốt mô hình và bước tiếp theo
>
> Ba câu trả lời của bạn giải quyết hết các chỗ hở. Tôi tóm tắt lại cách chúng đi vào mô hình, rồi chỉ ra vài hệ quả cần để ý trước khi code.
>
> ## 1. Điều bạn vừa chốt
>
> **Tất toán theo người liên quan = người có nghĩa vụ chuyển khoản sau tính toán.** Tức là phạm vi của một lần tất toán không do người dùng chọn thủ công theo từng người, mà **suy ra từ kết quả bù trừ**: ai có giao dịch (chuyển hoặc nhận) thì người đó là người liên quan. Đơn giản hơn đề xuất của tôi, và nhất quán với nguyên tắc "không lưu thứ có thể suy ra".
>
> **Khóa theo lần tất toán, nhả khóa theo người liên quan.** Đây là quy tắc đúng và giải được ví dụ của bạn (một item mua cho người ngoài nhóm không giữ cả hóa đơn). Cụ thể:
>
> - Khi tạo tất toán, các `ItemShare` thuộc lần đó mang `settlement_id`. Bill chứa chúng bị khóa chỉnh sửa và không đưa vào tất toán khác ở những phần đã khóa.
> - Khi mọi người liên quan của lần tất toán đã xong, các phần chia đó nhận `settled_at`, khóa được nhả.
> - Phần chia **không thuộc** lần tất toán đó (ví dụ phần của người ngoài nhóm) không bị kéo theo, nên bill còn sót vẫn tiếp tục tất toán ở nơi khác.
>
> Hệ quả: **khóa nên ở cấp phần chia, không ở cấp bill**. "Bill bị khóa" chỉ là cách hiển thị khi có ít nhất một phần chia đang khóa. Nếu khóa cả bill, bạn sẽ lại gặp đúng vấn đề bạn muốn tránh.
>
> **Logic chi tiết cân nhắc sau.** Đồng ý, những mục đó nằm trong danh sách "để sau".
>
> ## 2. Hai điểm cần chú ý khi triển khai
>
> **Chỉnh sửa trong lúc có phần chia bị khóa.** Với khóa cấp phần chia, cần quy tắc rõ: owner không được sửa hay xóa phần chia đã khóa/đã tất toán, nhưng vẫn được sửa các item chưa khóa. Cách an toàn cho MVP: bill có phần chia khóa thì chỉ cho **thêm item mới**, không sửa item cũ. Dễ kiểm tra, ít ca biên.
>
> **Item tỷ lệ (VAT, giảm giá) khi bill khóa một phần.** VAT chia theo tỷ lệ các item khác, nên nếu một phần của bill đã tất toán thì thêm item mới sẽ làm VAT đã chia bị lệch. Đề xuất: sau khi có phần chia khóa/tất toán, **không tính lại** phần VAT đã lưu. Item mới thêm vào thì VAT của nó (nếu có) là một dòng riêng. Vì `ItemShare.amount` đã lưu cố định nên điều này tự nhiên đạt được, chỉ cần cấm "tính lại tất cả" sau khi có khóa.
>
> ## 3. Việc nên làm tiếp
>
> Mô hình nghiệp vụ giờ đủ rõ để bắt đầu code. Phần dễ sai nhất và nên làm trước, kèm test, là ba hàm thuần (không phụ thuộc database):
>
> 1. **Chia tiền cho người thụ hưởng** với phần dư (phương pháp phần dư lớn nhất, ổn định theo id), bảo đảm tổng các phần luôn bằng đúng số tiền item.
> 2. **Chia VAT/phí/giảm giá theo tỷ lệ** thành `ItemShare`, cùng bất biến tổng.
> 3. **Tính số dư ròng và gợi ý giao dịch** (tham lam, tối đa n−1 giao dịch), kèm chế độ trả trực tiếp.
>
> Ba hàm này có thể viết và kiểm thử bằng property test (tổng luôn khớp, tổng số dư ròng luôn bằng 0) trước khi dựng bất kỳ bảng nào.
>
> Bạn muốn tôi viết ba hàm đó bằng ngôn ngữ nào (bạn đang dùng stack nào cho backend)? Hoặc nếu muốn, tôi vẽ sơ đồ ER và vòng đời trạng thái phần chia/tất toán trước.
