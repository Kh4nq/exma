# RP1 FE — Biên bản kiểm chứng Nguyễn Lê Minh Quân

Ngày: 26/11/2026, múi giờ làm việc Asia/Saigon.

## Baseline và phạm vi thay đổi

- `origin/main`: `f7ff315e9777fa7fe432ebd7d876d527bb431c15`, merge PR #6 từ feat/24120219-fe2-remote-repo.
- Nhánh tài liệu `docs/24120219-rp1-fe-report` đã fast-forward bằng `git merge --ff-only origin/main`, exit 0. Các thay đổi src/ do đồng bộ main; tác vụ báo cáo không sửa mã ứng dụng. `git diff origin/main -- src/` không có thay đổi.
- Cập nhật draft, hai nguồn Mermaid và hai PNG của tác giả. Nhúng trực tiếp ảnh ở 3.2.4 và 5.2; remote là thành phần đã triển khai; guest SQLite/server thật được phân biệt với test double. C4 đổi nhãn và đường liền cho adapter remote → ApiClient; đường nét đứt dành cho DP4 và server thật chưa kiểm chứng.
- Bỏ các câu giải trình theo prompt, bỏ mục 5.5/B.3; điền Trường (BE), Khang (AI) theo work packages; rút gọn Route bằng quy ước chung, giữ đủ 82 UI và MR-01 ngoài MVP.
- Khung submission có đủ chương 1–5, phụ lục A–B, SSOT HD01–HD07, version/content_version, SUPERSEDED, idempotency_records, transfer_source_allocations, source_status và QR private. File submission cùng hai .gitkeep khớp hash origin/main, giữ nguyên.

## Flutter test

Thư mục: `E:/exma/src/mobile_app/`. Lệnh thực tế:

```powershell
& C:/src/flutter/bin/cache/dart-sdk/bin/dart.exe C:/src/flutter/bin/cache/flutter_tools.snapshot test -r expanded 2>&1 | Tee-Object -FilePath E:/exma/tmp/rp1-latest-main-tests.log
exit $LASTEXITCODE
```

Mã thoát **0**; **94/94 pass, 0 fail**. Phân bố: FE1 11, FE2 15, FE6 14, DP1 guard 3, DP2 network 7, remote repository/provider 44. Test chạy mặc định song song, expanded output có thể lặp tên ca đang chạy khi bộ đếm tăng do file test khác hoàn tất; tổng xác nhận theo dòng kết thúc và mã thoát. Remote dùng FakeApiClient, DP2 dùng transport double. Chưa chạy server BE thật/DB concurrency/E2E, guest SQLite hoặc ML Kit thật.

Output đầy đủ:

```text
00:00 +0: loading E:/exma/src/mobile_app/test/app/router_guard_test.dart
00:00 +0: E:/exma/src/mobile_app/test/app/router_guard_test.dart: unauthenticated redirects protected routes to /login
00:00 +1: E:/exma/src/mobile_app/test/app/router_guard_test.dart: guestOffline allows bills/search/stats and blocks account-only routes
00:00 +2: E:/exma/src/mobile_app/test/app/router_guard_test.dart: authenticated allows protected routes and redirects /login to /bills
00:00 +3: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: GET attaches JWT and parses data + meta envelope
00:00 +4: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: POST and DELETE attach Idempotency-Key
00:00 +5: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: timeout on mutating request throws NetworkUncertainException without retry
00:00 +6: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: 401 invokes onUnauthorized and throws parsed ApiError
00:00 +7: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: postMultipart uploads file and getBytes returns binary payload
00:00 +8: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: BR-02: Bình advances, An receives remainder, sum preserved
00:00 +9: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: BR-02: Bình advances, An receives remainder, sum preserved
00:00 +10: E:/exma/src/mobile_app/test/core/network/dio_api_client_test.dart: malformed 200 envelope throws ApiError(INVALID_RESPONSE)
00:00 +11: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: split validates IDs, normalizes ASCII and permits zero
00:00 +12: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: exact decimal accepts all integer products, rejects fractional VND
00:00 +13: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: H01 round trip preserves authoritative data and meta exactly
00:00 +14: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: wire money rejects double and enum rejects unknown values
00:00 +15: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: PERSONAL accepts only owner, draft empty defaults, confirm requires exact owner
00:00 +16: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: fixtures cover H02, H05 and same-day coffee
00:00 +17: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: mock success, empty, error, offline and controlled loading
00:00 +18: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: uncertain retains mutation key and endpoint for retry
00:00 +19: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: mock update version, content version, confirm, trash/restore and filters
00:00 +20: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +21: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +22: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +23: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +24: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +25: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +26: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +27: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +28: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +29: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +30: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +31: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +32: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +33: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +34: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +35: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +36: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +37: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +38: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +39: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +40: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +41: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +42: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +43: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +44: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +45: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +46: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +47: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +48: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +49: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +50: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +51: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +52: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +53: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +54: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +55: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +56: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +57: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +58: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +59: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +60: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +61: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +62: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +63: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +64: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:00 +65: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:01 +66: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:03 +67: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:03 +68: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:04 +69: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:04 +70: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: missing price/quantity remain blank, block apply and must be repaired
00:05 +71: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:06 +72: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:06 +73: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: mock imageUnreadable allows manual fallback without draft mutation
00:06 +74: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: PERSONAL locks owner selection and confirms without debt
00:06 +75: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: PERSONAL locks owner selection and confirms without debt
00:06 +76: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: native picker camera_access_denied is caught and can fall back to manual
00:07 +77: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:07 +78: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:07 +79: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:08 +80: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: existing GROUP draft loads and OCR cancellation preserves persisted snapshot
00:08 +81: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:08 +82: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:09 +83: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: render OCR review at phone width without overflow
00:09 +84: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout after commit: UI60 reconciles without a new key
00:09 +85: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: guest cannot select GROUP and no other beneficiaries can be selected
00:09 +86: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: AI suggestions are opt-in; manual category survives name edits
00:10 +87: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: vault filters dates/group/person/payment and navigates to locked H01
00:11 +88: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: vault empty, loading, error and retry states
00:11 +89: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: edit draft loads existing values and preserves id/version on update
00:11 +90: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: unassigned item blocks confirm and switching PERSONAL assigns owner only
00:12 +91: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: invalid date range keeps filter open and does not submit query
00:12 +92: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: confirmed bill edit route is refused and cannot overwrite as a new bill
00:12 +93: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: render information screen at phone width without overflow
00:13 +94: All tests passed!
```

## Kiểm tra nguồn báo cáo

Lệnh `python tmp/validate_rp1_final.py`, exit 0:

```text
PASS: 2 valid JSON blocks; 82 UI; 47 FR; 29 routes; 2 PNG references and all local links resolve; editorial cleanup; BE/AI roles; 94-test evidence; submission/.gitkeep unchanged and complete; src unchanged from origin/main; whitespace.
```

JSON được parse bằng json.loads; không suy hợp lệ từ render. Đối chiếu 29 route giữa router, bảng danh mục và sơ đồ điều hướng. Kiểm tra tên cũ, ghi chú chờ merge, baseline 56a76ea và con số 50/50 đã được loại khỏi draft hiện tại. Script QA là file tạm bị Git ignore.

## Xuất sơ đồ và PDF

Mermaid CLI 12.2.0 có trong npm cache. Cả hai file .mmd đã chạy qua renderer thành công (exit 0), PNG nền trắng; C4 2374×4400 px, điều hướng 3630×4400 px. Sơ đồ điều hướng gộp route theo nhóm để giảm số cạnh nhưng giữ đủ 29 route. Cấu hình Mermaid/Chromium tạm nằm trong tmp/.

Lệnh xuất ảnh (thay đường dẫn CLI bằng mmdc nếu đã thêm PATH):

```powershell
mmdc -i docs/reports/template2/images/NguyenLeMinhQuan/fe_c4_l3_flutter.mmd -o docs/reports/template2/images/NguyenLeMinhQuan/fe_c4_l3_flutter.png -c tmp/mermaid-report-config.json -p tmp/mermaid-puppeteer-config.json --size 2200 -s 2 -b white
mmdc -i docs/reports/template2/images/NguyenLeMinhQuan/fe_navigation_flow.mmd -o docs/reports/template2/images/NguyenLeMinhQuan/fe_navigation_flow.png -c tmp/mermaid-report-config.json -p tmp/mermaid-puppeteer-config.json --size 2200 -s 2 -b white
```

Lệnh render PDF, exit 0:

```powershell
$env:PLAYWRIGHT_BROWSERS_PATH = 'E:/exma/.cache/docs-browser'
& .venv-docs/Scripts/python.exe -u tools/docs/render.py docs/reports/template2/draft/NguyenLeMinhQuan_report.md
```

```text
OK E:\exma\docs\reports\template2\draft\NguyenLeMinhQuan_report.md -> E:\exma\build\docs\docs\reports\template2\draft\NguyenLeMinhQuan_report.pdf (43 pages)
```

Đã raster hóa đủ 43 trang bằng pdftoppm, xem năm contact sheet bao phủ toàn bộ tài liệu; ảnh C4 ở trang PDF 8, điều hướng ở trang PDF 21. Ảnh nhúng đủ hai, đúng tỷ lệ, không tràn lề; PNG độ phân giải cao được giữ để đọc/phóng to các nhãn, bảng kèm theo mô tả đầy đủ thành phần/route. Không thấy chữ tiếng Việt lỗi font, bảng bị cắt hoặc chồng nội dung trong lượt QA. Mục lục không còn 5.5/B.3; chương và phụ lục giữ đúng cấu trúc. PDF ở build/docs và ảnh QA ở tmp, đều bị Git ignore.

## Git

`git diff --check` exit 0; kiểm tra whitespace trực tiếp toàn bộ file Markdown/Mermaid mới đạt. `git diff --name-only origin/main -- src/` rỗng. Không stage, commit hoặc push. Chỉ draft, biên bản và bốn file sơ đồ của tác giả là đầu ra mới.
