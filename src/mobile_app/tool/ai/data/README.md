# Dữ liệu kiểm tra AI

`receipt_development.json` chứa 8 ca phát triển tổng hợp. Bốn bản văn bản đối chiếu trong `test/ai/fixtures/hd05_text.json` là các ca phát triển bổ sung dùng lại đáp án HD05 của FE. `receipt_evaluation.json` chứa 30 ca tổng hợp riêng với đáp án khai báo trực tiếp. Mỗi đáp án chứa trường hóa đơn và danh sách dòng theo thứ tự in. Giá và thành tiền là số nguyên VND, số lượng là chuỗi thập phân có dấu chấm, trường không xác định là `null`.

Từ `src/mobile_app`, chạy `flutter pub get` rồi chạy từng tập:

```powershell
dart --packages=.dart_tool/package_config.json tool/ai/evaluate_receipts.dart development
dart --packages=.dart_tool/package_config.json tool/ai/evaluate_receipts.dart evaluation
dart --packages=.dart_tool/package_config.json tool/ai/evaluate_receipts.dart real
```

Điểm parser so với văn bản tham chiếu là exact match theo thứ tự dòng, có ghi số dòng thiếu/thừa và hai mẫu số gồm toàn bộ trường hoặc chỉ trường có đáp án. Classifier được đo độc lập trên tên tham chiếu. Thời gian parser (gồm gọi classifier) và classifier được lấy trên VM Dart qua 20 lần lặp/case hoặc dòng sau lần làm nóng, theo p95 nearest rank. Các ca tổng hợp đo quy tắc xử lý văn bản.

## Tiếp nhận ảnh thật

`real_receipts/manifest.json` là danh sách trống ban đầu. Chỉ thêm sau khi có ảnh thật được phép sử dụng và đã rà dữ liệu riêng tư. Lưu ảnh và nhãn ở local trừ khi có phép chia sẻ. Mỗi entry có `id`, `source: "real"`, `split`, `image` tương đối từ `real_receipts`, `raw_text` là bản chép tay, `expected` theo cấu trúc của tập văn bản, và metadata `quality`, `device`, `capture_conditions`. Evaluator kiểm tra file ảnh tồn tại và có dữ liệu trước khi đếm.

Chạy engine trên thiết bị, ghi một kết quả mỗi ảnh theo JSON array, với `id`, `success`, `text`, `elapsed_ms` và tùy chọn `error_code`. Truyền file đó làm đối số thứ hai sau `real`. Công cụ tính CER/WER theo Levenshtein sau gộp khoảng trắng, giữ dấu tiếng Việt và dấu câu. Công cụ ghi số lỗi OCR, p95 OCR và độ đúng parser khi cấp văn bản OCR thực, bao gồm lần lỗi. Khóa trước tập ảnh, số lần chạy, trạng thái mạng và tiêu chí ảnh rõ trước khi báo cáo NFR.

## Tra cứu HD07

`hd07_search_items.json` gồm 20 dòng seed tổng hợp, ba dòng kiểm tra nháp, hủy và hóa đơn của người khác. Khi dựng DB, tách trường phạm vi, trạng thái, chủ và ngày mua về bảng hóa đơn. `hd07_search_queries.json` chứa 50 truy vấn, 20 phát triển và 30 đánh giá, kèm ID người xem, tham số và đáp án. BE/DP chạy bằng adapter tra cứu của mình và đối chiếu:

- `prefix_order` yêu cầu các ID đầu danh sách theo thứ tự. `exact_order` so toàn bộ kết quả trang. `fuzzy` yêu cầu các ID tham chiếu nằm trong top 5, đồng thời vẫn kiểm tra quyền đọc. `empty` yêu cầu danh sách rỗng và ca lỗi yêu cầu mã 422 cùng mã lỗi đã khai báo.
- Với các ca fuzzy, dùng `FUZZY_MATCH_THRESHOLD=0.30`. Các ca exact, prefix, substring và hòa điểm đối chiếu theo HD07. Đo top 5 trên truy vấn tên tương đương, ghi rõ mẫu số. Để đo p95 với 1.000 dòng, thêm dữ liệu nhiễu độc lập rồi chạy lại trên tập tách riêng.
- `hd07_price_history.json` có thêm bốn ca kiểm nhóm đơn vị `ly`, `túi`, lọc một đơn vị và đơn vị không tồn tại. So ID trong từng nhóm. Hai dòng cùng ngày được cung cấp theo thứ tự ID để làm dữ liệu tái lập.

Bộ này chứa dữ liệu và đáp án. Kết quả tra cứu được ghi sau khi có lượt chạy BE6/DP4.
