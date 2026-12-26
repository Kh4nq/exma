"""Daily retention cleanup service for expired auth, idempotency, invite & reminder rows (DP-SYS2)."""

from __future__ import annotations

from datetime import datetime, timedelta

from sqlalchemy import and_, delete, func, or_, select
from sqlalchemy.orm import Session

from app.core.time_utils import ensure_utc, to_utc_iso, utc_now
from app.models import (
    DebtReminder,
    EmailChallenge,
    GroupInviteCode,
    IdempotencyRecord,
    RefreshToken,
)

DEFAULT_BATCH_SIZE = 500


def cleanup_expired_records(
    db: Session,
    *,
    now: datetime | None = None,
    dry_run: bool = False,
    batch_size: int = DEFAULT_BATCH_SIZE,
) -> dict:
    """Purge expired operational rows in bounded batches without touching ledger or notifications."""
    if batch_size < 1:
        raise ValueError("batch_size must be >= 1")

    ref_now = ensure_utc(now) if now is not None else utc_now()
    challenge_cutoff = ref_now - timedelta(days=1)
    revoked_token_cutoff = ref_now - timedelta(days=7)
    reminder_cutoff = ref_now - timedelta(days=30)

    targets = [
        (
            "email_challenges",
            EmailChallenge,
            or_(
                EmailChallenge.expires_at < challenge_cutoff,
                and_(
                    EmailChallenge.consumed_at.is_not(None),
                    EmailChallenge.consumed_at < challenge_cutoff,
                ),
            ),
        ),
        (
            "idempotency_records",
            IdempotencyRecord,
            IdempotencyRecord.expires_at < ref_now,
        ),
        (
            "refresh_tokens",
            RefreshToken,
            or_(
                RefreshToken.expires_at < ref_now,
                and_(
                    RefreshToken.revoked_at.is_not(None),
                    RefreshToken.revoked_at < revoked_token_cutoff,
                ),
            ),
        ),
        (
            "group_invite_codes",
            GroupInviteCode,
            GroupInviteCode.expires_at < ref_now,
        ),
        (
            "debt_reminders",
            DebtReminder,
            DebtReminder.created_at < reminder_cutoff,
        ),
    ]

    counts: dict[str, int] = {}
    for table_name, model, condition in targets:
        if dry_run:
            counts[table_name] = int(
                db.scalar(select(func.count()).select_from(model).where(condition)) or 0
            )
            continue

        deleted_total = 0
        while True:
            ids = list(db.scalars(select(model.id).where(condition).limit(batch_size)))
            if not ids:
                break
            res = db.execute(delete(model).where(model.id.in_(ids)))
            db.commit()
            deleted_total += int(res.rowcount or 0)
        counts[table_name] = deleted_total

    return {
        "dry_run": dry_run,
        "batch_size": batch_size,
        "executed_at": to_utc_iso(ref_now),
        "counts": counts,
        "total": sum(counts.values()),
    }
