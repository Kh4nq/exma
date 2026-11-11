### Q1 → A1 (16:32, 10/11/2026)

**Q1:**

> Tôi định hướng ứng dụng cho nền tảng Android, tức là Di động. Đầu tiên, thanh ngang phía dưới màn hình để chia tab gọi là gì? Tôi phân vân giữa cho nó dính chắc vào màn hình hay tự ẩn khi trượt xuống? Và có nên để chữ ngay dưới mỗi icon không hay làm cho icon dễ hiểu và đem tên activity vào trong chính nó luôn cho đỡ rối mắt?

**A1:**

> Thành phần bạn đang nói đến thường được gọi là Bottom Navigation Bar (thanh điều hướng dưới cùng). Trong Material Design 3, nó được gọi là Navigation Bar.
>
> Với ExMa trên Android, tôi nghiêng khá rõ về phương án cố định ở đáy màn hình, có icon và nhãn chữ bên dưới.
>
> ## 1. Cố định hay tự ẩn?
>
> | Tiêu chí            | Cố định    | Tự ẩn                  |
> | ------------------- | ---------- | ---------------------- |
> | Chuyển tab          | Thuận tiện | Kém thuận tiện hơn     |
> | Không gian nội dung | Ít hơn     | Nhiều hơn              |
> | Khả năng khám phá   | Tốt        | Kém hơn                |
> | Tính nhất quán      | Cao        | Phụ thuộc hành vi cuộn |
>
> ExMa là ứng dụng quản lý hóa đơn, người dùng thường xuyên chuyển đổi giữa Dashboard, Bills và Debts để tra cứu thông tin. Vì thế, navigation nên luôn hiện diện.
>
> Auto-hide phù hợp hơn với ứng dụng đọc nội dung, xem ảnh hoặc các giao diện mà người dùng cần tối đa hóa không gian hiển thị.
>
> ## 2. Có nên đặt chữ dưới icon?
>
> Có. Tôi khuyên bạn nên giữ cả icon lẫn label.
>
> Có ba lý do:
>
> - Icon không phải lúc nào cũng có một cách diễn giải duy nhất. Ví dụ, biểu tượng ví tiền có thể đại diện cho Wallet, Transactions hoặc Expenses.
> - Người dùng không phải học ý nghĩa của từng biểu tượng.
> - Label giúp giao diện dễ tiếp cận hơn, đặc biệt với những người ít sử dụng ứng dụng.
>
> Bạn không cần hy sinh tính thẩm mỹ để đổi lấy một hàng icon trống.
>
> ## 3. Có nên đưa tên Activity vào trong icon?
>
> Tôi không khuyến khích.
>
> Ví dụ:
>
> - Không nên viết chữ `Bills` bên trong một icon hóa đơn.
> - Không nên dùng icon chứa chữ `Debt`.
> - Không nên cố gắng biến icon thành một logo có cả biểu tượng lẫn tên chức năng.
>
> Lý do là icon cần có khả năng nhận diện nhanh ở kích thước nhỏ (thường khoảng 24dp). Việc nhồi chữ vào khiến icon mất tính trực quan, khó cân bằng và không nhất quán giữa các mục.
>
> Một quy tắc tốt:
>
> - Icon: nhận diện bằng hình ảnh.
> - Label: nhận diện bằng ngôn ngữ.
> - Active state: nhận diện tab hiện tại bằng màu sắc hoặc vùng nền.
>
> ## 4. Một số quy tắc tôi đề xuất cho ExMa
>
> | Thành phần     | Đề xuất                      |
> | -------------- | ---------------------------- |
> | Navigation     | Material 3 Navigation Bar    |
> | Số tab         | 3–5                          |
> | Icon           | 24dp                         |
> | Label          | 12sp                         |
> | Chiều cao      | Theo Material 3, khoảng 80dp |
> | Vị trí         | Cố định phía dưới            |
> | Active state   | Filled/tonal icon container  |
> | Inactive state | Icon và label màu trung tính |
>
> Một lưu ý: Android có system navigation bar riêng ở cạnh dưới. Bottom Navigation của ExMa không phải thành phần thay thế nó. Hãy xử lý edge-to-edge và system insets đúng cách để thanh điều hướng không bị chồng lấn với gesture navigation.
>
> Một câu hỏi quan trọng hơn về cấu trúc: Tôi muốn biết bạn định chia ExMa thành những tab nào.
>
> Cá nhân tôi đang nghiêng về:
>
> 1. Home – Tổng quan tài chính.
> 2. Bills – Quản lý hóa đơn cá nhân và nhóm.
> 3. Debts – Các khoản phải thu/phải trả.
> 4. Profile – Tài khoản và cài đặt.
>
> Bạn có thể cân nhắc thêm Groups nếu tính năng quản lý nhóm đủ lớn để trở thành một khu vực độc lập. Tôi nghĩ việc quyết định navigation từ sớm sẽ giúp tránh phải tái cấu trúc UI về sau.

### Q2 → A2 (17:02, 10/11/2026)

**Q2:**

> Tôi không đồng ý lắm, vì tôi thấy auto-hiding + bỏ label sẽ đem lại cảm giác hiện đại hơn. Người dùng quả thực có thể cảm thấy chi tiết hơn nhưng theo thời gian label không còn thực sự có ý nghĩa nữa khi người dùng đã quen, và tôi sẽ đơn giản hóa, chọn icon gợi được ý nghĩa nhất, có thể kết hợp phong cách glassmorphism và bouncing cho đem lại cảm giác trẻ trung, hiện đại? Tôi từng tham khảo một số app có trên điện thoại và thấy kiểu fixed + label hơi cứng và cảm giác không đẹp.

**A2:**

> Tôi thấy hướng bạn đề xuất có lý, và thực tế tôi muốn điều chỉnh lại khuyến nghị ban đầu: ExMa hoàn toàn có thể sử dụng icon-only + auto-hiding navigation. Không nhất thiết phải đi theo Material 3 Navigation Bar truyền thống.
>
> Điểm tôi muốn bàn sâu hơn không phải là hiện đại hay không, mà là làm thế nào để giao diện vừa có cá tính, vừa không đánh đổi usability.
>
> ## 1. Icon-only navigation: Tôi đồng ý
>
> Lập luận của bạn về thói quen người dùng là đúng. Khi đã quen với ứng dụng, label thường có giá trị thấp hơn nhiều so với giai đoạn onboarding.
>
> Tuy nhiên, tôi sẽ giữ ba nguyên tắc:
>
> - Icon phải có tính biểu tượng phổ quát hoặc nhất quán trong toàn ứng dụng.
> - Active state phải đủ rõ để người dùng biết mình đang ở đâu.
> - Những chức năng ít phổ biến vẫn cần label ở những vị trí khác, chẳng hạn tiêu đề màn hình.
>
> Tôi thích kiểu floating pill hơn một thanh navigation kéo dài hết chiều ngang màn hình. Nó tạo cảm giác đây là một thành phần độc lập, nhẹ nhàng và hiện đại.
>
> ## 2. Auto-hiding: Có một điểm cần cân nhắc
>
> Tôi đồng ý với việc ẩn thanh navigation khi người dùng cuộn xuống, nhưng không nên ẩn ngay khi có bất kỳ thao tác scroll nào.
>
> Đề xuất:
>
> | Hành vi            | Navigation                |
> | ------------------ | ------------------------- |
> | Mở màn hình        | Hiện                      |
> | Cuộn xuống đáng kể | Ẩn                        |
> | Cuộn lên           | Hiện                      |
> | Dừng cuộn          | Giữ trạng thái            |
> | Chuyển tab         | Hiện                      |
> | Mở form/modal      | Có thể ẩn hoặc nhường chỗ |
>
> Đặc biệt, hãy tránh animation xuất hiện liên tục khi người dùng cuộn lên xuống một đoạn ngắn. Nó sẽ tạo cảm giác giao diện thiếu ổn định.
>
> Một chi tiết nữa: với những màn hình ngắn không cần scroll, navigation nên luôn hiện diện.
>
> ## 3. Glassmorphism + bouncing
>
> Đây là phần tôi thấy có tiềm năng tạo bản sắc cho ExMa nhất.
>
> Tôi đề xuất phối hợp như sau:
>
> Glassmorphism
>
> - Background có độ trong vừa phải.
> - Blur nền phía sau.
> - Viền sáng rất nhẹ.
> - Shadow mềm để tách navigation khỏi nội dung.
>
> Bouncing
>
> - Icon active scale lên nhẹ khi được chọn.
> - Active indicator di chuyển theo kiểu spring.
> - Có thể thêm một chút overshoot khi chuyển tab.
>
> Không nên bounce toàn bộ thanh navigation. Chỉ nên animate icon hoặc indicator. Nếu mọi thành phần đều chuyển động, ứng dụng quản lý tài chính sẽ dễ mất cảm giác tin cậy và điềm tĩnh.
>
> Ngoài ra, cần đảm bảo độ tương phản của icon trên nền glass, đặc biệt khi nội dung phía sau thay đổi.
>
> ## 4. Một hướng thiết kế tôi muốn đề xuất thêm
>
> Thay vì chỉ nghĩ đến navigation như một thanh chứa các icon, hãy xem nó như một floating control dock.
>
> Đặc điểm:
>
> - Không sát mép trái/phải màn hình.
> - Có khoảng cách với system navigation area.
> - Bo góc lớn, dạng capsule.
> - Icon có kích thước và khoảng cách đồng đều.
> - Active icon có một nền riêng.
> - Khi scroll xuống, dock trượt xuống và fade out.
> - Khi scroll lên, dock xuất hiện trở lại.
>
> Một lưu ý kỹ thuật: Android gesture navigation và edge-to-edge cần được tính đến khi bố trí dock; tránh đặt nó quá sát vùng gesture ở cạnh dưới.
>
> ## 5. Tôi muốn hỏi thêm một điều về phong cách tổng thể
>
> Bạn đang hướng ExMa đến cảm giác nào hơn?
>
> Phong cách UI
>
> Glassmorphism — Trong suốt, nổi, mềm mại, chuyển động.
>
> Minimalism — Phẳng, sạch, ít chi tiết, typography nổi bật.
>
> Neumorphism — Nổi khối, bóng đổ, cảm giác tactile.
>
> Hybrid — Minimalism làm nền, glass và motion làm điểm nhấn.
>
> Tông màu
>
> Dark
>
> Light
>
> Adaptive
>
> Xác nhận
>
> Tôi đặc biệt nghiêng về Hybrid: nội dung tài chính vẫn rõ ràng, có cấu trúc; navigation, floating actions và các tương tác mới là nơi thể hiện cá tính thị giác.

### Q3 → A3 (17:15, 10/11/2026)

**Q3:**

> Tôi chọn phong cách glass và tông màu adaptive cho ExMa. Hãy tư vấn tiếp design direction.

**A3:**

> Vậy tôi đề xuất định hình ExMa theo hướng Adaptive Glassmorphism + Playful Motion + Functional Minimalism.
>
> Tôi nghĩ đây là một hướng khá phù hợp với ứng dụng quản lý chi tiêu cá nhân và nhóm: trẻ trung, có cá tính, hiện đại nhưng không biến một ứng dụng tài chính thành một sản phẩm quá phô trương.
>
> Có một nguyên tắc tôi muốn dùng xuyên suốt:
>
> Glass là ngôn ngữ thị giác, không phải cách trình bày mọi thành phần.
>
> Nếu tất cả card, button, input, navigation đều trong suốt và có blur, giao diện sẽ nhanh chóng trở nên rối. Glass nên được dùng có chủ đích để tạo chiều sâu và phân cấp.
>
> # 1. Design direction
>
> # ExMa
>
> ## Your money, in harmony.
>
> A modern, adaptive and fluid personal & group expense experience.
>
> Tôi chia ngôn ngữ thiết kế thành bốn lớp:
>
> | Lớp             | Vai trò                            |
> | --------------- | ---------------------------------- |
> | Glass surfaces  | Chiều sâu, phân lớp, điểm nhấn     |
> | Minimal content | Thông tin tài chính dễ đọc         |
> | Adaptive colors | Tương thích Light/Dark             |
> | Motion          | Tạo cảm giác sống động và phản hồi |
>
> Đừng cố tạo ra một giao diện mà mọi pixel đều gây ấn tượng. Hãy tạo một giao diện mà người dùng cảm thấy dễ chịu khi sử dụng hàng ngày.
>
> # 2. Color system: Adaptive Light/Dark
>
> Tôi không khuyên bạn đơn giản đảo ngược màu trắng và đen giữa hai chế độ.
>
> Thay vào đó, hãy thiết kế hai palette có cùng ngôn ngữ cảm xúc.
>
> Đây là palette định hướng, chưa phải màu production.
>
> Tôi đề xuất màu chủ đạo là một sắc periwinkle / blue-violet. Nó có cảm giác hiện đại, nhẹ nhàng, ít mang tính cảnh báo hơn đỏ và ít mang cảm giác ngân hàng truyền thống hơn navy thuần.
>
> Bảng màu semantic:
>
> | Token      | Vai trò                   |
> | ---------- | ------------------------- |
> | Primary    | Blue-violet               |
> | Secondary  | Muted lavender            |
> | Positive   | Soft emerald              |
> | Negative   | Muted coral               |
> | Warning    | Warm amber                |
> | Background | Cool neutral              |
> | Surface    | White / dark tinted glass |
>
> Lưu ý: màu xanh lá và đỏ chỉ nên biểu thị trạng thái thu chi, không nên dùng để trang trí tràn lan.
>
> Một quyết định quan trọng: không dùng màu để phân biệt duy nhất trạng thái nợ. Hãy kết hợp icon, text và màu để tránh gây nhầm lẫn.
>
> ## 3. Glass surface system
>
> Đây sẽ là phần tạo nên bản sắc riêng của ExMa.
>
> Tôi chia glass thành ba cấp độ:
>
> Level 1 — Subtle Glass: low emphasis · background separation
>
> Level 2 — Elevated Glass: medium emphasis · important information
>
> Level 3 — Floating Glass: high emphasis · floating controls
>
> Tôi sẽ áp dụng như sau:
>
> - Level 1: các card phụ, thông tin bổ trợ.
> - Level 2: dashboard cards, group summaries.
> - Level 3: floating navigation, quick action, popup controls.
>
> Không nên blur mọi card. Phần lớn nội dung danh sách hóa đơn, bảng phân bổ item và form nhập liệu nên sử dụng surface tương đối đặc (opaque). Chữ và số cần độ tương phản ổn định, đặc biệt với các con số tiền.
>
> Một điểm kỹ thuật: Android có thể dùng blur thực sự qua `RenderEffect` hoặc các giải pháp tương ứng, nhưng blur liên tục trên nhiều vùng lớn sẽ tốn tài nguyên. Nên ưu tiên blur cho các thành phần nổi và giới hạn vùng blur.
>
> ## 4. Typography và hình dạng
>
> Tôi thiên về kiểu typography hiện đại, hơi mềm nhưng không quá playful.
>
> DISPLAY / BALANCE
>
> 32sp · Semibold · Tabular numbers
>
> SECTION HEADING
>
> 22sp · Semibold
>
> BODY
>
> 16sp / 14sp
>
> METADATA
>
> 12sp · Regular
>
> Font tôi đề xuất:
>
> - Inter: lựa chọn an toàn, rõ ràng, đặc biệt với số liệu.
> - Manrope: hình dáng hiện đại, hơi mềm và có cá tính hơn.
> - Roboto: native Android feel, tương thích tốt.
>
> Tôi nghiêng về Manrope cho heading và Inter cho nội dung nếu bạn muốn phối hai font. Nếu muốn đơn giản hóa implementation, chỉ dùng Inter cũng rất ổn.
>
> Về shape:
>
> | Thành phần           | Corner radius |
> | -------------------- | ------------- |
> | Small button         | 12dp          |
> | Input                | 14dp          |
> | Card                 | 20dp          |
> | Floating dock        | 28–32dp       |
> | Avatar               | 50%           |
> | Modal / Bottom sheet | 28dp          |
>
> Không nên bo mọi thứ thành hình viên thuốc. Sự khác biệt về radius giúp phân cấp giao diện.
>
> ## 5. Motion design
>
> Tôi nghĩ đây là nơi ExMa có thể nổi bật.
>
> Motion language
>
> Navigation selection
>
> Spring
>
> Card appearance
>
> Fade + slight translate
>
> Modal / sheet
>
> Slide + fade
>
> Button press
>
> Scale down slightly
>
> Success state
>
> Subtle check animation
>
> Một số thông số khởi đầu có thể thử:
>
> | Animation             | Duration  |
> | --------------------- | --------- |
> | Button press          | 100–140ms |
> | Icon selection        | 180–260ms |
> | Navigation transition | 250–350ms |
> | Bottom sheet          | 300–400ms |
> | Page transition       | 220–300ms |
>
> Đừng xem đây là các con số bắt buộc. Hãy kiểm tra trên thiết bị thật.
>
> Tôi đặc biệt khuyên:
>
> - Dùng spring animation có damping vừa phải.
> - Hạn chế overshoot.
> - Không animate những con số tiền liên tục nếu không cần thiết.
> - Hỗ trợ Android Reduce Motion / animation scale của hệ thống.
>
> ## 6. Navigation và component behavior
>
> Với định hướng glass, tôi muốn giữ lại ý tưởng floating dock của bạn.
>
> Thông số khởi đầu:
>
> - Dock nằm cách hai cạnh ngang khoảng 20dp.
> - Bo góc dạng capsule.
> - Icon 24dp, vùng tương tác tối thiểu 48 × 48dp.
> - Active state dùng một vùng glass sáng hơn hoặc tinted background.
> - Không có label thường trực.
> - Khi chuyển tab, icon có spring animation.
> - Khi scroll xuống, dock ẩn; scroll lên thì xuất hiện.
>
> Tôi muốn bổ sung một chi tiết: đừng để việc ẩn navigation làm mất khả năng điều hướng. Người dùng vẫn nên có thể quay lại tab khác bằng một cử chỉ hoặc thao tác dễ khám phá. Đồng thời, dock cần xuất hiện lại khi chuyển màn hình hoặc khi người dùng bắt đầu tương tác ở vùng điều hướng.
>
> ## 7. Áp dụng vào các màn hình của ExMa
>
> Tôi sẽ không thiết kế tất cả màn hình theo cùng một template. Mỗi khu vực có mục tiêu sử dụng khác nhau.
>
> Home
>
> - Balance và tổng quan tài chính.
> - Các khoản phải thu/phải trả.
> - Recent bills.
> - Quick actions nổi bật.
>
> Glass được dùng nhiều nhất tại đây.
>
> Bills
>
> - Danh sách hóa đơn.
> - Filter theo cá nhân, nhóm, thời gian.
> - Trạng thái phân bổ.
> - Tạo hóa đơn bằng floating action button.
>
> Ưu tiên danh sách rõ ràng, ít hiệu ứng.
>
> Bill details
>
> - Bill summary.
> - Payer.
> - Danh sách item.
> - Beneficiaries và allocation.
> - Repayment status.
>
> Đây là màn hình cần tính chính xác cao nhất. Không nên dùng glass quá nhiều.
>
> Debts
>
> - You owe.
> - Owed to you.
> - Repayment history.
> - Mark as repaid.
>
> Dùng semantic colors để phân biệt hai chiều công nợ.
>
> ## 8. Những điều tôi muốn bạn tránh
>
> | Tránh                                     | Lý do                       |
> | ----------------------------------------- | --------------------------- |
> | Blur mọi component                        | Tốn tài nguyên, giảm độ rõ  |
> | Glass có opacity quá thấp                 | Nội dung phía sau gây nhiễu |
> | Bounce liên tục                           | Gây mệt mỏi                 |
> | Gradient quá nhiều                        | Mất phân cấp thị giác       |
> | Icon không có active state rõ             | Khó xác định vị trí         |
> | Màu sắc thay đổi tùy tiện giữa Light/Dark | Mất tính nhất quán          |
> | Animation chặn thao tác                   | Làm ứng dụng chậm cảm nhận  |
>
> Đặc biệt, đừng để hiệu ứng glass ảnh hưởng đến khả năng đọc số tiền. Trong một ứng dụng tài chính, tính chính xác của thông tin phải được ưu tiên hơn hiệu ứng thị giác.
>
> # 9. Design system tôi đề xuất chốt cho ExMa
>
> # ExMa Design Language
>
> Proposed direction
>
> Visual
>
> - Adaptive glassmorphism
> - Periwinkle / blue-violet accent
> - Cool neutral backgrounds
> - Soft rounded geometry
>
> Typography
>
> - Inter hoặc Manrope
> - Tabular numbers cho tiền
> - Rõ ràng, ít kiểu chữ
>
> Navigation
>
> - Floating icon-only dock
> - Auto-hide on downward scroll
> - Spring-based active transition
>
> Motion
>
> - Subtle spring
> - Fade + translate
> - Responsive interactions
> - Respect reduced motion
>
> Surface
>
> - Three glass elevation levels
> - Opaque content surfaces
> - Restrained blur and shadows
>
> ## 10. Một quyết định kiến trúc nên làm ngay
>
> Vì ExMa có Light/Dark adaptive, tôi khuyên bạn xây dựng design tokens ngay từ đầu thay vì hardcode màu trực tiếp trong từng widget.
>
> Ví dụ:
>
> ```
> abstract class AppColors {
>   static const light = LightPalette();
>   static const dark = DarkPalette();
> }
>
> class LightPalette {
>   const LightPalette();
>
>   final background = const Color(0xFFF1F3F8);
>   final surface = const Color(0xFFFFFFFF);
>   final primary = const Color(0xFF6479B8);
> }
>
> class DarkPalette {
>   const DarkPalette();
>
>   final background = const Color(0xFF171B27);
>   final surface = const Color(0xFF272D40);
>   final primary = const Color(0xFF8499D2);
> }
> ```
>
> Đây chỉ là ví dụ khởi đầu. Trong implementation thực tế, tôi sẽ tổ chức thêm semantic tokens như `textPrimary`, `textSecondary`, `surfaceGlass`, `borderGlass`, `success`, `danger` và `shadow`.
>
> Như vậy, component không cần biết nó đang chạy Light hay Dark mode. Nó chỉ cần sử dụng đúng semantic token.
>
> Bước tiếp theo tôi muốn làm là xây dựng một Design System hoàn chỉnh cho ExMa trước khi đi sâu vào từng màn hình: color tokens, typography scale, spacing, elevation, glass surfaces, buttons, inputs, cards, navigation và animation specifications. Khi bạn có prototype, tôi cũng có thể rà soát tính nhất quán và usability của nó.

### Q4 → A4 (17:26, 10/11/2026)

**Q4:**

> Có một yếu tố tôi phân vân, đó là một số điểm nhỏ như cài đặt, tài khoản nên để ở góc phải là một button tròn, hay nên đưa vào một activity luôn, ví dụ Cá nhân, như vậy sẽ vừa đỡ nhớ những thao tác khác nhau để tìm một chức năng nào đó, chỉ cần tìm đúng Activity ở navigation Bar và trượt lên đến khi tìm thấy. Thanh ở trên tôi muốn để tên Activity ví dụ Hóa đơn, Cá nhân, Mọi người, cộng icon nhỏ, quan trọng như kính lúp cho chức năng tìm kiếm trong Activity tương ứng?

**A4:**

> Tôi khá đồng tình với hướng này. Thực chất, bạn đang hướng đến một nguyên tắc thiết kế rất đáng giá: tổ chức chức năng theo khu vực ngữ nghĩa (Activity-oriented navigation), thay vì đặt các chức năng rải rác theo vị trí tiện dụng.
>
> Tôi nghĩ ExMa nên đi theo hướng đó. Người dùng chỉ cần hiểu mỗi Activity phụ trách lĩnh vực nào, sau đó tìm chức năng bên trong khu vực tương ứng.
>
> ## 1. Đưa Settings và Account vào Activity Cá nhân
>
> Tôi nghiêng về phương án này hơn là đặt một nút avatar hoặc bánh răng ở góc phải mọi màn hình.
>
> Có hai lợi ích:
>
> - Tạo một nơi thống nhất để tìm các chức năng liên quan đến bản thân.
> - Giảm số lượng thành phần điều hướng cố định trên giao diện.
>
> Tuy nhiên, tôi sẽ chia Activity Cá nhân thành các nhóm chức năng:
>
> Tài khoản
>
> Thông tin cá nhân
>
> Bảo mật
>
> Tùy chỉnh
>
> Giao diện
>
> Adaptive
>
> Thông báo
>
> Ngôn ngữ
>
> Khác
>
> Trợ giúp
>
> Về ExMa
>
> Đây là một cấu trúc tham khảo, không nhất thiết phải có tất cả ngay trong phiên bản đầu tiên.
>
> Một điểm tôi muốn lưu ý: đừng biến Cá nhân thành một nơi chứa mọi chức năng không biết đặt ở đâu. Chẳng hạn, quản lý thành viên nhóm nên nằm trong Mọi người, không phải Cá nhân.
>
> ## 2. Top App Bar: tên Activity + action icons
>
> Tôi rất thích ý tưởng này.
>
> Thay vì một toolbar có nhiều nút chức năng chung chung, mỗi Activity có một App Bar mang ngữ cảnh riêng.
>
> Tôi đề xuất một số quy tắc:
>
> | Thành phần     | Quy tắc                               |
> | -------------- | ------------------------------------- |
> | Activity title | Luôn hiển thị                         |
> | Activity icon  | Có thể có, kích thước nhỏ             |
> | Search         | Chỉ xuất hiện khi có nội dung cần tìm |
> | Filter         | Chỉ xuất hiện khi có bộ lọc           |
> | Add/Create     | Xuất hiện khi đó là hành động chính   |
> | Overflow       | Dành cho các thao tác phụ ít dùng     |
>
> Đặc biệt, không nên ép tất cả Activity có cùng một bộ icon ở góc phải. Mỗi Activity nên có action riêng.
>
> ## 3. Một điểm tôi muốn bổ sung: Search nên theo ngữ cảnh
>
> Ví dụ khi đang ở Hóa đơn, tìm kiếm chỉ nên tìm hóa đơn, mã hóa đơn, người thanh toán hoặc nội dung liên quan.
>
> Khi ở Mọi người, tìm kiếm thành viên, nhóm hoặc người dùng.
>
> Khi ở Cá nhân, tìm kiếm các thiết lập.
>
> Như vậy, người dùng không cần chọn phạm vi tìm kiếm mỗi lần.
>
> Một lưu ý nhỏ: nếu số lượng thiết lập rất ít, không cần tạo search cho Cá nhân ngay từ đầu. Có thể bổ sung khi ứng dụng phát triển.
>
> ## 4. Tôi muốn làm rõ cấu trúc Navigation của ExMa
>
> Theo những gì bạn đang định hình, tôi nghĩ có thể chia thành bốn Activity:
>
> Tổng quan
>
> Balance, overview, recent activity
>
> Hóa đơn
>
> Bills, items, allocations
>
> Mọi người
>
> Friends, groups, participants
>
> Cá nhân
>
> Account, preferences, settings
>
> Tôi có một băn khoăn: Debts nên là Activity riêng hay nằm trong Hóa đơn?
>
> Tôi nghiêng về việc giữ Debts thành một khu vực riêng nếu ExMa coi quản lý công nợ là chức năng cốt lõi. Hóa đơn trả lời câu hỏi What happened?, còn Debts trả lời Who owes whom?.
>
> Khi đó bạn sẽ có năm tab, vẫn nằm trong giới hạn hợp lý của Bottom Navigation.
>
> ## 5. Một nguyên tắc kiến trúc UI đáng giữ
>
> Tôi muốn đề xuất bạn áp dụng quy tắc sau cho toàn bộ ExMa:
>
> - Bottom Navigation: Điều hướng giữa các miền chức năng.
> - Top App Bar: Định vị người dùng trong Activity và cung cấp hành động theo ngữ cảnh.
> - Content: Hiển thị dữ liệu và thao tác chính.
> - Bottom Sheet: Thao tác nhanh, lựa chọn hoặc chỉnh sửa ngắn.
> - Full-screen page: Quy trình nhiều bước hoặc nội dung phức tạp.
>
> Điều này sẽ giúp người dùng hình thành một mental model rất ổn định: muốn làm việc gì thì đến đúng khu vực, muốn thao tác gì thì nhìn lên App Bar hoặc trong nội dung.
>
> Tôi muốn hỏi thêm một điểm để chốt IA: Bạn muốn Mọi người là một Activity độc lập quản lý bạn bè và nhóm, hay muốn nó chỉ quản lý nhóm còn bạn bè được hiển thị bên trong từng nhóm? Hai cách này sẽ tạo ra cấu trúc điều hướng và phân cấp nội dung khá khác nhau.
