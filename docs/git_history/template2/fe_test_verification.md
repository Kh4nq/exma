# MC — Kiểm chứng FE1 / FE2 / FE6

Đây là minh chứng lệnh chạy thực tế và đối chiếu phạm vi hiện tại; không phải báo cáo RP1.

- Commit mã nguồn được kiểm chứng: `fe07493af40b81adf53f89e9a8875653f6a473b7` (FE6).
- Thư mục chạy: `E:\exma\src\mobile_app\`.
- Múi giờ: Asia/Saigon, UTC+07:00. Timestamp lấy từ đồng hồ lúc chạy, gồm offset.
- Cách chạy: gọi trực tiếp Flutter tool snapshot của SDK đã cài qua hàm PowerShell để tránh cache lock của wrapper `flutter.bat` đã gặp trước đó.
- `--concurrency=1` chỉ tuần tự hóa thực thi để ghi rõ đủ tên 40 ca; không lọc hoặc bỏ qua test. Không dùng kết quả từ lần chạy trước.

## Lệnh tái lập

```powershell
Set-Location -LiteralPath 'E:\exma\src\mobile_app'
function flutter {
  & 'C:\src\flutter\bin\cache\dart-sdk\bin\dart.exe' 'C:\src\flutter\bin\cache\flutter_tools.snapshot' @args
}
flutter analyze
flutter test -r expanded --concurrency=1
```

Output stdout/stderr được thu bằng `2>&1 | Tee-Object -FilePath ...`; `$LASTEXITCODE` được đọc ngay sau từng pipeline. Thời gian bắt đầu/kết thúc được lấy bằng `[DateTimeOffset]::UtcNow.ToOffset([TimeSpan]::FromHours(7)).ToString('o')`. Bản Markdown dưới đây chứa toàn bộ output, chỉ bỏ khoảng trắng cuối dòng để đạt git diff --check, không phụ thuộc các file log tạm.

## Thời gian và mã thoát

| Lệnh | Bắt đầu (UTC+07) | Kết thúc (UTC+07) | Mã thoát | Kết quả |
| --- | --- | --- | --- | --- |
| `flutter analyze` | `2026-11-24T01:41:09.9437142+07:00` | `2026-11-24T01:41:23.3785582+07:00` | `0` | No issues found! |
| `flutter test -r expanded --concurrency=1` | `2026-11-24T01:41:23.3880790+07:00` | `2026-11-24T01:41:50.1189129+07:00` | `0` | 40 test pass, 0 fail, 0 skip |

## Danh sách đầy đủ 40 test pass

Các tên được lấy trực tiếp từ expanded log bên dưới, theo thứ tự chạy tuần tự. PASS được xác nhận bởi mã thoát 0 và dòng tổng kết `+40: All tests passed!`; không suy từ việc chỉ tìm thấy tên trong mã nguồn.

| STT | File (trong src/mobile_app) | Test case nguyên tên | Kết quả |
| --- | --- | --- | --- |
| 1 | `test/features/bills/bills_test.dart` | BR-02: Bình advances, An receives remainder, sum preserved | PASS |
| 2 | `test/features/bills/bills_test.dart` | split validates IDs, normalizes ASCII and permits zero | PASS |
| 3 | `test/features/bills/bills_test.dart` | exact decimal accepts all integer products, rejects fractional VND | PASS |
| 4 | `test/features/bills/bills_test.dart` | H01 round trip preserves authoritative data and meta exactly | PASS |
| 5 | `test/features/bills/bills_test.dart` | wire money rejects double and enum rejects unknown values | PASS |
| 6 | `test/features/bills/bills_test.dart` | PERSONAL accepts only owner, draft empty defaults, confirm requires exact owner | PASS |
| 7 | `test/features/bills/bills_test.dart` | fixtures cover H02, H05 and same-day coffee | PASS |
| 8 | `test/features/bills/bills_test.dart` | mock success, empty, error, offline and controlled loading | PASS |
| 9 | `test/features/bills/bills_test.dart` | uncertain retains mutation key and endpoint for retry | PASS |
| 10 | `test/features/bills/bills_test.dart` | mock update version, content version, confirm, trash/restore and filters | PASS |
| 11 | `test/features/bills/fe2_flow_test.dart` | H01 manual three items, shares 90/180/90, confirm and locked detail | PASS |
| 12 | `test/features/bills/fe2_flow_test.dart` | 100000 / 3 renders correct remainder in beneficiary picker and review | PASS |
| 13 | `test/features/bills/fe2_flow_test.dart` | PERSONAL locks owner selection and confirms without debt | PASS |
| 14 | `test/features/bills/fe2_flow_test.dart` | empty bill cannot confirm, invalid negative price and fractional VND cannot save | PASS |
| 15 | `test/features/bills/fe2_flow_test.dart` | timeout before commit: UI60 reconciles without a new key | PASS |
| 16 | `test/features/bills/fe2_flow_test.dart` | timeout after commit: UI60 reconciles without a new key | PASS |
| 17 | `test/features/bills/fe2_flow_test.dart` | guest cannot select GROUP and no other beneficiaries can be selected | PASS |
| 18 | `test/features/bills/fe2_flow_test.dart` | AI suggestions are opt-in; manual category survives name edits | PASS |
| 19 | `test/features/bills/fe2_flow_test.dart` | vault filters dates/group/person/payment and navigates to locked H01 | PASS |
| 20 | `test/features/bills/fe2_flow_test.dart` | vault empty, loading, error and retry states | PASS |
| 21 | `test/features/bills/fe2_flow_test.dart` | edit draft loads existing values and preserves id/version on update | PASS |
| 22 | `test/features/bills/fe2_flow_test.dart` | unassigned item blocks confirm and switching PERSONAL assigns owner only | PASS |
| 23 | `test/features/bills/fe2_flow_test.dart` | invalid date range keeps filter open and does not submit query | PASS |
| 24 | `test/features/bills/fe2_flow_test.dart` | confirmed bill edit route is refused and cannot overwrite as a new bill | PASS |
| 25 | `test/features/bills/fe2_flow_test.dart` | render information screen at phone width without overflow | PASS |
| 26 | `test/features/bills/state_view_test.dart` | FE1 renders all states and explicit retry action | PASS |
| 27 | `test/features/ocr/ocr_flow_test.dart` | all four root-bundled fixture payloads match HD05, preserve nulls and failures | PASS |
| 28 | `test/features/ocr/ocr_flow_test.dart` | 30000 mismatch -> edit Water -> 360000 matched -> FE2 draft assignment without confirm | PASS |
| 29 | `test/features/ocr/ocr_flow_test.dart` | cancel reviewed OCR keeps all previous draft fields, categories and beneficiaries | PASS |
| 30 | `test/features/ocr/ocr_flow_test.dart` | apply appends to existing rows and PERSONAL auto-assigns owner only | PASS |
| 31 | `test/features/ocr/ocr_flow_test.dart` | missing price/quantity remain blank, block apply and must be repaired | PASS |
| 32 | `test/features/ocr/ocr_flow_test.dart` | mock permissionDenied allows manual fallback without draft mutation | PASS |
| 33 | `test/features/ocr/ocr_flow_test.dart` | mock imageUnreadable allows manual fallback without draft mutation | PASS |
| 34 | `test/features/ocr/ocr_flow_test.dart` | mock noText allows manual fallback without draft mutation | PASS |
| 35 | `test/features/ocr/ocr_flow_test.dart` | native picker camera_access_denied is caught and can fall back to manual | PASS |
| 36 | `test/features/ocr/ocr_flow_test.dart` | native picker invalid_image is caught and can fall back to manual | PASS |
| 37 | `test/features/ocr/ocr_flow_test.dart` | cancel native picker does not enter review or mutate draft | PASS |
| 38 | `test/features/ocr/ocr_flow_test.dart` | existing GROUP draft loads and OCR cancellation preserves persisted snapshot | PASS |
| 39 | `test/features/ocr/ocr_flow_test.dart` | review deletion removes missing row without synthesizing adjustment or mutating source | PASS |
| 40 | `test/features/ocr/ocr_flow_test.dart` | render OCR review at phone width without overflow | PASS |

Phân bố: `test/features/bills/bills_test.dart`: 10, `test/features/bills/fe2_flow_test.dart`: 15, `test/features/bills/state_view_test.dart`: 1, `test/features/ocr/ocr_flow_test.dart`: 14. Tổng cộng 40 ca (11 FE1, 15 FE2, 14 FE6).

## Log nguyên văn — flutter analyze

```text
Analyzing mobile_app...
No issues found! (ran in 10.7s)
```

## Log nguyên văn — flutter test -r expanded --concurrency=1

```text
00:00 +0: loading E:/exma/src/mobile_app/test/features/bills/bills_test.dart
00:00 +0: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: BR-02: Bình advances, An receives remainder, sum preserved
00:00 +1: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: split validates IDs, normalizes ASCII and permits zero
00:00 +2: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: exact decimal accepts all integer products, rejects fractional VND
00:00 +3: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: H01 round trip preserves authoritative data and meta exactly
00:00 +4: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: wire money rejects double and enum rejects unknown values
00:00 +5: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: PERSONAL accepts only owner, draft empty defaults, confirm requires exact owner
00:00 +6: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: fixtures cover H02, H05 and same-day coffee
00:00 +7: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: mock success, empty, error, offline and controlled loading
00:00 +8: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: uncertain retains mutation key and endpoint for retry
00:00 +9: E:/exma/src/mobile_app/test/features/bills/bills_test.dart: mock update version, content version, confirm, trash/restore and filters
00:00 +10: loading E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart
00:00 +10: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: H01 manual three items, shares 90/180/90, confirm and locked detail
00:04 +11: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: 100000 / 3 renders correct remainder in beneficiary picker and review
00:05 +12: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: PERSONAL locks owner selection and confirms without debt
00:06 +13: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: empty bill cannot confirm, invalid negative price and fractional VND cannot save
00:07 +14: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout before commit: UI60 reconciles without a new key
00:08 +15: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: timeout after commit: UI60 reconciles without a new key
00:09 +16: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: guest cannot select GROUP and no other beneficiaries can be selected
00:10 +17: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: AI suggestions are opt-in; manual category survives name edits
00:11 +18: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: vault filters dates/group/person/payment and navigates to locked H01
00:12 +19: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: vault empty, loading, error and retry states
00:12 +20: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: edit draft loads existing values and preserves id/version on update
00:13 +21: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: unassigned item blocks confirm and switching PERSONAL assigns owner only
00:13 +22: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: invalid date range keeps filter open and does not submit query
00:14 +23: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: confirmed bill edit route is refused and cannot overwrite as a new bill
00:14 +24: E:/exma/src/mobile_app/test/features/bills/fe2_flow_test.dart: render information screen at phone width without overflow
00:14 +25: loading E:/exma/src/mobile_app/test/features/bills/state_view_test.dart
00:15 +25: E:/exma/src/mobile_app/test/features/bills/state_view_test.dart: FE1 renders all states and explicit retry action
00:15 +26: loading E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart
00:16 +26: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: all four root-bundled fixture payloads match HD05, preserve nulls and failures
00:16 +27: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: 30000 mismatch -> edit Water -> 360000 matched -> FE2 draft assignment without confirm
00:18 +28: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: cancel reviewed OCR keeps all previous draft fields, categories and beneficiaries
00:18 +29: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: apply appends to existing rows and PERSONAL auto-assigns owner only
00:19 +30: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: missing price/quantity remain blank, block apply and must be repaired
00:20 +31: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: mock permissionDenied allows manual fallback without draft mutation
00:20 +32: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: mock imageUnreadable allows manual fallback without draft mutation
00:21 +33: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: mock noText allows manual fallback without draft mutation
00:21 +34: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: native picker camera_access_denied is caught and can fall back to manual
00:21 +35: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: native picker invalid_image is caught and can fall back to manual
00:22 +36: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: cancel native picker does not enter review or mutate draft
00:22 +37: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: existing GROUP draft loads and OCR cancellation preserves persisted snapshot
00:23 +38: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: review deletion removes missing row without synthesizing adjustment or mutating source
00:23 +39: E:/exma/src/mobile_app/test/features/ocr/ocr_flow_test.dart: render OCR review at phone width without overflow
00:23 +40: All tests passed!
```

## Đối chiếu phạm vi và kiểm tra trước push

- [Bản đồ màn hình](../../../src/mobile_app/docs/screen-map.md) có đúng 82 dòng UI-01…UI-82, không trùng/thiếu ID và đủ 5 cột.
- Route trong bảng thuộc danh sách HD02; riêng `/bills/:id/edit` được ghi rõ là phần bổ sung trong code. Route dự kiến, dialog và state chưa có URL riêng không được coi là đã đăng ký GoRouter.
- FE2 là giao diện/logic chạy qua repository mock; FE6 là khung OCR fixture. Chưa xác minh API thật, SQLite khách hay ML Kit trên thiết bị.
- UI-04 `/home` chỉ redirect về kho nên phần trang chủ còn backlog DP1. UI-57 chưa có kho khách thật nên backlog DP4. UI-70 chỉ là điểm vào Thùng rác placeholder FE8. UI-81/UI-82 ngoài MVP MR-01.
- Không viết hoặc sửa RP1; không commit/push trong lần hoàn thiện minh chứng này.

### Log kiểm tra Git

```text
$ git status --short --untracked-files=all
 M src/mobile_app/docs/screen-map.md
?? docs/git_history/template2/fe_test_verification.md
exit_code=0
```

```text
$ git ls-files -- tmp :(glob)**/tmp/** :(glob)**/.dart_tool/** :(glob)**/build/** :(glob)**/*.log
(không có output)
exit_code=0
```

```text
$ git check-ignore -v tmp/fe6-review.png tmp/fe2-information.png tmp/fe-analyze-expanded.log tmp/fe-test-expanded.log tmp/fe-verification-runs.json tmp/verify-fe.ps1
.gitignore:40:tmp/	tmp/fe6-review.png
.gitignore:40:tmp/	tmp/fe2-information.png
.gitignore:40:tmp/	tmp/fe-analyze-expanded.log
.gitignore:40:tmp/	tmp/fe-test-expanded.log
.gitignore:40:tmp/	tmp/fe-verification-runs.json
.gitignore:40:tmp/	tmp/verify-fe.ps1
exit_code=0
```

```text
$ git diff --check
(không có output)
exit_code=0
```
