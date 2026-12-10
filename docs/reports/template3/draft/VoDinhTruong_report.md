---
title: TÀI LIỆU KIỂM THỬ (Phần Backend & Cơ sở dữ liệu — BE9–BE12)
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

# ExMa – Phần Đóng góp Kiểm thử & Hoàn thiện Backend (BE9 – BE12)

Bản **RP1 phần Backend của Võ Đình Trường (`24120234`), vai BE**, lập để ghép nối vào báo cáo Template 3 của nhóm (`docs/reports/template3/submission/report.md`) và đối chiếu chéo với vai DP (`NguyenQuocHuy`). Toàn bộ mã nguồn Backend, test tự động và kịch bản vận hành nằm tại `src/backend/`, tuân thủ `docs/tasks/HD01.md`–`HD07.md`, `docs/tasks/template3-work-packages.md`, và biên bản kiểm chứng tại `docs/git_history/template3/be_pytest_verification.md`.

---

# 1. Bảng đánh giá thành viên (Phần BE) {#chuong-1}

| MSSV | Họ Tên | Vai trò | % đóng góp | Chữ ký |
| --- | --- | --- | --- | --- |
| 24120234 | Võ Đình Trường | Backend & CSDL (BE9–BE12) | 100% | |

**Phạm vi hoàn thiện & kiểm chứng trong đợt Template 3 (`BE9` – `BE12`):**
- **BE9:** Chuẩn hóa vỏ bọc JSON (`{data, meta}`) trên toàn bộ API, gửi FCM non-blocking sau commit, bổ sung `GET /api/v1/transfers/{transfer_id}`, hoàn thiện `/items/search`, `/items/price-history` và `/stats/monthly`, đối chiếu khớp 100% với `DioApiClient` của Mobile.
- **BE10:** Kiểm chứng migration `0005_ledger_qr_claims_hardening.py` (`upgrade head → downgrade -1 → upgrade head`) trên PostgreSQL 16 Docker; kiểm tra ràng buộc `uq_active_source_reservation`, `ck_batch_sources_reserved_pos`, bù trừ chéo, bảo mật QR và ma trận quyền.
- **BE11:** Tự động hóa `alembic upgrade head` và cài `postgresql-client` trong `Dockerfile`, ghim `sqlalchemy>=2.0.30,<2.1.0`, mở rộng che log nhạy cảm (gồm đường dẫn QR cả `/` Linux lẫn `\` Windows) trong `app/core/redaction.py`, hoàn thiện `backup_db.ps1`/`.sh` (checksum `.sha256` + giữ 30 bản theo `NFR-12`) & `restore_drill.py` (17 bảng, lọc `SET transaction_timeout` PG 17→16), viết `scripts/reset_demo_seed.py --reset` (`0.513s`), và bổ sung `.gitignore` cho `src/backend/backups/`.
- **BE12:** Xây dựng `tests/conftest.py` (DB test cô lập `exma_test`, ép `pytest.fail` khi `CI=true`/`APP_ENV=test` thiếu DB) khởi tạo **31 test tích hợp & đồng thời trên PostgreSQL 16 thật** (6 module) + 22 unit tests (**53/53 Passed** tại mốc chốt `BE12` PR #23), sau đó đồng bộ `main` (+2 ca tích hợp) và bổ sung 4 ca `TestSmtpEmailAdapter` đạt **59/59 Passed** (**33** ca tích hợp PostgreSQL 16 + **26** ca unit tests) trên CI GitHub Actions (`run 48548787517`, `14.34s`), diễn tập thành công `RESTORE_DRILL_PASSED`, đồng bộ CI `postgres:16` từ PR #22, xuất `be_pytest_verification.md` và đặc tả 12 Test Cases phụ trách chính.

---

# 2. Kế hoạch kiểm thử — Phần Backend (BE9 – BE12) {#chuong-2}

## 2.1. Kỹ thuật kiểm thử áp dụng (Bổ sung phần Backend cho Mục 2.1)

| Kỹ thuật | Cách áp dụng thực tế trong `src/backend/tests/` | Mục tiêu bảo đảm |
| --- | --- | --- |
| **Kiểm thử hộp đen (EP, BVA, Decision Table, State)** | Phân vùng & giá trị biên cho scope `PERSONAL`/`DIRECT`/`GROUP`, số thập phân `NUMERIC(12,4)` (`0.3333 × 10001`), OTP sai lần 5, cooldown 60s, năm thống kê `< 1970`, khoảng ngày/giá đảo ngược (`422`); bảng quyết định quyền `OWNER`/`MEMBER` và thứ tự chặn hủy `2c > 2b > 2a`. | Đảm bảo mọi đầu vào biên, chuyển trạng thái `Bill`, `ClaimRequest`, `SettlementBatch`, `TransferItem` khớp `HD01`–`HD07`. |
| **Kiểm thử đồng thời (`Concurrency Testing`)** | Dùng `ThreadPoolExecutor` với các session PostgreSQL độc lập để kiểm thử khóa bi quan `SELECT ... FOR UPDATE` theo thứ tự chuẩn (`settlement_batches` → `transfer_items` → `obligation_ledger ORDER BY id ASC`) và Partial Unique Index `uq_active_source_reservation`. | Chặn deadlock và race condition khi 2 đợt giữ trùng nguồn (`409`), xác nhận 2 khoản cùng lúc (`2/2 COMPLETED`), hoặc đua tranh `cancel` vs `issue_settlement`. |
| **Kiểm thử chống trùng (`Idempotency Testing`)** | Gửi lặp request với cùng `Idempotency-Key` trong TTL 7 ngày (kiểm tra header `X-Idempotent-Replayed: true` và chỉ ghi 1 bản ghi `obligation_ledger`/`payment_receipts`), và gửi khác body để kiểm tra `409 IDEMPOTENCY_PAYLOAD_MISMATCH`. | Ngăn ghi nợ hoặc khấu trừ tiền 2 lần khi mạng di động timeout và gửi lại yêu cầu. |
| **Kiểm thử bảo mật, QR & Che Log (`Security & Redaction`)** | Kiểm tra `can_view_bill` ẩn nháp kín (`404`), chặn Path Traversal và đoán URL QR/profile (`403`/`404`), kiểm tra `SensitiveLogRedactionFilter` và `RedactingFormatter` với cả đường dẫn `/` và `\`. | Bảo vệ dữ liệu tài chính riêng tư và không lộ mật khẩu, OTP, JWT, `fcm_token`, STK hay đường dẫn QR trong log. |
| **Diễn tập phục hồi CSDL (`Backup & Restore Drill`)** | Dump PostgreSQL 16 qua `scripts/backup_db.ps1`, kiểm chứng SHA-256, phục hồi sang DB cô lập `exma_restore_drill` bằng `scripts/restore_drill.py` và đối chiếu 17 bảng + bất biến sổ nguồn. | Chứng minh đáp ứng `NFR-12` (`RPO <= 24h`, `RTO <= 4h`, 0 vi phạm bất biến `obligation_ledger`). |

## 2.2. Đối tượng kiểm thử & Các hạng mục hoàn thiện mới ở `BE9` – `BE12` (Bổ sung Mục 2.2)

### Đối chiếu tài liệu & ranh giới hợp đồng (`BE`)
- Đã rà soát đối chiếu 100% mô hình vật lý 20 bảng (`app/models.py`, Alembic `0001`–`0005`), bộ hợp đồng `HD01`–`HD07` và lớp mạng Mobile (`src/mobile_app/lib/core/network/dio_api_client.dart`).
- Toàn bộ endpoint `2xx` đều trả `{"data": {...}, "meta": {"request_id", "server_time"}}` (không còn endpoint trả `data` là mảng trần); toàn bộ lỗi `4xx`/`5xx` trả `{"error": {"code", "message", "field_errors", "details", "request_id"}}`.

### Các hạng mục đã hoàn thiện & bổ sung trong `BE9` – `BE12`

| Gói | Hạng mục đã thực hiện & vá thêm | Tệp nguồn & Minh chứng |
| --- | --- | --- |
| **BE9** | Kiểm chứng vỏ bọc JSON object cho `/notifications`, `/items/search`, `/items/price-history`, `/stats/monthly`, `/stats/monthly/items`; bổ sung `GET /transfers/{id}`; đối chiếu 100% DTO với `DioApiClient`, `RemoteNotificationRepository`, `SearchStatsRepository`; kiểm chứng lỗi FCM không rollback DB commit. | `app/core/envelope.py`, `app/features/{notifications,search_stats,settlements}/`, `tests/test_notifications_qr_idempotency.py`, `tests/test_search_stats.py` |
| **BE10** | Chạy thực tế `alembic upgrade head → downgrade -1 → upgrade head` trên Docker PostgreSQL 16 xác nhận DDL migration `0005` (`netted_amount_vnd`, `ck_batch_sources_reserved_pos`, `report_note`, `dispute_reason`) và Partial Unique Index `uq_active_source_reservation`; kiểm chứng cô lập `/debts/summary`, bù trừ `COMPLETED_BY_NETTING`, bảo mật QR và `can_view_bill`. | `alembic/versions/0005_ledger_qr_claims_hardening.py`, `app/core/permissions.py`, `app/core/qr_storage.py`, `tests/test_settlements_ledger.py` |
| **BE11** | Sửa `Dockerfile` (`COPY scripts ./scripts`, `CMD` tự chạy `alembic upgrade head` trước `uvicorn`, cài `postgresql-client`); ghim `sqlalchemy>=2.0.30,<2.1.0` trong `requirements.txt`; mở rộng `_QR_PATH_RE` trong `redaction.py` bắt cả `/` và `\` Windows; sửa `SmtpEmailAdapter` & `get_email_sender` bật SMTP cho cả `staging`/`production` khi có `SMTP_HOST`/`SMTP_USER` và tách `SMTP_SSL` (`465`) với `STARTTLS` (`587`) (`app/config.py`, `.env.example`); cập nhật `backup_db.ps1`/`.sh` (kiểm `.sha256`, giữ 30 bản) & `restore_drill.py` (17 bảng + cột `0005` + lọc `SET transaction_timeout`); viết `scripts/reset_demo_seed.py --reset` (`0.513s`); thêm `src/backend/backups/`, `*.dump`, `*.dump.sha256` vào `.gitignore`. | `src/backend/Dockerfile`, `requirements.txt`, `app/config.py`, `app/features/auth/email_adapter.py`, `.env.example`, `app/core/redaction.py`, `scripts/*`, `.gitignore` |
| **BE12** | Viết `tests/conftest.py` (tạo DB test riêng `exma_test`, truncate 20 bảng giữa mỗi ca, ép `pytest.fail` khi `CI=true` hoặc `APP_ENV=test` thiếu DB) + **31 ca tích hợp & đồng thời PostgreSQL 16** ban đầu trên 6 module (hiện tổng bộ Backend đạt **59/59 Passed** trên CI gồm **33** ca tích hợp + **26** ca unit tests sau khi đồng bộ `main` và thêm 4 ca `TestSmtpEmailAdapter`) (`test_auth.py`, `test_bills_cancel.py`, `test_groups_claims.py`, `test_settlements_ledger.py`, `test_search_stats.py`, `test_notifications_qr_idempotency.py`); hợp nhất nhánh với PR #22 (CI `postgres:16`); lập biên bản `be_pytest_verification.md`. | `src/backend/tests/*.py`, `docs/git_history/template3/be_pytest_verification.md` |

---

# 3. Đặc tả và kết quả Test Case — 12 Test Case phụ trách chính của BE {#chuong-3}

## 3.1. Danh sách 12 Test Case phụ trách chính (Mục 3.1)

| STT | Tên test case | Đối tượng test | Ý nghĩa |
| --- | --- | --- | --- |
| **TC-09** | Cưỡng chế phạm vi `PERSONAL` không cho phép người hưởng khác chủ hóa đơn hoặc gắn `group_id` | API Lập hóa đơn (`POST /api/v1/bills`) | Bảo vệ tính cô lập hóa đơn cá nhân theo `HD03 §1.2`, chặn phát sinh nghĩa vụ nợ ngoài phạm vi (`422 INVALID_BENEFICIARY_SCOPE`). |
| **TC-10** | Quyền đọc `can_view_bill` nhất quán giữa danh sách và chi tiết hóa đơn | API Kho hóa đơn (`GET /bills`, `GET /bills/{id}`) | Ngăn lộ bản nháp chưa mở khai phần, nháp Thùng rác hoặc đoán UUID hóa đơn của người khác (`404 NOT_FOUND`). |
| **TC-11** | Gửi lặp yêu cầu xác nhận hóa đơn cùng `Idempotency-Key` và phát hiện sai khác payload | Cơ chế `Idempotency-Key` trên `POST /bills/{id}/confirm` | Đảm bảo mạng chập chờn không sinh nợ hai lần (`X-Idempotent-Replayed: true`) và chặn tái sử dụng key sai payload (`409`). |
| **TC-18** | Chặn thành viên thường (`MEMBER`) sửa thông tin nhóm hoặc mời người mới và chặn mời trùng thành viên | Phân quyền Nhóm & Lời mời (`PATCH /groups/{id}`, `POST /invitations`) | Bảo vệ ma trận quyền `FR-042` (`403 FORBIDDEN`) và ngăn tạo lời mời trùng cho thành viên đang hoạt động (`409 ALREADY_MEMBER`). |
| **TC-20** | Tăng `content_version` vô hiệu hóa đề nghị chờ (`SUPERSEDED`) và chặn gửi đề nghị trễ | Khai phần nhóm (`PUT /bills/{id}`, `POST /bills/{id}/claims/submit`) | Đảm bảo thành viên không gửi hoặc duyệt phần dựa trên danh sách món cũ hoặc sau khi hóa đơn đã `CONFIRMED` (`409`). |
| **TC-22** | Bù trừ nợ chéo 3 bên, chặn `MEMBER` phát hành nhóm và chặn 2 đợt đồng thời chiếm trùng nguồn | Tất toán nhóm & Khóa giữ chỗ (`POST /settlements`, `GET /debts/summary`) | Chứng minh không trừ sớm số dư khi mới `ISSUED`, cưỡng chế quyền `OWNER` (`403`) và index `uq_active_source_reservation` (`409`). |
| **TC-23** | Phát hành tất toán khi nợ chéo triệt tiêu hoàn toàn về `0đ` | Luồng Zero-Netting (`POST /settlements`) | Đảm bảo chuyển thẳng `COMPLETED_BY_NETTING`, gắn đủ `SettlementBatchSource` và không sinh chuyển khoản/phiếu thu `0đ` giả. |
| **TC-24** | Lưu hồ sơ nhận tiền, giữ nguyên QR khi sửa STK, tải QR private và chặn truy cập trái phép | Hồ sơ nhận tiền & Ảnh QR private (`/payment-profile`, `/recipient-qr`) | Bảo vệ ảnh QR nhạy cảm (`200` cho bên trả liên quan, `403`/`404` ngoài quyền), chống Path Traversal và không mất QR khi sửa STK. |
| **TC-26** | Xác nhận nhận đủ `1/2` khoản chuyển khấu trừ tức thì nợ người trả và giữ nguyên nợ khi `DISPUTED` | Đối soát thanh toán (`POST /transfers/{id}/confirm-received`, `/dispute`) | Kiểm chứng bất biến khấu trừ tức thì theo từng khoản xác nhận (`ISSUED 1/2`) và bảo toàn nợ khi có tranh chấp. |
| **TC-27** | Hai giao dịch xác nhận đồng thời dưới khóa `FOR UPDATE` và chống khấu trừ trùng bằng `Idempotency-Key` | Xử lý đồng thời `confirm-received` trên PostgreSQL 16 | Chứng minh khóa dòng theo thứ tự chuẩn đưa đợt về `COMPLETED (2/2)` an toàn, không deadlock và không khấu trừ đúp. |
| **TC-31** | Chặn hủy hóa đơn nhánh `2b` khi có khoản chuyển `PENDING_CONFIRMATION` hoặc `DISPUTED` | Hủy hóa đơn có điều kiện (`POST /bills/{id}/cancel`) | Ngăn hủy hóa đơn khi người nợ đã báo chuyển tiền hoặc đang tranh chấp (`409 BILL_HAS_PENDING_TRANSFER`). |
| **TC-32** | Chặn hủy nhánh `2c` (ưu tiên `2c > 2b > 2a`) và xử lý đua tranh hủy vs phát hành tất toán | Ưu tiên chặn hủy & Race Condition (`cancel_bill` vs `issue_settlement`) | Bảo toàn lịch sử tiền đã thực nhận (`409 BILL_HAS_CONFIRMED_RECEIPT`, không mở nhánh hoàn tiền `MR-01`) và chỉ 1 luồng thắng khi đua tranh. |

## 3.2. Đặc tả chi tiết 12 Test Case (Mục 3.2)

### TC-09 — Cưỡng chế phạm vi `PERSONAL` khi lập hóa đơn

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-09** — Cưỡng chế phạm vi `PERSONAL`: từ chối người hưởng khác chủ hóa đơn hoặc gắn `group_id != null` |
| **Related Use case** | `UC-04`; `FR-006`, `HD03 §1.2` (`Ca T2 #2`) |
| **Context** | Người dùng `An` đã đăng nhập JWT hợp lệ trên PostgreSQL 16 (`exma_test`); `Bình` thuộc nhóm chung `gid` do `An` làm thành viên. |
| **Input Data** | (1) `POST /api/v1/bills` với `scope: "PERSONAL"`, `beneficiary_ids: [binh.id]`; (2) `POST /api/v1/bills` với `scope: "PERSONAL"`, `group_id: gid`, `beneficiary_ids: [an.id]`. |
| **Expected Output** | Cả 2 yêu cầu đều bị từ chối với HTTP `422 Unprocessable Entity`, mã lỗi `INVALID_BENEFICIARY_SCOPE`, không tạo bản ghi trong `bills` hay `obligation_ledger`. |
| **Test steps** | 1. Tạo tài khoản `An`, `Bình` và nhóm `gid`.<br>2. Gọi `POST /api/v1/bills` với `scope="PERSONAL"` và người hưởng là `Bình`.<br>3. Gọi `POST /api/v1/bills` với `scope="PERSONAL"` và `group_id=gid`.<br>4. Kiểm tra mã trạng thái HTTP và body `error.code`. |
| **Actual Output** | Hàm `test_personal_scope_enforcement_and_can_view_bill` (`tests/test_bills_cancel.py`) chạy trên Docker PostgreSQL 16 trả đúng HTTP `422` và `error.code == "INVALID_BENEFICIARY_SCOPE"` cho cả hai ca. |
| **Result** | **Passed** |

---

### TC-10 — Quyền đọc `can_view_bill` nhất quán giữa danh sách và chi tiết

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-10** — Quyền đọc `can_view_bill` nhất quán: ẩn bản nháp chưa mở khai phần, nháp Thùng rác và hóa đơn ngoài quyền |
| **Related Use case** | `UC-05`; `FR-016`, `FR-042` (`Ca T2 #2`, `#3`) |
| **Context** | `An` và `Bình` cùng thuộc nhóm `gid`; `An` tạo hóa đơn nháp `GROUP` nhưng chưa mở yêu cầu khai phần (`claim_status = "NONE"`). |
| **Input Data** | JWT của `Bình` gọi `GET /api/v1/bills` và `GET /api/v1/bills/{draft_id}` (cùng `bill_id` của bản nháp kín). |
| **Expected Output** | `GET /api/v1/bills` của `Bình` trả `200` nhưng không chứa `draft_id` trong `data.items`; `GET /api/v1/bills/{draft_id}` trả HTTP `404` với `error.code = "NOT_FOUND"`. |
| **Test steps** | 1. `An` gọi `POST /api/v1/bills` tạo nháp `GROUP` `draft_id` (`claim_status="NONE"`).<br>2. `Bình` gọi `GET /api/v1/bills` và kiểm tra danh sách trả về.<br>3. `Bình` gọi trực tiếp `GET /api/v1/bills/{draft_id}`.<br>4. Đối chiếu kết quả ẩn nhất quán trên cả hai endpoint. |
| **Actual Output** | Hàm `test_personal_scope_enforcement_and_can_view_bill` (`tests/test_bills_cancel.py`) xác nhận `draft_id` vắng mặt hoàn toàn trong `GET /api/v1/bills` của `Bình` và `GET /api/v1/bills/{draft_id}` trả `404 NOT_FOUND`. |
| **Result** | **Passed** |

---

### TC-11 — Chống trùng xác nhận hóa đơn bằng `Idempotency-Key`

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-11** — Gửi lặp yêu cầu xác nhận hóa đơn cùng `Idempotency-Key` và từ chối khi tái sử dụng key khác payload |
| **Related Use case** | `UC-04`, `HT-02`; `FR-014`, `FR-043`, `NFR-05` |
| **Context** | `An` tạo xong hóa đơn nháp `DIRECT` `100.000đ` chia cho `An` và `Bình` (`version = 1`), chuẩn bị gửi `POST /api/v1/bills/{id}/confirm`. |
| **Input Data** | Header `Idempotency-Key: "idem-confirm-bill-001"`: (1) gửi `{"expected_version": 1}` lần 1; (2) gửi lặp y nguyên lần 2; (3) gửi cùng key nhưng đổi body `{"expected_version": 2}`. |
| **Expected Output** | Lần 1 trả `200`, sinh đúng `1` dòng `ObligationLedger`; lần 2 replay trả `200` kèm header `X-Idempotent-Replayed: true` và tổng `ObligationLedger` vẫn là `1`; lần 3 trả `409 IDEMPOTENCY_PAYLOAD_MISMATCH`. |
| **Test steps** | 1. Tạo nháp `DIRECT` với `An` và `Bình`.<br>2. Gửi `POST /confirm` kèm `Idempotency-Key: idem-confirm-bill-001`.<br>3. Gửi lại đúng request đó lần 2 và đếm số bản ghi `obligation_ledger`.<br>4. Gửi lại cùng key nhưng tăng `expected_version` và kiểm tra mã lỗi `409`. |
| **Actual Output** | Hàm `test_idempotency_key_replay_and_payload_mismatch` (`tests/test_notifications_qr_idempotency.py`) chạy trên PostgreSQL 16 xác nhận lần 2 có `X-Idempotent-Replayed == "true"`, đúng 1 dòng `ObligationLedger`, lần 3 trả `409 IDEMPOTENCY_PAYLOAD_MISMATCH`. |
| **Result** | **Passed** |

---

### TC-18 — Phân quyền nhóm `OWNER`/`MEMBER` và chặn mời trùng

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-18** — Chặn `MEMBER` sửa thông tin nhóm hoặc mời thành viên mới (`403`) và chặn mời trùng (`409`) |
| **Related Use case** | `UC-08`, `UC-09`; `FR-023`, `FR-042` (`Ca T2 #3`) |
| **Context** | `Chi` tạo nhóm *Nhà chung* (`OWNER`); mời `An` (`ACCEPTED` làm `MEMBER`) và `Mai` (`DECLINED` qua `/respond`). |
| **Input Data** | (1) `An` (`MEMBER`) gọi `PATCH /groups/{id}` đổi tên nhóm; (2) `An` gọi `POST /groups/{id}/invitations` mời `Mai`; (3) `Chi` (`OWNER`) mời lại `An` (đã là thành viên). |
| **Expected Output** | Hai thao tác của `An` bị chặn với HTTP `403 FORBIDDEN`; thao tác của `Chi` mời trùng `An` bị chặn với HTTP `409 ALREADY_MEMBER`. |
| **Test steps** | 1. `Chi` tạo nhóm, mời `An` và `Mai`.<br>2. `An` chấp nhận và `Mai` từ chối lời mời qua `POST /invitations/{id}/respond`.<br>3. Dùng JWT của `An` gọi `PATCH /groups/{id}` và `POST /groups/{id}/invitations`.<br>4. Dùng JWT của `Chi` gọi `POST /groups/{id}/invitations` với email của `An`. |
| **Actual Output** | Hàm `test_group_invite_accept_and_member_permission_blocks` (`tests/test_groups_claims.py`) xác nhận `An` nhận `403 FORBIDDEN` ở cả 2 API và `Chi` mời trùng `An` nhận `409 ALREADY_MEMBER`. |
| **Result** | **Passed** |

---

### TC-20 — Tăng `content_version` thành `SUPERSEDED` và chặn gửi đề nghị trễ

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-20** — Chủ HĐ sửa dòng hàng tăng `content_version` làm đề nghị chờ thành `SUPERSEDED`, và chặn gửi trễ sau sửa dòng hoặc sau `CONFIRMED` |
| **Related Use case** | `UC-10 2c`, `UC-11 6a`; `HD03 §3.1` (`Ca T2 #13`) |
| **Context** | `An` mở khai phần cho nháp nhóm `H02` (`content_version = 1`), `Bình` và `Chi` đang tương tác trên `content_version = 1`. |
| **Input Data** | (1) `An` gọi `PUT /bills/{id}` sửa tên/giá món ăn; (2) `Chi` gửi `POST /bills/{id}/claims/submit` với `expected_content_version: 1` (cũ); (3) `An` chốt hóa đơn (`POST /confirm`) rồi `Chi` gửi `claims/submit` với `expected_content_version: 2`. |
| **Expected Output** | Sau `PUT /bills/{id}`, `content_version` tăng lên `2` và các đề nghị cũ bị vô hiệu; cả 2 lượt `claims/submit` trễ (dùng version cũ hoặc sau `CONFIRMED`) đều bị chặn với HTTP `409`. |
| **Test steps** | 1. Mở khai phần trên nháp `GROUP` `content_version = 1`.<br>2. `An` sửa dòng hàng qua `PUT /api/v1/bills/{id}`.<br>3. `Chi` gửi `claims/submit` với `expected_content_version = 1`.<br>4. `An` chốt hóa đơn (`CONFIRMED`), sau đó `Chi` thử gửi `claims/submit` với `content_version` mới. |
| **Actual Output** | Hàm `test_parallel_claims_not_used_and_content_version_supersession` (`tests/test_groups_claims.py`) xác nhận `content_version` tăng từ `1` lên `2`, cả hai lần gửi trễ đều nhận HTTP `409`. |
| **Result** | **Passed** |

---

### TC-22 — Bù trừ nợ chéo 3 bên, quyền `OWNER` và chặn 2 đợt chiếm trùng nguồn

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-22** — Bù trừ nợ chéo 3 bên, giữ đúng số dư khi chưa trả, chặn `MEMBER` (`403`) và chặn 2 đợt đồng thời chiếm trùng nguồn (`409`) |
| **Related Use case** | `UC-13`, `UC-14`; `FR-027`–`032`, `BR-04`, `BR-05` (`Ca T2 #10`) |
| **Context** | Nhóm do `Chi` làm `OWNER`; `An` ứng `300k` (chia 3 cho `An`, `Bình`, `Chi`), `Bình` ứng `120k` (chia 2 cho `An`, `Bình`). |
| **Input Data** | (1) `An` (`MEMBER`) gọi `POST /api/v1/settlements`; (2) 2 thread song song thay mặt `Chi` (`OWNER`) gọi `issue_settlement` cho cùng nhóm `gid`; (3) `An` gọi `GET /api/v1/debts/summary`. |
| **Expected Output** | `An` bị chặn `403 FORBIDDEN`; trong 2 thread đồng thời của `Chi`, đúng 1 thread tạo đợt thành công (`201`) và 1 thread bị chặn `409 SOURCE_ALREADY_RESERVED`; khi đợt mới `ISSUED`, `/debts/summary` của `An` giữ nguyên `my_to_receive_vnd = 140000`. |
| **Test steps** | 1. Chốt 2 hóa đơn nhóm giữa `An`, `Bình`, `Chi`.<br>2. `An` gọi `POST /settlements` kiểm tra `403`.<br>3. Dùng `ThreadPoolExecutor(max_workers=2)` gọi đồng thời `issue_settlement` trên 2 session PostgreSQL.<br>4. Gọi `GET /debts/summary` của `An` xác nhận không trừ sớm số dư. |
| **Actual Output** | Hàm `test_cross_netting_owner_only_and_concurrent_source_reservation` (`tests/test_settlements_ledger.py`) xác nhận `An` nhận `403 FORBIDDEN`, 2 thread đồng thời trả đúng `[201, 409]`, và `sum_an["my_to_receive_vnd"] == 140000`. |
| **Result** | **Passed** |

---

### TC-23 — Tất toán khi nợ chéo triệt tiêu hoàn toàn về `0đ`

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-23** — Phát hành tất toán khi nợ chéo triệt tiêu hoàn toàn về `0đ`: chuyển thẳng `COMPLETED_BY_NETTING`, gắn đủ nguồn, không tạo nhận giả |
| **Related Use case** | `UC-14 5a`; `FR-030`, `FR-031`, `BR-04` (`Ca T2 #11`) |
| **Context** | `An` ứng `100.000đ` chia 2 cho `An`–`Bình` (`Bình` nợ `An` `50k`) và `Bình` ứng `100.000đ` chia 2 cho `An`–`Bình` (`An` nợ `Bình` `50k`). |
| **Input Data** | `An` gọi `POST /api/v1/settlements` với `{"scope": "PAIR", "counterparty_id": binh.id}`. |
| **Expected Output** | Đợt tất toán trả HTTP `201`, trạng thái chuyển thẳng `COMPLETED_BY_NETTING`, `transfers = []`, tạo đủ `2` bản ghi `SettlementBatchSource`, `0` bản ghi `PaymentReceipt`, và cả 2 `ObligationLedger` về `SETTLED` (`remaining = 0`). |
| **Test steps** | 1. Tạo và chốt 2 hóa đơn `DIRECT` cân bằng nợ chéo giữa `An` và `Bình`.<br>2. Gọi `POST /api/v1/settlements` phạm vi `PAIR`.<br>3. Truy vấn DB kiểm tra `SettlementBatchSource`, `PaymentReceipt` và `ObligationLedger`. |
| **Actual Output** | Hàm `test_zero_netting_completes_immediately_with_sources_and_no_receipts` (`tests/test_settlements_ledger.py`) xác nhận `status == "COMPLETED_BY_NETTING"`, `transfers == []`, `len(sources) == 2`, `PaymentReceipt.count() == 0`, tất cả ledger về `SETTLED` (`0đ`). |
| **Result** | **Passed** |

---

### TC-24 — Hồ sơ nhận tiền, giữ QR khi sửa STK & Bảo mật QR private

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-24** — Lưu hồ sơ nhận tiền, giữ nguyên QR khi sửa STK, tải ảnh QR private (`200`) và chặn ngoài quyền / MIME sai (`403`/`404`/`422`) |
| **Related Use case** | `UC-15`, `UC-16`; `FR-033`–`035`, `FR-042`, `NFR-02` (`Ca T2 #14`) |
| **Context** | `An` tạo hồ sơ nhận tiền và upload ảnh PNG QR; `Bình` có lệnh chuyển trả tiền cho `An`; `Stranger` là tài khoản ngoài cuộc. |
| **Input Data** | (1) `An` upload `qr.png` rồi gọi `PUT /users/me/payment-profile` đổi STK; (2) `Bình` gọi `GET /transfers/{id}` và `GET /transfers/{id}/recipient-qr`; (3) `Stranger` gọi `GET /payment-profiles/{an.id}` và `GET /transfers/{id}/recipient-qr`; (4) `An` thử upload file `evil.txt` (`text/plain`). |
| **Expected Output** | Đổi STK không làm mất `has_qr`/`qr_storage_key`; `Bình` tải đúng bytes ảnh QR (`200`); `Stranger` bị chặn `403`/`404`; upload file sai định dạng trả `422 VALIDATION_ERROR`; các unit test Path Traversal & Redaction đều pass. |
| **Test steps** | 1. `An` cập nhật hồ sơ ngân hàng và upload `qr.png`.<br>2. `An` gọi `PUT /users/me/payment-profile` đổi STK và kiểm tra `qr_storage_key` được giữ nguyên.<br>3. Tạo lệnh chuyển từ `Bình` sang `An`, cho `Bình` và `Stranger` truy cập `/recipient-qr`.<br>4. Thử upload `evil.txt` kiểm tra `422`. |
| **Actual Output** | Hai hàm `test_qr_upload_preserves_qr_on_profile_update_and_blocks_unauthorized` và `test_qr_upload_rejects_oversize_or_invalid_mime` (`tests/test_notifications_qr_idempotency.py`) cùng `TestQrPathTraversalAndRedaction` (`tests/test_core_refactor_units.py`) pass 100%. |
| **Result** | **Passed** |

---

### TC-26 — Xác nhận nhận đủ `1/2` khấu trừ tức thì & nhánh tranh chấp `DISPUTED`

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-26** — `An` xác nhận nhận đủ `1/2` (`90.000đ` của `Chi`) khấu trừ tức thì nợ của `Chi` về `0đ`, giữ nguyên nợ khi `DISPUTED` |
| **Related Use case** | `UC-18`; `FR-037`, `FR-038`, `HD06 §1.3` (`Ca T2 #7`) |
| **Context** | Trên `H01` (`360k`: `Bình` nợ `An` `180k`, `Chi` nợ `An` `90k`), `Chi` phát hành xong đợt tất toán và cả `Chi` lẫn `Bình` đã báo chuyển tiền (`PENDING_CONFIRMATION`). |
| **Input Data** | (1) `An` gọi `POST /transfers/{t_binh}/dispute` với lý do `"Chưa thấy tiền"`; (2) `Bình` báo chuyển lại; (3) `An` gọi `POST /transfers/{t_chi}/confirm-received`. |
| **Expected Output** | Khi `Chi` báo chuyển và khi `An` `dispute` `Bình`, nợ chưa đổi; ngay sau khi `An` xác nhận `t_chi`, `my_to_pay_vnd` của `Chi` trên `/debts/summary` giảm ngay về `0đ`, đợt vẫn ở `ISSUED` (`1/2`), sau đó xác nhận nốt `t_binh` đưa đợt về `COMPLETED` (`2/2`). |
| **Test steps** | 1. Tạo đợt tất toán cho `H01` có 2 lệnh chuyển (`Chi → An` `90k`, `Bình → An` `180k`).<br>2. `Chi` và `Bình` báo đã chuyển; `An` gọi `/dispute` cho `Bình`.<br>3. `Bình` báo chuyển lại; `An` gọi `/confirm-received` cho `Chi` và kiểm `/debts/summary` của `Chi`.<br>4. `An` xác nhận nốt khoản của `Bình` và kiểm trạng thái đợt + `PaymentReceipt`. |
| **Actual Output** | Hàm `test_report_paid_confirm_partial_dispute_and_concurrent_for_update` (`tests/test_settlements_ledger.py`) xác nhận nợ của `Chi` giữ `90.000đ` lúc `report-paid`, về `0đ` ngay sau khi nhận `1/2` (`status == "ISSUED"`), và sang `COMPLETED` với `2` `PaymentReceipt` sau khoản thứ 2. |
| **Result** | **Passed** |

---

### TC-27 — Khóa `FOR UPDATE` 2 khoản đồng thời & chống khấu trừ đúp bằng `Idempotency-Key`

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-27** — Hai giao dịch xác nhận 2 khoản khác nhau đồng thời dưới khóa `FOR UPDATE` đưa đợt về `COMPLETED (2/2)` và lặp cùng 1 khoản chỉ khấu trừ 1 lần |
| **Related Use case** | `UC-18`; `FR-039`, `FR-043`, `NFR-05`, `HD06 §2` (`Ca T2 #8`, `#9`) |
| **Context** | Đợt tất toán `ISSUED` có 2 lệnh chuyển `t_1` (`Bình → An`) và `t_2` (`Chi → An`) đều đang `PENDING_CONFIRMATION`. |
| **Input Data** | (1) Dùng `ThreadPoolExecutor(max_workers=2)` chạy đồng thời `confirm_received` trên `t_1` và `t_2` với 2 session PostgreSQL riêng; (2) Gửi lặp `POST /transfers/{t_chi}/confirm-received` cùng `Idempotency-Key: "confirm-chi-1"`. |
| **Expected Output** | Không xảy ra deadlock, 1 trong 2 thread đồng thời đưa đợt sang `COMPLETED`, sinh đúng `2` `PaymentReceipt`; gọi lặp cùng `Idempotency-Key` trả header `X-Idempotent-Replayed: true` và không trừ đúp. |
| **Test steps** | 1. Chuẩn bị đợt có 2 lệnh chuyển ở trạng thái `PENDING_CONFIRMATION`.<br>2. Chạy song song `confirm_received` cho 2 lệnh trên 2 luồng với 2 session DB độc lập.<br>3. Kiểm tra tổng số `PaymentReceipt` và trạng thái `COMPLETED`.<br>4. Gửi lặp `confirm-received` cùng `Idempotency-Key` và kiểm header `X-Idempotent-Replayed`. |
| **Actual Output** | Hai hàm `test_concurrent_confirm_two_transfers_completes_batch_cleanly` và `test_report_paid_confirm_partial_dispute_and_concurrent_for_update` (`tests/test_settlements_ledger.py`) xác nhận `"COMPLETED" in results`, `PaymentReceipt.count() == 2`, và replay trả `X-Idempotent-Replayed == "true"`. |
| **Result** | **Passed** |

---

### TC-31 — Chặn hủy hóa đơn nhánh `2b` (`BILL_HAS_PENDING_TRANSFER`)

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-31** — Chặn hủy nhánh `2b` (`409 BILL_HAS_PENDING_TRANSFER`) khi hóa đơn có khoản chuyển đang `PENDING_CONFIRMATION` hoặc `DISPUTED` |
| **Related Use case** | `UC-21 2b`; `FR-047`, `HD03 §4.6` |
| **Context** | Hóa đơn `CONFIRMED` `100.000đ` của `An` đã nằm trong đợt tất toán có `SettlementBatchSource`, đồng thời có `TransferItem` liên kết qua `TransferSourceAllocation` đang `PENDING_CONFIRMATION`. |
| **Input Data** | `An` gọi `POST /api/v1/bills/{bill.id}/cancel` với `{"expected_version": bill.version, "reason": "Test 2b"}`. |
| **Expected Output** | Hệ thống chặn hủy với HTTP `409 Conflict` và `error.code == "BILL_HAS_PENDING_TRANSFER"` (ưu tiên cao hơn `2a BILL_LOCKED_IN_SETTLEMENT`). |
| **Test steps** | 1. Chốt hóa đơn `DIRECT` `100k` giữa `An` và `Bình`.<br>2. Gắn `SettlementBatchSource` (`ACTIVE`) và kiểm thử bước `2a` (`BILL_LOCKED_IN_SETTLEMENT`).<br>3. Thêm `TransferItem` (`PENDING_CONFIRMATION`) nối qua `TransferSourceAllocation`.<br>4. Gọi `POST /api/v1/bills/{bill.id}/cancel` kiểm tra mã lỗi `2b`. |
| **Actual Output** | Hàm `test_cancel_blocks_2a_2b_2c_priority` (`tests/test_bills_cancel.py`) xác nhận khi chưa có transfer thì trả `409 BILL_LOCKED_IN_SETTLEMENT`, sau khi có transfer chờ thì trả đúng `409 BILL_HAS_PENDING_TRANSFER`. |
| **Result** | **Passed** |

---

### TC-32 — Chặn hủy nhánh `2c` (`2c > 2b > 2a`) và đua tranh hủy vs phát hành đợt

| Trường | Nội dung |
| --- | --- |
| **Test case** | **TC-32** — Chặn hủy nhánh `2c` (`409 BILL_HAS_CONFIRMED_RECEIPT`) theo thứ tự ưu tiên `2c > 2b > 2a` và đua tranh hủy vs phát hành đợt chỉ 1 bên thắng |
| **Related Use case** | `UC-21 2c, 4a`; `FR-047`, `HD03 §4.6` (`Ca T2 #12`) |
| **Context** | (1) Hóa đơn trong bối cảnh `TC-31` được ghi nhận thêm `PaymentReceipt` (`100.000đ`); (2) Hóa đơn `CONFIRMED` khác chưa tất toán bị gọi `cancel_bill` và `issue_settlement` đồng thời. |
| **Input Data** | (1) `An` gọi `POST /api/v1/bills/{bill.id}/cancel`; (2) `ThreadPoolExecutor(max_workers=2)` chạy song song `cancel_bill` và `issue_settlement` trên 2 session PostgreSQL độc lập. |
| **Expected Output** | Ở (1), hệ thống trả `409 BILL_HAS_CONFIRMED_RECEIPT` (không mở nhánh hoàn tiền `MR-01`); ở (2), khóa dòng đảm bảo đúng 1 bên thắng (`200` hoặc `201`) và bên còn lại nhận lỗi xung đột. |
| **Test steps** | 1. Thêm `PaymentReceipt` (`received_amount_vnd=100000`) vào transfer đang test ở `TC-31`.<br>2. Gọi `POST /cancel` xác nhận độ ưu tiên `2c > 2b > 2a`.<br>3. Tạo hóa đơn `CONFIRMED` mới và chạy song song `cancel_bill` với `issue_settlement` qua `ThreadPoolExecutor`.<br>4. Kiểm tra chỉ có đúng 1 giao dịch thành công. |
| **Actual Output** | Hàm `test_cancel_blocks_2a_2b_2c_priority` (`tests/test_bills_cancel.py`) trả `409 BILL_HAS_CONFIRMED_RECEIPT`, và `test_concurrent_cancel_vs_issue_settlement_only_one_wins` (`tests/test_settlements_ledger.py`) xác nhận `wins == 1`. |
| **Result** | **Passed** |

---

# Phụ lục. Tổng hợp kết quả kiểm chứng thực tế Backend (`BE9` – `BE12`) {#phu-luc}

## A.1. Lệnh tái lập trên Docker PostgreSQL 16

```powershell
cd src/backend
docker compose up -d --build
docker compose exec web alembic upgrade head
docker compose exec web alembic downgrade -1
docker compose exec web alembic upgrade head
docker compose exec web python scripts/reset_demo_seed.py --reset
docker compose exec web ruff check .
docker compose exec web pytest -v
.\scripts\backup_db.ps1
docker compose cp .\backups\exma_20261205_170115.dump web:/tmp/exma_20261205_170115.dump
docker compose exec web python scripts/restore_drill.py --dump /tmp/exma_20261205_170115.dump
```

## A.2. Bảng tổng hợp kết quả kiểm chứng đã chạy

| Hạng mục | Phạm vi kiểm chứng | Kết quả thực tế ghi nhận |
| --- | --- | --- |
| **Migration `0005` (`BE10`)** | `alembic upgrade head → downgrade -1 → upgrade head → current` trên Docker PostgreSQL 16 | Chuyển đổi sạch `0005_ledger_qr_claims_hardening ↔ 0004_device_tokens`; `alembic current` đạt `0005_ledger_qr_claims_hardening (head)`; index `uq_active_source_reservation` xác nhận trên `pg_indexes`. |
| **Demo Seed Reset (`BE11`)** | `python scripts/reset_demo_seed.py --reset` | Hoàn tất trong **`0.513s`** (`4 users, 7 bills, 2 payment_profiles, 3 notifications`, kèm file ảnh PNG QR thật). |
| **Lint & Style (`BE12`)** | `ruff check .` trên toàn bộ `src/backend/` | **`All checks passed!`** (0 lỗi). |
| **Automated Tests (`BE12` & CI PR #31)** | `pytest -v` trên Docker PostgreSQL 16 (`exma_test`) và CI GitHub Actions (`postgres:16`) | - Mốc `BE12` cục bộ (`05/12/2026`): **`53 passed, 3 warnings in 19.87s`** (**31** tích hợp + **22** unit).<br>- Mốc mới nhất trên CI PR #31 (`10/12/2026`, `run 48548787517`): **`59 passed, 2 warnings in 14.34s`** (**33** ca tích hợp & đồng thời PostgreSQL 16 + **26** ca unit tests: `22` trong `test_core_refactor_units.py` + `4` trong `test_be4_calculator.py`). |
| **Backup & Restore Drill (`BE11`/`BE12`)** | `.\scripts\backup_db.ps1` + `restore_drill.py` (`NFR-12`) | **`RESTORE_DRILL_PASSED`** — khớp 100% 17 bảng, `sum_bills_total_vnd = 1390000`, `sum_obligations_remaining_vnd = 390000`, `ledger_invariant_violations = 0`. |
| **Log Redaction Windows & Linux** | Kiểm tra `redact_sensitive_text` + `unittest` sau bản vá PR #23 | `an_qr.png`, `binh_qr.png`, `chi_qr.png` che thành `[REDACTED_QR_PATH]`; `18/18 OK` (`0.963s`, mốc trước khi bổ sung 4 ca `TestSmtpEmailAdapter` vào `test_core_refactor_units.py`). |
| **SMTP Adapter (`staging`/`prod`, `465`/`587`)** | `TestSmtpEmailAdapter` trong `tests/test_core_refactor_units.py` + `ruff check .` | `22/22` ca trong `tests/test_core_refactor_units.py` pass trên host (`1.238s`, gồm 4 ca mới cho `staging`/`prod`, `465` `SMTP_SSL`, `587` `STARTTLS`, `1025` non-TLS) và nằm trong bộ **`59/59 passed`** trên CI GitHub Actions (`14.34s`); `ruff check .` → `All checks passed!`. |
| **Lưu trữ QR & Volume `qr_data`** | `test_notifications_qr_idempotency.py` + `TestQrPathTraversalAndRedaction` | Các ca tự động upload, giữ QR khi sửa STK, tải `/recipient-qr`, xóa QR, chặn ngoài quyền & MIME sai đều **Passed** trong bộ `59/59` trên CI; riêng kịch bản khởi động lại container Docker (`docker compose restart web`) kiểm tra bền vững volume `qr_data` chưa chạy lại cục bộ do Docker Desktop đang tắt. |

*(Biên bản log nguyên văn lưu tại `docs/git_history/template3/be_pytest_verification.md`.)*
