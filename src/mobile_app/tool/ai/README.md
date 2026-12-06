# AI Template 2

Công cụ nghiên cứu geometry replay, diagnostic trace và annotation cho Template 3:
[Receipt lab](receipt_lab/README.md). Dữ liệu và kết quả nghiên cứu giữ local;
evaluator văn bản tổng hợp dưới đây vẫn dùng độc lập.

| Task | Có trên main | Bàn giao | Còn lại |
| --- | --- | --- | --- |
| AI1 | Bốn fixture HD05 và cặp engine/parser mock | Dùng lại fixture, thêm văn bản thuần đối chiếu trong `test/ai/fixtures/hd05_text.json` | — |
| AI2 | Picker và luồng rà FE6 | ML Kit Latin, geometry, OpenCV tự chỉnh ảnh, thử qua Android lab riêng | DP đăng ký plugin và kiểm chứng app chính trên thiết bị |
| AI3 | Interface HD05 và `ExactQuantity` | Parser text và layout v3, bằng chứng dòng, đối chiếu tổng và cờ rà | FE6 hiện hiển thị cờ dòng và chênh lệch theo HD05. Các ghi chú cấp hóa đơn vẫn ở `LayoutReceiptParser.analyze()` |
| AI4 | Provider FE2 và enum HD01 | Classifier keyword, asset JSON và chuẩn hóa HD07 dùng chung với AI5 | Chọn composition tại điểm tích hợp |
| AI5 | Provider stub và nút gợi ý trong FE2 | Lõi Dart, nguồn lịch sử inject được, ví dụ in-memory | DP nối lịch sử xác nhận và quyền đọc |
| AI6 | Quy ước HD07 | Mẫu text tổng hợp, đáp án, evaluator và 50 truy vấn tra cứu | BE/DP chạy truy vấn trên implementation tra cứu |
| AI7 | Tiêu chí đo của nhóm | Lệnh đo text ở [tài liệu dữ liệu](data/README.md) | Đo OCR/độ trễ trên Android mục tiêu |

## Chạy kiểm tra

Từ `src/mobile_app` với Flutter/Dart đã cài:

```powershell
flutter pub get --enforce-lockfile
flutter test --no-pub test/ai test/features/bills/fe2_flow_test.dart test/features/ocr/ocr_flow_test.dart
flutter test --no-pub
dart analyze
dart --packages=.dart_tool/package_config.json tool/ai/evaluate_receipts.dart evaluation
```

## Nối provider

Nạp từ điển bằng `loadAiCategoryClassifier()` sau khi khởi tạo Flutter binding. Dùng một composition ở `ProviderScope`:

- `aiManualEntryOverrides(classifier: classifier, historySource: history)` nối AI4/AI5 vào FE2. FE6 giữ engine và parser mock cùng đọc JSON fixture HD05.
- `aiReceiptOverrides(classifier: classifier, historySource: history)` nối cùng AI4/AI5, picker OpenCV, ML Kit và parser v3, đồng thời tắt chế độ mock. Dùng composition này sau khi Android đã đăng ký `ReceiptMlKitPlugin`. Engine override trong harness cần trả chữ OCR thuần và có thể kèm geometry.

`historySource` là tùy chọn. Có thể thử `aiBeneficiaryOverrides(InMemoryBeneficiaryHistory(rows))` riêng. DP cung cấp `BeneficiaryHistorySource` đọc kho cục bộ theo namespace của phiên hiện tại và quyền đọc hóa đơn. Mỗi dòng cần `billId`, `scopeNamespace`, `groupId`, `status`, `itemName` và danh sách ID người hưởng. `groupId == null` chỉ lấy hóa đơn không có nhóm. AI kiểm lại namespace, nhóm, trạng thái `CONFIRMED` ngay khi nhận dữ liệu.

AI5 khớp tên chuẩn hóa chính xác. Tổ hợp lịch sử phải nằm trọn trong `allowedParticipantIds`. Mỗi hóa đơn được tính một lần cho mỗi tổ hợp. Chọn tổ hợp xuất hiện trong nhiều hóa đơn nhất, hòa điểm theo thứ tự từ điển của các ID đã sắp tăng dần. `matchCount` là số hóa đơn ủng hộ tổ hợp được chọn. FE2 áp dụng khi bấm **Dùng gợi ý**. Món OCR đi qua cùng luồng chỉnh món sau khi đưa vào nháp. Lõi đã có, chờ DP nối lịch sử.

## Android lab và phần DP cần nối

`./tool/ai/prepare_android_lab.ps1 -Flutter flutter` tạo scaffold Android lab dưới `tmp/exma_ai_opencv_lab` của worktree. Lab có điểm vào riêng mở FE2 để thử FE6 với một ảnh do người dùng chọn. Script chỉ chuẩn bị scaffold. Khi thử trên thiết bị, chạy `flutter pub get` và `flutter run` trong lab.

Khi nối app chính, DP đưa ba file Kotlin trong `android/` vào source set Android, đăng ký `vn.exma.ai.ReceiptMlKitPlugin` trong `configureFlutterEngine` và đặt `minSdk` tối thiểu 23. Dùng các dependency `com.google.mlkit:text-recognition:16.0.1`, `org.opencv:opencv:4.13.0`, `androidx.exifinterface:exifinterface:1.4.1` như trong script. ML Kit Latin dùng model bundled. OpenCV giữ ảnh gốc nếu không tìm được vùng giấy đủ tin cậy. Kiểm camera/thư viện, EXIF, hủy và offline trên cấu hình debug/release của app khi tích hợp.
