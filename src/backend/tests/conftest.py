"""Pytest fixtures for real PostgreSQL 16 integration & concurrency tests (BE12)."""

from __future__ import annotations

import os
from collections.abc import Generator
from pathlib import Path
from urllib.parse import urlparse, urlunparse

import pytest
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session, sessionmaker

from alembic import command
from app.config import settings
from app.core.ids import uuid7_str
from app.database import get_db
from app.features.auth.service import _make_jwt, make_password_hash
from app.main import app
from app.models import User

BACKEND_ROOT = Path(__file__).resolve().parents[1]

ALL_TABLES = [
    "idempotency_records",
    "notifications",
    "device_tokens",
    "payment_receipts",
    "transfer_source_allocations",
    "transfer_items",
    "settlement_batch_sources",
    "settlement_batches",
    "obligation_ledger",
    "claim_submissions",
    "claim_requests",
    "item_allocations",
    "bill_items",
    "bills",
    "group_invitations",
    "group_members",
    "groups",
    "payment_profiles",
    "email_challenges",
    "users",
]


def _replace_db_name(db_url: str, new_db: str) -> str:
    parsed = urlparse(db_url)
    return urlunparse(parsed._replace(path=f"/{new_db}"))


def _resolve_test_db_url() -> str:
    explicit = os.getenv("TEST_DATABASE_URL", "").strip()
    if explicit:
        return explicit
    base = os.getenv("DATABASE_URL", "").strip() or settings.database_url
    return _replace_db_name(base, "exma_test")


def _ensure_postgres_test_db(test_url: str) -> bool:
    """Ensure exma_test exists and is migrated to Alembic head. Returns False if Postgres is unreachable."""
    admin_url = _replace_db_name(test_url, "postgres")
    test_db_name = urlparse(test_url).path.lstrip("/")
    try:
        admin_engine = create_engine(admin_url, isolation_level="AUTOCOMMIT", pool_pre_ping=True)
        with admin_engine.connect() as conn:
            exists = conn.scalar(
                text("SELECT 1 FROM pg_database WHERE datname = :name"),
                {"name": test_db_name},
            )
            if not exists:
                conn.execute(text(f'CREATE DATABASE "{test_db_name}"'))
        admin_engine.dispose()
    except Exception:  # noqa: BLE001
        return False

    cfg = Config(str(BACKEND_ROOT / "alembic.ini"))
    cfg.set_main_option("script_location", str(BACKEND_ROOT / "alembic"))
    cfg.set_main_option("sqlalchemy.url", test_url)

    prev_db_url = settings.database_url
    settings.database_url = test_url
    try:
        command.upgrade(cfg, "head")
    finally:
        settings.database_url = prev_db_url
    return True


@pytest.fixture(scope="session")
def pg_engine() -> Generator[Engine, None, None]:
    test_url = _resolve_test_db_url()
    has_explicit_db_env = bool(
        os.getenv("TEST_DATABASE_URL", "").strip()
        or os.getenv("DATABASE_URL", "").strip()
    )
    is_strict_env = (
        os.getenv("APP_ENV", "").strip().lower() == "test"
        or (os.getenv("CI", "").strip().lower() == "true" and has_explicit_db_env)
    )
    if not test_url.startswith("postgresql") or not _ensure_postgres_test_db(test_url):
        if is_strict_env:
            pytest.fail(
                "PostgreSQL 16 is required when APP_ENV=test or CI=true with DATABASE_URL configured, "
                "but it is not reachable."
            )
        pytest.skip("PostgreSQL 16 is not reachable for integration tests.")
    engine = create_engine(test_url, pool_pre_ping=True, pool_size=10, max_overflow=10)
    try:
        yield engine
    finally:
        engine.dispose()


@pytest.fixture(scope="session")
def pg_session_factory(pg_engine: Engine) -> sessionmaker[Session]:
    return sessionmaker(autocommit=False, autoflush=False, bind=pg_engine)


@pytest.fixture()
def clean_pg(pg_engine: Engine) -> Generator[None, None, None]:
    """Truncate all tables before and after each integration test."""
    tables_sql = ", ".join(ALL_TABLES)
    with pg_engine.begin() as conn:
        conn.execute(text(f"TRUNCATE TABLE {tables_sql} RESTART IDENTITY CASCADE"))
    yield
    with pg_engine.begin() as conn:
        conn.execute(text(f"TRUNCATE TABLE {tables_sql} RESTART IDENTITY CASCADE"))


@pytest.fixture()
def db_session(
    pg_session_factory: sessionmaker[Session], clean_pg: None
) -> Generator[Session, None, None]:
    db = pg_session_factory()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture()
def client(
    pg_session_factory: sessionmaker[Session], clean_pg: None
) -> Generator[TestClient, None, None]:
    def _override_get_db() -> Generator[Session, None, None]:
        db = pg_session_factory()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = _override_get_db
    try:
        with TestClient(app) as tc:
            yield tc
    finally:
        app.dependency_overrides.clear()


def assert_ok_envelope(resp, expected_status: int = 200) -> dict:
    assert resp.status_code == expected_status, resp.text
    body = resp.json()
    assert isinstance(body, dict)
    assert isinstance(body.get("data"), dict), f"data must be dict, got {type(body.get('data'))}"
    assert isinstance(body.get("meta"), dict), f"meta must be dict, got {type(body.get('meta'))}"
    assert "request_id" in body["meta"]
    assert "server_time" in body["meta"]
    return body["data"]


def assert_error_envelope(
    resp, expected_status: int, expected_code: str | None = None
) -> dict:
    assert resp.status_code == expected_status, resp.text
    body = resp.json()
    assert isinstance(body, dict)
    err = body.get("error")
    assert isinstance(err, dict), f"error must be dict, got {body}"
    assert "code" in err and "message" in err
    if expected_code is not None:
        assert err["code"] == expected_code, f"expected {expected_code}, got {err}"
    return err


def create_verified_user(
    db: Session,
    *,
    email: str,
    display_name: str,
    password: str = "Password123!",
    user_id: str | None = None,
) -> tuple[User, str]:
    uid = user_id or uuid7_str()
    user = User(
        id=uid,
        email=email.lower(),
        display_name=display_name,
        password_hash=make_password_hash(password),
        is_verified=True,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    token, _ = _make_jwt(user.id)
    return user, token


def auth_headers(token: str, idempotency_key: str | None = None) -> dict[str, str]:
    headers = {"Authorization": f"Bearer {token}"}
    if idempotency_key is not None:
        headers["Idempotency-Key"] = idempotency_key
    return headers
