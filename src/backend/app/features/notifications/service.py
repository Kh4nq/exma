"""Service logic for Payment Profiles, Device Tokens, Notifications & FCM dispatch (BE7)."""

from __future__ import annotations

import logging
import os
from dataclasses import dataclass, replace
from pathlib import Path

from sqlalchemy import delete, func, select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.qr_storage import resolve_safe_qr_path
from app.core.time_utils import to_utc_iso, utc_now
from app.database import SessionLocal
from app.features.notifications.fcm_adapter import FcmSender, get_fcm_sender
from app.features.notifications.schemas import (
    NotificationListOut,
    NotificationOut,
    PaymentProfileOut,
    PaymentProfileUpdateRequest,
)
from app.models import (
    DeviceToken,
    Notification,
    ObligationLedger,
    PaymentProfile,
    TransferItem,
    User,
)

PRIVATE_QR_DIR = Path(os.getenv("PRIVATE_QR_DIR", "/app/private_qr"))
MAX_QR_BYTES = 5 * 1024 * 1024  # 5 MB per HD06 §3.4

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class NotificationEvent:
    user_id: str
    event_type: str
    resource_type: str
    resource_id: str
    event_dedup_key: str
    title: str
    body: str
    notification_id: str | None = None


# ---------------------------------------------------------------------------
# Payment Profiles & QR
# ---------------------------------------------------------------------------


def qr_file_exists(storage_key: str | None, base_dir: Path | None = None) -> bool:
    """Return True if storage_key resolves safely inside base_dir and exists on disk."""
    if not storage_key:
        return False
    qr_dir = base_dir or PRIVATE_QR_DIR
    try:
        target = resolve_safe_qr_path(storage_key, qr_dir)
    except AppError:
        return False
    return target.is_file()


def _serialize_profile(user: User, profile: PaymentProfile | None) -> dict:
    key = profile.qr_storage_key if profile else None
    has_qr = bool(key and qr_file_exists(key))
    return PaymentProfileOut(
        id=profile.id if profile else None,
        user_id=user.id,
        display_name=user.display_name,
        bank_name=profile.bank_name if profile else None,
        account_number=profile.account_number if profile else None,
        account_holder=profile.account_holder if profile else None,
        has_qr=has_qr,
        qr_storage_key=key if has_qr else None,
        version=profile.version if profile else 1,
        updated_at=to_utc_iso(profile.updated_at) if profile else None,
    ).model_dump()


def get_my_payment_profile(db: Session, *, current_user: User) -> dict:
    profile = db.scalar(
        select(PaymentProfile).where(PaymentProfile.user_id == current_user.id)
    )
    return _serialize_profile(current_user, profile)


def upsert_my_payment_profile(
    db: Session,
    *,
    current_user: User,
    body: PaymentProfileUpdateRequest,
) -> dict:
    profile = db.scalar(
        select(PaymentProfile)
        .where(PaymentProfile.user_id == current_user.id)
        .with_for_update()
    )
    now = utc_now()
    if profile is None:
        profile = PaymentProfile(
            id=uuid7_str(),
            user_id=current_user.id,
            bank_name=body.bank_name,
            account_number=body.account_number,
            account_holder=body.account_holder,
            qr_storage_key=None,
            version=1,
            updated_at=now,
        )
        db.add(profile)
    else:
        if profile.version != body.expected_version:
            raise AppError(
                status_code=409,
                code="VERSION_CONFLICT",
                message="Thông tin nhận tiền đã được cập nhật trước đó. Vui lòng tải lại.",
                details={
                    "current_version": profile.version,
                    "expected_version": body.expected_version,
                },
            )
        # Preserve existing qr_storage_key (never wipe QR when updating bank fields)
        profile.bank_name = body.bank_name
        profile.account_number = body.account_number
        profile.account_holder = body.account_holder
        profile.version += 1
        profile.updated_at = now

    db.flush()
    return _serialize_profile(current_user, profile)


def _can_view_payment_profile(db: Session, viewer_id: str, target_user_id: str) -> bool:
    """HD04 §4: Only self OR a debtor with an open/reserved obligation or active transfer paying target_user_id."""
    if viewer_id == target_user_id:
        return True

    has_open_obligation = db.scalar(
        select(ObligationLedger.id)
        .where(
            ObligationLedger.debtor_id == viewer_id,
            ObligationLedger.creditor_id == target_user_id,
            ObligationLedger.status.in_(["OPEN", "RESERVED"]),
            ObligationLedger.remaining_amount_vnd > 0,
        )
        .limit(1)
    )
    if has_open_obligation is not None:
        return True

    has_active_transfer = db.scalar(
        select(TransferItem.id)
        .where(
            TransferItem.payer_id == viewer_id,
            TransferItem.payee_id == target_user_id,
            TransferItem.status.in_(
                ["UNREPORTED", "PENDING_CONFIRMATION", "DISPUTED"]
            ),
        )
        .limit(1)
    )
    return has_active_transfer is not None


def get_user_payment_profile(
    db: Session, *, viewer_id: str, target_user_id: str
) -> dict:
    target = db.get(User, target_user_id)
    if target is None or not target.is_verified:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy người dùng.",
        )
    if not _can_view_payment_profile(db, viewer_id, target_user_id):
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không có quyền xem thông tin nhận tiền của người này.",
        )
    profile = db.scalar(
        select(PaymentProfile).where(PaymentProfile.user_id == target_user_id)
    )
    return _serialize_profile(target, profile)


def save_my_qr_image(
    db: Session,
    *,
    current_user: User,
    content: bytes,
    content_type: str,
) -> dict:
    if content_type not in ("image/png", "image/jpeg"):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Ảnh QR chỉ hỗ trợ định dạng PNG hoặc JPEG.",
        )
    if len(content) == 0 or len(content) > MAX_QR_BYTES:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Kích thước ảnh QR phải lớn hơn 0 và không quá 5 MB.",
        )

    PRIVATE_QR_DIR.mkdir(parents=True, exist_ok=True)
    ext = "png" if content_type == "image/png" else "jpg"
    filename = f"{current_user.id}.{ext}"
    file_path = resolve_safe_qr_path(filename, PRIVATE_QR_DIR)

    profile = db.scalar(
        select(PaymentProfile)
        .where(PaymentProfile.user_id == current_user.id)
        .with_for_update()
    )

    if profile and profile.qr_storage_key and profile.qr_storage_key != filename:
        try:
            old_path = resolve_safe_qr_path(profile.qr_storage_key, PRIVATE_QR_DIR)
            if old_path.is_file():
                old_path.unlink(missing_ok=True)
        except AppError:
            pass

    file_path.write_bytes(content)

    now = utc_now()
    if profile is None:
        profile = PaymentProfile(
            id=uuid7_str(),
            user_id=current_user.id,
            qr_storage_key=filename,
            version=1,
            updated_at=now,
        )
        db.add(profile)
    else:
        profile.qr_storage_key = filename
        profile.version += 1
        profile.updated_at = now
    db.flush()
    return _serialize_profile(current_user, profile)


def delete_my_qr_image(db: Session, *, current_user: User) -> dict:
    profile = db.scalar(
        select(PaymentProfile)
        .where(PaymentProfile.user_id == current_user.id)
        .with_for_update()
    )
    if profile and profile.qr_storage_key:
        try:
            old_path = resolve_safe_qr_path(profile.qr_storage_key, PRIVATE_QR_DIR)
            if old_path.is_file():
                old_path.unlink(missing_ok=True)
        except AppError:
            pass
        profile.qr_storage_key = None
        profile.version += 1
        profile.updated_at = utc_now()
        db.flush()
    return _serialize_profile(current_user, profile)


def get_transfer_payment_info(
    db: Session, *, transfer_id: str, current_user_id: str
) -> dict:
    transfer = db.get(TransferItem, transfer_id)
    if transfer is None or current_user_id not in (transfer.payer_id, transfer.payee_id):
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )
    payee = db.get(User, transfer.payee_id)
    profile = db.scalar(
        select(PaymentProfile).where(PaymentProfile.user_id == transfer.payee_id)
    )
    has_qr = bool(profile and qr_file_exists(profile.qr_storage_key))
    return {
        "transfer_id": transfer.id,
        "amount_vnd": transfer.amount_vnd,
        "recipient_id": transfer.payee_id,
        "recipient_name": payee.display_name if payee else transfer.payee_id,
        "bank_name": profile.bank_name if profile else None,
        "account_holder": profile.account_holder if profile else None,
        "account_number": profile.account_number if profile else None,
        "has_qr": has_qr,
    }


def get_transfer_recipient_qr_bytes(
    db: Session, *, transfer_id: str, current_user_id: str
) -> tuple[bytes, str]:
    transfer = db.get(TransferItem, transfer_id)
    if transfer is None or current_user_id not in (transfer.payer_id, transfer.payee_id):
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy ảnh QR.",
        )
    profile = db.scalar(
        select(PaymentProfile).where(PaymentProfile.user_id == transfer.payee_id)
    )
    if profile is None or not profile.qr_storage_key:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Người nhận chưa tải lên ảnh QR.",
        )
    file_path = resolve_safe_qr_path(profile.qr_storage_key, PRIVATE_QR_DIR)
    if not file_path.is_file():
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy tệp ảnh QR.",
        )
    media_type = (
        "image/png" if profile.qr_storage_key.lower().endswith(".png") else "image/jpeg"
    )
    return file_path.read_bytes(), media_type


# ---------------------------------------------------------------------------
# Device Tokens
# ---------------------------------------------------------------------------


def register_fcm_token(
    db: Session, *, current_user_id: str, fcm_token: str, platform: str
) -> dict:
    now = utc_now()
    existing = db.scalar(
        select(DeviceToken).where(DeviceToken.fcm_token == fcm_token)
    )
    if existing is not None:
        existing.user_id = current_user_id
        existing.platform = platform
        existing.updated_at = now
    else:
        db.add(
            DeviceToken(
                id=uuid7_str(),
                user_id=current_user_id,
                fcm_token=fcm_token,
                platform=platform,
                updated_at=now,
            )
        )
    db.flush()
    return {"registered": True, "platform": platform}


def unregister_fcm_token(
    db: Session, *, current_user_id: str, fcm_token: str | None = None
) -> dict:
    stmt = delete(DeviceToken).where(DeviceToken.user_id == current_user_id)
    if fcm_token:
        stmt = stmt.where(DeviceToken.fcm_token == fcm_token)
    db.execute(stmt)
    db.flush()
    return {"unregistered": True}


# ---------------------------------------------------------------------------
# Notifications & Post-Commit FCM Dispatch
# ---------------------------------------------------------------------------


def _serialize_notification(n: Notification) -> dict:
    return NotificationOut(
        id=n.id,
        event_type=n.event_type,
        resource_type=n.resource_type,
        resource_id=n.resource_id,
        title=n.title,
        body=n.body,
        is_read=n.is_read,
        created_at=to_utc_iso(n.created_at) or "",
    ).model_dump()


def list_notifications(
    db: Session,
    *,
    current_user_id: str,
    unread_only: bool = False,
    limit: int = 50,
    offset: int = 0,
) -> dict:
    unread_count = int(
        db.scalar(
            select(func.count(Notification.id)).where(
                Notification.user_id == current_user_id,
                Notification.is_read.is_(False),
            )
        )
        or 0
    )

    stmt = (
        select(Notification)
        .where(Notification.user_id == current_user_id)
        .order_by(Notification.created_at.desc(), Notification.id.desc())
    )
    if unread_only:
        stmt = stmt.where(Notification.is_read.is_(False))

    fetched = list(db.scalars(stmt.offset(offset).limit(limit + 1)).all())
    has_more = len(fetched) > limit
    rows = fetched[:limit]

    return NotificationListOut(
        items=[NotificationOut(**_serialize_notification(n)) for n in rows],
        unread_count=unread_count,
        has_more=has_more,
    ).model_dump()


def mark_notification_read(
    db: Session, *, notification_id: str, current_user_id: str
) -> dict:
    notif = db.get(Notification, notification_id)
    if notif is None or notif.user_id != current_user_id:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy thông báo.",
        )
    notif.is_read = True
    db.flush()
    return _serialize_notification(notif)


def mark_all_read(db: Session, *, current_user_id: str) -> dict:
    unread = list(
        db.scalars(
            select(Notification).where(
                Notification.user_id == current_user_id,
                Notification.is_read.is_(False),
            )
        ).all()
    )
    for n in unread:
        n.is_read = True
    db.flush()
    return {"marked_count": len(unread)}


def persist_notifications(
    db: Session, events: list[NotificationEvent]
) -> list[NotificationEvent]:
    """Persist deduplicated Notification rows inside the active transaction."""
    if not events:
        return []

    bind = db.get_bind()
    is_postgres = bind is not None and bind.dialect.name == "postgresql"
    keys = [e.event_dedup_key for e in events]
    existing_keys = set(
        db.scalars(
            select(Notification.event_dedup_key).where(
                Notification.event_dedup_key.in_(keys)
            )
        ).all()
    )

    inserted: list[NotificationEvent] = []
    now = utc_now()
    for ev in events:
        if ev.event_dedup_key in existing_keys:
            continue
        existing_keys.add(ev.event_dedup_key)
        notif_id = uuid7_str()
        if is_postgres:
            stmt = (
                pg_insert(Notification)
                .values(
                    id=notif_id,
                    user_id=ev.user_id,
                    event_type=ev.event_type,
                    resource_type=ev.resource_type,
                    resource_id=ev.resource_id,
                    event_dedup_key=ev.event_dedup_key,
                    title=ev.title,
                    body=ev.body,
                    is_read=False,
                    created_at=now,
                )
                .on_conflict_do_nothing(index_elements=["event_dedup_key"])
                .returning(Notification.id)
            )
            created_id = db.scalar(stmt)
            if created_id is None:
                continue
            inserted.append(replace(ev, notification_id=created_id))
        else:
            db.add(
                Notification(
                    id=notif_id,
                    user_id=ev.user_id,
                    event_type=ev.event_type,
                    resource_type=ev.resource_type,
                    resource_id=ev.resource_id,
                    event_dedup_key=ev.event_dedup_key,
                    title=ev.title,
                    body=ev.body,
                    is_read=False,
                    created_at=now,
                )
            )
            inserted.append(replace(ev, notification_id=notif_id))

    db.flush()
    return inserted


def _resolve_fcm_sender(fcm_sender: FcmSender | None = None) -> FcmSender:
    return fcm_sender or get_fcm_sender(
        settings.app_env,
        settings.firebase_credentials_path,
        settings.firebase_credentials_json,
    )


def _send_fcm_events(
    events: list[NotificationEvent],
    tokens_by_user: dict[str, list[str]],
    sender: FcmSender,
) -> list[str]:
    invalid_tokens: list[str] = []
    for ev in events:
        tokens = tokens_by_user.get(ev.user_id, [])
        if not tokens:
            continue
        try:
            dead = sender.send_push(
                tokens=tokens,
                title=ev.title,
                body=ev.body,
                data={
                    "notification_id": ev.notification_id or "",
                    "type": ev.event_type,
                    "event_type": ev.event_type,
                    "ref_type": ev.resource_type,
                    "resource_type": ev.resource_type,
                    "ref_id": ev.resource_id,
                    "resource_id": ev.resource_id,
                    "title": ev.title,
                    "body": ev.body,
                },
            )
            if dead:
                invalid_tokens.extend(dead)
        except Exception as exc:  # noqa: BLE001
            # Never propagate FCM errors; never log sensitive user/token details
            logger.warning(
                "FCM dispatch failed (non-fatal) event_type=%s resource=%s:%s err=%s",
                ev.event_type,
                ev.resource_type,
                ev.resource_id,
                type(exc).__name__,
            )
    return list(dict.fromkeys(invalid_tokens))


def dispatch_fcm_background(
    events: list[NotificationEvent],
    fcm_sender: FcmSender | None = None,
) -> None:
    """FastAPI BackgroundTasks entrypoint: opens short SessionLocal() sessions, never uses request db."""
    if not events:
        return
    sender = _resolve_fcm_sender(fcm_sender)
    user_ids = {e.user_id for e in events}
    tokens_by_user: dict[str, list[str]] = {}

    with SessionLocal() as read_db:
        for dt in read_db.scalars(
            select(DeviceToken).where(DeviceToken.user_id.in_(user_ids))
        ).all():
            tokens_by_user.setdefault(dt.user_id, []).append(dt.fcm_token)

    invalid_tokens = _send_fcm_events(events, tokens_by_user, sender)
    if invalid_tokens:
        try:
            with SessionLocal() as cleanup_db:
                cleanup_db.execute(
                    delete(DeviceToken).where(DeviceToken.fcm_token.in_(invalid_tokens))
                )
                cleanup_db.commit()
        except Exception as exc:  # noqa: BLE001
            logger.warning("FCM dead-token cleanup failed: %s", type(exc).__name__)


def dispatch_fcm_post_commit(
    db: Session,
    events: list[NotificationEvent],
    fcm_sender: FcmSender | None = None,
) -> None:
    """Send FCM pushes synchronously AFTER db.commit() (kept for direct/unit callers)."""
    if not events:
        return
    sender = _resolve_fcm_sender(fcm_sender)

    user_ids = {e.user_id for e in events}
    tokens_by_user: dict[str, list[str]] = {}
    for dt in db.scalars(
        select(DeviceToken).where(DeviceToken.user_id.in_(user_ids))
    ).all():
        tokens_by_user.setdefault(dt.user_id, []).append(dt.fcm_token)
    # Release the read-only DB transaction and pool connection before external HTTPS push calls.
    db.rollback()

    invalid_tokens = _send_fcm_events(events, tokens_by_user, sender)
    if invalid_tokens:
        try:
            db.execute(
                delete(DeviceToken).where(DeviceToken.fcm_token.in_(invalid_tokens))
            )
            db.commit()
        except Exception as exc:  # noqa: BLE001
            db.rollback()
            logger.warning("FCM dead-token cleanup failed: %s", type(exc).__name__)
