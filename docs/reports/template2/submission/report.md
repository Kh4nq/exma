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

<!--
HƯỚNG DẪN RP1 → RP2 → RP3 (FE0, khung dùng chung cho 4 thành viên)
1. Copy nguyên khung này sang docs/reports/template2/draft/<HoTenKhongDau>_report.md:
   NguyenQuocHuy_report.md, NguyenPhuocKhang_report.md,
   NguyenLeMinhQuan_report.md, VoDinhTruong_report.md.
   RP1 giữ toàn bộ tiêu đề, viết sâu phần phụ trách, tóm tắt và dẫn nguồn phần khác.
2. DP ghép 4 bản RP1 thành RP2 tại file submission này; rà chéo BE/FE/AI trước
   xuất PDF RP3. Chỉ ghi hoàn thành khi có commit/PR và kết quả kiểm chứng thật.
3. Ảnh và file sơ đồ nguồn: docs/reports/template2/images/<HoTenKhongDau>/;
   tiền tố dp_*, be_*, fe_*, ai_*; ảnh nét >= 2x/300dpi. Khi chèn từ submission,
   dùng ../images/<HoTenKhongDau>/<ten-anh>.png. Không chèn ảnh chưa tồn tại.
4. SSOT: docs/tasks/HD01.md–HD07.md, bộ hợp đồng với bản vá v1.0.1:
   HD01–HD04 mang nhãn v1.0.1; HD05–HD07 giữ v1.0, không đổi trong FE0.
   Tên thực thể chuẩn claim_submissions/payment_receipts và ánh xạ tên cũ ở HD01.
   Kế hoạch bàn giao: docs/tasks/template2-work-packages.md.
5. Mã Flutter ở src/mobile_app/. Không trộn guest_* với account_read_cache;
   ảnh hóa đơn giữ cục bộ (GT-08), QR nhận tiền private phía server.
6. MR-01–MR-07 ngoài MVP: chỉ ghi chú khả năng mở rộng, không đưa vào code hay
   tiêu chí nghiệm thu MVP. FR-044 là tùy chọn, hoãn ở mốc 28/11/2026.
7. % đóng góp/chữ ký chờ từng thành viên xác nhận. Cột trạng thái ngày 28/11
   phải cập nhật bằng minh chứng; thiết kế, fixture/mock, unit, DB concurrency,
   tích hợp thật và E2E là các mức khác nhau. Không suy hoàn thành từ kế hoạch.
-->

# ExMa – Expense Management

Báo cáo thiết kế phần mềm cho ExMa, kế thừa Template 0 và Template 1. Đây là **khung FE0**, lập ngày 26/11/2026 để các thành viên viết RP1 và ghép RP2 trước hạn 28/11/2026. Các sơ đồ, migration và kết quả đo chưa có minh chứng đều được ghi rõ là chờ bổ sung.

# 1. Bảng đánh giá thành viên {#chuong-1}

Đóng góp và chữ ký để trống chờ xác nhận; vai trò BE/AI của hai thành viên điền khi ghép RP2.

| MSSV | Họ tên | Vai trò | % đóng góp | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120063 | Nguyễn Quốc Huy | Điều phối & Flutter hỗ trợ (DP) | | |
| 24120189 | Nguyễn Phước Khang | <!-- Điền vai trò BE/AI --> | | |
| 24120219 | Nguyễn Lê Minh Quân | Lập trình Flutter chính (FE) | | |
| 24120234 | Võ Đình Trường | <!-- Điền vai trò BE/AI --> | | |

# 2. Mô hình quan niệm {#chuong-2}

## 2.1. Sơ đồ EER ngữ nghĩa (BE)

**Chờ sơ đồ nguồn chính BE:** `../images/VoDinhTruong/be_eer_conceptual.png` (điều chỉnh thư mục tác giả nếu cần). EER thể hiện thực thể, quan hệ, lực lượng tham gia và ràng buộc ngữ nghĩa; phân biệt với ERD vật lý ở 4.1.1. DP rà ranh giới Khách/Cache; FE và AI rà dữ liệu dùng trên thiết bị.

<!-- BE: chèn ảnh be_eer_conceptual.png sau khi có file; kèm file nguồn và chú giải cardinality. -->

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

**Chờ DP:** `dp_vertical_decomposition.png`. Từ hệ thống → Flutter/FastAPI/PostgreSQL → bốn module nghiệp vụ → các thành phần; tách kho khách, cache đọc tài khoản và AI on-device. Ghi chủ sở hữu và đường truy vết sang 3.2, 4 và Phụ lục A.

## 3.2. C4 Model

### 3.2.1. C4 L1 Context (DP)

**Chờ DP:** `dp_c4_l1_context.png`. Actor Khách, chủ hóa đơn, thành viên/chủ nhóm, bên trả/nhận; hệ thống ExMa, email, FCM và ứng dụng ngân hàng bên ngoài. ExMa không giữ/chuyển tiền; ngân hàng không tự xác nhận giao dịch cho ExMa.

### 3.2.2. C4 L2 Container (DP)

**Chờ DP:** `dp_c4_l2_container.png`. Flutter Android 8+, SQLite/ảnh cục bộ, FastAPI, PostgreSQL, QR private và adapter email/FCM. Ghi REST HTTPS/JWT, dữ liệu cấu trúc đồng bộ và ranh giới mạng. Bổ sung môi trường dev/staging/production, secret ngoài repo, sao lưu ngoài máy chủ.

### 3.2.3. C4 L3 Backend (BE)

**Chờ BE:** `be_c4_l3_backend.png`. Router → xác thực/quyền → service nghiệp vụ → repository/transaction PostgreSQL; idempotency, hai version, ledger và khóa cấp đợt. Gửi email/FCM sau transaction; ghi cách xử lý lỗi gửi và tải lại trạng thái.

### 3.2.4. C4 L3 Flutter `src/mobile_app/` (FE + DP)

**Chờ FE + DP:** `fe_c4_l3_flutter.png`. GoRouter/route guards → Riverpod controller → interface repository → remote ApiClient hoặc SQLite khách; `DataEnvelope` cho cache đọc. Phân biệt trạng thái guestOffline với tài khoản mất mạng, và DTO API với model trình bày. Màn placeholder chưa phải luồng hoàn chỉnh.

### 3.2.5. C4 L3 AI On-Device (AI)

**Chờ AI:** `ai_c4_l3_pipeline.png`. ImagePicker → ML Kit `OcrEngine` → `ReceiptParser` → `CategoryClassifier`/`BeneficiarySuggester` → FE rà/sửa → nháp. AI4/AI5 dùng cả nhập tay và OCR; không gọi OCR cloud/LLM; không điền 0 giả vào trường thiếu.

## 3.3. Các điểm đặc biệt & Design Patterns

| Điểm / Pattern | Áp dụng và lý do | Minh chứng RP1 cần bổ sung |
| --- | --- | --- |
| Repository + Dependency Injection | Tách guest/remote, Riverpod thay implementation và mock | Đường dẫn class/provider, test chuyển mode |
| Adapter / Strategy | ML Kit, email, FCM, classifier và parser thay được theo interface | Sơ đồ phụ thuộc, ca lỗi/ngoại tuyến |
| Transaction / Unit of Work | Nghiệp vụ và idempotency commit/rollback cùng nhau | Migration, DB test tranh key, payload mismatch |
| Optimistic Concurrency | `expected_version`, `expected_content_version` tránh ghi đè và khai sai nội dung | Ca hai thiết bị, duyệt Bình/gửi Chi |
| State Machine + khóa DB | Khóa bills; khóa batch → transfer → ledger theo ID; Partial Unique Index | Sequence và DB concurrency test |
| Cache-aside, namespace isolation | Cache đọc có stale flag; kho khách không tự nhập vào tài khoản | HT-02, logout/đổi user/mất quyền |
| Gợi ý có người xác nhận | OCR/phân loại/người hưởng chỉ gợi ý, không ghi nhận tiền | Fixture HD05, widget rà/sửa |

Đây là các quyết định thiết kế; cột minh chứng phải ghi implementation thật và giới hạn, không mặc định mọi pattern đã được cài đặt.

## 3.4. Ngưỡng NFR nhóm chọn áp dụng

Nguồn: Template 1 mục **4.5.3** và quyết định nhóm tại `docs/tasks/template2-work-packages.md` mục 1. Đây là **mục tiêu**, chưa phải số đo đã đạt.

| NFR | Bộ mẫu / cách đo | Ngưỡng áp dụng | Kết quả và minh chứng |
| --- | --- | --- | --- |
| NFR-08 | Android 8+, RAM 3GB; 30 ảnh rõ/nghiêng/thiếu dòng; từ chọn ảnh đến màn rà; tra cứu 1.000 dòng cùng máy | OCR p95 ≤ 8 giây; tìm kiếm p95 ≤ 1 giây; tác vụ dài có trạng thái xử lý | Chờ AI/DP/BE ghi thiết bị, cấu hình, log |
| NFR-10 | 30 ảnh có ground truth; 50 truy vấn có/không dấu, khoảng trắng và tên gần | ≥90% trường tên/giá/số lượng đúng trên ảnh rõ trước rà; ≥90% truy vấn tương đương đúng trong top 5 | Chờ tập mẫu, đáp án và kết quả; tách mẫu không đọc được |
| NFR-12 | Sao lưu ngoài máy chủ và phục hồi môi trường thử; so bản ghi/tổng ledger | RPO ≤24 giờ; RTO ≤4 giờ; giữ 30 bản hằng ngày | Chờ BE/DP log backup và restore |

# 4. Thiết kế dữ liệu {#chuong-4}

## 4.1. Sơ đồ dữ liệu

### 4.1.1. PostgreSQL ERD (BE)

**Chờ BE:** `be_erd_postgresql.png` và file nguồn. Thể hiện PK/FK, nullability, CHECK, UNIQUE, index và hành vi xóa; đối chiếu năm nhóm bảng ở 4.2.2. Schema dưới đây là thiết kế cần hiện thực bằng migration, chưa phải xác nhận backend đã tồn tại.

### 4.1.2. SQLite Khách & Cache tài khoản — HT-02, GT-08 (DP)

**Chờ DP:** `dp_erd_sqlite.png`. Kho `guest_*` là dữ liệu ghi offline độc lập; `account_read_cache` chỉ cache đọc theo `user:<id>`, chính sách stale theo HD02; `local_bill_images` giữ đường dẫn ảnh theo `(scope_namespace, bill_id)`. Không đồng bộ ảnh hóa đơn lên server, không tự trộn kho khách khi đăng nhập, không trả cache ngoài quyền.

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

### 4.2.4. Tệp JSON cấu trúc (AI)

**Từ điển phân loại AI4:** dự kiến `src/mobile_app/assets/config/category_keywords.json`. Ví dụ thiết kế định dạng tệp, AI cần chốt loader/test; category_code phải thuộc HD01, chuẩn hóa từ khóa theo HD07, giữ lựa chọn người dùng sửa tay.

```json
{
  "schema_version": "1.0.0",
  "default_category_code": "UNCATEGORIZED",
  "rules": [
    {"category_code": "FOOD_DRINK", "keywords": ["pizza", "mi", "nuoc"], "priority": 10},
    {"category_code": "TRANSPORT", "keywords": ["taxi", "xe buyt"], "priority": 20}
  ]
}
```

**Đầu ra OCR HD05:** DTO cục bộ, không có HTTP envelope. schema_version, status và review_reasons theo HD05; thiếu dữ liệu giữ null, không dùng 0 giả. Ví dụ thiếu đơn giá nên phải rà; AI bổ sung fixture và test parser để chứng minh kết quả thực.

```json
{
  "schema_version": "1.0.0",
  "status": "PARTIAL_REVIEW_REQUIRED",
  "merchant_guess": "Quán Nhà",
  "purchase_date_guess": "2026-11-07",
  "printed_total_vnd": null,
  "computed_total_vnd": 0,
  "discrepancy_vnd": null,
  "items": [
    {
      "name": "Nước",
      "unit": "ly",
      "quantity": "3",
      "unit_price_vnd": null,
      "line_total_vnd": null,
      "suggested_category_code": "FOOD_DRINK",
      "needs_review": true,
      "review_reasons": ["MISSING_UNIT_PRICE"],
      "raw_line": "Nuoc 3 ly [gia mo]"
    }
  ]
}
```

# 5. Thiết kế giao diện người dùng (FE) {#chuong-5}

## 5.1. Điều hướng GoRouter

**Chờ FE:** `fe_gorouter_navigation.png` và bảng route ↔ UI chi tiết. Luồng: chọn Khách/đăng nhập–OTP → Kho → nhập tay/OCR → gán phần → rà → xác nhận → chi tiết; tài khoản có nhánh nhóm/khai phần, công nợ/tất toán/chuyển tiền, tra cứu/thống kê và thông báo. Guards theo HD02, backend kiểm quyền lại theo HD04. Khách được vào thùng rác; `/bills/:id/cancel` hiện bị guard chặn. Ghi rõ phần route mới là placeholder, không đánh dấu hoàn tất chỉ vì đã đăng ký URL.

## 5.2. Ánh xạ 82 màn Prototype, hợp đồng và trạng thái

Nguồn tên/UC: Template 1 chương 5; chi tiết route: `src/mobile_app/docs/screen-map.md`. Các ID giữ nguyên để truy vết, kể cả màn mở rộng. FE bổ sung widget/route, ảnh và test cho từng dòng khi ghép RP2; năm trạng thái chuẩn: success/loading/empty/error/offline, áp dụng theo ngữ cảnh. MR chỉ giữ tham chiếu thiết kế.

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
| Bill | DRAFT → TRASHED → DRAFT; DRAFT → CONFIRMED → CANCELLED có guard; không hồi sinh nợ | `be_state_bill.png`; BE3 |
| Claim | Request OPEN → CLOSED; submission PENDING → APPROVED/REJECTED/SUPERSEDED; SUPERSEDED terminal | `be_state_claim.png`; BE5 |
| Transfer / batch | UNREPORTED → PENDING_CONFIRMATION → DISPUTED hoặc CONFIRMED; batch ISSUED → COMPLETED; nhánh COMPLETED_BY_NETTING | `be_state_settlement.png`; BE4 |
| OCR / client | loading → ready/partial/failed → người dùng rà/sửa; timeout ghi → uncertain → kiểm tra cùng key | `ai_state_ocr.png`, `fe_state_uncertain.png`; AI + FE |

## A.3. Khung Sequence Diagram cho đồng thời

| Ca | Lifeline và điểm khóa bắt buộc | Kết quả / minh chứng cần bổ sung |
| --- | --- | --- |
| Cùng Idempotency-Key | Client A/B → FastAPI → unique index idempotency_records → nghiệp vụ cùng transaction | Replay nguyên status/body; khác hash 409; quá 3s 409; rollback không giữ kết quả dở |
| Khai đua sửa/bỏ nháp | Thành viên → chủ → bills FOR UPDATE → requests/submissions | Nội dung đổi/bỏ nháp vô hiệu PENDING nguyên tử; không gửi được đề nghị cũ sau đó |
| Đóng request rồi duyệt | Chủ → close → review với version/content_version | PENDING hiện hành vẫn được duyệt/từ chối; confirm chặn đến khi hết OPEN/PENDING |
| Hai khoản nhận đủ cùng đợt | Hai thiết bị → batch → transfer → ledger ORDER BY id | Mỗi receipt một lần; nguồn khấu trừ ngay; đợt 2/2 chuyển COMPLETED |
| Hai đợt cùng nguồn | Hai lệnh issue → ledger lock → partial unique source_status ACTIVE | Một đợt thành công, bên kia SOURCE_ALREADY_RESERVED |
| Hủy đua phát hành | cancel/issue → bills và ledger theo thứ tự HD03/HD06 | Chỉ một chuyển hợp lệ; không vừa VOIDED vừa được giữ chỗ |

**Chờ BE:** file `be_seq_*.png`, file nguồn, mức test unit/DB/integration và log. AI bổ sung Activity HT-01; DP bổ sung HT-02 mất mạng/logout. Không ghi concurrency đã đạt khi chỉ chạy fixture tuần tự.

# Phụ lục B. Ma trận truy vết FR-001–FR-047 {#phu-luc-b}

**Cách ghi trạng thái mốc 28/11/2026:** hiện chưa tới mốc chốt, mọi dòng chờ cập nhật bằng commit/PR + lệnh/log/ngày chạy + người xác nhận. Baseline `045633c` ngày 26/11 có FE1/FE2/FE6 scaffold/mock và DP1/DP2/CI; không suy ra tích hợp BE/SQLite/AI thật hay E2E đã đạt. Phân biệt: thiết kế; fixture/mock; unit/widget; DB concurrency; tích hợp thật; E2E. FR-044 **tùy chọn, Defer**, không là điều kiện nghiệm thu mốc này.

| FR | Yêu cầu Template 1 | UC | Hợp đồng | Task phụ trách | Trạng thái / minh chứng tại 28/11 |
| --- | --- | --- | --- | --- | --- |
| FR-001 | UC-01, vào kho khách | Kho cục bộ, nhóm cần tài khoản. | Mất mạng và cách ly kho khách/tài khoản. | HD02 | DP4, FE2/FE7/FE8 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-002 | BR-07 | UI-02, UI-41 | HD02, HD04 | BE2, DP2/DP3/DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-003 | BR-07 | UI-01, UI-03, UI-41 | HD02, HD04 | BE2, DP2/DP3/DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-004 | BR-07, BR-08 | UI-60, UI-61, UI-62 | HD02, HD04 | BE2, DP2/DP3/DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-005 | BR-01, BR-03 | UI-05, UI-06 | HD03 | BE3, FE2, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-006 | BR-01, BR-07 | UI-06, UI-46, UI-47, UI-48 | HD03 | BE3, FE2, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-007 | BR-02, BR-03 | UI-07, UI-54 | HD03 | BE3, FE2, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-008 | BR-08 | UI-08 | HD05 | AI1–AI3, FE6 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-009 | BR-08 | UI-09 | HD05 | AI1–AI3, FE6 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-010 | BR-01, BR-08 | UI-09, UI-10 | HD05 | AI1–AI3, FE6 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-011 | BR-08 | UI-55 | HD05 | AI4, FE2/FE6 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-012 | UC-04, chia đồng dư | An ID01 nhận dư dù Bình ứng. | Tổng 100.000đ, kết quả ổn định theo ID. | HD03 | BE3, FE2/FE3, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-013 | BR-08 | UI-56 | HD05 | AI5, FE2/FE6, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-014 | BR-01, BR-02, BR-03 | UI-13, UI-46, UI-47 | HD03 | BE3, FE2/FE8, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-015 | BR-03 | UI-13, UI-42, UI-43 | HD03 | BE3, FE2/FE8, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-016 | BR-07 | UI-04, UI-48 | HD03 | BE3, FE2/FE8, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-017 | BR-04, BR-06 | UI-38 | HD03 | BE3, FE2/FE8, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-018 | BR-08 | UI-36 | HD07 | BE6, FE7, AI6, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-019 | UC-06, áp dụng bộ lọc | Đủ bốn trường và kết quả sau áp dụng. | Mọi kết quả thỏa toàn bộ điều kiện. | HD07 | BE6, FE7, AI6, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-020 | BR-08 | UI-37 | HD07 | BE6, FE7, AI6, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-021 | BR-02, BR-08 | UI-39 | HD07 | BE6, FE7, AI6, DP4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-022 | BR-07 | UI-18, UI-19 | HD03, HD04 | BE5, FE3 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-023 | UC-09, phản hồi lời mời | Chấp nhận và từ chối có kết quả khác nhau. | Chỉ chấp nhận tạo thành viên, gửi lại không trùng. | HD03, HD04 | BE5, FE3 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-024 | BR-01 | UI-42, UI-43 | HD03, HD04 | BE5, FE3 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-025 | BR-01 | UI-14, UI-15 | HD03, HD04 | BE5, FE3 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-026 | BR-01, BR-02 | UI-16, UI-17, UI-66, UI-67 | HD03, HD04 | BE5, FE3 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-027 | BR-04, BR-06 | UI-22 | HD06 | BE4, FE4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-028 | BR-04, BR-07 | UI-23 | HD06 | BE4, FE4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-029 | BR-04 | UI-24 | HD06 | BE4, FE4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-030 | BR-04, BR-05 | UI-24, UI-25 | HD06 | BE4, FE4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-031 | BR-05 | UI-25 | HD06 | BE4, FE4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-032 | BR-04, BR-06 | UI-26 | HD06 | BE4, FE4 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-033 | BR-07, BR-08 | UI-27, UI-28 | HD06 | BE7, FE5 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-034 | BR-07, BR-08 | UI-29, UI-30, UI-31 | HD06 | BE7, FE5 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-035 | BR-06, BR-08 | UI-32 | HD06 | BE7, FE5 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-036 | BR-06 | UI-33 | HD01, HD06 | BE4, FE5, DP2 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-037 | BR-04, BR-06 | UI-34, UI-49, UI-50, UI-51, UI-64 | HD01, HD06 | BE4, FE5, DP2 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-038 | BR-06 | UI-35 | HD01, HD06 | BE4, FE5, DP2 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-039 | BR-06 | UI-61, UI-62 | HD01, HD06 | BE4, FE5, DP2 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-040 | BR-07, BR-08 | UI-40, UI-42, UI-43 | HD02, HD06 | BE7, DP5 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-041 | BR-07 | UI-40 | HD02, HD06 | BE7, DP5 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-042 | BR-07 | UI-59, UI-60 | HD02, HD03, HD04, HD06, HD07 | BE2 và mọi API/client | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-043 | UC-04/18, timeout | Kiểm tra kết quả trước gửi lại. | Mô phỏng timeout sau khi ghi nhận và idempotency. | HD01, HD03, HD04, HD06 | BE3/BE4/BE5, DP2/DP6, FE | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-044 | BR-08 | UI-36 | HD07 | BE6, FE7, DP4 (Defer) | Tùy chọn — Defer, ngoài nghiệm thu mốc 28/11 |
| FR-045 | UC-20, 1–5 | Bỏ/khôi phục giữ ID, nội dung và công nợ; bản vừa xác nhận không còn được bỏ như nháp. | HD02, HD03 | BE3, DP4, FE8 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-046 | UC-21, 1–5 | H01 giữ bản gốc, số dư về 0, tổng chi An còn 60.000đ; danh sách và Cá nhân mở đúng trạng thái mới. | HD03, HD06 | BE3/BE4, FE8 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |
| FR-047 | UC-21, 2a–2c | Trong đợt/chờ nhận bị chặn; đã thực nhận chỉ đi luồng hoàn mở rộng. | HD03, HD06 | BE3/BE4, FE8 | Chờ cập nhật: mức kiểm chứng, commit, lệnh/log, ngày và người xác nhận |

RP2 chỉ đổi trạng thái sau khi có minh chứng, rà chéo và xác nhận của người phụ trách. Chữ ký và % đóng góp ở Chương 1 cũng cần xác nhận riêng.
