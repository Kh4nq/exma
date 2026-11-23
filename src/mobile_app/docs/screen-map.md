# FE1 screen map

Nguồn: docs/reports/template1/submission/report.md, Chương 5. Mã UI giữ theo Prototype; MR-01–MR-07 chỉ được ghi nhận để truy vết, không triển khai. Route chuẩn theo HD02, các biến thể UI dùng chung route màn gốc.

| UI | Use case | Mô tả từ tài liệu |
| --- | --- | --- |
| UI-01 | UC-01, UC-02, UC-03 | Người dùng đăng nhập bằng email và mã sáu số hoặc chọn dùng thử. Google và khôi phục mật khẩu thuộc phần mở rộng. |
| UI-02 | UC-02 | Người dùng tạo tài khoản để sử dụng nhóm và đồng bộ. Kho dùng thử vẫn giữ riêng trên thiết bị theo GT-04. |
| UI-03 | UC-03 | Email sai định dạng được đánh dấu tại ô nhập để người dùng sửa trước khi gửi. |
| UI-04 | UC-04, UC-05, UC-08 | Từ Trang chủ, người dùng mở nhóm hoặc xem các hóa đơn chung với một người quen. |
| UI-05 | UC-04 | Chủ hóa đơn nhập thông tin ban đầu. Trong MVP, người ứng mặc định là chủ; đổi người ứng được mô tả riêng tại MR-02. |
| UI-06 | UC-04 | Người lập chọn Cá nhân, Chia trực tiếp hoặc Nhóm. Hóa đơn tiếp tục ở trạng thái nháp cho tới khi xác nhận. |
| UI-07 | UC-04 | Người dùng sửa tên, số lượng và đơn giá. Hệ thống kiểm tra dữ liệu và tính lại thành tiền. |
| UI-08 | UC-04 | Người dùng cấp quyền camera hoặc thư viện để chọn ảnh. ML Kit nhận dạng ngay trên thiết bị. |
| UI-09 | UC-04 | Tổng nhận dạng lệch 30.000đ so với tổng in. Người dùng cần kiểm tra dòng Nước và sửa trước khi tiếp tục. |
| UI-10 | UC-04 | Sửa dòng Nước thành 3 × 20.000đ đưa thành tiền về 60.000đ. Các thay đổi được giữ trong bản nháp. |
| UI-11 | UC-04 | Chủ chọn một hoặc nhiều người hưởng cho từng dòng. Gợi ý lịch sử chỉ áp dụng sau khi chủ đồng ý. |
| UI-12 | UC-04 | Pizza 180.000đ chia cho ba người, mỗi người 60.000đ. Dòng chia có dư áp dụng thứ tự ID theo BR-02. |
| UI-13 | UC-04 | Chủ kiểm tra tổng và phần của từng người rồi chọn xác nhận. Hệ thống ghi hóa đơn cùng các nghĩa vụ phát sinh. |
| UI-14 | UC-11 | Thành viên chọn món trong hóa đơn chưa xác nhận. Phần tiền dự kiến thay đổi theo danh sách người hưởng được duyệt. |
| UI-15 | UC-11 | Đề nghị đã gửi được giữ ở trạng thái Chờ duyệt. Chủ hóa đơn cần duyệt trước khi dùng phần này để chốt. |
| UI-16 | UC-12 | Chủ hóa đơn kiểm tra phần Bình khai và tình trạng phản hồi của Chi. Quyền duyệt thuộc chủ hóa đơn. |
| UI-17 | UC-12 | Sau khi duyệt Bình, chủ tiếp tục chờ Chi hoặc tự gán đủ phần dùng. Hóa đơn chỉ được xác nhận khi các yêu cầu đã xử lý. |
| UI-18 | UC-08 | Người dùng mở nhóm hiện có hoặc chọn tạo nhóm mới. Các thao tác lưu trữ và bàn giao nằm trong MR-07. |
| UI-19 | UC-08 | Người dùng nhập tên, mô tả rồi xác nhận tạo nhóm. Khi lưu thành công, người tạo trở thành chủ nhóm. |
| UI-20 | UC-09 | Danh sách cho biết thành viên và chủ nhóm. Các thao tác gỡ, rời, bàn giao và lưu trữ được mô tả tại MR-07. |
| UI-21 | UC-09 | Chủ nhóm gửi lời mời qua email. Người nhận phản hồi tại UI-52; chấp nhận mới tạo tư cách thành viên. |
| UI-22 | UC-13 | An xem các khoản cần nhận và mở từng khoản để đối chiếu hóa đơn nguồn. Số dư giảm sau khi xác nhận thực nhận. |
| UI-23 | UC-14 | Hai hóa đơn có tổng 450.000đ được chọn làm nguồn. Hệ thống dùng phần hưởng và số dư còn lại để tính khoản cần chuyển. |
| UI-24 | UC-14 | Chủ nhóm Chi xem phương án hai nguồn với khoản Bình trả An 270.000đ trước khi phát hành. |
| UI-25 | UC-14 | Đợt đã phát hành giữ các nguồn đang sử dụng. Tiến độ 0/1 cho biết khoản chuyển vẫn chờ được hoàn tất. |
| UI-26 | UC-15 | Chủ tài khoản cập nhật thông tin nhận tiền. Bên trả liên quan được xem thông tin này qua UC-16. |
| UI-27 | UC-15 | Người dùng chọn ảnh QR từ thiết bị để bổ sung thông tin nhận tiền. Prototype sử dụng mã mẫu. |
| UI-28 | UC-15 | Chủ xem lại QR trước khi lưu. Ứng dụng chỉ chia sẻ ảnh trong phạm vi quyền của người trả liên quan. |
| UI-29 | UC-16 | Bình xem thông tin chuyển khoản của An để thực hiện thanh toán. Chỉ An được sửa thông tin nhận của mình. |
| UI-30 | UC-16, UC-17 | Sau khi chuyển tiền bên ngoài ExMa, Bình chọn báo đã chuyển để An kiểm tra. |
| UI-31 | UC-16 | Người trả mở mã QR và chuyển sang ngân hàng. Khi quay lại ExMa, khoản vẫn giữ trạng thái hiện tại cho tới bước báo chuyển và xác nhận. |
| UI-32 | UC-16 | Người dùng tiếp tục thanh toán trong ứng dụng ngân hàng rồi quay về ExMa để báo chuyển. |
| UI-33 | UC-17 | Khoản của Bình đang chờ An xác nhận nên số dư vẫn giữ nguyên. Rút báo chuyển là luồng mở rộng MR-05. |
| UI-34 | UC-18 | An kiểm tra tài khoản ngân hàng trước khi chọn đã nhận đủ hoặc chưa thấy tiền. |
| UI-35 | UC-18 | Chọn Cần đối chiếu giữ nguyên số dư và thông báo cho bên trả kiểm tra lại. Khi đã xác minh đủ, bên nhận tiếp tục xác nhận theo UC-18. |
| UI-36 | UC-06 | Người dùng tra cứu tên món có hoặc không dấu. Bộ lọc thời gian, nơi mua, phân loại và đơn giá nằm tại UI-44. |
| UI-37 | UC-06 | Chi tiết mặt hàng cho xem các lần mua, đơn vị, đơn giá và hóa đơn nguồn. Các lần mua khác đơn vị được trình bày riêng. |
| UI-38 | UC-05 | Người dùng lọc kho theo thời gian, nhóm hoặc người và trạng thái thanh toán. Trạng thái đã thanh toán dựa trên kết quả nhận đủ. |
| UI-39 | UC-07 | Chi tiêu của An gồm 90.000đ phần H01 và 60.000đ cà phê, tổng 150.000đ. Số này được tính theo phần sử dụng. |
| UI-40 | UC-19 | Thông báo dẫn tới yêu cầu hoặc khoản tiền liên quan. Đánh dấu đã đọc chỉ cập nhật trạng thái đọc; việc duyệt hoặc nhận tiền được thực hiện ở màn tương ứng. |
| UI-41 | UC-02/UC-03, bước xác minh. FR-002, FR-003 | Nhập mã email sáu số trước khi cấp phiên. |
| UI-42 | UC-10, bước gửi yêu cầu. FR-024 | Chủ hóa đơn gửi yêu cầu khai phần cho nháp H02. |
| UI-43 | UC-10, sau gửi. FR-024 | Nháp H02 đang chờ thành viên, chưa phát sinh nghĩa vụ. |
| UI-44 | UC-06, bước lọc. FR-019 | Bộ lọc mặt hàng theo thời gian, nơi mua, phân loại và đơn giá. |
| UI-45 | UC-06, sau lọc. FR-019 | Kết quả thỏa các điều kiện lọc mặt hàng. |
| UI-46 | UC-04, kết quả cá nhân. FR-006, FR-014 | Hóa đơn cá nhân đã xác nhận, chủ dùng hết và không phát sinh nợ. |
| UI-47 | UC-04, kết quả chia trực tiếp. FR-006, FR-014 | Chia trực tiếp hoàn tất với người liên quan, không cần nhóm. |
| UI-48 | UC-04, sau lưu. FR-006 | Danh sách sau khi lưu hóa đơn chia trực tiếp. |
| UI-49 | UC-18, kết quả nhận đủ. FR-037 | Đợt 1/1 hoàn tất, còn 0đ; về Trang chủ sau tất toán. |
| UI-50 | UC-18, tiến độ đợt. FR-037 | Đã nhận đủ một trong hai khoản; khoản còn lại vẫn mở. |
| UI-51 | UC-18, hoàn tất đợt. FR-037 | Hoàn tất các khoản trong đợt; phân biệt với nhận một phần tiền. |
| UI-52 | UC-09, phản hồi lời mời. FR-023 | Người nhận có thể chấp nhận hoặc từ chối lời mời. |
| UI-53 | UC-09, kết quả tham gia. FR-023 | Chấp nhận tạo tư cách thành viên nhóm. |
| UI-54 | UC-04, nhập tay. FR-007 | Nhập dòng hàng thủ công. |
| UI-55 | UC-04, sửa danh mục. FR-011 | Người lập kiểm tra và đổi phân loại dòng hàng. |
| UI-56 | UC-04, áp dụng gợi ý. FR-013 | Đề xuất An, Bình, Chi từ lịch sử chỉ áp dụng khi chủ chọn. |
| UI-57 | UC-01, vào kho khách. FR-001 | Trang chủ khách dùng dữ liệu trên thiết bị. |
| UI-58 | UC-01, hóa đơn khách. FR-001 | Tạo hóa đơn trong phạm vi khách. |
| UI-59 | UC-01, truy cập nhóm. FR-001 | Chức năng nhóm yêu cầu tài khoản. |
| UI-60 | UC-04, timeout. FR-043 | Kết quả chưa rõ phải kiểm tra trạng thái trước gửi lại. |
| UI-61 | UC-18, chưa ghi nhận. FR-039, FR-043 | Kiểm tra kết quả xác nhận trên máy chủ. |
| UI-62 | UC-18, sau kiểm tra. FR-039 | Tải lại kết quả trước gửi lại cùng giao dịch. |
| UI-63 | BR-02, ca đồng dư. FR-012 | Bình ứng tiền nhưng An có ID nhỏ nhất nhận đồng dư 1đ. |
| UI-64 | UC-18, dữ liệu sau tất toán. FR-037 | Cá nhân sau tất toán không còn khoản cần nhận 270.000đ. |
| UI-65 | UC-09, từ chối. FR-023 | Lời mời bị từ chối; người nhận chưa gia nhập nhóm. |
| UI-66 | UC-12, nhập lý do. FR-026 | Chủ nhập lý do và gửi yêu cầu chọn lại phần dùng. |
| UI-67 | UC-12, kết quả từ chối. FR-026 | Thành viên nhận yêu cầu chọn lại cùng lý do. |
| UI-68 | UC-20 bước 1. FR-045 | Mở bản nháp H05 trước khi bỏ. |
| UI-69 | UC-20 bước 2. FR-045 | Xác nhận bỏ nháp; chưa tác động công nợ và chi tiêu. |
| UI-70 | UC-20 bước 4. FR-045 | Thùng rác chỉ giữ bản nháp đã bỏ. |
| UI-71 | UC-20 bước 5. FR-045 | Khôi phục trở về chính bản nháp H05 để tiếp tục soạn. |
| UI-72 | UC-21 bước 2. FR-046 | Chủ hóa đơn nhập lý do hủy H01. |
| UI-73 | UC-21 bước 3. FR-046 | Xem trước Bình 180.000đ và Chi 90.000đ về 0đ. |
| UI-74 | UC-21 bước 5. FR-046 | Hóa đơn đã hủy giữ tổng gốc, lý do, người thao tác và thời điểm. |
| UI-75 | UC-21 hậu điều kiện. FR-046 | Kho vẫn mở được H01 đã hủy với nghĩa vụ 0đ. |
| UI-76 | UC-21 hậu điều kiện. FR-046 | Cá nhân sau hủy có Cần nhận 0đ và chi tiêu tháng 60.000đ. |
| UI-77 | UC-21 hậu điều kiện. FR-046 | Chi tiêu giữ Cà phê 60.000đ, loại phần tự dùng H01 90.000đ. |
| UI-78 | UC-21 nhánh 2a. FR-047 | H01 đã có đợt hiệu lực phải kiểm tra đợt trước. |
| UI-79 | UC-21 nhánh 2a. FR-047 | Chặn hủy nguồn trong đợt; giữ nghĩa vụ và mở đợt tất toán. |
| UI-80 | UC-21 nhánh 2b. FR-047 | Có báo chuyển đang chờ thì đối chiếu trước, chưa hủy H01. |
| UI-81 | UC-MR01 · mở rộng. MR-01 | Hủy sau nhận đủ cần xem trước hoàn An trả Bình 180.000đ, trả Chi 90.000đ. |
| UI-82 | UC-MR01 · mở rộng. MR-01 | Đã hủy và chờ hoàn; giữ lịch sử thực nhận ban đầu. |
