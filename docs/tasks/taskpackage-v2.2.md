# ExMa · Task package v2.2 — Kế hoạch triển khai phần còn lại của Sprint 4

> **Bản giao việc ngày 26/12/2026.** Đối chiếu `main@286d1dc`, [#46](https://github.com/Kh4nq/exma/pull/46) ở `ec4105f` và [#47](https://github.com/Kh4nq/exma/pull/47) ở `eb74bf8`. Hai PR còn mở tại thời điểm rà soát. Khi có commit mới, kiểm tra lại từng phát hiện trước khi sửa.

**Mục tiêu** — Người dùng ghi đúng khoản chi, xem được vì sao mình nợ một người và thanh toán từng phần mà không mất hoặc nhân đôi dữ liệu.

**Kiến trúc** — Flutter dùng repository chung cho màn nhanh và màn chi tiết. FastAPI và PostgreSQL 16 quyết định số dư, quyền và trạng thái giao dịch. Khách dùng SQLite riêng. OCR và gợi ý chỉ điền trước dữ liệu để người dùng duyệt.

**Công nghệ** — Flutter/Dart, Riverpod, Dio, SQLite, FastAPI, SQLAlchemy, Alembic, PostgreSQL 16, GitHub Actions. Kế thừa hợp đồng hiện có trên main. Có thể đối chiếu bản lưu `taskpackage-v2.1.md` mục 2 và 5.1. Bản này thay lịch, phân công và cách nghiệm thu cũ. Các API mới dưới đây là đề xuất triển khai, chưa có trên main.

## 1. Việc cần bắt đầu ngay

| Người | Làm ngay, có thể chạy song song | Bàn giao tiếp theo | Người review |
|---|---|---|---|
| Huy · 24120063 | DP-SYS2 sửa #46, tạo bản thử trên staging | DP15A phiên đăng nhập → DP15B push → DP15C đồng bộ khách → DP16 phát hành | Trường kiểm tra DB và cloud, Quân kiểm tra mobile |
| Quân · 24120219 | FE13 + BE-Q1 sửa #47, chuẩn bị test FE14A độc lập | FE14A ghi nhanh → FE14B chỉnh món → DP-Q1 sổ nợ → FE15A/B thanh toán và duyệt → FE16 | Khang kiểm tra UI, Trường kiểm tra số tiền |
| Trường · 24120234 | BE14-R bảo toàn nháp, chốt ví dụ dữ liệu BE17 với Quân | BE17 chi tiết cặp → BE-Q2 duyệt hàng loạt → BE16 đối soát và khôi phục | Quân kiểm tra API, Huy kiểm tra vận hành |
| Khang · 24120189 | AI13 chốt dữ liệu OCR với Quân, kiểm tra parser AI12 | FE-K1 nhóm và mã mời → AI14 đo thực tế | Quân kiểm tra luồng, Trường kiểm tra tích hợp |

**Mốc cũ 27/12/2026** — Đề xuất dùng để kiểm tra tiến độ và quyết định phạm vi demo. Chưa có căn cứ cam kết toàn bộ gói còn lại kịp phát hành ngày đó. Nếu lịch nộp cố định, demo bản ổn định đã kiểm chứng, liệt kê riêng các luồng chưa đạt. Không đổi ngày nộp thay nhóm.

| Mốc | Điều kiện qua mốc | Nếu chưa đạt |
|---|---|---|
| M0 · Khóa lỗi nền | #46 → #47 đã ghép và test QR cả hai backend. BE14-R giữ được tiền khi sửa nháp | Tách PR độc lập từ main. Chặn phát hành bản có lỗi mất dữ liệu |
| M1 · Ghi và xem lại | FE14A/B + AI13 + FE-K1 + BE17 + DP15A qua kiểm thử tích hợp | Ưu tiên nhập tay → chốt → xem lại. Không bật nút dẫn đến màn tạm |
| M2 · Thanh toán | DP-Q1 + FE15A/B + BE-Q2 + DP15B/C đạt thử nghiệm hai tài khoản | Chặn đường ghi tiền nếu có sai lệch. Giữ cách tất toán cũ đang hoạt động |
| M3 · Nghiệm thu | BE16 + AI14 + FE16 + DP16 có bằng chứng cùng phiên bản | Ghi rõ hạng mục chưa kiểm chứng và người phụ trách. Chưa gắn tag chính thức |

M0–M3 là mốc nghiệm thu. Chỉ chờ phụ thuộc trực tiếp của từng PR. Có thể tách phần đọc sổ nợ ngay khi BE17 chốt mẫu JSON. Nếu cần giảm tải, dời liên kết VietQR, nhân bản và tinh chỉnh giao diện phụ sang sau demo, vẫn giữ trong danh sách việc.

## 2. Quy tắc chung và hiện trạng

**Ưu tiên** — P0 chặn tích hợp luồng liên quan, P1 cần xử lý trước phát hành, P2 cần thống nhất trước khi đóng QA. Ngoài phạm vi gồm tài khoản ảo trên server, chỉnh trực tiếp hóa đơn đã chốt, SSO, đổi phiên bản PostgreSQL, thêm hàng đợi phân tán và tự động phát hành lên Play Store.

- `B/` là [src/backend](../../src/backend/), `M/` là [src/mobile_app](../../src/mobile_app/). Đường API bên dưới có tiền tố `/api/v1`. Trường giữ quyền điều phối Alembic, chỉ thêm revision khi thật sự cần.
- Huy giữ `M/lib/app/router.dart`. Quân được thay riêng hai placeholder và import tương ứng trong FE14A và DP-Q1, Huy review trước merge. Huy giữ route khách và xử lý mở app từ thông báo. Khang giữ màn nhóm, Quân giữ `bill_claims_screen.dart`. Tách test theo tính năng.
- Tiền dùng số nguyên VND, DB dùng BIGINT. Phân bổ phần dư lớn nhất, hòa thì xếp ID theo ASCII tăng dần. Giữ ngoại tệ hiện có, quy đổi một lần. Không sửa trực tiếp hóa đơn đã chốt.
- Mỗi gói tạo nhánh riêng theo quy ước repo. Viết test tái hiện trước, chạy để thấy đúng nguyên nhân, sửa tối thiểu, chạy lại test đích và bộ chung ở mục 6. Commit từng phần đã kiểm chứng. Gửi PR kèm SHA, lệnh, kết quả và phần còn thiếu. Tách tiếp nếu nhánh vượt 4 ngày.
- Giữ test quyền truy cập, trạng thái và số tiền khi thay UI. Không hạ ngưỡng hay bỏ test để CI xanh. Không đưa khóa, token, ảnh QR cá nhân hoặc dữ liệu máy thật vào repo hay log.

### Các phần đã merge cần giữ và kiểm tra lại

| Nguồn | Đã có trên main | Phạm vi kiểm tra lại |
|---|---|---|
| #37, #39, #40 · AI11/AI12 | Gợi ý từ cache và parser tiếng Việt | FE14A/B + AI14 kiểm tra tên trùng, chiều vay, cache lạnh và thay tài khoản |
| #38, #45 · DP13/DP14 | Shell, Home, sổ khách SQLite, hai route chờ màn thật | FE14A + DP-Q1 thay màn tạm. DP15C bảo toàn dữ liệu khách |
| #41, #42 · BE-K1, BE13, BE14, BE15, BE16, BE-SYS1 | Phân bổ, auth, email, push nền, trả một phần, seed và restore | BE14-R, BE17, BE16, DP15. Cần chứng cứ gửi thật, khôi phục thật |
| #43 · Cache | Chống phản hồi cũ và thu hồi cache hóa đơn nhóm | FE16 thử đổi tài khoản, 403/404, phản hồi về sai thứ tự |
| #44 · BE-K2 | Mã mời và nhắc nợ | FE-K1, FE15A, DP15B dùng API hiện hữu, thử gửi lại và mở đúng màn |

### Năm tình huống có thể làm sai dữ liệu

| Tình huống | Kết quả bắt buộc | Gói giữ test |
|---|---|---|
| Chỉ đổi tên nháp trên app cũ | Giữ giảm giá và phí. Gửi số 0 rõ ràng mới xóa | BE14-R |
| Nhập “mượn Bình 200k” | Không đảo chiều, không tự gán Bình hưởng một phần | FE14A |
| Mất phản hồi sau khi tạo nháp | Chỉ một hóa đơn, tiếp tục đúng bước chốt | FE14A |
| Người ứng không ăn hoặc nhiều lần trả đang chờ | Đủ hóa đơn và đủ giao dịch, số khả dụng chính xác | BE17 + DP-Q1 |
| Hai máy xác nhận cùng lúc hoặc refresh đồng thời | Chỉ trừ một lần, không lặp thao tác sau khi đổi tài khoản | BE16 + DP15A |

## 3. M0 · Sửa phần đã làm

### DP-SYS2 · Huy · #46

CI riêng đã qua 181 test backend. Job deploy bị bỏ qua trên PR. Kết quả này chưa chứng minh deploy, cron, S3 hoặc APK thật đã chạy.

- [ ] **P0 · Kết nối DB.** Đã tái hiện `invalid connection option "pgbouncer"` với `?pgbouncer=true`. Trong `B/app/{config,database}.py` giữ tín hiệu nhận diện pooler trước khi loại tham số riêng khỏi URL gửi cho psycopg2 và `B/alembic/env.py`. Giữ tham số SSL và thông tin đăng nhập đã mã hóa URL. Kiểm tra DSN thật bằng `make_dsn`, migrate DB thử, chạy hai transaction qua pooler. Nếu SET lỗi, không để kết nối trong transaction lỗi. Kiểm tra timeout có hiệu lực ở transaction kế tiếp.
- [ ] **P0 · Ký APK.** Trong `.github/workflows/release-apk.yml` và `M/android/app/build.gradle.kts`, tag v* phải dừng trước publish nếu thiếu secret, sai đường dẫn, alias hoặc mật khẩu. Bản thử ký debug chỉ dùng nội bộ. Kiểm tra chứng thư APK và cài đè hai bản ký cùng khóa trên Android, giữ dữ liệu.
- [ ] **P1 · Xóa QR.** `B/app/core/qr_storage.py` đang chỉ ghi log cho lỗi DELETE, `B/app/features/notifications/service.py` còn nuốt AppError. Thử timeout, 403, 500 → trả 503 và giữ khóa để thử lại. 404 coi như đã xóa. Phân biệt HEAD lỗi với ảnh không tồn tại. Khi thay PNG bằng JPEG, kiểm tra lỗi dọn ảnh cũ và tránh mất dấu tệp cần dọn.
- [ ] **P1 · Xác nhận deploy.** `.github/workflows/ci.yml` có thể nhận 200 từ bản cũ. Kiểm tra đúng deployment hoặc SHA đang chạy rồi mới nhận /health 200. Thử bản cũ vẫn xanh, build mới lỗi và timeout. Thiếu secrets phải hiện rõ trạng thái bỏ qua trong biên bản.
- [ ] Bổ sung vào `B/tests/test_dp_sys2_storage_and_db.py`, giữ `test_cleanup_expired.py`. Đính kèm kết quả test và lần chạy staging trước khi đánh dấu hoàn thành vận hành.

### FE13 + BE-Q1 · Quân · #47

CI riêng đã qua 175 test backend. Mô phỏng ghép hai đầu PR có xung đột tại `B/app/features/notifications/service.py`.

- [ ] **P0 · Sau khi #46 vào main**, cập nhật nhánh #47. Giữ `_read_profile_qr_bytes` và gọi `_get_qr_storage().get_bytes(...)` cho QR cá nhân lẫn người nhận. Giữ kiểm tra quyền, PNG/JPEG, private/no-store, thiếu ảnh trả 404, lỗi storage trả 503.
- [ ] Bổ sung vào `B/tests/test_my_qr_and_approve_all.py` và test transfer. Chạy cùng bộ ca với local và S3 giả lập không có tệp trên đĩa. Thử chưa đăng nhập, người ngoài giao dịch, đổi ảnh và xóa ảnh.
- [ ] **P1 · Ảnh cũ.** Trong `M/lib/features/settlement/presentation/payment_profile_screen.dart`, upload A → máy khác thay B → kéo làm mới phải hiện B. Bỏ preview cũ khi refresh thành công, đổi user hoặc phiên bản ảnh. Không ghi đè dữ liệu ngân hàng đang sửa. Kiểm tra 404, lỗi mạng và thao tác thử lại.
- [ ] **P2 · Ngày.** Trong `M/lib/features/bills/presentation/bill_widgets.dart`, bỏ giới hạn riêng 2000–2100 nếu không có quy tắc chung. Đồng bộ picker, form, bộ lọc và API. Test 31/12/1999, 29/02/2024, 29/02/2025 và nhập ISO trong `M/test/features/fe13_p0_ux_and_qr_test.dart`.

### BE14-R · Trường · Bảo toàn nháp khi app cũ cập nhật

**P0, phát hiện qua đối chiếu mã.** [Input mobile](../../src/mobile_app/lib/features/bills/domain/bill_input.dart) chưa gửi hai trường tiền. [Schema](../../src/backend/app/features/bills/schemas.py) mặc định 0 và [update_draft](../../src/backend/app/features/bills/service.py) ghi hai giá trị xuống DB. Cần xác nhận bằng test tích hợp.

- [ ] Thêm `test_update_omitted_adjustments_preserves_values` vào `B/tests/test_be14_payer_discount.py`. Tạo nháp 100.000, giảm 10.000, phí 5.000. PUT và PATCH đủ trường bắt buộc, chỉ đổi tên, bỏ hai trường điều chỉnh → tổng vẫn 95.000. Gửi riêng giảm giá 0 → 105.000. Gửi cả hai bằng 0 → 100.000.
- [ ] Phân biệt trường bị bỏ qua với số 0 bằng `model_fields_set`. Dùng giá trị hiệu lực cho cả validate, tính tổng và lưu. POST mới vẫn mặc định 0. Trong `B/app/features/bills/router.py` bảo đảm hash idempotency phân biệt bỏ qua và gửi 0. Kiểm tra version cũ không ghi đè.
- [ ] Kiểm tra chỉnh món, chốt, thống kê tháng và mở lại nháp. Gửi Quân mẫu request/response thật đã ẩn dữ liệu riêng.

## 4. M1 · Ghi nhanh và xem lại

### BE17 · Trường · Chi tiết sổ nợ theo cặp

[Danh sách đối tác](../../src/backend/app/features/settlements/service.py) tính theo sổ cái. Bộ lọc `participant_id` của kho chỉ xét người hưởng. Dùng bộ lọc đó có thể bỏ sót người chỉ ứng tiền hoặc lấy cả hóa đơn có cùng người hưởng nhưng không có nợ giữa hai bên.

- [ ] Viết `B/tests/test_pair_debt_detail.py` cho An mua hộ Bình 100.000, An không hưởng. Từ tài khoản Bình phải thấy An, một hóa đơn và số dư −100.000. Thêm trường hợp hai người cùng hưởng nhưng nợ người thứ ba, hủy hóa đơn, hết nợ, người ngoài và hai trang dữ liệu.
- [ ] Đối chiếu `GET /debts/summary?scope=PAIR&counterparty_id=...` trước khi bổ sung. Tái sử dụng logic chọn nguồn của `issue_quick_pair_settlement`. Trong `B/app/features/settlements/{router,schemas,service}.py` thêm `GET /debts/counterparties/{user_id}?limit=20&offset=0` cho lịch sử, tổng và các giao dịch đang mở. Trả theo envelope hiện tại. Mẫu nhìn từ người nợ sau khi tạo khoản chuyển 100.000 nhưng chưa xác nhận:

```json
{
  "data": {
    "user_id": "an",
    "display_name": "An",
    "net_balance_vnd": -250000,
    "available_net_vnd": -150000,
    "active_transfers": [
      {"id": "t1", "from_user_id": "binh", "to_user_id": "an", "amount_vnd": 100000, "status": "UNREPORTED"}
    ],
    "total": 1,
    "items": [
      {"bill_id": "b1", "title": "Mua hộ", "net_remaining_vnd": -250000, "reserved_vnd": 100000}
    ]
  }
}
```

- [ ] Tổng tính trên toàn bộ dữ liệu. Dấu dương là họ nợ mình, âm là mình nợ họ. Số khả dụng tính ròng hai chiều từ nguồn OPEN sau giữ chỗ. `reserved_vnd` là tổng tiền giữ chỗ không dấu trên hóa đơn. Không suy ra khả dụng bằng cách trừ một transfer khỏi số dư. Trả đủ giao dịch trực tiếp đang mở giữa hai tài khoản, gồm cả tranh chấp. Nguồn trong đợt nhóm vẫn giảm khả dụng, không lộ giao dịch người khác.
- [ ] Gộp một hàng mỗi bill thuộc cặp, gồm OPEN/RESERVED/SETTLED, bỏ nguồn vô hiệu. Sắp xếp ngày mua rồi ID giảm dần, limit 1–100, offset không âm. Chỉ truy vấn cặp có người gọi, kiểm tra quyền xem bill. Cặp không có dữ liệu trả 404 giống ID không tồn tại. Kiểm tra khớp số đếm ở Home và bàn giao fixture cho DP-Q1.

### FE14A · Quân · Ghi nhanh từ Home

Phụ thuộc AI11/12 đã merge. Chốt kiểu dữ liệu AI13 trước khi nối OCR. Chờ BE14-R khi nghiệm thu sửa nháp bằng API thật.

- [ ] Tạo `M/test/features/bills/quick_split_test.dart` theo bảng bên dưới. Mở từ Home và GuestHome, xác nhận tên người, số tiền mỗi người và số nợ sau khi chốt. Đo cả số request tạo và chốt.
- [ ] Mở rộng `M/lib/features/bills/domain/{bill_input,bill_models}.dart`, repository thật, mock và `application/bill_editor_controller.dart` cho `payer_id`, `discount_vnd`, `extra_fee_vnd`, `subtotal_vnd` ở đầu ra. Kiểm tra JSON hai chiều, nháp cũ, cache và lưu lại nháp. Cá nhân chỉ chủ hóa đơn ứng, nhóm chỉ thành viên, trực tiếp theo quy tắc BE14.
- [ ] Tạo `M/lib/features/bills/presentation/quick_split_screen.dart` thay placeholder `/bills/quick`. Một màn gồm câu nhập, tiêu đề, tổng tiền, bạn/nhóm, chia đều/họ nợ hết/%, xem trước và **Lưu & chốt ngay**. Mở rộng tùy chọn người ứng, giảm giá, VAT/phí bằng VND. Dùng chung phép tính với FE14B. Tổng âm hoặc tỷ lệ sai thì không chốt.
- [ ] Chỉ điền gợi ý vào trường chưa sửa. Người dùng duyệt trước khi ghi. Không suy ID từ tên chưa xác định. Dùng `createDraft` → `confirmBill` với phiên bản vừa nhận. Khóa nút khi gửi, mỗi bước một Idempotency-Key ổn định khi thử lại cùng nội dung. Lưu ID nháp nếu chốt thất bại. Thử timeout sau mỗi bước và bấm đúp → đúng một hóa đơn, không ghi nợ hai lần.
- [ ] Sau chốt, làm mới kho, Home, thống kê và sổ nợ liên quan. Kiểm tra Guest DIRECT ghi SQLite, không gọi API tài khoản.

| Đầu vào | Kết quả cần thấy |
|---|---|
| Lẩu 480k chia Bình Chi | Tính cả mình, ba phần 160.000. Nếu mình ứng, Bình và Chi mỗi người nợ mình 160.000 |
| Bình mượn 200k | Mình ứng, Bình hưởng toàn bộ, Bình nợ mình 200.000 |
| Mượn Bình 200k | Parser nhận Bình ứng, mình hưởng 100%. DIRECT hiện chặn người ứng ngoài chủ và danh sách người hưởng. Hiện rõ lý do, chặn chốt và cho sửa |
| Cafe 90k | Cá nhân, không phát sinh nợ |
| Hai Bình hoặc tên lạ | Chọn đúng tài khoản hoặc tìm thêm trước khi chốt. Khách được dùng tên cục bộ |
| 100.001 chia ba, giảm 2, phí 1 | Tổng 100.000. Tổng các phần khớp backend đến từng đồng |

**Quyết định cần nhóm chốt trước khi mở chiều vay ngược.** [AI12](../../src/mobile_app/test/ai/quick_expense_parser_test.dart) hiểu người cho vay chỉ ứng tiền, [BE14](../../src/backend/app/features/bills/service.py) hiện từ chối ca DIRECT đó. Mặc định giữ hợp đồng v2.1. Nếu cho phép, Trường bổ sung quy tắc xác định người ứng hợp lệ, kiểm tra quyền đọc nháp của người ứng trong `B/app/core/permissions.py` và test ghi sổ trước khi Quân bật chốt. Không thêm phần hưởng giả để vượt validation.

### FE14B · Quân · Chỉnh món và hóa đơn chi tiết

- [ ] Tạo `M/test/features/bills/inline_allocation_test.dart`. Kiểm tra thêm/bỏ người, đổi nhóm, xóa rồi hoàn tác đúng vị trí, đổi người ứng và khôi phục dữ liệu khi quay lại.
- [ ] Trong `M/lib/features/bills/presentation/{bill_editor_screen,bill_item_dialog}.dart`, mặc định VND, thu gọn tiền tệ, đưa lưu nháp lên AppBar, giữ một đường quay lại. Gắn chip avatar từng món, dùng `suggestBatch` từ cache, không gọi mạng theo món. Tôn trọng lựa chọn thủ công, giữ đường chỉnh chi tiết cho tỷ lệ và %.
- [ ] Nối dữ liệu FE14A và AI13. So sánh preview với server khi có phí, giảm, phần dư, ngoại tệ, đổi nhóm và người ứng không hưởng trong nhóm. Xác nhận lưu nháp không làm mất tỷ lệ.

### AI13 · Khang · OCR chuyển sang chia nhanh

- [ ] Trong `M/lib/features/ocr/application/ocr_review_controller.dart`, mở rộng `OcrApplyPayload` tương thích ngược với `String? preferredScope`, `String? preferredGroupId`, `bool quickTotalOnly = false`, `int? printedTotalVnd`. Giữ tên quán, ngày và ảnh. Bàn giao cho Quân trước phần giao diện.
- [ ] Thêm ca vào `M/test/features/ocr/ocr_flow_test.dart`. Ảnh mờ, thiếu tổng, đổi nhóm, xóa rồi hoàn tác, hủy giữa chừng, tổng in khác tổng dòng. Không cộng tổng in thêm lần nữa.
- [ ] Sửa `M/lib/features/ocr/presentation/ocr_review_screen.dart` cho chọn phạm vi, sửa tổng trước khi dùng, gợi ý Correction Memory và Undo. Nhánh lấy tổng đi FE14A, nhánh từng món đi FE14B. Giảm ảnh đầu vào lớn về rộng tối đa 1600 px, giữ ảnh gốc, lọc dòng rác và thử dòng món có số giống SĐT.

### FE-K1 · Khang · Nhóm và mã mời

- [ ] Tạo `M/test/features/groups/invite_code_test.dart`. Thử owner, thành viên, mã sai/hết hạn, chữ thường kèm khoảng trắng và tham gia lại cùng mã.
- [ ] Trong `M/lib/features/groups/`, sửa `presentation/{group_detail_screen,group_create_screen}.dart`, thêm repository cho `POST /groups/{group_id}/invite-code` và `POST /groups/join-by-code`. Tab mặc định **Chi tiêu & Công nợ**, tab **Thành viên**, đưa Gỡ vào menu, nhãn tạo nhóm đúng. Chỉ chủ nhóm tạo và sao chép mã.
- [ ] Nhập mã từ danh sách nhóm kể cả khi chưa có nhóm. Thành công mở đúng nhóm, làm mới thành viên và bộ chọn FE14. Kiểm tra với `B/tests/test_invite_code_and_remind.py`. Không sửa màn duyệt khai phần.

### DP15A · Huy · Phiên đăng nhập

- [ ] Tạo `M/test/core/session_refresh_test.dart` cho máy mới, máy quen, hết hạn, ba request 401 đồng thời, logout khi đang refresh, mất mạng và upload QR cần gửi lại.
- [ ] Sửa `M/lib/core/{network/dio_api_client,storage/secure_token_store}.dart` và `M/lib/features/auth/`. Truyền device_id khi login và verify. Xử lý hai nhánh otp_required. Với 401 TOKEN_EXPIRED, dùng một lần refresh chung, lưu cặp token mới cùng phiên rồi gửi lại tối đa một lần với cùng khóa thao tác. Không tự refresh endpoint refresh. Không phục hồi tài khoản vừa logout.
- [ ] Thử refresh bị thu hồi, logout gỡ token thiết bị và OTP trả 503 EMAIL_DELIVERY_FAILED cho phép gửi lại ngay. Đối chiếu `B/tests/test_be13_auth_counterparties.py`. Không ghi token vào log.

## 5. M2 · Khép kín luồng thanh toán

### DP-Q1 · Quân · Sổ nợ từng người

- [ ] Tạo `M/test/features/home/pair_debt_test.dart` từ fixture BE17, thử dấu âm/dương/0, người chỉ ứng, nhiều trang, nhiều khoản đang chờ, offline và tài khoản đổi giữa lúc tải.
- [ ] Tạo `M/lib/features/home/presentation/pair_debt_screen.dart`, nối `application/home_providers.dart` và thay đúng nhánh tài khoản của `_PairDebtRouteGate`. Giữ `GuestPairDebtScreen` và SQLite. Hiện **Bạn cần trả / Bạn cần nhận / Đã cân bằng**, tiền khả dụng, khoản đang chờ, lịch sử và liên kết hóa đơn.
- [ ] Ghi khoản mới điền trước đúng người. Dùng chung sheet FE15A cho trả/thu. Không gửi nhắc hoặc tạo giao dịch online từ dữ liệu cũ hay từ chế độ khách. Kiểm tra mở qua Home, notification và nút quay lại.

### FE15A · Quân · Trả nhanh, nhắc nợ và QR

- [ ] Tạo `M/test/features/settlement/quick_pair_test.dart`. Trong `M/lib/features/settlement/` bổ sung repository, provider và sheet dùng từ `debts_screen.dart` và DP-Q1. Giữ luồng tất toán nhóm, dọn danh sách lặp, sửa nhãn nút theo ngữ cảnh.
- [ ] Gọi `POST /settlements/quick-pair` với `counterparty_id`, `amount_vnd` nguyên dương hoặc null nếu trả đủ và `note` tùy chọn. Giữ cùng khóa khi gửi lại. Xác nhận đúng chiều người trả/nhận theo số khả dụng. Lỗi 409 SOURCE_ALREADY_RESERVED hoặc 422 thì tải lại và cho người dùng xem trước khi thử lại. Không tự tạo đợt thứ hai.
- [ ] Kiểm tra trạng thái theo bảng. Dùng report-paid, dispute, confirm-received hiện hữu. Sau mỗi thay đổi tải lại Home, sổ nợ, chi tiết bill và transfer. Không tự đánh dấu đã nhận khi bên trả mới báo chuyển.
- [ ] Nhắc qua `POST /debts/remind` với `target_user_id` và ngữ cảnh hợp lệ. Thử 429 với `retry_after_seconds`, không gửi trùng trong 24 giờ. Trong `presentation/{transfer_detail_screen,transfer_qr_screen}.dart` thêm copy từng dòng, xem/lưu/chia sẻ QR theo thao tác người dùng và chỉ mở VietQR khi dữ liệu hợp lệ. Kiểm tra thiếu ảnh, từ chối quyền lưu và người ngoài giao dịch.

| Bình nợ An 250.000, không có khoản khác | Còn nợ | Đang giữ chỗ | Có thể trả thêm |
|---|---:|---:|---:|
| Ban đầu | 250.000 | 0 | 250.000 |
| Tạo khoản trả 100.000, UNREPORTED | 250.000 | 100.000 | 150.000 |
| Đã báo chuyển, PENDING_CONFIRMATION | 250.000 | 100.000 | 150.000 |
| An xác nhận nhận tiền | 150.000 | 0 | 150.000 |
| Trả đủ phần còn lại và được xác nhận | 0 | 0 | 0 |

Nhánh tranh chấp hiển thị DISPUTED và đọc lại nguồn tiền từ server. Thử thêm hai khoản đồng thời 100.000 và 50.000 trên số nợ 250.000, phải thấy cả hai và chỉ còn 100.000 khả dụng.

### BE-Q2 · Trường · Duyệt hàng loạt

- [ ] Trong `B/tests/test_my_qr_and_approve_all.py` sau #47, thêm test chủ hóa đơn, người ngoài, version cũ, không có khai phần chờ, hai người chọn cùng món, món bỏ trống, gửi lại request và hai giao dịch đồng thời. Có thể viết file test riêng trước #47.
- [ ] Trong `B/app/features/groups/{router,schemas,service}.py`, thêm `POST /bills/{id}/claims/approve-all`. Nhận `expected_version`, `expected_content_version`, `close_collection` mặc định true và `confirm_bill` mặc định false. Chỉ chủ hóa đơn được gọi. Đề xuất trả 422 nếu yêu cầu chốt nhưng không đóng, 409 nếu phiên bản đổi.
- [ ] Khóa bill, kiểm tra phiên bản trước khi sửa, chỉ duyệt PENDING khớp nội dung, giữ phần đã duyệt. Đóng theo cờ, chỉ chốt khi mọi món có người hưởng. Trả BillDetailOut. Nếu chốt lỗi, rollback cả duyệt, đóng và ghi sổ. Lặp cùng Idempotency-Key không tạo thêm nợ hay thông báo. Gửi push sau commit. Đối chiếu test duyệt đơn trong `test_groups_claims.py`.

### FE15B · Quân · Duyệt khai phần và dùng lại hóa đơn

- [ ] Tạo `M/test/features/groups/approve_all_test.dart`. Trong `M/lib/features/groups/presentation/bill_claims_screen.dart` thêm **Duyệt tất cả** (duyệt và giữ mở) và **Đóng & chốt hóa đơn ngay** (cả hai cờ true). Hiển thị số lượt chờ, xem lại trước chốt. Thử 409 tải phiên bản mới, còn món trống và không phải chủ.
- [ ] Trong `M/lib/features/bills/presentation/bill_detail_screen.dart`, nhân bản sang nháp mới, xác nhận lại ngày, nhóm, người ứng và người hưởng. Không sao chép ID, trạng thái đã chốt, khai phần hoặc khoản nợ. Test hóa đơn gốc giữ nguyên.

### DP15B và DP15C · Huy · Hai PR độc lập sau DP15A

- [ ] **DP15B.** Trong `M/lib/features/notifications/` và `M/android/` nối FirebasePushMessagingGateway, quyền thông báo Android 13+, đăng ký token và gỡ khi logout. Giữ Noop cho web/CI thiếu cấu hình. Test `M/test/features/notifications/push_routing_test.dart` cho DEBT_REMINDER, TRANSFER, INVITATION, CLAIM_REQUEST, mở nguội, đang mở, khóa màn hình và đổi tài khoản.
- [ ] Mở đúng người từ nhắc nợ, đúng transfer từ báo chuyển. Khi app nhận sự kiện, quay lại foreground hoặc refresh, tải lại dữ liệu liên quan. Đo độ trễ bằng máy thật. Không coi push là bằng chứng giao dịch đã chốt.
- [ ] **DP15C.** Trong `M/lib/features/guest/` hỏi đồng bộ một lần sau đăng nhập hoặc đăng ký, cho phép từ chối. Chỉ xuất PERSONAL theo tài khoản đích, lưu dấu từng nháp đã chuyển và khóa thử lại. Giữ DIRECT cục bộ và giải thích lý do. Mở rộng `M/test/features/guest/guest_sqlite_test.dart` và `guest_debts_flow_test.dart` cho mất mạng giữa chừng, khởi động lại, đổi tài khoản và từ chối. Không tự xóa dữ liệu khách.

## 6. M3 · Kiểm chứng và bàn giao

### Lệnh kiểm tra

Chạy test đích trong thư mục tương ứng trước. Chạy toàn bộ bộ kiểm tra của module bị đổi trên bản ghép dự kiến phát hành. Backend dùng PostgreSQL 16 **dành riêng cho test** với cấu hình tương đương CI. Dừng nếu biến kết nối trỏ DB đang phục vụ người dùng.

```powershell
# Từ src/backend
alembic upgrade head
ruff check .
python -m pytest -q tests/test_be14_payer_discount.py tests/test_be15_partial_settlement.py tests/test_groups_claims.py
python -m pytest -q
```

```powershell
# Từ src/mobile_app
flutter pub get
flutter analyze --no-pub
flutter test --no-pub test/ai/quick_expense_parser_test.dart test/features/guest/guest_debts_flow_test.dart test/app/ux_journeys_small_screen_test.dart
flutter test --no-pub -j 1
```

### Trách nhiệm nghiệm thu

- [ ] **BE16 · Trường.** Dùng lại `B/tests/test_be15_partial_settlement.py` cho FIFO, nợ ngược, nhiều đợt, trùng nguồn, hủy bill và xác nhận đồng thời. So sánh thêm API BE17, Home và thống kê với sổ cái sau từng bước. Chạy `B/scripts/restore_drill.py` với bản sao DB thử, lưu số liệu trước/sau và thời gian khôi phục.
- [ ] **AI14 · Khang.** Chạy `M/test/ai/`, `M/test/features/ocr/`, Frozen30 và 10 hóa đơn Android thật. Ghi thiết bị, số lần đo, thời gian, FP, precision và ca sai vào `docs/git_history/template4/ai_v2_benchmark.md`. Đo riêng cache ấm/lạnh, mục tiêu gợi ý từ cache dưới 20 ms và 0 HTTP. Không áp ngưỡng OCR 70% cũ.
- [ ] **FE16 · Quân.** Cập nhật [screen-map](../../src/mobile_app/docs/screen-map.md). Mở rộng `M/test/app/ux_journeys_small_screen_test.dart` trên 360×800, chữ 1,2×, bàn phím mở. Kiểm tra vùng chạm 48×48 dp, tiếng Việt, quay lại, chế độ khách, stale cache, 403/404 và phản hồi cũ đến muộn. Không còn placeholder trên luồng giao.
- [ ] **DP16 · Huy.** Chạy Docker và staging HTTPS, kiểm tra OTP thật, backup hằng ngày, QR sau redeploy, cron 03:00 giờ Việt Nam. Thử dry-run trước trên dữ liệu thử. Đối chiếu email_challenges hết hạn hoặc đã dùng hơn 1 ngày, idempotency_records và group_invite_codes hết hạn, refresh_tokens hết hạn hoặc đã thu hồi hơn 7 ngày, debt_reminders hơn 30 ngày. Giữ notifications và sổ cái. Kiểm tra thiếu/sai secret. Ghi run ID, SHA deploy và chứng thư APK. Chỉ phát hành khi nhóm chốt bản đạt.

### Bốn kịch bản máy thật

Dùng ít nhất hai điện thoại Android cài cùng bản release thử. Dùng ba tài khoản cho kịch bản 1, kiểm tra người thứ ba qua phiên riêng nếu chỉ có hai máy. Không ghi nhận cập nhật đồng thời ba máy khi chỉ có hai. Mỗi ca ghi thiết bị, SHA app/backend, dữ liệu đầu vào, kết quả mong đợi/thực tế, số chạm và thời gian của ba lần chạy. Tách thời gian gõ khỏi số chạm điều hướng, vẫn tính thời gian gõ vào tổng thời gian thực hiện.

| Ca | Điểm bắt đầu và kết thúc | Chỉ tiêu đề xuất |
|---|---|---|
| 1 · Ghi nhanh | Home đã đăng nhập, có Bình và Chi → nhập câu lẩu → chốt thành công | ≤5 chạm và <10 giây. An +320.000, Bình và Chi mỗi người −160.000. Đo riêng OTP phía API và hộp thư, mục tiêu nhận <5 giây |
| 2 · Chia theo món | Chụp 5 món, giảm 10% quy đổi sang đồng → chọn nhóm, gán 2 riêng và 3 chung → chốt | ≤40 giây. Đo riêng ≤8 chạm từ khi OCR đã điền đúng đến chốt với dữ liệu sẵn. Ảnh mờ dùng tổng nhanh <15 giây từ màn review. Ghi riêng ca nhập tay |
| 3 · Thanh toán | Sổ Bình → tạo khoản trả 100.000 trên 250.000 → xem QR, báo chuyển, An nhận push và xác nhận | ≤3 chạm đến tạo yêu cầu, đo riêng thao tác ngân hàng và chờ xác nhận. Đối chiếu bảng FE15A. QR đọc lại được sau redeploy |
| 4 · Nhắc nợ | An nhắc Chi → Chi mở đúng sổ từ màn khóa → An nhắc lần hai | Chặn lần hai trong 24 giờ. Khi có sự kiện hoặc app trở lại foreground, mục tiêu cập nhật ≤5 giây nếu online. Ghi riêng độ trễ giao push và trường hợp phải làm mới thủ công |

**Biên bản chung do Huy tổng hợp** tại `docs/git_history/template4/sprint4-acceptance.md`. Mỗi dòng ghi mã gói, PR/SHA, người kiểm tra, môi trường, lệnh hoặc kịch bản, số đạt/trượt/bỏ qua, liên kết bằng chứng đã ẩn thông tin riêng, lỗi còn mở và chủ xử lý. Chỉ đánh dấu hoàn thành khi đã đối chiếu kết quả. Không dùng số test từ hai PR riêng thay cho bản sau tích hợp.
