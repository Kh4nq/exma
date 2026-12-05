"""Restore drill & ledger integrity verification script (BE8).

Usage (run inside `web` container or with DATABASE_URL pointing to PostgreSQL):
    python scripts/restore_drill.py --dump /app/backups/exma_xxx.dump

Steps:
1. Create a temporary PostgreSQL database `exma_restore_drill`.
2. Restore the `.dump` file via `pg_restore` (or copy via `pg_dump` if no dump file given).
3. Compare row counts & ledger sums between source DB and restored DB.
4. Verify obligation_ledger balance invariant on the restored DB.
5. Drop `exma_restore_drill` and print structured summary.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
from urllib.parse import urlparse, urlunparse

from sqlalchemy import create_engine, text

CORE_TABLES = [
    "users",
    "groups",
    "group_members",
    "bills",
    "bill_items",
    "item_allocations",
    "claim_requests",
    "claim_submissions",
    "obligation_ledger",
    "settlement_batches",
    "settlement_batch_sources",
    "transfer_items",
    "transfer_source_allocations",
    "payment_receipts",
    "payment_profiles",
    "device_tokens",
    "notifications",
]


def _replace_db_name(db_url: str, new_db: str) -> str:
    parsed = urlparse(db_url)
    return urlunparse(parsed._replace(path=f"/{new_db}"))


def _collect_metrics(db_url: str) -> dict:
    engine = create_engine(db_url)
    with engine.connect() as conn:
        counts = {}
        for tbl in CORE_TABLES:
            counts[tbl] = int(conn.execute(text(f"SELECT COUNT(*) FROM {tbl}")).scalar() or 0)

        bills_sum = int(
            conn.execute(text("SELECT COALESCE(SUM(total_amount_vnd), 0) FROM bills")).scalar() or 0
        )
        rem_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(remaining_amount_vnd), 0) FROM obligation_ledger")
            ).scalar()
            or 0
        )
        bad_rows = int(
            conn.execute(
                text(
                    "SELECT COUNT(*) FROM obligation_ledger "
                    "WHERE original_amount_vnd - paid_settled_vnd - netted_settled_vnd <> remaining_amount_vnd"
                )
            ).scalar()
            or 0
        )
        reserved_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(reserved_amount_vnd), 0) FROM settlement_batch_sources")
            ).scalar()
            or 0
        )
        netted_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(netted_amount_vnd), 0) FROM settlement_batch_sources")
            ).scalar()
            or 0
        )
        report_notes_count = int(
            conn.execute(
                text("SELECT COUNT(*) FROM transfer_items WHERE report_note IS NOT NULL")
            ).scalar()
            or 0
        )
        dispute_reasons_count = int(
            conn.execute(
                text("SELECT COUNT(*) FROM transfer_items WHERE dispute_reason IS NOT NULL")
            ).scalar()
            or 0
        )
    engine.dispose()
    return {
        "row_counts": counts,
        "sum_bills_total_vnd": bills_sum,
        "sum_obligations_remaining_vnd": rem_sum,
        "sum_batch_sources_reserved_vnd": reserved_sum,
        "sum_batch_sources_netted_vnd": netted_sum,
        "count_transfer_report_notes": report_notes_count,
        "count_transfer_dispute_reasons": dispute_reasons_count,
        "ledger_invariant_violations": bad_rows,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="ExMa PostgreSQL Restore Drill")
    parser.add_argument("--dump", required=True, help="Path to pg_dump -Fc file inside container")
    args = parser.parse_args()

    source_url = os.environ["DATABASE_URL"]
    admin_url = _replace_db_name(source_url, "postgres")
    drill_db = "exma_restore_drill"
    drill_url = _replace_db_name(source_url, drill_db)

    admin_engine = create_engine(admin_url, isolation_level="AUTOCOMMIT")
    with admin_engine.connect() as conn:
        conn.execute(text(f"DROP DATABASE IF EXISTS {drill_db}"))
        conn.execute(text(f"CREATE DATABASE {drill_db}"))

    try:
        dump_sql = subprocess.run(
            ["pg_restore", "--no-owner", "--no-privileges", "-f", "-", args.dump],
            check=True,
            capture_output=True,
            text=True,
        ).stdout
        # pg_restore 17+ emits `SET transaction_timeout = 0;` which PG 16 rejects.
        filtered_sql = "\n".join(
            line for line in dump_sql.splitlines() if not line.startswith("SET transaction_timeout")
        )
        subprocess.run(
            ["psql", "-v", "ON_ERROR_STOP=1", "-d", drill_url],
            input=filtered_sql,
            check=True,
            text=True,
            capture_output=True,
        )
        source_metrics = _collect_metrics(source_url)
        drill_metrics = _collect_metrics(drill_url)

        assert source_metrics == drill_metrics, (
            f"Mismatch between source and restored DB!\nSource: {source_metrics}\nDrill: {drill_metrics}"
        )
        assert drill_metrics["ledger_invariant_violations"] == 0

        print(
            json.dumps(
                {
                    "status": "RESTORE_DRILL_PASSED",
                    "dump_file": args.dump,
                    "verified_metrics": drill_metrics,
                },
                indent=2,
            )
        )
    finally:
        with admin_engine.connect() as conn:
            conn.execute(text(f"DROP DATABASE IF EXISTS {drill_db}"))
        admin_engine.dispose()


if __name__ == "__main__":
    main()
