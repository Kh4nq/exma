"""FastAPI router for Bills (BE3)."""

from __future__ import annotations

from datetime import date

from fastapi import APIRouter, BackgroundTasks, Depends, Header, Query, Request
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.envelope import AppError, ok_response
from app.core.idempotency import check_idempotency, save_idempotency_record
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.bills import service
from app.features.bills.schemas import (
    CancelBillRequest,
    CreateBillRequest,
    UpdateBillRequest,
    VersionActionRequest,
)
from app.features.notifications.service import (
    NotificationEvent,
    dispatch_fcm_background,
    persist_notifications,
)
from app.models import Bill, User

bills_router = APIRouter(prefix="/bills", tags=["Bills"])


def _authorize_bill_owner(db: Session, bill_id: str, user_id: str) -> None:
    owner_id = db.scalar(select(Bill.owner_id).where(Bill.id == bill_id))
    if owner_id is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if owner_id != user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền thực hiện thao tác này.",
        )


@bills_router.get("")
def list_bills(
    request: Request,
    view: str = Query(default="VAULT"),
    from_date: date | None = Query(default=None),
    to_date: date | None = Query(default=None),
    scope: str | None = Query(default=None),
    group_id: str | None = Query(default=None),
    participant_id: str | None = Query(default=None),
    payment_status: str | None = Query(default=None),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_bills(
        db,
        current_user_id=current_user.id,
        view=view,
        from_date=from_date,
        to_date=to_date,
        scope=scope,
        group_id=group_id,
        participant_id=participant_id,
        payment_status=payment_status,
        limit=limit,
        offset=offset,
    )
    return ok_response({"items": data}, request)


@bills_router.get("/{bill_id}")
def get_bill_detail(
    bill_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_bill_detail(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
    )
    return ok_response(data, request)


@bills_router.post("", status_code=201)
def create_draft(
    body: CreateBillRequest,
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

    data = service.create_draft(
        db,
        current_user_id=current_user.id,
        body=body,
    )
    resp = ok_response(data, request, status_code=201)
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


@bills_router.put("/{bill_id}")
@bills_router.patch("/{bill_id}")
def update_draft(
    bill_id: str,
    body: UpdateBillRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    for adj_field in ("discount_vnd", "extra_fee_vnd"):
        if adj_field not in body.model_fields_set:
            payload.pop(adj_field, None)
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.update_draft(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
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
    return resp


@bills_router.post("/{bill_id}/confirm")
def confirm_bill(
    bill_id: str,
    body: VersionActionRequest,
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
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.confirm_bill(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version,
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
    notify_targets = {
        *(ob["debtor_id"] for ob in data.get("obligations", [])),
        data["payer_id"],
    } - {current_user.id}
    events = [
        NotificationEvent(
            user_id=target_uid,
            event_type="BILL_CONFIRMED",
            resource_type="BILL",
            resource_id=bill_id,
            event_dedup_key=f"bill_confirmed:{bill_id}:{target_uid}:v{data['version']}",
            title="Có hóa đơn mới được xác nhận",
            body=f"Hóa đơn \"{data['title']}\" đã được xác nhận.",
        )
        for target_uid in sorted(notify_targets)
    ]
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@bills_router.post("/{bill_id}/trash")
def trash_draft(
    bill_id: str,
    body: VersionActionRequest,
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
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.trash_draft(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version,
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


@bills_router.post("/{bill_id}/restore")
def restore_draft(
    bill_id: str,
    body: VersionActionRequest,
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
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.restore_draft(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version,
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


@bills_router.get("/{bill_id}/cancel-preview")
def get_cancel_preview(
    bill_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_cancel_preview(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
    )
    return ok_response(data, request)


@bills_router.post("/{bill_id}/cancel")
def cancel_bill(
    bill_id: str,
    body: CancelBillRequest,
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
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.cancel_bill(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version,
        reason=body.reason,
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
    cancel_targets = {
        *(ob["debtor_id"] for ob in data.get("obligations", [])),
        data["payer_id"],
    } - {current_user.id}
    events = [
        NotificationEvent(
            user_id=target_uid,
            event_type="BILL_CANCELLED",
            resource_type="BILL",
            resource_id=bill_id,
            event_dedup_key=f"bill_cancelled:{bill_id}:{target_uid}:v{data['version']}",
            title="Hóa đơn đã bị hủy",
            body=f"Hóa đơn \"{data['title']}\" đã được hủy.",
        )
        for target_uid in sorted(cancel_targets)
    ]
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp
