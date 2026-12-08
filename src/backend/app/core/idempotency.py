"""Atomic Idempotency-Key helper using idempotency_records table per HD01 §6."""

from __future__ import annotations

import hashlib
import json
from collections.abc import Callable
from datetime import timedelta
from typing import Any

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlalchemy import delete, select, text
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.exc import IntegrityError, OperationalError
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.ids import uuid7_str
from app.core.time_utils import utc_now
from app.models import IdempotencyRecord

IDEMPOTENCY_TTL_DAYS = 7


def compute_request_hash(payload: Any) -> str:
    """Compute deterministic SHA-256 hex digest for a JSON-serializable payload (HD01 §6.1)."""
    if payload is None:
        return hashlib.sha256(b"").hexdigest()
    canonical = json.dumps(payload, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def _resolve_existing_record(
    db: Session,
    rec: IdempotencyRecord,
    *,
    req_hash: str,
) -> JSONResponse:
    if rec.request_hash != req_hash:
        db.rollback()
        raise AppError(
            status_code=409,
            code="IDEMPOTENCY_PAYLOAD_MISMATCH",
            message="Idempotency-Key đã được dùng cho một nội dung yêu cầu khác.",
        )
    if rec.status == "COMPLETED" and rec.response_body is not None:
        return JSONResponse(
            status_code=rec.response_status_code or 200,
            content=json.loads(rec.response_body),
            headers={"X-Idempotent-Replayed": "true"},
        )
    db.rollback()
    raise AppError(
        status_code=409,
        code="IDEMPOTENCY_IN_PROGRESS",
        message="Yêu cầu với Idempotency-Key này đang được xử lý.",
    )


def _load_record(
    db: Session,
    *,
    actor_user_id: str,
    method: str,
    path: str,
    key: str,
) -> IdempotencyRecord | None:
    return db.scalar(
        select(IdempotencyRecord).where(
            IdempotencyRecord.actor_user_id == actor_user_id,
            IdempotencyRecord.http_method == method,
            IdempotencyRecord.request_path == path,
            IdempotencyRecord.idempotency_key == key,
        )
    )


def _reset_lock_timeout(db: Session, is_postgres: bool) -> None:
    if is_postgres:
        db.execute(text("SET LOCAL lock_timeout = '0'"))


def check_idempotency(
    db: Session,
    *,
    actor_user_id: str,
    request: Request,
    idempotency_key: str | None,
    payload: Any,
    authorize: Callable[[], None] | None = None,
) -> tuple[JSONResponse | None, str | None]:
    """Atomically claim or replay an Idempotency-Key per HD01 §6.2.

    Returns:
        (cached_response, request_hash)
        If cached_response is not None, caller should return it immediately.
    """
    if not idempotency_key or not idempotency_key.strip():
        return None, None

    key = idempotency_key.strip()
    if len(key) > 128:
        raise AppError(
            status_code=400,
            code="BAD_REQUEST",
            message="Idempotency-Key không được vượt quá 128 ký tự.",
        )

    method = request.method.upper()
    path = request.url.path
    req_hash = compute_request_hash(payload)
    now = utc_now()
    expires_at = now + timedelta(days=IDEMPOTENCY_TTL_DAYS)

    bind = db.get_bind()
    is_postgres = bind is not None and bind.dialect.name == "postgresql"

    # Atomically prune expired key records before attempting claim (safe under concurrency).
    db.execute(
        delete(IdempotencyRecord).where(
            IdempotencyRecord.actor_user_id == actor_user_id,
            IdempotencyRecord.http_method == method,
            IdempotencyRecord.request_path == path,
            IdempotencyRecord.idempotency_key == key,
            IdempotencyRecord.expires_at <= now,
        )
    )

    existing = _load_record(
        db, actor_user_id=actor_user_id, method=method, path=path, key=key
    )
    if existing is not None:
        if authorize is not None:
            authorize()
        return _resolve_existing_record(db, existing, req_hash=req_hash), req_hash

    if is_postgres:
        db.execute(text("SET LOCAL lock_timeout = '3s'"))

    try:
        if is_postgres:
            stmt = (
                pg_insert(IdempotencyRecord)
                .values(
                    id=uuid7_str(),
                    actor_user_id=actor_user_id,
                    http_method=method,
                    request_path=path,
                    idempotency_key=key,
                    request_hash=req_hash,
                    status="IN_PROGRESS",
                    created_at=now,
                    expires_at=expires_at,
                )
                .on_conflict_do_nothing(
                    index_elements=[
                        "actor_user_id",
                        "http_method",
                        "request_path",
                        "idempotency_key",
                    ]
                )
                .returning(IdempotencyRecord.id)
            )
            inserted_id = db.scalar(stmt)
            _reset_lock_timeout(db, is_postgres)
            if inserted_id is None:
                winner = _load_record(
                    db, actor_user_id=actor_user_id, method=method, path=path, key=key
                )
                if winner is not None:
                    if authorize is not None:
                        authorize()
                    return _resolve_existing_record(db, winner, req_hash=req_hash), req_hash
                db.rollback()
                raise AppError(
                    status_code=409,
                    code="IDEMPOTENCY_IN_PROGRESS",
                    message="Yêu cầu với Idempotency-Key này đang được xử lý.",
                )
        else:
            with db.begin_nested():
                db.add(
                    IdempotencyRecord(
                        id=uuid7_str(),
                        actor_user_id=actor_user_id,
                        http_method=method,
                        request_path=path,
                        idempotency_key=key,
                        request_hash=req_hash,
                        status="IN_PROGRESS",
                        created_at=now,
                        expires_at=expires_at,
                    )
                )
                db.flush()
    except IntegrityError:
        _reset_lock_timeout(db, is_postgres)
        winner = _load_record(
            db, actor_user_id=actor_user_id, method=method, path=path, key=key
        )
        if winner is not None:
            if authorize is not None:
                authorize()
            return _resolve_existing_record(db, winner, req_hash=req_hash), req_hash
        db.rollback()
        raise AppError(
            status_code=409,
            code="IDEMPOTENCY_IN_PROGRESS",
            message="Yêu cầu với Idempotency-Key này đang được xử lý.",
        )
    except OperationalError as exc:
        pgcode = getattr(getattr(exc, "orig", None), "pgcode", None)
        is_lock_timeout = pgcode in ("55P03", "57014") or (
            "lock timeout" in str(exc).lower() or "database is locked" in str(exc).lower()
        )
        if is_lock_timeout:
            db.rollback()
            raise AppError(
                status_code=409,
                code="IDEMPOTENCY_IN_PROGRESS",
                message="Yêu cầu với Idempotency-Key này đang được xử lý.",
            ) from exc
        raise

    return None, req_hash


def save_idempotency_record(
    db: Session,
    *,
    actor_user_id: str,
    request: Request,
    idempotency_key: str | None,
    request_hash: str | None,
    response: JSONResponse,
) -> None:
    """Finalize IN_PROGRESS record to COMPLETED within the same transaction."""
    if not idempotency_key or not idempotency_key.strip() or not request_hash:
        return

    key = idempotency_key.strip()
    method = request.method.upper()
    path = request.url.path
    now = utc_now()
    expires_at = now + timedelta(days=IDEMPOTENCY_TTL_DAYS)
    body_str = response.body.decode("utf-8")

    rec = _load_record(
        db, actor_user_id=actor_user_id, method=method, path=path, key=key
    )
    if rec is not None:
        rec.status = "COMPLETED"
        rec.response_status_code = response.status_code
        rec.response_body = body_str
        rec.expires_at = expires_at
        db.flush()
        return

    try:
        with db.begin_nested():
            db.add(
                IdempotencyRecord(
                    id=uuid7_str(),
                    actor_user_id=actor_user_id,
                    http_method=method,
                    request_path=path,
                    idempotency_key=key,
                    request_hash=request_hash,
                    status="COMPLETED",
                    response_status_code=response.status_code,
                    response_body=body_str,
                    created_at=now,
                    expires_at=expires_at,
                )
            )
            db.flush()
    except IntegrityError:
        db.rollback()
        raise AppError(
            status_code=409,
            code="IDEMPOTENCY_IN_PROGRESS",
            message="Yêu cầu với Idempotency-Key này đang được xử lý đồng thời.",
        )
