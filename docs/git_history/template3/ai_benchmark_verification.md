---
title: BIÊN BẢN KIỂM CHUẨN OCR VÀ TRA CỨU
project: ExMa — Nhóm 08
render:
  paper: A4
  landscape: false
  cover: false
  toc: true
  toc-depth: 2
  section-page-breaks: true
---

<style>
table { width: 100%; table-layout: fixed; }
th, td, code { overflow-wrap: anywhere; }
</style>

# 1. Phạm vi và nguồn chứng cứ

**Nguyễn Phước Khang — 24120189 — AI.** Tổng hợp ngày 09/12/2026 từ chứng cứ thực nghiệm đã lưu. Phiên bản được đánh giá: `28e018d`, [PR #28](https://github.com/Kh4nq/exma/pull/28). Căn cứ: [gói AI9, AI10 và RP1](../../tasks/template3-work-packages.md), [HD05](../../tasks/HD05.md), [HD07](../../tasks/HD07.md).

Phân biệt bốn loại chứng cứ:

| Loại | Đầu vào, phạm vi | Ý nghĩa |
| --- | --- | --- |
| P05 benchmark | 30 ảnh gốc; pipeline native mới và kiểm chuẩn tra cứu | Đo thực nghiệm tại thời điểm P05; không phải kết quả toàn bộ code cuối |
| Frozen-input evaluation | OCR text/geometry bất biến, cùng GT và evaluator | So sánh parser; không đo lại chất lượng engine OCR |
| Native harness | Ảnh thật hoặc ảnh demo qua ML Kit/OpenCV trên emulator | Xác minh native, có timing theo phạm vi harness; bỏ qua OS picker |
| Manual UI | Người dùng thao tác Android Photo Picker trên APK cuối | Nghiệm thu các tình huống cụ thể; không là aggregate accuracy hoặc phép đo p95 |

Nguồn tổng hợp nội bộ: `.local/P05-BENCHMARK-REVIEW.md`, `.local/P06-ACCEPTANCE-REVIEW.md`, `.local/P06-FINAL-FIX.md` và biên bản bàn giao phiên bản trong `.local/STATUS.md`. Các nguồn này không thuộc bản Git công khai; người rà soát cần bộ evidence local để đối chiếu chi tiết. Các đường dẫn run bên dưới là định danh truy xuất, không phải cam kết dữ liệu đã được đính kèm PR.

# 2. Môi trường, dữ liệu và phương pháp

## 2.1. Môi trường đã quan sát

| Thành phần | Cấu hình và điều kiện |
| --- | --- |
| Host | Windows 11 Pro; Intel Core i5-10300H; khoảng 8 GB RAM; Flutter 3.50.1, Dart 3.14.0 |
| Android | Emulator AVD Pixel_6 theo người dùng; model hệ thống `sdk_gphone16k_x86_64`, Google, Android 17, SDK 37, ABI x86_64; RAM guest quan sát khoảng 4 GB |
| Chế độ native | APK debug; ML Kit Latin bundled 16.0.1 và OpenCV 4.13.0; airplane=1, Wi-Fi=0, mobile data=0; không có bằng chứng điện thoại vật lý |
| Backend P05 | FastAPI 0.165.2, Uvicorn 0.55.0, SQLAlchemy 2.0.59, psycopg2 2.9.10; PostgreSQL 16.16 trên Docker, migrations 0001–0005 |
| SQLite | Dart repository với SQLite FFI trên host; sqflite trên emulator cho phép đo Android riêng |

Hệ thống xử lý ảnh có sẵn; không đo điều kiện ánh sáng khi chụp mới. Model máy ảnh gốc, RAM máy chụp, ánh sáng và trạng thái mạng lúc tạo corpus không được biết. Thông số emulator không thay thế metadata nguồn ảnh. P05 dùng SwiftShader/WHPX và emulator headless; các lần retest UI sau đó là phiên emulator tương tác, không đồng nhất điều kiện đo.

## 2.2. Dataset và cách chấm

Corpus gồm 30 JPEG giữ nguyên byte từ bộ MC-OCR data0.7 do người dùng cung cấp, chia nhãn độ khó sẵn có: 8 easy, 12 medium, 10 hard. Easy chỉ là proxy ảnh rõ. Tất cả 30 ảnh đã được xem trong quá trình phát triển; không có holdout độc lập. Hai PNG demo HD05 là dữ liệu tổng hợp, tách khỏi corpus thật.

# 3. Kết quả OCR theo giai đoạn

## 3.1. So sánh trên đầu vào frozen

Đối sánh item bằng source-token identity, ghép một-một, ngưỡng overlap 0,50. Không dùng tên/giá dự đoán để chọn match. Tên chấm exact sau NFC/casefold/chuẩn hóa khoảng trắng, vẫn giữ dấu và dấu câu; số lượng và tiền so sánh Decimal chính xác. Các item bỏ sót giữ trong FN và mẫu số trường. Trường absent, unreadable và partial tuân theo protocol frozen P02C, không tự suy nhãn. GT, anchors và scope polygons chỉ dùng ở evaluator, không truyền vào parser.

Mẫu số visible end-to-end: N=95, Q=98, P=99, T=94; full-row fully scorable=88. N/Q/P/T lần lượt là tên, số lượng, đơn giá và thành tiền dòng; tổng phải trả là chỉ tiêu riêng. Precision=TP/(TP+FP), recall=TP/(TP+FN), F1 là trung bình điều hòa. Không đồng nhất F1 item với độ chính xác trường.

| Giai đoạn | TP / FP / FN | Precision / Recall / F1 |
| --- | --- | --- |
| Baseline layout lưu trước P03 | 86 / 124 / 14 | 40,95% / 86,00% / 55,48% |
| P03 production; P05 replay; P06 trước refinement | 78 / 70 / 22 | 52,70% / 78,00% / 62,90% |
| P06 B+B được giữ | 78 / 70 / 22 | 52,70% / 78,00% / 62,90% |
| Final (phiên bản bàn giao) | 78 / 66 / 22 | **54,17% / 78,00% / 63,93%** |

| Trường | Baseline trước P03 | P03/P05 | Final |
| --- | --- | --- | --- |
| N exact | 11/95 (11,58%) | 14/95 (14,74%) | **18/95 (18,95%)** |
| Q exact | 18/98 (18,37%) | 36/98 (36,73%) | **38/98 (38,78%)** |
| P exact | 28/99 (28,28%) | 51/99 (51,52%) | **53/99 (53,54%)** |
| T exact | 23/94 (24,47%) | 44/94 (46,81%) | **46/94 (48,94%)** |
| Full-row | 5/88 (5,68%) | 8/88 (9,09%) | **10/88 (11,36%)** |

P05 frozen replay tái lập toàn bộ evaluation object của P03. P05 pipeline acquisition mới cũng có cùng headline TP/FP/FN và N/Q/P/T, nhưng object cảnh báo không hoàn toàn giống vì ảnh 24 được hiệu chỉnh phối cảnh. Không gộp hai object hoặc hai lần OCR thành thêm dữ liệu độc lập.

Final easy subset: TP/FP/FN=17/1/0, F1=97,14%; N=4/15, Q=11/17, P=16/17, T=15/17, full-row=4/16. Kết quả này **không chứng minh accuracy trường 90%**. Merchant=0/29, ngày=6/26 và tổng in=18/28 trong frozen evaluation final; việc demo cụ thể đúng merchant/ngày không thay đổi các mẫu số đó.

## 3.2. An toàn và quyết định chọn/bỏ

Được giữ: ghép numeric fragment có separator và nguồn riêng; lọc token barcode/VAT có bằng chứng; tách element phép nhân quan sát được (`1x`, `3x`, `1×`) khỏi cell tên; theo dõi character span Q/P/T; lọc contact/tax sau grouping; giữ tổng null khi label payable bị tách band. Không default quantity, sửa digits, ép Q×P=T hoặc bù tổng; không bypass scope26.

Bỏ có chọn lọc: lọc metadata sớm làm thay đổi ngữ cảnh grouping; dùng model code làm semantic name vi phạm GT absent của ảnh 06; mở rộng label tổng làm giảm recall do footer xuất hiện trước item theo thứ tự band. Candidate native ban đầu có 77TP/52FP/23FN, nên bị loại dù F1 cao hơn. Một lượt gate và một lượt xác minh rollback được lưu riêng; không tuning liên tục. Không port toàn bộ research framework hoặc model khác.

Final giữ toàn bộ 10 field gains P06, không mất field đúng hoặc recall so với P06 baseline. Không có ownership violation mới. Tổng sai18đ ở ảnh 28 chuyển thành null có conflict warning, **chưa khôi phục được880.400đ**. Scope26 vẫn abstain và giữ 15FN.

Final còn 10 known-wrong predictions không có item warning; warning recall121/131=92,37% so với 125/135=92,59% của P06 B+B. Tỷ lệ giảm do loại 4 FP đã có cờ, không tăng tập silent-wrong. Có0 wrong populated matched P/T, nhưng còn 50 missing matched money fields,44 missed-item money fields và23 populated FP money fields. Không diễn giải số0 thành không còn rủi ro tài chính.

![Hình 1. So sánh frozen-input; nguồn và mẫu số được ghi trong hình.](../../reports/template3/submission/images/ai-frozen-metrics.svg)


# 4. Latency: các phạm vi không được trộn

| Phạm vi | Mẫu | p50 / p95 (ms) |
| --- | --- | --- |
| P05 native file → review/failure frame | 60 warm, 30 ảnh × 2 lượt | 3.888,839 / 11.235,392 |
| P05 native parser + classifier | Cùng60 warm | 4,584 / 34,269 |
| Desktop SQLite repository | 500 warm | 12,077 / 16,417 |
| Android SQLite repository | 500 warm | 25,333 / 43,401 |
| FastAPI HTTP loopback | 500 warm | 45,348 / 88,202 |

Hàng đầu tương ứng p50 khoảng 3,889 giây và p95 khoảng 11,235 giây. P05 có 1 request process-cold: file→outcome frame 61.996,755 ms; native ready 61.818,899 ms. Đây không phải cold thiết bị/storage; OS cache đã có thể ấm sau pilot. App launch và OS picker không nằm trong timer. Hai outcome failedNoItems vẫn được tính trong 60 mẫu; success-only 58 mẫu có p95=12.490,348 ms. Không cộng p95 các stage. Mục tiêu 8 giây **chưa đạt trong scope P05 đã đo**.

Final desktop paired parser benchmark có 10 warmup +50 lượt đo toàn 30 ảnh,1.500 mẫu/arm/process,3 process, xoay thứ tự arm/ảnh. So với P06 ngay trước native increment, p95 lần lượt5,8579→6,0649ms;5,7382→5,8372ms;5,6171→5,8286ms. Ratio1,0353/1,0173/1,0377 đều≤1,25. Đây là parser/classifier, không bao gồm OCR; không suy ra Android hay toàn pipeline final nhanh hơn P05.

# 5. Kiểm chuẩn 50 truy vấn và 4 ca lịch sử giá

Tra cứu correctness sử dụng nguyên bộ 20 dòng dữ liệu mẫu, 50 query HD07 và 4 ca lịch sử giá. Mỗi owner có một SQLite guest DB riêng. Đo latency trên bộ riêng 1.000 dòng: 20 dòng mẫu và 980 dòng nhiễu tổng hợp tất định; không thay expected outputs. Mỗi implementation có 10 lượt warmup × 10 query, sau đó 50 lượt đo × 10 query = 500 mẫu. Percentile dùng nearest rank, chỉ số `ceil(p*n)-1`; cold là request đầu của process/client, không phải cold phần cứng.

| Implementation | Search / History | Equivalent-name top-5 |
| --- | --- | --- |
| SQLite Dart | **50/50; 4/4** | **25/25** |
| FastAPI/PostgreSQL | **50/50; 4/4** | **25/25** |

Top-5 yêu cầu **tất cả** ID tham chiếu có trong 5 kết quả đầu; mẫu số 25 query tên tương đương được ấn định trước. Các query prefix/substring rộng, bộ lọc, phân trang, âm tính và quyền đọc vẫn được kiểm tra nhưng không đưa vào mẫu số top-5. Bốn ca history giữ riêng nhóm đơn vị `ly`/`túi`, kiểm ID/thứ tự, latest price và counts. P06 kiểm lại SQLite correctness cùng kết quả; FastAPI dùng lại evidence P05, không gọi là live backend retest P06.

Kiểm tra gồm chuẩn hóa dấu/case/NFD/khoảng trắng/dấu câu;4 tầng xếp hạng; kết hợp ngày/cửa hàng/category/khoảng giá; thứ tự hòa điểm; CONFIRMED-only; query ngày/giá đảo ngược. Tuy nhiên:

- SQLite guest là namespace đơn owner. Kết quả fixture không chứng nhận phân quyền authenticated nhiều tài khoản; mixed-owner diagnostic bộc lộ dữ liệu owner khác khi cố ý đưa chung một guest DB.
- HTTP boundary của FastAPI và direct SQLite repository khác nhau ở các probe bổ sung về limit/offset, giá âm, ngày sai định dạng và category không hợp lệ; SQLite không cung cấp cùng HTTP envelope.
- So với PostgreSQL `pg_trgm`,333/795 cặp fuzzy khác score,1 cặp khác membership qua ngưỡng 0,30. Cụ thể `tran chau`/`khau trang y te`: helper0,2381, `pg_trgm`0,3158. Fixture prefix vẫn pass; **chưa đạt tương đương toàn công thức HD07**. Không sửa scorer hoặc expected outputs để làm đẹp kết quả.

Do đó TC-33 có kết quả fixture đạt, nhưng chưa được kết luận toàn hợp đồng/E2E đạt. Latency tra cứu dưới1 giây trong các phạm vi đo, không chứng nhận search UI hoặc mạng trên điện thoại thật.

# 6. Native retest, kiểm thử tự động và manual UI

Native final có 7 ảnh qua production ML Kit/OpenCV; raw text/geometry trước–sau giống nhau, trace core khớp production. Timer dưới đây là **một mẫu/ảnh**, retain/correction+OCR+parser/classifier sau hot restart, native session resident; không gồm app launch, picker hoặc render review.


<div class="native-retest-table">

| Ảnh | Actual final | Timer |
| --- | --- | --- |
| Demo rõ | 3 dòng đủ Q/P; tổng 360.000, discrepancy0 | 1,695s |
| Demo discrepancy | computed330.000, printed360.000; lệch30.000 | 0,890s |
| 03 Coffee House | 3 dòng/124.000; toàn result object giữ nguyên | 1,377s |
| 06 Indochina | Q/P/name còn thiếu; code giữ trong raw evidence | 1,604s |
| 19 | computed27.200; còn thiếu tên và dòng số riêng | 2,237s |
| 25 | computed124.000/printed132.000; BVS không có Q trong OCR tree | 1,229s |
| 28 | Bỏ4 header/contact rows; payable null, computed0 | 3,606s |

</div>


Không suy kết quả một mẫu demo dưới3 giây thành nghiệm thu ổn định dưới3 giây toàn UI. Ảnh04 có balance121.000−18.150=102.850đ, nhưng computed116.000 do thiếu Q topping; đây là discount có nguồn và lỗi khuyết field, không cho phép ép tổng.

P06 ban đầu: analyze0 issues,300/300 full tests,118/118 focused; refinement tiếp theo309/309; native-final315/315 gồm AI/OCR/controller/repository/scope/cache/lifecycle. Bàn giao phiên bản so manifest source khớp bản315 tests, tái sử dụng evidence; smoke widget28/28 và Web JS real-mode build pass. WASM dry-run còn warning legacy imports; không có live Chrome smoke do RAM host thấp. Các kết quả trên là số liệu của những lần thực thi đã lưu, không phải phép đo mới.

Các kiểm thử nguồn gồm [parser native](../../../src/mobile_app/test/ai/receipt_native_refinement_test.dart), [review flow](../../../src/mobile_app/test/features/ocr/ocr_flow_test.dart), [phân loại](../../../src/mobile_app/test/ai/keyword_category_classifier_test.dart), [lịch sử người hưởng](../../../src/mobile_app/test/ai/history_beneficiary_suggester_test.dart) và [lifecycle ảnh](../../../src/mobile_app/test/ai/receipt_image_memory_store_test.dart). Chúng bảo vệ null/review/apply, sửa/xóa/hủy, category sửa tay, history đúng scope/allowed IDs, draft-only và quyền sở hữu ảnh.

Người dùng báo retest thành công qua **UI Android Photo Picker** trên APK cuối: demo 360.000, discrepancy30.000, Coffee House và05 Lotteria. Quan sát manual trước đó còn xác nhận sửa đơn giá Nước thành20.000 làm tổng về360.000 và banner biến mất. Đây là phản hồi manual trên emulator, không phải đo accuracy, network tracing, timing chuẩn hoặc chứng nhận điện thoại vật lý. Chưa có biên bản E2E nhiều tài khoản/server cho toàn TC-15/16/33.

# 7. Truy xuất và kết luận giới hạn

Các run local được giữ nguyên:

- `tmp/p05-ai9-20261206/`: `search-assessment.json`, `search-cases.csv`, correctness SQLite/backend, `ocr-latency-summary.json`, frozen/fresh evaluation, ranking diagnostic và environment.
- `tmp/p06-acceptance-20261209/`: full/focused tests, SQLite correctness, demo và build logs.
- `tmp/p06-final-fix-20261209/`: candidate evaluations, comparison/safety, paired timing và preservation.
- `tmp/p06-native-retest-20261209/`: `native-before-v2/`, `native-accepted/`, `acceptance.json`, rejected/accepted evaluations, tests/build/verification và source manifest.
- `tmp/p06-code-freeze-20261209/`: manifest parity, smoke28/28, Web build và danh sách3 commit. Manual UI xác nhận trong trao đổi người dùng và biên bản bàn giao phiên bản; không có file đo độc lập cho05 Lotteria.

Đã có chứng cứ cho tích hợp AI8, các phép đo AI9 trong phạm vi nêu trên và phần automated/manual chọn lọc của AI10. Còn thiếu physical-device acceptance, p95 toàn pipeline final có OS picker, đo camera/ánh sáng có kiểm soát, nghiệm thu E2E nhiều tài khoản, durable Web image storage và hoàn tất chênh lệch HD07 `pg_trgm`. Web/Desktop chỉ manual/paste/reference image, **không đạt photo OCR**. Không tuyên bố accuracy90%, toàn bộ AI9/AI10 hoặc TC-01–37 đã nghiệm thu. Phần kết quả theo từng TC được diễn giải tại báo cáo RP1 của AI.

## Tài liệu trình bày đối chiếu

[Biểu mẫu chính thức](https://docs.google.com/document/d/1lsFw2qv8Uy8wi2_6H6W5KXkHRi9L3Rkp/edit) quy định danh sách bốn cột và đặc tả tám trường. Các báo cáo [Template3-G3](https://drive.google.com/file/d/18WIvP39iVWJXp-_Wjhqdpe91rfC4G7Mp/view) và [10-Template3](https://drive.google.com/file/d/1-I3cW6-6fAEHY5WrWhIKCTgbVDdV0WL2/view) được tham khảo cách diễn đạt kết quả thực tế; không dùng làm chứng cứ cho ExMa. Template3.pdf (SMARTSPEND) được đối chiếu phần kế hoạch/phạm vi qua nội dung trích xuất; không sao chép kết quả hoặc hình minh chứng của nhóm khác.

<style>
.native-retest-table td, .native-retest-table th { padding-top: 3px; padding-bottom: 3px; }
</style>
