"""Service logic for Payment Profiles, Device Tokens, Notifications & FCM dispatch (BE7)."""

from __future__ import annotations

import logging
import math
import os
from dataclasses import dataclass, replace
from datetime import timedelta
from pathlib import Path

from sqlalchemy import delete, func, or_, select, text
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.qr_storage import (
    LocalQrStorageBackend,
    QrStorageBackend,
    get_qr_storage_backend,
    validate_safe_qr_key,
)
from app.core.time_utils import ensure_utc, to_utc_iso, utc_now
from app.database import SessionLocal
from app.features.notifications.fcm_adapter import FcmSender, get_fcm_sender
from app.features.notifications.schemas import (
    DebtRemindOut,
    DebtRemindRequest,
    NotificationListOut,
    NotificationOut,
    PaymentProfileOut,
    PaymentProfileUpdateRequest,
)
from app.models import (
    Bill,
    DebtReminder,
    DeviceToken,
    Group,
    GroupMember,
    Notification,
    ObligationLedger,
    PaymentProfile,
    SettlementBatch,
    TransferItem,
    User,
)

PRIVATE_QR_DIR = Path(os.getenv("PRIVATE_QR_DIR", settings.private_qr_dir))
MAX_QR_BYTES = 5 * 1024 * 1024  # 5 MB per HD06 §3.4
DEBT_REMIND_COOLDOWN_HOURS = 24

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


def _get_qr_storage(base_dir: Path | None = None) -> QrStorageBackend:
    if base_dir is not None:
        return LocalQrStorageBackend(base_dir)
    return get_qr_storage_backend(local_base_dir=PRIVATE_QR_DIR)


def qr_file_exists(storage_key: str | None, base_dir: Path | None = None) -> bool:
    """Return True if storage_key resolves safely and exists in configured storage."""
    if not storage_key:
        return False
    return _get_qr_storage(base_dir).exists(storage_key)


@dataclass(frozen=True)
class QrAvailability:
    has_qr: bool
    unavailable: bool = False


def qr_availability(key: str | None) -> QrAvailability:
    """Keep configured QR metadata on transient errors without hiding failures on image reads."""
    if not key:
        return QrAvailability(False)
    try:
        return QrAvailability(qr_file_exists(key))
    except AppError as exc:
        if exc.status_code != 503 or exc.code != "QR_STORAGE_UNAVAILABLE":
            raise
        # Older clients use has_qr to offer replacement and retry for a saved image.
        return QrAvailability(True, unavailable=True)


def _serialize_profile(
    user: User, profile: PaymentProfile | None, *, qr_just_uploaded: bool = False
) -> dict:
    key = profile.qr_storage_key if profile else None
    qr = QrAvailability(True) if qr_just_uploaded else qr_availability(key)
    return PaymentProfileOut(
        id=profile.id if profile else None,
        user_id=user.id,
        display_name=user.display_name,
        bank_name=profile.bank_name if profile else None,
        account_number=profile.account_number if profile else None,
        account_holder=profile.account_holder if profile else None,
        has_qr=qr.has_qr,
        qr_unavailable=qr.unavailable,
        qr_storage_key=key if qr.has_qr else None,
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


def _discard_failed_upload(storage: QrStorageBackend, filename: str) -> None:
    """Retry once under the profile lock, before a later upload can reuse this key."""
    for attempt in range(2):
        try:
            storage.delete(filename)
            return
        except AppError as exc:
            if attempt == 0 and exc.status_code == 503:
                continue
            logger.warning("QR rollback cleanup deferred until next delete: %s", exc.code)
            return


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

    ext = "png" if content_type == "image/png" else "jpg"
    filename = validate_safe_qr_key(f"{current_user.id}.{ext}")
    storage = _get_qr_storage()

    profile = db.scalar(
        select(PaymentProfile)
        .where(PaymentProfile.user_id == current_user.id)
        .with_for_update()
    )

    storage.put_bytes(filename, content, content_type)

    if profile and profile.qr_storage_key and profile.qr_storage_key != filename:
        try:
            storage.delete(profile.qr_storage_key)
        except AppError as exc:
            if exc.status_code != 422:
                _discard_failed_upload(storage, filename)
                raise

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
    # PUT already succeeded. A failing HEAD here could roll back to a deleted key.
    return _serialize_profile(current_user, profile, qr_just_uploaded=True)


def delete_my_qr_image(db: Session, *, current_user: User) -> dict:
    profile = db.scalar(
        select(PaymentProfile)
        .where(PaymentProfile.user_id == current_user.id)
        .with_for_update()
    )
    if profile and profile.qr_storage_key:
        storage = _get_qr_storage()
        # A failed format change can leave the other key behind after rollback.
        # Delete it first so a storage outage leaves the live QR available for retry.
        png, jpg = f"{current_user.id}.png", f"{current_user.id}.jpg"
        if profile.qr_storage_key in (png, jpg):
            storage.delete(jpg if profile.qr_storage_key == png else png)
        try:
            storage.delete(profile.qr_storage_key)
        except AppError as exc:
            if exc.status_code != 422:
                raise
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
    qr = qr_availability(profile.qr_storage_key if profile else None)
    return {
        "transfer_id": transfer.id,
        "amount_vnd": transfer.amount_vnd,
        "recipient_id": transfer.payee_id,
        "recipient_name": payee.display_name if payee else transfer.payee_id,
        "bank_name": profile.bank_name if profile else None,
        "account_holder": profile.account_holder if profile else None,
        "account_number": profile.account_number if profile else None,
        "has_qr": qr.has_qr,
        "qr_unavailable": qr.unavailable,
    }


def _read_profile_qr_bytes(
    profile: PaymentProfile | None,
    *,
    missing_message: str,
) -> tuple[bytes, str]:
    """Read raw QR image bytes and MIME type safely from a PaymentProfile."""
    if profile is None or not profile.qr_storage_key:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message=missing_message,
        )
    raw_bytes = _get_qr_storage().get_bytes(profile.qr_storage_key)
    if raw_bytes is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy tệp ảnh QR.",
        )
    media_type = (
        "image/png" if profile.qr_storage_key.lower().endswith(".png") else "image/jpeg"
    )
    return raw_bytes, media_type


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
    return _read_profile_qr_bytes(
        profile,
        missing_message="Người nhận chưa tải lên ảnh QR.",
    )


def get_my_qr_bytes(db: Session, *, current_user: User) -> tuple[bytes, str]:
    """Return raw QR image bytes and content type for the authenticated user."""
    profile = db.scalar(
        select(PaymentProfile).where(PaymentProfile.user_id == current_user.id)
    )
    return _read_profile_qr_bytes(
        profile,
        missing_message="Bạn chưa tải lên ảnh QR.",
    )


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


# ---------------------------------------------------------------------------
# Debt Reminders (BE-K2)
# ---------------------------------------------------------------------------


def _require_reminder_members(
    db: Session, group_id: str, sender_id: str, target_id: str
) -> None:
    # The batch lock serializes transfer mutations; member row locks block revocation.
    members = set(
        db.scalars(
            select(GroupMember.user_id)
            .where(
                GroupMember.group_id == group_id,
                GroupMember.user_id.in_((sender_id, target_id)),
            )
            .order_by(GroupMember.user_id)
            .with_for_update(read=True)
        ).all()
    )
    if sender_id not in members:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không còn quyền truy cập nhóm này.",
        )
    if target_id not in members:
        raise AppError(
            status_code=422,
            code="NO_OPEN_DEBT",
            message="Người được nhắc không thuộc nhóm này.",
        )


def _authorize_and_validate_remind_scope(
    db: Session,
    *,
    sender_id: str,
    target_user_id: str,
    group_id: str | None,
    transfer_id: str | None,
    replay: bool = False,
) -> int:
    """Validate target existence, scope membership, and open-debt or active-transfer relation."""
    if target_user_id == sender_id:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Không thể tự gửi nhắc nợ cho chính mình.",
        )

    target_user = db.scalar(
        select(User)
        .where(User.id == target_user_id)
        .with_for_update(read=True)
        .execution_options(populate_existing=True)
    )
    if target_user is None or not target_user.is_verified:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy người dùng.",
        )

    if group_id is not None:
        group = db.scalar(
            select(Group)
            .where(Group.id == group_id)
            .with_for_update(key_share=True)
            .execution_options(populate_existing=True)
        )
        if group is None:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy nhóm.",
            )
        _require_reminder_members(db, group_id, sender_id, target_user_id)

    if transfer_id is not None:
        batch_id = db.scalar(
            select(TransferItem.batch_id).where(TransferItem.id == transfer_id)
        )
        batch = db.scalar(
            select(SettlementBatch)
            .where(SettlementBatch.id == batch_id)
            .with_for_update(read=True)
            .execution_options(populate_existing=True)
        )
        transfer = db.scalar(
            select(TransferItem)
            .where(TransferItem.id == transfer_id)
            .with_for_update(read=True)
            .execution_options(populate_existing=True)
        )
        if transfer is None:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy lệnh chuyển tiền.",
            )
        if sender_id not in (transfer.payer_id, transfer.payee_id):
            raise AppError(
                status_code=403,
                code="FORBIDDEN",
                message="Bạn không có quyền gửi nhắc nhở cho lệnh chuyển tiền này.",
            )
        expected_peer = (
            transfer.payer_id if sender_id == transfer.payee_id else transfer.payee_id
        )
        if target_user_id != expected_peer:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Người được nhắc không khớp với lệnh chuyển tiền đã chọn.",
            )
        if batch is None:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy đợt tất toán.",
            )
        if group_id is not None and batch.group_id != group_id:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Lệnh chuyển tiền không thuộc nhóm đã chọn.",
            )
        if group_id is None and batch.group_id is not None:
            # A transfer ID must not bypass actual group access by omitting group_id.
            _require_reminder_members(db, batch.group_id, sender_id, target_user_id)
        if replay:
            return 0
        if batch.status != "ISSUED" or transfer.status == "CONFIRMED":
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Lệnh chuyển tiền đã hoàn tất hoặc không còn hoạt động.",
            )
        if (
            transfer.status in ("UNREPORTED", "DISPUTED")
            and sender_id != transfer.payee_id
        ):
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Chỉ bên nhận tiền mới có thể nhắc chuyển khoản cho lệnh này.",
            )
        return transfer.amount_vnd

    if replay:
        return 0

    eligible_groups: set[str] = set()
    if group_id is None:
        membership: dict[str, set[str]] = {}
        rows = db.execute(
            select(GroupMember.group_id, GroupMember.user_id)
            .where(GroupMember.user_id.in_((sender_id, target_user_id)))
            .order_by(GroupMember.group_id, GroupMember.user_id)
            .with_for_update(read=True)
        ).all()
        for gid, uid in rows:
            membership.setdefault(gid, set()).add(uid)
        eligible_groups = {gid for gid, users in membership.items() if len(users) == 2}

    # Match transfer mutations' batch -> transfer -> ledger lock order.
    pair_transfers = select(TransferItem.batch_id).where(
        or_(
            (TransferItem.payer_id == sender_id)
            & (TransferItem.payee_id == target_user_id),
            (TransferItem.payer_id == target_user_id)
            & (TransferItem.payee_id == sender_id),
        )
    )
    batches = select(SettlementBatch).where(
        SettlementBatch.id.in_(pair_transfers),
        SettlementBatch.status == "ISSUED",
    )
    if group_id is not None:
        batches = batches.where(SettlementBatch.group_id == group_id)
    else:
        batches = batches.where(
            or_(
                SettlementBatch.group_id.is_(None),
                SettlementBatch.group_id.in_(eligible_groups),
            )
        )
    db.scalars(
        batches.order_by(SettlementBatch.id)
        .with_for_update(read=True)
        .execution_options(populate_existing=True)
    ).all()

    ob_stmt = (
        select(ObligationLedger)
        .join(Bill, Bill.id == ObligationLedger.bill_id)
        .where(
            Bill.status == "CONFIRMED",
            ObligationLedger.status.in_(("OPEN", "RESERVED")),
            ObligationLedger.remaining_amount_vnd > 0,
            or_(
                (ObligationLedger.debtor_id == target_user_id)
                & (ObligationLedger.creditor_id == sender_id),
                (ObligationLedger.debtor_id == sender_id)
                & (ObligationLedger.creditor_id == target_user_id),
            ),
        )
    )
    if group_id is not None:
        ob_stmt = ob_stmt.where(Bill.group_id == group_id)
    else:
        ob_stmt = ob_stmt.where(
            or_(Bill.group_id.is_(None), Bill.group_id.in_(eligible_groups))
        )

    net_owed_to_sender = 0
    for ob in db.scalars(
        ob_stmt.order_by(ObligationLedger.id)
        .with_for_update(of=ObligationLedger)
        .execution_options(populate_existing=True)
    ).all():
        if ob.creditor_id == sender_id:
            net_owed_to_sender += ob.remaining_amount_vnd
        else:
            net_owed_to_sender -= ob.remaining_amount_vnd

    transfer_stmt = (
        select(TransferItem.id)
        .join(SettlementBatch, SettlementBatch.id == TransferItem.batch_id)
        .where(
            SettlementBatch.status == "ISSUED",
            or_(
                (TransferItem.payee_id == sender_id)
                & (TransferItem.payer_id == target_user_id)
                & (
                    TransferItem.status.in_(
                        ("UNREPORTED", "PENDING_CONFIRMATION", "DISPUTED")
                    )
                ),
                (TransferItem.payer_id == sender_id)
                & (TransferItem.payee_id == target_user_id)
                & (TransferItem.status == "PENDING_CONFIRMATION"),
            ),
        )
        .limit(1)
    )
    if group_id is not None:
        transfer_stmt = transfer_stmt.where(SettlementBatch.group_id == group_id)
    else:
        transfer_stmt = transfer_stmt.where(
            or_(
                SettlementBatch.group_id.is_(None),
                SettlementBatch.group_id.in_(eligible_groups),
            )
        )

    has_active_transfer = db.scalar(transfer_stmt) is not None
    if net_owed_to_sender <= 0 and not has_active_transfer:
        raise AppError(
            status_code=422,
            code="NO_OPEN_DEBT",
            message="Không có khoản nợ mở hoặc lệnh chuyển chưa xác nhận cần nhắc trong phạm vi này.",
        )

    return max(0, net_owed_to_sender)


def authorize_debt_reminder_replay(
    db: Session, *, sender_id: str, body: DebtRemindRequest
) -> None:
    _authorize_and_validate_remind_scope(
        db,
        sender_id=sender_id,
        target_user_id=body.target_user_id,
        group_id=body.group_id,
        transfer_id=body.transfer_id,
        replay=True,
    )


def create_debt_reminder(
    db: Session,
    *,
    current_user: User,
    body: DebtRemindRequest,
) -> tuple[dict, list[NotificationEvent]]:
    """Enforce 24h cooldown per (sender, target) pair, persist reminder & DEBT_REMINDER notification."""
    bind = db.get_bind()
    if bind is not None and bind.dialect.name == "postgresql":
        # Serialize concurrent reminder checks per (sender, target) without changing DB schema.
        db.execute(
            text(
                "SELECT pg_advisory_xact_lock(hashtext(:lock_ns), hashtext(:lock_target))"
            ),
            {
                "lock_ns": f"debt_remind:{current_user.id}",
                "lock_target": body.target_user_id,
            },
        )

    owed_amount_vnd = _authorize_and_validate_remind_scope(
        db,
        sender_id=current_user.id,
        target_user_id=body.target_user_id,
        group_id=body.group_id,
        transfer_id=body.transfer_id,
    )

    now = utc_now()
    cutoff = now - timedelta(hours=DEBT_REMIND_COOLDOWN_HOURS)
    recent = db.scalar(
        select(DebtReminder)
        .where(
            DebtReminder.sender_id == current_user.id,
            DebtReminder.target_user_id == body.target_user_id,
            DebtReminder.created_at > cutoff,
        )
        .order_by(DebtReminder.created_at.desc(), DebtReminder.id.desc())
        .limit(1)
    )
    if recent is not None:
        next_allowed_at = ensure_utc(recent.created_at) + timedelta(
            hours=DEBT_REMIND_COOLDOWN_HOURS
        )
        retry_after_seconds = max(1, math.ceil((next_allowed_at - now).total_seconds()))
        raise AppError(
            status_code=429,
            code="RATE_LIMITED",
            message="Bạn đã gửi lời nhắc gần đây. Vui lòng thử lại sau 24 giờ.",
            details={
                "retry_after_seconds": retry_after_seconds,
                "next_allowed_at": to_utc_iso(next_allowed_at),
            },
        )

    reminder = DebtReminder(
        id=uuid7_str(),
        sender_id=current_user.id,
        target_user_id=body.target_user_id,
        created_at=now,
    )
    db.add(reminder)
    db.flush()

    resource_type = "TRANSFER" if body.transfer_id else "DEBTS"
    resource_id = body.transfer_id or current_user.id
    if body.message:
        body_text = f"{current_user.display_name}: {body.message}"
    elif body.transfer_id:
        body_text = (
            f"{current_user.display_name} nhắc bạn kiểm tra lệnh chuyển tiền đang chờ xử lý."
        )
    elif owed_amount_vnd > 0:
        body_text = (
            f"{current_user.display_name} nhắc bạn thanh toán khoản nợ {owed_amount_vnd:,} đ."
        )
    else:
        body_text = (
            f"{current_user.display_name} nhắc bạn kiểm tra khoản công nợ đang mở."
        )

    saved_events = persist_notifications(
        db,
        [
            NotificationEvent(
                user_id=body.target_user_id,
                event_type="DEBT_REMINDER",
                resource_type=resource_type,
                resource_id=resource_id,
                event_dedup_key=f"debt_reminder:{reminder.id}",
                title="Nhắc nhở công nợ",
                body=body_text,
            )
        ],
    )

    notification_id = (
        saved_events[0].notification_id or "" if saved_events else ""
    )
    out = DebtRemindOut(
        reminder_id=reminder.id,
        notification_id=notification_id,
        sender_id=current_user.id,
        target_user_id=body.target_user_id,
        group_id=body.group_id,
        transfer_id=body.transfer_id,
        resource_type=resource_type,
        resource_id=resource_id,
        created_at=to_utc_iso(now) or "",
        cooldown_until=to_utc_iso(now + timedelta(hours=DEBT_REMIND_COOLDOWN_HOURS))
        or "",
    ).model_dump()
    return out, saved_events
