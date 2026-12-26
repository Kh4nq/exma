import logging
from collections.abc import Generator
from urllib.parse import urlsplit

import psycopg2
from sqlalchemy import create_engine, event
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.config import has_pgbouncer_query_param, normalize_database_url, settings

logger = logging.getLogger(__name__)

__all__ = [
    "Base",
    "SessionLocal",
    "_set_pgbouncer_timeouts",
    "build_engine_kwargs",
    "engine",
    "get_db",
    "is_pgbouncer_url",
    "normalize_database_url",
]


def is_pgbouncer_url(url: str, *, pgbouncer_safe: bool = False) -> bool:
    """Return True when the PostgreSQL URL uses PgBouncer / Supabase transaction pooler."""
    if pgbouncer_safe:
        return True
    parsed = urlsplit(url)
    host = (parsed.hostname or "").lower()
    try:
        port = parsed.port
    except ValueError:
        port = None
    if host.endswith(".pooler.supabase.com") or port == 6543:
        return True
    if "pooler" in host and port == 6543:
        return True
    return has_pgbouncer_query_param(url)


def build_engine_kwargs(url: str, *, pgbouncer_safe: bool = False) -> tuple[dict, bool]:
    """Build SQLAlchemy engine kwargs, avoiding startup options rejected by PgBouncer."""
    kwargs: dict = {
        "pool_pre_ping": True,
        "pool_size": 10,
        "max_overflow": 20,
        "pool_recycle": 1800,
        "pool_timeout": 15,
    }
    if not url.startswith("postgresql"):
        return kwargs, False

    if is_pgbouncer_url(url, pgbouncer_safe=pgbouncer_safe):
        kwargs["connect_args"] = {"connect_timeout": 5}
        return kwargs, True

    kwargs["connect_args"] = {
        "connect_timeout": 5,
        "options": (
            "-c lock_timeout=10000 "
            "-c statement_timeout=30000 "
            "-c idle_in_transaction_session_timeout=60000"
        ),
    }
    return kwargs, False


def _set_pgbouncer_timeouts(dbapi_connection, _connection_record) -> None:
    cursor = dbapi_connection.cursor()
    autocommit = bool(getattr(dbapi_connection, "autocommit", False))
    try:
        cursor.execute("SET lock_timeout = '10000'")
        cursor.execute("SET statement_timeout = '30000'")
        if not autocommit:
            dbapi_connection.commit()
    except psycopg2.Error as exc:
        # Transaction poolers that block session-level SET should still accept connections.
        logger.debug("Skipping PgBouncer session timeout setup: %s", exc)
        if not autocommit:
            try:
                dbapi_connection.rollback()
            except psycopg2.Error as rb_exc:
                logger.debug(
                    "Ignoring rollback error after PgBouncer SET failure: %s", rb_exc
                )
    finally:
        cursor.close()


_engine_kwargs, _apply_connect_timeouts = build_engine_kwargs(
    settings.database_url,
    pgbouncer_safe=settings.database_pgbouncer_safe,
)

engine = create_engine(settings.database_url, **_engine_kwargs)

if _apply_connect_timeouts:
    event.listen(engine, "connect", _set_pgbouncer_timeouts)


SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


class Base(DeclarativeBase):
    pass


def get_db() -> Generator[Session, None, None]:
    """Yield a SQLAlchemy database session per request."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
