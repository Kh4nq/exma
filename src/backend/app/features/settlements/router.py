"""FastAPI routers for Debts, Settlements & Transfers per HD06."""

from __future__ import annotations

from fastapi import APIRouter, Depends, Header, Query, Request
from sqlalchemy.orm import Session

from app.core.envelope import ok_response
from app.core.idempotency import check_idempotency, save_idempotency_record
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.notifications.service import (
    NotificationEvent,
    dispatch_fcm_post_commit,
    persist_notifications,
)
from app.features.settlements import service
from app.features.settlements.schemas import (
    SettlementIssueRequest,
    SettlementPreviewRequest,
    TransferConfirmRequest,
    TransferDisputeRequest,
    TransferReportPaidRequest,
)
from app.models import User

debts_router = APIRouter(prefix="/debts", tags=["Debts"])
settlements_router = APIRouter(prefix="/settlements", tags=["Settlements"])
transfers_router = APIRouter(prefix="/transfers", tags=["Transfers"])


@debts_router.get("/summary")
def get_debts_summary(
    request: Request,
    scope: str = Query(default="PERSONAL"),
    group_id: str | None = Query(default=None),
    counterparty_id: str | None = Query(default=None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_debts_summary(
        db,
        current_user_id=current_user.id,
        scope=scope,
        group_id=group_id,
        counterparty_id=counterparty_id,
    )
    return ok_response(data, request)


@settlements_router.post("/preview")
def preview_settlement(
    body: SettlementPreviewRequest,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.preview_settlement(
        db,
        current_user_id=current_user.id,
        body=body,
    )
    return ok_response(data, request)


@settlements_router.post("", status_code=201)
def issue_settlement(
    body: SettlementIssueRequest,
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

    data = service.issue_settlement(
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
    events = [
        NotificationEvent(
            user_id=t["from_user_id"],
            event_type="SETTLEMENT_TRANSFER_ISSUED",
            resource_type="TRANSFER",
            resource_id=t["id"],
            event_dedup_key=f"transfer_issued:{t['id']}:v{t['version']}",
            title="Có lệnh chuyển tiền mới",
            body="Bạn có một khoản cần chuyển trong đợt tất toán mới.",
        )
        for t in data.get("transfers", [])
        if t["from_user_id"] != current_user.id
    ]
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return resp


@settlements_router.get("")
def list_batches(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_batches(db, current_user_id=current_user.id)
    return ok_response({"items": data}, request)


@settlements_router.get("/{batch_id}")
def get_batch(
    batch_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_batch(db, batch_id=batch_id, current_user_id=current_user.id)
    return ok_response(data, request)


@transfers_router.get("/{transfer_id}")
def get_transfer(
    transfer_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_transfer_detail(
        db, transfer_id=transfer_id, current_user_id=current_user.id
    )
    return ok_response(data, request)


@transfers_router.post("/{transfer_id}/report-paid")
def report_paid(
    transfer_id: str,
    body: TransferReportPaidRequest,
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

    data = service.report_paid(
        db,
        transfer_id=transfer_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version,
        note=body.note,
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
    tr = next((t for t in data.get("transfers", []) if t["id"] == transfer_id), None)
    note_suffix = f" Ghi chú: {body.note}" if body.note else ""
    events = (
        [
            NotificationEvent(
                user_id=tr["to_user_id"],
                event_type="TRANSFER_REPORTED",
                resource_type="TRANSFER",
                resource_id=transfer_id,
                event_dedup_key=f"transfer_reported:{transfer_id}:v{tr['version']}",
                title="Đã báo chuyển tiền",
                body=(
                    f"{tr['from_display_name']} đã báo chuyển tiền cho bạn."
                    f" Vui lòng kiểm tra.{note_suffix}"
                ),
            )
        ]
        if tr
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return resp


@transfers_router.post("/{transfer_id}/dispute")
def dispute_transfer(
    transfer_id: str,
    body: TransferDisputeRequest,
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

    data = service.dispute_transfer(
        db,
        transfer_id=transfer_id,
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
    tr = next((t for t in data.get("transfers", []) if t["id"] == transfer_id), None)
    reason_suffix = f": {body.reason}" if body.reason else "."
    events = (
        [
            NotificationEvent(
                user_id=tr["from_user_id"],
                event_type="TRANSFER_DISPUTED",
                resource_type="TRANSFER",
                resource_id=transfer_id,
                event_dedup_key=f"transfer_disputed:{transfer_id}:v{tr['version']}",
                title="Chưa nhận được tiền",
                body=(
                    f"{tr['to_display_name']} báo chưa nhận được khoản chuyển của bạn"
                    f"{reason_suffix}"
                ),
            )
        ]
        if tr
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return resp


@transfers_router.post("/{transfer_id}/confirm-received")
def confirm_received(
    transfer_id: str,
    body: TransferConfirmRequest,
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

    data = service.confirm_received(
        db,
        transfer_id=transfer_id,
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
    tr = next((t for t in data.get("transfers", []) if t["id"] == transfer_id), None)
    events = (
        [
            NotificationEvent(
                user_id=tr["from_user_id"],
                event_type="TRANSFER_CONFIRMED",
                resource_type="TRANSFER",
                resource_id=transfer_id,
                event_dedup_key=f"transfer_confirmed:{transfer_id}:v{tr['version']}",
                title="Đã xác nhận nhận đủ",
                body=f"{tr['to_display_name']} đã xác nhận nhận đủ khoản chuyển của bạn.",
            )
        ]
        if tr
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return resp
