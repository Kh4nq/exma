---
title: AI14 Preparation & Physical Android Measurement Protocol (Sprint 4 / v2.2)
project: ExMa — Nhóm 08
owner: Nguyễn Phước Khang (24120189 — AI)
status: EMULATOR_AND_INTEGRATION_VERIFIED_AT_3F65E57 (pending physical Android device + final unified M3 release SHA)
---

# AI14 Preparation & Measurement Protocol (`taskpackage-v2.2.md`)

> **Companion protocol for physical Android M3 execution.** Current verified emulator, integration, and benchmark results at `3f65e5786a952ccf350fff002bfb7530f9aab312` are recorded in [`ai_v2_benchmark.md`](ai_v2_benchmark.md). All historical datasets and logs under `D:\vscode\exma-ai14\tmp\` remain preserved read-only. No unmeasured physical-device numbers are fabricated in this document.

## 1. v2.2 Benchmark Report Structure (Target M3 Deliverable)

When Sprint 4 integrates onto a single release-candidate SHA, the final AI14 report will cover:

1. **Identity & Environment**: unified app SHA, backend SHA, Flutter/Dart/Android versions, device model (`adb devices -l`), APK build mode & SHA-256, airplane-mode vs online condition.
2. **Automated Suites (Unified SHA)**: `test/ai/`, `test/features/ocr/`, upstream AOT `quick_expense_parser_test.dart` (preserving the 5 ms AI12 threshold).
3. **Frozen30 Replay (Parser Stability)**: `captures-ocr-only.json` + `replay_geometry.dart` + `evaluator.py` (text/geometry replay; kept separate from native image OCR).
4. **Curated10 Emulator Native OCR (Baseline Reference)**: `Pixel_6` offline emulator results (`7bd98c8`) kept clearly labeled as emulator `x86_64` non-holdout.
5. **10 Real-Camera Receipts on Physical Android**: including receipts with upright `width > 1600 px` exercising `ReceiptImageDecode.kt` resize + EXIF orientation + OpenCV warp.
6. **Controlled AI11 Cache Benchmark (Cold vs Warm)**: Correction Memory / suggestion cache latency (target `< 20 ms` and `0 HTTP`), tracking the earlier JIT cold `P95 > 20 ms` observation separately from AOT/profile measurements.
7. **End-to-End Scenario 2 (`taskpackage-v2.2.md` §6)**: 3 runs on physical Android for itemized 5-item + 10% discount flow (`<= 40 s`, `<= 8 taps` post-OCR) and blurry-receipt Quick Total flow (`< 15 s` from OCR review).

---

## 2. Verified Frozen30 Inventory (`7bd98c8` & Diff Check to `2f4c309`)

### 2.1. Immutable Read-Only Inputs (from `ai_v2_benchmark.md` §2.2)

> **Actual on-disk locations:** The four Frozen30 data files reside read-only in the existing sibling worktree `D:\vscode\exma-ai-template3\tmp\` (not modified); `category_keywords.json` and `evaluator.py` reside in `D:\vscode\exma-ai14\src\mobile_app\`.

| File | Actual On-Disk Path | SHA-256 |
| --- | --- | --- |
| `captures-ocr-only.json` | `D:\vscode\exma-ai-template3\tmp\p06-native-retest-20261209\captures-ocr-only.json` | `AD9BA82FD60C34C05568855472CF9032802716CD98709B01AD2FABDD6F357394` |
| `frozen-labels.json` | `D:\vscode\exma-ai-template3\tmp\receipts-real\phase02c-20261204-135330\frozen-labels.json` | `BE4802B6086C36BD5BF3B884962A4C430D7F5FC40DB9D2F5F39528D8E3B3BE69` |
| `identity-anchors.json` | `D:\vscode\exma-ai-template3\tmp\receipts-real\phase02c-20261204-135330\identity-anchors.json` | `6D3D6E82F087268BECED46A9D63E36885ABBDC60B5358B41174866777009B04F` |
| `manifest.csv` | `D:\vscode\exma-ai-template3\tmp\receipts-real\input\manifest.csv` | `6EBA83EFC437AE438ACEDD37FB34A646F4E6A6F3A4211FDD19EC7CBA236DDF05` |
| `category_keywords.json` | `D:\vscode\exma-ai14\src\mobile_app\assets\config\category_keywords.json` | `D9E09CBE9E38267A237364DD97416CFE618CBCDDD231923384813CDBE6DB9D3A` |
| `evaluator.py` | `D:\vscode\exma-ai14\src\mobile_app\tool\ai\receipt_lab\evaluation\evaluator.py` | `C623F30C8632F9A14F0BFFF7A2281E4A957CB7153F56E622EF1FD7023ED2150A` |

### 2.2. Verified Replay Metrics (`tmp/ai14-7bd98c8-20261217/frozen30-7bd98c8-evaluation.json`)

- **Aggregate (`main_originals`, 30 receipts)**: `TP=78`, `FP=66`, `FN=22` (`Precision=54.17%`, `Recall=78.00%`, `F1=63.93%`).
- **Field accuracy (visible end-to-end)**: `name=18/95 (18.95%)`, `quantity=38/98 (38.78%)`, `unit_price=53/99 (53.54%)`, `line_total=46/94 (48.94%)`.
- **Full-row exact / Available-row exact**: `10/88 (11.36%)` / `13/100 (13.00%)`.
- **Metadata**: `merchant=0/29`, `purchase_date=6/26 (23.08%)`, `total=18/28 (64.29%)`.
- **Money safety**: `wrong_populated_unit_price_or_line_total_fields=0`, `absolute_error_vnd_sum=0`, `missing_money_fields=50`, `missed_item_money_fields=44`.
- **Review warnings**: `127/144` flagged, `known_wrong_predictions=131`, `known_wrong_without_review=10`, `warning_recall=92.37%`, `warning_precision=95.28%`.
- **Regression vs `5f40dc6`**: `0` delta across all `main_originals` metrics.

### 2.3. Code-Identity Check Between `7bd98c8` and AI13-A Draft PR #49 (`2f4c309`)

- `git diff --stat 7bd98c8..2f4c309 -- src/mobile_app/lib/features/smart_ai/ src/mobile_app/android/`:
  - **0 lines changed** in `lib/features/smart_ai/` and Kotlin OCR sources (`ReceiptImageDecode.kt`, `ReceiptMlKitPlugin.kt`, `ReceiptPerspective.kt`).
  - Only `src/mobile_app/android/.gitignore` (`+1`) and `src/mobile_app/android/app/build.gradle.kts` (`+56/-2`) changed via syncing `origin/main@6545aee`.
- **M3 requirement**: Even though parser/OCR sources are unchanged between `7bd98c8` and `2f4c309`, a final Frozen30 replay must still be re-run on the unified post-merge Sprint 4 SHA.

---

## 3. Verified 10-Receipt Dataset & Ground Truth (`Curated10`)

Verified on disk at `D:\vscode\exma-ai14\tmp\ai14-10receipts-20261217\`:

- **Ground Truth revision**: `v2-20261218-gt-audit` (`ground_truth.json`, UTF-8 no BOM, `20,014` bytes; initial draft preserved in `ground_truth.v1_initial.json`, `18,337` bytes).
- **Manifest & image verification**: `10/10` JPEG images exist under `images/`, **`10/10` SHA-256 hashes match `manifest.json`**, `0/10` overlap with `Frozen30`, `30` total GT items.
- **Encoding note**: `device-facts.json` (`333` bytes) has a UTF-8 BOM (`utf-8-sig` required when parsing with Python); all other JSON files in `ai14-10receipts-20261217/` have no BOM.
- **Receipts verified (`10/10`)**:

| ID | Filename | Dimensions | GT Items | Printed Total (VND) | Needs Confirmation | SHA-256 Matches Manifest |
| --- | --- | --- | ---: | ---: | --- | --- |
| `R01` | `R01_aozora_sushi.jpg` | `1024×1518` | 6 | `328,000` | `false` | `true` |
| `R02` | `R02_dimsum_corner.jpg` | `1024×1821` | 6 | `292,000` | **`true`** | `true` |
| `R03` | `R03_ga_dong_quan.jpg` | `1024×1024` | 3 | `168,000` | `false` | `true` |
| `R04` | `R04_tiem_tra_thanh_xuan.jpg` | `768×1024` | 2 | `58,000` | `false` | `true` |
| `R05` | `R05_trung_nguyen_legend.jpg` | `1024×1366` | 1 | `64,000` | `false` | `true` |
| `R06` | `R06_cafe_cj_building.jpg` | `1024×1366` | 1 | `420,000` | **`true`** | `true` |
| `R07` | `R07_pet_yeu_shop.jpg` | `1024×1366` | 2 | `63,000` | `false` | `true` |
| `R08` | `R08_vincommerce.jpg` | `1024×1366` | 1 | `13,000` | `false` | `true` |
| `R09` | `R09_pharmacity.jpg` | `1024×1366` | 3 | `45,280` | `false` | `true` |
| `R10` | `R10_uniqlo.jpg` | `1024×1366` | 5 | `1,095,000` | **`true`** | `true` |

- **Note on `width > 1600 px`**: All `Curated10` images are `768–1024 px` wide (and all `Frozen30` are `<= 1180 px`). None trigger the `maxWidth = 1600` resize branch in `ReceiptImageDecode.kt`.
- **Verified Emulator Native OCR Summary (`curated10-evaluation-v2.json`, `Pixel_6` offline, `7bd98c8`)**:
  - `ocr_success`: `10/10` · `bytes_identical`: `10/10` · `opencv_corrected`: `0/10`.
  - `printed_total_exact`: `2/10` · `computed_equals_gt_total`: `2/10`.
  - Item detection: `TP=23`, `FP=45`, `FN=7` (`Precision=33.82%`, `Recall=76.67%`, `F1=46.94%`).
  - Field accuracy: `name_exact=9/30`, `name_folded=12/30`, `qty=14/28`, `unit_price=6/14`, `line_total=5/30`.
  - Safety: `wrong_money_on_matched=0/0`, `fp_items_with_populated_money=8/45` (`8/8` flagged `needs_review=true`), `needs_review_items=65/68`, `unflagged_items=3/3` all exact.
  - Latency: cold `R01=30,430 ms` (OCR `23,208 ms`); warm `R02–R10` (`n=9`): `min=1,277 ms`, `median=1,673.0 ms`, `mean=3,155.1 ms`, `max=14,302 ms`.

---

## 4. Completed vs Pending Measurements Matrix (Updated at `3f65e57`)

| Measurement / Artifact | Status | Evidence / Blocker |
| --- | --- | --- |
| Full integrated Flutter suite & targeted AI/OCR/regression checks (`3f65e57`) | **COMPLETED** | `flutter analyze` 0 issues (`flutter-analyze.log`); `436/436` AI+OCR; `279/279` targeted regression; `797/797` full sequential (`-j 1`); `28/28` evaluator unittest (`evaluator-unittest.log`) |
| Independent DP15A legacy logout verification (PR #55 `183bfec`) | **CLOSED** | `tmp/ai14-verify-3f65e57/dp15a-audit/adapted-run.log` (`4/4` scenarios, `13/13` interruption snapshots stay unauthenticated) |
| Frozen30 text/geometry replay (`3f65e57` vs `7bd98c8` & `5f40dc6`) | **COMPLETED** | `tmp/ai14-verify-3f65e57/frozen30-3f65e57-evaluation.json` (`78/66/22`, `F1=63.93%`, `0` regression; inputs read-only from `D:\vscode\exma-ai-template3\tmp\`) |
| Curated10 manifest + SHA-256 + GT `v2` audit | **COMPLETED** | `tmp/ai14-10receipts-20261217/` (`10/10` SHA match, `30` GT items, `R02`/`R06`/`R10` flagged for user confirmation) |
| Curated10 native OCR on `Pixel_6` offline emulator (`3f65e57`, `--profile` AOT) | **COMPLETED (Emulator only)** | `tmp/ai14-verify-3f65e57/emulator/curated10-3f65e57-evaluation.json` (`23/45/7`, `F1=46.94%`, `cold=9.90 s`, `warm median=2.031 s`, `10/10` original bytes preserved) |
| Synthetic `width > 1600 px` resize + EXIF `Orientation=6` + corrupt image (`Pixel_6`, `--profile`) | **COMPLETED (Synthetic, Emulator)** | `tmp/ai14-verify-3f65e57/emulator/ai14-emulator-summary.json` (`H01` `2400→1600`, `H02` `3036×2048→1024×1518`, `H03` `imageUnreadable`) |
| AI12 AOT benchmark (`3f65e57`, host + `Pixel_6` `--profile`) | **COMPLETED (Host + Emulator)** | Host AOT 3 runs (`n=1000`): `cold 1.27–1.37 ms`, `p95 0.289–0.294 ms`, `max 0.423–0.483 ms`, `noisy 0.881–1.007 ms` (`< 5 ms`). Emulator AOT: `p99=0.401 ms`, `noisy=1.062 ms` (`cold=12.87 ms`, `max=9.86 ms` — hypothesized emulator scheduling/GC jitter) |
| AI11 cold/warm cache latency & `0 HTTP` (`3f65e57`, host + `Pixel_6` `--profile`) | **COMPLETED (0 HTTP PASS; cold/emulator tail > 20 ms; physical pending)** | `0 HTTP` verified everywhere. Host: warm `p95 2.17–6.40 ms`; `names=300` **`cold p95 = 30.85 ms`** (Run 1) & **`cold max = 24.66–31.18 ms`** (3 runs); `names=10` `first_ms / cold max = 34.20–36.02 ms`. Emulator AOT: warm median `7.95 / 14.37 ms`, warm `p95 23.80 / 20.99 ms`, cold `p95 27.62 / 87.82 ms` *(JIT and emulator scheduling/IPC noted as hypotheses, not established causes)* |
| End-to-end Quick Total / Itemized + 10% discount / Failed-image recovery (`3f65e57`) | **COMPLETED (Widget + Emulator SQLite E2E)** | Production `createBillRouter` verified in `ocr_quicksplit_handoff_test.dart`; automated Android SQLite E2E on `Pixel_6` (`R04` `1.57 s`, `R03` `2.16 s`, `R07` `1.29 s`) |
| Main ExMa `--profile` APK smoke launch on `Pixel_6` (`3f65e57`) | **PARTIAL** | APK installed (`Success`), process alive (`PID=12267`), empty error logcat, **but** `emulator/main-launch.log` records `Activity not started`, `LaunchState: UNKNOWN (0)`, and `PackageUpdateActivity` — does not establish successful app UI launch |
| Final unified-SHA M3 regression & Frozen30 replay | **PENDING — UNIFIED M3 SHA** | At `main@0298843`, #57 (FE15A), #58 (DP15B), #60 (FE15B) and #61 (FE16) have merged. Confirm DP16 and rerun on the final release SHA. |
| 10 real-camera receipts + `width > 1600 px` real EXIF & OpenCV warp (`corrected=true`) | **NOT MEASURED — PHYSICAL DEVICE** | `0` physical Android phones connected (`adb devices -l` empty) |
| Real-device ML Kit / AI11 SQLite / AI12 hardware latency | **NOT MEASURED — PHYSICAL DEVICE** | Requires physical Android handset (profile/release build) |
| Scenario 2 physical-device 3-run timing & tap count (`<= 40 s`, `<= 8 taps`, Quick Total `< 15 s`) | **NOT VERIFIED — PHYSICAL DEVICE** | Requires physical Android handset with human interaction timing |

---

## 5. Physical Android Measurement Protocol (SOP)

### 5.1. Preflight Checklist
1. Connect physical Android phone(s) via USB and record `adb devices -l`, Android version/SDK, SoC/RAM, and screen resolution.
2. Record exact Git SHAs for mobile APK, backend staging/local server, and APK SHA-256 (`Get-FileHash`).
3. Confirm build mode (`profile` or `release` for latency measurements; `debug` only for functional checks).
4. Ensure no competing heavy builds/tests run on the host or phone during timing runs.
5. Do **not** commit raw personal receipts, phone numbers, card digits, bank QR images, or tokens to Git.

### 5.2. Real-Camera 10-Receipt Capture & Resize Verification
- Capture 10 distinct physical receipts covering: straight printed thermal, slight tilt/perspective (`corrected=true` check), low-light/noisy, crumpled/folded, multi-column table, café/tea shop, convenience store, pharmacy/retail, receipt with discount/VAT, and at least **3 photos with upright `width > 1600 px`** to exercise `ReceiptImageDecode.kt` downscaling and verify EXIF orientation preservation.
- Run **offline (Airplane Mode)** first: record `process-cold` (Receipt #1 after force-stop) separately from `warm` (Receipts #2–#10).
- Check resizing separately from the timed runs. In a local test harness, take a byte snapshot of the original file and read its encoded dimensions and EXIF orientation. Swap the axes for EXIF orientations 5–8 to obtain upright dimensions.
  - Call `receiptMlKitChannel.invokeMapMethod<String, Object?>('recognizeLatin', {'path': originalPath})` on the original file, without perspective correction or a width override. Read `width` and `height` directly from the successful channel response before mapping it to `OcrRawResult`. The plugin does not log these dimensions.
  - Confirm upright orientation and a decoded width of at most 1600 px. Compare the original file byte for byte with the snapshot after OCR. Record only an anonymous sample ID, dimensions, orientation check and `bytes_identical`. Missing dimensions or a failed read leave the check unverified.
- Score against manually verified ground truth using the canonical `visible | absent | unreadable` field-state convention (never guess unreadable digits).

### 5.3. Controlled AI11 Cache Benchmark (`< 20 ms` & `0 HTTP`)
- Seed a deterministic local SQLite database with known Correction Memory entries and historical items.
- Measure **Cold** (first call after app process start) and **Warm** (30+ repeated calls across 3+ distinct inputs/scopes) in `profile` or `release` mode (not desktop JIT debug).
- Record `min`, `p50`, `p95`, `max` (ms) and confirm **`0` outbound HTTP requests** via repository/interceptor counter (and Airplane Mode check).
- Keep the earlier JIT cold `P95 > 20 ms` finding documented alongside the controlled profile/AOT measurement; never drop or relax thresholds.

### 5.4. Scenario 2 Timing & Tap Protocol (3 Runs per Flow)

Use the same test release on at least two physical Android phones. Copy the table per device. Include typing in total elapsed time and exclude keystrokes from navigation taps. Time Itemized from capture to confirmation and count taps only after correct OCR prefill. For manual entry, record navigation taps separately in Notes and time from starting entry through confirmation.

| Run | Mode / Flow | App SHA / Backend SHA | Device | Post-OCR Navigation Taps | Typing Time (s) | Total Time (s) | Expected vs Actual Result | Notes |
| --- | --- | --- | --- | ---: | ---: | ---: | --- | --- |
| 1 | Itemized (5 items, 10% discount, 2 personal + 3 shared) | `TBD` | `TBD` | `TBD` (target `<= 8`) | `TBD` | `TBD` (target `<= 40 s`) | `TBD` | Not measured yet |
| 2 | Itemized (5 items, 10% discount, 2 personal + 3 shared) | `TBD` | `TBD` | `TBD` (target `<= 8`) | `TBD` | `TBD` (target `<= 40 s`) | `TBD` | Not measured yet |
| 3 | Itemized (5 items, 10% discount, 2 personal + 3 shared) | `TBD` | `TBD` | `TBD` (target `<= 8`) | `TBD` | `TBD` (target `<= 40 s`) | `TBD` | Not measured yet |
| 1 | Blurry receipt → Quick Total (from OCR review to confirmed) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` (target `< 15 s`) | `TBD` | Not measured yet |
| 2 | Blurry receipt → Quick Total (from OCR review to confirmed) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` (target `< 15 s`) | `TBD` | Not measured yet |
| 3 | Blurry receipt → Quick Total (from OCR review to confirmed) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` (target `< 15 s`) | `TBD` | Not measured yet |
| 1 | Manual entry (same 5 items and discount) | `TBD` | `TBD` | N/A (no OCR) | `TBD` | `TBD` | `TBD` | Not measured yet |
| 2 | Manual entry (same 5 items and discount) | `TBD` | `TBD` | N/A (no OCR) | `TBD` | `TBD` | `TBD` | Not measured yet |
| 3 | Manual entry (same 5 items and discount) | `TBD` | `TBD` | N/A (no OCR) | `TBD` | `TBD` | `TBD` | Not measured yet |
