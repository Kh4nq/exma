---
project: ExMa — NHÓM 08
title: Git commit history
---

# 1 Phạm vi thống kê

- **Đồ án:** ExMa — Personal and Collaborative Expense Management System.
- **Đợt báo cáo:** Template 0.
- **Thời điểm tạo:** 31/10/2026 15:20:42 UTC+07:00.
- **Branch đang làm việc:** `feature/24120219-docs-renderer`.
- **HEAD tại thời điểm thống kê:** `2831c993ea03d7023d99644c80d3c4f97b1292cb`.
- **Tổng số commit duy nhất được Git thống kê:** 17.
- **Phạm vi:** các commit có thể truy cập từ toàn bộ refs hiện có trong bản clone này (`--all`), gồm branch local và remote-tracking refs. Đây không phải cam kết đã tải toàn bộ branch mới nhất trên GitHub.

Đây là bản chụp dữ liệu tại thời điểm nêu trên. Commit thêm chính tài liệu này và các commit phát sinh sau đó không nằm trong thống kê. Báo cáo ghi lại thông tin Git, không quy đổi số commit thành tỷ lệ đóng góp hoặc đánh giá chất lượng công việc.

# 2 Thống kê theo Git author

Lệnh thực hiện: `git shortlog -sne --all`.

| Git author (tên và email trong commit) | Số commit |
| :--- | ---: |
| Kh4nq &lt;nguyentuvt3112@gmail.com&gt; | 7 |
| Wuandring &lt;leminhquan0301@gmail.com&gt; | 6 |
| Quii29 &lt;24120063@student.hcmus.edu.vn&gt; | 2 |
| TruongVox656 &lt;tvo56140@gmail.com&gt; | 2 |

Các danh tính được giữ đúng như Git ghi nhận. Nếu một thành viên dùng nhiều danh tính, cần nhóm xác nhận trước khi gộp; không tự suy ra MSSV hoặc phần trăm đóng góp từ tên tài khoản.

# 3 Lịch sử commit đầy đủ

Lệnh thực hiện:

```text
git -c core.quotepath=false log --graph --all --stat --date=iso-strict --format=fuller --no-decorate
```

Dữ liệu dưới đây được lấy trực tiếp từ Git (chỉ loại khoảng trắng cuối dòng), bao gồm đồ thị nhánh, tác giả, người commit, thời gian, thông điệp và thống kê file thay đổi. Commit xuất hiện trong lịch sử không đồng nghĩa đã được merge vào `main`.

```text
* commit 2831c993ea03d7023d99644c80d3c4f97b1292cb
| Author:     Wuandring <leminhquan0301@gmail.com>
| AuthorDate: 2026-10-31T02:28:11+07:00
| Commit:     Wuandring <leminhquan0301@gmail.com>
| CommitDate: 2026-10-31T02:28:11+07:00
|
|     [Nguyen Le Minh Quan - 24120219] docs: clarify Windows renderer usage
|
|  README.md            |  5 ++++-
|  docs/rendering.md    | 51 +++++++++++++++++++++++++++++++++++++++++---------
|  tools/docs/setup.ps1 |  2 +-
|  3 files changed, 47 insertions(+), 11 deletions(-)
|
* commit a1c4e2243cefda400be4d02e6d39807698fe5dd4
| Author:     Wuandring <leminhquan0301@gmail.com>
| AuthorDate: 2026-10-31T02:20:35+07:00
| Commit:     Wuandring <leminhquan0301@gmail.com>
| CommitDate: 2026-10-31T02:20:35+07:00
|
|     [Nguyen Le Minh Quan - 24120219] feat: add shared Markdown to PDF renderer
|
|  .gitignore                          |   5 +
|  README.md                           |  12 ++
|  docs/rendering.md                   |  91 +++++++++++++
|  render-docs.ps1                     |   3 +
|  tools/docs/examples/flow.svg        |   6 +
|  tools/docs/examples/requirements.md |  46 +++++++
|  tools/docs/render.py                | 236 ++++++++++++++++++++++++++++++++++
|  tools/docs/requirements.txt         |   4 +
|  tools/docs/setup.ps1                |  13 ++
|  tools/docs/style.yaml               |  15 +++
|  tools/docs/tests/test_render.py     |  83 ++++++++++++
|  tools/docs/theme.css                |  52 ++++++++
|  12 files changed, 566 insertions(+)
|
| * commit b7f11f6e9fe5e00cc358d0197a98b58d2b8d9598
| | Author:     Kh4nq <nguyentuvt3112@gmail.com>
| | AuthorDate: 2026-10-31T00:21:24+07:00
| | Commit:     Kh4nq <nguyentuvt3112@gmail.com>
| | CommitDate: 2026-10-31T00:21:24+07:00
| |
| |     [Nguyen Phuoc Khang - 24120189] docs: add AI report render stylesheet
| |
| |  docs/ai_logs/template0/styles/exma-report.css    |  93 ++++++++++
| |  .../template0/submission/ai_usage_report.md      | 171 +++++++++++++++++++
| |  .../template0/submission/ai_usage_report.pdf     | Bin 0 -> 339568 bytes
| |  3 files changed, 264 insertions(+)
| |
| | * commit 1da8f11ed494c3882fe7457ddbcc61b78f11a360
| |/  Author:     Wuandring <leminhquan0301@gmail.com>
|/|   AuthorDate: 2026-10-30T23:30:29+07:00
| |   Commit:     Wuandring <leminhquan0301@gmail.com>
| |   CommitDate: 2026-10-30T23:30:29+07:00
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
* | commit 9bf5229c8c54e9f150e203bc84a58baaf6181773
|/  Author:     Wuandring <leminhquan0301@gmail.com>
|   AuthorDate: 2026-10-30T22:49:47+07:00
|   Commit:     Wuandring <leminhquan0301@gmail.com>
|   CommitDate: 2026-10-30T22:49:47+07:00
|
|       chore: update root gitignore for docker and local db
|
|    .gitignore | 7 ++++++-
|    1 file changed, 6 insertions(+), 1 deletion(-)
|
* commit 01f1eb4b9515aa3fb307c07195e31fb8bda61f16
| Author:     TruongVox656 <tvo56140@gmail.com>
| AuthorDate: 2026-10-30T21:40:06+07:00
| Commit:     TruongVox656 <tvo56140@gmail.com>
| CommitDate: 2026-10-30T21:40:06+07:00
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
| Author:     TruongVox656 <tvo56140@gmail.com>
| AuthorDate: 2026-10-30T14:57:55+07:00
| Commit:     TruongVox656 <tvo56140@gmail.com>
| CommitDate: 2026-10-30T14:57:55+07:00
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
| Author:     Kh4nq <nguyentuvt3112@gmail.com>
| AuthorDate: 2026-10-30T01:21:23+07:00
| Commit:     Kh4nq <nguyentuvt3112@gmail.com>
| CommitDate: 2026-10-30T01:21:23+07:00
|
|     [Nguyen Phuoc Khang - 24120189] docs: refine personal AI usage report
|
|  .../template0/draft/NguyenPhuocKhang_ai.md        | 24 +++++++++------------
|  1 file changed, 10 insertions(+), 14 deletions(-)
|
* commit e714ee1cd8e995ae1649f881ddda0cd5f6f7535a
| Author:     Kh4nq <nguyentuvt3112@gmail.com>
| AuthorDate: 2026-10-30T01:12:32+07:00
| Commit:     Kh4nq <nguyentuvt3112@gmail.com>
| CommitDate: 2026-10-30T01:12:41+07:00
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
| Author:     Quii29 <24120063@student.hcmus.edu.vn>
| AuthorDate: 2026-10-29T23:32:48+07:00
| Commit:     Quii29 <24120063@student.hcmus.edu.vn>
| CommitDate: 2026-10-29T23:32:48+07:00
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
| Author:     Wuandring <leminhquan0301@gmail.com>
| AuthorDate: 2026-10-29T23:11:05+07:00
| Commit:     Wuandring <leminhquan0301@gmail.com>
| CommitDate: 2026-10-29T23:11:05+07:00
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
| Author:     Kh4nq <nguyentuvt3112@gmail.com>
| AuthorDate: 2026-10-29T22:36:47+07:00
| Commit:     Kh4nq <nguyentuvt3112@gmail.com>
| CommitDate: 2026-10-29T22:36:47+07:00
|
|     [Nguyen Phuoc Khang - 24120189] docs(template0): add personal report draft
|
|  .../template0/draft/NguyenPhuocKhang_report.md    | 232 +++++++++++++++++++-
|  1 file changed, 223 insertions(+), 9 deletions(-)
|
* commit b3fbbb67b1c562fa85bf5a0f5ac968f1d9f64ad7
| Author:     Wuandring <leminhquan0301@gmail.com>
| AuthorDate: 2026-10-29T21:58:39+07:00
| Commit:     Wuandring <leminhquan0301@gmail.com>
| CommitDate: 2026-10-29T21:58:39+07:00
|
|     [Nguyen Le Minh Quan - 24120219] docs: add proposal
|
|  .../template0/draft/NguyenLeMinhQuan_report.md    | 372 +++++++++++++++++++-
|  1 file changed, 363 insertions(+), 9 deletions(-)
|
* commit 0f844c89a3f9f62f1d8f1f367826acf92f907fa7
| Author:     Quii29 <24120063@student.hcmus.edu.vn>
| AuthorDate: 2026-10-29T18:06:33+07:00
| Commit:     Quii29 <24120063@student.hcmus.edu.vn>
| CommitDate: 2026-10-29T18:06:33+07:00
|
|     [Nguyen Quoc Huy - 24120063] docs: add ai_logs and proposal
|
|  docs/ai_logs/template0/draft/NguyenQuocHuy_ai.md  | 503 +++++++++++++++++++-
|  .../template0/draft/NguyenQuocHuy_report.md       | 310 +++++++++++-
|  2 files changed, 788 insertions(+), 25 deletions(-)
|
* commit 7356b49705c0cc0f8b441edd893f97baf4a39d26
| Author:     Kh4nq <nguyentuvt3112@gmail.com>
| AuthorDate: 2026-10-29T16:33:29+07:00
| Commit:     Kh4nq <nguyentuvt3112@gmail.com>
| CommitDate: 2026-10-29T16:33:29+07:00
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
| Author:     Kh4nq <nguyentuvt3112@gmail.com>
| AuthorDate: 2026-10-29T11:19:31+07:00
| Commit:     Kh4nq <nguyentuvt3112@gmail.com>
| CommitDate: 2026-10-29T11:19:31+07:00
|
|     docs: add contribution guidelines
|
|  CONTRIBUTING.md | 11 +++++++++++
|  1 file changed, 11 insertions(+)
|
* commit 0cb06c183a75b0918bb80a0312e0fe82a14ff073
  Author:     Kh4nq <nguyentuvt3112@gmail.com>
  AuthorDate: 2026-10-28T23:08:25+07:00
  Commit:     Kh4nq <nguyentuvt3112@gmail.com>
  CommitDate: 2026-10-28T23:08:25+07:00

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
