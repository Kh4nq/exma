"""Tests for daily expired-record cleanup script & HTTP cron endpoint (DP-SYS2)."""

from __future__ import annotations

import io
import json
from contextlib import redirect_stdout
from datetime import UTC, datetime, timedelta
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event, func, select
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

from app.config import Settings
from app.core.ids import uuid7_str
from app.database import get_db
from app.features.auth.service import make_password_hash
from app.features.internal.cleanup_service import cleanup_expired_records
from app.main import app
from app.models import (
    DebtReminder,
    EmailChallenge,
    Group,
    GroupInviteCode,
    IdempotencyRecord,
    Notification,
    RefreshToken,
    User,
)
from scripts import cleanup_expired as cleanup_cli
from tests.conftest import assert_ok_envelope, create_verified_user

_TEST_NOW = datetime(2026, 12, 20, 12, 0, 0, tzinfo=UTC)


def _create_sqlite_session_factory() -> sessionmaker[Session]:
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )

    @event.listens_for(engine, "connect")
    def _register_collation(dbapi_conn, _record) -> None:
        dbapi_conn.create_collation("C", lambda a, b: (a > b) - (a < b))

    tables = [
        User.__table__,
        Group.__table__,
        EmailChallenge.__table__,
        RefreshToken.__table__,
        GroupInviteCode.__table__,
        DebtReminder.__table__,
        IdempotencyRecord.__table__,
        Notification.__table__,
    ]
    for tbl in tables:
        tbl.create(bind=engine)
    return sessionmaker(autocommit=False, autoflush=False, bind=engine)


def _seed_cleanup_fixture(db: Session, *, ref_now: datetime) -> None:
    u1_id = uuid7_str()
    u2_id = uuid7_str()
    grp_id = uuid7_str()

    db.add_all(
        [
            User(
                id=u1_id,
                email="an.clean@example.com",
                display_name="An",
                password_hash=make_password_hash("StrongPass!123"),
                is_verified=True,
            ),
            User(
                id=u2_id,
                email="binh.clean@example.com",
                display_name="Bình",
                password_hash=make_password_hash("StrongPass!123"),
                is_verified=True,
            ),
        ]
    )
    db.flush()
    db.add(Group(id=grp_id, name="Nhóm Dọn Rác", owner_id=u1_id))
    db.flush()

    # 1. email_challenges (delete 2, keep 3)
    db.add_all(
        [
            EmailChallenge(
                id=uuid7_str(),
                user_id=u1_id,
                email="an.clean@example.com",
                purpose="LOGIN",
                code_hash="h1",
                expires_at=ref_now - timedelta(days=1, minutes=5),
            ),
            EmailChallenge(
                id=uuid7_str(),
                user_id=u1_id,
                email="an.clean@example.com",
                purpose="LOGIN",
                code_hash="h2",
                expires_at=ref_now + timedelta(minutes=10),
                consumed_at=ref_now - timedelta(days=1, seconds=5),
            ),
            EmailChallenge(
                id=uuid7_str(),
                user_id=u1_id,
                email="an.clean@example.com",
                purpose="LOGIN",
                code_hash="h3",
                expires_at=ref_now - timedelta(hours=12),
            ),
            EmailChallenge(
                id=uuid7_str(),
                user_id=u1_id,
                email="an.clean@example.com",
                purpose="LOGIN",
                code_hash="h4",
                expires_at=ref_now + timedelta(minutes=10),
                consumed_at=ref_now - timedelta(hours=12),
            ),
            EmailChallenge(
                id=uuid7_str(),
                user_id=u1_id,
                email="an.clean@example.com",
                purpose="REGISTER",
                code_hash="h5",
                expires_at=ref_now + timedelta(minutes=10),
            ),
        ]
    )

    # 2. idempotency_records (delete 1, keep 1)
    db.add_all(
        [
            IdempotencyRecord(
                id=uuid7_str(),
                actor_user_id=u1_id,
                http_method="POST",
                request_path="/api/v1/bills",
                idempotency_key="old-key",
                request_hash="a" * 64,
                status="COMPLETED",
                expires_at=ref_now - timedelta(minutes=1),
            ),
            IdempotencyRecord(
                id=uuid7_str(),
                actor_user_id=u1_id,
                http_method="POST",
                request_path="/api/v1/bills",
                idempotency_key="fresh-key",
                request_hash="b" * 64,
                status="COMPLETED",
                expires_at=ref_now + timedelta(hours=1),
            ),
        ]
    )

    # 3. refresh_tokens (delete 2, keep 2)
    db.add_all(
        [
            RefreshToken(
                id=uuid7_str(),
                user_id=u1_id,
                token_hash="t1" + "0" * 62,
                expires_at=ref_now - timedelta(minutes=1),
            ),
            RefreshToken(
                id=uuid7_str(),
                user_id=u1_id,
                token_hash="t2" + "0" * 62,
                expires_at=ref_now + timedelta(days=5),
                revoked_at=ref_now - timedelta(days=8),
            ),
            RefreshToken(
                id=uuid7_str(),
                user_id=u1_id,
                token_hash="t3" + "0" * 62,
                expires_at=ref_now + timedelta(days=5),
                revoked_at=ref_now - timedelta(days=3),
            ),
            RefreshToken(
                id=uuid7_str(),
                user_id=u1_id,
                token_hash="t4" + "0" * 62,
                expires_at=ref_now + timedelta(days=20),
            ),
        ]
    )

    # 4. group_invite_codes (delete 1, keep 1)
    db.add_all(
        [
            GroupInviteCode(
                id=uuid7_str(),
                group_id=grp_id,
                code="EXPIRED1",
                created_by=u1_id,
                expires_at=ref_now - timedelta(minutes=1),
            ),
            GroupInviteCode(
                id=uuid7_str(),
                group_id=grp_id,
                code="ACTIVE01",
                created_by=u1_id,
                expires_at=ref_now + timedelta(days=1),
            ),
        ]
    )

    # 5. debt_reminders (delete 1, keep 1)
    db.add_all(
        [
            DebtReminder(
                id=uuid7_str(),
                sender_id=u1_id,
                target_user_id=u2_id,
                created_at=ref_now - timedelta(days=31),
            ),
            DebtReminder(
                id=uuid7_str(),
                sender_id=u1_id,
                target_user_id=u2_id,
                created_at=ref_now - timedelta(days=20),
            ),
        ]
    )

    # 6. notifications MUST never be deleted even when old
    db.add(
        Notification(
            id=uuid7_str(),
            user_id=u2_id,
            event_type="DEBT_REMINDER",
            resource_type="DEBT_REMINDER",
            resource_id=u1_id,
            event_dedup_key=f"keep-notif-{uuid7_str()}",
            title="Nhắc nợ",
            body="Giữ lại thông báo cũ",
            created_at=ref_now - timedelta(days=60),
        )
    )
    db.commit()


def _count_rows(db: Session, model) -> int:
    return int(db.scalar(select(func.count()).select_from(model)) or 0)


def test_cleanup_expired_dry_run_batch_retention_and_cli() -> None:
    session_factory = _create_sqlite_session_factory()
    db = session_factory()
    try:
        _seed_cleanup_fixture(db, ref_now=_TEST_NOW)

        # Dry run counts matching expired rows without deleting any row
        dry_summary = cleanup_expired_records(
            db,
            now=_TEST_NOW,
            dry_run=True,
            batch_size=1,
        )
        assert dry_summary["dry_run"] is True
        assert dry_summary["counts"] == {
            "email_challenges": 2,
            "idempotency_records": 1,
            "refresh_tokens": 2,
            "group_invite_codes": 1,
            "debt_reminders": 1,
        }
        assert dry_summary["total"] == 7
        assert _count_rows(db, EmailChallenge) == 5
        assert _count_rows(db, Notification) == 1

        # CLI dry-run outputs valid JSON summary and exits 0
        cli_buf = io.StringIO()
        with (
            patch.object(cleanup_cli, "SessionLocal", session_factory),
            redirect_stdout(cli_buf),
        ):
            rc = cleanup_cli.main(["--dry-run", "--batch-size", "2"])
        assert rc == 0
        parsed_cli = json.loads(cli_buf.getvalue())
        assert parsed_cli["dry_run"] is True
        assert parsed_cli["batch_size"] == 2

        # Actual cleanup with batch_size=1 forces multiple batches and preserves fresh + notifications
        deleted_summary = cleanup_expired_records(
            db,
            now=_TEST_NOW,
            dry_run=False,
            batch_size=1,
        )
        assert deleted_summary["dry_run"] is False
        assert deleted_summary["counts"] == dry_summary["counts"]
        assert deleted_summary["total"] == 7

        assert _count_rows(db, EmailChallenge) == 3
        assert _count_rows(db, IdempotencyRecord) == 1
        assert _count_rows(db, RefreshToken) == 2
        assert _count_rows(db, GroupInviteCode) == 1
        assert _count_rows(db, DebtReminder) == 1
        assert _count_rows(db, Notification) == 1

        # Second run is idempotent with zero deletions
        rerun = cleanup_expired_records(db, now=_TEST_NOW, dry_run=False)
        assert rerun["total"] == 0
    finally:
        db.close()


def test_internal_cron_cleanup_endpoint_auth_and_execution() -> None:
    session_factory = _create_sqlite_session_factory()
    db = session_factory()
    try:
        _seed_cleanup_fixture(db, ref_now=datetime.now(UTC))

        def _override_get_db():
            s = session_factory()
            try:
                yield s
            finally:
                s.close()

        app.dependency_overrides[get_db] = _override_get_db
        try:
            with TestClient(app) as client:
                disabled = Settings(_env_file=None, cron_secret="")
                with patch("app.features.internal.router.settings", disabled):
                    res_404 = client.post("/api/v1/internal/cron/cleanup")
                assert res_404.status_code == 404

                enabled = Settings(_env_file=None, cron_secret="super-secret-cron-token")
                with patch("app.features.internal.router.settings", enabled):
                    res_missing = client.post("/api/v1/internal/cron/cleanup")
                    assert res_missing.status_code == 403

                    res_wrong = client.post(
                        "/api/v1/internal/cron/cleanup",
                        headers={"X-Cron-Secret": "wrong-token"},
                    )
                    assert res_wrong.status_code == 403

                    res_dry = client.post(
                        "/api/v1/internal/cron/cleanup?dry_run=true&batch_size=2",
                        headers={"X-Cron-Secret": "super-secret-cron-token"},
                    )
                    dry_data = assert_ok_envelope(res_dry, 200)
                    assert dry_data["dry_run"] is True
                    assert _count_rows(db, IdempotencyRecord) == 2

                    res_exec = client.post(
                        "/api/v1/internal/cron/cleanup?batch_size=2",
                        headers={"X-Cron-Secret": "super-secret-cron-token"},
                    )
                    exec_data = assert_ok_envelope(res_exec, 200)
                    assert exec_data["dry_run"] is False
                    assert exec_data["counts"]["idempotency_records"] == 1
                    assert exec_data["counts"]["group_invite_codes"] == 1
                    assert _count_rows(db, IdempotencyRecord) == 1
                    assert _count_rows(db, GroupInviteCode) == 1
                    assert _count_rows(db, Notification) == 1
        finally:
            app.dependency_overrides.clear()
    finally:
        db.close()


def test_postgres_cleanup_expired_endpoint_and_service(
    client: TestClient, db_session: Session
) -> None:
    an, _ = create_verified_user(
        db_session,
        email="an.pgclean@example.com",
        display_name="An PG",
    )
    binh, _ = create_verified_user(
        db_session,
        email="binh.pgclean@example.com",
        display_name="Bình PG",
    )
    grp = Group(id=uuid7_str(), name="Nhóm PG", owner_id=an.id)
    db_session.add(grp)
    db_session.flush()

    now = datetime.now(UTC)
    db_session.add_all(
        [
            EmailChallenge(
                id=uuid7_str(),
                user_id=an.id,
                email=an.email,
                purpose="LOGIN",
                code_hash="old_hash",
                expires_at=now - timedelta(days=2),
            ),
            IdempotencyRecord(
                id=uuid7_str(),
                actor_user_id=an.id,
                http_method="POST",
                request_path="/api/v1/bills",
                idempotency_key="pg-expired-idem",
                request_hash="c" * 64,
                status="COMPLETED",
                expires_at=now - timedelta(hours=1),
            ),
            RefreshToken(
                id=uuid7_str(),
                user_id=an.id,
                token_hash="pg" + "a" * 62,
                expires_at=now - timedelta(minutes=5),
            ),
            GroupInviteCode(
                id=uuid7_str(),
                group_id=grp.id,
                code="PGOLD001",
                created_by=an.id,
                expires_at=now - timedelta(minutes=5),
            ),
            DebtReminder(
                id=uuid7_str(),
                sender_id=an.id,
                target_user_id=binh.id,
                created_at=now - timedelta(days=35),
            ),
            Notification(
                id=uuid7_str(),
                user_id=binh.id,
                event_type="DEBT_REMINDER",
                resource_type="DEBT_REMINDER",
                resource_id=an.id,
                event_dedup_key=f"pg-keep-{uuid7_str()}",
                title="Thông báo PG",
                body="Không được xóa",
                created_at=now - timedelta(days=60),
            ),
        ]
    )
    db_session.commit()

    enabled = Settings(_env_file=None, cron_secret="pg-cron-secret")
    with patch("app.features.internal.router.settings", enabled):
        res = client.post(
            "/api/v1/internal/cron/cleanup?batch_size=2",
            headers={"X-Cron-Secret": "pg-cron-secret"},
        )
    data = assert_ok_envelope(res, 200)
    assert data["counts"] == {
        "email_challenges": 1,
        "idempotency_records": 1,
        "refresh_tokens": 1,
        "group_invite_codes": 1,
        "debt_reminders": 1,
    }
    assert data["total"] == 5
    assert _count_rows(db_session, Notification) == 1
