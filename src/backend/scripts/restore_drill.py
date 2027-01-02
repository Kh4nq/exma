"""Restore drill & ledger integrity verification script across migrations 0001..0009 (BE8 / BE16).

Usage (run inside `web` container or with DATABASE_URL pointing to PostgreSQL 16):
    python scripts/restore_drill.py
    python scripts/restore_drill.py --dump /app/backups/exma_xxx.dump

Steps:
1. Create a temporary PostgreSQL database `exma_restore_drill`.
2. Restore the `.dump` file via `pg_restore` (or auto-capture via `pg_dump -Fc` if `--dump` is omitted).
3. Compare row counts, Alembic revision, & ledger/bill sums between source DB and restored DB.
4. Verify obligation_ledger balance, partial reservation (`0009`), and bill adjustment (`0008`) invariants.
5. Drop `exma_restore_drill` (and any temporary dump) and print structured `RESTORE_DRILL_PASSED` JSON.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from urllib.parse import urlparse, urlunparse

from sqlalchemy import create_engine, text

EXPECTED_ALEMBIC_HEAD = "0009_partial_settlement"

CORE_TABLES = [
    "users",
    "email_challenges",
    "refresh_tokens",
    "trusted_devices",
    "groups",
    "group_members",
    "group_invitations",
    "group_invite_codes",
    "debt_reminders",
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
    "idempotency_records",
]


def _replace_db_name(db_url: str, new_db: str) -> str:
    parsed = urlparse(db_url)
    return urlunparse(parsed._replace(path=f"/{new_db}"))


def _normalize_sqlalchemy_url(db_url: str) -> str:
    if db_url.startswith("postgres://"):
        return "postgresql://" + db_url.removeprefix("postgres://")
    return db_url


def _to_libpq_uri(db_url: str) -> str:
    """Convert SQLAlchemy URL (e.g. postgresql+psycopg2://...) to libpq URI for pg_dump / psql."""
    norm = _normalize_sqlalchemy_url(db_url)
    parsed = urlparse(norm)
    scheme = parsed.scheme.split("+", 1)[0]
    return urlunparse(parsed._replace(scheme=scheme))


def _collect_metrics(db_url: str) -> dict:
    engine = create_engine(_normalize_sqlalchemy_url(db_url))
    with engine.connect() as conn:
        counts = {}
        for tbl in CORE_TABLES:
            counts[tbl] = int(conn.execute(text(f"SELECT COUNT(*) FROM {tbl}")).scalar() or 0)

        has_alembic = bool(
            conn.execute(
                text(
                    "SELECT EXISTS ("
                    "SELECT 1 FROM information_schema.tables "
                    "WHERE table_schema = 'public' AND table_name = 'alembic_version'"
                    ")"
                )
            ).scalar()
        )
        alembic_revisions = (
            sorted(
                str(r)
                for r in conn.execute(
                    text("SELECT version_num FROM alembic_version")
                ).scalars()
            )
            if has_alembic
            else []
        )

        bills_subtotal_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(subtotal_vnd), 0) FROM bills")
            ).scalar()
            or 0
        )
        bills_discount_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(discount_vnd), 0) FROM bills")
            ).scalar()
            or 0
        )
        bills_extra_fee_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(extra_fee_vnd), 0) FROM bills")
            ).scalar()
            or 0
        )
        bills_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(total_amount_vnd), 0) FROM bills")
            ).scalar()
            or 0
        )
        bill_adjustment_violations = int(
            conn.execute(
                text(
                    "SELECT COUNT(*) FROM bills "
                    "WHERE discount_vnd < 0 "
                    "OR extra_fee_vnd < 0 "
                    "OR total_amount_vnd < 0 "
                    "OR (subtotal_vnd IS NOT NULL "
                    "    AND subtotal_vnd - discount_vnd + extra_fee_vnd <> total_amount_vnd)"
                )
            ).scalar()
            or 0
        )

        rem_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(remaining_amount_vnd), 0) FROM obligation_ledger")
            ).scalar()
            or 0
        )
        ob_reserved_sum = int(
            conn.execute(
                text("SELECT COALESCE(SUM(reserved_amount_vnd), 0) FROM obligation_ledger")
            ).scalar()
            or 0
        )
        bad_rows = int(
            conn.execute(
                text(
                    "SELECT COUNT(*) FROM obligation_ledger "
                    "WHERE original_amount_vnd - paid_settled_vnd - netted_settled_vnd <> remaining_amount_vnd "
                    "OR remaining_amount_vnd < 0 "
                    "OR reserved_amount_vnd < 0 "
                    "OR reserved_amount_vnd > remaining_amount_vnd"
                )
            ).scalar()
            or 0
        )
        reservation_mismatch_rows = int(
            conn.execute(
                text(
                    "SELECT COUNT(*) FROM obligation_ledger AS ob "
                    "WHERE ob.reserved_amount_vnd <> COALESCE(("
                    "    SELECT SUM(s.reserved_amount_vnd + s.netted_amount_vnd) "
                    "    FROM settlement_batch_sources AS s "
                    "    WHERE s.obligation_id = ob.id AND s.source_status = 'ACTIVE'"
                    "), 0)"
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

        text_digest = hashlib.sha256()
        text_queries = (
            "SELECT id, display_name FROM users ORDER BY id",
            "SELECT id, name, COALESCE(description, '') FROM groups ORDER BY id",
            "SELECT id, title, COALESCE(merchant_name, ''), COALESCE(cancel_reason, '') FROM bills ORDER BY id",
            "SELECT id, name, unit FROM bill_items ORDER BY id",
            "SELECT id, COALESCE(report_note, ''), COALESCE(dispute_reason, '') FROM transfer_items ORDER BY id",
            "SELECT id, title, body FROM notifications ORDER BY id",
        )
        for sql in text_queries:
            for row in conn.execute(text(sql)):
                text_digest.update(
                    "\x1f".join(str(col) for col in row).encode("utf-8") + b"\n"
                )
        utf8_text_sha256 = text_digest.hexdigest()
    engine.dispose()
    return {
        "alembic_revisions": alembic_revisions,
        "row_counts": counts,
        "sum_bills_subtotal_vnd": bills_subtotal_sum,
        "sum_bills_discount_vnd": bills_discount_sum,
        "sum_bills_extra_fee_vnd": bills_extra_fee_sum,
        "sum_bills_total_vnd": bills_sum,
        "sum_obligations_remaining_vnd": rem_sum,
        "sum_obligations_reserved_vnd": ob_reserved_sum,
        "sum_batch_sources_reserved_vnd": reserved_sum,
        "sum_batch_sources_netted_vnd": netted_sum,
        "count_transfer_report_notes": report_notes_count,
        "count_transfer_dispute_reasons": dispute_reasons_count,
        "utf8_text_sha256": utf8_text_sha256,
        "bill_adjustment_violations": bill_adjustment_violations,
        "reservation_mismatch_violations": reservation_mismatch_rows,
        "ledger_invariant_violations": bad_rows,
    }


def run_restore_drill(source_url: str, dump_path: str | None = None) -> dict:
    t_total_start = time.perf_counter()
    norm_source_url = _normalize_sqlalchemy_url(source_url)
    admin_url = _replace_db_name(norm_source_url, "postgres")
    drill_db = "exma_restore_drill"
    drill_url = _replace_db_name(norm_source_url, drill_db)

    source_metrics_before = _collect_metrics(norm_source_url)

    subproc_env = {**os.environ, "PGCLIENTENCODING": "UTF8"}
    temp_dump_file: Path | None = None
    effective_dump = dump_path
    t_dump_start = time.perf_counter()
    if not effective_dump:
        fd, tmp_name = tempfile.mkstemp(prefix="exma_restore_drill_", suffix=".dump")
        os.close(fd)
        temp_dump_file = Path(tmp_name)
        subprocess.run(
            [
                "pg_dump",
                "-Fc",
                "--encoding=UTF8",
                "--no-owner",
                "--no-privileges",
                "-f",
                str(temp_dump_file),
                _to_libpq_uri(norm_source_url),
            ],
            check=True,
            capture_output=True,
            encoding="utf-8",
            env=subproc_env,
        )
        effective_dump = str(temp_dump_file)
    dump_ms = round((time.perf_counter() - t_dump_start) * 1000, 2)

    admin_engine = create_engine(admin_url, isolation_level="AUTOCOMMIT")
    with admin_engine.connect() as conn:
        conn.execute(text(f"DROP DATABASE IF EXISTS {drill_db}"))
        conn.execute(
            text(f"CREATE DATABASE {drill_db} TEMPLATE template0 ENCODING 'UTF8'")
        )

    try:
        t_restore_start = time.perf_counter()
        raw_dump_bytes = subprocess.run(
            ["pg_restore", "--no-owner", "--no-privileges", "-f", "-", effective_dump],
            check=True,
            capture_output=True,
            env=subproc_env,
        ).stdout
        dump_sql = raw_dump_bytes.decode("utf-8")
        # pg_restore 17+ emits `SET transaction_timeout = 0;` which PG 16 rejects.
        # Filter on explicit LF lines and pass raw UTF-8 bytes so Windows never uses cp1252 or mangles COPY newlines.
        filtered_sql = "\n".join(
            line.rstrip("\r")
            for line in dump_sql.split("\n")
            if not line.lstrip().startswith("SET transaction_timeout")
        )
        subprocess.run(
            ["psql", "-v", "ON_ERROR_STOP=1", "-d", _to_libpq_uri(drill_url)],
            input=filtered_sql.encode("utf-8"),
            check=True,
            capture_output=True,
            env=subproc_env,
        )
        restore_ms = round((time.perf_counter() - t_restore_start) * 1000, 2)

        t_verify_start = time.perf_counter()
        source_metrics = _collect_metrics(norm_source_url)
        drill_metrics = _collect_metrics(drill_url)
        verify_ms = round((time.perf_counter() - t_verify_start) * 1000, 2)

        assert source_metrics_before == source_metrics == drill_metrics, (
            f"Mismatch between source and restored DB!\nSource: {source_metrics}\nDrill: {drill_metrics}"
        )
        assert drill_metrics["ledger_invariant_violations"] == 0
        assert drill_metrics["reservation_mismatch_violations"] == 0
        assert drill_metrics["bill_adjustment_violations"] == 0
        if drill_metrics["alembic_revisions"]:
            assert drill_metrics["alembic_revisions"] == [EXPECTED_ALEMBIC_HEAD], (
                f"Expected Alembic head {EXPECTED_ALEMBIC_HEAD}, got {drill_metrics['alembic_revisions']}"
            )

        total_ms = round((time.perf_counter() - t_total_start) * 1000, 2)
        return {
            "status": "RESTORE_DRILL_PASSED",
            "dump_file": dump_path or "<auto_pg_dump>",
            "duration_ms": {
                "dump_ms": dump_ms,
                "restore_ms": restore_ms,
                "verify_ms": verify_ms,
                "total_ms": total_ms,
            },
            "source_metrics": source_metrics_before,
            "restored_metrics": drill_metrics,
            "verified_metrics": drill_metrics,
        }
    finally:
        with admin_engine.connect() as conn:
            conn.execute(text(f"DROP DATABASE IF EXISTS {drill_db}"))
        admin_engine.dispose()
        if temp_dump_file is not None:
            temp_dump_file.unlink(missing_ok=True)


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description="ExMa PostgreSQL 16 Restore Drill (0001..0009)")
    parser.add_argument(
        "--dump",
        required=False,
        default=None,
        help="Optional path to pg_dump -Fc file; auto-runs pg_dump from DATABASE_URL when omitted.",
    )
    args = parser.parse_args()

    source_url = os.environ["DATABASE_URL"]
    result = run_restore_drill(source_url, dump_path=args.dump)
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
