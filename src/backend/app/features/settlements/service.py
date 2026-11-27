"""Settlements & Obligation Ledger service (BE4)."""

from __future__ import annotations

import uuid
from collections import defaultdict
from datetime import datetime, timezone

from sqlalchemy import or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.features.settlements.calculator import ObligationInput, compute_settlement_plan
from app.features.settlements.schemas import (
    BalancesSummaryOut,
    NetBalanceOut,
    PlannedTransferOut,
    SettlementBatchOut,
    SettlementPreviewOut,
    SettlementRequest,
    TransferItemOut,
)
from app.models import (
    Bill,
    Group,
    GroupMember,
    ObligationLedger,
    PaymentReceipt,
    SettlementBatch,
    SettlementBatchSource,
    TransferItem,
    TransferSourceAllocation,
    User,
)


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _iso(dt: datetime | None) -> str | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.strftime("%Y-%m-%dT%H:%M:%SZ")


def _load_users_map(db: Session, user_ids: set[str]) -> dict[str, User]:
    if not user_ids:
        return {}
    return {
        u.id: u
        for u in db.scalars(select(User).where(User.id.in_(user_ids))).all()
    }


def _select_candidate_obligations(
    db: Session,
    *,
    current_user_id: str,
    body: SettlementRequest,
    lock: bool = False,
) -> list[ObligationLedger]:
    """Select OPEN obligations matching scope (PAIR or GROUP) with optional locking."""
    if body.scope == "PAIR":
        if not body.counterparty_id:
            raise AppError(
                status_code=400,
                code="MISSING_COUNTERPARTY",
                message="Phạm vi PAIR bắt buộc phải có counterparty_id.",
            )
        if body.counterparty_id == current_user_id:
            raise AppError(
                status_code=400,
                code="INVALID_COUNTERPARTY",
                message="Không thể quyết toán với chính mình.",
            )
        stmt = (
            select(ObligationLedger)
            .where(
                ObligationLedger.status == "OPEN",
                or_(
                    (ObligationLedger.debtor_id == current_user_id)
                    & (ObligationLedger.creditor_id == body.counterparty_id),
                    (ObligationLedger.debtor_id == body.counterparty_id)
                    & (ObligationLedger.creditor_id == current_user_id),
                ),
            )
            .order_by(ObligationLedger.id.asc())
        )
    else:  # GROUP
        if not body.group_id:
            raise AppError(
                status_code=400,
                code="MISSING_GROUP_ID",
                message="Phạm vi GROUP bắt buộc phải có group_id.",
            )
        group = db.get(Group, body.group_id)
        if group is None:
            raise AppError(
                status_code=404,
                code="GROUP_NOT_FOUND",
                message="Không tìm thấy nhóm.",
            )
        is_member = db.scalar(
            select(GroupMember.id).where(
                GroupMember.group_id == body.group_id,
                GroupMember.user_id == current_user_id,
            )
        )
        if is_member is None:
            raise AppError(
                status_code=403,
                code="FORBIDDEN",
                message="Bạn không phải thành viên của nhóm này.",
            )
        stmt = (
            select(ObligationLedger)
            .join(Bill, Bill.id == ObligationLedger.bill_id)
            .where(
                Bill.group_id == body.group_id,
                ObligationLedger.status == "OPEN",
            )
            .order_by(ObligationLedger.id.asc())
        )

    if body.obligation_ids:
        stmt = stmt.where(ObligationLedger.id.in_(body.obligation_ids))

    if lock:
        stmt = stmt.with_for_update(of=ObligationLedger)

    obligations = list(db.scalars(stmt).all())

    if body.obligation_ids:
        found_ids = {ob.id for ob in obligations}
        missing = set(body.obligation_ids) - found_ids
        if missing:
            raise AppError(
                status_code=409,
                code="SOURCE_ALREADY_RESERVED",
                message="Một số khoản nợ đã được giữ chỗ hoặc không ở trạng thái OPEN.",
                details={"unavailable_obligation_ids": sorted(missing)},
            )

    return obligations


def _serialize_batch(db: Session, batch: SettlementBatch) -> dict:
    transfers = list(
        db.scalars(
            select(TransferItem)
            .where(TransferItem.batch_id == batch.id)
            .order_by(TransferItem.payer_id.asc(), TransferItem.payee_id.asc())
        ).all()
    )
    user_ids: set[str] = {batch.created_by}
    for t in transfers:
        user_ids.add(t.payer_id)
        user_ids.add(t.payee_id)
    users_map = _load_users_map(db, user_ids)

    transfer_dtos = [
        TransferItemOut(
            id=t.id,
            batch_id=t.batch_id,
            payer_id=t.payer_id,
            payer_name=users_map[t.payer_id].display_name if t.payer_id in users_map else t.payer_id,
            payee_id=t.payee_id,
            payee_name=users_map[t.payee_id].display_name if t.payee_id in users_map else t.payee_id,
            amount_vnd=t.amount_vnd,
            status=t.status,
            version=t.version,
            reported_at=_iso(t.reported_at),
            confirmed_at=_iso(t.confirmed_at),
        )
        for t in transfers
    ]

    return SettlementBatchOut(
        id=batch.id,
        scope=batch.scope,
        group_id=batch.group_id,
        created_by=batch.created_by,
        status=batch.status,
        version=batch.version,
        created_at=_iso(batch.created_at) or "",
        completed_at=_iso(batch.completed_at),
        transfers=transfer_dtos,
    ).model_dump()


# ---------------------------------------------------------------------------
# Public service functions
# ---------------------------------------------------------------------------


def get_balances(
    db: Session,
    *,
    current_user_id: str,
    group_id: str | None = None,
) -> dict:
    stmt = (
        select(ObligationLedger)
        .where(
            ObligationLedger.status.in_(["OPEN", "RESERVED"]),
            or_(
                ObligationLedger.debtor_id == current_user_id,
                ObligationLedger.creditor_id == current_user_id,
            ),
        )
        .order_by(ObligationLedger.created_at.desc())
    )
    if group_id:
        stmt = stmt.join(Bill, Bill.id == ObligationLedger.bill_id).where(
            Bill.group_id == group_id
        )

    obligations = list(db.scalars(stmt).all())
    net_by_peer: dict[str, int] = defaultdict(int)
    user_ids: set[str] = set()
    total_receivable = 0
    total_payable = 0

    for ob in obligations:
        if ob.creditor_id == current_user_id:
            total_receivable += ob.remaining_amount_vnd
            net_by_peer[ob.debtor_id] += ob.remaining_amount_vnd
            user_ids.add(ob.debtor_id)
        else:
            total_payable += ob.remaining_amount_vnd
            net_by_peer[ob.creditor_id] -= ob.remaining_amount_vnd
            user_ids.add(ob.creditor_id)

    users_map = _load_users_map(db, user_ids)
    counterparties = [
        NetBalanceOut(
            user_id=uid,
            display_name=users_map[uid].display_name if uid in users_map else uid,
            net_amount_vnd=amt,
        )
        for uid, amt in sorted(net_by_peer.items())
        if amt != 0
    ]

    ob_dicts = [
        {
            "id": ob.id,
            "bill_id": ob.bill_id,
            "debtor_id": ob.debtor_id,
            "creditor_id": ob.creditor_id,
            "original_amount_vnd": ob.original_amount_vnd,
            "paid_settled_vnd": ob.paid_settled_vnd,
            "netted_settled_vnd": ob.netted_settled_vnd,
            "remaining_amount_vnd": ob.remaining_amount_vnd,
            "status": ob.status,
            "version": ob.version,
        }
        for ob in obligations
    ]

    return BalancesSummaryOut(
        total_receivable_vnd=total_receivable,
        total_payable_vnd=total_payable,
        net_balance_vnd=total_receivable - total_payable,
        counterparties=counterparties,
        obligations=ob_dicts,
    ).model_dump()


def preview_settlement(
    db: Session,
    *,
    current_user_id: str,
    body: SettlementRequest,
) -> dict:
    obligations = _select_candidate_obligations(
        db, current_user_id=current_user_id, body=body, lock=False
    )
    plan = compute_settlement_plan(
        [
            ObligationInput(
                id=ob.id,
                bill_id=ob.bill_id,
                debtor_id=ob.debtor_id,
                creditor_id=ob.creditor_id,
                remaining_amount_vnd=ob.remaining_amount_vnd,
            )
            for ob in obligations
        ]
    )

    user_ids = {t.payer_id for t in plan.transfers} | {t.payee_id for t in plan.transfers}
    users_map = _load_users_map(db, user_ids)

    return SettlementPreviewOut(
        scope=body.scope,
        group_id=body.group_id if body.scope == "GROUP" else None,
        total_gross_vnd=plan.total_gross_vnd,
        total_netted_vnd=plan.total_netted_vnd,
        total_transfer_vnd=plan.total_transfer_vnd,
        obligation_ids=[ob.id for ob in obligations],
        transfers=[
            PlannedTransferOut(
                payer_id=t.payer_id,
                payer_name=users_map[t.payer_id].display_name
                if t.payer_id in users_map
                else t.payer_id,
                payee_id=t.payee_id,
                payee_name=users_map[t.payee_id].display_name
                if t.payee_id in users_map
                else t.payee_id,
                amount_vnd=t.amount_vnd,
            )
            for t in plan.transfers
        ],
    ).model_dump()


def create_batch(
    db: Session,
    *,
    current_user_id: str,
    body: SettlementRequest,
) -> dict:
    obligations = _select_candidate_obligations(
        db, current_user_id=current_user_id, body=body, lock=True
    )
    if not obligations:
        raise AppError(
            status_code=400,
            code="NO_OPEN_OBLIGATIONS",
            message="Không có khoản nợ mở nào để phát hành đợt quyết toán.",
        )

    plan = compute_settlement_plan(
        [
            ObligationInput(
                id=ob.id,
                bill_id=ob.bill_id,
                debtor_id=ob.debtor_id,
                creditor_id=ob.creditor_id,
                remaining_amount_vnd=ob.remaining_amount_vnd,
            )
            for ob in obligations
        ]
    )

    now = _now()
    batch_id = str(uuid.uuid4())
    is_netted_complete = len(plan.transfers) == 0

    batch = SettlementBatch(
        id=batch_id,
        scope=body.scope,
        group_id=body.group_id if body.scope == "GROUP" else None,
        created_by=current_user_id,
        status="COMPLETED_BY_NETTING" if is_netted_complete else "ISSUED",
        version=1,
        created_at=now,
        completed_at=now if is_netted_complete else None,
    )
    db.add(batch)
    db.flush()

    ob_map = {ob.id: ob for ob in obligations}
    for ob_plan in plan.obligation_plans:
        ob = ob_map[ob_plan.obligation_id]
        if ob_plan.netted_vnd > 0:
            ob.netted_settled_vnd += ob_plan.netted_vnd
            ob.remaining_amount_vnd -= ob_plan.netted_vnd

        if ob_plan.reserved_vnd == 0:
            ob.status = "SETTLED"
        else:
            ob.status = "RESERVED"
            db.add(
                SettlementBatchSource(
                    id=str(uuid.uuid4()),
                    batch_id=batch_id,
                    obligation_id=ob.id,
                    reserved_amount_vnd=ob_plan.reserved_vnd,
                    source_status="ACTIVE",
                    created_at=now,
                )
            )
        ob.version += 1
        ob.updated_at = now

    for planned_t in plan.transfers:
        transfer_id = str(uuid.uuid4())
        db.add(
            TransferItem(
                id=transfer_id,
                batch_id=batch_id,
                payer_id=planned_t.payer_id,
                payee_id=planned_t.payee_id,
                amount_vnd=planned_t.amount_vnd,
                status="UNREPORTED",
                version=1,
            )
        )
        db.flush()
        for alloc in planned_t.allocations:
            db.add(
                TransferSourceAllocation(
                    id=str(uuid.uuid4()),
                    transfer_id=transfer_id,
                    obligation_id=alloc.obligation_id,
                    allocated_amount_vnd=alloc.amount_vnd,
                )
            )

    try:
        db.flush()
    except IntegrityError:
        db.rollback()
        raise AppError(
            status_code=409,
            code="SOURCE_ALREADY_RESERVED",
            message="Nguồn nợ đang được giữ chỗ bởi một đợt quyết toán khác.",
        )

    return _serialize_batch(db, batch)


def list_batches(db: Session, *, current_user_id: str) -> list[dict]:
    # Batches where user is creator, payer/payee in a transfer, or member of batch group
    transfer_batch_ids = set(
        db.scalars(
            select(TransferItem.batch_id).where(
                or_(
                    TransferItem.payer_id == current_user_id,
                    TransferItem.payee_id == current_user_id,
                )
            )
        ).all()
    )
    group_ids = set(
        db.scalars(
            select(GroupMember.group_id).where(GroupMember.user_id == current_user_id)
        ).all()
    )

    stmt = (
        select(SettlementBatch)
        .where(
            or_(
                SettlementBatch.created_by == current_user_id,
                SettlementBatch.id.in_(transfer_batch_ids) if transfer_batch_ids else False,
                SettlementBatch.group_id.in_(group_ids) if group_ids else False,
            )
        )
        .order_by(SettlementBatch.created_at.desc())
    )
    batches = list(db.scalars(stmt).all())
    return [_serialize_batch(db, b) for b in batches]


def get_batch(db: Session, *, batch_id: str, current_user_id: str) -> dict:
    batch = db.get(SettlementBatch, batch_id)
    if batch is None:
        raise AppError(
            status_code=404,
            code="BATCH_NOT_FOUND",
            message="Không tìm thấy đợt quyết toán.",
        )
    # Check permission
    allowed = batch.created_by == current_user_id
    if not allowed and batch.group_id:
        allowed = (
            db.scalar(
                select(GroupMember.id).where(
                    GroupMember.group_id == batch.group_id,
                    GroupMember.user_id == current_user_id,
                )
            )
            is not None
        )
    if not allowed:
        allowed = (
            db.scalar(
                select(TransferItem.id).where(
                    TransferItem.batch_id == batch.id,
                    or_(
                        TransferItem.payer_id == current_user_id,
                        TransferItem.payee_id == current_user_id,
                    ),
                )
            )
            is not None
        )
    if not allowed:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không có quyền xem đợt quyết toán này.",
        )

    return _serialize_batch(db, batch)


def _get_transfer_locked(db: Session, transfer_id: str, expected_version: int) -> TransferItem:
    transfer = db.scalar(
        select(TransferItem).where(TransferItem.id == transfer_id).with_for_update()
    )
    if transfer is None:
        raise AppError(
            status_code=404,
            code="TRANSFER_NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )
    if transfer.version != expected_version:
        raise AppError(
            status_code=409,
            code="VERSION_CONFLICT",
            message="Lệnh chuyển tiền đã được cập nhật. Vui lòng tải lại.",
            details={
                "current_version": transfer.version,
                "expected_version": expected_version,
            },
        )
    return transfer


def report_transfer(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    transfer = _get_transfer_locked(db, transfer_id, expected_version)
    if transfer.payer_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ người chuyển tiền mới có thể báo đã chuyển.",
        )
    if transfer.status not in ("UNREPORTED", "DISPUTED"):
        raise AppError(
            status_code=400,
            code="INVALID_TRANSFER_STATUS",
            message="Chỉ có thể báo chuyển khi lệnh ở trạng thái UNREPORTED hoặc DISPUTED.",
        )

    transfer.status = "PENDING_CONFIRMATION"
    transfer.reported_at = _now()
    transfer.version += 1
    db.flush()

    batch = db.get(SettlementBatch, transfer.batch_id)
    return _serialize_batch(db, batch)


def dispute_transfer(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    transfer = _get_transfer_locked(db, transfer_id, expected_version)
    if transfer.payee_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ người nhận tiền mới có thể báo chưa nhận.",
        )
    if transfer.status != "PENDING_CONFIRMATION":
        raise AppError(
            status_code=400,
            code="INVALID_TRANSFER_STATUS",
            message="Chỉ có thể khiếu nại khi lệnh đang chờ xác nhận (PENDING_CONFIRMATION).",
        )

    transfer.status = "DISPUTED"
    transfer.version += 1
    db.flush()

    batch = db.get(SettlementBatch, transfer.batch_id)
    return _serialize_batch(db, batch)


def confirm_received(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    transfer = _get_transfer_locked(db, transfer_id, expected_version)
    if transfer.payee_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ người nhận tiền mới có thể xác nhận đã nhận đủ.",
        )
    if transfer.status != "PENDING_CONFIRMATION":
        raise AppError(
            status_code=400,
            code="INVALID_TRANSFER_STATUS",
            message="Chỉ có thể xác nhận nhận đủ khi lệnh ở trạng thái PENDING_CONFIRMATION.",
        )

    existing_receipt = db.scalar(
        select(PaymentReceipt).where(PaymentReceipt.transfer_id == transfer.id)
    )
    if existing_receipt is not None:
        raise AppError(
            status_code=409,
            code="ALREADY_CONFIRMED",
            message="Lệnh chuyển tiền này đã được xác nhận nhận đủ trước đó.",
        )

    now = _now()
    db.add(
        PaymentReceipt(
            id=str(uuid.uuid4()),
            transfer_id=transfer.id,
            confirmed_by=current_user_id,
            received_amount_vnd=transfer.amount_vnd,
            confirmed_at=now,
        )
    )

    transfer.status = "CONFIRMED"
    transfer.confirmed_at = now
    transfer.version += 1

    # Apply allocations to ObligationLedger
    allocs = list(
        db.scalars(
            select(TransferSourceAllocation).where(
                TransferSourceAllocation.transfer_id == transfer.id
            )
        ).all()
    )
    ob_ids = [a.obligation_id for a in allocs]
    if ob_ids:
        obs = {
            ob.id: ob
            for ob in db.scalars(
                select(ObligationLedger)
                .where(ObligationLedger.id.in_(ob_ids))
                .with_for_update()
            ).all()
        }
        for alloc in allocs:
            ob = obs[alloc.obligation_id]
            ob.paid_settled_vnd += alloc.allocated_amount_vnd
            ob.remaining_amount_vnd -= alloc.allocated_amount_vnd
            if ob.remaining_amount_vnd == 0:
                ob.status = "SETTLED"
                src = db.scalar(
                    select(SettlementBatchSource).where(
                        SettlementBatchSource.batch_id == transfer.batch_id,
                        SettlementBatchSource.obligation_id == ob.id,
                        SettlementBatchSource.source_status == "ACTIVE",
                    )
                )
                if src is not None:
                    src.source_status = "SETTLED"
            ob.version += 1
            ob.updated_at = now

    db.flush()

    # Check if all transfers in the batch are now CONFIRMED
    batch = db.scalar(
        select(SettlementBatch)
        .where(SettlementBatch.id == transfer.batch_id)
        .with_for_update()
    )
    pending_count = len(
        db.scalars(
            select(TransferItem.id).where(
                TransferItem.batch_id == batch.id,
                TransferItem.status != "CONFIRMED",
            )
        ).all()
    )
    if pending_count == 0 and batch.status == "ISSUED":
        batch.status = "COMPLETED"
        batch.completed_at = now
        batch.version += 1
        db.flush()

    return _serialize_batch(db, batch)
