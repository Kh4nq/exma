"""Idempotency-Key helper using idempotency_records table."""

from __future__ import annotations

import hashlib
import json
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.models import IdempotencyRecord

IDEMPOTENCY_TTL_HOURS = 24


def compute_request_hash(payload: Any) -> str:
    """Compute deterministic SHA-256 hex digest for a JSON-serializable payload."""
    canonical = json.dumps(payload, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def check_idempotency(
    db: Session,
    *,
    actor_user_id: str,
    request: Request,
    idempotency_key: str | None,
    payload: Any,
) -> tuple[JSONResponse | None, str | None]:
    """Check if an Idempotency-Key was already processed.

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
            code="INVALID_IDEMPOTENCY_KEY",
            message="Idempotency-Key không được vượt quá 128 ký tự.",
        )

    req_hash = compute_request_hash(payload)
    now = datetime.now(timezone.utc)

    rec = db.scalar(
        select(IdempotencyRecord).where(
            IdempotencyRecord.actor_user_id == actor_user_id,
            IdempotencyRecord.http_method == request.method,
            IdempotencyRecord.request_path == request.url.path,
            IdempotencyRecord.idempotency_key == key,
        )
    )

    if rec is not None:
        expires_at = rec.expires_at
        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=timezone.utc)
        if expires_at <= now:
            db.delete(rec)
            db.flush()
        else:
            if rec.request_hash != req_hash:
                raise AppError(
                    status_code=409,
                    code="IDEMPOTENCY_KEY_REUSED",
                    message="Idempotency-Key đã được dùng cho một nội dung yêu cầu khác.",
                )
            if rec.status == "COMPLETED" and rec.response_body is not None:
                return (
                    JSONResponse(
                        status_code=rec.response_status_code or 200,
                        content=json.loads(rec.response_body),
                    ),
                    req_hash,
                )
            raise AppError(
                status_code=409,
                code="IDEMPOTENCY_IN_PROGRESS",
                message="Yêu cầu với Idempotency-Key này đang được xử lý.",
            )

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
    """Persist completed response into idempotency_records within the same transaction."""
    if not idempotency_key or not idempotency_key.strip() or not request_hash:
        return

    rec = IdempotencyRecord(
        id=str(uuid.uuid4()),
        actor_user_id=actor_user_id,
        http_method=request.method,
        request_path=request.url.path,
        idempotency_key=idempotency_key.strip(),
        request_hash=request_hash,
        status="COMPLETED",
        response_status_code=response.status_code,
        response_body=response.body.decode("utf-8"),
        expires_at=datetime.now(timezone.utc) + timedelta(hours=IDEMPOTENCY_TTL_HOURS),
    )
    db.add(rec)
