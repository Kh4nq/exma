# FE1/FE2/FE6 — Bản đồ 82 màn hình

Đối chiếu ngày 2026-11-24 với [HD02](../../../docs/tasks/HD02.md), [báo cáo Prototype Chương 5](../../../docs/reports/template1/submission/report.md) và mã nguồn hiện có. Đây là bản đồ triển khai, không phải báo cáo RP1.

Quy ước: cột Route ghi đường dẫn chuẩn HD02 hoặc route cha cho hộp thoại/state. Route dự kiến không đồng nghĩa đã đăng ký trong GoRouter. `/bills/:id/edit` là route bổ sung trong code, không nằm trong danh sách HD02. UI-09 dùng state của route OCR; UI-10 là MaterialPageRoute bên trong luồng đó.

“Đã cài đặt (FE2)” chỉ xác nhận giao diện/logic đã có và kiểm thử qua repository mock. `main.dart` vẫn inject dữ liệu demo; API tài khoản, SQLite khách, phiên đăng nhập thật và AI4/AI5 thật chưa được kiểm chứng. “Khung mock (FE6)” không hàm ý đã có OCR ML Kit. Màn dùng chung thành phần với FE2 nhưng thiếu hành động UC-20/21 vẫn được ghi backlog FE8.

Trang chủ UI-04 và UI-57 được ghi đúng chủ sở hữu DP1/DP4 theo HD02, dù router demo có `/home` redirect. Thành phần mở rộng trong màn MVP được ghi riêng trong trạng thái; cả UI-81/UI-82 thuộc MR-01.

| UI | Use case | Route (HD02) | Phạm vi / Trạng thái hiện tại | Mô tả từ tài liệu |
| --- | --- | --- | --- | --- |
| UI-01 | UC-01, UC-02, UC-03 | `/login` | MVP — Backlog (DP3) — Google SSO/khôi phục mật khẩu: Ngoài MVP (MR-06). | Người dùng đăng nhập bằng email và mã sáu số hoặc chọn dùng thử. Google và khôi phục mật khẩu thuộc phần mở rộng. |
| UI-02 | UC-02 | `/register` | MVP — Backlog (DP3) | Người dùng tạo tài khoản để sử dụng nhóm và đồng bộ. Kho dùng thử vẫn giữ riêng trên thiết bị theo GT-04. |
| UI-03 | UC-03 | `/login` | MVP — Backlog (DP3) | Email sai định dạng được đánh dấu tại ô nhập để người dùng sửa trước khi gửi. |
| UI-04 | UC-04, UC-05, UC-08 | `/home` | MVP — Backlog (DP1) — Code chỉ redirect `/home` → `/bills`; chưa có trang chủ với điểm vào nhóm/người. | Từ Trang chủ, người dùng mở nhóm hoặc xem các hóa đơn chung với một người quen. |
| UI-05 | UC-04 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Người ứng khóa theo chủ; đổi người ứng: Ngoài MVP (MR-02). | Chủ hóa đơn nhập thông tin ban đầu. Trong MVP, người ứng mặc định là chủ; đổi người ứng được mô tả riêng tại MR-02. |
| UI-06 | UC-04 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Guard chặn Khách chọn Nhóm nằm trong form, không phải màn đăng nhập riêng. | Người lập chọn Cá nhân, Chia trực tiếp hoặc Nhóm. Hóa đơn tiếp tục ở trạng thái nháp cho tới khi xác nhận. |
| UI-07 | UC-04 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Hộp thoại BillItemDialog; không có route riêng. | Người dùng sửa tên, số lượng và đơn giá. Hệ thống kiểm tra dữ liệu và tính lại thành tiền. |
| UI-08 | UC-04 | `/bills/:id/ocr` | MVP — Khung mock (FE6) — ImagePicker có adapter; nhận dạng dùng fixture, chưa có ML Kit thật. | Người dùng cấp quyền camera hoặc thư viện để chọn ảnh. ML Kit nhận dạng ngay trên thiết bị. |
| UI-09 | UC-04 | `/bills/:id/ocr` | MVP — Khung mock (FE6) — Rà soát và banner nằm trong route OCR; dữ liệu tách khỏi nháp. | Tổng nhận dạng lệch 30.000đ so với tổng in. Người dùng cần kiểm tra dòng Nước và sửa trước khi tiếp tục. |
| UI-10 | UC-04 | `/bills/:id/ocr` | MVP — Khung mock (FE6) — Màn sửa dòng mở bằng MaterialPageRoute, không có URL riêng. | Sửa dòng Nước thành 3 × 20.000đ đưa thành tiền về 60.000đ. Các thay đổi được giữ trong bản nháp. |
| UI-11 | UC-04 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Chọn người trong BillItemDialog; dữ liệu người/nhóm được inject. | Chủ chọn một hoặc nhiều người hưởng cho từng dòng. Gợi ý lịch sử chỉ áp dụng sau khi chủ đồng ý. |
| UI-12 | UC-04 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Phần chia tính bằng splitAmountVnd và ExactQuantity của FE1. | Pizza 180.000đ chia cho ba người, mỗi người 60.000đ. Dòng chia có dư áp dụng thứ tự ID theo BR-02. |
| UI-13 | UC-04 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) | Chủ kiểm tra tổng và phần của từng người rồi chọn xác nhận. Hệ thống ghi hóa đơn cùng các nghĩa vụ phát sinh. |
| UI-14 | UC-11 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Thành viên chọn món trong hóa đơn chưa xác nhận. Phần tiền dự kiến thay đổi theo danh sách người hưởng được duyệt. |
| UI-15 | UC-11 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Đề nghị đã gửi được giữ ở trạng thái Chờ duyệt. Chủ hóa đơn cần duyệt trước khi dùng phần này để chốt. |
| UI-16 | UC-12 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Chủ hóa đơn kiểm tra phần Bình khai và tình trạng phản hồi của Chi. Quyền duyệt thuộc chủ hóa đơn. |
| UI-17 | UC-12 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Sau khi duyệt Bình, chủ tiếp tục chờ Chi hoặc tự gán đủ phần dùng. Hóa đơn chỉ được xác nhận khi các yêu cầu đã xử lý. |
| UI-18 | UC-08 | `/groups` | MVP — Backlog (FE3) — Rời/gỡ/bàn giao/lưu trữ nhóm: Ngoài MVP (MR-07). | Người dùng mở nhóm hiện có hoặc chọn tạo nhóm mới. Các thao tác lưu trữ và bàn giao nằm trong MR-07. |
| UI-19 | UC-08 | `/groups/new` | MVP — Backlog (FE3) | Người dùng nhập tên, mô tả rồi xác nhận tạo nhóm. Khi lưu thành công, người tạo trở thành chủ nhóm. |
| UI-20 | UC-09 | `/groups/:id` | MVP — Backlog (FE3) — Rời/gỡ/bàn giao/lưu trữ nhóm: Ngoài MVP (MR-07). | Danh sách cho biết thành viên và chủ nhóm. Các thao tác gỡ, rời, bàn giao và lưu trữ được mô tả tại MR-07. |
| UI-21 | UC-09 | `/groups/:id` | MVP — Backlog (FE3) | Chủ nhóm gửi lời mời qua email. Người nhận phản hồi tại UI-52; chấp nhận mới tạo tư cách thành viên. |
| UI-22 | UC-13 | `/debts` | MVP — Backlog (FE4) | An xem các khoản cần nhận và mở từng khoản để đối chiếu hóa đơn nguồn. Số dư giảm sau khi xác nhận thực nhận. |
| UI-23 | UC-14 | `/settlements/new` | MVP — Backlog (FE4) | Hai hóa đơn có tổng 450.000đ được chọn làm nguồn. Hệ thống dùng phần hưởng và số dư còn lại để tính khoản cần chuyển. |
| UI-24 | UC-14 | `/settlements/new` | MVP — Backlog (FE4) | Chủ nhóm Chi xem phương án hai nguồn với khoản Bình trả An 270.000đ trước khi phát hành. |
| UI-25 | UC-14 | `/settlements/:id` | MVP — Backlog (FE4) | Đợt đã phát hành giữ các nguồn đang sử dụng. Tiến độ 0/1 cho biết khoản chuyển vẫn chờ được hoàn tất. |
| UI-26 | UC-15 | `/payment-profile` | MVP — Backlog (FE5) | Chủ tài khoản cập nhật thông tin nhận tiền. Bên trả liên quan được xem thông tin này qua UC-16. |
| UI-27 | UC-15 | `/payment-profile` | MVP — Backlog (FE5) | Người dùng chọn ảnh QR từ thiết bị để bổ sung thông tin nhận tiền. Prototype sử dụng mã mẫu. |
| UI-28 | UC-15 | `/payment-profile` | MVP — Backlog (FE5) | Chủ xem lại QR trước khi lưu. Ứng dụng chỉ chia sẻ ảnh trong phạm vi quyền của người trả liên quan. |
| UI-29 | UC-16 | `/transfers/:id` | MVP — Backlog (FE5) | Bình xem thông tin chuyển khoản của An để thực hiện thanh toán. Chỉ An được sửa thông tin nhận của mình. |
| UI-30 | UC-16, UC-17 | `/transfers/:id` | MVP — Backlog (FE5) | Sau khi chuyển tiền bên ngoài ExMa, Bình chọn báo đã chuyển để An kiểm tra. |
| UI-31 | UC-16 | `/transfers/:id/qr` | MVP — Backlog (FE5) | Người trả mở mã QR và chuyển sang ngân hàng. Khi quay lại ExMa, khoản vẫn giữ trạng thái hiện tại cho tới bước báo chuyển và xác nhận. |
| UI-32 | UC-16 | `/transfers/:id/qr` → ứng dụng ngân hàng ngoài ExMa | MVP — Backlog (FE5) | Người dùng tiếp tục thanh toán trong ứng dụng ngân hàng rồi quay về ExMa để báo chuyển. |
| UI-33 | UC-17 | `/transfers/:id` | MVP — Backlog (FE5) — Rút báo chuyển: Ngoài MVP (MR-05). | Khoản của Bình đang chờ An xác nhận nên số dư vẫn giữ nguyên. Rút báo chuyển là luồng mở rộng MR-05. |
| UI-34 | UC-18 | `/transfers/:id` | MVP — Backlog (FE5) | An kiểm tra tài khoản ngân hàng trước khi chọn đã nhận đủ hoặc chưa thấy tiền. |
| UI-35 | UC-18 | `/transfers/:id` | MVP — Backlog (FE5) | Chọn Cần đối chiếu giữ nguyên số dư và thông báo cho bên trả kiểm tra lại. Khi đã xác minh đủ, bên nhận tiếp tục xác nhận theo UC-18. |
| UI-36 | UC-06 | `/search` | MVP — Backlog (FE7) | Người dùng tra cứu tên món có hoặc không dấu. Bộ lọc thời gian, nơi mua, phân loại và đơn giá nằm tại UI-44. |
| UI-37 | UC-06 | `/search/history` | MVP — Backlog (FE7) | Chi tiết mặt hàng cho xem các lần mua, đơn vị, đơn giá và hóa đơn nguồn. Các lần mua khác đơn vị được trình bày riêng. |
| UI-38 | UC-05 | `/bills` | MVP — Đã cài đặt (FE2) — BillFilterDialog trên kho; không có route bộ lọc riêng. | Người dùng lọc kho theo thời gian, nhóm hoặc người và trạng thái thanh toán. Trạng thái đã thanh toán dựa trên kết quả nhận đủ. |
| UI-39 | UC-07 | `/stats` | MVP — Backlog (FE7) | Chi tiêu của An gồm 90.000đ phần H01 và 60.000đ cà phê, tổng 150.000đ. Số này được tính theo phần sử dụng. |
| UI-40 | UC-19 | `/notifications` | MVP — Backlog (DP5) | Thông báo dẫn tới yêu cầu hoặc khoản tiền liên quan. Đánh dấu đã đọc chỉ cập nhật trạng thái đọc; việc duyệt hoặc nhận tiền được thực hiện ở màn tương ứng. |
| UI-41 | UC-02/UC-03, bước xác minh. FR-002, FR-003 | `/verify-otp` | MVP — Backlog (DP3) | Nhập mã email sáu số trước khi cấp phiên. |
| UI-42 | UC-10, bước gửi yêu cầu. FR-024 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Chủ hóa đơn gửi yêu cầu khai phần cho nháp H02. |
| UI-43 | UC-10, sau gửi. FR-024 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Nháp H02 đang chờ thành viên, chưa phát sinh nghĩa vụ. |
| UI-44 | UC-06, bước lọc. FR-019 | `/search` | MVP — Backlog (FE7) | Bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và đơn giá. |
| UI-45 | UC-06, sau lọc. FR-019 | `/search` | MVP — Backlog (FE7) | Kết quả thỏa các điều kiện lọc mặt hàng. |
| UI-46 | UC-04, kết quả cá nhân. FR-006, FR-014 | `/bills/:id` | MVP — Đã cài đặt (FE2) — BillDetailScreen; kết quả qua repository mock. | Hóa đơn cá nhân đã xác nhận, chủ dùng hết và không phát sinh nợ. |
| UI-47 | UC-04, kết quả chia trực tiếp. FR-006, FR-014 | `/bills/:id` | MVP — Đã cài đặt (FE2) — BillDetailScreen; kết quả qua repository mock. | Chia trực tiếp hoàn tất với người liên quan, không cần nhóm. |
| UI-48 | UC-04, sau lưu. FR-006 | `/bills` | MVP — Đã cài đặt (FE2) — BillVaultScreen; dữ liệu demo, chưa có API/SQLite thật. | Danh sách sau khi lưu hóa đơn chia trực tiếp. |
| UI-49 | UC-18, kết quả nhận đủ. FR-037 | `/settlements/:id` → `/home` | MVP — Backlog (FE5) | Đợt 1/1 hoàn tất, còn 0đ; về Trang chủ sau tất toán. |
| UI-50 | UC-18, tiến độ đợt. FR-037 | `/settlements/:id` | MVP — Backlog (FE5) | Đã nhận đủ một trong hai khoản; khoản còn lại vẫn mở. |
| UI-51 | UC-18, hoàn tất đợt. FR-037 | `/settlements/:id` | MVP — Backlog (FE5) | Hoàn tất các khoản trong đợt; phân biệt với nhận một phần tiền. |
| UI-52 | UC-09, phản hồi lời mời. FR-023 | `/notifications` → `/groups/:id` | MVP — Backlog (FE3) | Người nhận có thể chấp nhận hoặc từ chối lời mời. |
| UI-53 | UC-09, kết quả tham gia. FR-023 | `/groups/:id` | MVP — Backlog (FE3) | Chấp nhận tạo tư cách thành viên nhóm. |
| UI-54 | UC-04, nhập tay. FR-007 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) | Nhập dòng hàng thủ công. |
| UI-55 | UC-04, sửa danh mục. FR-011 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Đổi tay có sẵn; phân loại từ khóa thật chờ AI4. | Người lập kiểm tra và đổi phân loại dòng hàng. |
| UI-56 | UC-04, áp dụng gợi ý. FR-013 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Nút Dùng gợi ý có sẵn và đã test; mặc định stub trả null, lịch sử thật chờ AI5. | Đề xuất An, Bình, Chi từ lịch sử chỉ áp dụng khi chủ chọn. |
| UI-57 | UC-01, vào kho khách. FR-001 | `/guest-home` | MVP — Backlog (DP4) — Chưa có route/trang chủ khách hoặc repository SQLite DP4. | Trang chủ khách dùng dữ liệu trên thiết bị. |
| UI-58 | UC-01, hóa đơn khách. FR-001 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Dùng chung form FE2 với SessionState guest inject; lưu bền SQLite và luồng vào Khách còn chờ DP4/DP3. | Tạo hóa đơn trong phạm vi khách. |
| UI-59 | UC-01, truy cập nhóm. FR-001 | `/guest-require-login` | MVP — Backlog (DP3) — FE2 đã chặn chọn Nhóm trong UI-06; màn và route yêu cầu đăng nhập riêng chưa có. | Chức năng nhóm yêu cầu tài khoản. |
| UI-60 | UC-04, timeout. FR-043 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — State UI-60 nằm trong BillEditorScreen; giữ key khi kiểm tra/thử lại, không có route timeout riêng. | Kết quả chưa rõ phải kiểm tra trạng thái trước gửi lại. |
| UI-61 | UC-18, chưa ghi nhận. FR-039, FR-043 | `/transfers/:id` | MVP — Backlog (FE5) | Kiểm tra kết quả xác nhận trên máy chủ. |
| UI-62 | UC-18, sau kiểm tra. FR-039 | `/transfers/:id` | MVP — Backlog (FE5) | Tải lại kết quả trước gửi lại cùng giao dịch. |
| UI-63 | BR-02, ca đồng dư. FR-012 | `/bills/new`; sửa nháp: `/bills/:id` → route bổ sung `/bills/:id/edit` | MVP — Đã cài đặt (FE2) — Chia dư theo ID; người ứng khóa theo phiên chủ, không có chức năng đổi người ứng MR-02. | Bình ứng tiền nhưng An có ID nhỏ nhất nhận đồng dư 1đ. |
| UI-64 | UC-18, dữ liệu sau tất toán. FR-037 | `/profile` | MVP — Backlog (FE5) | Cá nhân sau tất toán không còn khoản cần nhận 270.000đ. |
| UI-65 | UC-09, từ chối. FR-023 | `/groups/:id` | MVP — Backlog (FE3) | Lời mời bị từ chối; người nhận chưa gia nhập nhóm. |
| UI-66 | UC-12, nhập lý do. FR-026 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Chủ nhập lý do và gửi yêu cầu chọn lại phần dùng. |
| UI-67 | UC-12, kết quả từ chối. FR-026 | `/bills/:id/claims`; thành viên: `/claims/:requestId` | MVP — Backlog (FE3) | Thành viên nhận yêu cầu chọn lại cùng lý do. |
| UI-68 | UC-20 bước 1. FR-045 | `/bills/:id` | MVP — Đã cài đặt (FE8) — Nút Bỏ vào thùng rác và hộp thoại xác nhận trên BillDetailScreen (mock/remote; SQLite khách chờ DP4, API chờ BE3). | Mở bản nháp H05 trước khi bỏ. |
| UI-69 | UC-20 bước 2. FR-045 | `/bills/:id` (hộp thoại bỏ nháp) | MVP — Đã cài đặt (FE8) — Xác nhận bỏ nháp và xử lý timeout idempotent trong BillDetailScreen. | Xác nhận bỏ nháp; chưa tác động công nợ và chi tiêu. |
| UI-70 | UC-20 bước 4. FR-045 | `/bills/trash` | MVP — Đã cài đặt (FE8) — BillTrashScreen hiển thị danh sách view=TRASH, hỗ trợ loading/empty/error/offline. | Thùng rác chỉ giữ bản nháp đã bỏ. |
| UI-71 | UC-20 bước 5. FR-045 | `/bills/:id` | MVP — Đã cài đặt (FE8) — Khôi phục từ thùng rác hoặc chi tiết nháp, giữ nguyên ID và các món. | Khôi phục trở về chính bản nháp H05 để tiếp tục soạn. |
| UI-72 | UC-21 bước 2. FR-046 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — BillCancelScreen kiểm tra bắt buộc nhập lý do hủy và giữ key khi timeout. | Chủ hóa đơn nhập lý do hủy H01. |
| UI-73 | UC-21 bước 3. FR-046 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Hiển thị giảm chi tiêu thống kê và từng nghĩa vụ chuyển 0đ. | Xem trước Bình 180.000đ và Chi 90.000đ về 0đ. |
| UI-74 | UC-21 bước 5. FR-046 | `/bills/:id` | MVP — Đã cài đặt (FE8) — BillDetailScreen hiển thị thông tin hủy (lý do, người hủy, thời điểm), giữ tổng gốc và nghĩa vụ VOIDED. | Hóa đơn đã hủy giữ tổng gốc, lý do, người thao tác và thời điểm. |
| UI-75 | UC-21 hậu điều kiện. FR-046 | `/bills` | MVP — Đã cài đặt (FE8) — Kho vẫn mở được hóa đơn đã hủy với nghĩa vụ VOIDED 0đ (chờ BE3/BE4 tích hợp thật). | Kho vẫn mở được H01 đã hủy với nghĩa vụ 0đ. |
| UI-76 | UC-21 hậu điều kiện. FR-046 | `/profile` | MVP — Backlog (FE8/FE4/FE7) — Hậu điều kiện UC-21 phụ thuộc màn công nợ FE4 và thống kê FE7. | Cá nhân sau hủy có Cần nhận 0đ và chi tiêu tháng 60.000đ. |
| UI-77 | UC-21 hậu điều kiện. FR-046 | `/stats` | MVP — Backlog (FE7) — Thống kê sau hủy chờ FE7 và BE6. | Chi tiêu giữ Cà phê 60.000đ, loại phần tự dùng H01 90.000đ. |
| UI-78 | UC-21 nhánh 2a. FR-047 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Hiển thị màn chặn `BILL_LOCKED_IN_SETTLEMENT` và liên kết mở đợt tất toán. | H01 đã có đợt hiệu lực phải kiểm tra đợt trước. |
| UI-79 | UC-21 nhánh 2a. FR-047 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Chặn hủy nguồn trong đợt; điều hướng `/settlements/:id` (đích chờ FE4). | Chặn hủy nguồn trong đợt; giữ nghĩa vụ và mở đợt tất toán. |
| UI-80 | UC-21 nhánh 2b. FR-047 | `/bills/:id/cancel` | MVP — Đã cài đặt (FE8) — Hiển thị màn chặn `BILL_HAS_PENDING_TRANSFER` và liên kết `/transfers/:id` (đích chờ FE5); nhánh 2c `BILL_HAS_CONFIRMED_RECEIPT` chặn không mở MR-01. | Có báo chuyển đang chờ thì đối chiếu trước, chưa hủy H01. |
| UI-81 | UC-MR01 · mở rộng. MR-01 | — (HD02 không có route hoàn tiền) | Ngoài MVP (MR-01) — Không cài đặt xem trước hoàn tiền sau thực nhận. | Hủy sau nhận đủ cần xem trước hoàn An trả Bình 180.000đ, trả Chi 90.000đ. |
| UI-82 | UC-MR01 · mở rộng. MR-01 | — (HD02 không có route hoàn tiền) | Ngoài MVP (MR-01) — Không cài đặt hủy có hoàn hoặc trạng thái chờ hoàn. | Đã hủy và chờ hoàn; giữ lịch sử thực nhận ban đầu. |

Tổng số: 82 UI, không thiếu hoặc trùng mã.

Đối chiếu code: [router](../lib/app/router.dart), [demo bootstrap](../lib/main.dart), [kho/bộ lọc](../lib/features/bills/presentation/bill_vault_screen.dart), [form/timeout](../lib/features/bills/presentation/bill_editor_screen.dart), [món/phân loại/người hưởng](../lib/features/bills/presentation/bill_item_dialog.dart), [chi tiết](../lib/features/bills/presentation/bill_detail_screen.dart), [OCR](../lib/features/ocr/presentation/ocr_scan_screen.dart).
