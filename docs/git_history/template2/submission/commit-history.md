---
project: ExMa — NHÓM 08
title: Git commit history
---

# 1 Phạm vi thống kê

- **Đồ án:** ExMa — Personal and Collaborative Expense Management System.
- **Đợt báo cáo:** Template 2.
- **Thời điểm tạo:** 28/11/2026 23:36:38 UTC+07:00.
- **Branch đang làm việc:** `main`.
- **HEAD tại thời điểm thống kê:** `7919e42189e8a68a33822350a2b81f1e81aa1ad1`.
- **Đã cập nhật refs từ GitHub:** chạy thành công `git -c credential.interactive=never fetch --all` trước khi lấy lịch sử.
- **Mốc `origin/main` tại thời điểm thống kê:** `7919e42189e8a68a33822350a2b81f1e81aa1ad1`; commit mới nhất có ngày tác giả `2026-11-28T23:32:20+07:00`.
- **Số commit trên `origin/main`:** 105, gồm 87 commit không phải merge và 18 commit merge. Đây là phạm vi dùng để đối chiếu đóng góp đã tích hợp.
- **Tổng số commit duy nhất của toàn bộ refs (`--all`):** 110. Phạm vi này bao gồm branch local, remote-tracking refs và `refs/stash`; lịch sử có cả Template 0 và Template 1.
- **Mốc đối chiếu Template 1:** bản `docs/git_history/template1/submission/commit-history.md`, lập ngày 14/11/2026, ghi nhận 44 commit với `--all` và 42 commit trên `origin/main` tại `602ebfba10273a513053fc04c643b7fc71cef947`.
- **Phần tăng thêm so với snapshot Template 1:** 66 commit trong `--all`, gồm 63 commit đã vào `origin/main` và 3 commit thuộc bản lưu tạm local. Bảng 2.2 chỉ thống kê 63 commit đã tích hợp này; cách xác định dựa trên hash, không cắt theo ngày.

**Quy tắc đếm:** mỗi hash chỉ tính một lần dù xuất hiện trên nhiều nhánh. Commit merge được tách riêng; các đối tượng do `git stash` tạo không tính vào bảng đóng góp đã tích hợp. Tài liệu này là ảnh chụp lịch sử tại mốc trên; các thay đổi chưa commit và bản báo cáo đang soạn không được tính.

# 2 Thống kê theo Git author

## 2.1. Tổng số commit trong toàn bộ lịch sử

Nguồn: `git shortlog -sne --all`. Giữ cách gộp tên của Huy như Template 1; gộp thêm `Wuandring` và `Nguyễn Lê Minh Quân` theo tên/email trong lịch sử. Chi tiết từng Git identity được giữ nguyên tại mục 2.3.

| Git author (tên và email trong commit) | Số commit |
| :--- | ---: |
| Kh4nq &lt;nguyentuvt3112@gmail.com&gt; | 25 |
| Wuandring / Nguyễn Lê Minh Quân &lt;24120219@student.hcmus.edu.vn; leminhquan0301@gmail.com&gt; | 42 |
| Nguyễn Quốc Huy / Quii29 &lt;24120063@student.hcmus.edu.vn&gt; | 29 |
| TruongVox656 &lt;tvo56140@gmail.com&gt; | 14 |
| **Tổng cộng** | **110** |

Đối chiếu cùng phạm vi `--all`: Template 0 ghi nhận **23 commit**, Template 1 ghi nhận **44 commit**, snapshot Template 2 hiện tại ghi nhận **110 commit**. Đây là số lũy kế, không phải số commit riêng của từng đợt. Trong 110 commit hiện tại, có **3 commit lưu tạm** và **2 commit trên nhánh chưa thuộc `origin/main`**.

## 2.2. Đóng góp đã tích hợp và phần tăng thêm sau Template 1

Phạm vi lũy kế là toàn bộ commit đi tới được từ mốc `origin/main` nêu tại mục 1. Phần tăng thêm là các hash trong phạm vi đó nhưng **chưa xuất hiện trong danh sách 44 hash của snapshot Template 1**. Cách đếm này không tính lại lịch sử cũ và không cộng thêm commit stash.

| Thành viên / MSSV | Lũy kế trên `origin/main` | Mới: không merge | Mới: merge | Tổng mới |
| :--- | ---: | ---: | ---: | ---: |
| Nguyễn Phước Khang (24120189) | 24 | 7 | 1 | 8 |
| Nguyễn Lê Minh Quân (24120219) | 38 | 13 | 13 | 26 |
| Nguyễn Quốc Huy (24120063) | 29 | 17 | 1 | 18 |
| Võ Đình Trường (24120234) | 14 | 11 | 0 | 11 |
| **Tổng cộng** | **105** | **48** | **15** | **63** |

**Diễn giải số lượng:** cột “Mới: không merge” thể hiện các commit thay đổi mã nguồn, kiểm thử, cấu hình hoặc tài liệu; cột “Mới: merge” thể hiện commit tích hợp nhánh/PR. Số commit là minh chứng hoạt động Git, không tự quy đổi thành tỷ lệ đóng góp hay số tính năng hoàn thành. Phần tăng thêm còn bao gồm commit chốt tài liệu của đợt trước sau lúc lấy snapshot; cần đọc nội dung commit ở mục 3 để đối chiếu công việc cụ thể.

Để tái lập số tăng thêm trên đúng mốc đã chụp, chạy PowerShell từ thư mục gốc repository:

```powershell
$baselineText = Get-Content -Raw -Encoding UTF8 docs/git_history/template1/submission/commit-history.md
$baselineHashes = @([regex]::Matches($baselineText, '(?m)^[|*\\ /]*commit ([0-9a-f]{40})\r?$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$mainSnapshot = '7919e42189e8a68a33822350a2b81f1e81aa1ad1'
$baselineHashes.Count
git rev-list --count $mainSnapshot --not $baselineHashes
git shortlog -sne --no-merges $mainSnapshot --not $baselineHashes
git shortlog -sne --merges $mainSnapshot --not $baselineHashes
```

Kết quả hai lệnh đếm đầu lần lượt là **44** và **63**. Hai lệnh `shortlog` giữ nguyên từng tên/email, vì vậy cần gộp identity như mục 2.3 khi đối chiếu bảng thành viên.

## 2.3. Đối chiếu Git identity và các commit ngoài `origin/main`

Bảng chi tiết tương ứng với đầu ra `git shortlog -sne --all`, trước khi gộp theo thành viên:

| Tên Git author | Email | Số commit |
| :--- | :--- | ---: |
| Wuandring | leminhquan0301@gmail.com | 29 |
| Kh4nq | nguyentuvt3112@gmail.com | 25 |
| Quii29 | 24120063@student.hcmus.edu.vn | 25 |
| TruongVox656 | tvo56140@gmail.com | 14 |
| Nguyễn Lê Minh Quân | 24120219@student.hcmus.edu.vn | 7 |
| Nguyễn Lê Minh Quân | leminhquan0301@gmail.com | 6 |
| Nguyễn Quốc Huy | 24120063@student.hcmus.edu.vn | 4 |
| **Tổng cộng** | | **110** |

Đối chiếu `git rev-list --count --branches --remotes` có **107 commit**. Chênh lệch giữa `--all` (110) và các nhánh (107) là **3 commit** do `git stash` tạo. Toàn bộ **5 commit ngoài `origin/main`** được liệt kê dưới đây để giải thích chênh lệch số lượng:

| Hash | Git author | Loại / nội dung | Cách tính |
| :--- | :--- | :--- | :--- |
| `a86e6e0` | Wuandring | Lưu tạm `git stash`: working tree (commit có nhiều parent) | Có trong `--all`; không tính ở bảng 2.2 |
| `ded43d2` | Wuandring | Lưu tạm `git stash`: index | Có trong `--all`; không tính ở bảng 2.2 |
| `bb41d38` | Wuandring | Lưu tạm `git stash`: untracked files | Có trong `--all`; không tính ở bảng 2.2 |
| `9690547` | Kh4nq | docs: add ExMa Figma export pack (20 PNG at 2x, keep main files) | Đã có ở snapshot Template 1; chưa thuộc `origin/main` |
| `1da8f11` | Wuandring | [Nguyen Le Minh Quan - 24120219] feat: initialize flutter android project and base navigation | Đã có ở snapshot Template 1; chưa thuộc `origin/main` |

# 3 Lịch sử commit đầy đủ

Lệnh thực hiện theo mẫu Template 1 và yêu cầu đã ghi trong báo cáo trước:

```text
git log --graph --all --stat
```

Dữ liệu dưới đây được lấy từ đúng lệnh trên, không thêm tùy chọn; chỉ loại khoảng trắng cuối dòng khi lưu Markdown. Commit xuất hiện trong lịch sử không đồng nghĩa đã được merge vào `main`. Do có `refs/stash`, đầu ra cũng chứa các commit lưu tạm đã giải thích tại mục 2.3.

```text
* commit 7919e42189e8a68a33822350a2b81f1e81aa1ad1
| Author: TruongVox656 <tvo56140@gmail.com>
| Date:   Sat Nov 28 23:32:20 2026 +0700
|
|     [Vo Dinh Truong - 24120234] docs: fix ai_logs template2
|
|  .../template2/submission/ai_usage_report.md       |  32 ++++++++++++++------
|  .../template2/submission/ai_usage_report.pdf      | Bin 489070 -> 496345 bytes
|  2 files changed, 22 insertions(+), 10 deletions(-)
|
* commit 1ded33beae89bda51c1737c28756dbf3bed4b10e
| Author: Wuandring <leminhquan0301@gmail.com>
| Date:   Sat Nov 28 21:11:17 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs(template2): add Git commit history and submission PDF
|
|  .../template2/submission/commit-history.md        | 1953 +++++++++++++++++++
|  .../template2/submission/commit-history.pdf       |  Bin 0 -> 420941 bytes
|  2 files changed, 1953 insertions(+)
|
* commit 8ddd13dbeebfb7e458ea1a433b4a9caf43ef02df
| Author: Kh4nq <nguyentuvt3112@gmail.com>
| Date:   Sat Nov 28 18:46:41 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: add final Template 2 report PDF
|
|  docs/reports/template2/submission/report.pdf | Bin 0 -> 5313612 bytes
|  1 file changed, 0 insertions(+), 0 deletions(-)
|
* commit 219c9f87fbee31903b9b2c9fd100aef86b52eddd
| Author: TruongVox656 <tvo56140@gmail.com>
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
| Author: TruongVox656 <tvo56140@gmail.com>
| Date:   Sat Nov 28 17:00:03 2026 +0700
|
|     [24120234 - VoDinhTruong] docs(template2): BE draft report
|
|  docs/ai_logs/template2/draft/VoDinhTruong_ai.md | 34 +++++++++++++++++++++++
|  1 file changed, 34 insertions(+)
|
* commit 85a45f906b180b1ab2c6321c240f62ed3ba0c17b
| Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | Date:   Fri Nov 27 23:55:06 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): add NotificationController with permission-checked deep linking
| |
| |  .../application/notification_controller.dart     | 187 +++++++++++++++++++
| |  1 file changed, 187 insertions(+)
| |
| * commit f69b111411c2d4923fb569d99dc48b867ffa00ff
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | Date:   Fri Nov 27 22:13:18 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement RemoteNotificationRepository over ApiClient
| |
| |  .../data/remote_notification_repository.dart     | 65 ++++++++++++++++++++
| |  1 file changed, 65 insertions(+)
| |
| * commit 7f71ce58ffd315873162dfe87ceec2a4f742ed94
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | Author: Kh4nq <nguyentuvt3112@gmail.com>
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
|/ /  Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | Author: TruongVox656 <tvo56140@gmail.com>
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
| |/  Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| |/  Author: Kh4nq <nguyentuvt3112@gmail.com>
|/|   Date:   Fri Nov 27 22:21:26 2026 +0700
| |
| |       Merge pull request #16 from Kh4nq/feature/24120189-ai-template2
| |
| |       [Nguyen Phuoc Khang - 24120189] docs: complete AI Template 2 design r…
| |
| * commit 4ffa9f3ca28206df3ecef484744177551df5348c
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | | Author: Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>
| | | Date:   Fri Nov 27 20:48:03 2026 +0700
| | |
| | |     Merge pull request #15 from Kh4nq/docs/24120219-rp1-final
| | |
| | |     [Nguyen Le Minh Quan - 24120219] feat(FE8) & docs(template2): integrate FE8 trash/cancel, RP1 report & AI log
| | |
| * | commit 0eae21f8cc33cab1600811b2361ed4bed505f3db
| | | Author: Wuandring <leminhquan0301@gmail.com>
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
| | | Author: Wuandring <leminhquan0301@gmail.com>
| | | Date:   Fri Nov 27 15:56:45 2026 +0700
| | |
| | |     [Nguyen Le Minh Quan - 24120219] docs(template2): finalize RP1 FE design report and AI usage log
| | |
| | |  .../template2/draft/NguyenLeMinhQuan_ai.md      |  52 +++++
| | |  .../template2/draft/NguyenLeMinhQuan_report.md  | 206 ++++++++++++++----
| | |  2 files changed, 217 insertions(+), 41 deletions(-)
| | |
* | | commit f3661b38ab57216f7de8a50564942c72e88ff617
| | | Author: TruongVox656 <tvo56140@gmail.com>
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
| | | Author: TruongVox656 <tvo56140@gmail.com>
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
| | | | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | | | Date:   Fri Nov 27 16:40:00 2026 +0700
| | | |
| | | |     [Nguyen Quoc Huy - 24120063] docs(template2): add DP RP1 draft report
| | | |
| | | |  .../template2/draft/NguyenQuocHuy_report.md   | 243 ++++++++++++++++++
| | | |  1 file changed, 243 insertions(+)
| | | |
| * | | commit a04d38e0cbeb9b95d2b1a3c6d55929ceeb39bfd4
| | | | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | | | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 16:10:06 2026 +0700
| | | | |
| | | | |     [Nguyen Quoc Huy - 24120063] test(mobile): add SQLite FFI tests for DP4 guest mode and cache isolation
| | | | |
| | | | |  .../bills/remote_bill_repository_test.dart   |  54 +++--
| | | | |  .../features/guest/guest_sqlite_test.dart    | 208 +++++++++++++++++
| | | | |  2 files changed, 242 insertions(+), 20 deletions(-)
| | | | |
| * | | | commit 7a6ec84090037df6c1b41a35e3e84e252bc37e49
| | | | | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | | | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | | | | Date:   Fri Nov 27 15:27:33 2026 +0700
| | | | |
| | | | |     [Nguyen Quoc Huy - 24120063] feat(mobile): implement ExmaLocalDb, LocalBillImageStore and AccountReadCacheStore
| | | | |
| | | | |  .../lib/core/storage/exma_local_db.dart      | 244 +++++++++++++++++
| | | | |  .../lib/core/storage/storage_providers.dart  |  17 ++
| | | | |  2 files changed, 261 insertions(+)
| | | | |
| * | | | commit c7bdf8ab36bbc7726c978ba49d7212b1ccea2c6b
| |/ / /  Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | | | Author: TruongVox656 <tvo56140@gmail.com>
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
| | | | | Author: TruongVox656 <tvo56140@gmail.com>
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
| | | | | Author: TruongVox656 <tvo56140@gmail.com>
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
| | | | | Author: TruongVox656 <tvo56140@gmail.com>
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
| | | | | Author: TruongVox656 <tvo56140@gmail.com>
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
|/ / /  Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| |_|/  Author: Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>
|/| |   Date:   Fri Nov 27 01:05:16 2026 +0700
| | |
| | |       Merge pull request #8 from Kh4nq/feature/24120063-dp3-auth
| | |
| | |       [Nguyen Quoc Huy - 24120063] feat(mobile): implement DP3 auth, 6-digit email OTP & secure JWT storage
| | |
| * | commit 25d9653617ed9cfdb85ed1b23beeea94e764168b
| | | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | | *   commit a86e6e060ef3ad8df6d83f732b759a6d84442259
| |_|/|\  Merge: c1ac43c ded43d2 bb41d38
|/| | | | Author: Wuandring <leminhquan0301@gmail.com>
| | | | | Date:   Fri Nov 27 15:23:01 2026 +0700
| | | | |
| | | | |     On feat/24120219-fe8-trash-cancel: WIP FE8 trash/cancel and P2 fixes; parked for report review 2026-11-27
| | | | |
| | | | * commit bb41d3899250065b2d8aa2a97abce4f8215cb577
| | | |   Author: Wuandring <leminhquan0301@gmail.com>
| | | |   Date:   Fri Nov 27 15:23:01 2026 +0700
| | | |
| | | |       untracked files on feat/24120219-fe8-trash-cancel: c1ac43c Merge pull request #7 from Kh4nq/docs/24120219-rp1-fe-report
| | | |
| | | |    src/mobile_app/docs/FE8-plan.md              |  28 +
| | | |    .../application/bill_cancel_controller.dart  | 290 +++++++
| | | |    .../presentation/bill_cancel_screen.dart     | 280 +++++++
| | | |    .../presentation/bill_trash_screen.dart      | 349 ++++++++
| | | |    .../test/features/bills/fe8_flow_test.dart   | 700 +++++++++++++++++
| | | |    5 files changed, 1647 insertions(+)
| | | |
| | | * commit ded43d215148b32640ac448d6715d21c333e3246
| |_|/  Author: Wuandring <leminhquan0301@gmail.com>
|/| |   Date:   Fri Nov 27 15:23:01 2026 +0700
| | |
| | |       index on feat/24120219-fe8-trash-cancel: c1ac43c Merge pull request #7 from Kh4nq/docs/24120219-rp1-fe-report
| | |
* | |   commit c1ac43ccb2c8ce4ac655ec86f699bc8b9d5581b6
|\ \ \  Merge: f7ff315 fe80155
| |/ /  Author: Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>
|/| |   Date:   Thu Nov 26 23:26:21 2026 +0700
| | |
| | |       Merge pull request #7 from Kh4nq/docs/24120219-rp1-fe-report
| | |
| | |       [Nguyen Le Minh Quan - 24120219] docs: complete Nguyen Le Minh Quan RP1 frontend design report
| | |
| * | commit fe80155636ac2fbcd832ea283b376848e2f81abb
|/ /  Author: Wuandring <leminhquan0301@gmail.com>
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
|/  Author: Wuandring <leminhquan0301@gmail.com>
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
| | Author: Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>
| | Date:   Thu Nov 26 02:07:49 2026 +0700
| |
| |     Merge pull request #5 from Kh4nq/docs/24120219-fe0-hd-v101-report-template
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: patch HD01–HD04 v1.0.1 and add Template 2 skeleton (FE0)
| |
| * commit 10f5bc3f46602e13f6b232a118f7d4637410e38b
| | Author: Wuandring <leminhquan0301@gmail.com>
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
|/  Author: Wuandring <leminhquan0301@gmail.com>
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
| | Author: Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>
| | Date:   Thu Nov 26 01:21:26 2026 +0700
| |
| |     Merge pull request #4 from Kh4nq/feature/24120063-dp1-dp2
| |
| |     [Nguyen Quoc Huy - 24120063] feat(mobile,ci): implement DP1 core foundation, DP2 Dio ApiClient & DP7 GitHub Actions CI
| |
| * commit c36f5899a309e84dfd6d8ae82ef106294c94d2d6
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | Date:   Wed Nov 25 23:20:25 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] fix(mobile): remove unnecessary session_state import in router.dart
| |
| |  src/mobile_app/lib/app/router.dart | 1 -
| |  1 file changed, 1 deletion(-)
| |
| * commit c2d8813d2b82b68b2c136fc79658393f0e5200fe
|/  Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | Author: Nguyễn Lê Minh Quân <leminhquan0301@gmail.com>
| | Date:   Tue Nov 24 22:26:24 2026 +0700
| |
| |     Merge pull request #3 from Kh4nq/feature/24120219-fe1-fe2-fe6
| |
| |     [Nguyen Le Minh Quan - 24120219] feat(mobile): implement FE1, FE2 bill flows and FE6 OCR screens
| |
| * commit f4b0da5f27dfc617d71703f8c235077245e94358
| | Author: Wuandring <leminhquan0301@gmail.com>
| | Date:   Tue Nov 24 01:55:46 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: update screen map and add FE test verification
| |
| |  .../template2/fe_test_verification.md            | 175 ++++++++++++++++++
| |  src/mobile_app/docs/screen-map.md                | 182 ++++++++++---------
| |  2 files changed, 271 insertions(+), 86 deletions(-)
| |
| * commit fe07493af40b81adf53f89e9a8875653f6a473b7
| | Author: Wuandring <leminhquan0301@gmail.com>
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
|/  Author: Wuandring <leminhquan0301@gmail.com>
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
| Author: Wuandring <leminhquan0301@gmail.com>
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
| Author: Wuandring <leminhquan0301@gmail.com>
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
| Author: Wuandring <leminhquan0301@gmail.com>
| Date:   Sat Nov 14 15:40:57 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: add commit history
|
|  .../template1/submission/commit-history.md        | 887 ++++++++++++++++++++
|  .../template1/submission/commit-history.pdf       | Bin 0 -> 293242 bytes
|  2 files changed, 887 insertions(+)
|
* commit 602ebfba10273a513053fc04c643b7fc71cef947
| Author: Wuandring <leminhquan0301@gmail.com>
| Date:   Fri Nov 13 17:08:01 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: adjust report md and pdf
|
|  docs/reports/template1/submission/report.md  | 274 ++++++++++++-------------
|  docs/reports/template1/submission/report.pdf | Bin 12394011 -> 12533621 bytes
|  2 files changed, 133 insertions(+), 141 deletions(-)
|
* commit d46250591040114730a71dfbf04f3fdb786b20c7
| Author: Wuandring <leminhquan0301@gmail.com>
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
| Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| Author: TruongVox656 <tvo56140@gmail.com>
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
| | Author: Wuandring <leminhquan0301@gmail.com>
| | Date:   Thu Nov 12 14:38:58 2026 +0700
| |
| |     Merge origin/main into main
| |
| * commit 809a131d381a152e76b12e42718d78f500cd4792
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | Date:   Thu Nov 12 10:01:21 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] misc: move NguyenQuocHuy_ai.md out into draft/
| |
| |  .../draft/{NguyenQuocHuy => }/NguyenQuocHuy_ai.md          | 10 +++++-----
| |  1 file changed, 5 insertions(+), 5 deletions(-)
| |
| * commit 3ab9847d4c0e17cae8234b10dd18c1e7e703e0a5
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| | Author: Wuandring <leminhquan0301@gmail.com>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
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
|/  Author: Quii29 <24120063@student.hcmus.edu.vn>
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
|/  Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| Author: Wuandring <leminhquan0301@gmail.com>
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
| Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 16:10:49 2026 +0700
| |
| |     Merge pull request #2 from Kh4nq/feature/24120219-docs-renderer
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: finalize Git commit history and submission PDF
| |
| * commit 333d7bfdca5d903753bbac86ce209cd44329b873
| | Author: Wuandring <leminhquan0301@gmail.com>
| | Date:   Sat Oct 31 15:32:43 2026 +0700
| |
| |     [Nguyen Le Minh Quan - 24120219] docs: finalize Git history and render submission PDF
| |
| |  .../template0/submission/commit-history.md       | 238 ++++++++++---------
| |  .../template0/submission/commit-history.pdf      | Bin 0 -> 269181 bytes
| |  2 files changed, 129 insertions(+), 109 deletions(-)
| |
| * commit ede3e125bff72bcd3bb75ab477bb5b4b1a73dded
| | Author: Wuandring <leminhquan0301@gmail.com>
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
| | Author: Quii29 <24120063@student.hcmus.edu.vn>
| | Date:   Sat Oct 31 14:21:15 2026 +0700
| |
| |     [Nguyen Quoc Huy - 24120063] docs: summarize draft into 1 final md file and convert to pdf
| |
| |  .../submission/project_proposal_report.md        | 312 +++++++++++++++++++
| |  .../submission/project_proposal_report.pdf       | Bin 0 -> 406662 bytes
| |  2 files changed, 312 insertions(+)
| |
* | commit 50e6968b4fe9fac25847d9b856ef67d5d474fa22
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 10:54:37 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: standardize AI usage report
| |
| |  .../template0/submission/ai_usage_report.md      | 332 ++++++++++++++-----
| |  .../template0/submission/ai_usage_report.pdf     | Bin 339568 -> 436162 bytes
| |  2 files changed, 240 insertions(+), 92 deletions(-)
| |
* | commit 2a9ab379a2b31b7c20f59edffe89376b41d42800
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 10:44:04 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] chore(docs): remove legacy AI report stylesheet
| |
| |  docs/ai_logs/template0/styles/exma-report.css | 93 -----------------------
| |  1 file changed, 93 deletions(-)
| |
* | commit 442fa2ba84930246041a353d4772f2f440f23ca3
|\| Merge: b7f11f6 2831c99
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 10:43:55 2026 +0700
| |
| |     Merge pull request #1 from Kh4nq/feature/24120219-docs-renderer
| |
| |     feat(docs): add shared Markdown to PDF renderer
| |
| * commit 2831c993ea03d7023d99644c80d3c4f97b1292cb
| | Author: Wuandring <leminhquan0301@gmail.com>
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
| | Author: Wuandring <leminhquan0301@gmail.com>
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
* | commit b7f11f6e9fe5e00cc358d0197a98b58d2b8d9598
| | Author: Kh4nq <nguyentuvt3112@gmail.com>
| | Date:   Sat Oct 31 00:21:24 2026 +0700
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: add AI report render stylesheet
| |
| |  docs/ai_logs/template0/styles/exma-report.css    |  93 ++++++++++
| |  .../template0/submission/ai_usage_report.md      | 171 +++++++++++++++++++
| |  .../template0/submission/ai_usage_report.pdf     | Bin 0 -> 339568 bytes
| |  3 files changed, 264 insertions(+)
| |
| | * commit 1da8f11ed494c3882fe7457ddbcc61b78f11a360
| |/  Author: Wuandring <leminhquan0301@gmail.com>
| |   Date:   Fri Oct 30 23:30:29 2026 +0700
| |
| |       [Nguyen Le Minh Quan - 24120219] feat: initialize flutter android project and base navigation
| |
| |    src/mobile_app/.gitignore                       |  48 ++
| |    src/mobile_app/.metadata                        |  30 +
| |    src/mobile_app/README.md                        |  17 +
| |    src/mobile_app/analysis_options.yaml            |  33 +
| |    src/mobile_app/android/.gitignore               |  14 +
| |    src/mobile_app/android/app/build.gradle.kts     |  49 ++
| |    .../android/app/src/debug/AndroidManifest.xml   |   7 +
| |    .../android/app/src/main/AndroidManifest.xml    |  30 +
| |    .../kotlin/com/exma/mobile_app/MainActivity.kt  |   5 +
| |    .../main/res/drawable-v21/launch_background.xml |  12 +
| |    .../src/main/res/drawable/launch_background.xml |  12 +
| |    .../src/main/res/mipmap-hdpi/ic_launcher.png    | Bin 0 -> 544 bytes
| |    .../src/main/res/mipmap-mdpi/ic_launcher.png    | Bin 0 -> 442 bytes
| |    .../src/main/res/mipmap-xhdpi/ic_launcher.png   | Bin 0 -> 721 bytes
| |    .../src/main/res/mipmap-xxhdpi/ic_launcher.png  | Bin 0 -> 1031 bytes
| |    .../src/main/res/mipmap-xxxhdpi/ic_launcher.png | Bin 0 -> 1443 bytes
| |    .../app/src/main/res/values-night/styles.xml    |  18 +
| |    .../android/app/src/main/res/values/styles.xml  |  18 +
| |    .../android/app/src/profile/AndroidManifest.xml |   7 +
| |    src/mobile_app/android/build.gradle.kts         |  24 +
| |    src/mobile_app/android/gradle.properties        |   6 +
| |    .../gradle/wrapper/gradle-wrapper.properties    |   5 +
| |    src/mobile_app/android/settings.gradle.kts      |  26 +
| |    src/mobile_app/lib/core/constants/.gitkeep      |   0
| |    src/mobile_app/lib/core/theme/.gitkeep          |   0
| |    src/mobile_app/lib/core/utils/.gitkeep          |   0
| |    .../features/bill/screens/bill_box_screen.dart  |  12 +
| |    .../features/group/screens/group_screen.dart    |  12 +
| |    .../personal/screens/personal_screen.dart       |  12 +
| |    .../profile/screens/profile_screen.dart         |  12 +
| |    src/mobile_app/lib/main.dart                    |  89 +++
| |    src/mobile_app/pubspec.lock                     | 642 ++++++++++++++++++
| |    src/mobile_app/pubspec.yaml                     |  26 +
| |    src/mobile_app/test/widget_test.dart            |  14 +
| |    34 files changed, 1180 insertions(+)
| |
| * commit 9bf5229c8c54e9f150e203bc84a58baaf6181773
|/  Author: Wuandring <leminhquan0301@gmail.com>
|   Date:   Fri Oct 30 22:49:47 2026 +0700
|
|       chore: update root gitignore for docker and local db
|
|    .gitignore | 7 ++++++-
|    1 file changed, 6 insertions(+), 1 deletion(-)
|
* commit 01f1eb4b9515aa3fb307c07195e31fb8bda61f16
| Author: TruongVox656 <tvo56140@gmail.com>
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
| Author: TruongVox656 <tvo56140@gmail.com>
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
| Author: Kh4nq <nguyentuvt3112@gmail.com>
| Date:   Fri Oct 30 01:21:23 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs: refine personal AI usage report
|
|  .../template0/draft/NguyenPhuocKhang_ai.md        | 24 +++++++++------------
|  1 file changed, 10 insertions(+), 14 deletions(-)
|
* commit e714ee1cd8e995ae1649f881ddda0cd5f6f7535a
| Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| Author: Quii29 <24120063@student.hcmus.edu.vn>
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
| Author: Wuandring <leminhquan0301@gmail.com>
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
| Author: Kh4nq <nguyentuvt3112@gmail.com>
| Date:   Thu Oct 29 22:36:47 2026 +0700
|
|     [Nguyen Phuoc Khang - 24120189] docs(template0): add personal report draft
|
|  .../template0/draft/NguyenPhuocKhang_report.md    | 232 +++++++++++++++++++-
|  1 file changed, 223 insertions(+), 9 deletions(-)
|
* commit b3fbbb67b1c562fa85bf5a0f5ac968f1d9f64ad7
| Author: Wuandring <leminhquan0301@gmail.com>
| Date:   Thu Oct 29 21:58:39 2026 +0700
|
|     [Nguyen Le Minh Quan - 24120219] docs: add proposal
|
|  .../template0/draft/NguyenLeMinhQuan_report.md    | 372 +++++++++++++++++++-
|  1 file changed, 363 insertions(+), 9 deletions(-)
|
* commit 0f844c89a3f9f62f1d8f1f367826acf92f907fa7
| Author: Quii29 <24120063@student.hcmus.edu.vn>
| Date:   Thu Oct 29 18:06:33 2026 +0700
|
|     [Nguyen Quoc Huy - 24120063] docs: add ai_logs and proposal
|
|  docs/ai_logs/template0/draft/NguyenQuocHuy_ai.md  | 503 +++++++++++++++++++-
|  .../template0/draft/NguyenQuocHuy_report.md       | 310 +++++++++++-
|  2 files changed, 788 insertions(+), 25 deletions(-)
|
* commit 7356b49705c0cc0f8b441edd893f97baf4a39d26
| Author: Kh4nq <nguyentuvt3112@gmail.com>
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
| Author: Kh4nq <nguyentuvt3112@gmail.com>
| Date:   Thu Oct 29 11:19:31 2026 +0700
|
|     docs: add contribution guidelines
|
|  CONTRIBUTING.md | 11 +++++++++++
|  1 file changed, 11 insertions(+)
|
* commit 0cb06c183a75b0918bb80a0312e0fe82a14ff073
  Author: Kh4nq <nguyentuvt3112@gmail.com>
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
