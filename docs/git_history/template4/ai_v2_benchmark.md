---
title: BIÊN BẢN KIỂM CHỨNG HỆ THỐNG VÀ BENCHMARK AI14 (SPRINT 4 / v2.2)
project: ExMa — Nhóm 08 (Template 4 / M3)
owner: Nguyễn Phước Khang (24120189 — AI)
verified_sha: 3f65e5786a952ccf350fff002bfb7530f9aab312
status: AI14_COMPLETED_IN_AVAILABLE_ENVIRONMENT (PHYSICAL_ANDROID_AND_UNIFIED_M3_PENDING)
---

# 1. Phạm vi, định danh phiên bản và trạng thái nghiệm thu

- **Phụ trách:** Nguyễn Phước Khang (`24120189` — AI).
- **Ngày kiểm chứng cập nhật:** `01/01/2027` *(bảo toàn nguyên vẹn toàn bộ dữ liệu gốc, nhãn và log đối chiếu lịch sử ngày `17–18/12/2026` trong `tmp/`)*.
- **Căn cứ:** [taskpackage-v2.2.md](../../tasks/taskpackage-v2.2.md) (Mục `2`, `4`, `6` — `AI11`, `AI12`, `AI13`, `AI14`), [HD05.md](../../tasks/HD05.md), và đối chiếu phương pháp từ [ai_benchmark_verification.md](../template3/ai_benchmark_verification.md) cùng [ai_v2_2_preparation_and_protocol.md](ai_v2_2_preparation_and_protocol.md).
- **Phiên bản mã nguồn đã xác minh (tích hợp trên `origin/main`):**
  - **HEAD tích hợp được kiểm chứng:** `3f65e5786a952ccf350fff002bfb7530f9aab312` (*`Merge pull request #54 from Kh4nq/feat/24120189-ai13b-ocr-quicksplit-handoff`*, đồng bộ sang nhánh `docs/24120189-ai14-benchmark-real-camera`).
  - **7 PR cá nhân đã hợp nhất trên `3f65e57`:** `#39` (AI11), `#40` (AI12), `#41` (BE-K1), `#44` (BE-K2), `#49` (AI13-A), `#50` (FE-K1), `#54` (AI13-B).
  - **Các PR đồng đội đã hợp nhất trên `3f65e57`:** `#38` (DP13), `#42` (BE13–16/BE-SYS1), `#43` (cache), `#45` (DP14), `#46` (DP-SYS2), `#47` (FE13+BE-Q1), `#48` (FE14A), `#51` (DP15A), `#52` (FE14B), `#53` (BE14-R/BE17/BE-Q2/BE16), `#55` (DP15C + vá DP15A legacy logout), `#56` (DP-Q1).
  - **Các PR đồng đội còn mở tại thời điểm đo (chưa hợp nhất vào `3f65e57`):** `#57` (FE15A — Quân), `#58` (DP15B — Huy), cùng các đầu việc hoàn tất `FE15B`, `FE16`, `DP16`.
- **Các mốc lịch sử dùng để so sánh hồi quy (chỉ dùng đối chiếu, không thay thế số đo hiện tại):**
  - `5f40dc6dee39c93dc93c489ac5bd54e62505aedf`: baseline trước `AI13` trên `origin/main` (khớp 100% `main_originals` với Template 3 / `PR #37`).
  - `75e325aa1db6ea3231fb354ac4a062f1cfc0884d`: mốc trung gian trước bản vá layout anchor (`-1 TP / +1 FP / +1 FN` trên ảnh `28` `Frozen30`).
  - `7bd98c8a0735650cd71366facab8a19e02fbfadc`: mốc đánh giá `AI13-A` trước rebase (`17–18/12/2026`, APK `--debug` trên emulator `Pixel_6`).

> **Phân định ranh giới nghiệm thu (trung thực, không phóng đại):**
> 1. **Hoàn tất AI14 trong môi trường hiện có (`3f65e57`):** Đã kiểm chứng đầy đủ phân tích tĩnh, kiểm thử tự động toàn bộ ứng dụng (`797/797 PASS`), kiểm chứng tích hợp router thật + Quick Total + hóa đơn từng món + phục hồi ảnh lỗi, kiểm chứng độc lập bản vá `DP15A` (`CLOSED`), đo lại `Frozen30`, `Curated10`, `AI11`, `AI12`, và kiểm chứng bản build `--profile` (AOT) ngoại tuyến trên Android Emulator `Pixel_6` (kể cả tiền xử lý ảnh `> 1600 px` + EXIF trên mẫu tổng hợp và các luồng SQLite đầu-cuối).
> 2. **Chưa hoàn tất nghiệm thu M3 chính thức:** Không có thiết bị Android vật lý (`adb devices -l` = `0`), nên mọi yêu cầu bắt buộc thiết bị thật (chụp camera thật, ánh sáng thực tế, độ trễ phần cứng thật, thao tác chạm Kịch bản 2 trên máy thật) đều được đánh dấu rõ ràng là **`NOT MEASURED` / `NOT VERIFIED`**. Ngoài ra, mốc M3 chính thức cần chạy lại trên **unified release SHA** cuối cùng sau khi chốt phạm vi DP16 (xem mục 8.2).

| Hạng mục AI14 (`taskpackage-v2.2.md`) | Trạng thái tại `3f65e57` | Tóm tắt bằng chứng |
| --- | --- | --- |
| Kiểm thử tích hợp & toàn bộ Flutter suite (`3f65e57`) | **PASS** | `flutter analyze` `0` lỗi; `test/ai/ + test/features/ocr/` **436/436 PASS**; bộ hồi quy đích **279/279 PASS**; full sequential suite **797/797 PASS**; evaluator unittest **28/28 PASS** |
| Kiểm chứng độc lập bản vá `DP15A` legacy logout (PR `#55`) | **CLOSED** | Kiểm chứng lại harness gốc + 4 kịch bản gián đoạn (13 snapshot) qua `SecureTokenStore` tombstone `'{}'`: **4/4 PASS**, không phục hồi tài khoản/token cũ khi khởi động lại ngoại tuyến |
| Benchmark `Frozen30` (text/geometry replay `30/30` ảnh) | **PASS (`0` regression)** | `TP=78 / FP=66 / FN=22` (`P=54,17%`, `R=78,00%`, `F1=63,93%`), `0` ô tiền sai; khớp 100% với `7bd98c8` và `5f40dc6` |
| Benchmark `Curated10` trên Android Emulator `Pixel_6` (`--profile` AOT, offline) | **PASS (Emulator only)** | `10/10` OCR thành công & bảo toàn byte ảnh gốc; `TP=23 / FP=45 / FN=7` (`F1=46,94%`, `0` khác biệt độ chính xác vs `7bd98c8`); `cold R01 = 9,90 s`, `warm median = 2,031 s` (`OCR-only median = 1,674 s`, `parse median = 5 ms`) |
| Tiền xử lý ảnh độ phân giải cao (`> 1600 px`) + EXIF + ảnh hỏng trên Emulator | **PASS (Synthetic input, Emulator)** | `H01` (`2400×2400` → `1600×1600`), `H02` (`3036×2048` EXIF `Orientation=6` → `1024×1518`), bảo toàn byte ảnh gốc `2/2`; `H03` lỗi có kiểm soát `imageUnreadable` |
| Benchmark `AI12` parser tiếng Việt (AOT host + Android Emulator) | **PASS (Host AOT) / PARTIAL (Emulator tail)** | Host AOT (`3` lượt, `n=1000`): `cold 1,27–1,37 ms`, `p95 0,289–0,294 ms`, `max 0,423–0,483 ms`, `noisy 0,881–1,007 ms` (**đạt `< 5 ms`**). Emulator AOT: `p50=0,106 ms`, `p95=0,296 ms`, `p99=0,401 ms`, `noisy=1,062 ms`; `cold=12,87 ms`, `max=9,86 ms` *(giả thuyết do jitter lập lịch/GC trên emulator)* |
| Benchmark `AI11` cache gợi ý người hưởng (`< 20 ms`, `0 HTTP`) | **0 HTTP PASS / COLD & EMULATOR TAIL > 20 ms** | **`0 HTTP` đạt 100%** mọi môi trường. Host cô lập: `warm p95 2,17–2,50 ms` (`10` tên) & `4,72–6,40 ms` (`300` tên); tuy nhiên cấu hình `300` tên ghi nhận **`cold p95 = 30,85 ms`** (Run 1) và **`cold max = 24,66–31,18 ms`** (3 lượt), còn cấu hình `10` tên có `first_ms / cold max = 34,20–36,02 ms`. Android Emulator AOT: `warm median 7,95 / 14,37 ms`, `warm p95 23,80 / 20,99 ms`, `cold p95 27,62 / 87,82 ms` |
| Luồng đầu-cuối OCR → Quick Total / Itemized + Discount / Recovery (SQLite Android + Router thật) | **PASS (Widget + Emulator controller E2E)** | Nối tuyến `createBillRouter` kiểm chứng trong `ocr_quicksplit_handoff_test.dart`; 3 luồng Android SQLite trên `Pixel_6` offline (`R04` Quick Total `1,57 s`, `R03` Itemized + 10% discount `2,16 s`, `R07` failed-attach recovery `1,29 s`) đều **PASS** |
| Smoke launch APK ứng dụng ExMa chính (`exma-main-profile-x64.apk`) trên Emulator | **PARTIAL** | Cài đặt thành công, tiến trình còn sống (`PID=12267`) và `logcat` lỗi trống, nhưng `main-launch.log` ghi nhận `Activity not started`, `LaunchState: UNKNOWN (0)` và `Activity: com.android.systemui/com.android.wm.shell.packageupdate.PackageUpdateActivity` — chưa đủ bằng chứng xác nhận khởi chạy UI ứng dụng thành công |
| Chụp camera Android vật lý, đo phần cứng thật & Kịch bản 2 (`3` lượt chạm tay) | **NOT MEASURED / NOT VERIFIED** | Không có thiết bị Android vật lý (`0` máy kết nối qua `adb`); không suy diễn số đo emulator thành kết quả máy thật |

---

# 2. Môi trường thực thi và xác minh toàn vẹn dữ liệu

## 2.1. Môi trường kiểm chứng (`3f65e57`)

| Thành phần | Giá trị thực tế |
| --- | --- |
| Máy chủ (Host) | Windows 11 (`win32`), Flutter `3.50.2` (`7ba05ddf9b`), Dart `3.14.2`, Python `3.14.0`, OpenJDK `25.0.3` |
| Emulator Android | AVD `Pixel_6` (`emulator-5554`), `sdk_gphone16k_x86_64`, Google, Android `17` (SDK `37`), ABI `x86_64`, SwiftShader headless; `airplane_mode_on=1`, `wifi_on=0`, `mobile_data=0` |
| APK Harness (`--profile`, `android-x64`) | `ai14-verify-profile-x64.apk` (`168.680.695` bytes), SHA-256 `CB747C4F33FE6C915B69EB7AD8A3B4038A51A5BBAA5EE4E6A2E238060B16ADC3` |
| APK Ứng dụng ExMa chính (`--profile`, `android-x64`) | `exma-main-profile-x64.apk` (`175.824.119` bytes), SHA-256 `EE07D023B7BEB507B065164207A7152A1294400EBA2709681D53F86130829AD5` |
| Thiết bị Android vật lý | **0 thiết bị** (`adb devices -l` trống) |
| Bảo toàn hiện vật cũ | Giữ nguyên chỉ đọc 100% `tmp/ai14-10receipts-20261217/`, `tmp/ai14-7bd98c8-20261217/`, `tmp/ai14-benchmark-20261217/` trong worktree `exma-ai14`, và dữ liệu `Frozen30` gốc chỉ đọc trong worktree song song `D:\vscode\exma-ai-template3\tmp\` (không chỉnh sửa worktree `exma-ai-template3`) |

## 2.2. Xác minh SHA-256 đầu vào bất biến (`Frozen30` & `Curated10`)

Toàn bộ `6/6` tệp đầu vào `Frozen30` khớp 100% SHA-256 với mốc `D:\vscode\exma-ai-template3\tmp\ai-ext-20261212\final-inputs.log` (4 tệp dữ liệu nằm chỉ đọc tại worktree `exma-ai-template3`, 2 tệp cấu hình/evaluator nằm trong worktree hiện tại `exma-ai14`):

| Tệp đầu vào bất biến (chỉ đọc) | Vị trí thực tế trên đĩa | SHA-256 |
| --- | --- | --- |
| `captures-ocr-only.json` | `D:\vscode\exma-ai-template3\tmp\p06-native-retest-20261209\captures-ocr-only.json` | `AD9BA82FD60C34C05568855472CF9032802716CD98709B01AD2FABDD6F357394` |
| `frozen-labels.json` | `D:\vscode\exma-ai-template3\tmp\receipts-real\phase02c-20261204-135330\frozen-labels.json` | `BE4802B6086C36BD5BF3B884962A4C430D7F5FC40DB9D2F5F39528D8E3B3BE69` |
| `identity-anchors.json` | `D:\vscode\exma-ai-template3\tmp\receipts-real\phase02c-20261204-135330\identity-anchors.json` | `6D3D6E82F087268BECED46A9D63E36885ABBDC60B5358B41174866777009B04F` |
| `manifest.csv` | `D:\vscode\exma-ai-template3\tmp\receipts-real\input\manifest.csv` | `6EBA83EFC437AE438ACEDD37FB34A646F4E6A6F3A4211FDD19EC7CBA236DDF05` |
| `category_keywords.json` | `D:\vscode\exma-ai14\src\mobile_app\assets\config\category_keywords.json` | `D9E09CBE9E38267A237364DD97416CFE618CBCDDD231923384813CDBE6DB9D3A` |
| `evaluator.py` | `D:\vscode\exma-ai14\src\mobile_app\tool\ai\receipt_lab\evaluation\evaluator.py` | `C623F30C8632F9A14F0BFFF7A2281E4A957CB7153F56E622EF1FD7023ED2150A` |

Bộ `Curated10` (`tmp/ai14-10receipts-20261217/`): **`10/10` ảnh JPEG gốc khớp SHA-256 với `manifest.json`**, `0/10` trùng lặp SHA-256 hay nội dung với `Frozen30`; nhãn `ground_truth.json` giữ nguyên bản rà soát `v2-20261218-gt-audit` (`30` dòng GT, bản đầu `ground_truth.v1_initial.json` bảo toàn nguyên vẹn).

---

# 3. Kết quả kiểm thử hệ thống tích hợp & kiểm chứng độc lập `DP15A` (`3f65e57`)

## 3.1. Bộ kiểm thử tự động trên phiên bản đồng bộ `3f65e57`

| Lệnh kiểm chứng | Phạm vi | Kết quả | Thời gian |
| --- | --- | --- | --- |
| `flutter analyze --no-pub` | Toàn bộ `src/mobile_app` | **0 issues** | `40,7 s` |
| `flutter test --no-pub -j 1 test/ai/ test/features/ocr/` | Toàn bộ AI (`AI11`, `AI12`, `AI13-A/B`, parser, correction memory, batch) & OCR | **436/436 PASS** | `1m 33s` |
| `flutter test --no-pub -j 1 @suites` | `QuickSplit`, `BillEditor`, inline allocation, `FE2/FE8`, cache, `RemoteBillRepository`, `Groups/InviteCode`, `AccountReadCache`, `DP15A`, `Auth`, `Router`, `SmallScreen UX`, `Guest SQLite/Sync`, `Home/Shell`, `DP-Q1` | **279/279 PASS** | `1m 39s` |
| `flutter test --no-pub -j 1` | Toàn bộ bộ test Flutter (chạy tuần tự trên SHA cuối cùng) | **797/797 PASS** (`0` fail, `0` skip) | `4m 04s` |
| `python -m unittest discover -s tool/ai/receipt_lab/evaluation -p "test_*.py" -v` | Bộ kiểm thử `evaluator.py` & adapter | **28/28 PASS** | `0,008 s` |
| `flutter build apk` với hai entry point bên dưới | Biên dịch AOT APK ExMa chính & APK harness | **PASS** (`167,7 MB` / `160,9 MB`) | `66,0 s` / `70,8 s` |

### Chạy lại bộ hồi quy và build APK (PowerShell)

Chạy từ `src/mobile_app` tại `3f65e57`. Danh sách dưới đây được dựng lại theo phạm vi đã báo cáo. Đối chiếu với `test-regression-targeted.log` ở mục 9 nếu cần xác nhận chính xác từng tệp của lần đo gốc.

```powershell
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'pub get failed' }
$suites = @(
  'test/app/router_guard_test.dart'
  'test/app/ux_journeys_small_screen_test.dart'
  'test/core/session_refresh_test.dart'
  'test/core/storage/account_read_cache_test.dart'
  'test/features/auth/auth_flow_test.dart'
  'test/features/bills/fe2_flow_test.dart'
  'test/features/bills/fe8_flow_test.dart'
  'test/features/bills/inline_allocation_test.dart'
  'test/features/bills/quick_split_test.dart'
  'test/features/bills/refactor_cache_and_screens_test.dart'
  'test/features/bills/remote_bill_repository_test.dart'
  'test/features/bills/ux_bills_nav_and_sync_test.dart'
  'test/features/groups/fe3_groups_claims_test.dart'
  'test/features/groups/invite_code_test.dart'
  'test/features/guest/guest_debts_flow_test.dart'
  'test/features/guest/guest_sqlite_test.dart'
  'test/features/home/home_and_shell_test.dart'
  'test/features/home/pair_debt_test.dart'
)
flutter test --no-pub -j 1 @suites
```

Build ứng dụng cho emulator x64. Lưu riêng APK ứng dụng trước khi build harness vì hai lần build dùng chung đường dẫn đầu ra.

```powershell
flutter build apk --profile --no-pub --target-platform android-x64 -t lib/main.dart
if ($LASTEXITCODE -ne 0) { throw 'App build failed' }
Copy-Item build/app/outputs/flutter-apk/app-profile.apk build/app/outputs/flutter-apk/exma-profile.apk
```

Harness gốc và dữ liệu đo chỉ có trong thư mục cục bộ của tác giả (mục 9). Để chạy lại, lấy bộ harness cùng các tệp phụ thuộc từ tác giả qua kênh nội bộ, đặt tại đường dẫn dưới đây tính từ gốc repo. Nếu thiếu bộ này, chỉ xác minh được bản build ứng dụng. Không dùng APK ứng dụng để thay thế kết quả harness.

```powershell
$target = '../../tmp/ai14-verify-3f65e57/emulator/ai14_emulator_harness.dart'
if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { throw 'Missing AI14 harness' }
flutter build apk --profile --no-pub --target-platform android-x64 -t $target
```

## 3.2. Xác minh tích hợp AI13-A / AI13-B với Router thật (`lib/app/router.dart`)

Đã rà soát trực tiếp [router.dart](../../../src/mobile_app/lib/app/router.dart) và xác minh qua `ocr_quicksplit_handoff_test.dart` (sử dụng trực tiếp `createBillRouter`):
- `/bills/:id/ocr` chỉ bật `allowQuickTotal` khi `id == 'new'`, có `?quickTotal=1` **và** `extra` đúng hợp đồng `({CorrectionScope? memoryScope, bool allowBatch})` từ `BillEditorScreen`; URL trần `/bills/new/ocr?quickTotal=1` và sửa nháp cũ `/bills/:existingId/ocr` đều từ chối bật Quick Total.
- Luồng `/bills/new?ocr=1` → `OcrScanScreen` → `OcrReviewScreen` (chỉnh tổng, chọn phạm vi `GROUP`/`DIRECT`/`PERSONAL`) → `/bills/quick` (`QuickOcrInput`) giữ nguyên nháp chưa tự lưu/chốt, đính kèm ảnh khi xác nhận, hoặc giải phóng bản sao ảnh đúng 1 lần khi hủy.
- Nhánh hóa đơn từng món (`applyOcrPayload`), bảo vệ chỉnh sửa chưa lưu khi hủy/lỗi mạng/đăng nhập lại, phục hồi lỗi đính kèm ảnh cục bộ không tạo nháp trùng, và cô lập phiên (`A → B`, `A → logout → A`) đều đạt kiểm thử.

## 3.3. Kiểm chứng độc lập bản vá `DP15A` legacy logout (PR `#55` — `183bfec`)

- **Phát hiện ban đầu:** Trong `SecureTokenStore` trước PR `#55`, nếu quá trình logout bị ngắt ngay sau khi xóa `exma_session_v1` và trước khi xóa các khóa legacy (`exma_access_token`, `exma_refresh_token`, `exma_cached_session_user`), khởi động lại ngoại tuyến có thể đọc fallback khóa cũ và phục hồi tài khoản cũ.
- **Đối chiếu mã nguồn PR `#55` (`9fd004d`, `64ec765` trong [secure_token_store.dart](../../../src/mobile_app/lib/core/storage/secure_token_store.dart)):**
  1. `writeSession()` (khi đăng nhập tài khoản mới) dọn ngay 3 khóa legacy sau khi ghi `exma_session_v1` (`cleanLegacyKeysAfterCommit: true`).
  2. `clearAccessToken()` (khi logout) ghi tombstone `'{}'` vào `exma_session_v1` **trước** rồi mới xóa lần lượt toàn bộ 3 khóa legacy (không dừng sớm khi một khóa lỗi).
  3. `_readSessionMapInternal()` kiểm tra `if (raw != null)` trên `exma_session_v1` và **không bao giờ fallback** sang khóa legacy một khi `exma_session_v1` tồn tại (kể cả `'{}'`).
  4. Nhánh dự phòng khi ghi tombstone thất bại chỉ xóa `exma_session_v1` sau khi xác nhận khóa legacy đã xóa/vắng mặt; nếu khóa legacy vẫn còn thì ném lỗi giữ nguyên `exma_session_v1` thay vì rơi về tài khoản cũ.
- **Chạy tái hiện độc lập trên `3f65e57` (không sửa mã nguồn auth):**
  - Chạy nguyên bản harness gốc (`tmp/audit-20261230-dp15a-legacy/legacy_logout_test.dart` khôi phục từ worktree `exma-ai13b`): lỗi `Null check operator used on a null value` tại `storage.atDelete!` vì PR `#55` **không còn gọi `delete('exma_session_v1')`** ở đường logout bình thường.
  - Chạy bản harness điều chỉnh hạ tầng bắt mọi snapshot sau từng lệnh `write`/`delete` (`tmp/ai14-verify-3f65e57/dp15a-audit/legacy_logout_adapted_test.dart`): **4/4 kịch bản PASS (13/13 snapshot gián đoạn)** — gồm (1) luồng gốc A → login B → logout B, (2) legacy A còn sót do lỗi xóa lúc login B → logout B bị ngắt ở từng bước, (3) logout trực tiếp từ legacy A bị ngắt ở từng bước, (4) nhánh dự phòng khi ghi tombstone thất bại. Mọi snapshot đều khởi động lại ngoại tuyến ở trạng thái `unauthenticated`, `userId=null`, `access=null`, `refresh=null`, `cachedUser=null`.
- **Kết luận độc lập:** **CLOSED** (đã khắc phục triệt để, không phát hiện hồi quy).

---

# 4. Benchmark `Frozen30` và dữ liệu text tổng hợp (`3f65e57`)

## 4.1. `Frozen30` (`30/30` ảnh — Text/Geometry Replay trên `captures-ocr-only.json` bất biến)

> **Lưu ý phương pháp:** `Frozen30` chạy bằng `replay_geometry.dart` + `evaluator.py` trên cùng bộ capture OCR cố định để đo ổn định tầng `LayoutReceiptParser + KeywordCategoryClassifier` giữa các commit — **không** chạy lại ML Kit từ ảnh.

| Chỉ số (`main_originals`, `30` hóa đơn) | Trước `AI13` (`5f40dc6`) | `AI13` trước vá (`75e325a`) | `AI13` sau vá (`7bd98c8`) | Bản tích hợp hiện tại (`3f65e57`) | Chênh lệch (`3f65e57` vs `5f40dc6`/`7bd98c8`) |
| --- | --- | --- | --- | --- | --- |
| **TP / FP / FN** | `78 / 66 / 22` | `77 / 67 / 23` | `78 / 66 / 22` | **`78 / 66 / 22`** | **`0` (khớp 100%)** |
| **Precision / Recall / F1** | `54,17% / 78,00% / 63,93%` | `53,47% / 77,00% / 63,11%` | `54,17% / 78,00% / 63,93%` | **`54,17% / 78,00% / 63,93%`** | **`0`** |
| **N / Q / P / T exact (`visible` E2E)** | `18/95` · `38/98` · `53/99` · `46/94` | `17/95` · `38/98` · `53/99` · `46/94` | `18/95` · `38/98` · `53/99` · `46/94` | **`18/95` · `38/98` · `53/99` · `46/94`** | **`0`** |
| **Full-row exact / Available-row exact** | `10/88 (11,36%)` · `13/100 (13,00%)` | `10/88` · `13/100` | `10/88` · `13/100` | **`10/88 (11,36%)` · `13/100 (13,00%)`** | **`0`** |
| **Metadata: Merchant / Ngày / Tổng in** | `0/29` · `6/26` · `18/28 (64,29%)` | `0/29` · `6/26` · `18/28` | `0/29` · `6/26` · `18/28` | **`0/29` · `6/26` · `18/28 (64,29%)`** | **`0`** |
| **Wrong populated P/T (`visible`)** | `0` (`abs_err = 0`) | `0` (`abs_err = 0`) | `0` (`abs_err = 0`) | **`0` (`abs_err = 0`)** | **`0`** |
| **Missing / Missed-item money fields** | `50` / `44` | `50` / `44` | `50` / `44` | **`50` / `44`** | **`0`** |
| **Review warning recall / precision** | `92,37%` / `95,28%` (`10` silent-wrong) | `92,37%` / `95,28%` | `92,37%` / `95,28%` | **`92,37%` / `95,28%` (`10` silent-wrong, `9` chỉ sai tên)** | **`0`** |

- **Phân tách theo độ khó trên `Frozen30` (`3f65e57`):**
  - `easy`: `TP=17, FP=1, FN=0` (`P=94,44%`, `R=100,00%`, `F1=97,14%`), tổng in đúng `7/8 (87,50%)`.
  - `medium`: `TP=25, FP=35, FN=3` (`P=41,67%`, `R=89,29%`, `F1=56,82%`), tổng in đúng `7/11 (63,64%)`.
  - `hard`: `TP=36, FP=30, FN=19` (`P=54,55%`, `R=65,45%`, `F1=59,50%`), tổng in đúng `4/9 (44,44%)`.
- **Các ca lỗi đại diện trên `Frozen30`:**
  - `id=26` (`hard`): `TP=0, FP=0, FN=15` (`failedNoItems`, không đọc được tổng in `464.549 đ`) — bố cục khó/nhiễu nặng khiến bảng không tạo được anchor cột.
  - `id=30` (`hard`): `TP=4, FP=13, FN=0` (`partialReviewRequired`, thiếu tổng `149.585 đ`) — nhiều dòng phụ/khuyến mãi lọt vào vùng món.
  - `id=13` (`medium`): `TP=1, FP=9, FN=3` (nhưng đọc đúng tổng in `321.016 đ` — phù hợp nhánh **Quick Total**).
  - `id=12` (`medium`): `TP=5, FP=7, FN=0` (thiếu tổng `327.642 đ`, tên món dài bị rớt dấu/ký tự OCR).
- **Dữ liệu text tổng hợp (`evaluate_receipts.dart evaluation`, `30` mẫu text, `0` ảnh thật, tại `3f65e57`):** `name=37/40`, `unit/Q/P/T=38/40`, `header=30/30`, `classifier=38/39`, `parser_p95=524 µs`, `classifier_p95=24 µs`.

---

# 5. Benchmark `Curated10` trên Android Emulator `Pixel_6` (`3f65e57`, `--profile` AOT, offline)

## 5.1. Nguồn dữ liệu, thiên lệch chọn mẫu & giới hạn Ground Truth

- **Nguồn:** `10` ảnh JPEG hóa đơn tiếng Việt từ bộ công khai HuggingFace [`DThai/mcocr-test`](https://huggingface.co/datasets/DThai/mcocr-test) (MC-OCR 2021), lưu cục bộ trong thư mục ignored `tmp/ai14-10receipts-20261217/` (không commit ảnh gốc hay thông tin nhạy cảm). Đã kiểm tra không trùng `Frozen30` ở cả SHA-256 lẫn nội dung hóa đơn.
- **Thiên lệch chọn mẫu:** Bộ `Curated10` được chọn lọc ảnh rõ nét, thẳng đứng và **không phải tập holdout ngẫu nhiên**; không đại diện cho mọi hóa đơn nhăn, mờ, nghiêng nặng hay thiếu sáng ngoài thực tế.
- **Giới hạn & nghi ngờ Ground Truth (`ground_truth.json`, bản `v2-20261218-gt-audit` — giữ nguyên không sửa thầm lặng):**
  - `R01` (`R01_aozora_sushi.jpg`): đã xác minh ảnh sắc nét, POS in gốc thiếu dấu (`needs_user_confirmation: false`).
  - **`R02` (`R02_dimsum_corner.jpg`) — còn gắn cờ `needs_user_confirmation: true`:** vệt trắng dọc đầu in nhiệt cắt qua chữ số `0` cuối của cả 6 dòng `Đơn giá` → giữ `unit_price_vnd = null` (`unreadable`), không tự suy đoán.
  - **`R06` (`R06_cafe_cj_building.jpg`) — còn gắn cờ `needs_user_confirmation: true`:** ngón tay chạm mép chữ `'F'` (`Fruit Garden Fresh 1`), không có cột `SL` nên số `'1'` mơ hồ giữa cỡ bánh và số lượng → giữ `quantity = null` (`unreadable`).
  - **`R10` (`R10_uniqlo.jpg`) — còn gắn cờ `needs_user_confirmation: true`:** món 2 (`NỮ ÁO NGỰC`) in cả giá gốc (`499.000 đ`), giảm giá trực tiếp (`-100.000 đ`) và thành tiền sau giảm (`399.000 đ`), khối tổng in `[Chiết khấu = 100,000]` và `Tổng cộng = 1.095.000 đ`. Mặc định chấm `net = 399.000 đ`; kiểm tra độ nhạy với quy ước `gross = 499.000 đ` cho **`0` khác biệt trên toàn bộ chỉ số** tại `3f65e57` vì parser rớt cả `5/5` món của `R10`.

## 5.2. Kết quả từng ảnh (`Pixel_6` offline, `--profile` AOT tại `3f65e57`)

| ID | Thời gian tổng (Prep / OCR / Parse) | Bảo toàn byte gốc | Tổng in: Pred vs GT | Tổng dòng (`computed`) | Món: TP / FP / FN (GT) | Cờ GT / Lỗi chính |
| --- | --- | --- | --- | --- | --- | --- |
| `R01` *(cold)* | `9,900 s` (`5,305 / 4,585 / 0,005 s`) | `OK` | `null` vs `328.000` | `0 đ` | `5 / 4 / 1` (`6`) | Cột giá tách khối; bỏ trống tiền (`needsReview=true`), rớt món 1 |
| `R02` | `3,536 s` (`0,646 / 2,873 / 0,005 s`) | `OK` | `null` vs `292.000` | `0 đ` | `6 / 4 / 0` (`6`) | **GT cần xác nhận**; bắt đủ `6/6` tên & SL, lệch band cột tiền |
| `R03` | `1,867 s` (`0,151 / 1,655 / 0,060 s`) | `OK` | `null` vs `168.000` | **`168.000 đ` (khớp)** | `3 / 6 / 0` (`3`) | `3/3` món đúng 100% (`needsReview=false`); `6` FP header/tổng đều gắn cờ rà |
| `R04` | `2,556 s` (`0,879 / 1,674 / 0,001 s`) | `OK` | **`58.000` (khớp)** | `0 đ` | `2 / 1 / 0` (`2`) | Đúng tổng in `58.000 đ` + `2/2` tên & đơn giá; thiếu SL/thành tiền (gắn cờ rà) |
| `R05` | `2,886 s` (`0,194 / 2,687 / 0,003 s`) | `OK` | `null` vs `64.000` | `0 đ` | `1 / 5 / 0` (`1`) | Bắt tên món; cột tiền tiếng Anh (`Amount`/`Total VND`) tách band; `5` FP header |
| `R06` | `2,031 s` (`0,203 / 1,825 / 0,002 s`) | `OK` | `null` vs `420.000` | `0 đ` | `1 / 0 / 0` (`1`) | **GT cần xác nhận**; `0` FP, tiền `420,000` & `TOTAL` không ghép vào hàng |
| `R07` | `1,227 s` (`0,098 / 1,126 / 0,001 s`) | `OK` | **`63.000` (khớp)** | `0 đ` | `1 / 3 / 1` (`2`) | Đúng tổng in `63.000 đ`; món 2 mất tên thành `FP+FN`, `1` FP dòng tổng (đều gắn cờ rà) |
| `R08` | `1,918 s` (`0,242 / 1,668 / 0,006 s`) | `OK` | `null` vs `13.000` | **`13.000 đ` (khớp)** | `1 / 3 / 0` (`1`) | Đúng `1 × 13.000 = 13.000`; `2` dòng tổng OCR lỗi chữ thành FP có cờ rà |
| `R09` | `1,984 s` (`0,084 / 1,887 / 0,012 s`) | `OK` | `null` vs `45.280` | `0 đ` | `3 / 11 / 0` (`3`) | Bắt đủ `3/3` tên thuốc; dòng `Lô/HSD` tạo `11` FP (`100%` gắn `needsReview=true`) |
| `R10` | `2,240 s` (`0,569 / 1,665 / 0,005 s`) | `OK` | `null` vs `1.095.000` | `0 đ` | `0 / 8 / 5` (`5`) | **GT cần xác nhận**; bố cục mã vạch trên–tên dưới rớt cả `5` món; `3` FP điền `unit_price=1` có cờ rà |

## 5.3. Tổng hợp `Curated10` và so sánh với mốc lịch sử `7bd98c8`

| Chỉ số (`Curated10`, `10` ảnh, `30` dòng GT) | Lịch sử `7bd98c8` (`--debug`) | Hiện tại `3f65e57` (`--profile` AOT) | Nhận xét so sánh |
| --- | --- | --- | --- |
| **OCR thành công / Bảo toàn byte gốc / OpenCV warp** | `10/10` · `10/10` · `0/10` | **`10/10` · `10/10` · `0/10`** | Khớp 100% |
| **TP / FP / FN** | `23 / 45 / 7` | **`23 / 45 / 7`** | `0` khác biệt độ chính xác |
| **Precision / Recall / F1** | `33,82% / 76,67% / 46,94%` | **`33,82% / 76,67% / 46,94%`** | `0` khác biệt |
| **Tên exact / folded / SL / Đơn giá / Thành tiền** | `9/30` · `12/30` · `14/28` · `6/14` · `5/30` | **`9/30` · `12/30` · `14/28` · `6/14` · `5/30`** | `0` khác biệt |
| **Tổng in đúng / Tổng dòng đúng** | `2/10` · `2/10` | **`2/10` · `2/10`** | `0` khác biệt |
| **Tiền điền sai trên TP (`visible` / `absent`)** | `0 / 0` | **`0 / 0`** | An toàn tiền tệ giữ nguyên |
| **FP có điền tiền (gắn cờ `needs_review`)** | `8/45` (`8/8` gắn cờ) | **`8/45` (`8/8` gắn cờ)** | `65/68` dòng gắn cờ; `3/3` dòng không cờ đều đúng 100% |
| **Độ trễ `process-cold` (`R01`)** | `30,430 s` (`parse 3,91 s`) | **`9,900 s` (`parse 0,005 s`)** | Nhanh hơn `3,1×` ở chế độ AOT `--profile` |
| **Độ trễ `warm` (`R02`–`R10`, `n=9`) — Tổng** | `min 1,277 s · med 1,673 s · mean 3,155 s · max 14,302 s` | **`min 1,227 s · med 2,031 s · mean 2,249 s · max 3,536 s`** | Đuôi `max` giảm `4×` (`14,30 s → 3,54 s`); trung bình giảm `29%` |
| **Độ trễ `warm` (`R02`–`R10`, `n=9`) — Chỉ OCR** | *(không tách bảng)* | **`min 1,126 s · med 1,674 s · p95/max 2,873 s`** | `parse` AOT chỉ còn `1–60 ms` (`median 5 ms`) |

> **Đánh giá trung thực:** OCR offline an toàn về tiền (`0` ô tiền điền sai trên dòng TP; `100%` các dòng FP mang số tiền đều bị gắn cờ `needs_review = true`), nhưng tỷ lệ tự điền thành tiền (`5/30`) và tổng in (`2/10`) trên bố cục lạ còn thấp và tạo nhiều FP (`45`). OCR chỉ là công cụ điền nháp hỗ trợ người dùng rà soát/xóa nhanh hoặc chuyển **Quick Total** xác nhận tay (đúng thiết kế `HD05` & `AI13`).

---

# 6. Hiệu năng và hành vi mạng của `AI11` và `AI12` (`3f65e57`)

Tất cả phép đo độ trễ dưới đây được chạy **cô lập hoàn toàn**, không chạy song song với test hoặc build khác.

## 6.1. `AI12` — Vietnamese Quick Expense Parser (mục tiêu `< 5 ms`, `0 HTTP`)

| Môi trường (`3f65e57`, `n=1.000` mẫu/lượt + `noisyInput`) | `cold_ms` | `mean_ms` | `p50_ms` | `p95_ms` | `p99_ms` | `max_ms` | `noisy_ms` | Đánh giá vs `< 5 ms` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| **Windows Host AOT** (`dart compile exe`, Run 1) | `1,369` | `0,104` | `0,082` | `0,291` | `0,301` | `0,483` | `1,007` | **PASS** (mọi chỉ số `< 5 ms`) |
| **Windows Host AOT** (`dart compile exe`, Run 2) | `1,270` | `0,105` | `0,083` | `0,289` | `0,312` | `0,451` | `0,903` | **PASS** (mọi chỉ số `< 5 ms`) |
| **Windows Host AOT** (`dart compile exe`, Run 3) | `1,286` | `0,107` | `0,084` | `0,294` | `0,310` | `0,423` | `0,881` | **PASS** (mọi chỉ số `< 5 ms`) |
| **Android `Pixel_6` Emulator AOT** (`--profile`, offline) | `12,872` | `0,140` | `0,106` | `0,296` | `0,401` | `9,857` | `1,062` | **Steady-state PASS** (`p99=0,401 ms`); `cold`/`max` vượt `5 ms` *(giả thuyết do jitter lập lịch/GC trên emulator)* |

## 6.2. `AI11` — Cached Fuzzy Beneficiary Suggester (mục tiêu `< 20 ms`, `0 HTTP`)

Kịch bản chuẩn từ `test/ai/ai11_cached_fuzzy_suggester_test.dart`: `100` hóa đơn đã chốt trong SQLite `account_read_cache`, truy vấn batch `20` món (`10` tên phân biệt: khớp `10/20`; `300` tên phân biệt + `BILL_LIST`: khớp `12/20`), `20` lượt cold (xóa projection bộ nhớ trước mỗi lượt) và `20` lượt warm.

| Môi trường & cấu hình (`3f65e57`) | `http_calls` | `first_ms` | `cold_median_ms` | `cold_p95_ms` | `cold_max_ms` | `warm_median_ms` | `warm_p95_ms` | `warm_max_ms` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Host Dart VM JIT** (`sqflite_common_ffi`, `10` tên, 3 lượt) | **`0`** | `34,20–36,02` | `9,97–10,63` | **`14,72–15,57`** | `34,20–36,02` | `1,82–1,89` | **`2,17–2,50`** | `2,61–2,71` |
| **Host Dart VM JIT** (`sqflite_common_ffi`, `300` tên, Run 1) | **`0`** | `31,18` | `15,95` | `30,85` | `31,18` | `3,64` | **`5,35`** | `10,38` |
| **Host Dart VM JIT** (`sqflite_common_ffi`, `300` tên, Run 2–3) | **`0`** | **`18,58–18,86`** | `15,40–15,63` | **`18,80–19,09`** | `24,66–25,44` | `3,36–3,38` | **`4,72–6,40`** | `8,73–8,86` |
| **Android `Pixel_6` Emulator AOT** (`--profile`, `sqflite`, `10` tên) | **`0`** | `38,566` | `15,420` | `27,615` | `38,566` | `7,948` | `23,796` | `24,965` |
| **Android `Pixel_6` Emulator AOT** (`--profile`, `sqflite`, `300` tên) | **`0`** | `87,824` | `26,125` | `87,824` | `207,462` | `14,367` | `20,991` | `56,981` |

- **Tóm tắt bằng chứng đo được và giả thuyết nguyên nhân (chưa cô lập bằng profiling sâu):**
  1. **`0 HTTP` đạt tuyệt đối (`0` yêu cầu mạng)** trong cả host tests lẫn emulator Android (ép chặn bằng `_ForbidHttpApiClient` và Airplane Mode).
  2. **Số đo vượt ngưỡng `20 ms` trên host cô lập:** Mặc dù `warm p95` thấp (`2,17–2,50 ms` ở `10` tên; `4,72–6,40 ms` ở `300` tên), cấu hình **`300` tên ghi nhận `cold p95 = 30,85 ms` ở Run 1 và `cold max = 24,66–31,18 ms` qua cả 3 lượt** (`cold p95` ở Run 2–3 là `18,80–19,09 ms`), còn cấu hình `10` tên có `first_ms / cold max = 34,20–36,02 ms`. **Giả thuyết:** phần trội ở lần gọi đầu (`first_ms` trên `names=10`, chạy trước `names=300` trong cùng isolate) và dao động đuôi cold nhiều khả năng chịu ảnh hưởng bởi chi phí biên dịch JIT ban đầu của Dart VM và tải lập lịch máy chủ, nhưng chưa được tách biệt định lượng bằng profiler.
  3. **Số đo vượt ngưỡng `20 ms` trên Android Emulator `Pixel_6` (`--profile` AOT):** `warm median` dưới `20 ms` (`7,95 ms` và `14,37 ms`), nhưng `cold p95` (`27,615 ms` / `87,824 ms`), `cold max` (`38,566 ms` / `207,462 ms`) và `warm p95` (`23,796 ms` / `20,991 ms`) đều vượt `20 ms`. **Giả thuyết:** ngoài chi phí thực tế khi đọc và giải mã JSON `100–200` bản ghi SQLite lúc cache nguội, độ trễ đuôi trên emulator có thể chịu ảnh hưởng của IPC method channel `sqflite`, I/O đĩa ảo và lập lịch AVD `x86_64`; cần đo kiểm chứng trên điện thoại Android thật ở mốc M3 để tách rõ nguyên nhân.

---

# 7. Kiểm chứng tiền xử lý ảnh độ phân giải cao, luồng đầu-cuối & Smoke Test trên Emulator `Pixel_6`

Toàn bộ chạy ngoại tuyến (`airplane=1`, `wifi=0`, `mobile_data=0`) trên APK `--profile` (AOT) của commit `3f65e57`.

## 7.1. Tiền xử lý ảnh `> 1600 px`, xoay EXIF và xử lý ảnh hỏng (mẫu tổng hợp trên Emulator)

> **Lưu ý trung thực:** `H01`–`H03` là các ảnh kiểm thử tổng hợp tạo từ `R03`/`R01` nhằm kích hoạt trực tiếp các nhánh Kotlin trong `ReceiptImageDecode.kt` và `ReceiptMlKitPlugin.kt` trên Android — **không phải ảnh chụp từ camera điện thoại vật lý**.

| Mẫu | Mô tả đầu vào | Kích thước OCR thực tế (`ocr_geometry_size`) | Rộng `<= 1600 px` | Bảo toàn byte ảnh gốc | Kết quả OCR & parse | Thời gian |
| --- | --- | --- | --- | --- | --- | ---: |
| `H01` | `2400×2400` JPEG đứng (từ `R03`, `795.603` bytes) | **`1600 × 1600`** | **PASS (`true`)** | **PASS (`true`)** | `ocr_success=true`, `computed_total=168.000 đ` (khớp GT) | `11,757 s` |
| `H02` | `3036×2048` JPEG xoay 90° + EXIF `Orientation=6` (đứng `2048×3036`, từ `R01`, `453.360` bytes) | **`1024 × 1518`** *(xoay đứng đúng + `inSampleSize=2`)* | **PASS (`true`)** | **PASS (`true`)** | `ocr_success=true`, `8` dòng món đọc được | `1,343 s` |
| `H03` | `39` bytes dữ liệu hỏng không phải JPEG | `null` | `N/A` | **PASS (`true`)** | `ocr_success=false`, `error_code=imageUnreadable` (không crash) | `0,018 s` |

## 7.2. Kiểm chứng 3 luồng đầu-cuối trên Android SQLite & Smoke Launch APK chính

| Luồng kiểm chứng (`Pixel_6` offline, `--profile` AOT) | Kết quả thực tế | Thời gian tự động (không gồm thao tác gõ/chạm người dùng) |
| --- | --- | ---: |
| **Workflow 1 — Quick Total E2E (`R04`, `58.000 đ`)** (`prepareBatch` → ML Kit → `OcrReviewController.toQuickTotalPayload` → `BillEditorController.seedQuickTotal` → `GuestBillRepository` SQLite + `SqliteLocalBillImageStore` → `submit(confirm: true)`) | **PASS** — `confirmed_status=confirmed`, `confirmed_total=58.000 đ`, `attached_image_persisted=true`, `original_bytes_intact=true`, `error=null` | `1,565 s` |
| **Workflow 2 — Itemized OCR → Xóa `6` dòng nhiễu → Phân bổ + Giảm giá `10%` (`R03`, `168.000 đ`)** (`prepareBatch` → ML Kit → xóa `6` dòng `needsReview` → `applyOcrPayload` → gán 2 riêng + 1 chung, giảm `16.800 đ` → `submit(confirm: true)`) | **PASS** — `kept_items=3`, `subtotal=168.000 đ`, `discount=16.800 đ`, `confirmed_total=151.200 đ`, `confirmed_status=confirmed`, `attached_image_persisted=true`, `original_bytes_intact=true` | `2,156 s` |
| **Workflow 3 — Phục hồi lỗi lưu ảnh cục bộ (`R07`, `63.000 đ`)** (tiêm lỗi `_FaultyImageStore` → lưu nháp dừng ở `DRAFT` → gỡ lỗi → `retryAttachImage()` → `submit(confirm: true)`) | **PASS** — giữ nguyên `DRAFT` và `pendingImagePath` khi lỗi; `retryAttachImage=true`; chốt đúng cùng `bill_id` (`new_bills_created=1`, không nhân đôi hóa đơn); `attach_attempts=2` | `1,291 s` |
| **Smoke Launch ứng dụng ExMa chính (`exma-main-profile-x64.apk`)** | **PARTIAL** — cài đặt thành công (`adb install` `Success`), tiến trình còn sống (`PID=12267`), `0` lỗi trong `logcat -s flutter AndroidRuntime`; **tuy nhiên** `main-launch.log` ghi nhận `Warning: Activity not started`, `LaunchState: UNKNOWN (0)` và `Activity: com.android.systemui/com.android.wm.shell.packageupdate.PackageUpdateActivity`. Do đó, sống tiến trình và `logcat` trống chưa đủ xác nhận UI ứng dụng chính đã khởi chạy thành công | — |

---

# 8. Các yêu cầu chỉ đo được trên Android vật lý (`NOT MEASURED` / `NOT VERIFIED`) và tồn đọng M3

## 8.1. Hạng mục bắt buộc điện thoại Android vật lý (không có thiết bị kết nối)

| Yêu cầu theo `taskpackage-v2.2.md` | Trạng thái | Ghi chú trung thực |
| --- | --- | --- |
| Chụp trực tiếp `10` hóa đơn bằng camera Android vật lý (lấy nét tự động, ánh sáng thực tế, giấy nhăn/nghiêng) | **NOT MEASURED** | Không có máy Android vật lý; `Curated10` và `H01`–`H02` chỉ là kiểm chứng trên emulator |
| Kích hoạt thực tế OpenCV perspective warp (`corrected=true`) trên ảnh chụp nghiêng bằng camera thật | **NOT VERIFIED** | `0/10` ảnh phẳng `Curated10` kích hoạt warp; cần ảnh chụp nghiêng ngoài thực tế |
| Độ trễ phần cứng Android thật (ML Kit OCR cold/warm, AI11 SQLite `< 20 ms`, AI12 AOT `< 5 ms`, decode ảnh camera `> 1600 px`) | **NOT MEASURED** | Kết quả emulator `x86_64` SwiftShader không đại diện cho SoC ARM / bộ nhớ flash máy thật |
| Kịch bản 2 máy thật (`3` lượt, `<= 40 s`, `<= 8` chạm điều hướng sau OCR cho 5 món + giảm 10%; `< 15 s` cho ảnh mờ Quick Total từ màn review) | **NOT VERIFIED** | Thời gian `1,57–2,16 s` ở Mục 7.2 là độ trễ controller tự động trên emulator, **không** bao gồm thời gian chạm/gõ người dùng trên thiết bị thật |

## 8.2. Phân tách sẵn sàng AI14 vs Chặn nghiệm thu M3 chính thức

- **Sẵn sàng AI14 (trong giới hạn môi trường hiện có):** **SẴN SÀNG REVIEW** — toàn bộ 7 PR cá nhân đã hợp nhất, `0` lỗi phân tích tĩnh, `797/797` kiểm thử Flutter đạt, `0` hồi quy trên `Frozen30`/`Curated10`, `DP15A` legacy logout đã xác nhận độc lập `CLOSED`, và kiểm chứng đầy đủ trên Android Emulator `Pixel_6` chế độ `--profile` ngoại tuyến. Không phát hiện hồi quy mới trong phạm vi AI/OCR cần vá mã sản phẩm.
- **Các điểm chặn để ký nghiệm thu M3 chính thức (`docs/git_history/template4/sprint4-acceptance.md`):**
  1. Tại `main@0298843`, #57 (FE15A), #58 (DP15B), #60 (FE15B) và #61 (FE16) đã hợp nhất. Xác nhận DP16, chốt **unified Sprint 4 release SHA** và chạy lại bộ kiểm chứng trên SHA đó. Số liệu tại `3f65e57` chỉ phản ánh lần đo trước.
  2. Thực hiện đo đạc trên **điện thoại Android vật lý** theo đúng quy trình tại [ai_v2_2_preparation_and_protocol.md](ai_v2_2_preparation_and_protocol.md) (10 hóa đơn chụp camera thật, kiểm tra AI11 SQLite cold/warm trên phần cứng thật, và 3 lượt bấm tay Kịch bản 2).
  3. Xác nhận quy ước cuối cùng của nhóm cho `3` ảnh GT còn cờ `needs_user_confirmation` (`R02`, `R06`, `R10`) nếu dùng lại `Curated10` làm tập chuẩn nội bộ.

---

# 9. Danh mục hiện vật cục bộ (đều nằm trong `tmp/`, không commit lên Git)

- **Lần kiểm chứng hiện tại tại `3f65e57` (`tmp/ai14-verify-3f65e57/`):**
  - Kiểm thử tự động & phân tích tĩnh (cùng mã nguồn `3f65e57`): `flutter-analyze.log` (`0` issues), `evaluator-unittest.log` (`28/28`), `test-ai-ocr.log` (`436/436`), `test-regression-targeted.log` (`279/279`), `test-full-sequential.log` (`797/797`).
  - Kiểm chứng độc lập `DP15A`: `dp15a-audit/legacy_logout_original_test.dart`, `original-run.log`, `legacy_logout_adapted_test.dart`, `adapted-run.log` (`4/4 PASS`).
  - Benchmark host: `frozen30-3f65e57-replay.json`, `frozen30-3f65e57-evaluation.json`, `synthetic-text-eval.log`, `ai12-aot-benchmark.log`, `ai11-isolated-benchmark.log`.
  - Kiểm chứng Emulator `Pixel_6` (`--profile` AOT): `emulator/ai14_emulator_harness.dart`, `emulator/run_pixel6_verify.ps1`, `emulator/device-facts.json`, `emulator/ocr10-results.json`, `emulator/curated10-3f65e57-evaluation.json`, `emulator/ai14-emulator-summary.json`, `emulator/flutter-logcat.log`, `emulator/main-launch.log`, `emulator/main-flutter-logcat.log`, `emulator/highres/highres_manifest.json` (và APK cục bộ không commit).
- **Hiện vật lịch sử được bảo toàn nguyên vẹn (`17–18/12/2026` & dữ liệu gốc `Frozen30`):**
  - Worktree `exma-ai-template3` (chỉ đọc, không chỉnh sửa): `D:\vscode\exma-ai-template3\tmp\p06-native-retest-20261209\captures-ocr-only.json`, `D:\vscode\exma-ai-template3\tmp\receipts-real\phase02c-20261204-135330\{frozen-labels,identity-anchors}.json`, `D:\vscode\exma-ai-template3\tmp\receipts-real\input\manifest.csv`.
  - Worktree `exma-ai14`: `tmp/ai14-10receipts-20261217/` (`10` ảnh gốc `R01`–`R10`, `manifest.json`, `ground_truth.v1_initial.json`, `ground_truth.json`, kết quả `7bd98c8` và evaluator `v1`/`v2`), `tmp/ai14-7bd98c8-20261217/` và `tmp/ai14-benchmark-20261217/` (đối chứng `5f40dc6` vs `75e325a` vs `7bd98c8`).
