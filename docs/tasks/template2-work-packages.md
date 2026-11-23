# Kế hoạch công việc và bàn giao Template 2 của nhóm ExMa

**Trạng thái: Bản chuẩn `v1.0` (áp dụng ngay).** Hạn nộp Template 2: **28/11/2026**.

> **Nguyên tắc triển khai:** Toàn bộ 7 hợp đồng kỹ thuật (`docs/tasks/HD01.md`–`HD07.md`), phạm vi MVP, ngưỡng mục tiêu NFR, quy trình viết 4 bản báo cáo `RP1 → RP2` và phân tầng kiểm chứng đã được chốt thống nhất. Thành viên nào cần điều chỉnh điểm nào thì trao đổi trực tiếp trước **12:00 ngày 24/11**; không có phản hồi coi như đồng thuận áp dụng.

| Vai trò | Người phụ trách | Đầu ra bàn giao sớm (24/11) |
| --- | --- | --- |
| **FE** | **Quân** | Commit bộ `docs/tasks/HD01.md`–`HD07.md` và file khung `docs/reports/template2/submission/report.md` lên repo (`FE0`); hoàn thành `FE1` (bản đồ màn hình, DTO, fixture mock) |
| **DP** | **Huy** | Xác nhận `HD01`/`HD02`/`HD04`; dựng `DP1` (nền Flutter, routing, repo interface) và `DP2` (lớp API chung có `Idempotency-Key`, upload/delete/bytes) |
| **BE** | **Trường** | Xác nhận `HD01`/`HD03`/`HD04`/`HD06`/`HD07`; dựng `BE1` (FastAPI Modular Monolith, PostgreSQL, Docker, Alembic migration, seed chuẩn) |
| **AI** | **Khang** | Xác nhận `HD05`/`HD07`; giao `AI1` (fixture OCR đủ/thiếu/lỗi); triển khai `AI3` (parser Dart) và `AI4` (từ điển JSON) |

---

## 1. Căn cứ, cấu trúc báo cáo và phạm vi đã chốt

- **Tài liệu gốc:**
  - *Template 0 — Project Proposal* (`project_proposal_report.md`, mục 3.1.2, 4.2 và 5).
  - *Template 1 — Requirements Analysis* (`report.md`, gồm `BR-01`–`08`, `GT-01`–`10`, `FR-001`–`047`, `UC-01`–`21`, `HT-01`–`02` và 82 màn Prototype).
  - *Template 2 — Mẫu tài liệu thiết kế của giảng viên* (`Template2-ThietKe.docx.md`): gồm 4 chương bắt buộc (Bảng đánh giá thành viên, Mô hình quan niệm EER, Thiết kế kiến trúc — có gợi ý tham khảo C4 Model, Thiết kế dữ liệu 4.1–4.2) và mục tiêu thiết kế giao diện người dùng.
- **Cấu trúc báo cáo nhóm chủ động chọn (mở rộng nhất quán với mẫu và Proposal mục 4.2):**
  - Áp dụng **C4 Model (Level 1–3)** kết hợp **Cây phân rã dọc** và **Design Patterns** cho Chương 3.
  - Bổ sung **Chương 5 (Thiết kế giao diện người dùng)** kế thừa 82 màn Prototype và **Phụ lục A–B (Đặc tả REST API, State Machine, Sequence/Activity và Ma trận truy vết)**.
  - File khung dùng chung đặt tại `docs/reports/template2/submission/report.md` (do **FE** commit ngay trong `FE0` để cả 4 thành viên copy ra bản `RP1`).
- **Phạm vi MVP & NFR nhóm thống nhất áp dụng:**
  - **Trong MVP:** 21 Use Case (`UC-01`–`UC-21`), `FR-001`–`FR-043` và `FR-045`–`FR-047`.
  - **Tạm hoãn (`Defer`):** `FR-044` (gợi ý mặt hàng thường mua) không triển khai ở mốc 28/11.
  - **Ngoài MVP (cấm code ở đợt này):** `MR-01`–`MR-07` (điều chỉnh/hoàn tiền sau nhận đủ, đổi người ứng, nhận một phần, giảm giá chung, rút báo chuyển, Google SSO/quên mật khẩu, rời/gỡ/bàn giao/lưu trữ nhóm). Chỉ giữ khả năng mở rộng trong thiết kế schema.
  - **Ngưỡng mục tiêu NFR:** Nhóm thống nhất chọn áp dụng các ngưỡng đề xuất tại mục 4.5.3 Template 1 làm mục tiêu thiết kế và kiểm chuẩn: OCR $p_{95} \le 8\text{s}$, tra cứu $1.000$ dòng $p_{95} \le 1\text{s}$, độ chính xác trường tên/giá/số lượng $\ge 90\%$ trên ảnh rõ, $\ge 90\%$ truy vấn tên tương đương đúng trong top 5, sao lưu ngoài máy $\text{RPO} \le 24\text{h}$, $\text{RTO} \le 4\text{h}$, giữ 30 bản hằng ngày.

---

## 2. Chốt quyết định kỹ thuật & quy tắc dùng Agent AI

Mọi thành viên và agent AI bắt buộc tuân thủ các quyết định dưới đây (chi tiết tại `docs/tasks/HD01.md`–`HD07.md`):

1. **Backend Modular Monolith:** 1 dịch vụ FastAPI chia 4 module logic (`expense`, `group`, `settlement`, `notification`, khớp Hình 1 Proposal), dùng chung 1 PostgreSQL qua Docker Compose.
2. **Tiền tệ & Số lượng:** Tiền lưu `BIGINT` / 64-bit `int` (VND nguyên, hậu tố `_vnd`, cấm `float`/`double`). Số lượng lưu `NUMERIC(12, 4)` / `Decimal` và truyền API dạng chuỗi; tích `unit_price_vnd × quantity` bắt buộc là số nguyên VND (`GT-07`).
3. **Chuẩn ID & Chia đồng dư (`BR-02`):** Dùng UUIDv7 chữ thường (`VARCHAR(36) COLLATE "C"` trong Postgres, `String.compareTo` trong Dart) và ID ASCII chữ thường bền vững cho khách (`guest_01`, ...). Kết quả chia `100.000đ / 3` ra `33.334 / 33.333 / 33.333` giống hệt nhau giữa Server, Khách và Preview, độc lập người ứng.
4. **Chính sách 2 phiên bản khóa cứng (`HD01`/`HD03`/`HD04`):**
   - `bill.version`: tăng `+1` sau **mọi** thay đổi hóa đơn (dòng hàng, phạm vi, gán người hưởng, mở/đóng yêu cầu khai, duyệt/từ chối đề nghị, bỏ/khôi phục nháp, xác nhận, hủy). Mọi thao tác ghi của chủ hóa đơn kiểm tra `expected_version`.
   - `bill.content_version`: **chỉ** tăng `+1` khi thay đổi dòng hàng (tên/đơn vị/giá/số lượng) hoặc đổi `scope`/`group_id`. Luồng khai–duyệt kiểm tra `expected_content_version` để việc duyệt Bình không làm hỏng đề nghị song song của Chi.
5. **Thống nhất quyền đọc hóa đơn (`can_view_bill` — `HD03`/`HD04`):** Áp dụng cùng một quy tắc cho danh sách (`GET /bills`), chi tiết (`GET /bills/{id}`), tra cứu/thống kê, cache offline và thông báo: nháp chưa gửi khai phần (`DRAFT`, `claim_status != 'COLLECTING'`) ẩn hoàn toàn khỏi người khác ở mọi điểm vào.
6. **Cưỡng chế phạm vi `PERSONAL` (`HD03`):** Tại server ở cả tạo, sửa và xác nhận, hóa đơn `PERSONAL` bắt buộc `group_id = null` và tập người hưởng đúng bằng `[owner_id]` (sai trả `422 INVALID_BENEFICIARY_SCOPE`).
7. **Sổ nguồn, khấu trừ tức thì & khóa cấp đợt (`HD06`):**
   - Mỗi khoản chuyển liên kết với nguồn qua `transfer_source_allocations`; khi xác nhận nhận đủ 1 khoản, **khấu trừ ngay** nguồn liên kết và cập nhật số dư tức thì trong cùng DB transaction (Chi trả `90.000đ` xong về `0đ` ngay dù Bình chưa trả `180.000đ`).
   - Khóa theo thứ tự chuẩn (`settlement_batches FOR UPDATE` $\to$ `transfer_items FOR UPDATE` $\to$ `obligation_ledger ORDER BY id ASC FOR UPDATE`) để 2 khoản khác nhau xác nhận đồng thời luôn chuyển đợt sang `COMPLETED`.
   - Giữ chỗ nguồn dùng Partial Unique Index hợp lệ trên chính bảng `settlement_batch_sources (obligation_id) WHERE source_status = 'ACTIVE'`.
8. **Chế độ Khách offline, Cache đọc & QR private (`HD02`/`HD06`):** Flutter dùng Repository Pattern tách `guest_*` SQLite (chạy chia VND, thùng rác, tra cứu, thống kê hoàn toàn offline) khỏi `account_read_cache` (`HT-02`). Ảnh hóa đơn giữ cục bộ (`local_bill_images`). Ảnh QR nhận tiền lưu private phía server và chỉ trả qua API có JWT + kiểm quyền (`UC-16 2a`).
9. **Module AI thuần Dart dùng chung (`HD05`):** `AI4` (phân loại từ khóa) và `AI5` (gợi ý người hưởng) được gọi từ **cả `FE2` (nhập tay) lẫn `FE6` (OCR)**.

**Quy tắc dùng Agent AI:**
- Luôn truyền đúng file `docs/tasks/HD01.md`–`HD07.md` làm ngữ cảnh gốc; cấm tự đổi tên trường/enum/envelope `data`+`meta`.
- Cấm sinh code cho `MR-01`–`MR-07` và `FR-044`.
- Người phụ trách tự chạy lệnh build/test và kiểm chứng kết quả thực tế trước khi bàn giao.

---

## 3. Danh mục Hợp đồng kỹ thuật (`docs/tasks/HD01.md`–`HD07.md`)

| Mã & Đường dẫn | Người soạn & commit | Người rà kỹ thuật & chịu trách nhiệm cài đặt | Nội dung cốt lõi |
| --- | --- | --- | --- |
| `docs/tasks/HD01.md` | FE | **BE + DP** | Quy ước REST, envelope `data`+`meta`, `version`/`content_version`, `Idempotency-Key`, enum khóa cứng, seed UUID |
| `docs/tasks/HD02.md` | FE | **DP** | Kiến trúc Flutter, `ApiClient` (đủ `delete`/`postMultipart`/`getBytes`), Repository Khách/Tài khoản, SQLite & cache |
| `docs/tasks/HD03.md` | FE | **BE** | Hóa đơn, thuật toán chia VND, cưỡng chế `PERSONAL`, `can_view_bill`, thùng rác `UC-20`, hủy có điều kiện `UC-21` |
| `docs/tasks/HD04.md` | FE | **BE + DP** | Auth + OTP 6 số, JWT, nhóm/lời mời, khai–duyệt dùng `content_version`, ma trận quyền `FR-042` |
| `docs/tasks/HD05.md` | FE | **AI** | Chữ ký Dart cho `OcrEngine`, `ReceiptParser`, `CategoryClassifier`, `BeneficiarySuggester` + 4 bộ fixture |
| `docs/tasks/HD06.md` | FE | **BE** | Sổ nguồn, `transfer_source_allocations`, khấu trừ tức thì, khóa cấp đợt, Partial Unique Index, QR private, FCM |
| `docs/tasks/HD07.md` | FE | **BE + AI + DP** | Chuẩn hóa tiếng Việt, xếp hạng `pg_trgm`/Dart, tách đơn vị giá (tham số `unit` tùy chọn), thống kê phần dùng |

---

## 4. Gói DP — Điều phối và Flutter hỗ trợ

| Task | Ưu tiên | Việc phải làm và đầu ra | Đầu vào | Kiểm tra hoàn thành |
| --- | --- | --- | --- | --- |
| **DP1** | Sớm / T2 | Rà `HD01`/`HD02`; dựng khung Flutter (feature-first, `go_router`, theme, Repository interface tách Khách/Tài khoản) | `HD01`, `HD02` | Thành viên khác pull về build/chạy được; feature mẫu gọi qua lớp chung |
| **DP2** | Sớm / T2 | Lớp `ApiClient` (`dio`): JWT, parse `data`+`meta` và error envelope, `delete`, `postMultipart`, `getBytes`, `Idempotency-Key` và `NetworkUncertainException` | `HD01`, `HD02`, `DP1` | Mock được response; khi timeout không tự sinh `Idempotency-Key` mới |
| **DP3** | T2 lõi; còn lại MVP | Màn đăng ký, nhập mã email 6 số (gửi lại/hết hạn), đăng nhập, đăng xuất và hết phiên; lưu JWT an toàn | `HD04`; `BE2` + `DP2` | Mã sai/hết hạn không vào kho; logout đóng kho tài khoản, không đụng kho khách |
| **DP4** | T2 lõi; MVP đầy đủ | SQLite cục bộ (`guest_*`, `local_bill_images`, `account_read_cache`); repo khách + hàm Domain Dart chia VND (`FR-012`), thùng rác (`FR-045`), tra cứu (`FR-018`–`020`) và thống kê (`FR-021`) offline | `HD02`, `HD03`, `HD07` | Tạo/chia/lưu nháp/mở lại chạy offline hoàn chỉnh; cách ly namespace tài khoản |
| **DP5** | T2 thiết kế; MVP code | Danh sách thông báo, đã đọc, nhận push FCM, điều hướng sau kiểm tra lại quyền/trạng thái | `HD02`, `HD06`, `BE7` | Push cũ/mất quyền không mở dữ liệu; đánh dấu đọc không duyệt/nhận tiền |
| **DP6** | T2 nền; MVP mở rộng | Dữ liệu demo chuẩn (`H01`, `H02`, `H05`) và chạy kiểm chứng các ca nhóm `T2` tại Mục 10 | `HD03`, `HD06`, `BE2`–`BE4`, `FE2` | Ghi rõ mức kiểm chứng thật/fixture/backlog; lưu lệnh và log |
| **DP7** | T2 cơ bản; MVP triển khai | CI GitHub Actions (format/lint/test Flutter & FastAPI); sau đó staging/APK/HTTPS cùng `BE8` | `DP1`, `BE1` | Lệnh CI chạy xanh tái lập trên máy khác |
| **DP8** | T2 | Viết `RP1` (nguồn chính: Mục 1, Mục 3 tổng thể/C4 L1–L2/Triển khai, Mục 4.1.2 & 4.2.3 SQLite); ghép 4 bản `RP1 → RP2` và xuất `RP3` | 4 bản `RP1` | Báo cáo khớp mẫu Template 2 và `HD01`–`HD07`, PDF không vỡ hình/bảng |

**Code tối thiểu trước 26/11 (Code Freeze):** `DP1`, `DP2`, `DP3` (đăng nhập/OTP 6 số tích hợp thật `BE2`), lõi `DP4` (SQLite kho khách + hàm chia VND + nháp offline), và `DP7` (CI cơ bản).

---

## 5. Gói FE — Flutter chính (Nguyễn Lê Minh Quân)

| Task | Ưu tiên | Việc phải làm và đầu ra | Đầu vào | Kiểm tra hoàn thành |
| --- | --- | --- | --- | --- |
| **FE0** | Ngay lập tức | Commit bộ `docs/tasks/HD01.md`–`HD07.md`, `docs/tasks/template2-work-packages.md` và file khung `docs/reports/template2/submission/report.md` lên Git | Template 1 & 2 | Cả 4 thành viên pull thấy đủ 8 file `docs/tasks/*` và file khung report |
| **FE1** | Sớm / T2 | Chốt bản đồ màn hình (82 màn Prototype), DTO/model parse đúng envelope `data`+`meta`, fixture mock đủ 5 trạng thái (`success`/`loading`/`empty`/`error`/`offline`) | `HD01`, `HD02` | Widget test mock chạy ổn định, khớp 100% enum của `HD01` |
| **FE2** | T2 | Luồng lập hóa đơn nhập tay/nháp, dòng hàng (đơn vị/số lượng chuỗi/đơn giá), gọi `AI4` phân loại & `AI5` gợi ý ngay khi nhập tay, gán phần, xem lại, xác nhận, kho và chi tiết (chạy qua repo Tài khoản và repo Khách `DP4`) | `HD03`, `HD05`, `DP1`/`DP2`/`DP4`, `BE3` | Tổng/phần hưởng khớp `BE3`; chia `100.000/3` đúng ID; chặn `PERSONAL` sai người hưởng & tích lẻ VND; timeout mở kiểm tra trạng thái |
| **FE3** | T2 thiết kế; MVP code | Nhóm, thành viên, lời mời; yêu cầu khai phần, gửi đề nghị, chủ duyệt/từ chối có lý do | `HD03`, `HD04`, `BE5` | Chấp nhận mới vào nhóm; phần chờ chưa tạo nợ; tuân thủ `content_version` |
| **FE4** | T2 thiết kế; MVP code | Công nợ, nguồn nghĩa vụ, chọn nguồn, xem trước và phát hành tất toán; banner offline khi mất mạng | `HD06`, `BE4` | Tách tổng hóa đơn vs tổng cần chuyển; hỗ trợ `COMPLETED_BY_NETTING` |
| **FE5** | T2 thiết kế; MVP code | Thông tin nhận tiền, upload/xóa QR (`postMultipart`/`delete`), tải QR qua `getBytes`, mở app ngân hàng; báo chuyển, nhận đủ/cần đối chiếu, tiến độ `m/n` | `HD06`, `BE4`, `BE7` | Về từ ngân hàng không đổi trạng thái; chỉ bên nhận xác nhận; timeout tải lại |
| **FE6** | T2 khung + mock; MVP nối thật | Chọn ảnh camera/thư viện, rà/sửa kết quả OCR (chênh tổng in, cờ `needs_review`), áp dụng `AI4`/`AI5` có xác nhận vào nháp `FE2` | `HD05` (mock); `AI2`–`AI5` (thật); `FE2` | Không tự chốt hóa đơn; trường `null` hiển thị cần sửa; hủy OCR giữ nháp cũ |
| **FE7** | T2 thiết kế; MVP code | Tra cứu gần đúng, 4 bộ lọc mặt hàng, lịch sử giá tách đơn vị (`unit` tùy chọn) và thống kê phần dùng (chạy cả `BE6` và Khách `DP4`) | `HD07`, `BE6`, `DP4` | Khác đơn vị hiển thị riêng; tổng theo phần dùng; báo rõ trạng thái stale cache |
| **FE8** | T2 thiết kế; MVP code | Thùng rác bỏ/khôi phục nháp (Khách & Tài khoản), hủy hóa đơn có điều kiện và màn bị chặn (`2a`/`2b`/`2c`) | `HD03`, `HD06`, `BE3`, `BE4`, `DP4` | Khôi phục giữ ID; hủy có lý do; không mở nhánh hoàn tiền `MR-01` |

**Code tối thiểu trước 26/11 (Code Freeze):** `FE0`, `FE1`, `FE2` (nhập tay/chia VND/xác nhận tích hợp thật `BE3` và chạy được kho khách `DP4`), cùng màn khung `FE6` nối mock `HD05`.

---

## 6. Gói BE — Backend và cơ sở dữ liệu

| Task | Ưu tiên | Việc phải làm và đầu ra | Đầu vào | Kiểm tra hoàn thành |
| --- | --- | --- | --- | --- |
| **BE1** | Sớm / T2 | Rà `HD01`/`HD03`/`HD04`/`HD06`/`HD07`; dựng khung FastAPI Modular Monolith (4 module) + PostgreSQL + Docker Compose + Alembic migration + seed (`An=01`, `Bình=02`, `Chi=03`) | `HD01`–`HD07` | `docker compose up` chạy sạch; migration dựng lại DB thử; `/health` 200 |
| **BE2** | Sớm / T2 lõi | Đăng ký, băm mật khẩu (Argon2/bcrypt), mã email 6 số (adapter mockable), JWT và guard phân quyền `FR-042` | `BE1`, `HD04` | Email trùng/OTP sai/hết hạn bị chặn; thiếu/hết hạn JWT trả 401; đổi ID ngoài quyền trả 403/404 |
| **BE3** | Sớm / T2 lõi | Hóa đơn/dòng/đơn vị/phần hưởng, chia VND đồng dư (`BR-02`), cưỡng chế `PERSONAL`, `can_view_bill` nhất quán, `version` + `content_version`, xác nhận nguyên tử + `Idempotency-Key`, kho/chi tiết; tiếp theo làm `UC-20` & `UC-21` | `BE1`, `HD03`, `BE2` | Chia `100.000/3` đúng ID; chặn `PERSONAL` có người khác; ẩn nháp chưa khai khỏi list/detail; xác nhận lặp idempotent |
| **BE4** | T2 bộ tính & DB test; MVP API đầy đủ | Sổ nguồn `obligation_ledger`, `settlement_batch_sources` (Partial Unique Index trên `source_status = 'ACTIVE'`), `transfer_source_allocations`, thuật toán bù trừ, **khấu trừ nguồn tức thì theo từng khoản nhận đủ**, **khóa cấp đợt `FOR UPDATE`** chống race condition 2 khoản đồng thời | `HD03`, `HD06` | Pass unit/DB test: bảo toàn số dư, Chi về `0đ` ngay khi An xác nhận, 2 khoản khác nhau xác nhận đồng thời đưa đợt về `COMPLETED`, 2 đợt không chiếm trùng nguồn, ròng `0đ` không tạo nhận giả |
| **BE5** | T2 thiết kế; MVP code | Nhóm/thành viên/lời mời; yêu cầu khai, đề nghị và duyệt theo `expected_content_version` + `expected_version` | `BE2`, `BE3`, `HD04` | Chấp nhận mới vào nhóm; chủ nhóm không duyệt thay chủ HĐ; duyệt Bình không làm lỗi đề nghị Chi |
| **BE6** | T2 thiết kế; MVP code | Tra cứu `normalized_name` + `pg_trgm`, 4 bộ lọc, hòa điểm tái lập, lịch sử giá tách đơn vị (`unit` tùy chọn); thống kê phần dùng | `HD07`, `AI6`, `BE2`/`BE3` | Không gộp sai đơn vị; loại `CANCELLED`; áp `can_view_bill` trước khi trả |
| **BE7** | T2 thiết kế; MVP code | Thông tin nhận + ảnh QR lưu private & trả qua API có kiểm quyền (`UC-16 2a`); lưu `notifications` + gửi FCM sau commit | `BE2`, `HD06`, sự kiện `BE3`–`BE5` | Không đoán được URL QR; lỗi FCM không rollback tiền; log/payload sạch dữ liệu nhạy cảm |
| **BE8** | T2 thiết kế; MVP vận hành | Docker production, HTTPS reverse proxy, log che dữ liệu nhạy cảm, sao lưu PostgreSQL ngoài máy và thử phục hồi | `BE1` | Phục hồi thử DB khớp số bản ghi và tổng sổ nguồn |

**Code tối thiểu trước 26/11 (Code Freeze):** `BE1`, lõi `BE2` (auth + OTP 6 số + JWT + guard), lõi `BE3` (nháp + cưỡng chế `PERSONAL` + `can_view_bill` + chia VND + xác nhận nguyên tử + test), và **bộ tính + DB transaction test `BE4`** (bù trừ, khấu trừ tức thì, khóa cấp đợt 2 khoản đồng thời, giữ chỗ chống trùng, zero-netting).

---

## 7. Gói AI — OCR và tính năng thông minh

| Task | Ưu tiên | Việc phải làm và đầu ra | Đầu vào | Kiểm tra hoàn thành |
| --- | --- | --- | --- | --- |
| **AI1** | Sớm / T2 | Rà `HD05` & quy tắc chuẩn hóa `HD07`; bàn giao 4 bộ JSON fixture OCR cho `FE6` | `HD05`, `HD07` | `FE6` dựng màn rà OCR ngay từ fixture |
| **AI2** | T2 thử khả thi; MVP hoàn thiện | Tích hợp Google ML Kit Text Recognition on-device (Android), camera/thư viện, lỗi quyền/ảnh, kiểm chứng ngoại tuyến | `HD02`, `DP1` | Đọc được văn bản từ ảnh mẫu thật trên Android khi tắt mạng; không gọi OCR cloud |
| **AI3** | T2 | Parser regex/heuristic (thuần Dart): văn bản $\to$ dòng hàng, `needs_review`, phát hiện tổng in đối chiếu chênh lệch | `HD05` | Pass unit test mẫu chuẩn, thiếu trường (`null`), số nhiễu; không điền `0` giả |
| **AI4** | T2 lõi; MVP tích hợp | Phân loại từ khóa (thuần Dart) + `assets/config/category_keywords.json`; không khớp trả `UNCATEGORIZED`; dùng chung cho `FE2` & `FE6` | `HD03`, `HD05` | Pass unit test có/không từ khóa; giữ lựa chọn sửa tay |
| **AI5** | T2 thiết kế; MVP code | Gợi ý người hưởng từ lịch sử hóa đơn đã xác nhận trên thiết bị (thuần Dart); lọc theo `allowedParticipantIds`; dùng chung cho `FE2` & `FE6` | `HD03`, `HD05`, `DP4` | Không có lịch sử thì trả `null`; không rò người ngoài nhóm |
| **AI6** | T2 | Bộ mẫu kiểm chuẩn: 30 ảnh/văn bản hóa đơn có đáp án + 50 truy vấn tra cứu (có/không dấu, gõ nhẹ, khác đơn vị) + script đánh giá | `HD07` | Báo cáo tách riêng OCR, parser và tra cứu làm căn cứ đo `NFR-08`/`NFR-10` |
| **AI7** | T2 ban đầu; MVP đánh giá đầy đủ | Đo thực tế tốc độ và độ chính xác OCR/parser trên thiết bị Android mục tiêu (ghi model, RAM, điều kiện) | `AI2`, `AI3`, `AI6`, `FE6` | Ghi nhận số đo thật ($p_{95}$, % đúng trường); không ghi đạt ngưỡng khi chưa đo |

**Code tối thiểu trước 26/11 (Code Freeze):** `AI1` (fixture), `AI3` (parser + test), `AI4` (categorizer + `category_keywords.json` + test), bộ mẫu `AI6`, và thử khả thi `AI2` trên Android.

---

## 8. Bảng bàn giao và cặp rà chéo

**Cặp rà chéo (PR code + báo cáo `RP1`):** **BE ↔ DP** và **FE ↔ AI**.

| Task giao | Đầu ra bàn giao | Task nhận | Bắt đầu ngay bằng mock/thiết kế khi | Điều kiện xác nhận tích hợp thật |
| --- | --- | --- | --- | --- |
| **FE0** | `docs/tasks/HD01.md`–`HD07.md` & khung `docs/reports/template2/submission/report.md` | DP, BE, AI | Ngay sau commit | Cả 4 thành viên pull đủ file, không lệch đường dẫn |
| **BE1** | Docker FastAPI/Postgres + `/health` + seed | DP2, FE1 | 24/11 | Migration chạy sạch trên DB trống |
| **DP1** | Shell Flutter, `go_router`, Repository interface | FE1, AI2, DP3–DP4 | 24/11 | Build/chạy được trên máy các thành viên |
| **BE2** | API register/login/verify-otp/JWT + seed user | DP3 | 24/11 | Đăng ký + OTP 6 số + JWT chạy thật qua DB |
| **BE3** | API hóa đơn, chia VND, `can_view_bill`, xác nhận nguyên tử | FE2, DP4 | 25/11 | FE2 tạo/xác nhận thật trên DB |
| **DP4** | SQLite kho khách + hàm chia VND Dart | FE2, FE7, FE8, AI5 | 25/11 | Tạo/mở/chia offline thật, cách ly tài khoản |
| **AI1/AI3/AI4** | Fixture OCR + module Dart parser & phân loại | FE2, FE6 | 25/11 | FE2 & FE6 gọi trực tiếp module Dart |
| **BE4** | Bộ tính bù trừ + DB transaction test sổ nguồn/khóa đợt | DP6 (T2); FE4/FE5 (MVP) | 25/11 | API phát hành/báo chuyển/nhận đủ chạy thật (MVP) |
| **Cả bốn `RP1`** | 4 bản nháp báo cáo theo khung chuẩn | DP8 (`RP2`) | Song song từ 24/11 | Khớp `HD01`–`HD07`, ghi trung thực phần đã code/chưa code |

---

## 9. Quy trình 4 bản Report (`RP1`) → Gộp (`RP2`) → Nộp (`RP3`)

Cả 4 thành viên copy từ cùng 1 file `docs/reports/template2/submission/report.md` sang `docs/reports/template2/draft/<HoTenKhongDau>_report.md`, giữ nguyên 100% cấu trúc tiêu đề và áp dụng nguyên tắc **"Cùng 1 khung, khác độ sâu"**:

| Mục Template 2 | DP | BE | FE | AI |
| --- | --- | --- | --- | --- |
| **1. Đánh giá thành viên** | **Nguồn chính** | Giữ khung | Giữ khung | Giữ khung |
| **2. Mô hình quan niệm (EER)** | Tóm tắt + rà Khách/Cache | **Nguồn chính (EER đầy đủ)** | Tóm tắt + rà UI | Tóm tắt + rà OCR/Từ điển |
| **3. Thiết kế kiến trúc (Cây dọc, C4 L1–L3, Patterns, Triển khai)** | **Nguồn chính (Tổng thể, Cây dọc, C4 L1–L2, Patterns, Triển khai)** | **Nguồn chính (C4 L3 Backend, Ledger, Khóa đồng thời)** | **Nguồn chính (C4 L3 Flutter, State, Repo)** | **Nguồn chính (C4 L3 AI Pipeline on-device)** |
| **4.1–4.2. Sơ đồ & Đặc tả dữ liệu** | **Nguồn chính (SQLite Khách & Cache)** | **Nguồn chính (ERD & Bảng PostgreSQL, Partial Unique Index)** | Tóm tắt + rà DTO | **Nguồn chính (JSON từ điển & OCR fixture kèm ví dụ)** |
| **5. Thiết kế giao diện người dùng** | Bổ sung Auth/Khách/Notif | Tóm tắt + rà API | **Nguồn chính (Screen Flow, 82 màn Prototype, trạng thái lỗi)** | Bổ sung màn rà OCR |
| **Phụ lục A (OpenAPI, State Machine, Sequence/Activity)** | Rà `HD01`/`HD02`/`HT-02` | **Nguồn chính (OpenAPI, State Machine, Sequence tài chính)** | Rà khớp màn hình | **Nguồn chính (Activity `HT-01` & kịch bản đánh giá)** |
| **Phụ lục B (Truy vết & Kiểm chứng)** | **Nguồn chính (tổng hợp `RP2`)** | Điền kết quả BE | Điền kết quả FE | Điền kết quả AI |

**Quy ước ảnh sơ đồ:** Lưu file nguồn và ảnh xuất nét ($\ge 2\times$/300dpi) tại `docs/reports/template2/images/<HoTenKhongDau>/` theo tiền tố `dp_*`, `be_*`, `fe_*`, `ai_*`. Minh chứng `MC` gồm commit/PR, log test, `docs/ai_logs/template2/` và `docs/git_history/template2/`.

---

## 10. Bộ ca kiểm chứng chung (đã phân tầng mốc 26/11 vs. MVP)

| STT | Ca kiểm chứng | Kết quả phải đúng | Task phụ trách | Mức kiểm chứng mốc 26/11 |
| --- | --- | --- | --- | --- |
| 1 | `100.000đ` chia 3 theo ID `An=01, Bình=02, Chi=03` (Bình ứng) | `33.334 / 33.333 / 33.333`; tổng `100.000đ`; người ứng không tự nhận dư; Postgres và Dart khớp nhau | BE3, FE2, DP4 | **T2 — Chạy thật** (API + Flutter + SQLite) |
| 2 | Hóa đơn `PERSONAL` gửi người hưởng khác `owner_id` & nháp chưa khai của chủ | Server trả `422 INVALID_BENEFICIARY_SCOPE`; thành viên khác không thấy nháp trong cả list lẫn detail | BE3, FE2 | **T2 — Chạy thật** (API + Widget) |
| 3 | Đăng ký, OTP 6 số sai/hết hạn, đăng nhập, JWT hết hạn, đoán ID ngoài quyền | OTP sai/hết hạn không cấp JWT; thiếu/hết hạn JWT trả 401; đoán ID ngoài quyền bị từ chối | BE2, DP3 | **T2 — Chạy thật** (`BE2 ↔ DP3`) |
| 4 | Kho khách offline & chuyển tài khoản | Tạo/chia/mở hóa đơn khi tắt mạng; đổi sang tài khoản không trộn dữ liệu kho khách | DP4, DP3, FE2 | **T2 — Chạy thật** (Android/Flutter SQLite) |
| 5 | OCR thiếu giá/số lượng mờ & chênh lệch tổng in | Trả `null` + `needs_review = true`, hiện chênh lệch, không điền `0` giả | AI3, AI4, FE6 | **T2 — Unit/Widget test bằng fixture** (ML Kit `AI2` thử khả thi) |
| 6 | An ứng `360.000đ` (An 90k, Bình 180k, Chi 90k); Chi báo chuyển `90.000đ` | Trạng thái `PENDING_CONFIRMATION`; số dư giữ nguyên `An +270k, Bình -180k, Chi -90k` | BE4 (T2); FE5 (MVP) | **T2 — Unit/DB test bằng fixture** (`BE4`); E2E ở MVP |
| 7 | An xác nhận nhận đủ `90.000đ` của Chi khi Bình chưa trả `180.000đ` | Khấu trừ nguồn của Chi **ngay lập tức**: `An +180k, Bình -180k, Chi 0đ`; nguồn Chi `SETTLED`, đợt vẫn `ISSUED (1/2)` | BE4 (T2); FE5 (MVP) | **T2 — Unit/DB test bằng fixture** (`BE4`); E2E ở MVP |
| 8 | Gửi lặp / 2 thiết bị cùng xác nhận nhận đủ **cùng 1 khoản** | Chỉ 1 `receipt_confirmations`, khấu trừ đúng 1 lần (`Idempotency-Key` + `UNIQUE(transfer_id)`) | BE4, DP2, DP6 | **T2 — Unit/DB test bằng fixture** (`BE4`); E2E ở MVP |
| 9 | **2 khoản chuyển khác nhau** trong cùng đợt xác nhận đồng thời | Khóa cấp đợt bảo đảm giao dịch sau thấy hết khoản mở, tiến độ `2/2`, đợt chuyển `COMPLETED` (không kẹt `ISSUED`) | BE4, DP6 | **T2 — DB concurrency test** (`BE4`); E2E ở MVP |
| 10 | 2 đợt tất toán đồng thời chọn cùng 1 nguồn | Partial Unique Index chỉ cho 1 đợt giữ chỗ thành công; đợt kia nhận `409 SOURCE_ALREADY_RESERVED` | BE4, DP6 | **T2 — DB concurrency test** (`BE4`); E2E ở MVP |
| 11 | Nợ chéo ròng triệt tiêu về `0đ` | Hoàn tất `COMPLETED_BY_NETTING`, không tạo khoản chuyển `0đ` hay `receipt_confirmations` giả | BE4 (T2); FE4 (MVP) | **T2 — Unit/DB test bằng fixture** (`BE4`); E2E ở MVP |
| 12 | Hủy hợp lệ (`H01`) & hủy đua tranh với phát hành đợt | Hủy hợp lệ giữ bản gốc, vô hiệu nghĩa vụ & loại chi tiêu 1 lần; đua tranh phát hành chỉ 1 bên thắng | BE3, BE4, FE8 | **MVP — Tích hợp E2E** (thiết kế & sequence xong ở T2) |
| 13 | Khai phần chờ duyệt, duyệt Bình khi Chi đang gửi đề nghị, gửi muộn sau xác nhận | Phần chờ chưa tạo nợ; duyệt Bình không làm hỏng `content_version` của Chi; hóa đơn `CONFIRMED` chặn khai mới | BE5, BE3, FE3 | **MVP — Tích hợp E2E** (thiết kế xong ở T2) |
| 14 | Tra cứu có/không dấu, tách đơn vị `ly`/`túi`, thống kê phần dùng & quyền tải ảnh QR | Tách 2 `unit_groups`; thứ tự tìm kiếm tái lập; thống kê chỉ tính phần dùng; đoán URL QR ngoài quyền trả `404` | BE6, BE7, FE5, FE7, AI6 | **MVP — Tích hợp E2E** (bộ mẫu `AI6` xong ở T2) |

---

## 11. Lịch thực thi (23/11 – 28/11)

| Mốc | Bàn giao bắt buộc |
| --- | --- |
| **Tối 23/11** | Điền tên DP/BE/AI; **FE0** commit đủ `docs/tasks/HD01.md`–`HD07.md`, `template2-work-packages.md` và khung `docs/reports/template2/submission/report.md` |
| **24/11** | Xác nhận kỹ thuật `HD01`–`HD07`; `DP1`/`BE1` chạy khung; `FE1`/`AI1` xong fixture; cả 4 người khởi tạo bản `RP1` và vẽ nháp sơ đồ nguồn |
| **25/11** | Chạy code tối thiểu theo phân tầng: `DP3 ↔ BE2`, `FE2 ↔ BE3 / DP4`, unit/DB test `BE4` (ca 6–11), `AI3/AI4` + thử `AI2`; hoàn thành 80% phần viết `RP1` |
| **26/11 (Code Freeze 22:00)** | Chạy các ca `T2 — Chạy thật` và `T2 — Unit/DB test` (ca 1–11), lưu log kiểm chứng; khóa code tối thiểu để dành trọn ngày 27 cho báo cáo |
| **27/11** | Chốt `RP1 → RP2`, rà chéo nhất quán EER – C4 – ERD – Đặc tả cột – OpenAPI – UI; xuất & kiểm tra `report.pdf` (`RP3`), gom minh chứng `MC` |
| **28/11** | Xác nhận bảng đóng góp, nộp bài đúng hạn; chuyển các ca `MVP — Tích hợp E2E` sang Sprint 1–3 |

---

## 12. Truy vết phạm vi chức năng

| Nhóm yêu cầu Template 1 | Task chịu trách nhiệm |
| --- | --- |
| FR-001 (Chế độ khách offline) | `DP4` (SQLite + domain offline); `FE2`/`FE7`/`FE8` dùng repo khách |
| FR-002–004 (Auth, OTP 6 số, JWT, sync/cache) | `BE2`, `DP2`/`DP3`, `DP4` (`account_read_cache`) |
| FR-005–007 (Soạn hóa đơn, phạm vi, dòng/đơn vị) | `BE3`, `FE2`, `DP4` |
| FR-008–010 (ML Kit OCR, parser, rà/sửa) | `AI1`–`AI3`, `FE6` |
| FR-011 (Phân loại từ khóa) | `AI4`, `FE2` (nhập tay) & `FE6` (OCR) |
| FR-012 (Chia đều VND nguyên & đồng dư ID) | `BE3`, `FE2`/`FE3`, `DP4` |
| FR-013 (Gợi ý người hưởng từ lịch sử) | `AI5`, `FE2` (nhập tay) & `FE6` (OCR), `DP4` |
| FR-014–017 (Xác nhận, khóa sửa, kho & lọc) | `BE3`, `FE2`/`FE8`, `DP4` |
| FR-018–021 (Tra cứu gần đúng, 4 lọc, lịch sử đơn vị, thống kê) | `BE6`, `FE7`, `DP4`, `AI6` |
| FR-022–026 (Nhóm, mời, khai phần, duyệt) | `BE5`, `FE3` |
| FR-027–032 (Công nợ, sổ nguồn, bù trừ, giữ chỗ đợt) | `BE4`, `FE4` |
| FR-033–035 (Thông tin nhận, QR private, mở ngân hàng) | `BE7`, `FE5` |
| FR-036–039 (Báo chuyển, nhận đủ tức thì, đối chiếu, idempotency) | `BE4`, `FE5`, `DP2` |
| FR-040–041 (Thông báo & mở đối tượng kiểm quyền) | `BE7`, `DP5`; `BE3`/`BE4`/`BE5` phát sự kiện |
| FR-042 (Phân quyền tài nguyên nhất quán list/detail/QR) | `BE2` và mọi API (`can_view_bill`); mọi client giữ đúng namespace |
| FR-043 (Ghi nguyên tử, version/content_version, timeout) | `BE3`/`BE4`/`BE5`, `DP2`, `FE2`/`FE4`/`FE5`/`FE8`, `DP6` |
| FR-044 (Gợi ý mặt hàng thường mua — tùy chọn) | Hoãn ngoài mốc 28/11 (`BE6`, `FE7`, `DP4`) |
| FR-045 (Bỏ & khôi phục bản nháp — Thùng rác) | `BE3`, `DP4`, `FE8` |
| FR-046–047 (Hủy hóa đơn có điều kiện & đồng thời) | `BE3` phối hợp `BE4`, `FE8` |