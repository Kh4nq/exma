# Minh chứng 1 — DP1, DP2 & DP7 CI

- **Nhánh / Commits:** `feature/24120063-dp1-dp2` (`c2d8813`, `c36f589`); rà soát & merge PR #6 (`f7ff315`).
- **Nội dung chính:**
  - `DP1`: `env.dart`, `session_state.dart` (`AppMode`, `SessionState`, `TokenStore`, `SessionNotifier`), `local_bill_image_store.dart`, `search_stats_repository.dart`, `offline_banner.dart`, `router.dart` (`guardRoute` & route map `HD02` §6).
  - `DP2`: `api_client.dart`, `dio_api_client.dart` (JWT, `Idempotency-Key` UUIDv4, `NetworkUncertainException` khi timeout, `401` logout, `postMultipart`, `getBytes`), `network_providers.dart`.
  - `DP7`: `.github/workflows/ci.yml` (`dorny/paths-filter@v3`, Flutter `'3.47.x'`, `CI Success` gate job).
- **Kiểm chứng:** Unit tests `dio_api_client_test.dart`, `router_guard_test.dart`, và GitHub Actions CI.
