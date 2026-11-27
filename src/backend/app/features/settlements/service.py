"""Settlements & Obligation Ledger service per HD06."""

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
    ActiveBatchSummaryOut,
    DebtsSummaryOut,
    MemberBalanceOut,
    ProposedTransferOut,
    SettlementBatchOut,
    SettlementIssueRequest,
    SettlementPreviewOut,
    SettlementPreviewRequest,
    SourceSnapshotOut,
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
    scope: str,
    group_id: str | None,
    counterparty_id: str | None,
    bill_ids: list[str] | None = None,
    obligation_ids: list[str] | None = None,
    lock: bool = False,
) -> list[ObligationLedger]:
    """Select OPEN obligations matching scope (PAIR or GROUP) ordered by id ASC."""
    if scope == "PAIR":
        if not counterparty_id:
            raise AppError(
                status_code=400,
                code="MISSING_COUNTERPARTY",
                message="Phạm vi PAIR bắt buộc phải có counterparty_id.",
            )
        if counterparty_id == current_user_id:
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
                    & (ObligationLedger.creditor_id == counterparty_id),
                    (ObligationLedger.debtor_id == counterparty_id)
                    & (ObligationLedger.creditor_id == current_user_id),
                ),
            )
            .order_by(ObligationLedger.id.asc())
        )
    else:  # GROUP
        if not group_id:
            raise AppError(
                status_code=400,
                code="MISSING_GROUP_ID",
                message="Phạm vi GROUP bắt buộc phải có group_id.",
            )
        group = db.get(Group, group_id)
        if group is None:
            raise AppError(
                status_code=404,
                code="GROUP_NOT_FOUND",
                message="Không tìm thấy nhóm.",
            )
        is_member = db.scalar(
            select(GroupMember.id).where(
                GroupMember.group_id == group_id,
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
                Bill.group_id == group_id,
                ObligationLedger.status == "OPEN",
            )
            .order_by(ObligationLedger.id.asc())
        )

    if bill_ids:
        stmt = stmt.where(ObligationLedger.bill_id.in_(bill_ids))
    if obligation_ids:
        stmt = stmt.where(ObligationLedger.id.in_(obligation_ids))

    if lock:
        stmt = stmt.with_for_update(of=ObligationLedger)

    return list(db.scalars(stmt).all())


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

    confirmed_count = sum(1 for t in transfers if t.status == "CONFIRMED")

    transfer_dtos = [
        TransferItemOut(
            id=t.id,
            batch_id=t.batch_id,
            from_user_id=t.payer_id,
            from_display_name=users_map[t.payer_id].display_name
            if t.payer_id in users_map
            else t.payer_id,
            to_user_id=t.payee_id,
            to_display_name=users_map[t.payee_id].display_name
            if t.payee_id in users_map
            else t.payee_id,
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
        total_transfer_count=len(transfers),
        confirmed_transfer_count=confirmed_count,
        version=batch.version,
        created_at=_iso(batch.created_at) or "",
        completed_at=_iso(batch.completed_at),
        transfers=transfer_dtos,
    ).model_dump()


# ---------------------------------------------------------------------------
# Public service functions (HD06 §3)
# ---------------------------------------------------------------------------


def get_debts_summary(
    db: Session,
    *,
    current_user_id: str,
    scope: str = "PERSONAL",
    group_id: str | None = None,
    counterparty_id: str | None = None,
) -> dict:
    scope = scope.upper()
    if scope not in ("PERSONAL", "PAIR", "GROUP"):
        raise AppError(
            status_code=400,
            code="INVALID_SCOPE",
            message="scope phải là PERSONAL, PAIR hoặc GROUP.",
        )

    stmt = select(ObligationLedger).where(
        ObligationLedger.status.in_(["OPEN", "RESERVED"])
    )
    user_ids: set[str] = {current_user_id}

    if scope == "GROUP":
        if not group_id:
            raise AppError(status_code=400, code="MISSING_GROUP_ID", message="Cần group_id.")
        is_member = db.scalar(
            select(GroupMember.id).where(
                GroupMember.group_id == group_id,
                GroupMember.user_id == current_user_id,
            )
        )
        if is_member is None:
            raise AppError(status_code=403, code="FORBIDDEN", message="Không thuộc nhóm.")
        group_members = list(
            db.scalars(
                select(GroupMember.user_id).where(GroupMember.group_id == group_id)
            ).all()
        )
        user_ids.update(group_members)
        stmt = stmt.join(Bill, Bill.id == ObligationLedger.bill_id).where(
            Bill.group_id == group_id
        )
    elif scope == "PAIR":
        if not counterparty_id:
            raise AppError(
                status_code=400, code="MISSING_COUNTERPARTY", message="Cần counterparty_id."
            )
        user_ids.add(counterparty_id)
        stmt = stmt.where(
            or_(
                (ObligationLedger.debtor_id == current_user_id)
                & (ObligationLedger.creditor_id == counterparty_id),
                (ObligationLedger.debtor_id == counterparty_id)
                & (ObligationLedger.creditor_id == current_user_id),
            )
        )
    else:  # PERSONAL
        stmt = stmt.where(
            or_(
                ObligationLedger.debtor_id == current_user_id,
                ObligationLedger.creditor_id == current_user_id,
            )
        )

    obligations = list(db.scalars(stmt.order_by(ObligationLedger.id.asc())).all())
    net_by_user: dict[str, int] = defaultdict(int)
    my_to_pay = 0
    my_to_receive = 0
    open_sources: list[dict] = []

    for ob in obligations:
        user_ids.add(ob.debtor_id)
        user_ids.add(ob.creditor_id)
        net_by_user[ob.creditor_id] += ob.remaining_amount_vnd
        net_by_user[ob.debtor_id] -= ob.remaining_amount_vnd
        if ob.debtor_id == current_user_id:
            my_to_pay += ob.remaining_amount_vnd
        elif ob.creditor_id == current_user_id:
            my_to_receive += ob.remaining_amount_vnd
        if ob.status == "OPEN":
            open_sources.append(
                {
                    "obligation_id": ob.id,
                    "bill_id": ob.bill_id,
                    "debtor_id": ob.debtor_id,
                    "creditor_id": ob.creditor_id,
                    "remaining_amount_vnd": ob.remaining_amount_vnd,
                    "version": ob.version,
                }
            )

    users_map = _load_users_map(db, user_ids)
    member_balances = [
        MemberBalanceOut(
            user_id=uid,
            display_name=users_map[uid].display_name if uid in users_map else uid,
            net_balance_vnd=net_by_user.get(uid, 0),
        )
        for uid in sorted(user_ids)
    ]

    # Active ISSUED batches
    batch_stmt = select(SettlementBatch).where(SettlementBatch.status == "ISSUED")
    if scope == "GROUP":
        batch_stmt = batch_stmt.where(SettlementBatch.group_id == group_id)
    active_batches_raw = list(
        db.scalars(batch_stmt.order_by(SettlementBatch.created_at.desc())).all()
    )
    active_batches: list[ActiveBatchSummaryOut] = []
    for b in active_batches_raw:
        trs = list(
            db.scalars(select(TransferItem).where(TransferItem.batch_id == b.id)).all()
        )
        if scope != "GROUP" and not any(
            t.payer_id == current_user_id or t.payee_id == current_user_id for t in trs
        ):
            continue
        active_batches.append(
            ActiveBatchSummaryOut(
                batch_id=b.id,
                status=b.status,
                confirmed_transfer_count=sum(1 for t in trs if t.status == "CONFIRMED"),
                total_transfer_count=len(trs),
            )
        )

    return DebtsSummaryOut(
        scope=scope,
        group_id=group_id if scope == "GROUP" else None,
        my_to_pay_vnd=my_to_pay,
        my_to_receive_vnd=my_to_receive,
        member_balances=member_balances,
        open_sources=open_sources,
        active_batches=active_batches,
    ).model_dump()


def preview_settlement(
    db: Session,
    *,
    current_user_id: str,
    body: SettlementPreviewRequest,
) -> dict:
    obligations = _select_candidate_obligations(
        db,
        current_user_id=current_user_id,
        scope=body.scope,
        group_id=body.group_id,
        counterparty_id=body.counterparty_id,
        bill_ids=body.bill_ids,
        obligation_ids=body.obligation_ids,
        lock=False,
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

    bill_ids_set = {ob.bill_id for ob in obligations}
    bills_total = (
        sum(
            db.scalars(
                select(Bill.total_amount_vnd).where(Bill.id.in_(bill_ids_set))
            ).all()
        )
        if bill_ids_set
        else 0
    )

    user_ids = {t.payer_id for t in plan.transfers} | {t.payee_id for t in plan.transfers}
    users_map = _load_users_map(db, user_ids)

    return SettlementPreviewOut(
        scope=body.scope,
        group_id=body.group_id if body.scope == "GROUP" else None,
        can_issue=len(obligations) > 0,
        is_zero_netting=len(obligations) > 0 and len(plan.transfers) == 0,
        selected_bills_count=len(bill_ids_set),
        selected_bills_total_vnd=bills_total,
        total_transfer_amount_vnd=plan.total_transfer_vnd,
        total_netted_vnd=plan.total_netted_vnd,
        source_snapshots=[
            SourceSnapshotOut(obligation_id=ob.id, version=ob.version)
            for ob in obligations
        ],
        proposed_transfers=[
            ProposedTransferOut(
                from_user_id=t.payer_id,
                from_display_name=users_map[t.payer_id].display_name
                if t.payer_id in users_map
                else t.payer_id,
                to_user_id=t.payee_id,
                to_display_name=users_map[t.payee_id].display_name
                if t.payee_id in users_map
                else t.payee_id,
                amount_vnd=t.amount_vnd,
            )
            for t in plan.transfers
        ],
    ).model_dump()


def issue_settlement(
    db: Session,
    *,
    current_user_id: str,
    body: SettlementIssueRequest,
) -> dict:
    snap_versions: dict[str, int] = {}
    target_ob_ids = list(body.obligation_ids or [])
    if body.source_snapshots:
        for s in body.source_snapshots:
            snap_versions[s.obligation_id] = s.version
            if s.obligation_id not in target_ob_ids:
                target_ob_ids.append(s.obligation_id)

    obligations = _select_candidate_obligations(
        db,
        current_user_id=current_user_id,
        scope=body.scope,
        group_id=body.group_id,
        counterparty_id=body.counterparty_id,
        bill_ids=body.bill_ids,
        obligation_ids=target_ob_ids or None,
        lock=True,
    )

    if target_ob_ids:
        found_ids = {ob.id for ob in obligations}
        missing = set(target_ob_ids) - found_ids
        if missing:
            raise AppError(
                status_code=409,
                code="SOURCE_ALREADY_RESERVED",
                message="Một số nguồn nợ đã được giữ chỗ hoặc không ở trạng thái OPEN.",
                details={"unavailable_obligation_ids": sorted(missing)},
            )

    if snap_versions:
        for ob in obligations:
            expected_v = snap_versions.get(ob.id)
            if expected_v is not None and ob.version != expected_v:
                raise AppError(
                    status_code=409,
                    code="VERSION_CONFLICT",
                    message="Phiên bản nguồn nợ đã thay đổi. Vui lòng xem trước lại.",
                    details={"obligation_id": ob.id, "current_version": ob.version},
                )

    if not obligations:
        raise AppError(
            status_code=400,
            code="NO_OPEN_OBLIGATIONS",
            message="Không có khoản nợ mở nào để phát hành đợt tất toán.",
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
            message="Nguồn nợ đang được giữ chỗ bởi một đợt tất toán khác.",
        )

    return _serialize_batch(db, batch)


def list_batches(db: Session, *, current_user_id: str) -> list[dict]:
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
            message="Không tìm thấy đợt tất toán.",
        )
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
            message="Bạn không có quyền xem đợt tất toán này.",
        )

    return _serialize_batch(db, batch)


def _lock_batch_then_transfer(
    db: Session, transfer_id: str, expected_version: int
) -> tuple[SettlementBatch, TransferItem]:
    """Enforce HD06 Section 2 lock order: settlement_batches FIRST, then transfer_items."""
    batch_id = db.scalar(
        select(TransferItem.batch_id).where(TransferItem.id == transfer_id)
    )
    if batch_id is None:
        raise AppError(
            status_code=404,
            code="TRANSFER_NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )

    batch = db.scalar(
        select(SettlementBatch)
        .where(SettlementBatch.id == batch_id)
        .with_for_update()
    )
    transfer = db.scalar(
        select(TransferItem)
        .where(TransferItem.id == transfer_id)
        .with_for_update()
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
    return batch, transfer


def report_paid(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    batch, transfer = _lock_batch_then_transfer(db, transfer_id, expected_version)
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
    return _serialize_batch(db, batch)


def dispute_transfer(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    batch, transfer = _lock_batch_then_transfer(db, transfer_id, expected_version)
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
    return _serialize_batch(db, batch)


def confirm_received(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    # 1 & 2. Lock settlement_batches FIRST, then transfer_items (HD06 §2)
    batch, transfer = _lock_batch_then_transfer(db, transfer_id, expected_version)

    # 3. Check permission, status (PENDING_CONFIRMATION or DISPUTED), and no duplicate receipt
    if transfer.payee_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ người nhận tiền mới có thể xác nhận đã nhận đủ.",
        )
    if transfer.status not in ("PENDING_CONFIRMATION", "DISPUTED"):
        raise AppError(
            status_code=400,
            code="INVALID_TRANSFER_STATUS",
            message="Chỉ có thể xác nhận nhận đủ khi lệnh ở trạng thái PENDING_CONFIRMATION hoặc DISPUTED.",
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

    # 4. Lock all related obligation_ledger & settlement_batch_sources ordered by obligation_id ASC
    allocs = list(
        db.scalars(
            select(TransferSourceAllocation)
            .where(TransferSourceAllocation.transfer_id == transfer.id)
            .order_by(TransferSourceAllocation.obligation_id.asc())
        ).all()
    )
    ob_ids = [a.obligation_id for a in allocs]
    obs: dict[str, ObligationLedger] = {}
    sources: dict[str, SettlementBatchSource] = {}
    if ob_ids:
        for ob in db.scalars(
            select(ObligationLedger)
            .where(ObligationLedger.id.in_(ob_ids))
            .order_by(ObligationLedger.id.asc())
            .with_for_update()
        ).all():
            obs[ob.id] = ob
        for src in db.scalars(
            select(SettlementBatchSource)
            .where(
                SettlementBatchSource.batch_id == batch.id,
                SettlementBatchSource.obligation_id.in_(ob_ids),
            )
            .order_by(SettlementBatchSource.obligation_id.asc())
            .with_for_update()
        ).all():
            sources[src.obligation_id] = src

    # 5. Atomic update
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

    for alloc in allocs:
        ob = obs[alloc.obligation_id]
        ob.paid_settled_vnd += alloc.allocated_amount_vnd
        ob.remaining_amount_vnd -= alloc.allocated_amount_vnd
        if ob.remaining_amount_vnd == 0:
            ob.status = "SETTLED"
            src = sources.get(ob.id)
            if src is not None:
                src.source_status = "SETTLED"
        ob.version += 1
        ob.updated_at = now

    db.flush()

    pending_count = len(
        db.scalars(
            select(TransferItem.id).where(
                TransferItem.batch_id == batch.id,
                TransferItem.status != "CONFIRMED",
            )
        ).all()
    )
    batch.version += 1
    if pending_count == 0 and batch.status == "ISSUED":
        batch.status = "COMPLETED"
        batch.completed_at = now
    db.flush()

    return _serialize_batch(db, batch)
