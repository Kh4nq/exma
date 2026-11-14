---
project: ExMa — NHÓM 08
title: Git commit history
---

# 1 Phạm vi thống kê

- **Đồ án:** ExMa — Personal and Collaborative Expense Management System.
- **Đợt báo cáo:** Template 1.
- **Thời điểm tạo:** 14/11/2026 15:10:43 UTC+07:00.
- **Branch đang làm việc:** `main`.
- **HEAD tại thời điểm thống kê:** `602ebfba10273a513053fc04c643b7fc71cef947`.
- **Tổng số commit duy nhất được Git thống kê:** 44.
- **Cập nhật refs từ GitHub:** đã thử chạy `git fetch --all` nhưng chưa thành công do GitHub yêu cầu đăng nhập. Bản thống kê sử dụng refs hiện có trong bản clone, chưa xác minh được commit mới trên GitHub.
- **Số commit trên `origin/main`:** 42, tại `602ebfba10273a513053fc04c643b7fc71cef947` (remote-tracking ref hiện có trong bản clone).
- **Phạm vi thống kê báo cáo:** toàn bộ refs trong bản clone (`--all`), gồm branch local và remote-tracking refs; có 44 commit duy nhất. Lịch sử bao gồm cả các commit của Template 0.

# 2 Thống kê theo Git author

Nguồn thống kê: `git shortlog -sne --all`. Bảng dưới đây gộp hai tên của Huy theo xác nhận của thành viên nhóm, giống bản Template 0.

| Git author (tên và email trong commit) | Số commit |
| :--- | ---: |
| Kh4nq &lt;nguyentuvt3112@gmail.com&gt; | 17 |
| Wuandring &lt;leminhquan0301@gmail.com&gt; | 13 |
| Nguyễn Quốc Huy / Quii29 &lt;24120063@student.hcmus.edu.vn&gt; | 11 |
| TruongVox656 &lt;tvo56140@gmail.com&gt; | 3 |

# 3 Lịch sử commit đầy đủ

Lệnh thực hiện theo yêu cầu của giáo viên:

```text
git log --graph --all --stat
```

Dữ liệu dưới đây được lấy từ đúng lệnh trên, không thêm tùy chọn; chỉ loại khoảng trắng cuối dòng khi lưu Markdown. Commit xuất hiện trong lịch sử không đồng nghĩa đã được merge vào `main`.

```text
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
