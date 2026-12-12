---
project: ExMa — NHÓM 08
title: Git commit history
render:
  paper: A4
  landscape: false
  cover: false
  toc: true
  toc-depth: 2
---

<style>
table { width: 100%; table-layout: fixed; }
th, td, code { overflow-wrap: anywhere; }
pre code { font-size: 7.5pt; line-height: 1.25; white-space: pre-wrap; overflow-wrap: anywhere; }
</style>

# 1 Phạm vi thống kê

- **Đồ án:** ExMa — Personal and Collaborative Expense Management System.
- **Đợt báo cáo:** Template 3 (**Bản chốt nộp `submission/`** cập nhật sau `PR #35`, bổ sung `.mailmap` chuẩn hóa danh tính Git và ghi nhận đầy đủ tới `PR #36` / `PR #37`, sẵn sàng chạy `tools/docs/render.py` xuất `commit-history.pdf`).
- **Thời điểm tổng hợp:** 12/12/2026 14:01:03 UTC+07:00.
- **Branch đang làm việc:** `docs/24120219-final-submission-docs` (`PR #36`, tách từ `origin/main` `65e9f53`).
- **HEAD tại thời điểm thống kê:** `202aba3c53f296ae38620ebe18799b8c1863cba5`; commit mới nhất có ngày tác giả `2026-12-12T13:44:39+07:00`.
- **Mốc `origin/main` hiện tại:** `65e9f5324ba36d1f500227be5b2bd20a95995331` (`206` commits; ngày tác giả `2026-12-12T09:50:18+07:00`).
- **Số commit trên nhánh nộp (`HEAD`):** 209, gồm 170 commit không phải merge và 39 commit merge.
- **Tổng số commit duy nhất trên toàn bộ nhánh remote (`--remotes`):** 215 (gồm 209 commit trên `HEAD` + 5 commit của `PR #37` tại `af912c4` trên `origin/feature/24120189-ai-extension` + 1 commit tài nguyên Figma `9690547`; loại trừ dữ liệu lưu tạm `refs/stash` nội bộ nên `--all` có 219 đối tượng).
- **Chuẩn hóa danh tính tác giả (`.mailmap`):** Do một số thành viên sử dụng nhiều email/tên Git khác nhau trong lịch sử (ví dụ email cá nhân `leminhquan0301@gmail.com` / `24120219@student.hcmus.edu.vn` và alias GitHub `Wuandring`, `Quii29`, `Kh4nq`, `TruongVox656`), repo bổ sung tệp `.mailmap` ở thư mục gốc để gộp nhất quán về **4 danh tính thành viên duy nhất** mà không viết lại hay làm thay đổi bất kỳ commit hash lịch sử nào.
- **Mốc đối chiếu Template 2:** bản `docs/git_history/template2/submission/commit-history.md`, lập ngày 28/11/2026, ghi nhận 110 commit với `--all` và 105 commit trên `origin/main` tại `7919e42189e8a68a33822350a2b81f1e81aa1ad1`.
- **Phần tăng thêm so với snapshot Template 2:** 104 commit mới trên `HEAD` chưa xuất hiện trong 110 hash của snapshot Template 2 (trong đó `101` commit đã hợp nhất vào `origin/main` `65e9f53` và +3 commit tài liệu nộp `PR #36` trên `HEAD`).

**Quy tắc đếm:** mỗi hash chỉ tính một lần dù xuất hiện trên nhiều nhánh. Commit merge được tách riêng; các đối tượng `git stash` không tính vào thống kê đóng góp.

# 2 Thống kê theo Git author

## 2.1. Tổng số commit trong toàn bộ lịch sử (đã gộp theo `.mailmap`)

Nguồn: `git shortlog -sne --remotes` (tự động áp dụng `.mailmap`). Mỗi thành viên chỉ xuất hiện **đúng một dòng** theo tên và email chuẩn hóa:

| Thành viên (MSSV) | Danh tính chuẩn hóa (`.mailmap`) | Số commit (`--remotes`) |
| :--- | :--- | ---: |
| Nguyễn Quốc Huy (24120063) | Nguyễn Quốc Huy &lt;24120063@student.hcmus.edu.vn&gt; | 50 |
| Nguyễn Phước Khang (24120189) | Nguyễn Phước Khang &lt;nguyentuvt3112@gmail.com&gt; | 44 |
| Nguyễn Lê Minh Quân (24120219) | Nguyễn Lê Minh Quân &lt;24120219@student.hcmus.edu.vn&gt; | 95 |
| Võ Đình Trường (24120234) | Võ Đình Trường &lt;tvo56140@gmail.com&gt; | 26 |
| **Tổng cộng** | | **215** |

Đối chiếu tiến độ lũy kế toàn dự án: Template 0 ghi nhận **23 commit**, Template 1 ghi nhận **44 commit**, Template 2 ghi nhận **110 commit**, và Template 3 (`--remotes` hiện tại) ghi nhận **215 commit**.

## 2.2. Đóng góp đã tích hợp trên nhánh nộp (`HEAD`) và phần tăng thêm sau Template 2

Phạm vi lũy kế là toàn bộ `209` commit đi tới được từ `HEAD` (`202aba3`). Phần tăng thêm là `104` hash trong phạm vi đó **chưa xuất hiện trong 110 hash của snapshot Template 2**:

| Thành viên / MSSV | Lũy kế trên `HEAD` | Mới: không merge | Mới: merge | Tổng mới |
| :--- | ---: | ---: | ---: | ---: |
| Nguyễn Quốc Huy (24120063) | 50 | 18 | 3 | 21 |
| Nguyễn Phước Khang (24120189) | 38 | 12 | 2 | 14 |
| Nguyễn Lê Minh Quân (24120219) | 95 | 42 | 15 | 57 |
| Võ Đình Trường (24120234) | 26 | 11 | 1 | 12 |
| **Tổng cộng** | **209** | **83** | **21** | **104** |

**Diễn giải số lượng:** cột “Mới: không merge” là các commit thay đổi mã nguồn, kiểm thử, cấu hình hoặc tài liệu trong giai đoạn Template 3; cột “Mới: merge” là các commit hợp nhất nhánh/PR vào `main`. Số commit phản ánh hoạt động Git, không tự quy đổi thành tỷ lệ chấm công hay khối lượng kỹ thuật giữa các vai trò.

## 2.3. Quy tắc gộp danh tính (`.mailmap`) và các commit remote ngoài `HEAD`

Bảng đối chiếu các tên/email gốc trước khi gộp thành 4 dòng duy nhất ở Mục 2.1 (tránh lặp dòng do cùng một thành viên dùng nhiều email hoặc alias trên các máy khác nhau):

| Thành viên (MSSV) | Tên / Email gốc đã gộp trong `.mailmap` | Tổng commit (`--remotes`) |
| :--- | :--- | ---: |
| Nguyễn Quốc Huy (24120063) | `Quii29 <24120063@student.hcmus.edu.vn>` (43)<br>`Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>` (7) | 50 |
| Nguyễn Phước Khang (24120189) | `Kh4nq <nguyentuvt3112@gmail.com>` (36)<br>`Nguyễn Phước Khang <nguyentuvt3112@gmail.com>` (8) | 44 |
| Nguyễn Lê Minh Quân (24120219) | `Wuandring <leminhquan0301@gmail.com>` (69)<br>`Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>` (17)<br>`Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>` (9) | 95 |
| Võ Đình Trường (24120234) | `TruongVox656 <tvo56140@gmail.com>` (26) | 26 |
| **Tổng cộng** | | **215** |

Chênh lệch giữa `--remotes` (`215`) và `HEAD` (`209`) là **6 commit** nằm trên các nhánh remote khác:

| Hash | Tác giả chuẩn hóa | Nội dung commit | Trạng thái |
| :--- | :--- | :--- | :--- |
| `af912c4` | Nguyễn Phước Khang | fix(ocr): guard batch entry and completion, currency review and correction bounds | Nhánh `origin/feature/24120189-ai-extension` (`PR #37`, đã qua CI `409/409`, chờ merge vào `main`) |
| `1d5b3b6` | Nguyễn Phước Khang | fix(bills): prevent VND overflow and retain edits during history refresh | Nhánh `origin/feature/24120189-ai-extension` (`PR #37`, đã qua CI `409/409`, chờ merge vào `main`) |
| `c10af98` | Nguyễn Phước Khang | feat(ocr): queue Android receipts and save reviewed drafts independently | Nhánh `origin/feature/24120189-ai-extension` (`PR #37`, đã qua CI `409/409`, chờ merge vào `main`) |
| `7c7fc2e` | Nguyễn Phước Khang | feat(ai): suggest confirmed OCR and category corrections from scoped SQLite history | Nhánh `origin/feature/24120189-ai-extension` (`PR #37`, đã qua CI `409/409`, chờ merge vào `main`) |
| `cd211f9` | Nguyễn Phước Khang | fix(ai): guard VND review and preserve weighted beneficiary choices | Nhánh `origin/feature/24120189-ai-extension` (`PR #37`, đã qua CI `409/409`, chờ merge vào `main`) |
| `9690547` | Nguyễn Phước Khang | docs: add ExMa Figma export pack (20 PNG at 2x, keep main files) | Nhánh `origin/exma-figma-exports-20261110` (đã có trong snapshot Template 2; ngoài `HEAD`) |

# 3 Lịch sử commit đầy đủ

Lệnh thực hiện với `.mailmap` chuẩn hóa tác giả:

```text
git log --use-mailmap --graph --remotes --stat
```

Dữ liệu dưới đây được trích nguyên trạng từ lệnh trên (bỏ khoảng trắng thừa cuối dòng khi lưu Markdown). Các commit thuộc `PR #37` hiển thị trên nhánh `origin/feature/24120189-ai-extension` chưa merge vào `main` tại thời điểm xuất.

```text
* commit 202aba3c53f296ae38620ebe18799b8c1863cba5
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Sat Dec 12 13:44:39 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(template3): sync PR #37 AI extension and 409/409 CI results into PR #36
|
|  docs/ai_logs/template3/submission/ai_usage_report.md | 12 ++++++------
|  docs/reports/template3/submission/report.md          | 13 +++++++------
|  2 files changed, 13 insertions(+), 12 deletions(-)
|
* commit c0567fe4d1eaeef774439016c5a32d6818c3da2f
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Sat Dec 12 10:00:15 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(template3): refine AI usage log content and remove unattributed session
|
|  .../template3/submission/ai_usage_report.md       | 171 +++++++++-----------
|  1 file changed, 80 insertions(+), 91 deletions(-)
|
* commit 2a12b61dc1874e0eb9ec489a5c3dead59a5ff88c
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Sat Dec 12 09:51:32 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(template3): finalize submission report and polish AI log after PR #35
|
|  .../template3/submission/ai_usage_report.md       | 53 +++++++++++++--------
|  docs/reports/template3/submission/report.md       | 15 +++---
|  2 files changed, 40 insertions(+), 28 deletions(-)
|
| * commit af912c40e0e0ddfd77df8ad3909be1f4fd0d6fff
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Dec 12 13:22:50 2026 +0700
| |
| |     fix(ocr): guard batch entry and completion, currency review and correction bounds
| |
| |     Keep incomplete foreign prices unsavable, enforce exact Web totals and preserve native int64 limits. Cover the six review findings with regression tests.
| |
| |  src/mobile_app/lib/app/router.dart               |  18 +-
| |  .../lib/features/bills/domain/bill_input.dart    |   2 +-
| |  .../bills/presentation/bill_editor_screen.dart   |  14 +-
| |  .../bills/presentation/bill_item_dialog.dart     |   4 +-
| |  .../ocr/application/ocr_batch_controller.dart    |   7 +-
| |  .../ocr/application/ocr_review_controller.dart   |  12 +-
| |  .../features/ocr/domain/receipt_currency.dart    |  40 +++-
| |  .../ocr/presentation/ocr_batch_screen.dart       |  13 +-
| |  .../ocr/presentation/ocr_review_screen.dart      |   6 +
| |  .../ocr/presentation/ocr_scan_screen.dart        |  40 ++--
| |  .../smart_ai/corrections/correction_memory.dart  |   6 +-
| |  src/mobile_app/lib/shared/currency_format.dart   |   4 +
| |  src/mobile_app/lib/shared/exact_quantity.dart    |   8 +-
| |  .../test/ai/correction_memory_test.dart          |  14 ++
| |  .../test/ai/extension_compatibility_test.dart    |  85 +++++++++
| |  src/mobile_app/test/ai/ocr_batch_test.dart       | 189 ++++++++++++++++++-
| |  .../test/ai/vnd_total_boundary_test.dart         |  33 ++++
| |  17 files changed, 454 insertions(+), 41 deletions(-)
| |
| * commit 1d5b3b6ffc9dce83ba64d97fcac73df75d5dc9ff
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Dec 12 11:00:44 2026 +0700
| |
| |     fix(bills): prevent VND overflow and retain edits during history refresh
| |
| |  .../lib/core/domain/bill_splitter.dart           | 12 ++--
| |  .../application/bill_editor_controller.dart      | 26 ++++++-
| |  .../lib/features/bills/domain/bill_input.dart    | 10 +++
| |  .../bills/presentation/bill_item_dialog.dart     |  2 +
| |  .../ocr/application/ocr_review_controller.dart   | 17 +++--
| |  .../ocr/presentation/ocr_review_screen.dart      | 10 ++-
| |  .../test/ai/correction_memory_test.dart          | 24 +++++++
| |  .../test/ai/extension_compatibility_test.dart    | 73 ++++++++++++++++++++
| |  src/mobile_app/test/ai/ocr_batch_test.dart       |  1 -
| |  9 files changed, 158 insertions(+), 17 deletions(-)
| |
| * commit c10af98af1a9430782284e14ff883972cac5f733
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Dec 12 10:52:03 2026 +0700
| |
| |     feat(ocr): queue Android receipts and save reviewed drafts independently
| |
| |  .../application/bill_editor_controller.dart      | 128 ++++---
| |  .../bills/presentation/bill_editor_screen.dart   |  21 +-
| |  .../bills/presentation/bill_item_dialog.dart     |  12 +-
| |  .../guest/data/guest_bill_repository.dart        |   8 +-
| |  .../ocr/application/ocr_batch_controller.dart    | 247 +++++++++++++
| |  .../ocr/application/ocr_review_controller.dart   |   1 +
| |  .../features/ocr/domain/receipt_currency.dart    |   3 +-
| |  .../ocr/presentation/ocr_batch_screen.dart       | 222 +++++++++++
| |  .../ocr/presentation/ocr_edit_line_screen.dart   |  16 +-
| |  .../ocr/presentation/ocr_review_screen.dart      |  30 +-
| |  .../ocr/presentation/ocr_scan_screen.dart        |  65 ++++
| |  .../ocr/presentation/receipt_image_screen.dart   |  17 +-
| |  .../image/correcting_receipt_image_picker.dart   |  47 ++-
| |  .../test/ai/extension_compatibility_test.dart    |  36 ++
| |  src/mobile_app/test/ai/ocr_batch_test.dart       | 368 +++++++++++++++++++
| |  15 files changed, 1144 insertions(+), 77 deletions(-)
| |
| * commit 7c7fc2e84ea4094d85f43f409d2867986eec73d9
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Dec 12 10:42:47 2026 +0700
| |
| |     feat(ai): suggest confirmed OCR and category corrections from scoped SQLite history
| |
| |  src/mobile_app/lib/app/router.dart               |   5 +-
| |  .../lib/core/storage/exma_local_db.dart          |  26 +-
| |  .../application/bill_editor_controller.dart      |  51 +++-
| |  .../bills/presentation/bill_editor_screen.dart   |   2 +-
| |  .../bills/presentation/bill_item_dialog.dart     |  27 +-
| |  .../ocr/application/ocr_review_controller.dart   |  16 +-
| |  .../ocr/presentation/ocr_edit_line_screen.dart   |  14 +-
| |  .../ocr/presentation/ocr_review_screen.dart      |   5 +-
| |  .../ocr/presentation/ocr_scan_screen.dart        |   5 +-
| |  .../smart_ai/corrections/correction_hints.dart   |  67 +++++
| |  .../smart_ai/corrections/correction_memory.dart  | 164 ++++++++++++
| |  .../test/ai/correction_memory_test.dart          | 267 +++++++++++++++++++
| |  12 files changed, 635 insertions(+), 14 deletions(-)
| |
| * commit cd211f97f420c75318f3d5934df9975ec2f8f914
|/  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
|   Date:   Sat Dec 12 10:38:36 2026 +0700
|
|       fix(ai): guard VND review and preserve weighted beneficiary choices
|
|    .../application/bill_editor_controller.dart      |  28 ++--
|    .../bills/presentation/bill_editor_screen.dart   |   8 ++
|    .../bills/presentation/bill_item_dialog.dart     |  55 +++++---
|    .../features/ocr/domain/receipt_currency.dart    |  11 ++
|    .../ocr/presentation/ocr_review_screen.dart      |   4 +-
|    .../ocr/presentation/ocr_scan_screen.dart        |   9 ++
|    src/mobile_app/lib/shared/currency_format.dart   |  30 ++--
|    .../test/ai/extension_compatibility_test.dart    | 139 +++++++++++++++++++
|    8 files changed, 232 insertions(+), 52 deletions(-)
|
*   commit 65e9f5324ba36d1f500227be5b2bd20a95995331
|\  Merge: 5966cdf 097b124
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Dec 12 09:50:18 2026 +0700
| |
| |     Merge pull request #35 from Kh4nq/feat/24120219-ratio-currency-group-members
| |
| |     [Nguyen Le Minh Quan - 24120219] feat(backend,mobile): ratio/percent split, multi-currency snapshot, and group leave/remove
| |
| * commit 097b12462ce6c4cb5d8bf818ac135f12f3907af2
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Dec 12 09:44:31 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] fix(backend,mobile): prevent freezes, lockups, infinite spinners, and DB hangs
| |
| |  src/backend/app/core/idempotency.py              |  4 +-
| |  src/backend/app/database.py                      | 19 +++++-
| |  src/backend/app/features/bills/service.py        |  7 ++-
| |  src/backend/app/features/groups/service.py       |  8 +--
| |  .../app/features/notifications/fcm_adapter.py    | 11 ++--
| |  src/backend/app/features/notifications/router.py |  4 +-
| |  .../app/features/notifications/service.py        |  2 +
| |  .../main/kotlin/vn/exma/ai/ReceiptMlKitPlugin.kt | 17 ++++-
| |  .../auth/application/auth_controller.dart        | 65 +++++++++++++-------
| |  .../auth/presentation/verify_otp_screen.dart     | 13 ++--
| |  .../bills/presentation/bill_editor_screen.dart   | 12 +++-
| |  .../groups/application/group_providers.dart      | 10 +--
| |  .../ocr/presentation/ocr_scan_screen.dart        | 13 +++-
| |  .../ocr/presentation/receipt_image_screen.dart   |  6 ++
| |  .../application/settlement_providers.dart        | 14 ++++-
| |  .../presentation/payment_profile_screen.dart     | 39 ++++++++----
| |  .../presentation/transfer_qr_screen.dart         | 10 +++
| |  .../bill_repository_beneficiary_history.dart     |  7 ++-
| |  .../image/correcting_receipt_image_picker.dart   | 14 ++++-
| |  .../smart_ai/receipt/ml_kit_ocr_engine.dart      |  6 +-
| |  20 files changed, 208 insertions(+), 73 deletions(-)
| |
| * commit 0e7aac83f91cafdb7647971a5d7470d6e6894653
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Dec 12 08:52:40 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] test(backend): fix claim-request 200 status and item mutation in demo regression test
| |
| |  src/backend/tests/test_ratio_currency_groups.py | 31 +++++++++++++++------
| |  1 file changed, 22 insertions(+), 9 deletions(-)
| |
| * commit 1756d425e35a8dfaa285d40008c3a2eb2e355bfd
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Dec 12 08:40:13 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] fix(backend,mobile,docs): harden main demo flows and update submission reports
| |
| |  .../template3/submission/ai_usage_report.md      |  28 +++-
| |  docs/reports/template3/submission/report.md      |  76 +++++++--
| |  src/backend/app/features/bills/service.py        |  29 +++-
| |  src/backend/app/features/groups/service.py       |  75 +++++++++
| |  src/backend/scripts/reset_demo_seed.py           |   5 +
| |  src/backend/tests/test_ratio_currency_groups.py  | 163 +++++++++++++++++++
| |  .../auth/presentation/register_screen.dart       |   4 +
| |  .../application/bill_editor_controller.dart      |  12 +-
| |  .../bills/data/mock_bill_repository.dart         |  12 +-
| |  .../bills/presentation/bill_detail_screen.dart   |  10 +-
| |  .../bills/presentation/bill_editor_screen.dart   |  10 +-
| |  .../bills/presentation/bill_item_dialog.dart     |  72 ++++++--
| |  .../bills/presentation/bill_widgets.dart         |   8 +
| |  .../groups/data/mock_group_repository.dart       |   1 +
| |  .../groups/presentation/group_detail_screen.dart |   2 +
| |  .../application/notification_controller.dart     |   7 +-
| |  .../domain/notification_models.dart              |   9 +-
| |  .../presentation/notifications_screen.dart       |   6 +
| |  .../presentation/monthly_stats_screen.dart       |  34 ++--
| |  .../presentation/transfer_qr_screen.dart         |  81 ++++++---
| |  .../ratio_currency_group_members_test.dart       | 157 ++++++++++++++++++
| |  21 files changed, 725 insertions(+), 76 deletions(-)
| |
| * commit 6b6aa49ed25d1813502f9936dd12fd0e82607dfa
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Dec 12 01:00:10 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] fix(backend): use TransferItem.payer_id/payee_id in group leave/remove guard
| |
| |  src/backend/app/features/groups/service.py | 4 ++--
| |  1 file changed, 2 insertions(+), 2 deletions(-)
| |
| *   commit f88cef72f644a4bcf74e0f48fddd90f63d52fda8
| |\  Merge: 00091b2 5966cdf
| |/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/|   Date:   Sat Dec 12 00:39:01 2026 +0700
| |
| |       Merge remote-tracking branch 'origin/main' into feat/24120219-ratio-currency-group-members
| |
* |   commit 5966cdfbdaf8480e274db2cce4504678a42dc8c4
|\ \  Merge: 7f9b8fb 78b5621
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Sat Dec 12 00:38:27 2026 +0700
| | |
| | |     Merge pull request #34 from Kh4nq/fix/24120234-be-bugfixes
| | |
| | |     [Vo Dinh Truong - 24120234] fix(backend): fix draft claim visibility, personal balances, validation messages, and search/bill filters
| | |
| * | commit 78b5621d71b92cd6a0b1516721a12a3fab472ef1
|/ /  Author: Võ Đình Trường <tvo56140@gmail.com>
| |   Date:   Fri Dec 11 23:51:47 2026 +0700
| |
| |       [Vo Dinh Truong - 24120234] fix(backend): fix draft claim visibility, personal balances, validation messages, and search/bill filters
| |
| |    src/backend/app/core/permissions.py             | 15 ++++-
| |    src/backend/app/features/bills/service.py       |  8 ++-
| |    .../app/features/search_stats/service.py        | 10 +++-
| |    .../app/features/settlements/calculator.py      | 14 ++---
| |    src/backend/app/features/settlements/service.py | 49 +++++----------
| |    src/backend/app/main.py                         | 59 +++++++++++++++++--
| |    src/backend/tests/test_bills_cancel.py          | 43 ++++++++++++++
| |    src/backend/tests/test_core_refactor_units.py   | 37 ++++++++++--
| |    src/backend/tests/test_groups_claims.py         | 10 ++++
| |    src/backend/tests/test_search_stats.py          | 15 +++++
| |    10 files changed, 198 insertions(+), 62 deletions(-)
| |
* |   commit 7f9b8fbaf0a1b88bcc0658f3c0d4ad187e93801b
|\ \  Merge: 5a47418 a35a172
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Fri Dec 11 20:30:46 2026 +0700
| | |
| | |     Merge pull request #33 from Kh4nq/fix/24120219-everyday-ux-polish
| | |
| | |     [Nguyen Le Minh Quan - 24120219] fix(mobile): resolve everyday-user UX, state sync, and input bugs
| | |
* | |   commit 5a47418b0233802030d487c24e0e1fb4d7f83438
|\ \ \  Merge: e0cd279 77a63de
| | | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | | Date:   Fri Dec 11 20:30:33 2026 +0700
| | | |
| | | |     Merge pull request #32 from Kh4nq/docs/24120063-dp12-template3-report
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template3): complete DP12 personal drafts, RP2 merged reports and commit-history
| | | |
| * | | commit 77a63de01ed6b1694d69900587306ee421aee068
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Dec 11 16:16:29 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template3): refresh commit-history.md for RP2 submission
| | | |
| | | |  .../template3/submission/commit-history.md    | 309 ++++++++++--------
| | | |  1 file changed, 179 insertions(+), 130 deletions(-)
| | | |
| * | | commit c606ccfbf6113b7bf4bce42f840e4c72e6de2f76
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Dec 11 16:14:02 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template3): merge RP2 report and AI usage report from all 4 drafts
| | | |
| | | |  .../template3/submission/ai_usage_report.md   | 538 +++++++++++++++
| | | |  docs/reports/template3/submission/report.md   | 652 ++++++++++--------
| | | |  2 files changed, 892 insertions(+), 298 deletions(-)
| | | |
| * | | commit bfa3f266470739fbee855663ee8d58ceba3e8d82
|/ / /  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | |   Date:   Fri Dec 11 14:14:25 2026 +0700
| | |
| | |       [Nguyen Quoc Huy - 24120063] docs(template3): add DP12 personal test report, AI log and README update
| | |
| | |    README.md                                     |  70 +-
| | |    .../template3/draft/NguyenQuocHuy_ai.md       |  32 +
| | |    .../template3/draft/NguyenQuocHuy_report.md   | 672 ++++++++++++++++++
| | |    3 files changed, 753 insertions(+), 21 deletions(-)
| | |
| | * commit 00091b2fb83405dec5f9addae55e2f3201f3b330
| |/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| |   Date:   Sat Dec 12 00:38:58 2026 +0700
| |
| |       [Nguyen Le Minh Quan - 24120219] feat(backend,mobile): add ratio/percent split, multi-currency snapshot, and group leave/remove
| |
| |    .../versions/0006_ratio_currency_support.py     |  84 +++++
| |    src/backend/app/features/bills/schemas.py       |  41 ++-
| |    src/backend/app/features/bills/service.py       |  42 ++-
| |    src/backend/app/features/bills/splitter.py      |  80 +++-
| |    src/backend/app/features/groups/router.py       | 135 +++++++
| |    src/backend/app/features/groups/service.py      | 211 ++++++++++-
| |    src/backend/app/models.py                       |  19 +
| |    src/backend/tests/test_core_refactor_units.py   |  11 +-
| |    src/backend/tests/test_ratio_currency_groups.py | 251 +++++++++++++
| |    src/backend/tests/test_ratio_currency_units.py  |  63 ++++
| |    .../lib/core/domain/bill_splitter.dart          |  66 +++-
| |    .../lib/core/storage/exma_local_db.dart         |  26 +-
| |    .../application/bill_editor_controller.dart     | 106 +++++-
| |    .../bills/data/mock_bill_repository.dart        |  21 +-
| |    .../lib/features/bills/domain/bill_input.dart   |  63 +++-
| |    .../lib/features/bills/domain/bill_models.dart  |  18 +
| |    .../bills/presentation/bill_detail_screen.dart  |  29 +-
| |    .../bills/presentation/bill_editor_screen.dart  | 118 +++++-
| |    .../bills/presentation/bill_item_dialog.dart    | 215 ++++++++++-
| |    .../groups/data/mock_group_repository.dart      | 130 +++++++
| |    .../groups/data/remote_group_repository.dart    |  52 +++
| |    .../groups/domain/group_repository.dart         |  11 +
| |    .../presentation/group_detail_screen.dart       | 197 +++++++++-
| |    .../guest/data/guest_bill_repository.dart       |  20 +
| |    src/mobile_app/lib/shared/currency_format.dart  | 114 ++++++
| |    .../ratio_currency_group_members_test.dart      | 342 ++++++++++++++++++
| |    26 files changed, 2404 insertions(+), 61 deletions(-)
| |
| * commit a35a172df22b824ca3c91d44754b2b470b574ead
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Fri Dec 11 18:08:54 2026 +0700
|
|       [Nguyen Le Minh Quan - 24120219] fix(mobile): resolve everyday-user UX, state sync, and input bugs
|
|       Summary of everyday-user FE fixes (src/mobile_app/ only):
|
|       - Vietnamese number parsing (50.000 / 1,5), ExactQuantity value equality, removed-member & AI suggestion display fixes
|
|       - Bill Editor / Detail / Cancel / Vault / Guest sync: Riverpod provider invalidations, PopScope step-back & unsaved guard, filter dropdown defaults, Guest back navigation
|
|       - OCR Scan & Receipt viewer: preserve picked image on cancel, Back from review returns to scan, full-width InteractiveViewer zoom
|
|       - Groups / Claims / Auth / Notifications: await claims refresh before re-enabling buttons, reset filters across Guest->Account transition, catch NetworkUncertainException, pull-to-refresh on Home/Profile
|
|       - Settlement / VietQR / Search & Stats: hide Chưa thấy tiền when DISPUTED, non-tappable third-party batch transfers, DebtsScreen scope params, VietQR bank codes & diacritic-safe memo, debounced ItemSearchQuery + month bounds
|
|       - Verified: flutter analyze --no-pub (0 issues) and flutter test (331/331 passed on origin/main e0cd279)
|
|    src/mobile_app/lib/app/router.dart               |   5 +-
|    .../auth/application/auth_controller.dart        |   4 +
|    .../features/auth/presentation/login_screen.dart |   7 +-
|    .../auth/presentation/profile_screen.dart        |  12 +
|    .../auth/presentation/register_screen.dart       |  14 +-
|    .../application/bill_cancel_controller.dart      |   6 +
|    .../application/bill_editor_controller.dart      |  53 ++++-
|    .../bills/presentation/bill_cancel_screen.dart   |  21 +-
|    .../bills/presentation/bill_detail_screen.dart   |  41 +++-
|    .../bills/presentation/bill_editor_screen.dart   | 153 +++++++++---
|    .../bills/presentation/bill_item_dialog.dart     |  89 +++++--
|    .../bills/presentation/bill_vault_screen.dart    | 143 ++++++------
|    .../bills/presentation/bill_widgets.dart         |   5 +-
|    .../groups/presentation/bill_claims_screen.dart  | 173 ++++++++------
|    .../presentation/claim_submission_screen.dart    |  23 +-
|    .../groups/presentation/group_detail_screen.dart |  21 +-
|    .../groups/presentation/groups_list_screen.dart  |  62 +++--
|    .../data/guest_search_stats_repository.dart      |  24 +-
|    .../home/presentation/guest_home_screen.dart     |  14 +-
|    .../features/home/presentation/home_screen.dart  |  21 +-
|    .../application/notification_controller.dart     |  18 +-
|    .../presentation/notifications_screen.dart       |  14 ++
|    .../ocr/presentation/ocr_edit_line_screen.dart   |  16 +-
|    .../ocr/presentation/ocr_scan_screen.dart        |  45 +++-
|    .../ocr/presentation/receipt_image_screen.dart   |   6 +-
|    .../domain/search_stats_repository.dart          |  27 +++
|    .../presentation/item_search_screen.dart         |  43 +++-
|    .../presentation/monthly_stats_screen.dart       |   7 +
|    .../presentation/price_history_screen.dart       |  29 ++-
|    .../application/settlement_providers.dart        |  67 +++++-
|    .../settlement/presentation/debts_screen.dart    |  44 +++-
|    .../presentation/settlement_create_screen.dart   |  97 +++++---
|    .../presentation/settlement_detail_screen.dart   |  98 ++++----
|    .../presentation/transfer_detail_screen.dart     |  36 ++-
|    src/mobile_app/lib/shared/exact_quantity.dart    |   7 +
|    src/mobile_app/lib/shared/vnd_format.dart        |  25 ++
|    .../features/everyday_user_ux_fixes_test.dart    | 233 +++++++++++++++++++
|    37 files changed, 1301 insertions(+), 402 deletions(-)
|
*   commit e0cd279bf2f2d3934bb87853aa4a6733dd469579
|\  Merge: b0f47e6 2cb5599
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 20:19:11 2026 +0700
| |
| |     Merge pull request #31 from Kh4nq/feat/24120234-be-smtp-qr-template3
| |
| |     [Vo Dinh Truong - 24120234] fix(backend): SmtpEmailAdapter staging/prod support & Template 3 drafts
| |
| * commit 2cb559952fbd2eb0d980310bbb1e98df25c6092a
| | Author: Võ Đình Trường <tvo56140@gmail.com>
| | Date:   Thu Dec 10 19:55:34 2026 +0700
| |
| |     [Vo Dinh Truong - 24120234] docs(template3): sync backend test count to 59/59 CI result and fix report cross-refs
| |
| |  .../template3/be_pytest_verification.md           | 10 ++++++++++
| |  .../template3/draft/VoDinhTruong_report.md        | 19 ++++++++++---------
| |  2 files changed, 20 insertions(+), 9 deletions(-)
| |
| * commit ea3023e3dc2f11fb1d9329640da62dbe54c282db
| | Author: Võ Đình Trường <tvo56140@gmail.com>
| | Date:   Thu Dec 10 19:35:11 2026 +0700
| |
| |     [Vo Dinh Truong - 24120234] docs(template3): add VoDinhTruong report and AI log drafts
| |
| |  docs/ai_logs/template3/draft/VoDinhTruong_ai.md  |  36 +++
| |  .../template3/draft/VoDinhTruong_report.md       | 295 +++++++++++++++++++
| |  2 files changed, 331 insertions(+)
| |
| * commit 6e80abe67080b7986ed0f88df3dbcac66da7c4b5
|/  Author: Võ Đình Trường <tvo56140@gmail.com>
|   Date:   Thu Dec 10 19:35:10 2026 +0700
|
|       [Vo Dinh Truong - 24120234] fix(backend): enable SmtpEmailAdapter on staging/prod with SMTP_SSL and STARTTLS support
|
|    src/backend/.env.example                       |  3 +-
|    src/backend/app/config.py                      | 11 ++-
|    src/backend/app/features/auth/email_adapter.py | 47 +++++++----
|    src/backend/tests/test_core_refactor_units.py  | 95 ++++++++++++++++++++++
|    4 files changed, 137 insertions(+), 19 deletions(-)
|
*   commit b0f47e6b3031f3ebbbd03c0c4988e13d4f74c200
|\  Merge: 8eafb01 7598edf
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 18:08:52 2026 +0700
| |
| |     Merge pull request #29 from Kh4nq/docs/24120219-fe12-sync-main
| |
| |     [Nguyen Le Minh Quan - 24120219] docs(template3): sync FE12 verification/report/AI log on main (321/321) and draft commit-history
| |
| * commit 7598edf95068fe6f54bb6e27e77a5cb49f46aaf9
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 12:43:01 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs(template3): sync FE12 verification/report/AI log on main (321/321) and draft commit-history
| |
| |     - Refresh fe_widget_verification.md on main 091c865 (flutter analyze 0 issues, 321/321 tests across 38 files, web build pass)
| |     - Sync NguyenLeMinhQuan_report.md and NguyenLeMinhQuan_ai.md through PR #26, #27, #28
| |     - Generate docs/git_history/template3/submission/commit-history.md matching Template 2 format (180 commits on origin/main, 185 --all, +75 since Template 2 snapshot)
| |     - Verified A4 PDF rendering via tools/docs/render.py (0 table overflow warnings)
| |
| |  .../template3/draft/NguyenLeMinhQuan_ai.md       |   14 +-
| |  .../template3/fe_widget_verification.md          |  170 +-
| |  .../template3/submission/commit-history.md       | 3185 ++++++++++++++++++
| |  .../template3/draft/NguyenLeMinhQuan_report.md   |   12 +-
| |  4 files changed, 3297 insertions(+), 84 deletions(-)
| |
* |   commit 8eafb01a498dd083a142d209359c5a38be30a3d6
|\ \  Merge: 091c865 d862175
| |/  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
|/|   Date:   Thu Dec 10 18:07:26 2026 +0700
| |
| |       Merge pull request #30 from Kh4nq/feature/24120063-dp11-release-tests-e2e
| |
| |       [Nguyen Quoc Huy - 24120063] feat(mobile,docs): DP11 release network config, DP automated tests and E2E verification log
| |
| * commit d862175a44a0844bbabb1a938e220473894df4b0
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 17:19:53 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs(template3): align DP11 E2E log with all 7 demo scenes and GUI smoke test
| |
| |  .../template3/e2e_demo_verification.md           | 20 ++++++++++++--------
| |  1 file changed, 12 insertions(+), 8 deletions(-)
| |
| * commit b2fc3d87a48801880c5ff8bee30a5a4b4063c2da
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 13:59:21 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs(template3): add DP11 E2E demo rehearsal and release APK verification log
| |
| |  .../template3/e2e_demo_verification.md           | 69 ++++++++++++++++++++
| |  1 file changed, 69 insertions(+)
| |
| * commit 172acadbc910609623b4de94de0dfb0ad911b8ae
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 12:28:47 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] test(mobile): complete DP11 automated coverage for TC-01..TC-05 and TC-36..TC-37
| |
| |  .../test/features/auth/auth_flow_test.dart       | 78 ++++++++++++++++++
| |  .../test/features/guest/guest_sqlite_test.dart   | 84 ++++++++++++++++++++
| |  .../notifications/notifications_test.dart        | 39 +++++++++
| |  3 files changed, 201 insertions(+)
| |
| * commit 378669ba133f0c7527199ed72b681e9d7396d5d2
|/  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
|   Date:   Thu Dec 10 12:06:28 2026 +0700
|
|       [Nguyen Quoc Huy - 24120063] feat(mobile): add local-only network_security_config for Android release APK
|
|    src/mobile_app/android/app/src/main/AndroidManifest.xml   |  1 +
|    .../app/src/main/res/xml/network_security_config.xml      | 11 +++++++++++
|    2 files changed, 12 insertions(+)
|
*   commit 091c865015f357fb1f934499d52a24f68c0d3e5f
|\  Merge: 44d09e7 39aa072
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Dec 10 01:34:56 2026 +0700
| |
| |     Merge pull request #28 from Kh4nq/feature/24120189-ai-verification
| |
| |     [Nguyen Phuoc Khang - 24120189] feat(ai): finalize Template 3 OCR pipeline and acceptance testing
| |
| * commit 39aa072ba3a770c130e2dbbb32675d06c91bf845
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Wed Dec 9 23:02:36 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs(template3): add missing AI usage evidence
| |
| |  .../template3/evidence/NguyenPhuocKhang/6.png       | Bin 0 -> 77742 bytes
| |  1 file changed, 0 insertions(+), 0 deletions(-)
| |
| * commit ea2b32cea3a3b9d4f4b9dd0e233d1633f29937f7
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Wed Dec 9 23:00:17 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs(template3): finalize AI testing reports and usage evidence
| |
| |  .../template3/draft/NguyenPhuocKhang_ai.md       |  31 +
| |  .../template3/evidence/NguyenPhuocKhang/1.png    | Bin 0 -> 71101 bytes
| |  .../template3/evidence/NguyenPhuocKhang/2.png    | Bin 0 -> 68073 bytes
| |  .../template3/evidence/NguyenPhuocKhang/3.png    | Bin 0 -> 56970 bytes
| |  .../template3/evidence/NguyenPhuocKhang/4.png    | Bin 0 -> 74499 bytes
| |  .../template3/evidence/NguyenPhuocKhang/5.png    | Bin 0 -> 78167 bytes
| |  .../template3/ai_benchmark_verification.md       | 170 +++++
| |  .../template3/draft/NguyenPhuocKhang_report.md   | 736 +++++++++++++++++++
| |  .../submission/images/ai-frozen-metrics.svg      |   1 +
| |  .../images/ai-ocr-evaluation-pipeline.svg        |   1 +
| |  10 files changed, 939 insertions(+)
| |
| * commit 28e018d34a2f481f3b4611648afbd61c653f2cb7
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Wed Dec 9 21:05:51 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] test(ai): complete OCR acceptance and regression coverage
| |
| |  .../test/ai/ai8_review_integration_test.dart     |  44 ++++-
| |  .../test/ai/ai_draft_acceptance_test.dart        |  54 ++++++
| |  .../test/ai/ai_fe_integration_test.dart          |   1 +
| |  .../test/ai/ai_platform_composition_test.dart    |   2 +
| |  .../test/ai/receipt_final_refinement_test.dart   | 178 +++++++++++++++++++
| |  .../test/ai/receipt_image_memory_store_test.dart |  88 +++++++++
| |  .../test/ai/receipt_native_refinement_test.dart  | 110 ++++++++++++
| |  7 files changed, 475 insertions(+), 2 deletions(-)
| |
| * commit 32a1a1b885f9b06959c6971e62e7b99e023ed1fe
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Wed Dec 9 21:05:50 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] feat(ai): refine receipt parsing and financial safety
| |
| |  .../smart_ai/receipt/layout_receipt_parser.dart  |  87 ++++++++++++--
| |  .../smart_ai/receipt/receipt_boundary.dart       |  23 ++++
| |  .../receipt/receipt_observation_refinement.dart  | 113 +++++++++++++++++++
| |  .../receipt/vietnamese_receipt_parser.dart       |   1 +
| |  4 files changed, 214 insertions(+), 10 deletions(-)
| |
| * commit d7c2025664f31512a74904bda9dc69293ae2a9eb
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Wed Dec 9 21:05:49 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] fix(ai): finalize receipt image lifecycle and platform UX
| |
| |  .../features/ocr/application/ocr_providers.dart  | 15 ++++
| |  .../ocr/data/receipt_image_memory_store.dart     | 64 ++++++++++++++--
| |  .../features/ocr/data/receipt_image_picker.dart  |  6 +-
| |  .../ocr/presentation/ocr_scan_screen.dart        | 79 +++++++++++++-------
| |  .../application/ai_platform_composition.dart     | 27 ++++---
| |  5 files changed, 145 insertions(+), 46 deletions(-)
| |
* |   commit 44d09e708c369dd66a0d3ef90d2f0b3c7b329198
|\ \  Merge: f76d0ed 802e576
| |/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/|   Date:   Thu Dec 10 01:34:38 2026 +0700
| |
| |       Merge pull request #27 from Kh4nq/fix/24120219-real-mode-handoff
| |
| |       [Nguyen Le Minh Quan - 24120219] feat(mobile): harden real-mode cross-platform flows, offline session restore, and completion handoff
| |
| * commit 802e57635de082f4726884d066abe53397b4d665
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Wed Dec 9 03:43:32 2026 +0700
|
|       [Nguyen Le Minh Quan - 24120219] feat(mobile): harden real-mode cross-platform flows, offline session restore, and completion handoff
|
|       - Auto-select platform baseUrl and X-Client-Platform via AppConfig.forCurrentPlatform
|       - Support cross-platform bytes-based QR multipart upload with image/png & image/jpeg DioMediaType and multipart boundary preservation
|       - Persist minimal CachedSessionUser in SecureTokenStore for offline cold-start session restore (HT-02) and clear isNetworkOffline on reconnection
|       - Silently refresh unread notification badge on MainShell tab switch and app resume
|       - Build valid Napas247 VietQR QuickLink URLs and deduplicate demo AI overrides in main.dart
|       - Update cross-role platform completion handoff doc (AI on-device scope, BE SMTP/QR checklist, DP APK/FCM/PDF checklist)
|       - Add unit and widget tests (301/301 flutter test passing, 0 analyzer issues, web build verified)
|
|    docs/tasks/platform-completion-handoff.md        |  26 +-
|    src/mobile_app/lib/app/main_shell.dart           |  21 +-
|    src/mobile_app/lib/core/config/env.dart          |  38 +++
|    src/mobile_app/lib/core/network/api_client.dart  |   2 +
|    .../lib/core/network/dio_api_client.dart         |  90 ++++++-
|    .../lib/core/network/network_providers.dart      |   8 +-
|    .../lib/core/session/session_state.dart          |  64 ++++-
|    .../lib/core/storage/secure_token_store.dart     |  29 +-
|    .../auth/application/auth_controller.dart        |  50 +++-
|    .../application/notification_controller.dart     |  22 ++
|    .../application/settlement_providers.dart        |  82 +++++-
|    .../data/mock_settlement_repository.dart         |   7 +-
|    .../data/remote_settlement_repository.dart       |   4 +
|    .../settlement/domain/settlement_repository.dart |   2 +
|    .../presentation/payment_profile_screen.dart     |   4 +
|    .../presentation/transfer_detail_screen.dart     |   8 +-
|    .../presentation/transfer_qr_screen.dart         |   8 +-
|    src/mobile_app/lib/main.dart                     |  17 +-
|    .../test/core/network/dio_api_client_test.dart   |  97 +++++++
|    .../features/app_completeness_polish_test.dart   | 270 +++++++++++++++++++
|    .../test/features/auth/auth_flow_test.dart       |  37 ++-
|    .../bills/refactor_cache_and_screens_test.dart   |   2 +
|    .../bills/remote_bill_repository_test.dart       |   2 +
|    .../features/groups/fe3_groups_claims_test.dart  |   2 +
|    .../notifications/notifications_test.dart        |   2 +
|    .../search_stats/fe7_search_stats_test.dart      |   2 +
|    .../settlement/fe4_fe5_settlement_test.dart      |   8 +
|    .../workflow_concurrency_edge_cases_test.dart    |   2 +
|    28 files changed, 873 insertions(+), 33 deletions(-)
|
*   commit f76d0ed2bf068f7504bf139ce464812d4784c104
|\  Merge: 3183a74 1e33911
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Wed Dec 9 01:59:48 2026 +0700
| |
| |     Merge pull request #26 from Kh4nq/fix/24120219-workflow-concurrency-hardening
| |
| |     fix: harden end-to-end workflows, concurrency locking, idempotency, and cache safety
| |
| * commit 1e3391139160b011bf63356ac6f3ce3a7ccb97aa
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 21:43:24 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] fix(mobile): localize raw Dio connection errors in Vietnamese
| |
| |  .../lib/core/network/dio_api_client.dart         |  6 +++--
| |  .../auth/application/auth_controller.dart        |  3 +++
| |  .../test/core/network/dio_api_client_test.dart   | 27 ++++++++++++++++++++
| |  3 files changed, 34 insertions(+), 2 deletions(-)
| |
| * commit 773f64e1b00cb41b9ac07f53534d361c49856aa6
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 21:26:09 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] fix(mobile): fix CircularDependencyError on bill confirm and enable Android ML Kit & SQLite guest
| |
| |  src/mobile_app/android/gradle.properties         |   2 +
| |  .../application/bill_editor_controller.dart      |   6 +-
| |  .../groups/application/group_providers.dart      |  35 ++++-
| |  .../ocr/presentation/ocr_scan_screen.dart        |  14 +-
| |  .../application/settlement_providers.dart        |  10 +-
| |  src/mobile_app/lib/main.dart                     |  22 +++-
| |  .../features/app_completeness_polish_test.dart   | 132 +++++++++++++++++++
| |  7 files changed, 202 insertions(+), 19 deletions(-)
| |
| * commit 43a2cd1ad680f4dd71eb9d641847e83513b4d315
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 17:17:36 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] feat(mobile): polish UI, complete cross-platform flows, and add cross-role handoff
| |
| |  docs/tasks/platform-completion-handoff.md        |  53 ++++
| |  src/mobile_app/lib/app/router.dart               |   2 +
| |  src/mobile_app/lib/app/theme.dart                |   5 +
| |  .../auth/application/auth_controller.dart        |  20 ++
| |  .../auth/presentation/profile_screen.dart        |  80 ++++++
| |  .../auth/presentation/register_screen.dart       |   2 +-
| |  .../application/bill_editor_controller.dart      |  55 ++++-
| |  .../bills/presentation/bill_cancel_screen.dart   |   2 +-
| |  .../bills/presentation/bill_detail_screen.dart   |  10 +-
| |  .../bills/presentation/bill_editor_screen.dart   |  28 ++-
| |  .../bills/presentation/bill_item_dialog.dart     |  44 +++-
| |  .../bills/presentation/bill_vault_screen.dart    |  44 ++--
| |  .../bills/presentation/bill_widgets.dart         |   3 +-
| |  .../groups/application/group_providers.dart      |   5 +
| |  .../groups/data/mock_group_repository.dart       |  45 ++++
| |  .../groups/presentation/groups_list_screen.dart  |   6 +-
| |  .../features/home/presentation/home_screen.dart  | 130 +++++++++-
| |  .../application/notification_controller.dart     |  20 +-
| |  .../data/mock_notification_repository.dart       | 182 ++++++++++----
| |  .../ocr/data/receipt_image_memory_store.dart     |  40 +++
| |  .../features/ocr/data/receipt_image_picker.dart  |  15 +-
| |  .../ocr/presentation/ocr_scan_screen.dart        | 162 +++++++++----
| |  .../ocr/presentation/receipt_image_screen.dart   | 103 ++++++--
| |  .../presentation/item_search_screen.dart         | 232 ++++++++++++------
| |  .../presentation/monthly_stats_screen.dart       |  14 +-
| |  .../application/settlement_providers.dart        |   5 +
| |  .../data/mock_settlement_repository.dart         |  53 ++++
| |  .../settlement/presentation/debts_screen.dart    |  26 +-
| |  .../presentation/payment_profile_screen.dart     |  29 +++
| |  .../presentation/settlement_create_screen.dart   |   6 -
| |  .../presentation/transfer_detail_screen.dart     |   1 +
| |  src/mobile_app/test/app/router_guard_test.dart   |   2 +-
| |  .../features/app_completeness_polish_test.dart   | 242 +++++++++++++++++++
| |  .../test/features/auth/auth_flow_test.dart       |   2 +-
| |  .../test/features/bills/fe2_flow_test.dart       |   8 +-
| |  .../test/features/bills/fe8_flow_test.dart       |   8 +-
| |  .../search_stats/fe7_search_stats_test.dart      |   2 +-
| |  src/mobile_app/web/index.html                    |   9 +
| |  38 files changed, 1397 insertions(+), 298 deletions(-)
| |
| * commit 67d0740109b17772bb4ccd5316b1e78f2cc998a4
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 14:01:49 2026 +0700
| |
| |     feat(ui): sync ExMa Figma mascot, quick-add + popover, contour hills, and cohesive headers
| |
| |  src/mobile_app/lib/app/main_shell.dart           | 280 ++++++++--
| |  src/mobile_app/lib/app/router.dart               |   1 +
| |  src/mobile_app/lib/app/theme.dart                |  30 +-
| |  .../presentation/guest_require_login_screen.dart |  57 +-
| |  .../features/auth/presentation/login_screen.dart | 109 ++--
| |  .../auth/presentation/profile_screen.dart        |  17 +-
| |  .../auth/presentation/register_screen.dart       |  51 +-
| |  .../auth/presentation/verify_otp_screen.dart     |  45 +-
| |  .../bills/presentation/bill_editor_screen.dart   |  15 +
| |  .../bills/presentation/bill_trash_screen.dart    |   8 +-
| |  .../bills/presentation/bill_vault_screen.dart    |  72 ++-
| |  .../bills/presentation/bill_widgets.dart         | 375 ++++++++++---
| |  .../groups/presentation/groups_list_screen.dart  |  19 +-
| |  .../home/presentation/guest_home_screen.dart     |  74 ++-
| |  .../features/home/presentation/home_screen.dart  |  92 +---
| |  .../presentation/notifications_screen.dart       |  20 +-
| |  .../presentation/item_search_screen.dart         |  48 +-
| |  .../lib/shared/widgets/exma_illustrations.dart   | 532 +++++++++++++++++++
| |  .../test/features/home/home_and_shell_test.dart  | 127 +++++
| |  19 files changed, 1509 insertions(+), 463 deletions(-)
| |
| * commit e3acfe215bbb463efabbe9b2d4797b5546703b60
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 13:26:55 2026 +0700
| |
| |     fix: use SQLAlchemy execution_options(populate_existing=True) on queries
| |
| |  src/backend/app/features/groups/service.py      | 32 ++++++++++++++-------
| |  src/backend/app/features/settlements/service.py | 10 ++++---
| |  2 files changed, 28 insertions(+), 14 deletions(-)
| |
| * commit 79ecbdb89123120d4a7d7a659f7065b6cbec399d
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 13:20:01 2026 +0700
| |
| |     fix: silence unused variable lint RUF059 in ledger test
| |
| |  src/backend/tests/test_settlements_ledger.py | 2 +-
| |  1 file changed, 1 insertion(+), 1 deletion(-)
| |
| * commit b1e7865e23a4f6d9e4cb700c590d0f36afb44cc8
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Tue Dec 8 13:14:04 2026 +0700
|
|       fix: harden end-to-end workflows, concurrency locking, idempotency, and cache safety
|
|    src/backend/app/core/idempotency.py              |  59 +-
|    src/backend/app/features/auth/service.py         |  11 +-
|    src/backend/app/features/bills/router.py         |  22 +-
|    src/backend/app/features/groups/router.py        | 126 +++-
|    src/backend/app/features/groups/schemas.py       |   2 +
|    src/backend/app/features/groups/service.py       | 165 +++--
|    src/backend/app/features/notifications/router.py |  42 +-
|    .../app/features/notifications/service.py        |  54 +-
|    src/backend/app/features/settlements/router.py   |  94 ++-
|    src/backend/app/features/settlements/schemas.py  |  10 +-
|    src/backend/app/features/settlements/service.py  | 139 +++-
|    src/backend/tests/test_auth.py                   |  25 +
|    src/backend/tests/test_groups_claims.py          | 195 ++++++
|    src/backend/tests/test_settlements_ledger.py     |  79 +++
|    .../lib/core/network/dio_api_client.dart         |  22 +-
|    .../lib/core/network/network_providers.dart      |  13 +-
|    .../lib/core/session/session_state.dart          |  15 +
|    .../auth/application/auth_controller.dart        |  47 +-
|    .../application/bill_cancel_controller.dart      |  13 +
|    .../application/bill_editor_controller.dart      | 141 +++-
|    .../bills/data/mock_bill_repository.dart         |  48 +-
|    .../bills/data/remote_bill_repository.dart       |  62 ++
|    .../bills/presentation/bill_cancel_screen.dart   |  24 +-
|    .../bills/presentation/bill_detail_screen.dart   | 109 ++-
|    .../bills/presentation/bill_editor_screen.dart   | 105 ++-
|    .../bills/presentation/bill_item_dialog.dart     |   7 +-
|    .../bills/presentation/bill_trash_screen.dart    |  39 +-
|    .../bills/presentation/bill_widgets.dart         |  10 +-
|    .../groups/application/group_providers.dart      |  55 +-
|    .../groups/data/mock_group_repository.dart       |  86 ++-
|    .../groups/data/remote_group_repository.dart     |  13 +
|    .../features/groups/domain/group_repository.dart |   3 +
|    .../groups/presentation/bill_claims_screen.dart  |  66 +-
|    .../presentation/claim_submission_screen.dart    |  21 +-
|    .../groups/presentation/group_create_screen.dart |   8 +-
|    .../groups/presentation/group_detail_screen.dart |  42 +-
|    .../guest/data/guest_bill_repository.dart        |  76 ++-
|    .../home/presentation/guest_home_screen.dart     |   7 +-
|    .../domain/notification_models.dart              |   5 +-
|    .../presentation/notifications_screen.dart       |  34 +-
|    .../ocr/presentation/ocr_edit_line_screen.dart   |   7 +-
|    .../data/remote_search_stats_repository.dart     | 149 +++--
|    .../data/mock_settlement_repository.dart         |  34 +-
|    .../data/remote_settlement_repository.dart       |  38 +-
|    .../settlement/domain/settlement_repository.dart |   3 +-
|    .../presentation/payment_profile_screen.dart     |  68 +-
|    .../presentation/settlement_create_screen.dart   |  30 +-
|    .../workflow_concurrency_edge_cases_test.dart    | 666 +++++++++++++++++++
|    48 files changed, 2781 insertions(+), 308 deletions(-)
|
*   commit 3183a7417c207e0c05cd9c7e9e65b920ce5691db
|\  Merge: 0a46a2f dccdeb5
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 8 01:19:11 2026 +0700
| |
| |     Merge pull request #25 from Kh4nq/feat/24120219-template3-fe
| |
| |     [Nguyen Le Minh Quan - 24120219] feat(fe): FE0-T3, FE9-FE12, Figma Visual UI & sync main
| |
| * commit dccdeb5c378966dac27abcbb03d0fb4b2fd92209
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Mon Dec 7 10:25:46 2026 +0700
| |
| |     feat(fe): complete Figma UI parity across auth/shell/home/notifications and interactive web demo
| |
| |  src/mobile_app/lib/app/main_shell.dart           | 220 ++++---
| |  src/mobile_app/lib/app/theme.dart                |   2 +
| |  .../lib/core/session/session_state.dart          |   4 +-
| |  .../auth/application/auth_controller.dart        |  10 +-
| |  .../features/auth/data/mock_auth_repository.dart | 158 +++++
| |  .../presentation/guest_require_login_screen.dart | 146 +++-
| |  .../features/auth/presentation/login_screen.dart | 461 +++++++++----
| |  .../auth/presentation/register_screen.dart       | 364 ++++++----
| |  .../auth/presentation/verify_otp_screen.dart     | 382 ++++++++---
| |  .../bills/application/bill_providers.dart        |  11 +-
| |  .../bills/presentation/bill_widgets.dart         |   4 +-
| |  .../home/presentation/guest_home_screen.dart     | 325 +++++++--
| |  .../features/home/presentation/home_screen.dart  | 660 +++++++++++++++----
| |  .../application/notification_controller.dart     |  16 +-
| |  .../data/mock_notification_repository.dart       | 107 +++
| |  .../presentation/notifications_screen.dart       | 408 ++++++++----
| |  src/mobile_app/lib/main.dart                     |  26 +-
| |  17 files changed, 2482 insertions(+), 822 deletions(-)
| |
| * commit fdcacf6f4a424cef9231d764644b1865aad06427
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sun Dec 6 16:19:34 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] test(fe): settle viewport layout after ensureVisible in OCR flow test
| |
| |  src/mobile_app/test/features/ocr/ocr_flow_test.dart | 16 ++++++++++++++--
| |  1 file changed, 14 insertions(+), 2 deletions(-)
| |
| * commit 56a3fe741e270636cd51996c7c0ae1605438c982
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sun Dec 6 16:10:16 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] fix(fe): ensure lazy ListView scroll in 360x800 OCR test on Flutter 3.47 CI
| |
| |  .../lib/features/ocr/presentation/ocr_scan_screen.dart         | 4 ++--
| |  src/mobile_app/test/features/ocr/ocr_flow_test.dart            | 7 +++++++
| |  2 files changed, 9 insertions(+), 2 deletions(-)
| |
| *   commit bfdc7b5c94274f258c33dbca8f045fe81689f622
| |\  Merge: fb5a3ef 0a46a2f
| |/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/|   Date:   Sun Dec 6 15:13:37 2026 +0700
| |
| |       [Nguyen Le Minh Quan - 24120219] feat(fe): sync main (DP9/DP10/BE11-12/AI8) with FE9-FE12 Figma screens and tests
| |
* |   commit 0a46a2fd0c86cf3645980f350548c8e6962bee32
|\ \  Merge: 61970ac 29af72d
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Sun Dec 6 13:59:42 2026 +0700
| | |
| | |     Merge pull request #24 from Kh4nq/feature/24120189-ai-template3
| | |
| | |     feat(ai): deliver Template 3 receipt OCR and AI8 integration
| | |
| * | commit 29af72d29c370742d580d5ee5e6a6aa517bd4356
| | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | Date:   Sun Dec 6 13:48:05 2026 +0700
| | |
| | |     fix(ai): restore platform override in startup test
| | |
| | |  src/mobile_app/test/ai/ai_startup_test.dart | 4 +---
| | |  1 file changed, 1 insertion(+), 3 deletions(-)
| | |
| * | commit 23d46b297e1e21080fa0b5ab9c576b72a0553e63
| | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | Date:   Sun Dec 6 13:28:36 2026 +0700
| | |
| | |     feat(ai): complete receipt review and original image handoff
| | |
| | |  .../application/bill_editor_controller.dart     |  19 +-
| | |  .../bills/presentation/bill_editor_screen.dart  |  13 ++
| | |  .../ocr/presentation/ocr_review_screen.dart     |  32 +++-
| | |  .../ocr/presentation/ocr_scan_screen.dart       |  45 ++++-
| | |  .../ocr/presentation/receipt_image_screen.dart  |  34 ++++
| | |  .../image/correcting_receipt_image_picker.dart  |   8 +-
| | |  .../test/ai/ai8_image_attachment_test.dart      |  99 ++++++++++
| | |  .../test/ai/ai8_review_integration_test.dart    | 178 ++++++++++++++++++
| | |  .../test/ai/receipt_platform_adapter_test.dart  |  14 ++
| | |  .../test/features/ocr/ocr_flow_test.dart        |   5 +-
| | |  10 files changed, 433 insertions(+), 14 deletions(-)
| | |
| * | commit 88db1700157beda04ce402eff08e1dbd38f57f2f
| | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | Date:   Sun Dec 6 13:28:24 2026 +0700
| | |
| | |     feat(ai): wire bundled Android receipt OCR
| | |
| | |  src/mobile_app/android/app/build.gradle.kts     |   7 +
| | |  .../kotlin/com/exma/exma_mobile/MainActivity.kt |  11 +-
| | |  .../kotlin/vn/exma/ai/ReceiptImageDecode.kt     |  55 +++
| | |  .../kotlin/vn/exma/ai/ReceiptMlKitPlugin.kt     | 186 ++++++++
| | |  .../kotlin/vn/exma/ai/ReceiptPerspective.kt     | 427 ++++++++++++++++++
| | |  .../application/ai_platform_composition.dart    |  40 ++
| | |  src/mobile_app/lib/main.dart                    |   3 +-
| | |  .../test/ai/ai_platform_composition_test.dart   |  59 +++
| | |  src/mobile_app/test/ai/ai_startup_test.dart     |  17 +-
| | |  .../test/ai/receipt_platform_adapter_test.dart  |  13 +
| | |  10 files changed, 815 insertions(+), 3 deletions(-)
| | |
| * |   commit f91679d71e12b9be2eb91a23f3ee11c2823f2049
| |\ \  Merge: fde9cef 3e78fef
| | | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | | Date:   Sun Dec 6 12:54:36 2026 +0700
| | | |
| | | |     merge: sync current approved main for AI8 review
| | | |
| * | |   commit fde9cef55d104b9c5e3103778dc9cefffa095346
| |\ \ \  Merge: cb833a1 0af8de5
| | | | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | | | Date:   Sat Dec 5 09:50:06 2026 +0700
| | | | |
| | | | |     merge: sync approved main dependencies for AI8
| | | | |
| * | | | commit cb833a12a35e12506ac4b522404075e74bd48d88
| | | | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | | | Date:   Sat Dec 5 09:31:25 2026 +0700
| | | | |
| | | | |     fix(ai): guard ambiguous receipt scope and parser safety
| | | | |
| | | | |  .../receipt/layout_receipt_parser.dart       | 16 +++
| | | | |  .../smart_ai/receipt/receipt_scope.dart      | 59 +++++++++++
| | | | |  .../receipt/vietnamese_receipt_parser.dart   |  1 +
| | | | |  .../test/ai/receipt_parser_safety_test.dart  | 48 +++++++++
| | | | |  .../test/ai/receipt_scope_test.dart          | 98 ++++++++++++++++++
| | | | |  5 files changed, 222 insertions(+)
| | | | |
| * | | | commit 6f24587fe02032d7106e7500793824839d41a829
| | | | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | | | Date:   Sat Dec 5 09:31:10 2026 +0700
| | | | |
| | | | |     feat(ai): finalize receipt boundary grouping and numeric inference
| | | | |
| | | | |  .../receipt/layout_receipt_parser.dart       |  28 +++-
| | | | |  .../smart_ai/receipt/receipt_boundary.dart   |  23 ++++
| | | | |  .../receipt/receipt_item_grouping.dart       | 122 +++++++++++++++++
| | | | |  .../receipt/receipt_numeric_inference.dart   | 120 ++++++++++++++++
| | | | |  .../receipt/vietnamese_receipt_parser.dart   |   3 +
| | | | |  .../test/ai/receipt_parser_safety_test.dart  |  74 ++++++++++
| | | | |  6 files changed, 366 insertions(+), 4 deletions(-)
| | | | |
| * | | | commit c39151b06f763a63b2337b319d202b7ffb7ca319
| | | | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | | | Date:   Fri Dec 4 15:45:04 2026 +0700
| | | | |
| | | | |     feat(ai): add receipt evaluation framework
| | | | |
| | | | |  src/mobile_app/tool/ai/receipt_lab/README.md |  53 +++++
| | | | |  .../tool/ai/receipt_lab/build_view.py        |  12 +-
| | | | |  .../ai/receipt_lab/evaluation/evaluation.js  |  31 +++
| | | | |  .../ai/receipt_lab/evaluation/evaluator.py   | 201 +++++++++++++++++
| | | | |  .../evaluation/evidence_adapter.py           |  90 ++++++++
| | | | |  .../ai/receipt_lab/evaluation/index.html     |  12 +
| | | | |  .../receipt_lab/evaluation/test_adapter.py   |  60 +++++
| | | | |  .../receipt_lab/evaluation/test_evaluator.py |  56 +++++
| | | | |  .../ai/receipt_lab/evaluation/test_view.py   |  37 +++
| | | | |  .../tool/ai/receipt_lab/evaluation/view.py   |  21 ++
| | | | |  10 files changed, 572 insertions(+), 1 deletion(-)
| | | | |
| * | | | commit 5f9f8f28b97cf493450b9a3926d1d34feec1181a
| | | | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | | | Date:   Fri Dec 4 15:36:42 2026 +0700
| | | | |
| | | | |     feat(ai): add receipt diagnostics and annotation tools
| | | | |
| | | | |  src/mobile_app/tool/ai/README.md             |    4 +
| | | | |  .../tool/ai/receipt_lab/.gitattributes       |    2 +
| | | | |  src/mobile_app/tool/ai/receipt_lab/README.md |  124 ++
| | | | |  .../annotation/annotation_core.js            |   56 +
| | | | |  .../tool/ai/receipt_lab/annotation/app.js    |   59 +
| | | | |  .../ai/receipt_lab/annotation/index.html     |   18 +
| | | | |  .../ai/receipt_lab/annotation/schema.json    |  491 +++++++
| | | | |  .../receipt_lab/annotation/schema_check.js   |   22 +
| | | | |  .../ai/receipt_lab/annotation/validate.cjs   |   11 +
| | | | |  .../tool/ai/receipt_lab/build_view.py        |  123 ++
| | | | |  .../ai/receipt_lab/diagnostic/index.html     |   12 +
| | | | |  .../ai/receipt_lab/diagnostic/inspector.js   |  104 ++
| | | | |  .../tool/ai/receipt_lab/diagnostic/trace.js  |   49 +
| | | | |  .../tool/ai/receipt_lab/instrument.py        |  113 ++
| | | | |  .../tool/ai/receipt_lab/replay_geometry.dart |  102 ++
| | | | |  .../fixtures/annotations.synthetic.json      | 1143 ++++++++++++++++
| | | | |  .../tests/fixtures/captures.synthetic.json   |   79 ++
| | | | |  .../tests/fixtures/images.synthetic.json     |    3 +
| | | | |  .../receipt_lab/tests/fixtures/synthetic.svg |    1 +
| | | | |  .../ai/receipt_lab/tests/test_annotation.cjs |   17 +
| | | | |  .../ai/receipt_lab/tests/test_browser.cjs    |   61 +
| | | | |  .../tool/ai/receipt_lab/tests/test_views.py  |   55 +
| | | | |  22 files changed, 2649 insertions(+)
| | | | |
* | | | |   commit 61970ac89fd6020834cfc1afe657c1c6cf0bbcdf
|\ \ \ \ \  Merge: 3e78fef e6ddfc7
| |_|_|/ /  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/| | | |   Date:   Sun Dec 6 13:29:08 2026 +0700
| | | | |
| | | | |       Merge pull request #23 from Kh4nq/24120234-BE11-BE12
| | | | |
| | | | |       [Vo Dinh Truong - 24120234] feat(backend): complete BE11 operations, 31 Postgres integration tests, and BE12 verification
| | | | |
| * | | |   commit e6ddfc7394019f78daa620ee664ab66ce7a35256
| |\ \ \ \  Merge: 328c25e 3e78fef
| |/ / / /  Author: Võ Đình Trường <tvo56140@gmail.com>
|/| | | |   Date:   Sun Dec 6 12:42:20 2026 +0700
| | | | |
| | | | |       Merge remote-tracking branch 'origin/main' into 24120234-BE11-BE12
| | | | |
* | | | |   commit 3e78fefd113ba2a245997550b300806b93faa7cb
|\ \ \ \ \  Merge: ba8747f 549b8e9
| | | | | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | | | | Date:   Sun Dec 6 00:34:30 2026 +0700
| | | | | |
| | | | | |     Merge pull request #22 from Kh4nq/feature/24120063-dp10-shell-home-ci
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile,ci): DP10 MainShell, Home/GuestHome screens, notification checks and Postgres CI
| | | | | |
| * | | | | commit 549b8e912cd40d70ac84becbd74983a78ae14657
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Sat Dec 5 00:37:52 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] fix(mobile): address DP10 PR review (badge prefetch, /home cold-start, FAB dedup, target tests)
| | | | | |
| | | | | |  src/mobile_app/lib/app/main_shell.dart      |  46 +++++--
| | | | | |  src/mobile_app/lib/app/router.dart          |   1 +
| | | | | |  .../presentation/bill_vault_screen.dart     |  34 ++++--
| | | | | |  .../notification_controller.dart            |  25 ++++
| | | | | |  .../features/home/home_and_shell_test.dart  | 101 +++++++++++++++-
| | | | | |  .../notifications/notifications_test.dart   |  75 ++++++++++++
| | | | | |  6 files changed, 266 insertions(+), 16 deletions(-)
| | | | | |
| * | | | | commit a59c3c7d7c4eb70db6e686420d344568510d318d
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Sat Dec 5 00:02:42 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] fix(ci): use postgresql+psycopg2 driver for backend CI
| | | | | |
| | | | | |  .github/workflows/ci.yml | 2 +-
| | | | | |  1 file changed, 1 insertion(+), 1 deletion(-)
| | | | | |
| * | | | | commit c0ac916a949bb5eee0525745790bd48471e8b158
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Fri Dec 4 23:44:49 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] fix(mobile): harden MainShell insets, notification target checks, and DP10 tests
| | | | | |
| | | | | |  src/mobile_app/lib/app/main_shell.dart      | 101 ++++++------
| | | | | |  .../domain/notification_models.dart         |  10 +-
| | | | | |  .../features/home/home_and_shell_test.dart  | 129 ++++++++++++++++
| | | | | |  3 files changed, 188 insertions(+), 52 deletions(-)
| | | | | |
| * | | | | commit ce4bff5fe796fb4c6f89ee3f848d689da66e2333
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Fri Dec 4 15:35:23 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] test(mobile): add DP10 MainShell, HomeScreen and GuestHomeScreen tests
| | | | | |
| | | | | |  src/mobile_app/test/ai/ai_startup_test.dart |   2 +-
| | | | | |  .../test/app/router_guard_test.dart         |  14 +-
| | | | | |  .../test/features/auth/auth_flow_test.dart  |   8 +-
| | | | | |  .../features/home/home_and_shell_test.dart  | 196 ++++++++++++++++
| | | | | |  4 files changed, 214 insertions(+), 6 deletions(-)
| | | | | |
| * | | | | commit ccccacaeb956bc1ecd847313242dde7e1fa4d5aa
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Fri Dec 4 14:22:34 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] ci(backend): add PostgreSQL 16 service and alembic migration to CI workflow
| | | | | |
| | | | | |  .github/workflows/ci.yml | 26 ++++++++++++++++++++++++--
| | | | | |  1 file changed, 24 insertions(+), 2 deletions(-)
| | | | | |
| * | | | | commit 4af9ce97cc2beeeef10aeef48db017fabd6749cf
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Fri Dec 4 13:55:51 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): polish LoginScreen header and group NotificationsScreen sections
| | | | | |
| | | | | |  .../auth/presentation/login_screen.dart     |  24 ++++
| | | | | |  .../presentation/notifications_screen.dart  | 104 +++++++++++-----
| | | | | |  2 files changed, 94 insertions(+), 34 deletions(-)
| | | | | |
| * | | | | commit dab06ff401fed1406125071defb4e352a6fe0167
| | | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | | Date:   Fri Dec 4 13:38:09 2026 +0700
| | | | | |
| | | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement HomeScreen (UI-04) and GuestHomeScreen (UI-57)
| | | | | |
| | | | | |  src/mobile_app/lib/app/router.dart          |   6 +-
| | | | | |  .../presentation/guest_home_screen.dart     |  99 +++++++++
| | | | | |  .../home/presentation/home_screen.dart      | 169 ++++++++++++++++
| | | | | |  3 files changed, 272 insertions(+), 2 deletions(-)
| | | | | |
| * | | | | commit 94455781739b89641f4bcc6571cd152d0aa4a5b7
| | |_|/ /  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| |/| | |   Date:   Fri Dec 4 08:36:55 2026 +0700
| | | | |
| | | | |       [Nguyen Quoc Huy - 24120063] feat(mobile): add MainShell 4-tab navigation and switch post-login route to /home
| | | | |
| | | | |    src/mobile_app/lib/app/main_shell.dart      | 175 ++++++++++++++++
| | | | |    src/mobile_app/lib/app/router.dart          |  39 ++--
| | | | |    .../presentation/verify_otp_screen.dart     |   2 +-
| | | | |    3 files changed, 200 insertions(+), 16 deletions(-)
| | | | |
| | * | | commit 328c25ea32b0fbb7d8fec6b74390d44ef1c4f9f0
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Sun Dec 6 00:26:02 2026 +0700
| | | | |
| | | | |     [Vo Dinh Truong - 24120234] fix(tests): strictly fail on unreachable Postgres when CI=true or APP_ENV=test
| | | | |
| | | | |  src/backend/tests/conftest.py | 11 +++--------
| | | | |  1 file changed, 3 insertions(+), 8 deletions(-)
| | | | |
| | * | | commit d925ba930fde2367436818ce46706bec0b5b0736
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Sun Dec 6 00:13:18 2026 +0700
| | | | |
| | | | |     [Vo Dinh Truong - 24120234] fix(tests): fail on unreachable Postgres in CI only when DATABASE_URL or APP_ENV=test is set
| | | | |
| | | | |  src/backend/tests/conftest.py | 11 ++++++++---
| | | | |  1 file changed, 8 insertions(+), 3 deletions(-)
| | | | |
| | * | | commit b6e8fa28e91fb13579c1ae26e72098bc4f7f2357
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Sat Dec 5 23:54:23 2026 +0700
| | | | |
| | | | |     [Vo Dinh Truong - 24120234] fix(backend): address PR review feedback (strict CI DB check, Windows QR redaction, Alembic log)
| | | | |
| | | | |  .../template3/be_pytest_verification.md      | 25 ++++++++++++++++++
| | | | |  src/backend/app/core/redaction.py            |  4 ++-
| | | | |  src/backend/tests/conftest.py                |  8 ++++++
| | | | |  .../test_notifications_qr_idempotency.py     | 12 ++++++++-
| | | | |  4 files changed, 47 insertions(+), 2 deletions(-)
| | | | |
| | * | | commit eedbe8f9def3942a51d74d2127fdf846e1e264f6
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Sat Dec 5 17:19:50 2026 +0700
| | | | |
| | | | |     [Vo Dinh Truong - 24120234] chore(repo): ignore backend backups and remove tracked dump files
| | | | |
| | | | |  .gitignore                                    |   3 +++
| | | | |  src/backend/backups/exma_20261127_153724.dump | Bin 62115 -> 0 bytes
| | | | |  .../backups/exma_20261127_153724.dump.sha256  |   1 -
| | | | |  3 files changed, 3 insertions(+), 1 deletion(-)
| | | | |
| | * | | commit c89e07756cd3ff26cd4aa66369710eda6b6f0d56
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Sat Dec 5 17:10:49 2026 +0700
| | | | |
| | | | |     [Vo Dinh Truong - 24120234] test(backend): add 31 Postgres integration tests and verify restore drill (BE12)
| | | | |
| | | | |  .../template3/be_pytest_verification.md      | 132 ++++
| | | | |  src/backend/Dockerfile                       |   2 +
| | | | |  src/backend/scripts/restore_drill.py         |  15 +-
| | | | |  src/backend/tests/conftest.py                | 204 ++++++
| | | | |  src/backend/tests/test_auth.py               | 286 +++++++++
| | | | |  src/backend/tests/test_bills_cancel.py       | 548 +++++++++++++++++
| | | | |  src/backend/tests/test_groups_claims.py      | 445 +++++++++++++
| | | | |  .../test_notifications_qr_idempotency.py     | 352 +++++++++++
| | | | |  src/backend/tests/test_search_stats.py       | 310 ++++++++++
| | | | |  src/backend/tests/test_settlements_ledger.py | 489 +++++++++++++++
| | | | |  10 files changed, 2782 insertions(+), 1 deletion(-)
| | | | |
| | * | | commit f149714d0ceb9607c37489212e6059f0aa611f38
| |/ / /  Author: Võ Đình Trường <tvo56140@gmail.com>
|/| | |   Date:   Sat Dec 5 16:19:09 2026 +0700
| | | |
| | | |       [Vo Dinh Truong - 24120234] feat(backend): complete BE11 log redaction, backup/restore drill, and demo reset seed
| | | |
| | | |    src/backend/app/core/redaction.py      |   8 +-
| | | |    src/backend/scripts/backup_db.ps1      |  13 +-
| | | |    src/backend/scripts/backup_db.sh       |   8 +-
| | | |    src/backend/scripts/reset_demo_seed.py | 421 +++++++++++++++++++++++
| | | |    src/backend/scripts/restore_drill.py   |  34 ++
| | | |    5 files changed, 479 insertions(+), 5 deletions(-)
| | | |
* | | | commit ba8747f219442985813616c496fb780c4b08f03a
|/ / /  Author: Võ Đình Trường <tvo56140@gmail.com>
| | |   Date:   Sat Dec 5 16:02:52 2026 +0700
| | |
| | |       [Vo Dinh Truong - 24120234] fix(backend): auto-run alembic migrations in Dockerfile and pin sqlalchemy < 2.1.0
| | |
| | |    src/backend/Dockerfile       | 3 ++-
| | |    src/backend/requirements.txt | 2 +-
| | |    2 files changed, 3 insertions(+), 2 deletions(-)
| | |
* | |   commit 0af8de5a892f94a3b8f2ef5d856ac7994985a613
|\ \ \  Merge: 61d846e bdd7377
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Dec 4 23:47:11 2026 +0700
| | | |
| | | |     Merge pull request #21 from Kh4nq/feature/24120063-dp9-platforms
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): initialize Android & Web platforms for DP9
| | | |
| * | | commit bdd737745cfd1a2306bc1874fa8f2630a7b0861b
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Dec 4 14:13:27 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] fix(mobile): address DP9 PR review feedback (gradle memory, manifest backup/queries, web/gradle cleanup)
| | | |
| | | |  src/mobile_app/android/app/build.gradle.kts             | 6 +-----
| | | |  src/mobile_app/android/app/src/main/AndroidManifest.xml | 5 +++++
| | | |  src/mobile_app/android/gradle.properties                | 2 +-
| | | |  src/mobile_app/web/index.html                           | 2 +-
| | | |  4 files changed, 8 insertions(+), 7 deletions(-)
| | | |
| * | | commit 11342e81394601071ac9487816058032b35a54c4
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Dec 4 04:49:37 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] chore(mobile): configure Android minSdk 23, permissions, dev cleartext and Web metadata
| | | |
| | | |  src/mobile_app/android/app/build.gradle.kts            |  2 +-
| | | |  .../android/app/src/debug/AndroidManifest.xml          |  1 +
| | | |  .../android/app/src/main/AndroidManifest.xml           |  6 +++++-
| | | |  .../android/app/src/profile/AndroidManifest.xml        |  1 +
| | | |  src/mobile_app/web/index.html                          |  4 ++--
| | | |  src/mobile_app/web/manifest.json                       | 10 +++++-----
| | | |  6 files changed, 15 insertions(+), 9 deletions(-)
| | | |
| * | | commit 41fbdcba852beae60e629f3ed3f0969adfb13cbd
|/ / /  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | |   Date:   Fri Dec 4 04:33:48 2026 +0700
| | |
| | |       [Nguyen Quoc Huy - 24120063] feat(mobile): scaffold Android and Web platform runners (DP9)
| | |
| | |    src/mobile_app/android/.gitignore             |  14 +++++
| | |    src/mobile_app/android/app/build.gradle.kts   |  49 +++++++++++++++
| | |    .../android/app/src/debug/AndroidManifest.xml |   7 +++
| | |    .../android/app/src/main/AndroidManifest.xml  |  45 ++++++++++++++
| | |    .../com/exma/exma_mobile/MainActivity.kt      |   5 ++
| | |    .../res/drawable-v21/launch_background.xml    |  12 ++++
| | |    .../main/res/drawable/launch_background.xml   |  12 ++++
| | |    .../src/main/res/mipmap-hdpi/ic_launcher.png  | Bin 0 -> 544 bytes
| | |    .../src/main/res/mipmap-mdpi/ic_launcher.png  | Bin 0 -> 442 bytes
| | |    .../src/main/res/mipmap-xhdpi/ic_launcher.png | Bin 0 -> 721 bytes
| | |    .../main/res/mipmap-xxhdpi/ic_launcher.png    | Bin 0 -> 1031 bytes
| | |    .../main/res/mipmap-xxxhdpi/ic_launcher.png   | Bin 0 -> 1443 bytes
| | |    .../app/src/main/res/values-night/styles.xml  |  18 ++++++
| | |    .../app/src/main/res/values/styles.xml        |  18 ++++++
| | |    .../app/src/profile/AndroidManifest.xml       |   7 +++
| | |    src/mobile_app/android/build.gradle.kts       |  24 ++++++++
| | |    src/mobile_app/android/gradle.properties      |   6 ++
| | |    .../gradle/wrapper/gradle-wrapper.properties  |   5 ++
| | |    src/mobile_app/android/settings.gradle.kts    |  26 ++++++++
| | |    src/mobile_app/web/favicon.png                | Bin 0 -> 917 bytes
| | |    src/mobile_app/web/icons/Icon-192.png         | Bin 0 -> 5292 bytes
| | |    src/mobile_app/web/icons/Icon-512.png         | Bin 0 -> 8252 bytes
| | |    .../web/icons/Icon-maskable-192.png           | Bin 0 -> 5594 bytes
| | |    .../web/icons/Icon-maskable-512.png           | Bin 0 -> 20998 bytes
| | |    src/mobile_app/web/index.html                 |  58 ++++++++++++++++++
| | |    src/mobile_app/web/manifest.json              |  35 +++++++++++
| | |    26 files changed, 341 insertions(+)
| | |
* | |   commit 61d846eb93f2705318f0bfc7a676b2f8a9b53c53
|\ \ \  Merge: 675c750 475f7df
| |/ /  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/| |   Date:   Thu Dec 3 23:30:46 2026 +0700
| | |
| | |       Merge pull request #20 from Kh4nq/refactor/24120219-pre-template3-cleanup
| | |
| | |       [Nguyen Le Minh Quan - 24120219] refactor: pre-Template 3 cleanup, core utilities, contract fixes, and v1.1 work packages
| | |
| | * commit fb5a3ef5422580ce3586683dd611f94098f90d71
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Wed Dec 2 00:39:57 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(fe): upgrade visual UI across FE screens to match Figma and remove unused files
| | |
| | |  .../template3/draft/NguyenLeMinhQuan_ai.md      |   3 +-
| | |  .../template3/fe_widget_verification.md         |  23 +-
| | |  .../template3/draft/NguyenLeMinhQuan_report.md  |   2 +-
| | |  src/mobile_app/docs/screen-map.md               |   2 +-
| | |  src/mobile_app/lib/app/theme.dart               | 270 +++++--
| | |  .../auth/presentation/profile_screen.dart       | 279 +++----
| | |  .../bills/presentation/bill_cancel_screen.dart  |  14 +-
| | |  .../bills/presentation/bill_detail_screen.dart  | 318 +++++---
| | |  .../bills/presentation/bill_editor_screen.dart  | 275 ++++---
| | |  .../bills/presentation/bill_item_dialog.dart    | 140 ++--
| | |  .../bills/presentation/bill_trash_screen.dart   |  40 +-
| | |  .../bills/presentation/bill_vault_screen.dart   | 445 +++++++----
| | |  .../bills/presentation/bill_widgets.dart        | 737 ++++++++++++++++--
| | |  .../groups/presentation/bill_claims_screen.dart | 135 ++--
| | |  .../presentation/claim_submission_screen.dart   |  99 +--
| | |  .../presentation/group_create_screen.dart       |  74 +-
| | |  .../presentation/group_detail_screen.dart       |  85 +-
| | |  .../groups/presentation/group_ui_helpers.dart   |  77 --
| | |  .../groups/presentation/groups_list_screen.dart |  94 +--
| | |  .../ocr/presentation/ocr_edit_line_screen.dart  |  42 +-
| | |  .../ocr/presentation/ocr_review_screen.dart     |  52 +-
| | |  .../ocr/presentation/ocr_scan_screen.dart       | 111 ++-
| | |  .../presentation/item_search_screen.dart        | 231 +++---
| | |  .../presentation/monthly_stats_screen.dart      | 152 ++--
| | |  .../presentation/price_history_screen.dart      |  48 +-
| | |  .../presentation/search_stats_ui.dart           | 118 ---
| | |  .../settlement/presentation/debts_screen.dart   | 103 ++-
| | |  .../presentation/payment_profile_screen.dart    |  91 ++-
| | |  .../presentation/settlement_create_screen.dart  | 135 ++--
| | |  .../presentation/settlement_detail_screen.dart  |  32 +-
| | |  .../presentation/transfer_detail_screen.dart    |  94 ++-
| | |  .../presentation/transfer_qr_screen.dart        |  30 +-
| | |  32 files changed, 2632 insertions(+), 1719 deletions(-)
| | |
| | * commit e8d49fa285492c6712f8d0a8e3966e87646e1022
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 21:44:01 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] docs(fe12): update FE verification log, RP1 report, and AI log for 248 tests
| | |
| | |  .../template3/draft/NguyenLeMinhQuan_ai.md      |  7 +-
| | |  .../template3/fe_widget_verification.md         | 88 +++++++++++--------
| | |  .../template3/draft/NguyenLeMinhQuan_report.md  | 10 +--
| | |  3 files changed, 58 insertions(+), 47 deletions(-)
| | |
| | * commit 85b3703fe2dcae940ee36584642005d3c0301bb4
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 21:44:01 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(ux-integration): wire Journey D demo sync and add E2E small-screen journey tests
| | |
| | |  .../bills/data/mock_bill_repository.dart        |  98 +++
| | |  .../bills/presentation/bill_cancel_screen.dart  |   3 +
| | |  .../bills/presentation/bill_editor_screen.dart  |   3 +
| | |  .../groups/application/group_providers.dart     |  46 ++
| | |  .../groups/data/mock_group_repository.dart      |  17 +-
| | |  .../groups/presentation/bill_claims_screen.dart |   1 +
| | |  .../application/search_stats_providers.dart     |   3 +-
| | |  .../presentation/search_stats_ui.dart           |  11 +-
| | |  .../application/settlement_providers.dart       |  92 ++-
| | |  .../data/mock_settlement_repository.dart        |  79 ++-
| | |  .../presentation/settlement_create_screen.dart  |   1 +
| | |  .../presentation/transfer_detail_screen.dart    |   1 +
| | |  .../test/app/ux_journeys_small_screen_test.dart | 615 ++++++++++++++++++
| | |  13 files changed, 938 insertions(+), 32 deletions(-)
| | |
| | * commit 20ab1d3bff61dca5c9d0a2b36a36ebc152da84c0
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 20:52:50 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(ux-search-stats): fix 360px filter clipping, unlock month picker, and enrich price/stats UX
| | |
| | |  .../application/search_stats_providers.dart     |  29 +-
| | |  .../presentation/item_search_screen.dart        | 418 +++++++++++++---
| | |  .../presentation/monthly_stats_screen.dart      | 343 +++++++++----
| | |  .../presentation/price_history_screen.dart      | 305 ++++++++---
| | |  .../presentation/search_stats_ui.dart           | 127 +++++
| | |  .../search_stats/fe7_search_stats_test.dart     | 473 ++++++++++++++++++
| | |  6 files changed, 1442 insertions(+), 253 deletions(-)
| | |
| | * commit d242aba6561957119dc3ccdc8928f941ae9b300b
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 21:05:21 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(ux-settlement): fix reconciliation/web QR bugs, isolate profile filters, and polish debt/transfer UX
| | |
| | |  .../auth/presentation/profile_screen.dart       | 365 ++++++++-------
| | |  .../application/settlement_providers.dart       |  50 +-
| | |  .../data/mock_settlement_repository.dart        | 184 +++++++-
| | |  .../data/remote_settlement_repository.dart      |   4 +-
| | |  .../settlement/presentation/debts_screen.dart   | 385 +++++++++++-----
| | |  .../presentation/payment_profile_screen.dart    | 145 ++++--
| | |  .../presentation/settlement_create_screen.dart  | 308 ++++++++++---
| | |  .../presentation/settlement_detail_screen.dart  |  79 +++-
| | |  .../presentation/transfer_detail_screen.dart    | 204 +++++++--
| | |  .../presentation/transfer_qr_screen.dart        |  96 +++-
| | |  .../settlement/fe4_fe5_settlement_test.dart     | 431 ++++++++++++++++++
| | |  11 files changed, 1797 insertions(+), 454 deletions(-)
| | |
| | * commit 6b8adcdbba85b5da0ae0f7e8773676b8f7800679
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 20:56:38 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(ux-groups): streamline group creation, invitation display, and claims-to-confirm UX
| | |
| | |  .../groups/application/group_providers.dart     |  97 +-
| | |  .../groups/data/mock_group_repository.dart      | 220 ++++-
| | |  .../features/groups/domain/group_models.dart    |  11 +
| | |  .../groups/presentation/bill_claims_screen.dart | 860 ++++++++++++------
| | |  .../presentation/claim_submission_screen.dart   | 473 +++++++---
| | |  .../presentation/group_create_screen.dart       |  29 +-
| | |  .../presentation/group_detail_screen.dart       | 614 ++++++++-----
| | |  .../groups/presentation/group_ui_helpers.dart   |  77 ++
| | |  .../groups/presentation/groups_list_screen.dart | 460 ++++++----
| | |  .../features/groups/fe3_groups_claims_test.dart | 212 +++++
| | |  10 files changed, 2226 insertions(+), 827 deletions(-)
| | |
| | * commit dea9f7b49a46cfe06b44aab7d4ce419a7e1420b9
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 21:08:23 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(ux-bills): improve vault navigation, fallback back-buttons, bill editor/detail UX, and OCR review
| | |
| | |  src/mobile_app/lib/app/router.dart              |    8 +-
| | |  .../application/bill_cancel_controller.dart     |   19 +-
| | |  .../application/bill_editor_controller.dart     |  141 ++-
| | |  .../bills/application/bill_providers.dart       |  103 +-
| | |  .../bills/data/mock_bill_repository.dart        |  299 ++++-
| | |  .../bills/presentation/bill_cancel_screen.dart  |   35 +-
| | |  .../bills/presentation/bill_detail_screen.dart  |  571 ++++++----
| | |  .../bills/presentation/bill_editor_screen.dart  | 1014 +++++++++++------
| | |  .../bills/presentation/bill_item_dialog.dart    |  415 ++++---
| | |  .../bills/presentation/bill_trash_screen.dart   |  352 +++---
| | |  .../bills/presentation/bill_vault_screen.dart   |  584 ++++++----
| | |  .../bills/presentation/bill_widgets.dart        |  261 ++++-
| | |  .../ocr/presentation/ocr_edit_line_screen.dart  |  138 ++-
| | |  .../ocr/presentation/ocr_image_preview_io.dart  |   63 +
| | |  .../presentation/ocr_image_preview_stub.dart    |   46 +
| | |  .../ocr/presentation/ocr_review_screen.dart     |  270 +++--
| | |  .../ocr/presentation/ocr_scan_screen.dart       |  184 +--
| | |  src/mobile_app/lib/main.dart                    |   16 +-
| | |  .../bills/ux_bills_nav_and_sync_test.dart       |  457 ++++++++
| | |  .../test/features/ocr/ocr_flow_test.dart        |   90 ++
| | |  20 files changed, 3685 insertions(+), 1381 deletions(-)
| | |
| | * commit 9ae4c72453f5d760dccad769dd449da55a0a705c
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 19:18:45 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] docs(fe12): update screen-map, verification log, FE RP1 report, and AI log
| | |
| | |  .../template3/draft/NguyenLeMinhQuan_ai.md      |  31 +
| | |  .../template3/fe_widget_verification.md         | 116 ++++
| | |  .../template3/draft/NguyenLeMinhQuan_report.md  | 643 ++++++++++++++++++
| | |  src/mobile_app/docs/screen-map.md               | 120 ++--
| | |  4 files changed, 850 insertions(+), 60 deletions(-)
| | |
| | * commit 9ed799b3801eb9183fddaad2c81d7961532f2eb2
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 19:01:45 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] test(mobile): add FE12 widget and repository suites for FE9, FE10, and FE11
| | |
| | |  .../features/groups/fe3_groups_claims_test.dart | 756 +++++++++++++++++
| | |  .../search_stats/fe7_search_stats_test.dart     | 643 +++++++++++++++
| | |  .../settlement/fe4_fe5_settlement_test.dart     | 774 ++++++++++++++++++
| | |  3 files changed, 2173 insertions(+)
| | |
| | * commit 53cfa66053562e432fb8ea8ca7d36c6682b32902
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 18:43:35 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(mobile): add FE10 settlements, private QR, transfers, and profile dashboard
| | |
| | |  src/mobile_app/analysis_options.yaml            |   3 +
| | |  src/mobile_app/lib/app/router.dart              |  39 +-
| | |  .../auth/presentation/profile_screen.dart       | 515 ++++++++++-
| | |  .../application/settlement_providers.dart       | 165 ++++
| | |  .../data/mock_settlement_repository.dart        | 874 ++++++++++++++++++
| | |  .../data/remote_settlement_repository.dart      | 410 ++++++++
| | |  .../settlement/domain/settlement_models.dart    | 479 ++++++++++
| | |  .../domain/settlement_repository.dart           |  76 ++
| | |  .../settlement/presentation/debts_screen.dart   | 355 +++++++
| | |  .../presentation/payment_profile_screen.dart    | 357 +++++++
| | |  .../presentation/settlement_create_screen.dart  | 648 +++++++++++++
| | |  .../presentation/settlement_detail_screen.dart  | 149 +++
| | |  .../presentation/transfer_detail_screen.dart    | 629 +++++++++++++
| | |  .../presentation/transfer_qr_screen.dart        | 149 +++
| | |  src/mobile_app/pubspec.lock                     |  64 ++
| | |  src/mobile_app/pubspec.yaml                     |   1 +
| | |  16 files changed, 4867 insertions(+), 46 deletions(-)
| | |
| | * commit a0b431def07882a1dd54eec3918354d5d97fc701
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 18:25:26 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(mobile): add FE11 remote search, unit-grouped price history, and monthly stats
| | |
| | |  src/mobile_app/lib/app/router.dart              |  18 +-
| | |  .../data/guest_search_stats_repository.dart     | 138 ++++-
| | |  .../application/search_stats_providers.dart     | 113 ++++
| | |  .../data/mock_search_stats_repository.dart      | 328 ++++++++++++
| | |  .../data/remote_search_stats_repository.dart    | 205 ++++++++
| | |  .../domain/search_stats_repository.dart         | 264 ++++++++++
| | |  .../presentation/item_search_screen.dart        | 487 ++++++++++++++++++
| | |  .../presentation/monthly_stats_screen.dart      | 299 +++++++++++
| | |  .../presentation/price_history_screen.dart      | 213 ++++++++
| | |  9 files changed, 2055 insertions(+), 10 deletions(-)
| | |
| | * commit 43ac91fd05c3c278e0c0e1547aa27bd5ec3d9c76
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Tue Dec 1 18:18:05 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(mobile): add FE9 groups, invitations, claims screens, and vault/trash tabs
| | |
| | |  src/mobile_app/lib/app/router.dart              |  24 +-
| | |  src/mobile_app/lib/app/theme.dart               |  60 +-
| | |  .../bills/application/bill_providers.dart       |  21 +-
| | |  .../bills/presentation/bill_editor_screen.dart  |  35 ++
| | |  .../bills/presentation/bill_trash_screen.dart   |  23 +-
| | |  .../bills/presentation/bill_vault_screen.dart   | 110 +++-
| | |  .../bills/presentation/bill_widgets.dart        |  82 +++
| | |  .../groups/application/group_providers.dart     | 179 ++++++
| | |  .../groups/data/mock_group_repository.dart      | 539 ++++++++++++++++
| | |  .../groups/data/remote_group_repository.dart    | 318 ++++++++++
| | |  .../features/groups/domain/group_models.dart    | 289 +++++++++
| | |  .../groups/domain/group_repository.dart         |  70 +++
| | |  .../groups/presentation/bill_claims_screen.dart | 593 ++++++++++++++++++
| | |  .../presentation/claim_submission_screen.dart   | 363 +++++++++++
| | |  .../presentation/group_create_screen.dart       | 160 +++++
| | |  .../presentation/group_detail_screen.dart       | 384 ++++++++++++
| | |  .../groups/presentation/groups_list_screen.dart | 361 +++++++++++
| | |  17 files changed, 3584 insertions(+), 27 deletions(-)
| | |
| | * commit f94b1ee54629df3e2dfb7bf59f9349a55ecec364
| |/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| |   Date:   Tue Dec 1 17:58:59 2026 +0700
| |
| |       [Nguyen Le Minh Quan - 24120219] docs(template3): initialize Template 3 directory tree and report skeleton (FE0-T3)
| |
| |    docs/ai_logs/template3/draft/.gitkeep           |   0
| |    .../evidence/NguyenLeMinhQuan/.gitkeep          |   0
| |    .../evidence/NguyenPhuocKhang/.gitkeep          |   0
| |    .../template3/evidence/NguyenQuocHuy/.gitkeep   |   0
| |    .../template3/evidence/VoDinhTruong/.gitkeep    |   0
| |    docs/ai_logs/template3/submission/.gitkeep      |   0
| |    docs/git_history/template3/submission/.gitkeep  |   0
| |    docs/reports/template3/draft/.gitkeep           |   0
| |    docs/reports/template3/images/.gitkeep          |   0
| |    .../template3/submission/images/.gitkeep        |   0
| |    docs/reports/template3/submission/report.md     | 665 ++++++++++++++++++
| |    11 files changed, 665 insertions(+)
| |
| * commit 475f7df83b53504178931a164f2d46fe9ad0d696
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Dec 1 07:32:12 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] style(backend): fix Ruff UP017/SIM102/PLR1730/FURB136 lints for CI
| |
| |  src/backend/app/core/ids.py                        |  3 +--
| |  src/backend/app/core/time_utils.py                 |  8 ++++----
| |  src/backend/app/features/bills/service.py          | 15 ++++++++-------
| |  src/backend/app/features/settlements/calculator.py |  4 ++--
| |  src/backend/tests/test_core_refactor_units.py      |  4 ++--
| |  5 files changed, 17 insertions(+), 17 deletions(-)
| |
| * commit a99d6030fe99cac74c8dd23c734e92b6664ee44a
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Mon Nov 30 23:50:44 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs(tasks): sync Template 3 work packages with pre-T3 refactor branch
| |
| |  docs/tasks/template3-work-packages.md | 163 +++++++++++++++++-------------
| |  1 file changed, 92 insertions(+), 71 deletions(-)
| |
| * commit cc0c6834ebee023cf83a4072397f2eb2b016b16e
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Mon Nov 30 23:25:07 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] refactor(mobile): fix vault/editor/OCR/register screens, align normalizer, and add tests
| |
| |  src/mobile_app/docs/screen-map.md                |  92 ++---
| |  .../lib/core/domain/vi_text_normalizer.dart      |   9 +-
| |  .../auth/presentation/register_screen.dart       |  57 +++-
| |  .../application/bill_editor_controller.dart      | 151 ++++++++-
| |  .../bills/presentation/bill_detail_screen.dart   |  19 +-
| |  .../bills/presentation/bill_editor_screen.dart   | 139 +++++++-
| |  .../bills/presentation/bill_item_dialog.dart     | 189 ++++++++++-
| |  .../bills/presentation/bill_vault_screen.dart    | 103 +++++-
| |  .../guest/data/guest_bill_repository.dart        |   5 +
| |  .../data/guest_search_stats_repository.dart      |  19 +-
| |  .../ocr/application/ocr_review_controller.dart   |  30 +-
| |  .../ocr/presentation/ocr_review_screen.dart      |   7 +-
| |  .../ocr/presentation/ocr_scan_screen.dart        |   7 +-
| |  .../smart_ai/text/normalize_vietnamese.dart      |  26 +-
| |  .../test/ai/ai_repository_integration_test.dart  |   8 +-
| |  src/mobile_app/test/ai/ai_startup_test.dart      | 118 ++++++-
| |  src/mobile_app/test/app/router_guard_test.dart   | 144 +++++++-
| |  .../test/core/network/dio_api_client_test.dart   |  71 ++++
| |  .../test/features/auth/auth_flow_test.dart       | 144 +++++++-
| |  .../test/features/bills/fe2_flow_test.dart       |  14 +-
| |  .../bills/refactor_cache_and_screens_test.dart   | 339 +++++++++++++++++++
| |  .../bills/remote_bill_repository_test.dart       |  15 +-
| |  .../test/features/guest/guest_sqlite_test.dart   |   8 +
| |  .../notifications/notifications_test.dart        |  13 +-
| |  .../test/features/ocr/ocr_flow_test.dart         |  91 ++++-
| |  25 files changed, 1665 insertions(+), 153 deletions(-)
| |
| * commit 29c3743ffd5debf7a9eee6ba8c925aaba9eac358
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Mon Nov 30 23:25:07 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] refactor(mobile): decouple mock startup, stabilize router/logout, and wire bill read cache
| |
| |  src/mobile_app/.gitkeep                          |   0
| |  src/mobile_app/analysis_options.yaml             |   8 +
| |  src/mobile_app/lib/app/bills_app.dart            |  33 ++++
| |  src/mobile_app/lib/app/router.dart               |  51 ++++--
| |  src/mobile_app/lib/core/config/env.dart          |   8 +
| |  src/mobile_app/lib/core/network/api_client.dart  |  11 +-
| |  .../lib/core/network/dio_api_client.dart         | 130 ++++++++++++--
| |  .../lib/core/session/session_state.dart          |   1 +
| |  .../auth/application/auth_controller.dart        |  28 ++-
| |  .../auth/data/remote_auth_repository.dart        |   4 +
| |  .../presentation/guest_require_login_screen.dart |   5 +-
| |  .../bills/application/bill_providers.dart        | 105 ++++++++++--
| |  .../bills/data/remote_bill_repository.dart       | 171 ++++++++++++++++---
| |  .../application/notification_controller.dart     |  13 +-
| |  src/mobile_app/lib/main.dart                     |  95 ++++++++---
| |  15 files changed, 572 insertions(+), 91 deletions(-)
| |
| * commit c7a9cd263d95d06e019fa34f02c946f3fdb112cf
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Mon Nov 30 23:19:21 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] refactor(backend): fix ledger netting, QR security, API envelopes, and unit tests
| |
| |  src/backend/app/features/auth/deps.py            |   2 +-
| |  src/backend/app/features/auth/email_adapter.py   |  78 +--
| |  src/backend/app/features/auth/router.py          |  11 +-
| |  src/backend/app/features/auth/schemas.py         |   4 +
| |  src/backend/app/features/auth/service.py         | 227 +++---
| |  src/backend/app/features/bills/schemas.py        |   2 +-
| |  src/backend/app/features/bills/service.py        | 342 +++++----
| |  src/backend/app/features/bills/splitter.py       |  59 +-
| |  src/backend/app/features/groups/router.py        | 479 +++++++++++--
| |  src/backend/app/features/groups/schemas.py       | 159 ++++-
| |  src/backend/app/features/groups/service.py       | 691 +++++++++++++------
| |  src/backend/app/features/notifications/router.py |  22 +-
| |  .../app/features/notifications/schemas.py        |  20 +-
| |  .../app/features/notifications/service.py        | 226 +++---
| |  src/backend/app/features/search_stats/router.py  |  21 +
| |  src/backend/app/features/search_stats/schemas.py |  79 ++-
| |  src/backend/app/features/search_stats/service.py | 431 +++++++++---
| |  .../app/features/settlements/calculator.py       | 206 ++++++
| |  src/backend/app/features/settlements/router.py   |  27 +-
| |  src/backend/app/features/settlements/schemas.py  |  36 +-
| |  src/backend/app/features/settlements/service.py  | 646 ++++++++++++-----
| |  src/backend/tests/test_core_refactor_units.py    | 465 +++++++++++++
| |  22 files changed, 3236 insertions(+), 997 deletions(-)
| |
| * commit 941cc32b26de21f252a5973ea9e4ba3b52c2d580
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Mon Nov 30 23:19:20 2026 +0700
|
|       [Nguyen Le Minh Quan - 24120219] refactor(backend): extract shared core utilities, config, CORS, and Alembic 0005
|
|    src/backend/.env.example                         |  11 +-
|    src/backend/.gitkeep                             |   0
|    .../versions/0005_ledger_qr_claims_hardening.py  |  69 ++++++
|    src/backend/app/config.py                        |  16 +-
|    src/backend/app/core/envelope.py                 |  31 +--
|    src/backend/app/core/errors.py                   |  24 ++
|    src/backend/app/core/idempotency.py              | 241 +++++++++++++++----
|    src/backend/app/core/ids.py                      |  57 +++++
|    src/backend/app/core/permissions.py              | 162 +++++++++++++
|    src/backend/app/core/qr_storage.py               |  45 ++++
|    src/backend/app/core/redaction.py                |  49 ++++
|    src/backend/app/core/search_ranking.py           |  49 ++++
|    src/backend/app/core/time_utils.py               |  24 ++
|    src/backend/app/main.py                          |  63 ++++-
|    src/backend/app/models.py                        |  17 +-
|    src/backend/docker-compose.prod.yml              |   5 +
|    src/backend/docker-compose.yml                   |   3 +
|    src/backend/requirements.txt                     |   4 +-
|    18 files changed, 786 insertions(+), 84 deletions(-)
|
* commit 675c750100a55a1d73a23065e1ce04e3d9235283
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Mon Nov 30 22:11:47 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(tasks): add Template 3 work packages and Live Demo plan
|
|  docs/tasks/template3-work-packages.md | 395 ++++++++++++++++++++++++++++++++
|  1 file changed, 395 insertions(+)
|
* commit 5cfda0d1749ec77e0d194b1f2e9cde9df463041f
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Sat Nov 28 23:37:47 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(template2): refresh Git history after AI log correction
|
|  .../template2/submission/commit-history.md        |  60 +++++++++++++-------
|  .../template2/submission/commit-history.pdf       | Bin 420941 -> 422792 bytes
|  2 files changed, 40 insertions(+), 20 deletions(-)
|
* commit 7919e42189e8a68a33822350a2b81f1e81aa1ad1
| Author: Võ Đình Trường <tvo56140@gmail.com>
| Date:   Sat Nov 28 23:32:20 2026 +0700
|
|     [Vo Dinh Truong - 24120234] docs: fix ai_logs template2
|
|  .../template2/submission/ai_usage_report.md       |  32 ++++++++++++++------
|  .../template2/submission/ai_usage_report.pdf      | Bin 489070 -> 496345 bytes
|  2 files changed, 22 insertions(+), 10 deletions(-)
|
* commit 1ded33beae89bda51c1737c28756dbf3bed4b10e
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Sat Nov 28 21:11:17 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(template2): add Git commit history and submission PDF
|
|  .../template2/submission/commit-history.md        | 1953 +++++++++++++++++++
|  .../template2/submission/commit-history.pdf       |  Bin 0 -> 420941 bytes
|  2 files changed, 1953 insertions(+)
|
* commit 8ddd13dbeebfb7e458ea1a433b4a9caf43ef02df
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Sat Nov 28 18:46:41 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: add final Template 2 report PDF
|
|  docs/reports/template2/submission/report.pdf | Bin 0 -> 5313612 bytes
|  1 file changed, 0 insertions(+), 0 deletions(-)
|
* commit 219c9f87fbee31903b9b2c9fd100aef86b52eddd
| Author: Võ Đình Trường <tvo56140@gmail.com>
| Date:   Sat Nov 28 17:21:27 2026 +0700
|
|     [Vo Dinh Truong - 24120234] docs(template2): summary ai_logs from drafts
|
|  .../template2/submission/ai_usage_report.md       | 573 ++++++++++++++++++++
|  .../template2/submission/ai_usage_report.pdf      | Bin 0 -> 489070 bytes
|  .../submission/images/NguyenPhuocKhang/1.png      | Bin 0 -> 104362 bytes
|  .../submission/images/NguyenPhuocKhang/2.png      | Bin 0 -> 93935 bytes
|  .../submission/images/NguyenPhuocKhang/3.png      | Bin 0 -> 112610 bytes
|  .../submission/images/NguyenPhuocKhang/4.png      | Bin 0 -> 116892 bytes
|  .../submission/images/NguyenPhuocKhang/5.png      | Bin 0 -> 106305 bytes
|  .../images/NguyenQuocHuy/dp1_dp2_ci_summary.md    |   8 +
|  .../images/NguyenQuocHuy/dp3_auth_summary.md      |   8 +
|  .../images/NguyenQuocHuy/dp4_sqlite_summary.md    |   8 +
|  .../NguyenQuocHuy/dp5_notifications_summary.md    |   7 +
|  11 files changed, 604 insertions(+)
|
* commit 1714bc34f738988e7d2e1f332cb88bcc58b867e9
| Author: Võ Đình Trường <tvo56140@gmail.com>
| Date:   Sat Nov 28 17:00:03 2026 +0700
|
|     [24120234 - VoDinhTruong] docs(template2): BE draft report
|
|  docs/ai_logs/template2/draft/VoDinhTruong_ai.md | 34 +++++++++++++++++++++++
|  1 file changed, 34 insertions(+)
|
* commit 85a45f906b180b1ab2c6321c240f62ed3ba0c17b
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Sat Nov 28 16:17:47 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: update final Template 2 report
|
|  .../template2/submission/images/c4_flutter.mmd    |   4 ++
|  .../template2/submission/images/c4_flutter.png    | Bin 212888 -> 180811 bytes
|  .../submission/images/navigation_flow.mmd         |   3 +-
|  .../submission/images/navigation_flow.png         | Bin 113478 -> 91417 bytes
|  docs/reports/template2/submission/report.md       |  52 ++++++++++++++------
|  5 files changed, 42 insertions(+), 17 deletions(-)
|
*   commit 569d87621ef5abbd0cdcd0729a66f7d618dc5252
|\  Merge: 15a8c34 c2333dc
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Nov 28 13:48:01 2026 +0700
| |
| |     Merge pull request #19 from Kh4nq/feature/24120063-dp5-notifications
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement DP5 notifications, FCM token sync & permission-checked deep linking
| |
| * commit c2333dceaeecacf0f52aa5bba307e4b564a631db
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Sat Nov 28 09:18:53 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] fix(mobile): fix DP5 analyzer warnings and harden FCM/unread handling
| |
| |  .../application/notification_controller.dart     | 17 +++++++---
| |  .../data/remote_notification_repository.dart     |  3 +-
| |  .../notifications/notifications_test.dart        | 35 +++++++++++++++++++-
| |  3 files changed, 48 insertions(+), 7 deletions(-)
| |
| * commit 169d7e20b47a86c4c2f9a1dfeee203a73a45b89d
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Sat Nov 28 09:11:01 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): add NotificationsScreen, wire /notifications route and tests
| |
| |  src/mobile_app/lib/app/router.dart               |   4 +-
| |  .../presentation/notifications_screen.dart       | 164 +++++++++++++
| |  .../notifications/notifications_test.dart        | 233 +++++++++++++++++++
| |  3 files changed, 399 insertions(+), 2 deletions(-)
| |
| * commit c4473157f6cc5b621a85096830702dcdb4ba061f
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Fri Nov 27 23:55:06 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): add NotificationController with permission-checked deep linking
| |
| |  .../application/notification_controller.dart     | 187 +++++++++++++++++++
| |  1 file changed, 187 insertions(+)
| |
| * commit f69b111411c2d4923fb569d99dc48b867ffa00ff
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Fri Nov 27 22:13:18 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement RemoteNotificationRepository over ApiClient
| |
| |  .../data/remote_notification_repository.dart     | 65 ++++++++++++++++++++
| |  1 file changed, 65 insertions(+)
| |
| * commit 7f71ce58ffd315873162dfe87ceec2a4f742ed94
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Fri Nov 27 21:43:18 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): add DP5 notification domain models and repository contracts
| |
| |  .../domain/notification_models.dart              | 126 +++++++++++++++++++
| |  .../domain/notification_repository.dart          |  22 ++++
| |  .../domain/push_messaging_gateway.dart           |  30 +++++
| |  3 files changed, 178 insertions(+)
| |
* |   commit 15a8c340013997a3baf8d76efcdad841d8220e82
|\ \  Merge: c565b10 c68ed29
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Sat Nov 28 13:47:57 2026 +0700
| | |
| | |     Merge pull request #18 from Kh4nq/feature/24120189-ai-history-integration
| | |
| | |     [Nguyen Phuoc Khang - 24120189] feat(ai): integrate category and beneficiary suggestions
| | |
| * | commit c68ed294218178b69746a3cc6ef222575449dbf8
| | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | Date:   Sat Nov 28 08:50:45 2026 +0700
| | |
| | |     [Nguyen Phuoc Khang - 24120189] feat(ai): integrate category and beneficiary suggestions
| | |
| | |  .../bills/presentation/bill_item_dialog.dart    |  28 +-
| | |  .../application/ai_beneficiary_provider.dart    |  27 ++
| | |  .../application/ai_receipt_providers.dart       |   5 +-
| | |  .../bill_repository_beneficiary_history.dart    | 110 ++++++
| | |  src/mobile_app/lib/main.dart                    |  61 ++-
| | |  .../test/ai/ai_repository_integration_test.dart | 347 ++++++++++++++++++
| | |  src/mobile_app/test/ai/ai_startup_test.dart     |  79 ++++
| | |  ...ill_repository_beneficiary_history_test.dart | 284 ++++++++++++++
| | |  8 files changed, 920 insertions(+), 21 deletions(-)
| | |
* | | commit c565b10bd4a1cb8ddf115eb490897856dfd54ecf
| | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | Date:   Sat Nov 28 11:03:44 2026 +0700
| | |
| | |     [Nguyen Quoc Huy - 24120063] docs(template2): update DP draft report, AI log and DP5 evidence
| | |
| | |  .../ai_logs/template2/draft/NguyenQuocHuy_ai.md | 18 +++++++++--------
| | |  .../NguyenQuocHuy/dp5_notifications_summary.md  |  7 +++++++
| | |  .../template2/draft/NguyenQuocHuy_report.md     | 20 +++++++++++++------
| | |  3 files changed, 31 insertions(+), 14 deletions(-)
| | |
* | | commit 0d965f87aeafc55e17149b6c4c9c3d5096096ef4
| | | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | | Date:   Sat Nov 28 10:44:19 2026 +0700
| | |
| | |     [Nguyen Phuoc Khang - 24120189] docs: add Template 2 AI usage report and evidence
| | |
| | |  .../template2/draft/NguyenPhuocKhang_ai.md      |  29 ++++++++++++++++++
| | |  .../template2/evidence/NguyenPhuocKhang/1.png   | Bin 0 -> 104362 bytes
| | |  .../template2/evidence/NguyenPhuocKhang/2.png   | Bin 0 -> 93935 bytes
| | |  .../template2/evidence/NguyenPhuocKhang/3.png   | Bin 0 -> 112610 bytes
| | |  .../template2/evidence/NguyenPhuocKhang/4.png   | Bin 0 -> 116892 bytes
| | |  .../template2/evidence/NguyenPhuocKhang/5.png   | Bin 0 -> 106305 bytes
| | |  6 files changed, 29 insertions(+)
| | |
* | | commit 7372ca69b3292fa2ff4cbbeddc39f6c2c0a644c6
|/ /  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| |   Date:   Sat Nov 28 10:04:14 2026 +0700
| |
| |       [Nguyen Phuoc Khang - 24120189] docs: finalize consolidated Template 2 report
| |
| |    .../images/ai_beneficiary_sequence.mmd          |   34 +
| |    .../images/ai_beneficiary_sequence.png          |  Bin 0 -> 216447 bytes
| |    .../template2/submission/images/ai_c4.png       |  Bin 0 -> 307661 bytes
| |    .../template2/submission/images/ai_c4.svg       |  112 +
| |    .../submission/images/ai_interfaces.mmd         |   52 +
| |    .../submission/images/ai_interfaces.png         |  Bin 0 -> 203896 bytes
| |    .../submission/images/ai_ocr_activity.mmd       |   26 +
| |    .../submission/images/ai_ocr_activity.png       |  Bin 0 -> 233654 bytes
| |    .../submission/images/ai_ocr_state.mmd          |   25 +
| |    .../submission/images/ai_ocr_state.png          |  Bin 0 -> 152695 bytes
| |    .../template2/submission/images/c4_backend.mmd  |   11 +
| |    .../template2/submission/images/c4_backend.png  |  Bin 0 -> 92409 bytes
| |    .../submission/images/c4_containers.mmd         |   12 +
| |    .../submission/images/c4_containers.png         |  Bin 0 -> 216652 bytes
| |    .../template2/submission/images/c4_context.mmd  |    7 +
| |    .../template2/submission/images/c4_context.png  |  Bin 0 -> 107156 bytes
| |    .../template2/submission/images/c4_flutter.mmd  |   18 +
| |    .../template2/submission/images/c4_flutter.png  |  Bin 0 -> 212888 bytes
| |    .../submission/images/conceptual_billing.mmd    |   15 +
| |    .../submission/images/conceptual_billing.png    |  Bin 0 -> 144775 bytes
| |    .../submission/images/conceptual_settlement.mmd |    8 +
| |    .../submission/images/conceptual_settlement.png |  Bin 0 -> 108864 bytes
| |    .../submission/images/navigation_flow.mmd       |   19 +
| |    .../submission/images/navigation_flow.png       |  Bin 0 -> 113478 bytes
| |    .../submission/images/pg_accounts_groups.mmd    |   34 +
| |    .../submission/images/pg_accounts_groups.png    |  Bin 0 -> 196235 bytes
| |    .../submission/images/pg_bills_claims.mmd       |   38 +
| |    .../submission/images/pg_bills_claims.png       |  Bin 0 -> 298569 bytes
| |    .../submission/images/pg_ledger_settlements.mmd |   47 +
| |    .../submission/images/pg_ledger_settlements.png |  Bin 0 -> 358316 bytes
| |    .../template2/submission/images/pg_support.mmd  |   30 +
| |    .../template2/submission/images/pg_support.png  |  Bin 0 -> 232776 bytes
| |    .../images/proposal_category_rules.mmd          |   39 +
| |    .../images/proposal_category_rules.png          |  Bin 0 -> 152251 bytes
| |    .../submission/images/proposal_multi_image.png  |  Bin 0 -> 341433 bytes
| |    .../submission/images/proposal_multi_image.svg  |  102 +
| |    .../submission/images/sequence_auth.mmd         |   22 +
| |    .../submission/images/sequence_auth.png         |  Bin 0 -> 172844 bytes
| |    .../images/sequence_confirm_received.mmd        |   15 +
| |    .../images/sequence_confirm_received.png        |  Bin 0 -> 105036 bytes
| |    .../submission/images/sequence_timeout.mmd      |   20 +
| |    .../submission/images/sequence_timeout.png      |  Bin 0 -> 172007 bytes
| |    .../submission/images/sqlite_schema.mmd         |   44 +
| |    .../submission/images/sqlite_schema.png         |  Bin 0 -> 181015 bytes
| |    .../template2/submission/images/state_bill.mmd  |   16 +
| |    .../template2/submission/images/state_bill.png  |  Bin 0 -> 205679 bytes
| |    .../template2/submission/images/state_claim.mmd |   16 +
| |    .../template2/submission/images/state_claim.png |  Bin 0 -> 156468 bytes
| |    .../submission/images/state_settlement.mmd      |   14 +
| |    .../submission/images/state_settlement.png      |  Bin 0 -> 135092 bytes
| |    .../submission/images/ui_bill_information.png   |  Bin 0 -> 380866 bytes
| |    .../submission/images/ui_ocr_review.png         |  Bin 0 -> 150765 bytes
| |    .../images/vertical_decomposition.mmd           |   14 +
| |    .../images/vertical_decomposition.png           |  Bin 0 -> 245470 bytes
| |    docs/reports/template2/submission/report.md     | 1841 ++++++++++++++---
| |    55 files changed, 2288 insertions(+), 343 deletions(-)
| |
* | commit 2916ceae014ad3684e2834ae4abf5c85dbddf713
| | Author: Võ Đình Trường <tvo56140@gmail.com>
| | Date:   Sat Nov 28 01:52:07 2026 +0700
| |
| |     [24120234 - Vo Dinh Truong] fix(backend): align auth, bill visibility, cancel codes, and list wrappers with FE
| |
| |  src/backend/app/features/auth/router.py        |   5 +-
| |  src/backend/app/features/auth/schemas.py       |  40 ++++----
| |  src/backend/app/features/auth/service.py       | 106 +++++++++++----------
| |  src/backend/app/features/bills/service.py      |  73 +++++++++-----
| |  src/backend/app/features/groups/router.py      |   5 +-
| |  src/backend/app/features/settlements/router.py |   2 +-
| |  6 files changed, 131 insertions(+), 100 deletions(-)
| |
* |   commit d87f0135ce99c61dcc637782ec1817e339098366
|\ \  Merge: e1cbaab faa1a2e
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Sat Nov 28 00:56:27 2026 +0700
| | |
| | |     Merge pull request #17 from Kh4nq/fix/24120063-logout-cache-cancel-preview
| | |
| | |     [Nguyen Quoc Huy - 24120063] fix(mobile): clear account read cache on logout & use owner consumedVnd in cancel preview
| | |
| * | commit faa1a2e6b3f55ec4fc46ad9aa679814f7479c577
| |/  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| |   Date:   Sat Nov 28 00:10:05 2026 +0700
| |
| |       [Nguyen Quoc Huy - 24120063] fix(mobile): clear account read cache on logout and use owner consumedVnd in cancel preview
| |
| |    .../lib/features/auth/application/auth_controller.dart   | 10 ++++++++++
| |    .../lib/features/guest/data/guest_bill_repository.dart   |  5 ++++-
| |    .../test/features/guest/guest_sqlite_test.dart           |  8 ++++++++
| |    3 files changed, 22 insertions(+), 1 deletion(-)
| |
* |   commit e1cbaab51c717671ee4f38bcadb929dcc6a4766e
|\ \  Merge: 237e7be 4ffa9f3
| |/  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
|/|   Date:   Fri Nov 27 22:21:26 2026 +0700
| |
| |       Merge pull request #16 from Kh4nq/feature/24120189-ai-template2
| |
| |       [Nguyen Phuoc Khang - 24120189] docs: complete AI Template 2 design r…
| |
| * commit 4ffa9f3ca28206df3ecef484744177551df5348c
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Fri Nov 27 21:53:21 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: complete AI Template 2 design report
| |
| |  .../template2/draft/NguyenPhuocKhang_report.md   | 678 +++++++++++++++++++
| |  .../images/NguyenPhuocKhang/ai_activity_ocr.mmd  |  26 +
| |  .../images/NguyenPhuocKhang/ai_activity_ocr.png  | Bin 0 -> 226705 bytes
| |  .../images/NguyenPhuocKhang/ai_c4_l3.png         | Bin 0 -> 297174 bytes
| |  .../images/NguyenPhuocKhang/ai_c4_l3.svg         | 112 +++
| |  .../images/NguyenPhuocKhang/ai_class.mmd         |  43 ++
| |  .../images/NguyenPhuocKhang/ai_class.png         | Bin 0 -> 186298 bytes
| |  .../ai_mvp_activity_multi_image.png              | Bin 0 -> 263932 bytes
| |  .../ai_mvp_activity_multi_image.svg              |  91 +++
| |  .../ai_mvp_sequence_category_rule.mmd            |  39 ++
| |  .../ai_mvp_sequence_category_rule.png            | Bin 0 -> 150462 bytes
| |  .../NguyenPhuocKhang/ai_sequence_beneficiary.mmd |  24 +
| |  .../NguyenPhuocKhang/ai_sequence_beneficiary.png | Bin 0 -> 177414 bytes
| |  .../images/NguyenPhuocKhang/ai_state_ocr.mmd     |  25 +
| |  .../images/NguyenPhuocKhang/ai_state_ocr.png     | Bin 0 -> 144964 bytes
| |  15 files changed, 1038 insertions(+)
| |
* |   commit 237e7beefe569607ea8f87792769bac13282f4c9
|\ \  Merge: f3661b3 0eae21f
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Fri Nov 27 20:48:03 2026 +0700
| | |
| | |     Merge pull request #15 from Kh4nq/docs/24120219-rp1-final
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(FE8) & docs(template2): integrate FE8 trash/cancel, RP1 report & AI log
| | |
| * | commit 0eae21f8cc33cab1600811b2361ed4bed505f3db
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Fri Nov 27 19:26:22 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(FE8): integrate trash and cancellation with RP1 report and AI log
| | |
| | |  .../template2/draft/NguyenLeMinhQuan_ai.md      |  25 +-
| | |  .../template2/fe8_integration_verification.md   | 148 ++++
| | |  .../template2/draft/NguyenLeMinhQuan_report.md  |  70 +-
| | |  .../NguyenLeMinhQuan/fe_c4_l3_flutter.mmd       |   6 +-
| | |  .../NguyenLeMinhQuan/fe_c4_l3_flutter.png       | Bin 349897 -> 272104 bytes
| | |  .../NguyenLeMinhQuan/fe_navigation_flow.mmd     |  13 +-
| | |  .../NguyenLeMinhQuan/fe_navigation_flow.png     | Bin 430564 -> 319533 bytes
| | |  src/mobile_app/docs/FE8-plan.md                 |  28 +
| | |  src/mobile_app/docs/screen-map.md               |  26 +-
| | |  src/mobile_app/lib/app/router.dart              |  13 +-
| | |  .../application/bill_cancel_controller.dart     | 290 ++++++++
| | |  .../bills/application/bill_providers.dart       |   3 +
| | |  .../bills/presentation/bill_cancel_screen.dart  | 280 +++++++
| | |  .../bills/presentation/bill_detail_screen.dart  | 541 ++++++++++++--
| | |  .../bills/presentation/bill_trash_screen.dart   | 349 +++++++++
| | |  .../test/features/bills/fe8_flow_test.dart      | 700 ++++++++++++++++++
| | |  16 files changed, 2338 insertions(+), 154 deletions(-)
| | |
| * | commit 435dc4d802f0c3caa4c1e60f45a95832b4426184
| | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | Date:   Fri Nov 27 15:56:45 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] docs(template2): finalize RP1 FE design report and AI usage log
| | |
| | |  .../template2/draft/NguyenLeMinhQuan_ai.md      |  52 +++++
| | |  .../template2/draft/NguyenLeMinhQuan_report.md  | 206 ++++++++++++++----
| | |  2 files changed, 217 insertions(+), 41 deletions(-)
| | |
* | | commit f3661b38ab57216f7de8a50564942c72e88ff617
| | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | Date:   Fri Nov 27 19:33:35 2026 +0700
| | |
| | |     [24120234 - Vo Dinh Truong] docs: report for template 2
| | |
| | |  .../template2/draft/VoDinhTruong_report.md      | 190 ++++++++++++++++++
| | |  .../images/VoDinhTruong/be_c4_l3_backend.mmd    |  16 ++
| | |  .../images/VoDinhTruong/be_c4_l3_backend.png    | Bin 0 -> 153580 bytes
| | |  .../images/VoDinhTruong/be_eer_conceptual.mmd   |  31 +++
| | |  .../images/VoDinhTruong/be_eer_conceptual.png   | Bin 0 -> 61505 bytes
| | |  .../images/VoDinhTruong/be_seq_concurrency.mmd  |  20 ++
| | |  .../images/VoDinhTruong/be_seq_concurrency.png  | Bin 0 -> 77345 bytes
| | |  .../images/VoDinhTruong/be_state_bill.mmd       |   8 +
| | |  .../images/VoDinhTruong/be_state_bill.png       | Bin 0 -> 86971 bytes
| | |  .../images/VoDinhTruong/be_state_claim.mmd      |  11 +
| | |  .../images/VoDinhTruong/be_state_claim.png      | Bin 0 -> 68294 bytes
| | |  .../images/VoDinhTruong/be_state_settlement.mmd |  14 ++
| | |  .../images/VoDinhTruong/be_state_settlement.png | Bin 0 -> 86819 bytes
| | |  13 files changed, 290 insertions(+)
| | |
* | | commit 098f75431bfd7b0027203c99c505d21e73ae8647
| | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | Date:   Fri Nov 27 19:19:29 2026 +0700
| | |
| | |     [24120234 - Vo Dinh Truong] fix(backend): align bills and claims APIs with FE RemoteBillRepository and RP1 report
| | |
| | |  src/backend/app/features/bills/router.py   |  3 +-
| | |  src/backend/app/features/bills/service.py  | 56 ++++++++++++++-
| | |  src/backend/app/features/groups/router.py  | 91 +++++++++++++++++++++++-
| | |  src/backend/app/features/groups/schemas.py |  7 ++
| | |  src/backend/app/features/groups/service.py | 22 ++++++
| | |  src/backend/app/main.py                    | 10 ++-
| | |  6 files changed, 185 insertions(+), 4 deletions(-)
| | |
* | |   commit 4945aae8fb99470912e22c1847a9c38ded1204a0
|\ \ \  Merge: ac16387 8f56205
| | | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | | Date:   Fri Nov 27 17:25:33 2026 +0700
| | | |
| | | |     Merge pull request #14 from Kh4nq/docs/24120063-dp-template2-report-ailog
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template2): add DP RP1 draft report, diagrams & AI usage log
| | | |
| * | | commit 8f56205064d44b1949433cd1d0fe6bb66e587205
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Nov 27 16:57:43 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template2): add DP AI usage log and evidence summaries
| | | |
| | | |  .../template2/draft/NguyenQuocHuy_ai.md       | 28 +++++++++++++++++++
| | | |  .../NguyenQuocHuy/dp1_dp2_ci_summary.md       |  8 ++++++
| | | |  .../NguyenQuocHuy/dp3_auth_summary.md         |  8 ++++++
| | | |  .../NguyenQuocHuy/dp4_sqlite_summary.md       |  8 ++++++
| | | |  4 files changed, 52 insertions(+)
| | | |
| * | | commit ee89576238d0a5c3fc8b976956ff416e1af39cc2
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Nov 27 16:40:00 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template2): add DP RP1 draft report
| | | |
| | | |  .../template2/draft/NguyenQuocHuy_report.md   | 243 ++++++++++++++++++
| | | |  1 file changed, 243 insertions(+)
| | | |
| * | | commit a04d38e0cbeb9b95d2b1a3c6d55929ceeb39bfd4
| | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Nov 27 16:20:04 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template2): add DP architecture and SQLite schema diagrams
| | | |
| | | |  .../images/NguyenQuocHuy/dp_c4_l1_context.mmd |  15 +++++
| | | |  .../images/NguyenQuocHuy/dp_c4_l1_context.png | Bin 0 -> 158207 bytes
| | | |  .../NguyenQuocHuy/dp_c4_l2_container.mmd      |  18 ++++++
| | | |  .../NguyenQuocHuy/dp_c4_l2_container.png      | Bin 0 -> 157867 bytes
| | | |  .../images/NguyenQuocHuy/dp_sqlite_schema.mmd |  56 ++++++++++++++++++
| | | |  .../images/NguyenQuocHuy/dp_sqlite_schema.png | Bin 0 -> 294188 bytes
| | | |  .../dp_vertical_decomposition.mmd             |  19 ++++++
| | | |  .../dp_vertical_decomposition.png             | Bin 0 -> 81021 bytes
| | | |  8 files changed, 108 insertions(+)
| | | |
* | | |   commit ac16387941a2049d5d869b86fc57e44f1122e493
|\ \ \ \  Merge: 26978c1 5d0bce0
| | | | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 17:25:28 2026 +0700
| | | | |
| | | | |     Merge pull request #13 from Kh4nq/feature/24120063-dp4-sqlite-guest
| | | | |
| | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement DP4 SQLite guest offline storage, cache & search/stats
| | | | |
| * | | | commit 5d0bce0e00530705bb480b2e10f18d29265471ff
| | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 16:10:06 2026 +0700
| | | | |
| | | | |     [Nguyen Quoc Huy - 24120063] test(mobile): add SQLite FFI tests for DP4 guest mode and cache isolation
| | | | |
| | | | |  .../bills/remote_bill_repository_test.dart   |  54 +++--
| | | | |  .../features/guest/guest_sqlite_test.dart    | 208 +++++++++++++++++
| | | | |  2 files changed, 242 insertions(+), 20 deletions(-)
| | | | |
| * | | | commit 7a6ec84090037df6c1b41a35e3e84e252bc37e49
| | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 15:55:03 2026 +0700
| | | | |
| | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement GuestBillRepository, offline search/stats and wire provider
| | | | |
| | | | |  .../bills/application/bill_providers.dart    |   8 +
| | | | |  .../guest/data/guest_bill_repository.dart    | 482 +++++++++++++++++
| | | | |  .../data/guest_search_stats_repository.dart  | 222 ++++++++
| | | | |  3 files changed, 712 insertions(+)
| | | | |
| * | | | commit b197aadbba7a855bb0c9fc9c89bfb7fde1702852
| | | | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 15:27:33 2026 +0700
| | | | |
| | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement ExmaLocalDb, LocalBillImageStore and AccountReadCacheStore
| | | | |
| | | | |  .../lib/core/storage/exma_local_db.dart      | 244 +++++++++++++++++
| | | | |  .../lib/core/storage/storage_providers.dart  |  17 ++
| | | | |  2 files changed, 261 insertions(+)
| | | | |
| * | | | commit c7bdf8ab36bbc7726c978ba49d7212b1ccea2c6b
| |/ / /  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | |   Date:   Fri Nov 27 14:44:39 2026 +0700
| | | |
| | | |       [Nguyen Quoc Huy - 24120063] feat(mobile): add sqflite dependencies and Vietnamese text normalizer
| | | |
| | | |    .../lib/core/domain/vi_text_normalizer.dart  |  53 +++++++++
| | | |    src/mobile_app/pubspec.lock                  | 102 ++++++++++++++++-
| | | |    src/mobile_app/pubspec.yaml                  |   3 +
| | | |    3 files changed, 155 insertions(+), 3 deletions(-)
| | | |
* | | |   commit 26978c1479ec2d052d26d30b264439b914f844ee
|\ \ \ \  Merge: 9e67957 9c1dde6
| | | | | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 17:25:24 2026 +0700
| | | | |
| | | | |     Merge pull request #12 from Kh4nq/feat/BE1-8
| | | | |
| | | | |     Implement BE1-8
| | | | |
| * | | | commit 9c1dde6374e1601b077096dc2210719daf87c0c6
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Fri Nov 27 16:26:44 2026 +0700
| | | | |
| | | | |     [24120234 - Vo Dinh Truong] fix CI fail
| | | | |
| | | | |  .../template2/rp1_fe_report_verification.md  | 161 ++++
| | | | |  .../draft/NguyenLeMinhQuan_report.md         | 657 +++++++++++++++++
| | | | |  .../NguyenLeMinhQuan/fe_c4_l3_flutter.mmd    |  42 ++
| | | | |  .../NguyenLeMinhQuan/fe_c4_l3_flutter.png    | Bin 0 -> 349897 bytes
| | | | |  .../NguyenLeMinhQuan/fe_navigation_flow.mmd  |  33 +
| | | | |  .../NguyenLeMinhQuan/fe_navigation_flow.png  | Bin 0 -> 430564 bytes
| | | | |  docs/tasks/HD03.md                           |  18 +
| | | | |  src/backend/Dockerfile                       |   2 +
| | | | |  src/backend/alembic/env.py                   |   4 +-
| | | | |  .../alembic/versions/0001_initial_schema.py  |  11 +-
| | | | |  .../versions/0002_add_group_description.py   |  11 +-
| | | | |  .../alembic/versions/0003_search_indexes.py  |   8 +-
| | | | |  .../alembic/versions/0004_device_tokens.py   |  11 +-
| | | | |  src/backend/app/core/envelope.py             |   4 +-
| | | | |  src/backend/app/core/idempotency.py          |   8 +-
| | | | |  .../app/features/auth/email_adapter.py       |   2 +-
| | | | |  src/backend/app/features/auth/schemas.py     |   1 -
| | | | |  src/backend/app/features/auth/service.py     |  20 +-
| | | | |  src/backend/app/features/bills/router.py     |  10 +-
| | | | |  src/backend/app/features/bills/service.py    |   6 +-
| | | | |  src/backend/app/features/groups/router.py    |  10 +-
| | | | |  src/backend/app/features/groups/service.py   |  21 +-
| | | | |  .../app/features/notifications/router.py     |  11 +-
| | | | |  .../app/features/notifications/service.py    |   8 +-
| | | | |  .../app/features/settlements/service.py      |   6 +-
| | | | |  src/backend/app/main.py                      |   3 +-
| | | | |  src/backend/app/seed.py                      |  16 +-
| | | | |  src/backend/pytest.ini                       |   3 +
| | | | |  src/backend/requirements.txt                 |   1 +
| | | | |  src/backend/ruff.toml                        |   7 +
| | | | |  .../docs/remote-bill-repository-plan.md      |  18 +
| | | | |  src/mobile_app/lib/app/router.dart           |  24 +-
| | | | |  .../lib/core/session/session_state.dart      |   4 +-
| | | | |  .../lib/core/storage/secure_token_store.dart |  24 +
| | | | |  .../auth/application/auth_controller.dart    | 311 ++++++++
| | | | |  .../auth/data/remote_auth_repository.dart    |  95 +++
| | | | |  .../features/auth/domain/auth_models.dart    |  78 ++
| | | | |  .../auth/domain/auth_repository.dart         |  30 +
| | | | |  .../guest_require_login_screen.dart          |  43 ++
| | | | |  .../auth/presentation/login_screen.dart      | 163 ++++
| | | | |  .../auth/presentation/profile_screen.dart    |  46 ++
| | | | |  .../auth/presentation/register_screen.dart   | 138 ++++
| | | | |  .../auth/presentation/verify_otp_screen.dart | 187 +++++
| | | | |  .../bills/application/bill_providers.dart    |  16 +-
| | | | |  .../bills/data/remote_bill_repository.dart   |  90 +++
| | | | |  src/mobile_app/pubspec.lock                  | 224 ++++++
| | | | |  src/mobile_app/pubspec.yaml                  |   1 +
| | | | |  .../test/features/auth/auth_flow_test.dart   | 300 ++++++++
| | | | |  .../bills/remote_bill_repository_test.dart   | 390 ++++++++++
| | | | |  49 files changed, 3182 insertions(+), 95 deletions(-)
| | | | |
| * | | | commit b70cfb96fefe27a5e265e16bf0c1568db9731309
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Fri Nov 27 15:45:29 2026 +0700
| | | | |
| | | | |     [24120234 - Vo Dinh Truong] feat: Update BE4 calculator and Implement BE7,8
| | | | |
| | | | |  src/backend/.dockerignore                    |  12 +
| | | | |  src/backend/Caddyfile                        |  14 +
| | | | |  src/backend/Dockerfile                       |   1 +
| | | | |  .../alembic/versions/0004_device_tokens.py   |  49 ++
| | | | |  src/backend/app/config.py                    |   1 +
| | | | |  src/backend/app/features/bills/router.py     |  35 ++
| | | | |  src/backend/app/features/groups/router.py    |  54 ++
| | | | |  .../app/features/notifications/__init__.py   |   1 +
| | | | |  .../features/notifications/fcm_adapter.py    |  94 +++
| | | | |  .../app/features/notifications/router.py     | 233 ++++++++
| | | | |  .../app/features/notifications/schemas.py    |  43 ++
| | | | |  .../app/features/notifications/service.py    | 502 +++++++++++++++++
| | | | |  .../app/features/settlements/calculator.py   | 127 +++--
| | | | |  .../app/features/settlements/router.py       | 127 ++++-
| | | | |  .../app/features/settlements/schemas.py      |  94 ++-
| | | | |  .../app/features/settlements/service.py      | 470 +++++++++------
| | | | |  src/backend/app/main.py                      |  44 +-
| | | | |  src/backend/app/models.py                    |  21 +
| | | | |  .../backups/exma_20261127_153724.dump        | Bin 0 -> 62115 bytes
| | | | |  .../backups/exma_20261127_153724.dump.sha256 |   1 +
| | | | |  src/backend/docker-compose.prod.yml          |  48 ++
| | | | |  src/backend/requirements.txt                 |   2 +
| | | | |  src/backend/scripts/backup_db.ps1            |  32 ++
| | | | |  src/backend/scripts/backup_db.sh             |  20 +
| | | | |  src/backend/scripts/restore_drill.py         | 123 ++++
| | | | |  src/backend/tests/test_be4_calculator.py     |  78 +++
| | | | |  26 files changed, 1957 insertions(+), 269 deletions(-)
| | | | |
| * | | | commit a58e5f0f63a0ad4730e57ba202b6bf655932c321
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Fri Nov 27 15:21:50 2026 +0700
| | | | |
| | | | |     [24120234 - Vo Dinh Truong] feat: implement BE3,4,5,6
| | | | |
| | | | |  .../versions/0002_add_group_description.py   |  24 +
| | | | |  .../alembic/versions/0003_search_indexes.py  |  41 +
| | | | |  src/backend/app/features/bills/__init__.py   |   1 +
| | | | |  src/backend/app/features/groups/__init__.py  |   1 +
| | | | |  src/backend/app/features/groups/router.py    | 213 +++++
| | | | |  src/backend/app/features/groups/schemas.py   | 109 +++
| | | | |  src/backend/app/features/groups/service.py   | 716 +++++++++++++++++
| | | | |  .../app/features/search_stats/__init__.py    |   1 +
| | | | |  .../app/features/search_stats/router.py      |  80 ++
| | | | |  .../app/features/search_stats/schemas.py     |  55 ++
| | | | |  .../app/features/search_stats/service.py     | 273 +++++++
| | | | |  .../app/features/settlements/__init__.py     |   1 +
| | | | |  .../app/features/settlements/calculator.py   | 167 ++++
| | | | |  .../app/features/settlements/router.py       | 222 +++++
| | | | |  .../app/features/settlements/schemas.py      |  81 ++
| | | | |  .../app/features/settlements/service.py      | 692 ++++++++++++++++
| | | | |  src/backend/app/main.py                      |  10 +
| | | | |  src/backend/app/models.py                    |   1 +
| | | | |  18 files changed, 2688 insertions(+)
| | | | |
| * | | | commit d7484f5249663d1240bae7c1e81af6648c620c9b
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Fri Nov 27 14:56:12 2026 +0700
| | | | |
| | | | |     [24120234 - Vo Dinh Truong] feat: implement BE1,2
| | | | |
| | | | |  src/backend/app/core/idempotency.py          | 121 +++
| | | | |  src/backend/app/features/__init__.py         |   1 +
| | | | |  src/backend/app/features/auth/__init__.py    |   1 +
| | | | |  src/backend/app/features/auth/deps.py        |  78 ++
| | | | |  .../app/features/auth/email_adapter.py       | 131 +++
| | | | |  src/backend/app/features/auth/router.py      | 133 +++
| | | | |  src/backend/app/features/auth/schemas.py     | 113 ++
| | | | |  src/backend/app/features/auth/service.py     | 449 ++++++++
| | | | |  src/backend/app/features/bills/__init__.py   |   0
| | | | |  src/backend/app/features/bills/router.py     | 317 ++++++
| | | | |  src/backend/app/features/bills/schemas.py    | 180 ++++
| | | | |  src/backend/app/features/bills/service.py    | 928 +++++++++++++++++
| | | | |  src/backend/app/features/bills/splitter.py   | 114 ++
| | | | |  src/backend/app/main.py                      |   7 +
| | | | |  src/backend/app/seed.py                      |  27 +-
| | | | |  src/backend/requirements.txt                 |   3 +
| | | | |  16 files changed, 2593 insertions(+), 10 deletions(-)
| | | | |
| * | | | commit 245cf9caf3e4a8f95ef8876995be69cf7a7b7978
| | | | | Author: Võ Đình Trường <tvo56140@gmail.com>
| | | | | Date:   Fri Nov 27 14:30:40 2026 +0700
| | | | |
| | | | |     [24120234 - Vo Dinh Truong] feat: implement BE1
| | | | |
| | | | |  project/Dockerfile                           |   6 -
| | | | |  project/app/database.py                      |  10 -
| | | | |  project/app/main.py                          |  11 -
| | | | |  project/app/models.py                        |   9 -
| | | | |  project/docker-compose.yml                   |  19 -
| | | | |  project/requirments.txt                      |   4 -
| | | | |  src/backend/.env.example                     |   9 +
| | | | |  src/backend/Dockerfile                       |  18 +
| | | | |  src/backend/README.md                        | 118 +++
| | | | |  src/backend/alembic.ini                      |  38 +
| | | | |  src/backend/alembic/env.py                   |  46 ++
| | | | |  src/backend/alembic/script.py.mako           |  25 +
| | | | |  .../alembic/versions/0001_initial_schema.py  | 388 ++++++++++
| | | | |  {project => src/backend}/app/__init__.py     |   0
| | | | |  src/backend/app/config.py                    |  21 +
| | | | |  src/backend/app/core/__init__.py             |   1 +
| | | | |  src/backend/app/core/envelope.py             |  74 ++
| | | | |  src/backend/app/database.py                  |  22 +
| | | | |  src/backend/app/main.py                      | 100 +++
| | | | |  src/backend/app/models.py                    | 662 +++++++++++++++++
| | | | |  src/backend/app/seed.py                      | 265 +++++++
| | | | |  src/backend/docker-compose.yml               |  33 +
| | | | |  src/backend/requirements.txt                 |   7 +
| | | | |  23 files changed, 1827 insertions(+), 59 deletions(-)
| | | | |
* | | | |   commit 9e679572b498c0e46bd4795036fc20d44736b73d
|\ \ \ \ \  Merge: c154d20 166a74e
| |_|/ / /  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/| | | /   Date:   Fri Nov 27 16:03:37 2026 +0700
| | |_|/
| |/| |         Merge pull request #11 from Kh4nq/feature/24120189-ai-template2
| | | |
| | | |         [Nguyen Phuoc Khang - 24120189] feat(ai): deliver Template 2 AI modules
| | | |
| * | | commit 166a74eddbb1e4783323f2f2ede7d1a54ae77d75
|/ / /  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | |   Date:   Fri Nov 27 12:02:26 2026 +0700
| | |
| | |       [Nguyen Phuoc Khang - 24120189] feat(ai): deliver Template 2 AI modules
| | |
| | |    .../assets/config/category_keywords.json      |  14 +
| | |    .../application/ai_beneficiary_provider.dart  |  10 +
| | |    .../application/ai_classifier_provider.dart   |  21 +
| | |    .../application/ai_receipt_providers.dart     |  56 ++
| | |    .../history_beneficiary_suggester.dart        | 118 +++
| | |    .../category/keyword_category_classifier.dart |  96 ++
| | |    .../correcting_receipt_image_picker.dart      | 112 +++
| | |    .../receipt/layout_receipt_parser.dart        | 840 ++++++++++++++++++
| | |    .../smart_ai/receipt/ml_kit_ocr_engine.dart   |  66 ++
| | |    .../smart_ai/receipt/ocr_geometry.dart        | 118 +++
| | |    .../smart_ai/receipt/receipt_layout.dart      | 192 ++++
| | |    .../receipt/receipt_table_columns.dart        | 209 +++++
| | |    .../receipt/vietnamese_receipt_parser.dart    | 431 +++++++++
| | |    .../smart_ai/text/normalize_vietnamese.dart   |  23 +
| | |    src/mobile_app/pubspec.yaml                   |   1 +
| | |    .../test/ai/ai_fe_integration_test.dart       | 200 +++++
| | |    .../test/ai/fixtures/hd05_text.json           |  22 +
| | |    .../history_beneficiary_suggester_test.dart   | 121 +++
| | |    .../ai/keyword_category_classifier_test.dart  |  48 +
| | |    .../test/ai/layout_receipt_parser_test.dart   | 384 ++++++++
| | |    .../ai/receipt_platform_adapter_test.dart     | 183 ++++
| | |    .../ai/vietnamese_receipt_parser_test.dart    | 151 ++++
| | |    src/mobile_app/tool/ai/README.md              |  40 +
| | |    .../tool/ai/android/ReceiptImageDecode.kt     |  55 ++
| | |    .../tool/ai/android/ReceiptMlKitPlugin.kt     | 179 ++++
| | |    .../tool/ai/android/ReceiptPerspective.kt     | 427 +++++++++
| | |    src/mobile_app/tool/ai/android_entry.dart     |  33 +
| | |    src/mobile_app/tool/ai/data/README.md         |  29 +
| | |    .../tool/ai/data/hd07_price_history.json      |   6 +
| | |    .../tool/ai/data/hd07_search_items.json       |  22 +
| | |    .../tool/ai/data/hd07_search_queries.json     |  52 ++
| | |    .../tool/ai/data/real_receipts/.gitignore     |   3 +
| | |    .../tool/ai/data/real_receipts/manifest.json  |   1 +
| | |    .../tool/ai/data/receipt_development.json     |  10 +
| | |    .../tool/ai/data/receipt_evaluation.json      |  32 +
| | |    src/mobile_app/tool/ai/evaluate_receipts.dart | 249 ++++++
| | |    .../tool/ai/prepare_android_lab.ps1           |  58 ++
| | |    37 files changed, 4612 insertions(+)
| | |
* | |   commit c154d20e39c9123dcc24a2313e24dd449fe19d39
|\ \ \  Merge: c1ac43c 25d9653
| |_|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/| |   Date:   Fri Nov 27 01:05:16 2026 +0700
| | |
| | |       Merge pull request #8 from Kh4nq/feature/24120063-dp3-auth
| | |
| | |       [Nguyen Quoc Huy - 24120063] feat(mobile): implement DP3 auth, 6-digit email OTP & secure JWT storage
| | |
| * | commit 25d9653617ed9cfdb85ed1b23beeea94e764168b
| | | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | | Date:   Thu Nov 26 16:51:01 2026 +0700
| | |
| | |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement DP3 auth, 6-digit email OTP, and secure JWT storage
| | |
| | |  src/mobile_app/lib/app/router.dart              |  24 +-
| | |  .../lib/core/session/session_state.dart         |   4 +-
| | |  .../lib/core/storage/secure_token_store.dart    |  24 ++
| | |  .../auth/application/auth_controller.dart       | 311 ++++++++++++++++++
| | |  .../auth/data/remote_auth_repository.dart       |  95 ++++++
| | |  .../lib/features/auth/domain/auth_models.dart   |  78 +++++
| | |  .../features/auth/domain/auth_repository.dart   |  30 ++
| | |  .../guest_require_login_screen.dart             |  43 +++
| | |  .../auth/presentation/login_screen.dart         | 163 +++++++++
| | |  .../auth/presentation/profile_screen.dart       |  46 +++
| | |  .../auth/presentation/register_screen.dart      | 138 ++++++++
| | |  .../auth/presentation/verify_otp_screen.dart    | 187 +++++++++++
| | |  src/mobile_app/pubspec.lock                     | 224 +++++++++++++
| | |  src/mobile_app/pubspec.yaml                     |   1 +
| | |  .../test/features/auth/auth_flow_test.dart      | 300 +++++++++++++++++
| | |  15 files changed, 1653 insertions(+), 15 deletions(-)
| | |
* | |   commit c1ac43ccb2c8ce4ac655ec86f699bc8b9d5581b6
|\ \ \  Merge: f7ff315 fe80155
| |/ /  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|/| |   Date:   Thu Nov 26 23:26:21 2026 +0700
| | |
| | |       Merge pull request #7 from Kh4nq/docs/24120219-rp1-fe-report
| | |
| | |       [Nguyen Le Minh Quan - 24120219] docs: complete Nguyen Le Minh Quan RP1 frontend design report
| | |
| * | commit fe80155636ac2fbcd832ea283b376848e2f81abb
|/ /  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| |   Date:   Thu Nov 26 16:47:24 2026 +0700
| |
| |       docs: complete Nguyen Le Minh Quan RP1 frontend design report
| |
| |    .../template2/rp1_fe_report_verification.md     | 161 +++++
| |    .../template2/draft/NguyenLeMinhQuan_report.md  | 657 ++++++++++++++++++
| |    .../NguyenLeMinhQuan/fe_c4_l3_flutter.mmd       |  42 ++
| |    .../NguyenLeMinhQuan/fe_c4_l3_flutter.png       | Bin 0 -> 349897 bytes
| |    .../NguyenLeMinhQuan/fe_navigation_flow.mmd     |  33 +
| |    .../NguyenLeMinhQuan/fe_navigation_flow.png     | Bin 0 -> 430564 bytes
| |    6 files changed, 893 insertions(+)
| |
* |   commit f7ff315e9777fa7fe432ebd7d876d527bb431c15
|\ \  Merge: 56a76ea b9d31b2
| |/  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
|/|   Date:   Thu Nov 26 16:19:55 2026 +0700
| |
| |       Merge pull request #6 from Kh4nq/feat/24120219-fe2-remote-repo
| |
| |       [Nguyen Le Minh Quan - 24120219] feat(mobile): add RemoteBillRepository connecting FE2 to ApiClient
| |
| * commit b9d31b20aa172a3526d3a2ac343ae27da8b4bf29
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Thu Nov 26 02:18:27 2026 +0700
|
|       [Nguyen Le Minh Quan - 24120219] feat: connect FE2 to DP2 remote bill API
|
|    docs/tasks/HD03.md                               |  18 +
|    .../docs/remote-bill-repository-plan.md          |  18 +
|    .../bills/application/bill_providers.dart        |  16 +-
|    .../bills/data/remote_bill_repository.dart       |  90 +++++
|    .../bills/remote_bill_repository_test.dart       | 390 +++++++++++++++++++
|    5 files changed, 530 insertions(+), 2 deletions(-)
|
*   commit 56a76ea2b6e0b8c3fddebd171d4ab10b04bda9bc
|\  Merge: 045633c 10f5bc3
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Nov 26 02:07:49 2026 +0700
| |
| |     Merge pull request #5 from Kh4nq/docs/24120219-fe0-hd-v101-report-template
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: patch HD01–HD04 v1.0.1 and add Template 2 skeleton (FE0)
| |
| * commit 10f5bc3f46602e13f6b232a118f7d4637410e38b
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Nov 26 02:00:49 2026 +0700
| |
| |     docs(report): add Template 2 report skeleton (FE0)
| |
| |  docs/reports/template2/draft/.gitkeep       |   0
| |  docs/reports/template2/images/.gitkeep      |   0
| |  docs/reports/template2/submission/report.md | 448 ++++++++++++++++++++++++
| |  3 files changed, 448 insertions(+)
| |
| * commit 138e9de7a25893c73cf643b1cb0ecb13b3c3a17d
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Thu Nov 26 02:00:40 2026 +0700
|
|       docs(contracts): patch HD01-HD04 to v1.0.1
|
|    docs/tasks/HD01.md | 20 +++++++++++---------
|    docs/tasks/HD02.md |  4 ++--
|    docs/tasks/HD03.md | 14 +++++++-------
|    docs/tasks/HD04.md | 18 +++++++++---------
|    4 files changed, 29 insertions(+), 27 deletions(-)
|
*   commit 045633c9a3688ea13e33b926378bc85dd433c060
|\  Merge: 9c75c4b c36f589
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Nov 26 01:21:26 2026 +0700
| |
| |     Merge pull request #4 from Kh4nq/feature/24120063-dp1-dp2
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile,ci): implement DP1 core foundation, DP2 Dio ApiClient & DP7 GitHub Actions CI
| |
| * commit c36f5899a309e84dfd6d8ae82ef106294c94d2d6
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 25 23:20:25 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] fix(mobile): remove unnecessary session_state import in router.dart
| |
| |  src/mobile_app/lib/app/router.dart | 1 -
| |  1 file changed, 1 deletion(-)
| |
| * commit c2d8813d2b82b68b2c136fc79658393f0e5200fe
|/  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
|   Date:   Wed Nov 25 23:14:25 2026 +0700
|
|       [Nguyen Quoc Huy - 24120063] feat(mobile,ci): implement DP1 core foundation, DP2 Dio ApiClient, and DP7 GitHub Actions CI
|
|    .github/workflows/ci.yml                         | 104 +++++++
|    src/mobile_app/lib/app/router.dart               | 218 +++++++++++++--
|    src/mobile_app/lib/core/config/env.dart          |  24 ++
|    src/mobile_app/lib/core/network/api_client.dart  |  45 ++++
|    .../lib/core/network/dio_api_client.dart         | 269 +++++++++++++++++++
|    .../lib/core/network/network_providers.dart      |  33 +++
|    .../lib/core/session/session_state.dart          | 120 +++++++++
|    .../lib/core/storage/local_bill_image_store.dart |  18 ++
|    .../lib/core/widgets/offline_banner.dart         |  40 +++
|    .../bills/application/bill_providers.dart        |  22 +-
|    .../domain/search_stats_repository.dart          | 142 ++++++++++
|    src/mobile_app/pubspec.lock                      |  28 +-
|    src/mobile_app/pubspec.yaml                      |   1 +
|    src/mobile_app/test/app/router_guard_test.dart   |  42 +++
|    .../test/core/network/dio_api_client_test.dart   | 241 +++++++++++++++++
|    15 files changed, 1307 insertions(+), 40 deletions(-)
|
*   commit 9c75c4bbffb08d0682f519ece5799799a11bf20e
|\  Merge: f993bef f4b0da5
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Nov 24 22:26:24 2026 +0700
| |
| |     Merge pull request #3 from Kh4nq/feature/24120219-fe1-fe2-fe6
| |
| |     [Nguyen Le Minh Quan - 24120219] feat(mobile): implement FE1, FE2 bill flows and FE6 OCR screens
| |
| * commit f4b0da5f27dfc617d71703f8c235077245e94358
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Nov 24 01:55:46 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: update screen map and add FE test verification
| |
| |  .../template2/fe_test_verification.md            | 175 ++++++++++++++++++
| |  src/mobile_app/docs/screen-map.md                | 182 ++++++++++---------
| |  2 files changed, 271 insertions(+), 86 deletions(-)
| |
| * commit fe07493af40b81adf53f89e9a8875653f6a473b7
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Tue Nov 24 01:39:57 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] feat: implement FE6 OCR review scaffold
| |
| |  src/mobile_app/README.md                         |  11 +-
| |  src/mobile_app/assets/ocr/hd05_1.json            |  44 ++
| |  src/mobile_app/assets/ocr/hd05_2.json            |  47 +++
| |  src/mobile_app/assets/ocr/hd05_3.json            |  36 ++
| |  src/mobile_app/assets/ocr/hd05_4.json            |  10 +
| |  src/mobile_app/docs/FE6-plan.md                  |  30 ++
| |  src/mobile_app/lib/app/router.dart               |   2 +
| |  .../application/bill_editor_controller.dart      |  16 +-
| |  .../bills/presentation/bill_editor_screen.dart   |  19 +
| |  .../features/ocr/application/ocr_providers.dart  |  16 +
| |  .../ocr/application/ocr_review_controller.dart   |  69 ++++
| |  .../lib/features/ocr/data/mock_ocr_service.dart  |  85 ++++
| |  .../features/ocr/data/receipt_image_picker.dart  |  15 +
| |  .../lib/features/ocr/domain/ocr_contracts.dart   |  94 +++++
| |  .../ocr/presentation/ocr_edit_line_screen.dart   | 100 +++++
| |  .../ocr/presentation/ocr_review_screen.dart      | 101 +++++
| |  .../ocr/presentation/ocr_scan_screen.dart        | 158 ++++++++
| |  .../lib/features/smart_ai/domain/ocr.dart        |   2 +
| |  src/mobile_app/pubspec.lock                      | 164 +++++++-
| |  src/mobile_app/pubspec.yaml                      |   3 +
| |  .../test/features/ocr/ocr_flow_test.dart         | 403 +++++++++++++++++++
| |  21 files changed, 1418 insertions(+), 7 deletions(-)
| |
| * commit 351d3b24c05b9cfdcb967bb0514920caf43357a4
|/  Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
|   Date:   Tue Nov 24 01:06:47 2026 +0700
|
|       [Nguyen Le Minh Quan - 24120219] feat: implement FE2 manual bill flow
|
|    src/mobile_app/README.md                         |  15 +-
|    src/mobile_app/docs/FE2-plan.md                  |  46 ++
|    src/mobile_app/lib/app/bills_app.dart            |  14 +
|    src/mobile_app/lib/app/router.dart               |  32 ++
|    src/mobile_app/lib/app/theme.dart                |  48 +++
|    .../application/bill_editor_controller.dart      | 364 ++++++++++++++++
|    .../bills/application/bill_providers.dart        |  50 +++
|    .../bills/presentation/bill_detail_screen.dart   |  94 ++++
|    .../bills/presentation/bill_editor_screen.dart   | 315 ++++++++++++++
|    .../bills/presentation/bill_item_dialog.dart     | 245 +++++++++++
|    .../bills/presentation/bill_vault_screen.dart    | 195 +++++++++
|    .../bills/presentation/bill_widgets.dart         |  67 +++
|    .../features/smart_ai/domain/suggestions.dart    |  51 +++
|    src/mobile_app/lib/main.dart                     |  28 ++
|    src/mobile_app/lib/shared/vnd_format.dart        |   6 +
|    src/mobile_app/pubspec.lock                      |  71 +++-
|    src/mobile_app/pubspec.yaml                      |   6 +
|    .../test/features/bills/fe2_flow_test.dart       | 426 +++++++++++++++++++
|    18 files changed, 2071 insertions(+), 2 deletions(-)
|
* commit f993bef058dd0f3997a7b6c3b206b005ca8a8a82
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Mon Nov 23 21:42:21 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] feat: implement FE1 bill domain and mock fixtures
|
|  src/mobile_app/.gitignore                         |   2 +
|  src/mobile_app/README.md                          |  13 +
|  src/mobile_app/docs/FE1-plan.md                   |  12 +
|  src/mobile_app/docs/screen-map.md                 |  88 ++++
|  src/mobile_app/lib/core/domain/bill_splitter.dart |  23 +
|  src/mobile_app/lib/core/network/api_error.dart    |  24 +
|  src/mobile_app/lib/core/network/api_response.dart |  31 ++
|  .../lib/core/widgets/async_state_view.dart        |  38 ++
|  .../lib/features/bills/data/bill_fixtures.dart    |  33 ++
|  .../features/bills/data/mock_bill_repository.dart | 480 ++++++++++++++++++++
|  .../lib/features/bills/domain/bill_input.dart     | 170 +++++++
|  .../lib/features/bills/domain/bill_models.dart    | 331 ++++++++++++++
|  .../features/bills/domain/bill_repository.dart    |  43 ++
|  src/mobile_app/lib/shared/data_envelope.dart      |  10 +
|  src/mobile_app/lib/shared/enums.dart              | 189 ++++++++
|  src/mobile_app/lib/shared/exact_quantity.dart     |  29 ++
|  src/mobile_app/pubspec.lock                       | 189 ++++++++
|  src/mobile_app/pubspec.yaml                       |  12 +
|  .../test/features/bills/bills_test.dart           | 270 +++++++++++
|  .../test/features/bills/fixtures/h01.json         | 143 ++++++
|  .../test/features/bills/state_view_test.dart      |  32 ++
|  21 files changed, 2162 insertions(+)
|
* commit 0400f5e057ed787ffc8fd6dc891908b02b67914a
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Mon Nov 23 20:57:35 2026 +0700
|
|     docs: add template 2 tasks and technical contracts
|
|  docs/tasks/HD01.md                    | 185 ++++++++++++++++++
|  docs/tasks/HD02.md                    | 291 +++++++++++++++++++++++++++++
|  docs/tasks/HD03.md                    | 318 +++++++++++++++++++++++++++++++
|  docs/tasks/HD04.md                    | 169 +++++++++++++++++
|  docs/tasks/HD05.md                    | 319 ++++++++++++++++++++++++++++++++
|  docs/tasks/HD06.md                    | 177 ++++++++++++++++++
|  docs/tasks/HD07.md                    | 187 +++++++++++++++++++
|  docs/tasks/template2-work-packages.md | 234 +++++++++++++++++++++++
|  8 files changed, 1880 insertions(+)
|
* commit dcbf755bb17eec2493e350dc7bfb27e4856c03e2
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Sat Nov 14 15:40:57 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: add commit history
|
|  .../template1/submission/commit-history.md        | 887 ++++++++++++++++++++
|  .../template1/submission/commit-history.pdf       | Bin 0 -> 293242 bytes
|  2 files changed, 887 insertions(+)
|
* commit 602ebfba10273a513053fc04c643b7fc71cef947
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Fri Nov 13 17:08:01 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: adjust report md and pdf
|
|  docs/reports/template1/submission/report.md  | 274 ++++++++++++-------------
|  docs/reports/template1/submission/report.pdf | Bin 12394011 -> 12533621 bytes
|  2 files changed, 133 insertions(+), 141 deletions(-)
|
* commit d46250591040114730a71dfbf04f3fdb786b20c7
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Fri Nov 13 15:27:12 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: modify report
|
|  .../NguyenPhuocKhang/figma-ban-nhap-da-bo.png     | Bin 110717 -> 148461 bytes
|  .../NguyenPhuocKhang/figma-ban-nhap-mo-lai.png    | Bin 142802 -> 188560 bytes
|  .../NguyenPhuocKhang/figma-binh-cho-xac-nhan.png  | Bin 99662 -> 131670 bytes
|  .../NguyenPhuocKhang/figma-con-khoan-mo.png       | Bin 108290 -> 142078 bytes
|  .../NguyenPhuocKhang/figma-da-duyet-binh.png      | Bin 117006 -> 154799 bytes
|  .../NguyenPhuocKhang/figma-da-gui-phan-dung.png   | Bin 104049 -> 136593 bytes
|  .../images/NguyenPhuocKhang/figma-hoan-tien.png   | Bin 120383 -> 162051 bytes
|  .../figma-phan-can-chuyen-lai.png                 | Bin 120635 -> 158413 bytes
|  .../NguyenPhuocKhang/figma-s01-dang-nhap.png      | Bin 94557 -> 127060 bytes
|  .../NguyenPhuocKhang/figma-s07-chi-tiet.png       | Bin 134213 -> 175575 bytes
|  .../NguyenPhuocKhang/figma-s14-chon-mon.png       | Bin 125460 -> 165287 bytes
|  .../figma-s15-duyet-phan-dung.png                 | Bin 117339 -> 155920 bytes
|  .../NguyenPhuocKhang/figma-thung-rac-co-nhap.png  | Bin 112843 -> 153565 bytes
|  .../NguyenPhuocKhang/figma-xac-nhan-bo-nhap.png   | Bin 104134 -> 137803 bytes
|  .../NguyenPhuocKhang/figma-xem-lai-nhan-thieu.png | Bin 94228 -> 123895 bytes
|  .../images/VoDinhTruong/figma-ban-nhap-da-bo.png  | Bin 110717 -> 148461 bytes
|  .../images/VoDinhTruong/figma-ban-nhap-mo-lai.png | Bin 142802 -> 188560 bytes
|  .../VoDinhTruong/figma-binh-cho-xac-nhan.png      | Bin 99662 -> 131670 bytes
|  .../images/VoDinhTruong/figma-con-khoan-mo.png    | Bin 108290 -> 142078 bytes
|  .../images/VoDinhTruong/figma-da-duyet-binh.png   | Bin 117006 -> 154799 bytes
|  .../VoDinhTruong/figma-da-gui-phan-dung.png       | Bin 104049 -> 136593 bytes
|  .../images/VoDinhTruong/figma-hoan-tien.png       | Bin 120383 -> 162051 bytes
|  .../VoDinhTruong/figma-phan-can-chuyen-lai.png    | Bin 120635 -> 158413 bytes
|  .../images/VoDinhTruong/figma-s01-dang-nhap.png   | Bin 94557 -> 127060 bytes
|  .../images/VoDinhTruong/figma-s07-chi-tiet.png    | Bin 134213 -> 175575 bytes
|  .../images/VoDinhTruong/figma-s14-chon-mon.png    | Bin 125460 -> 165287 bytes
|  .../VoDinhTruong/figma-s15-duyet-phan-dung.png    | Bin 117339 -> 155920 bytes
|  .../VoDinhTruong/figma-thung-rac-co-nhap.png      | Bin 112843 -> 153565 bytes
|  .../VoDinhTruong/figma-xac-nhan-bo-nhap.png       | Bin 104134 -> 137803 bytes
|  .../VoDinhTruong/figma-xem-lai-nhan-thieu.png     | Bin 94228 -> 123895 bytes
|  .../template1/images/figma-ban-nhap-da-bo.png     | Bin 110717 -> 148461 bytes
|  .../template1/images/figma-ban-nhap-mo-lai.png    | Bin 142802 -> 188560 bytes
|  .../template1/images/figma-binh-cho-xac-nhan.png  | Bin 99662 -> 131670 bytes
|  .../template1/images/figma-con-khoan-mo.png       | Bin 108290 -> 142078 bytes
|  .../template1/images/figma-da-duyet-binh.png      | Bin 117006 -> 154799 bytes
|  .../template1/images/figma-da-gui-phan-dung.png   | Bin 104049 -> 136593 bytes
|  docs/reports/template1/images/figma-hoan-tien.png | Bin 120383 -> 162051 bytes
|  .../images/figma-phan-can-chuyen-lai.png          | Bin 120635 -> 158413 bytes
|  .../template1/images/figma-s01-dang-nhap.png      | Bin 94557 -> 127060 bytes
|  .../template1/images/figma-s07-chi-tiet.png       | Bin 134213 -> 175575 bytes
|  .../template1/images/figma-s14-chon-mon.png       | Bin 125460 -> 165287 bytes
|  .../images/figma-s15-duyet-phan-dung.png          | Bin 117339 -> 155920 bytes
|  .../template1/images/figma-thung-rac-co-nhap.png  | Bin 112843 -> 153565 bytes
|  .../template1/images/figma-xac-nhan-bo-nhap.png   | Bin 104134 -> 137803 bytes
|  .../template1/images/figma-xem-lai-nhan-thieu.png | Bin 94228 -> 123895 bytes
|  .../reports/template1/submission/images/ui-01.png | Bin 94557 -> 127060 bytes
|  .../reports/template1/submission/images/ui-02.png | Bin 348270 -> 157992 bytes
|  .../reports/template1/submission/images/ui-07.png | Bin 355699 -> 159810 bytes
|  .../reports/template1/submission/images/ui-14.png | Bin 125460 -> 165287 bytes
|  .../reports/template1/submission/images/ui-15.png | Bin 104049 -> 136593 bytes
|  .../reports/template1/submission/images/ui-16.png | Bin 117339 -> 155920 bytes
|  .../reports/template1/submission/images/ui-17.png | Bin 117006 -> 154799 bytes
|  .../reports/template1/submission/images/ui-20.png | Bin 393869 -> 172194 bytes
|  .../reports/template1/submission/images/ui-33.png | Bin 209746 -> 131670 bytes
|  .../reports/template1/submission/images/ui-41.png | Bin 0 -> 138315 bytes
|  .../reports/template1/submission/images/ui-42.png | Bin 0 -> 150343 bytes
|  .../reports/template1/submission/images/ui-43.png | Bin 0 -> 154782 bytes
|  .../reports/template1/submission/images/ui-44.png | Bin 0 -> 152904 bytes
|  .../reports/template1/submission/images/ui-45.png | Bin 0 -> 158870 bytes
|  .../reports/template1/submission/images/ui-46.png | Bin 0 -> 154255 bytes
|  .../reports/template1/submission/images/ui-47.png | Bin 0 -> 156457 bytes
|  .../reports/template1/submission/images/ui-48.png | Bin 0 -> 141089 bytes
|  .../reports/template1/submission/images/ui-49.png | Bin 0 -> 161392 bytes
|  .../reports/template1/submission/images/ui-50.png | Bin 0 -> 149593 bytes
|  .../reports/template1/submission/images/ui-51.png | Bin 0 -> 162961 bytes
|  .../reports/template1/submission/images/ui-52.png | Bin 0 -> 117873 bytes
|  .../reports/template1/submission/images/ui-53.png | Bin 0 -> 130144 bytes
|  .../reports/template1/submission/images/ui-54.png | Bin 0 -> 165230 bytes
|  .../reports/template1/submission/images/ui-55.png | Bin 0 -> 140796 bytes
|  .../reports/template1/submission/images/ui-56.png | Bin 0 -> 151749 bytes
|  .../reports/template1/submission/images/ui-57.png | Bin 0 -> 165359 bytes
|  .../reports/template1/submission/images/ui-58.png | Bin 0 -> 157136 bytes
|  .../reports/template1/submission/images/ui-59.png | Bin 0 -> 122809 bytes
|  .../reports/template1/submission/images/ui-60.png | Bin 0 -> 128898 bytes
|  .../reports/template1/submission/images/ui-61.png | Bin 0 -> 128898 bytes
|  .../reports/template1/submission/images/ui-62.png | Bin 0 -> 128297 bytes
|  .../reports/template1/submission/images/ui-63.png | Bin 0 -> 170474 bytes
|  .../reports/template1/submission/images/ui-64.png | Bin 0 -> 139444 bytes
|  .../reports/template1/submission/images/ui-65.png | Bin 0 -> 130338 bytes
|  .../reports/template1/submission/images/ui-66.png | Bin 0 -> 163323 bytes
|  .../reports/template1/submission/images/ui-67.png | Bin 0 -> 136792 bytes
|  .../reports/template1/submission/images/ui-68.png | Bin 0 -> 188560 bytes
|  .../reports/template1/submission/images/ui-69.png | Bin 0 -> 137803 bytes
|  .../reports/template1/submission/images/ui-70.png | Bin 0 -> 153565 bytes
|  .../reports/template1/submission/images/ui-71.png | Bin 0 -> 148461 bytes
|  .../reports/template1/submission/images/ui-72.png | Bin 0 -> 143854 bytes
|  .../reports/template1/submission/images/ui-73.png | Bin 0 -> 159913 bytes
|  .../reports/template1/submission/images/ui-74.png | Bin 0 -> 158847 bytes
|  .../reports/template1/submission/images/ui-75.png | Bin 0 -> 141583 bytes
|  .../reports/template1/submission/images/ui-76.png | Bin 0 -> 139528 bytes
|  .../reports/template1/submission/images/ui-77.png | Bin 0 -> 158004 bytes
|  .../reports/template1/submission/images/ui-78.png | Bin 0 -> 174609 bytes
|  .../reports/template1/submission/images/ui-79.png | Bin 0 -> 141602 bytes
|  .../reports/template1/submission/images/ui-80.png | Bin 0 -> 137799 bytes
|  .../reports/template1/submission/images/ui-81.png | Bin 0 -> 159399 bytes
|  .../reports/template1/submission/images/ui-82.png | Bin 0 -> 168440 bytes
|  .../submission/images/use-case-cancellation.svg   |   1 +
|  docs/reports/template1/submission/report.md       | 838 ++++++++++++++++----
|  docs/reports/template1/submission/report.pdf      | Bin 8343523 -> 12394011 bytes
|  99 files changed, 664 insertions(+), 175 deletions(-)
|
* commit 7c1819912d93b8dabeba5516537ea7e6f0c3fedb
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Fri Nov 13 08:53:00 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: finalize template1 report and AI usage submission
|
|  .../template1/submission/ai_usage_report.md       | 298 ++++++++++
|  .../template1/submission/ai_usage_report.pdf      | Bin 0 -> 400243 bytes
|  docs/ai_logs/template1/submission/images/.gitkeep |   0
|  .../submission/images/NguyenPhuocKhang/1.png      | Bin 0 -> 108498 bytes
|  .../submission/images/NguyenPhuocKhang/2.png      | Bin 0 -> 123465 bytes
|  .../submission/images/NguyenPhuocKhang/3.png      | Bin 0 -> 106074 bytes
|  .../submission/images/NguyenPhuocKhang/4.png      | Bin 0 -> 129775 bytes
|  .../submission/images/NguyenQuocHuy/1.png         | Bin 0 -> 352522 bytes
|  .../submission/images/NguyenQuocHuy/2.png         | Bin 0 -> 154230 bytes
|  .../submission/images/NguyenQuocHuy/3.png         | Bin 0 -> 249689 bytes
|  .../submission/images/NguyenQuocHuy/4.png         | Bin 0 -> 144978 bytes
|  .../images/NguyenQuocHuy/chat_history.md          | 623 ++++++++++++++++++++
|  docs/reports/template1/submission/report.md       |  26 +-
|  docs/reports/template1/submission/report.pdf      | Bin 0 -> 8343523 bytes
|  14 files changed, 930 insertions(+), 17 deletions(-)
|
* commit 7f2ad474d6a4aa064ffbe3a0fc39294f995c035b
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Fri Nov 13 07:46:43 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: add template1 submission report and images
|
|  .../template1/submission/images/context.png       |  Bin 0 -> 231662 bytes
|  .../template1/submission/images/uc_group.png      |  Bin 0 -> 174737 bytes
|  .../template1/submission/images/uc_overall.png    |  Bin 0 -> 393519 bytes
|  .../template1/submission/images/uc_payment.png    |  Bin 0 -> 339092 bytes
|  .../template1/submission/images/uc_personal.png   |  Bin 0 -> 210806 bytes
|  .../reports/template1/submission/images/ui-01.png |  Bin 0 -> 94557 bytes
|  .../reports/template1/submission/images/ui-02.png |  Bin 0 -> 348270 bytes
|  .../reports/template1/submission/images/ui-03.png |  Bin 0 -> 90949 bytes
|  .../reports/template1/submission/images/ui-04.png |  Bin 0 -> 174954 bytes
|  .../reports/template1/submission/images/ui-05.png |  Bin 0 -> 380866 bytes
|  .../reports/template1/submission/images/ui-06.png |  Bin 0 -> 292753 bytes
|  .../reports/template1/submission/images/ui-07.png |  Bin 0 -> 355699 bytes
|  .../reports/template1/submission/images/ui-08.png |  Bin 0 -> 355567 bytes
|  .../reports/template1/submission/images/ui-09.png |  Bin 0 -> 150765 bytes
|  .../reports/template1/submission/images/ui-10.png |  Bin 0 -> 111790 bytes
|  .../reports/template1/submission/images/ui-11.png |  Bin 0 -> 120103 bytes
|  .../reports/template1/submission/images/ui-12.png |  Bin 0 -> 129460 bytes
|  .../reports/template1/submission/images/ui-13.png |  Bin 0 -> 123760 bytes
|  .../reports/template1/submission/images/ui-14.png |  Bin 0 -> 125460 bytes
|  .../reports/template1/submission/images/ui-15.png |  Bin 0 -> 104049 bytes
|  .../reports/template1/submission/images/ui-16.png |  Bin 0 -> 117339 bytes
|  .../reports/template1/submission/images/ui-17.png |  Bin 0 -> 117006 bytes
|  .../reports/template1/submission/images/ui-18.png |  Bin 0 -> 336242 bytes
|  .../reports/template1/submission/images/ui-19.png |  Bin 0 -> 282085 bytes
|  .../reports/template1/submission/images/ui-20.png |  Bin 0 -> 393869 bytes
|  .../reports/template1/submission/images/ui-21.png |  Bin 0 -> 263258 bytes
|  .../reports/template1/submission/images/ui-22.png |  Bin 0 -> 360319 bytes
|  .../reports/template1/submission/images/ui-23.png |  Bin 0 -> 323724 bytes
|  .../reports/template1/submission/images/ui-24.png |  Bin 0 -> 119280 bytes
|  .../reports/template1/submission/images/ui-25.png |  Bin 0 -> 284840 bytes
|  .../reports/template1/submission/images/ui-26.png |  Bin 0 -> 300947 bytes
|  .../reports/template1/submission/images/ui-27.png |  Bin 0 -> 241483 bytes
|  .../reports/template1/submission/images/ui-28.png |  Bin 0 -> 291218 bytes
|  .../reports/template1/submission/images/ui-29.png |  Bin 0 -> 274003 bytes
|  .../reports/template1/submission/images/ui-30.png |  Bin 0 -> 215988 bytes
|  .../reports/template1/submission/images/ui-31.png |  Bin 0 -> 264934 bytes
|  .../reports/template1/submission/images/ui-32.png |  Bin 0 -> 338974 bytes
|  .../reports/template1/submission/images/ui-33.png |  Bin 0 -> 209746 bytes
|  .../reports/template1/submission/images/ui-34.png |  Bin 0 -> 94130 bytes
|  .../reports/template1/submission/images/ui-35.png |  Bin 0 -> 235574 bytes
|  .../reports/template1/submission/images/ui-36.png |  Bin 0 -> 354917 bytes
|  .../reports/template1/submission/images/ui-37.png |  Bin 0 -> 113055 bytes
|  .../reports/template1/submission/images/ui-38.png |  Bin 0 -> 221471 bytes
|  .../reports/template1/submission/images/ui-39.png |  Bin 0 -> 355665 bytes
|  .../reports/template1/submission/images/ui-40.png |  Bin 0 -> 102595 bytes
|  docs/reports/template1/submission/report.md       | 1429 +++++++++++++++++++
|  46 files changed, 1429 insertions(+)
|
* commit ddc7c3a97e94f0757fdebe8853065f73eb6400c2
| Author: Võ Đình Trường <tvo56140@gmail.com>
| Date:   Thu Nov 12 22:18:27 2026 +0700
|
|     [Vo Dinh Truong - 24120234] docs: add report and ai_logs for template1
|
|  docs/ai_logs/template1/draft/VoDinhTruong_ai.md   |  26 +
|  .../template1/draft/VoDinhTruong_report.md        | 869 ++++++++++++++++++++
|  .../images/VoDinhTruong/figma-ban-nhap-da-bo.png  | Bin 0 -> 110717 bytes
|  .../images/VoDinhTruong/figma-ban-nhap-mo-lai.png | Bin 0 -> 142802 bytes
|  .../VoDinhTruong/figma-binh-cho-xac-nhan.png      | Bin 0 -> 99662 bytes
|  .../images/VoDinhTruong/figma-cai-dat.png         | Bin 0 -> 95732 bytes
|  .../images/VoDinhTruong/figma-con-khoan-mo.png    | Bin 0 -> 108290 bytes
|  .../images/VoDinhTruong/figma-da-bo-nhap.png      | Bin 0 -> 106331 bytes
|  .../images/VoDinhTruong/figma-da-duyet-binh.png   | Bin 0 -> 117006 bytes
|  .../VoDinhTruong/figma-da-gui-phan-dung.png       | Bin 0 -> 104049 bytes
|  .../VoDinhTruong/figma-dat-mat-khau-moi.png       | Bin 0 -> 104436 bytes
|  .../VoDinhTruong/figma-doi-mat-khau-xong.png      | Bin 0 -> 93153 bytes
|  .../images/VoDinhTruong/figma-email-sai.png       | Bin 0 -> 90949 bytes
|  .../images/VoDinhTruong/figma-hoan-tien.png       | Bin 0 -> 120383 bytes
|  .../images/VoDinhTruong/figma-ma-dat-lai.png      | Bin 0 -> 104090 bytes
|  .../images/VoDinhTruong/figma-nhan-thieu.png      | Bin 0 -> 95048 bytes
|  .../images/VoDinhTruong/figma-ocr-gan-nguoi.png   | Bin 0 -> 120103 bytes
|  .../images/VoDinhTruong/figma-ocr-xem-lai.png     | Bin 0 -> 123760 bytes
|  .../VoDinhTruong/figma-phan-can-chuyen-lai.png    | Bin 0 -> 120635 bytes
|  .../images/VoDinhTruong/figma-quen-mat-khau.png   | Bin 0 -> 100579 bytes
|  .../images/VoDinhTruong/figma-s01-dang-nhap.png   | Bin 0 -> 94557 bytes
|  .../images/VoDinhTruong/figma-s05-trang-chu.png   | Bin 0 -> 174954 bytes
|  .../images/VoDinhTruong/figma-s06-hoa-don.png     | Bin 0 -> 106691 bytes
|  .../images/VoDinhTruong/figma-s07-chi-tiet.png    | Bin 0 -> 134213 bytes
|  .../images/VoDinhTruong/figma-s11-ra-soat-ocr.png | Bin 0 -> 150765 bytes
|  .../images/VoDinhTruong/figma-s12-chia-mon.png    | Bin 0 -> 129460 bytes
|  .../images/VoDinhTruong/figma-s13-xem-lai.png     | Bin 0 -> 117791 bytes
|  .../images/VoDinhTruong/figma-s14-chon-mon.png    | Bin 0 -> 125460 bytes
|  .../VoDinhTruong/figma-s15-duyet-phan-dung.png    | Bin 0 -> 117339 bytes
|  .../images/VoDinhTruong/figma-s17-nha-chung.png   | Bin 0 -> 92148 bytes
|  .../images/VoDinhTruong/figma-s21-phuong-an.png   | Bin 0 -> 119280 bytes
|  .../VoDinhTruong/figma-s23-xac-nhan-nhan.png      | Bin 0 -> 94130 bytes
|  .../images/VoDinhTruong/figma-s25-lich-su-mua.png | Bin 0 -> 113055 bytes
|  .../images/VoDinhTruong/figma-s27-thong-bao.png   | Bin 0 -> 102595 bytes
|  .../images/VoDinhTruong/figma-s28-ca-nhan.png     | Bin 0 -> 106127 bytes
|  .../images/VoDinhTruong/figma-sua-dong-nuoc.png   | Bin 0 -> 111790 bytes
|  .../VoDinhTruong/figma-thung-rac-co-nhap.png      | Bin 0 -> 112843 bytes
|  .../images/VoDinhTruong/figma-thung-rac.png       | Bin 0 -> 104764 bytes
|  .../VoDinhTruong/figma-xac-nhan-bo-nhap.png       | Bin 0 -> 104134 bytes
|  .../VoDinhTruong/figma-xem-lai-nhan-thieu.png     | Bin 0 -> 94228 bytes
|  .../images/VoDinhTruong/use-case-cong-no.svg      |   1 +
|  .../images/VoDinhTruong/use-case-hoa-don.svg      |   1 +
|  .../images/VoDinhTruong/use-case-tai-khoan.svg    |   1 +
|  43 files changed, 898 insertions(+)
|
*   commit f996392b851d7258192df623366533fb5b828800
|\  Merge: a5ff715 809a131
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Nov 12 14:38:58 2026 +0700
| |
| |     Merge origin/main into main
| |
| * commit 809a131d381a152e76b12e42718d78f500cd4792
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Thu Nov 12 10:01:21 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] misc: move NguyenQuocHuy_ai.md out into draft/
| |
| |  .../draft/{NguyenQuocHuy => }/NguyenQuocHuy_ai.md          | 10 +++++-----
| |  1 file changed, 5 insertions(+), 5 deletions(-)
| |
| * commit 3ab9847d4c0e17cae8234b10dd18c1e7e703e0a5
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Thu Nov 12 00:35:49 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: add template1 AI usage log and evidence
| |
| |  .../template1/draft/NguyenPhuocKhang_ai.md       |  34 +++++++++++++++++++
| |  .../template1/evidence/NguyenPhuocKhang/1.png    | Bin 0 -> 108498 bytes
| |  .../template1/evidence/NguyenPhuocKhang/2.png    | Bin 0 -> 123465 bytes
| |  .../template1/evidence/NguyenPhuocKhang/3.png    | Bin 0 -> 106074 bytes
| |  .../template1/evidence/NguyenPhuocKhang/4.png    | Bin 0 -> 129775 bytes
| |  5 files changed, 34 insertions(+)
| |
| * commit 1edf39b85ad1f25a0e0a2b1b4766856346e9095c
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Wed Nov 11 23:43:55 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: add template1 draft and assets
| |
| |  .../template1/draft/NguyenPhuocKhang_report.md   | 2203 ++++++++++++++++++
| |  .../NguyenPhuocKhang/figma-ban-nhap-da-bo.png    |  Bin 0 -> 110717 bytes
| |  .../NguyenPhuocKhang/figma-ban-nhap-mo-lai.png   |  Bin 0 -> 142802 bytes
| |  .../NguyenPhuocKhang/figma-binh-cho-xac-nhan.png |  Bin 0 -> 99662 bytes
| |  .../images/NguyenPhuocKhang/figma-cai-dat.png    |  Bin 0 -> 95732 bytes
| |  .../NguyenPhuocKhang/figma-con-khoan-mo.png      |  Bin 0 -> 108290 bytes
| |  .../images/NguyenPhuocKhang/figma-da-bo-nhap.png |  Bin 0 -> 106331 bytes
| |  .../NguyenPhuocKhang/figma-da-duyet-binh.png     |  Bin 0 -> 117006 bytes
| |  .../NguyenPhuocKhang/figma-da-gui-phan-dung.png  |  Bin 0 -> 104049 bytes
| |  .../NguyenPhuocKhang/figma-dat-mat-khau-moi.png  |  Bin 0 -> 104436 bytes
| |  .../NguyenPhuocKhang/figma-doi-mat-khau-xong.png |  Bin 0 -> 93153 bytes
| |  .../images/NguyenPhuocKhang/figma-email-sai.png  |  Bin 0 -> 90949 bytes
| |  .../images/NguyenPhuocKhang/figma-hoan-tien.png  |  Bin 0 -> 120383 bytes
| |  .../images/NguyenPhuocKhang/figma-ma-dat-lai.png |  Bin 0 -> 104090 bytes
| |  .../images/NguyenPhuocKhang/figma-nhan-thieu.png |  Bin 0 -> 95048 bytes
| |  .../NguyenPhuocKhang/figma-ocr-gan-nguoi.png     |  Bin 0 -> 120103 bytes
| |  .../NguyenPhuocKhang/figma-ocr-xem-lai.png       |  Bin 0 -> 123760 bytes
| |  .../figma-phan-can-chuyen-lai.png                |  Bin 0 -> 120635 bytes
| |  .../NguyenPhuocKhang/figma-quen-mat-khau.png     |  Bin 0 -> 100579 bytes
| |  .../NguyenPhuocKhang/figma-s01-dang-nhap.png     |  Bin 0 -> 94557 bytes
| |  .../NguyenPhuocKhang/figma-s05-trang-chu.png     |  Bin 0 -> 174954 bytes
| |  .../NguyenPhuocKhang/figma-s06-hoa-don.png       |  Bin 0 -> 106691 bytes
| |  .../NguyenPhuocKhang/figma-s07-chi-tiet.png      |  Bin 0 -> 134213 bytes
| |  .../NguyenPhuocKhang/figma-s11-ra-soat-ocr.png   |  Bin 0 -> 150765 bytes
| |  .../NguyenPhuocKhang/figma-s12-chia-mon.png      |  Bin 0 -> 129460 bytes
| |  .../NguyenPhuocKhang/figma-s13-xem-lai.png       |  Bin 0 -> 117791 bytes
| |  .../NguyenPhuocKhang/figma-s14-chon-mon.png      |  Bin 0 -> 125460 bytes
| |  .../figma-s15-duyet-phan-dung.png                |  Bin 0 -> 117339 bytes
| |  .../NguyenPhuocKhang/figma-s17-nha-chung.png     |  Bin 0 -> 92148 bytes
| |  .../NguyenPhuocKhang/figma-s21-phuong-an.png     |  Bin 0 -> 119280 bytes
| |  .../NguyenPhuocKhang/figma-s23-xac-nhan-nhan.png |  Bin 0 -> 94130 bytes
| |  .../NguyenPhuocKhang/figma-s25-lich-su-mua.png   |  Bin 0 -> 113055 bytes
| |  .../NguyenPhuocKhang/figma-s27-thong-bao.png     |  Bin 0 -> 102595 bytes
| |  .../NguyenPhuocKhang/figma-s28-ca-nhan.png       |  Bin 0 -> 106127 bytes
| |  .../NguyenPhuocKhang/figma-sua-dong-nuoc.png     |  Bin 0 -> 111790 bytes
| |  .../NguyenPhuocKhang/figma-thung-rac-co-nhap.png |  Bin 0 -> 112843 bytes
| |  .../images/NguyenPhuocKhang/figma-thung-rac.png  |  Bin 0 -> 104764 bytes
| |  .../NguyenPhuocKhang/figma-xac-nhan-bo-nhap.png  |  Bin 0 -> 104134 bytes
| |  .../figma-xem-lai-nhan-thieu.png                 |  Bin 0 -> 94228 bytes
| |  .../images/NguyenPhuocKhang/v1-context.mmd       |    5 +
| |  .../images/NguyenPhuocKhang/v1-context.png       |  Bin 0 -> 63491 bytes
| |  .../images/NguyenPhuocKhang/v1-context.svg       |   26 +
| |  .../images/NguyenPhuocKhang/v1-uc_group.png      |  Bin 0 -> 74442 bytes
| |  .../images/NguyenPhuocKhang/v1-uc_group.puml     |   22 +
| |  .../images/NguyenPhuocKhang/v1-uc_group.svg      |   44 +
| |  .../images/NguyenPhuocKhang/v1-uc_identity.png   |  Bin 0 -> 53996 bytes
| |  .../images/NguyenPhuocKhang/v1-uc_identity.puml  |   18 +
| |  .../images/NguyenPhuocKhang/v1-uc_identity.svg   |   32 +
| |  .../images/NguyenPhuocKhang/v1-uc_invoice.png    |  Bin 0 -> 110224 bytes
| |  .../images/NguyenPhuocKhang/v1-uc_invoice.puml   |   29 +
| |  .../images/NguyenPhuocKhang/v1-uc_invoice.svg    |   55 +
| |  .../images/NguyenPhuocKhang/v1-uc_overall.png    |  Bin 0 -> 166933 bytes
| |  .../images/NguyenPhuocKhang/v1-uc_overall.puml   |   64 +
| |  .../images/NguyenPhuocKhang/v1-uc_overall.svg    |  122 +
| |  .../images/NguyenPhuocKhang/v1-uc_settlement.png |  Bin 0 -> 96590 bytes
| |  .../NguyenPhuocKhang/v1-uc_settlement.puml       |   30 +
| |  .../images/NguyenPhuocKhang/v1-uc_settlement.svg |   64 +
| |  .../NguyenPhuocKhang/v2-use-case-cong-no.png     |  Bin 0 -> 126335 bytes
| |  .../NguyenPhuocKhang/v2-use-case-cong-no.svg     |    2 +
| |  .../NguyenPhuocKhang/v2-use-case-hoa-don.png     |  Bin 0 -> 303341 bytes
| |  .../NguyenPhuocKhang/v2-use-case-hoa-don.svg     |    2 +
| |  .../NguyenPhuocKhang/v2-use-case-tai-khoan.png   |  Bin 0 -> 302058 bytes
| |  .../NguyenPhuocKhang/v2-use-case-tai-khoan.svg   |    2 +
| |  63 files changed, 2720 insertions(+)
| |
| * commit 1bb0ca8bab89f34d450b08213c2fae20174ac8c7
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 11 10:14:23 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: add template1 draft
| |
| |  .../template1/draft/NguyenQuocHuy_report.md      | 836 +++++++++++++++++++
| |  docs/reports/template1/images/nqh_boi-canh.svg   |  28 +
| |  docs/reports/template1/images/nqh_trang-thai.svg |  45 +
| |  .../template1/images/nqh_uc-cong-no-tat-toan.svg |  50 ++
| |  .../template1/images/nqh_uc-hoa-don-tra-cuu.svg  |  50 ++
| |  .../template1/images/nqh_uc-khach-tai-khoan.svg  |  27 +
| |  .../template1/images/nqh_uc-nhom-thu-huong.svg   |  37 +
| |  .../template1/images/nqh_vi-du-bu-tru.svg        |  32 +
| |  8 files changed, 1105 insertions(+)
| |
| * commit ddebfcc4432a91bb151bb3fd8c22998305b99375
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 11 10:03:37 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: add ai_logs for template1
| |
| |  .../draft/NguyenQuocHuy/NguyenQuocHuy_ai.md      |  29 +
| |  .../template1/evidence/NguyenQuocHuy/1.png       | Bin 0 -> 352522 bytes
| |  .../template1/evidence/NguyenQuocHuy/2.png       | Bin 0 -> 154230 bytes
| |  .../template1/evidence/NguyenQuocHuy/3.png       | Bin 0 -> 249689 bytes
| |  .../template1/evidence/NguyenQuocHuy/4.png       | Bin 0 -> 144978 bytes
| |  .../evidence/NguyenQuocHuy/chat_history.md       | 623 +++++++++++++++++++
| |  6 files changed, 652 insertions(+)
| |
* | commit a5ff715466ae9da2dfd74121fa217b4271f2e49f
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Thu Nov 12 14:34:21 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: add template1 personal ai log
| |
| |  .../template1/draft/NguyenLeMinhQuan_ai.md       | 22 ++++++++++++++++++++
| |  1 file changed, 22 insertions(+)
| |
* | commit 05ddcceef0e9cebf08517847e2c14937e0426e7c
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 11 10:36:52 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: fix NguyenQuocHuy_report.md
| |
| |  docs/reports/template1/draft/NguyenQuocHuy_report.md | 6 +++---
| |  1 file changed, 3 insertions(+), 3 deletions(-)
| |
* | commit bd3ead8d5420f9505074e55a2dc811a768070d17
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 11 10:23:39 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: fix invalid references in NguyenQuocHuy_ai.md
| |
| |  .../template1/draft/NguyenQuocHuy/NguyenQuocHuy_ai.md      | 10 +++++-----
| |  1 file changed, 5 insertions(+), 5 deletions(-)
| |
* | commit 42478d77f9fa8422203dcb1c290717e797d02923
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 11 10:14:23 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: add template1 draft
| |
| |  .../template1/draft/NguyenQuocHuy_report.md      | 836 +++++++++++++++++++
| |  docs/reports/template1/images/nqh_boi-canh.svg   |  28 +
| |  docs/reports/template1/images/nqh_trang-thai.svg |  45 +
| |  .../template1/images/nqh_uc-cong-no-tat-toan.svg |  50 ++
| |  .../template1/images/nqh_uc-hoa-don-tra-cuu.svg  |  50 ++
| |  .../template1/images/nqh_uc-khach-tai-khoan.svg  |  27 +
| |  .../template1/images/nqh_uc-nhom-thu-huong.svg   |  37 +
| |  .../template1/images/nqh_vi-du-bu-tru.svg        |  32 +
| |  8 files changed, 1105 insertions(+)
| |
* | commit 68e1e79a84fe9edf90ca996fbc486f7107840ba0
|/  Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
|   Date:   Wed Nov 11 10:03:37 2026 +0700
|
|       [Nguyen Quoc Huy - 24120063] docs: add ai_logs for template1
|
|    .../draft/NguyenQuocHuy/NguyenQuocHuy_ai.md      |  29 +
|    .../template1/evidence/NguyenQuocHuy/1.png       | Bin 0 -> 352522 bytes
|    .../template1/evidence/NguyenQuocHuy/2.png       | Bin 0 -> 154230 bytes
|    .../template1/evidence/NguyenQuocHuy/3.png       | Bin 0 -> 249689 bytes
|    .../template1/evidence/NguyenQuocHuy/4.png       | Bin 0 -> 144978 bytes
|    .../evidence/NguyenQuocHuy/chat_history.md       | 623 +++++++++++++++++++
|    6 files changed, 652 insertions(+)
|
| * commit 9690547fc6b23763fdce7aa1eaf7f5b85f2f71d9
|/  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
|   Date:   Tue Nov 10 22:10:20 2026 +0700
|
|       docs: add ExMa Figma export pack (20 PNG at 2x, keep main files)
|
|    .../BankQR/Bank-AppHandoff-111-2533.png            | Bin 0 -> 338974 bytes
|    .../BankQR/Bank-Methods-111-2204.png               | Bin 0 -> 341959 bytes
|    .../BankQR/Bank-QRPreview-111-2244.png             | Bin 0 -> 335951 bytes
|    .../BankQR/Bank-QRSetup-111-2231.png               | Bin 0 -> 317583 bytes
|    .../BankQR/Bank-ReceiveAccount-102-8898.png        | Bin 0 -> 345992 bytes
|    .../BankQR/Bank-TransferQR-111-2398.png            | Bin 0 -> 318127 bytes
|    .../ExtraStates/X01-EditItem-102-6321.png          | Bin 0 -> 355699 bytes
|    .../ExtraStates/X02-UnreadableImage-217-7831.png   | Bin 0 -> 323483 bytes
|    .../ExtraStates/X03-SwitchGroup-222-7961.png       | Bin 0 -> 381266 bytes
|    .../ExtraStates/X04-BalanceChanged-269-12242.png   | Bin 0 -> 284381 bytes
|    .../MissingScreens/S03-Register-102-6041.png       | Bin 0 -> 348270 bytes
|    .../MissingScreens/S08-CreateBill-102-6287.png     | Bin 0 -> 380866 bytes
|    .../MissingScreens/S10-ScanBill-102-6357.png       | Bin 0 -> 355567 bytes
|    .../MissingScreens/S16-Groups-102-6609.png         | Bin 0 -> 336242 bytes
|    .../MissingScreens/S18-Members-102-6702.png        | Bin 0 -> 393869 bytes
|    .../MissingScreens/S19-Receivables-102-6740.png    | Bin 0 -> 360319 bytes
|    .../S20-SettlementSources-102-6782.png             | Bin 0 -> 323724 bytes
|    .../S22-SettlementBatch-102-6866.png               | Bin 0 -> 284840 bytes
|    .../MissingScreens/S24-Search-102-6906.png         | Bin 0 -> 354917 bytes
|    .../MissingScreens/S26-Statistics-102-6963.png     | Bin 0 -> 355665 bytes
|    figma_exports_20261110/README.txt                  |   1 +
|    21 files changed, 1 insertion(+)
|
* commit 8aeb2aa584c23613bae5b024dee95aa4d9c9d365
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Tue Nov 10 13:25:26 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: add ExMa requirements report
|
|  .../template1/draft/NguyenLeMinhQuan_report.md    | 1082 +++++++++++++++++++
|  .../template1/images/figma-ban-nhap-da-bo.png     |  Bin 0 -> 110717 bytes
|  .../template1/images/figma-ban-nhap-mo-lai.png    |  Bin 0 -> 142802 bytes
|  .../template1/images/figma-binh-cho-xac-nhan.png  |  Bin 0 -> 99662 bytes
|  docs/reports/template1/images/figma-cai-dat.png   |  Bin 0 -> 95732 bytes
|  .../template1/images/figma-con-khoan-mo.png       |  Bin 0 -> 108290 bytes
|  .../reports/template1/images/figma-da-bo-nhap.png |  Bin 0 -> 106331 bytes
|  .../template1/images/figma-da-duyet-binh.png      |  Bin 0 -> 117006 bytes
|  .../template1/images/figma-da-gui-phan-dung.png   |  Bin 0 -> 104049 bytes
|  .../template1/images/figma-dat-mat-khau-moi.png   |  Bin 0 -> 104436 bytes
|  .../template1/images/figma-doi-mat-khau-xong.png  |  Bin 0 -> 93153 bytes
|  docs/reports/template1/images/figma-email-sai.png |  Bin 0 -> 90949 bytes
|  docs/reports/template1/images/figma-hoan-tien.png |  Bin 0 -> 120383 bytes
|  .../reports/template1/images/figma-ma-dat-lai.png |  Bin 0 -> 104090 bytes
|  .../reports/template1/images/figma-nhan-thieu.png |  Bin 0 -> 95048 bytes
|  .../template1/images/figma-ocr-gan-nguoi.png      |  Bin 0 -> 120103 bytes
|  .../template1/images/figma-ocr-xem-lai.png        |  Bin 0 -> 123760 bytes
|  .../images/figma-phan-can-chuyen-lai.png          |  Bin 0 -> 120635 bytes
|  .../template1/images/figma-quen-mat-khau.png      |  Bin 0 -> 100579 bytes
|  .../template1/images/figma-s01-dang-nhap.png      |  Bin 0 -> 94557 bytes
|  .../template1/images/figma-s05-trang-chu.png      |  Bin 0 -> 174954 bytes
|  .../template1/images/figma-s06-hoa-don.png        |  Bin 0 -> 106691 bytes
|  .../template1/images/figma-s07-chi-tiet.png       |  Bin 0 -> 134213 bytes
|  .../template1/images/figma-s11-ra-soat-ocr.png    |  Bin 0 -> 150765 bytes
|  .../template1/images/figma-s12-chia-mon.png       |  Bin 0 -> 129460 bytes
|  .../template1/images/figma-s13-xem-lai.png        |  Bin 0 -> 117791 bytes
|  .../template1/images/figma-s14-chon-mon.png       |  Bin 0 -> 125460 bytes
|  .../images/figma-s15-duyet-phan-dung.png          |  Bin 0 -> 117339 bytes
|  .../template1/images/figma-s17-nha-chung.png      |  Bin 0 -> 92148 bytes
|  .../template1/images/figma-s21-phuong-an.png      |  Bin 0 -> 119280 bytes
|  .../template1/images/figma-s23-xac-nhan-nhan.png  |  Bin 0 -> 94130 bytes
|  .../template1/images/figma-s25-lich-su-mua.png    |  Bin 0 -> 113055 bytes
|  .../template1/images/figma-s27-thong-bao.png      |  Bin 0 -> 102595 bytes
|  .../template1/images/figma-s28-ca-nhan.png        |  Bin 0 -> 106127 bytes
|  .../template1/images/figma-sua-dong-nuoc.png      |  Bin 0 -> 111790 bytes
|  .../template1/images/figma-thung-rac-co-nhap.png  |  Bin 0 -> 112843 bytes
|  docs/reports/template1/images/figma-thung-rac.png |  Bin 0 -> 104764 bytes
|  .../template1/images/figma-xac-nhan-bo-nhap.png   |  Bin 0 -> 104134 bytes
|  .../template1/images/figma-xem-lai-nhan-thieu.png |  Bin 0 -> 94228 bytes
|  .../reports/template1/images/use-case-cong-no.svg |    1 +
|  .../reports/template1/images/use-case-hoa-don.svg |    1 +
|  .../template1/images/use-case-tai-khoan.svg       |    1 +
|  42 files changed, 1085 insertions(+)
|
* commit 9a9c3cb4efe73057edf9710fe8ffcb2ea38086d0
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Tue Nov 10 09:34:28 2026 +0700
|
|     docs: initialize template1 AI usage and reports
|
|  docs/ai_logs/template1/draft/.gitkeep      | 0
|  docs/ai_logs/template1/evidence/.gitkeep   | 0
|  docs/ai_logs/template1/submission/.gitkeep | 0
|  docs/reports/template1/draft/.gitkeep      | 0
|  docs/reports/template1/submission/.gitkeep | 0
|  5 files changed, 0 insertions(+), 0 deletions(-)
|
*   commit 51a077898304e75e2b7dec6a4e19751bc7c17ac5
|\  Merge: eedd1e5 333d7bf
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 16:10:49 2026 +0700
| |
| |     Merge pull request #2 from Kh4nq/feature/24120219-docs-renderer
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: finalize Git commit history and submission PDF
| |
| * commit 333d7bfdca5d903753bbac86ce209cd44329b873
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 15:32:43 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: finalize Git history and render submission PDF
| |
| |  .../template0/submission/commit-history.md       | 238 ++++++++++---------
| |  .../template0/submission/commit-history.pdf      | Bin 0 -> 269181 bytes
| |  2 files changed, 129 insertions(+), 109 deletions(-)
| |
| * commit ede3e125bff72bcd3bb75ab477bb5b4b1a73dded
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 15:21:07 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: add Git commit history snapshot
| |
| |  .../template0/submission/commit-history.md       | 325 +++++++++++++++++++
| |  1 file changed, 325 insertions(+)
| |
* | commit eedd1e5bd33b9e82c78e087ed45a14533fa293a7
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 14:59:35 2026 +0700
| |
| |     Update the diagram in project_proposal_report.md
| |
| |  docs/reports/template0/submission/project_proposal_report.md | 2 +-
| |  1 file changed, 1 insertion(+), 1 deletion(-)
| |
* | commit ba30fd154ad63d05127ab76648704fe15e25b884
| | Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 14:21:15 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: summarize draft into 1 final md file and convert to pdf
| |
| |  .../submission/project_proposal_report.md        | 312 +++++++++++++++++++
| |  .../submission/project_proposal_report.pdf       | Bin 0 -> 406662 bytes
| |  2 files changed, 312 insertions(+)
| |
* | commit 50e6968b4fe9fac25847d9b856ef67d5d474fa22
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 10:54:37 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: standardize AI usage report
| |
| |  .../template0/submission/ai_usage_report.md      | 332 ++++++++++++++-----
| |  .../template0/submission/ai_usage_report.pdf     | Bin 339568 -> 436162 bytes
| |  2 files changed, 240 insertions(+), 92 deletions(-)
| |
* | commit 2a9ab379a2b31b7c20f59edffe89376b41d42800
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 10:44:04 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] chore(docs): remove legacy AI report stylesheet
| |
| |  docs/ai_logs/template0/styles/exma-report.css | 93 -----------------------
| |  1 file changed, 93 deletions(-)
| |
* | commit 442fa2ba84930246041a353d4772f2f440f23ca3
|\| Merge: b7f11f6 2831c99
| | Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 10:43:55 2026 +0700
| |
| |     Merge pull request #1 from Kh4nq/feature/24120219-docs-renderer
| |
| |     feat(docs): add shared Markdown to PDF renderer
| |
| * commit 2831c993ea03d7023d99644c80d3c4f97b1292cb
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 02:28:11 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: clarify Windows renderer usage
| |
| |  README.md            |  5 ++++-
| |  docs/rendering.md    | 51 +++++++++++++++++++++++++++++++++++++++---------
| |  tools/docs/setup.ps1 |  2 +-
| |  3 files changed, 47 insertions(+), 11 deletions(-)
| |
| * commit a1c4e2243cefda400be4d02e6d39807698fe5dd4
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 02:20:35 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] feat: add shared Markdown to PDF renderer
| |
| |  .gitignore                          |   5 +
| |  README.md                           |  12 ++
| |  docs/rendering.md                   |  91 ++++++++++++
| |  render-docs.ps1                     |   3 +
| |  tools/docs/examples/flow.svg        |   6 +
| |  tools/docs/examples/requirements.md |  46 +++++++
| |  tools/docs/render.py                | 236 ++++++++++++++++++++++++++++++++
| |  tools/docs/requirements.txt         |   4 +
| |  tools/docs/setup.ps1                |  13 ++
| |  tools/docs/style.yaml               |  15 ++
| |  tools/docs/tests/test_render.py     |  83 +++++++++++
| |  tools/docs/theme.css                |  52 +++++++
| |  12 files changed, 566 insertions(+)
| |
| * commit 9bf5229c8c54e9f150e203bc84a58baaf6181773
| | Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| | Date:   Fri Oct 30 22:49:47 2026 +0700
| |
| |     chore: update root gitignore for docker and local db
| |
| |  .gitignore | 7 ++++++-
| |  1 file changed, 6 insertions(+), 1 deletion(-)
| |
* | commit b7f11f6e9fe5e00cc358d0197a98b58d2b8d9598
|/  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
|   Date:   Sat Oct 31 00:21:24 2026 +0700
|
|       [Nguyen Phuoc Khang - 24120189] docs: add AI report render stylesheet
|
|    docs/ai_logs/template0/styles/exma-report.css    |  93 ++++++++++
|    .../template0/submission/ai_usage_report.md      | 171 +++++++++++++++++++
|    .../template0/submission/ai_usage_report.pdf     | Bin 0 -> 339568 bytes
|    3 files changed, 264 insertions(+)
|
* commit 01f1eb4b9515aa3fb307c07195e31fb8bda61f16
| Author: Võ Đình Trường <tvo56140@gmail.com>
| Date:   Fri Oct 30 21:40:06 2026 +0700
|
|     [Vo Dinh Truong - 24120234] docs: add AI logs
|
|  docs/ai_logs/template0/draft/VoDinhTruong_ai.md   |  10 +-
|  .../ai_logs/template0/evidence/VoDinhTruong/1.png | Bin 0 -> 186551 bytes
|  .../ai_logs/template0/evidence/VoDinhTruong/2.png | Bin 0 -> 206417 bytes
|  .../ai_logs/template0/evidence/VoDinhTruong/3.png | Bin 0 -> 139230 bytes
|  .../template0/draft/VoDinhTruong_report.md        | 242 +++++++++++++++++++-
|  5 files changed, 239 insertions(+), 13 deletions(-)
|
* commit 9f58d85c8ca5a10be503bd3458eff6b131ca5618
| Author: Võ Đình Trường <tvo56140@gmail.com>
| Date:   Fri Oct 30 14:57:55 2026 +0700
|
|     [Vo Dinh Truong - 24120234] feat: init FastAPI backend, Docker setup, and PostgreSQL schema
|
|  project/Dockerfile         |  6 ++++++
|  project/app/__init__.py    |  0
|  project/app/database.py    | 10 ++++++++++
|  project/app/main.py        | 11 +++++++++++
|  project/app/models.py      |  9 +++++++++
|  project/docker-compose.yml | 19 +++++++++++++++++++
|  project/requirments.txt    |  4 ++++
|  7 files changed, 59 insertions(+)
|
* commit 0219b72169fa84a0c420f9e2abe0b61a82ad54d7
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Fri Oct 30 01:21:23 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: refine personal AI usage report
|
|  .../template0/draft/NguyenPhuocKhang_ai.md        | 24 +++++++++------------
|  1 file changed, 10 insertions(+), 14 deletions(-)
|
* commit e714ee1cd8e995ae1649f881ddda0cd5f6f7535a
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Fri Oct 30 01:12:32 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: add personal AI usage report and evidence
|
|  .../template0/draft/NguyenPhuocKhang_ai.md        |  31 +-
|  .../NguyenPhuocKhang/01_brainstorm_problem.png    | Bin 0 -> 128356 bytes
|  .../evidence/NguyenPhuocKhang/02_mvp_scope.png    | Bin 0 -> 92919 bytes
|  .../NguyenPhuocKhang/03_three_diagrams.png        | Bin 0 -> 102884 bytes
|  .../evidence/NguyenPhuocKhang/04_team_plan.png    | Bin 0 -> 112060 bytes
|  .../NguyenPhuocKhang/05_codex_web_mvp.png         | Bin 0 -> 81000 bytes
|  .../NguyenPhuocKhang/codex_web_mvp_prompt.md      | 704 ++++++++++++++++++++
|  7 files changed, 725 insertions(+), 10 deletions(-)
|
* commit 5c34a85128cc2ce0d969cdc316786dd20091be9b
| Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| Date:   Thu Oct 29 23:32:48 2026 +0700
|
|     [Nguyen Quoc Huy - 24120063] docs: reformat ai_logs and add evidence
|
|  docs/ai_logs/template0/draft/NguyenQuocHuy_ai.md  | 522 ++------------------
|  .../template0/evidence/NguyenQuocHuy/1.png        | Bin 0 -> 239821 bytes
|  .../template0/evidence/NguyenQuocHuy/2.png        | Bin 0 -> 206707 bytes
|  .../template0/evidence/NguyenQuocHuy/3.png        | Bin 0 -> 175777 bytes
|  .../template0/evidence/NguyenQuocHuy/4.png        | Bin 0 -> 243294 bytes
|  .../evidence/NguyenQuocHuy/chat_history.md        | 451 +++++++++++++++++
|  6 files changed, 479 insertions(+), 494 deletions(-)
|
* commit 086eaf1f4fa44f37869b66143b409325179c2c6f
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Thu Oct 29 23:11:05 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: add ai log and edit proposal
|
|  .../template0/draft/NguyenLeMinhQuan_ai.md        |  20 +-
|  .../Screenshot 2026-10-29 222841.png              | Bin 0 -> 84410 bytes
|  .../Screenshot 2026-10-29 223149.png              | Bin 0 -> 95773 bytes
|  .../Screenshot 2026-10-29 223337.png              | Bin 0 -> 83933 bytes
|  .../Screenshot 2026-10-29 223440.png              | Bin 0 -> 91678 bytes
|  .../Screenshot 2026-10-29 223524.png              | Bin 0 -> 111920 bytes
|  .../Screenshot 2026-10-29 223621.png              | Bin 0 -> 116380 bytes
|  .../template0/draft/NguyenLeMinhQuan_report.md    | 650 +++++++++-----------
|  8 files changed, 308 insertions(+), 362 deletions(-)
|
* commit 688cf9ca405c647dc6bd9c906b87953f66024699
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Thu Oct 29 22:36:47 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs(template0): add personal report draft
|
|  .../template0/draft/NguyenPhuocKhang_report.md    | 232 +++++++++++++++++++-
|  1 file changed, 223 insertions(+), 9 deletions(-)
|
* commit b3fbbb67b1c562fa85bf5a0f5ac968f1d9f64ad7
| Author: Nguyễn Lê Minh Quân <24120219@student.hcmus.edu.vn>
| Date:   Thu Oct 29 21:58:39 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: add proposal
|
|  .../template0/draft/NguyenLeMinhQuan_report.md    | 372 +++++++++++++++++++-
|  1 file changed, 363 insertions(+), 9 deletions(-)
|
* commit 0f844c89a3f9f62f1d8f1f367826acf92f907fa7
| Author: Nguyễn Quốc Huy <24120063@student.hcmus.edu.vn>
| Date:   Thu Oct 29 18:06:33 2026 +0700
|
|     [Nguyen Quoc Huy - 24120063] docs: add ai_logs and proposal
|
|  docs/ai_logs/template0/draft/NguyenQuocHuy_ai.md  | 503 +++++++++++++++++++-
|  .../template0/draft/NguyenQuocHuy_report.md       | 310 +++++++++++-
|  2 files changed, 788 insertions(+), 25 deletions(-)
|
* commit 7356b49705c0cc0f8b441edd893f97baf4a39d26
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Thu Oct 29 16:33:29 2026 +0700
|
|     docs: initialize Template 0 documentation workspace
|
|  .../template0/draft/NguyenLeMinhQuan_ai.md        | 23 +++++++++++++++++++++
|  .../template0/draft/NguyenPhuocKhang_ai.md        | 23 +++++++++++++++++++++
|  docs/ai_logs/template0/draft/NguyenQuocHuy_ai.md  | 23 +++++++++++++++++++++
|  docs/ai_logs/template0/draft/VoDinhTruong_ai.md   | 23 +++++++++++++++++++++
|  .../template0/evidence/NguyenLeMinhQuan/.gitkeep  |  0
|  .../template0/evidence/NguyenPhuocKhang/.gitkeep  |  0
|  .../template0/evidence/NguyenQuocHuy/.gitkeep     |  0
|  .../template0/evidence/VoDinhTruong/.gitkeep      |  0
|  docs/ai_logs/template0/submission/.gitkeep        |  0
|  docs/git_history/template0/submission/.gitkeep    |  0
|  .../template0/draft/NguyenLeMinhQuan_report.md    | 16 ++++++++++++++
|  .../template0/draft/NguyenPhuocKhang_report.md    | 16 ++++++++++++++
|  .../template0/draft/NguyenQuocHuy_report.md       | 16 ++++++++++++++
|  .../template0/draft/VoDinhTruong_report.md        | 16 ++++++++++++++
|  docs/reports/template0/submission/.gitkeep        |  0
|  15 files changed, 156 insertions(+)
|
* commit e2d41feb1052047e8bb0e64807740e18cd2b83de
| Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
| Date:   Thu Oct 29 11:19:31 2026 +0700
|
|     docs: add contribution guidelines
|
|  CONTRIBUTING.md | 11 +++++++++++
|  1 file changed, 11 insertions(+)
|
* commit 0cb06c183a75b0918bb80a0312e0fe82a14ff073
  Author: Nguyễn Phước Khang <nguyentuvt3112@gmail.com>
  Date:   Wed Oct 28 23:08:25 2026 +0700

      chore: initialize ExMa project structure

   .gitignore                | 30 ++++++++++++++++++++++++++++++
   README.md                 | 23 +++++++++++++++++++++++
   docs/ai_logs/.gitkeep     |  0
   docs/git_history/.gitkeep |  0
   docs/reports/.gitkeep     |  0
   src/backend/.gitkeep      |  0
   src/mobile_app/.gitkeep   |  0
   7 files changed, 53 insertions(+)
```
