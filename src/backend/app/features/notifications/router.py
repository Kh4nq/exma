"""FastAPI routers for Payment Profiles, Device Tokens & Notifications (BE7)."""

from __future__ import annotations

from fastapi import (
    APIRouter,
    BackgroundTasks,
    Depends,
    File,
    Header,
    Query,
    Request,
    Response,
    UploadFile,
)
from sqlalchemy.orm import Session

from app.core.envelope import ok_response
from app.core.idempotency import check_idempotency, save_idempotency_record
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.notifications import service
from app.features.notifications.schemas import (
    DebtRemindRequest,
    FcmTokenRequest,
    PaymentProfileUpdateRequest,
)
from app.models import User

payment_profiles_router = APIRouter(prefix="/payment-profiles", tags=["Payment Profiles"])
user_payment_profile_router = APIRouter(prefix="/users/me/payment-profile", tags=["Payment Profiles"])
transfer_payment_router = APIRouter(prefix="/transfers", tags=["Payment Profiles"])
devices_router = APIRouter(prefix="/devices", tags=["Devices"])
notifications_router = APIRouter(prefix="/notifications", tags=["Notifications"])
debt_reminders_router = APIRouter(prefix="/debts", tags=["Debts"])


@user_payment_profile_router.get("")
def get_me_payment_profile_hd06(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_my_payment_profile(db, current_user=current_user)
    return ok_response(data, request)


@user_payment_profile_router.put("")
def update_me_payment_profile_hd06(
    body: PaymentProfileUpdateRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
    )
    if cached is not None:
        return cached
    data = service.upsert_my_payment_profile(db, current_user=current_user, body=body)
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@user_payment_profile_router.get("/qr")
def get_my_qr(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    raw_bytes, media_type = service.get_my_qr_bytes(db, current_user=current_user)
    return Response(
        content=raw_bytes,
        media_type=media_type,
        headers={"Cache-Control": "private, no-store"},
    )


@user_payment_profile_router.post("/qr")
def upload_my_qr(
    request: Request,
    file: UploadFile = File(...),
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    content = file.file.read(service.MAX_QR_BYTES + 1)
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload={"size": len(content), "content_type": file.content_type or ""},
    )
    if cached is not None:
        return cached
    data = service.save_my_qr_image(
        db,
        current_user=current_user,
        content=content,
        content_type=file.content_type or "",
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@user_payment_profile_router.delete("/qr")
def delete_my_qr(
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=None,
    )
    if cached is not None:
        return cached
    data = service.delete_my_qr_image(db, current_user=current_user)
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@transfer_payment_router.get("/{transfer_id}/payment-info")
def get_transfer_payment_info(
    transfer_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_transfer_payment_info(
        db, transfer_id=transfer_id, current_user_id=current_user.id
    )
    return ok_response(data, request)


@transfer_payment_router.get("/{transfer_id}/recipient-qr")
def get_transfer_recipient_qr(
    transfer_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    raw_bytes, media_type = service.get_transfer_recipient_qr_bytes(
        db, transfer_id=transfer_id, current_user_id=current_user.id
    )
    return Response(
        content=raw_bytes,
        media_type=media_type,
        headers={"Cache-Control": "private, no-store"},
    )


@payment_profiles_router.get("/me")
def get_my_profile(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_my_payment_profile(db, current_user=current_user)
    return ok_response(data, request)


@payment_profiles_router.put("/me")
def update_my_profile(
    body: PaymentProfileUpdateRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
    )
    if cached is not None:
        return cached
    data = service.upsert_my_payment_profile(db, current_user=current_user, body=body)
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@payment_profiles_router.get("/{user_id}")
def get_user_profile(
    user_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_user_payment_profile(
        db, viewer_id=current_user.id, target_user_id=user_id
    )
    return ok_response(data, request)


@devices_router.post("/fcm-token")
def register_token(
    body: FcmTokenRequest,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.register_fcm_token(
        db,
        current_user_id=current_user.id,
        fcm_token=body.fcm_token,
        platform=body.platform,
    )
    db.commit()
    return ok_response(data, request)


@devices_router.delete("/fcm-token")
def unregister_token(
    request: Request,
    fcm_token: str = Query(..., min_length=10),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.unregister_fcm_token(
        db, current_user_id=current_user.id, fcm_token=fcm_token
    )
    db.commit()
    return ok_response(data, request)


@notifications_router.get("")
def list_notifications(
    request: Request,
    unread_only: bool = Query(default=False),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_notifications(
        db,
        current_user_id=current_user.id,
        unread_only=unread_only,
        limit=limit,
        offset=offset,
    )
    return ok_response(data, request)


@notifications_router.post("/{notification_id}/read")
def mark_read(
    notification_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.mark_notification_read(
        db, notification_id=notification_id, current_user_id=current_user.id
    )
    db.commit()
    return ok_response(data, request)


@notifications_router.post("/read-all")
def mark_all_read(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.mark_all_read(db, current_user_id=current_user.id)
    db.commit()
    return ok_response(data, request)


@debt_reminders_router.post("/remind")
def remind_debt(
    body: DebtRemindRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: service.authorize_debt_reminder_replay(
            db,
            sender_id=current_user.id,
            body=body,
        ),
    )
    if cached is not None:
        return cached

    data, saved_events = service.create_debt_reminder(
        db,
        current_user=current_user,
        body=body,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    if saved_events:
        background_tasks.add_task(service.dispatch_fcm_background, saved_events)
    return resp
