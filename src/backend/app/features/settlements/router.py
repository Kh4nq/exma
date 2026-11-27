"""FastAPI routers for Obligations & Settlements (BE4)."""

from __future__ import annotations

from fastapi import APIRouter, Depends, Header, Query, Request
from sqlalchemy.orm import Session

from app.core.envelope import ok_response
from app.core.idempotency import check_idempotency, save_idempotency_record
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.settlements import service
from app.features.settlements.schemas import SettlementRequest, TransferActionRequest
from app.models import User

obligations_router = APIRouter(prefix="/obligations", tags=["Obligations"])
settlements_router = APIRouter(prefix="/settlements", tags=["Settlements"])


@obligations_router.get("/balances")
def get_balances(
    request: Request,
    group_id: str | None = Query(default=None),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_balances(
        db,
        current_user_id=current_user.id,
        group_id=group_id,
    )
    return ok_response(data, request)


@settlements_router.post("/preview")
def preview_settlement(
    body: SettlementRequest,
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


@settlements_router.post("/batches", status_code=201)
def create_batch(
    body: SettlementRequest,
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

    data = service.create_batch(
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


@settlements_router.get("/batches")
def list_batches(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_batches(db, current_user_id=current_user.id)
    return ok_response(data, request)


@settlements_router.get("/batches/{batch_id}")
def get_batch(
    batch_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_batch(db, batch_id=batch_id, current_user_id=current_user.id)
    return ok_response(data, request)


@settlements_router.post("/transfers/{transfer_id}/report")
def report_transfer(
    transfer_id: str,
    body: TransferActionRequest,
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

    data = service.report_transfer(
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
    db.commit()
    return resp


@settlements_router.post("/transfers/{transfer_id}/dispute")
def dispute_transfer(
    transfer_id: str,
    body: TransferActionRequest,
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


@settlements_router.post("/transfers/{transfer_id}/confirm-received")
def confirm_received(
    transfer_id: str,
    body: TransferActionRequest,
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
    db.commit()
    return resp
