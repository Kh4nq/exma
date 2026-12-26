"""Internal HTTP cron routes protected by X-Cron-Secret (DP-SYS2)."""

from __future__ import annotations

import hmac

from fastapi import APIRouter, Depends, Header, Query, Request
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError, ok_response
from app.database import get_db
from app.features.internal.cleanup_service import (
    DEFAULT_BATCH_SIZE,
    cleanup_expired_records,
)

internal_router = APIRouter(prefix="/internal", tags=["Internal"])


@internal_router.post("/cron/cleanup")
def trigger_expired_cleanup(
    request: Request,
    dry_run: bool = Query(default=False),
    batch_size: int = Query(default=DEFAULT_BATCH_SIZE, ge=1, le=5000),
    x_cron_secret: str | None = Header(default=None, alias="X-Cron-Secret"),
    db: Session = Depends(get_db),
):
    """Execute daily expired-record cleanup when authenticated with X-Cron-Secret."""
    configured = settings.cron_secret.strip()
    if not configured:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Endpoint nội bộ chưa được kích hoạt.",
        )
    if not x_cron_secret or not hmac.compare_digest(x_cron_secret, configured):
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Khóa xác thực cron không hợp lệ.",
        )
    summary = cleanup_expired_records(
        db,
        dry_run=dry_run,
        batch_size=batch_size,
    )
    return ok_response(summary, request)
