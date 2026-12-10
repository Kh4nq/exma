# Biên bản kiểm chứng Backend (`BE9`–`BE12`) trên Docker PostgreSQL 16

- **Người thực hiện:** Võ Đình Trường (`24120234` — BE)
- **Thời điểm kiểm chứng:** `2026-12-05`
- **Môi trường:** Docker Compose (`postgres:16` + `python:3.12-slim` + `uvicorn` + Alembic `0005_ledger_qr_claims_hardening`)

---

## 1. Kiểm tra Lint (`ruff check .`)

```text
> docker compose exec -T web ruff check .
All checks passed!
```

---

## 2. Kiểm thử tự động (`pytest -v` — 53/53 Passed: 31 ca tích hợp PostgreSQL 16 + 22 ca unit tests)

```text
> docker compose exec -T web pytest -v
============================= test session starts ==============================
platform linux -- Python 3.12.16, pytest-8.4.2, pluggy-1.7.0 -- /usr/local/bin/python3.12
cachedir: .pytest_cache
rootdir: /app
configfile: pytest.ini
testpaths: tests
plugins: anyio-4.16.0
collecting ... collected 53 items

tests/test_auth.py::test_register_and_verify_otp_returns_jwt PASSED      [  1%]
tests/test_auth.py::test_otp_wrong_5_times_locks_and_resend_cooldown_and_401 PASSED [  3%]
tests/test_auth.py::test_register_duplicate_verified_email_and_short_password PASSED [  5%]
tests/test_auth.py::test_unverified_login_reissues_register_and_logout_removes_fcm PASSED [  7%]
tests/test_auth.py::test_expired_otp_rejected PASSED                     [  9%]
tests/test_auth.py::test_verified_login_otp_and_wrong_password_rejected PASSED [ 11%]
tests/test_be4_calculator.py::test_h01_example_direct_settlement PASSED  [ 13%]
tests/test_be4_calculator.py::test_full_zero_netting_produces_no_transfers PASSED [ 15%]
tests/test_be4_calculator.py::test_cross_netting_two_round_allocation_conservation PASSED [ 16%]
tests/test_be4_calculator.py::test_tie_break_ascending_user_id_ascii PASSED [ 18%]
tests/test_bills_cancel.py::test_confirm_group_bill_h01_creates_ledger_without_self_debt PASSED [ 20%]
tests/test_bills_cancel.py::test_remainder_split_100k_by_3_and_non_integer_line_rejected PASSED [ 22%]
tests/test_bills_cancel.py::test_personal_scope_enforcement_and_can_view_bill PASSED [ 24%]
tests/test_bills_cancel.py::test_trash_restore_and_valid_cancel_bill PASSED [ 26%]
tests/test_bills_cancel.py::test_cancel_blocks_2a_2b_2c_priority PASSED  [ 28%]
tests/test_bills_cancel.py::test_lookup_user_by_email_and_update_draft_preserves_content_version_on_title_only PASSED [ 30%]
tests/test_core_refactor_units.py::TestUuid7Ids::test_uuid7_format_lowercase_version_and_variant PASSED [ 32%]
tests/test_core_refactor_units.py::TestUuid7Ids::test_uuid7_monotonic_within_same_millisecond_and_rollover PASSED [ 33%]
tests/test_core_refactor_units.py::TestUtcTimeUtils::test_naive_datetime_treated_as_utc PASSED [ 35%]
tests/test_core_refactor_units.py::TestUtcTimeUtils::test_to_utc_iso_converts_non_utc_offset_properly PASSED [ 37%]
tests/test_core_refactor_units.py::TestUtcTimeUtils::test_to_utc_iso_none_and_utc_now PASSED [ 39%]
tests/test_core_refactor_units.py::TestTextNormalizerAndRanking::test_four_tier_search_ranking_hd07 PASSED [ 41%]
tests/test_core_refactor_units.py::TestTextNormalizerAndRanking::test_normalize_text_vietnamese_diacritics_and_punctuation PASSED [ 43%]
tests/test_core_refactor_units.py::TestVndSplitterInvariants::test_br02_deterministic_ascii_remainder_distribution PASSED [ 45%]
tests/test_core_refactor_units.py::TestVndSplitterInvariants::test_duplicate_beneficiary_rejected_with_422 PASSED [ 47%]
tests/test_core_refactor_units.py::TestVndSplitterInvariants::test_fractional_vnd_line_total_raises_422_non_integer PASSED [ 49%]
tests/test_core_refactor_units.py::TestVndSplitterInvariants::test_parse_exact_quantity_and_integer_line_total PASSED [ 50%]
tests/test_core_refactor_units.py::TestCrossNettingCalculator::test_debts_summary_pair_active_batches_isolation PASSED [ 52%]
tests/test_core_refactor_units.py::TestCrossNettingCalculator::test_debts_summary_personal_stranger_isolation_and_zero_sum PASSED [ 54%]
tests/test_core_refactor_units.py::TestCrossNettingCalculator::test_three_party_cycle_and_partial_netting_conservation PASSED [ 56%]
tests/test_core_refactor_units.py::TestQrPathTraversalAndRedaction::test_log_redaction_strips_tokens_passwords_and_otps PASSED [ 58%]
tests/test_core_refactor_units.py::TestQrPathTraversalAndRedaction::test_qr_path_guard_allows_safe_files_and_blocks_traversal PASSED [ 60%]
tests/test_core_refactor_units.py::TestAlembicChainAndCodebaseHygiene::test_alembic_0001_to_0005_linear_revision_chain PASSED [ 62%]
tests/test_core_refactor_units.py::TestAlembicChainAndCodebaseHygiene::test_no_copy_pasted_iso_or_uuid4_or_qr_key_update_vulnerability PASSED [ 64%]
tests/test_groups_claims.py::test_group_invite_accept_and_member_permission_blocks PASSED [ 66%]
tests/test_groups_claims.py::test_parallel_claims_not_used_and_content_version_supersession PASSED [ 67%]
tests/test_groups_claims.py::test_owner_patch_group_and_close_claim_request PASSED [ 69%]
tests/test_groups_claims.py::test_claim_proposals_and_review_dto_and_reject_with_reason PASSED [ 71%]
tests/test_notifications_qr_idempotency.py::test_notifications_envelope_mark_read_and_fcm_failure_non_fatal PASSED [ 73%]
tests/test_notifications_qr_idempotency.py::test_idempotency_key_replay_and_payload_mismatch PASSED [ 75%]
tests/test_notifications_qr_idempotency.py::test_qr_upload_preserves_qr_on_profile_update_and_blocks_unauthorized PASSED [ 77%]
tests/test_notifications_qr_idempotency.py::test_log_redaction_filter_masks_secrets_and_qr_paths PASSED [ 79%]
tests/test_notifications_qr_idempotency.py::test_mark_all_notifications_read_and_delete_qr PASSED [ 81%]
tests/test_notifications_qr_idempotency.py::test_qr_upload_rejects_oversize_or_invalid_mime PASSED [ 83%]
tests/test_search_stats.py::test_search_ranking_filters_and_invalid_ranges_422 PASSED [ 84%]
tests/test_search_stats.py::test_price_history_separates_units_and_monthly_stats_excludes_cancelled PASSED [ 86%]
tests/test_search_stats.py::test_price_history_unit_filter_and_monthly_items_breakdown PASSED [ 88%]
tests/test_search_stats.py::test_search_merchant_category_and_price_filters PASSED [ 90%]
tests/test_settlements_ledger.py::test_cross_netting_owner_only_and_concurrent_source_reservation PASSED [ 92%]
tests/test_settlements_ledger.py::test_zero_netting_completes_immediately_with_sources_and_no_receipts PASSED [ 94%]
tests/test_settlements_ledger.py::test_report_paid_confirm_partial_dispute_and_concurrent_for_update PASSED [ 96%]
tests/test_settlements_ledger.py::test_concurrent_confirm_two_transfers_completes_batch_cleanly PASSED [ 98%]
tests/test_settlements_ledger.py::test_concurrent_cancel_vs_issue_settlement_only_one_wins PASSED [100%]

======================= 53 passed, 3 warnings in 19.87s ========================
```

---

## 3. Diễn tập Sao lưu & Phục hồi DB (`backup_db.ps1` + `restore_drill.py` — `NFR-12`)

```text
> .\scripts\backup_db.ps1
[BACKUP] Dumping PostgreSQL to .\backups\exma_20261205_170115.dump ...
 backend-db-1 Copying backend-db-1:/tmp/exma_backup.dump to .\backups\exma_20261205_170115.dump
 backend-db-1 Copied backend-db-1:/tmp/exma_backup.dump to .\backups\exma_20261205_170115.dump
[BACKUP] Created and verified .\backups\exma_20261205_170115.dump (sha256: 618fa79b32f9c5eeb7f67b346571e591ddf5a33e4f67d5513a10977635c0a40c)

> docker compose exec -T web python scripts/restore_drill.py --dump /tmp/exma_20261205_170115.dump
{
  "status": "RESTORE_DRILL_PASSED",
  "dump_file": "/tmp/exma_20261205_170115.dump",
  "verified_metrics": {
    "row_counts": {
      "users": 4,
      "groups": 1,
      "group_members": 3,
      "bills": 7,
      "bill_items": 9,
      "item_allocations": 12,
      "claim_requests": 1,
      "claim_submissions": 0,
      "obligation_ledger": 4,
      "settlement_batches": 0,
      "settlement_batch_sources": 0,
      "transfer_items": 0,
      "transfer_source_allocations": 0,
      "payment_receipts": 0,
      "payment_profiles": 2,
      "device_tokens": 0,
      "notifications": 3
    },
    "sum_bills_total_vnd": 1390000,
    "sum_obligations_remaining_vnd": 390000,
    "sum_batch_sources_reserved_vnd": 0,
    "sum_batch_sources_netted_vnd": 0,
    "count_transfer_report_notes": 0,
    "count_transfer_dispute_reasons": 0,
    "ledger_invariant_violations": 0
  }
}
```

---

## 4. Kiểm chứng vòng lặp Migration Alembic (`BE10` trên PostgreSQL 16 Docker)

```text
> docker compose exec web alembic upgrade head
INFO  [alembic.runtime.migration] Context impl PostgresqlImpl.
INFO  [alembic.runtime.migration] Will assume transactional DDL.

> docker compose exec web alembic downgrade -1
INFO  [alembic.runtime.migration] Context impl PostgresqlImpl.
INFO  [alembic.runtime.migration] Will assume transactional DDL.
INFO  [alembic.runtime.migration] Running downgrade 0005_ledger_qr_claims_hardening -> 0004_device_tokens, Add netted_amount_vnd to settlement_batch_sources and notes/reasons to transfer_items.

> docker compose exec web alembic upgrade head
INFO  [alembic.runtime.migration] Context impl PostgresqlImpl.
INFO  [alembic.runtime.migration] Will assume transactional DDL.
INFO  [alembic.runtime.migration] Running upgrade 0004_device_tokens -> 0005_ledger_qr_claims_hardening, Add netted_amount_vnd to settlement_batch_sources and notes/reasons to transfer_items.

> docker compose exec web alembic current
INFO  [alembic.runtime.migration] Context impl PostgresqlImpl.
INFO  [alembic.runtime.migration] Will assume transactional DDL.
0005_ledger_qr_claims_hardening (head)
```

---

## 5. Cập nhật kiểm chứng trên CI GitHub Actions (`2026-12-10` — PR #31, `59/59 Passed`)

- **Workflow / Run:** `ExMa CI` — run `48548787517` (`job 149160011149`: `FastAPI Lint & Test` trên `postgres:16`, Python `3.12.16`, `pytest-8.4.2`, `ruff-0.17.6`).
- **Lint:** `ruff check .` → `All checks passed!`.
- **Automated Tests:** `pytest -v` → **`59 passed, 2 warnings in 14.34s`** (tăng từ 53 lên 59 ca so với mốc `2026-12-05` nhờ `+2` ca tích hợp đồng bộ từ `main` và `+4` ca unit test `TestSmtpEmailAdapter` trong PR #31):
  - **33 ca tích hợp & đồng thời trên PostgreSQL 16** (`test_auth.py`: 6, `test_bills_cancel.py`: 6, `test_groups_claims.py`: 5, `test_notifications_qr_idempotency.py`: 6, `test_search_stats.py`: 4, `test_settlements_ledger.py`: 6).
  - **26 ca unit tests** (`test_core_refactor_units.py`: 22, `test_be4_calculator.py`: 4).
