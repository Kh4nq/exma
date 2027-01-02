"""PostgreSQL 16 integration tests for BE16: Sprint 4 Demo Seed & Restore Drill (0001..0009)."""

from __future__ import annotations

import shutil
import subprocess
from datetime import UTC, datetime
from pathlib import Path
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session

from app.features.auth.service import _make_jwt
from app.models import GroupInviteCode, ObligationLedger
from app.seed import AN_ID, CHI_ID, GROUP_NHA_CHUNG_ID, MAI_ID
from scripts.reset_demo_seed import (
    BILL_ALT_PAYER_ID,
    BILL_DISCOUNT_FEE_ID,
    BILL_PARTIAL_READY_ID,
    INVITE_CODE_NHA_CHUNG,
    reset_database,
    seed_extended_demo_data,
)
from scripts.restore_drill import (
    EXPECTED_ALEMBIC_HEAD,
    _collect_metrics,
    _to_libpq_uri,
    run_restore_drill,
)
from tests.conftest import assert_ok_envelope, auth_headers


def test_libpq_uri_strips_sqlalchemy_driver_and_normalizes_postgres_scheme() -> None:
    assert (
        _to_libpq_uri("postgresql+psycopg2://exma:pass@localhost:5432/exma_db")
        == "postgresql://exma:pass@localhost:5432/exma_db"
    )
    assert (
        _to_libpq_uri("postgres://exma:pass@cloud.host:5432/exma_db?sslmode=require")
        == "postgresql://exma:pass@cloud.host:5432/exma_db?sslmode=require"
    )


def test_sprint4_seed_fixtures_idempotent_and_e2e_partial_settlement_and_restore_metrics(
    client: TestClient,
    db_session: Session,
    pg_engine: Engine,
    tmp_path: Path,
) -> None:
    qr_dir = tmp_path / "private_qr"

    # 1. Reset + seed twice to verify deterministic idempotency
    reset_database(db_session, qr_dir=qr_dir)
    seed_extended_demo_data(db_session, qr_dir=qr_dir)
    seed_extended_demo_data(db_session, qr_dir=qr_dir)

    assert (qr_dir / "an_qr.png").is_file()
    assert (qr_dir / "binh_qr.png").is_file()
    assert (qr_dir / "chi_qr.png").is_file()

    an_tok, _ = _make_jwt(AN_ID)
    chi_tok, _ = _make_jwt(CHI_ID)
    mai_tok, _ = _make_jwt(MAI_ID)

    # 2. Verify alt-payer bill (owner=An, payer=Chi)
    alt_bill = assert_ok_envelope(
        client.get(f"/api/v1/bills/{BILL_ALT_PAYER_ID}", headers=auth_headers(chi_tok)),
        200,
    )
    assert alt_bill["owner_id"] == AN_ID
    assert alt_bill["payer_id"] == CHI_ID
    assert alt_bill["total_amount_vnd"] == 150_000
    assert {ob["creditor_id"] for ob in alt_bill["obligations"]} == {CHI_ID}

    # 3. Verify discount + extra_fee bill (300k - 45k + 15k = 270k)
    adj_bill = assert_ok_envelope(
        client.get(
            f"/api/v1/bills/{BILL_DISCOUNT_FEE_ID}", headers=auth_headers(an_tok)
        ),
        200,
    )
    assert adj_bill["subtotal_vnd"] == 300_000
    assert adj_bill["discount_vnd"] == 45_000
    assert adj_bill["extra_fee_vnd"] == 15_000
    assert adj_bill["total_amount_vnd"] == 270_000
    assert (
        sum(p["consumed_vnd"] for p in adj_bill["participant_summaries"]) == 270_000
    )

    # 4. Verify active group invite code EXMA7K9P
    ic = db_session.scalar(
        select(GroupInviteCode).where(
            GroupInviteCode.group_id == GROUP_NHA_CHUNG_ID,
            GroupInviteCode.code == INVITE_CODE_NHA_CHUNG,
        )
    )
    assert ic is not None
    assert ic.expires_at > datetime.now(UTC)

    # 5. Verify direct 1-1 pair (Mai -> An: 250.000đ) ready for partial settlement (Scenario #3)
    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(mai_tok, idempotency_key="be16-seed-partial-100k"),
            json={
                "counterparty_id": AN_ID,
                "amount_vnd": 100_000,
                "note": "Mai trả trước 100k",
            },
        ),
        201,
    )
    tr = batch["transfers"][0]
    assert tr["amount_vnd"] == 100_000

    rep = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/report-paid",
            headers=auth_headers(mai_tok),
            json={"expected_version": tr["version"]},
        ),
        200,
    )
    tr_rep = rep["transfers"][0]
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/confirm-received",
            headers=auth_headers(an_tok),
            json={"expected_version": tr_rep["version"]},
        ),
        200,
    )

    db_session.expire_all()
    ob_partial = db_session.scalar(
        select(ObligationLedger).where(
            ObligationLedger.bill_id == BILL_PARTIAL_READY_ID
        )
    )
    assert ob_partial is not None
    assert ob_partial.paid_settled_vnd == 100_000
    assert ob_partial.remaining_amount_vnd == 150_000
    assert ob_partial.reserved_amount_vnd == 0
    assert ob_partial.status == "OPEN"

    # 6. Verify restore_drill metrics & invariants across 0001..0009
    db_url = pg_engine.url.render_as_string(hide_password=False)
    metrics = _collect_metrics(db_url)
    assert metrics["alembic_revisions"] == [EXPECTED_ALEMBIC_HEAD]
    assert metrics["ledger_invariant_violations"] == 0
    assert metrics["reservation_mismatch_violations"] == 0
    assert metrics["bill_adjustment_violations"] == 0

    # If postgresql-client binaries are available in PATH, run full pg_dump -> pg_restore drill
    if (
        shutil.which("pg_dump")
        and shutil.which("pg_restore")
        and shutil.which("psql")
    ):
        drill_res = run_restore_drill(db_url)
        assert drill_res["status"] == "RESTORE_DRILL_PASSED"
        assert drill_res["source_metrics"] == drill_res["restored_metrics"]
        assert drill_res["duration_ms"]["total_ms"] > 0


def test_restore_drill_preserves_vietnamese_utf8_when_os_default_encoding_is_cp1252(
    db_session: Session,
    pg_engine: Engine,
    tmp_path: Path,
) -> None:
    """Reproduce Windows default cp1252 locale: subprocess.run(..., text=True) without explicit UTF-8 crashes on Vietnamese SQL."""
    if not (
        shutil.which("pg_dump")
        and shutil.which("pg_restore")
        and shutil.which("psql")
    ):
        return

    qr_dir = tmp_path / "private_qr_win"
    reset_database(db_session, qr_dir=qr_dir)
    seed_extended_demo_data(db_session, qr_dir=qr_dir)

    real_run = subprocess.run

    def _windows_cp1252_subprocess_run(*args, **kwargs):
        # On Windows, text=True / universal_newlines=True without encoding defaults to cp1252
        if (kwargs.get("text") or kwargs.get("universal_newlines")) and not kwargs.get(
            "encoding"
        ):
            kwargs = {**kwargs, "encoding": "cp1252"}
        return real_run(*args, **kwargs)

    db_url = pg_engine.url.render_as_string(hide_password=False)
    with patch("scripts.restore_drill.subprocess.run", side_effect=_windows_cp1252_subprocess_run):
        drill_res = run_restore_drill(db_url)

    assert drill_res["status"] == "RESTORE_DRILL_PASSED"
    assert drill_res["source_metrics"] == drill_res["restored_metrics"]
    assert drill_res["restored_metrics"]["utf8_text_sha256"]

