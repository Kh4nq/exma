---
title: SOFTWARE DESIGN (Phần Backend & Cơ sở dữ liệu — BE)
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

# ExMa – Phần Đóng góp Backend & Cơ sở dữ liệu (BE1 – BE8)

Bản **RP2 phần Backend của Võ Đình Trường (24120234), vai BE**, lập ngày 27/11/2026 để ghép nối với bản RP1 của FE (`NguyenLeMinhQuan_report.md`). Toàn bộ mã nguồn Backend nằm tại `src/backend/`, tuân thủ `docs/tasks/HD01.md`–`HD07.md` và `docs/tasks/template2-work-packages.md`.

---

# 1. Bảng đánh giá thành viên (Phần BE) {#chuong-1}

| MSSV | Họ tên | Vai trò | Phạm vi phụ trách | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120234 | Võ Đình Trường | Backend và cơ sở dữ liệu (BE) | BE1 – BE8: Kiến trúc FastAPI, PostgreSQL (20 bảng, 4 migration), Auth/OTP/JWT, Bộ chia VND & Hóa đơn, Sổ nguồn & Tất toán HD06, Nhóm & Khai phần, Tra cứu/Thống kê, QR Private/FCM, Docker/HTTPS/Backup-Restore | |

---

# 2. Mô hình quan niệm {#chuong-2}

## 2.1. Sơ đồ EER ngữ nghĩa (BE)

![Sơ đồ EER ngữ nghĩa Backend](../images/VoDinhTruong/be_eer_conceptual.png)

Nguồn sơ đồ: [be_eer_conceptual.mmd](../images/VoDinhTruong/be_eer_conceptual.mmd).

| Nhóm thực thể | Quan hệ và bất biến ngữ nghĩa | Nguồn |
| --- | --- | --- |
| 1. Tài khoản, OTP Challenge, Nhóm, Thành viên, Lời mời | Một `User` có `0..N` `EmailChallenge`; lời mời ở trạng thái `PENDING` **chưa** tạo `GroupMember`, chỉ khi `ACCEPTED` mới ghi thành viên; chủ nhóm không có quyền duyệt hóa đơn của thành viên khác. | HD04 |
| 2. Hóa đơn, Dòng hàng, Phân bổ phần hưởng | Trong MVP `payer_id = owner_id`; tổng phân bổ trên mỗi `BillItem` luôn bằng `line_total_vnd`; hóa đơn `PERSONAL` chỉ cho phép `owner_id` hưởng. | HD01, HD03 |
| 3. Yêu cầu khai phần & Đề nghị khai | `ClaimRequest` (`OPEN` / `CLOSED`) và `ClaimSubmission` (`PENDING` / `APPROVED` / `REJECTED` / `SUPERSEDED`); dữ liệu khai phần khi chưa `CONFIRMED` **không** sinh nghĩa vụ nợ. | HD03, HD04 |
| 4. Sổ nguồn nghĩa vụ (`ObligationLedger`) | Chỉ phát sinh nguyên tử khi `Bill` chuyển `CONFIRMED`; không có tự nợ (`debtor_id <> creditor_id`); luôn thỏa `original - paid_settled - netted_settled = remaining >= 0`. | HD06 |
| 5. Đợt tất toán, Giữ chỗ nguồn, Khoản chuyển, Phân bổ & Nhận đủ | Mỗi `ObligationLedger` chỉ có tối đa **một** bản ghi `SettlementBatchSource` ở trạng thái `ACTIVE`; báo chuyển (`PENDING_CONFIRMATION`) chưa trừ nợ; xác nhận nhận đủ sinh tối đa 1 `PaymentReceipt` và khấu trừ `remaining_amount_vnd` ngay lập tức. | HD06 |
| 6. Hồ sơ nhận tiền, Thiết bị FCM & Thông báo | Mỗi `User` có `0..1` `PaymentProfile` (QR lưu private theo quyền); `Notification` chống trùng bằng `event_dedup_key`; gửi FCM bất đồng bộ sau commit. | HD06 |
| 7. Khóa chống trùng (`IdempotencyRecord`) | Khóa duy nhất `(actor_user_id, http_method, request_path, idempotency_key)` kèm `request_hash` SHA-256 và snapshot kết quả để replay an toàn khi timeout. | HD01, HD03 |

---

# 3. Thiết kế kiến trúc {#chuong-3}

## 3.2.3. C4 Level 3 — Kiến trúc Backend (`src/backend/`)

![C4 Level 3 — Kiến trúc Modular Monolith Backend](../images/VoDinhTruong/be_c4_l3_backend.png)

Nguồn sơ đồ: [be_c4_l3_backend.mmd](../images/VoDinhTruong/be_c4_l3_backend.mmd).

Hệ thống Backend được tổ chức theo mô hình **Modular Monolith FastAPI + PostgreSQL 16**, đóng gói bằng Docker và chạy sau Caddy Reverse Proxy (HTTPS). Bốn service logic trong đề xuất ban đầu được ánh xạ thành các feature module dùng chung tầng lõi (`app/core/`, `app/database.py`, `app/models.py`):

| Module trong `app/features/` | Vai trò & Trách nhiệm | Đường dẫn chính |
| --- | --- | --- |
| `auth` (BE2) | Đăng ký, đăng nhập, OTP 6 số (hạn 300s, tối đa 5 lần thử, cooldown 60s), Argon2, JWT HS256, `get_current_user` guard, `EmailSender` adapter | `app/features/auth/` |
| `bills` (BE3) | `ExactQuantity` (`NUMERIC(12,4)`), chia đồng dư `+1đ` theo `beneficiary_id` ASCII tăng dần, CRUD nháp, xác nhận nguyên tử, thùng rác, hủy có điều kiện | `app/features/bills/` |
| `groups` (BE5) | Tạo/xem nhóm, mời thành viên (`PENDING -> ACCEPTED/DECLINED`), mở/đóng `claim_requests`, gửi & duyệt/từ chối `claim_submissions` | `app/features/groups/` |
| `settlements` (BE4) | Bộ tính thuần `compute_settlement_plan` (2 vòng trực tiếp/gián tiếp), xem trước & phát hành theo `source_snapshots`, báo chuyển, khiếu nại, nhận đủ | `app/features/settlements/` |
| `search_stats` (BE6) | Chuẩn hóa bỏ dấu, tìm kiếm 3 tầng + `pg_trgm`, lịch sử giá tách theo `unit`, thống kê tháng loại hóa đơn hủy | `app/features/search_stats/` |
| `notifications` (BE7) | Hồ sơ nhận tiền, upload/truy xuất ảnh QR private, đăng ký FCM token, lưu thông báo dedup & `FcmSender` adapter sau commit | `app/features/notifications/` |

### Ranh giới Transaction & Xử lý lỗi gửi thông báo

1. Mọi thao tác ghi đều chạy trong một transaction PostgreSQL duy nhất; nếu kiểm tra quyền, `expected_version` hoặc `Idempotency-Key` thất bại thì rollback toàn bộ.
2. Thông báo trong bảng `notifications` được ghi cùng transaction nghiệp vụ qua `persist_notifications()` (chống trùng theo `event_dedup_key`).
3. Việc gửi Email OTP (`EmailSender`) và đẩy FCM (`FcmSender`) luôn thực hiện **sau `db.commit()`** trong khối `try/except`: lỗi từ dịch vụ ngoài chỉ ghi log cảnh báo (đã che dữ liệu nhạy cảm) và **không bao giờ rollback** giao dịch tài chính đã commit.

## 3.3.5. Design Patterns áp dụng phía Backend

| Pattern | Cách hiện thực trong `src/backend/` | Mục tiêu đảm bảo |
| --- | --- | --- |
| **Adapter / Strategy** | `EmailSender` (`ConsoleEmailAdapter` / `SmtpEmailAdapter`) và `FcmSender` (`ConsoleFcmAdapter` / `FirebaseFcmAdapter`) | Chạy kiểm thử/dev hoàn toàn độc lập không cần SMTP/Firebase thật, chuyển prod qua `APP_ENV`. |
| **Optimistic Concurrency** | Cột `version` (và `content_version` trên `bills`) kiểm tra `expected_version` trước mọi cập nhật; lệch trả `409 VERSION_CONFLICT` | Chống ghi đè im lặng khi nhiều thiết bị thao tác cùng bản nháp, chuyển khoản hoặc đề nghị khai. |
| **Unit of Work + Pessimistic Lock** | Khóa `SELECT ... FOR UPDATE` đúng thứ tự (`settlement_batches` → `transfer_items` → `obligation_ledger ORDER BY id ASC`) | Chống deadlock và race condition khi phát hành trùng nguồn hoặc 2 khoản nhận đủ chạy song song. |
| **Idempotency Snapshot** | `app/core/idempotency.py` lưu hash SHA-256 + response `2xx` vào `idempotency_records` trong cùng transaction | Gọi lặp khi timeout trả lại đúng kết quả cũ, không tạo nợ hoặc cộng tiền lần 2. |

## 3.4. Kết quả đo kiểm NFR-12 (BE8 — Sao lưu & Phục hồi)

Cấu hình triển khai thực tế tại `src/backend/docker-compose.prod.yml`, `Caddyfile`, `.dockerignore`, access log JSON trong `app/main.py`, và các script `scripts/backup_db.ps1`, `scripts/backup_db.sh`, `scripts/restore_drill.py`.

**Kết quả diễn tập phục hồi thực tế (`27/11/2026`):**
- Lệnh sao lưu `.\scripts\backup_db.ps1` tạo dump nén `pg_dump -Fc` kèm checksum SHA-256 thành công.
- Phục hồi thử qua `pg_restore` vào DB cô lập `exma_restore_drill` và đối chiếu số liệu với DB nguồn `fastapidb`:
  - Số bản ghi khớp 100%: `users=4`, `groups=1`, `group_members=3`, `bills=3`, `bill_items=5`, `item_allocations=7`, `obligation_ledger=2`.
  - Tổng sổ khớp 100%: `SUM(bills.total_amount_vnd) = 1,100,000đ`, `SUM(obligation_ledger.remaining_amount_vnd) = 270,000đ`.
  - Bất biến sổ nguồn: `ledger_invariant_violations = 0`.

---

# 4. Thiết kế dữ liệu {#chuong-4}

## 4.1.1. PostgreSQL ERD vật lý (BE)

Nguồn sơ đồ trạng thái & đồng thời kèm theo trong `docs/reports/template2/images/VoDinhTruong/`:
- `be_eer_conceptual.mmd` — Sơ đồ thực thể quan hệ mức quan niệm.
- `be_c4_l3_backend.mmd` — Sơ đồ thành phần Modular Monolith Backend.

Schema vật lý được quản lý hoàn toàn bằng Alembic qua 4 bản migration đã kiểm chứng `upgrade` / `downgrade`:
1. `0001_initial_schema.py`: Khởi tạo 19 bảng cốt lõi thuộc 5 nhóm.
2. `0002_add_group_description.py`: Thêm cột `description TEXT NULL` cho bảng `groups`.
3. `0003_search_indexes.py`: Bật extension `pg_trgm`, tạo GIN index `ix_bill_items_normalized_name_trgm`, `ix_bill_items_category_price`, `ix_bills_status_purchase_date`.
4. `0004_device_tokens.py`: Tạo bảng `device_tokens` cho FCM push notification.

## 4.2.2. Đặc tả đầy đủ 5 nhóm bảng PostgreSQL (20 bảng)

| Nhóm | Bảng | Ràng buộc & Chỉ mục trọng yếu |
| --- | --- | --- |
| **1. Tài khoản & Nhóm** | `users`, `email_challenges`, `groups`, `group_members`, `group_invitations` | `users.email` UNIQUE; `email_challenges` CHECK `purpose IN ('REGISTER','LOGIN')`, `attempts >= 0`; `group_members` UNIQUE `(group_id, user_id)`, CHECK `role IN ('OWNER','MEMBER')`; `group_invitations` CHECK `status IN ('PENDING','ACCEPTED','DECLINED')`. |
| **2. Hóa đơn & Khai phần** | `bills`, `bill_items`, `item_allocations`, `claim_requests`, `claim_submissions` | `bills` CHECK `payer_id = owner_id`, `scope`/`group_id` nhất quán, `version >= 1`, `content_version >= 1`; `bill_items` `NUMERIC(12,4)` `quantity > 0`, GIN `pg_trgm` trên `normalized_name`; `item_allocations` UNIQUE `(bill_item_id, beneficiary_id)`; `claim_submissions` lưu `bill_content_version` và `selected_item_ids_json`. |
| **3. Sổ nguồn** | `obligation_ledger` | UNIQUE `(bill_id, debtor_id)`; CHECK `debtor_id <> creditor_id` (không tự nợ); CHECK `original_amount_vnd - paid_settled_vnd - netted_settled_vnd = remaining_amount_vnd` và `remaining_amount_vnd >= 0`. |
| **4. Tất toán & Nhận đủ** | `settlement_batches`, `settlement_batch_sources`, `transfer_items`, `transfer_source_allocations`, `payment_receipts` | Partial Unique Index `uq_active_source_reservation` trên `settlement_batch_sources(obligation_id) WHERE source_status = 'ACTIVE'`; `transfer_source_allocations` UNIQUE `(transfer_id, obligation_id)`; `payment_receipts` UNIQUE `(transfer_id)`. |
| **5. Hồ sơ nhận tiền & Hạ tầng** | `payment_profiles`, `device_tokens`, `notifications`, `idempotency_records` | `payment_profiles` UNIQUE `(user_id)`; `device_tokens` UNIQUE `(fcm_token)`, CHECK `platform IN ('ANDROID','IOS','WEB')`; `notifications` UNIQUE `(event_dedup_key)`; `idempotency_records` UNIQUE `(actor_user_id, http_method, request_path, idempotency_key)`. |

Mọi khóa ngoại tài chính đều dùng `ondelete="RESTRICT"` để bảo toàn lịch sử kế toán.

---

# Phụ lục A. Endpoint, State Machine và Kịch bản đồng thời {#phu-luc-a}

## A.1. Danh mục Endpoint `/api/v1` đã triển khai

| Nhóm | Endpoint chính | Quyền & Cơ chế an toàn |
| --- | --- | --- |
| **Health** | `GET /health`, `GET /api/v1/health` | Public; kiểm tra kết nối PostgreSQL (`SELECT 1`). |
| **Auth & Users (BE2)** | `POST /auth/register`, `/auth/login`, `/auth/verify-otp`, `/auth/resend-otp`, `/auth/logout`; `GET /users/me`, `/users/lookup` | OTP 6 số lưu SHA-256; chỉ cấp JWT tại `verify-otp`; các route `/users/*` yêu cầu JWT. |
| **Bills (BE3)** | `GET /bills` (`data.items`), `POST /bills`, `GET /bills/{id}`, `PUT`/`PATCH /bills/{id}`, `POST /bills/{id}/confirm`, `/trash`, `/restore`, `/cancel`, `GET /bills/{id}/cancel-preview` | JWT; chỉ `owner_id` được sửa/xác nhận/bỏ/khôi phục/hủy; `Idempotency-Key` & `expected_version`. |
| **Groups & Claims (BE5)** | `POST`/`GET /groups`, `GET /groups/{id}`, `POST /groups/{id}/invitations`, `GET /invitations`, `POST /invitations/{id}/accept`, `/decline`; `POST /bills/{id}/claim-requests`, `/close`, `GET /bills/{id}/claims`, `POST /claim-requests/{id}/proposals`, `POST /claim-proposals/{id}/review` | JWT; chỉ chủ hóa đơn duyệt/từ chối đề nghị; sửa/bỏ nháp tự đóng claim `OPEN` và chuyển `PENDING -> SUPERSEDED`; `confirm` chặn khi còn claim `OPEN`/`PENDING`. |
| **Search & Stats (BE6)** | `GET /items/search`, `GET /items/price-history`, `GET /stats/monthly` | JWT; áp quyền xem và lọc `CONFIRMED` trước khi trả kết quả; tách nhóm theo `unit`. |
| **Debts & Settlements (BE4)** | `GET /debts/summary`, `POST /settlements/preview`, `POST /settlements`, `GET /settlements`, `GET /settlements/{batch_id}`, `POST /transfers/{id}/report-paid`, `/dispute`, `/confirm-received` | JWT; kiểm `source_snapshots`, khóa `FOR UPDATE` chống giữ chỗ trùng và race condition. |
| **QR Private & Notifications (BE7)** | `GET`/`PUT /users/me/payment-profile`, `POST`/`DELETE /users/me/payment-profile/qr`, `GET /transfers/{id}/payment-info`, `/recipient-qr`; `POST`/`DELETE /devices/fcm-token`, `GET /notifications`, `POST /notifications/{id}/read`, `/read-all` | JWT; ảnh QR trả binary với `Cache-Control: private, no-store` (ngoài quyền trả `404`); thông báo gửi FCM sau commit. |

## A.2. Sơ đồ State Machine (BE3, BE4, BE5)

1. **Hóa đơn (`Bill`):** [be_state_bill.mmd](../images/VoDinhTruong/be_state_bill.mmd)

![State Machine Hóa đơn](../images/VoDinhTruong/be_state_bill.png)

2. **Khai – Duyệt phần (`ClaimRequest` & `ClaimSubmission`):** [be_state_claim.mmd](../images/VoDinhTruong/be_state_claim.mmd)

![State Machine Khai – Duyệt phần](../images/VoDinhTruong/be_state_claim.png)

3. **Đợt tất toán & Khoản chuyển (`SettlementBatch` & `TransferItem`):** [be_state_settlement.mmd](../images/VoDinhTruong/be_state_settlement.mmd)

![State Machine Đợt tất toán & Khoản chuyển](../images/VoDinhTruong/be_state_settlement.png)

## A.3. Xử lý đồng thời (Sequence Diagram)

![Sequence Diagram Xử lý đồng thời nhận đủ](../images/VoDinhTruong/be_seq_concurrency.png)

Nguồn sơ đồ: [be_seq_concurrency.mmd](../images/VoDinhTruong/be_seq_concurrency.mmd).

- **Cùng `Idempotency-Key`:** Trả lại response đã lưu nếu `request_hash` trùng; trả `409 IDEMPOTENCY_KEY_REUSED` nếu khác payload; rollback nghiệp vụ không lưu bản ghi `COMPLETED`.
- **Khai đua sửa/bỏ nháp:** `update_draft` và `trash_draft` khóa `bills FOR UPDATE` và đóng/vô hiệu toàn bộ `OPEN` request / `PENDING` submission trong cùng transaction.
- **Hai đợt cùng nguồn:** Khóa `obligation_ledger ORDER BY id ASC FOR UPDATE` kết hợp partial unique index `uq_active_source_reservation`; đợt thứ hai nhận `409 SOURCE_ALREADY_RESERVED`.
- **Hai giao dịch `confirm-received` cùng đợt:** Khóa `settlement_batches` trước, rồi `transfer_items`, rồi `obligation_ledger ORDER BY id ASC`, kết hợp `UNIQUE(transfer_id)` trên `payment_receipts` để mỗi khoản chỉ khấu trừ đúng một lần.

---

# Phụ lục B. Minh chứng kiểm chứng thực tế Backend {#phu-luc-b}

## B.1. Lệnh tái lập và kết quả đã chạy (`27/11/2026`)

```powershell
cd src/backend
docker compose up -d --build
docker compose exec -T web alembic upgrade head
docker compose exec -T web python -m app.seed
docker compose exec -T web ruff check .
docker compose exec -T web pytest -v
```

| Hạng mục kiểm chứng | Phạm vi & Cách chạy | Kết quả thực tế |
| --- | --- | --- |
| **Migration & Seed (BE1)** | `alembic upgrade head` (`0001` → `0004`), `downgrade base`, `upgrade head`, `python -m app.seed` × 2 | Schema sạch dựng lại thành công; seed idempotent `4 users, 3 bills`. |
| **Lint & Style (CI)** | `ruff check .` trên toàn bộ `src/backend/` (kèm `ruff.toml`) | **`All checks passed!`** (0 lỗi). |
| **Unit Test bộ tính BE4** | `pytest -v` (`tests/test_be4_calculator.py`, 4 test cases theo HD06 §1.2–1.3) | **`4 passed in 0.04s`**. |
| **Kiểm thử HTTP tích hợp** | Chạy kịch bản thật qua `http://localhost:8000/api/v1` + PostgreSQL cho BE2 (13 ca), BE3 (7 ca), BE4/HD06, BE5 (9 ca), BE6 (5 ca), BE7 (5 ca) và đồng bộ FE/RP1 (6 ca) | Tất cả kịch bản đều pass (`ALL_BE2_TESTS_PASSED` … `ALL_ALIGNMENT_TESTS_PASSED`). |
| **Diễn tập Backup & Restore (BE8)** | `.\scripts\backup_db.ps1` + `pg_restore` vào `exma_restore_drill` | **`RESTORE_DRILL_PASSED`**: khớp 100% số bản ghi, tổng tiền và 0 vi phạm bất biến sổ nguồn. |

## B.2. Trạng thái hiện thực các FR phía Backend

- **Đã hoàn tất & kiểm chứng thực tế trên PostgreSQL + FastAPI:** Toàn bộ `FR-002`–`FR-007`, `FR-012`, `FR-014`–`FR-043`, `FR-045`–`FR-047` ở tầng API & CSDL (môi trường dev dùng `ConsoleEmailAdapter` và `ConsoleFcmAdapter`).
- **Ngoài phạm vi MVP / Hoãn:** `FR-044` (Defer theo quyết định nhóm), `MR-01`–`MR-07`.
- **Chưa cấu hình dịch vụ ngoài (chỉ cấu hình khi deploy Production):** SMTP server thật (BE2), Firebase Service Account JSON (BE7), Domain + `rclone` off-site remote (BE8).
