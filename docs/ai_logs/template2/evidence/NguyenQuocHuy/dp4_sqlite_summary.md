# Minh chứng 3 — DP4 SQLite Khách Offline & Cache

- **Nhánh / Commits:** `feature/24120063-dp4-sqlite-guest` (`fecf520`, `cc53585`).
- **Nội dung chính:**
  - `vi_text_normalizer.dart` (`normalizeVietnameseText`, `trigramSimilarity` theo `HD07`).
  - `exma_local_db.dart` (`exma_local.db`: `guest_*`, `local_bill_images`, `account_read_cache`), `SqliteLocalBillImageStore`, `AccountReadCacheStore`, `storage_providers.dart`.
  - `GuestBillRepository` (CRUD + chia đồng dư `BR-02` + `PERSONAL` owner-only) và `GuestSearchStatsRepository` (tra cứu mờ, lịch sử giá tách đơn vị, thống kê tháng, `422 VALIDATION_ERROR`), nối vào `billRepositoryProvider`.
- **Kiểm chứng:** `flutter test` (**103/103 tests passed**, gồm `guest_sqlite_test.dart` chạy SQLite in-memory qua `sqflite_common_ffi`).
