"""Settlements & Obligation Ledger service per HD06."""

from __future__ import annotations

from sqlalchemy import or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.permissions import can_view_bill
from app.core.time_utils import to_utc_iso, utc_now
from app.features.notifications.service import qr_availability
from app.features.settlements.calculator import (
    ActiveBatchCandidate,
    IssuedConfirmedAllocationRow,
    ObligationInput,
    SummaryObligationRow,
    compute_debts_summary_data,
    compute_fifo_partial_plan,
    compute_settlement_plan,
)
from app.features.settlements.schemas import (
    ActiveBatchSummaryOut,
    CounterpartyDebtOut,
    DebtsSummaryOut,
    MemberBalanceOut,
    PairDebtBillItemOut,
    PairDebtDetailOut,
    ProposedTransferOut,
    QuickPairSettlementRequest,
    SettlementBatchOut,
    SettlementIssueRequest,
    SettlementPreviewOut,
    SettlementPreviewRequest,
    SourceSnapshotOut,
    TransferDetailOut,
    TransferItemOut,
)
from app.models import (
    Bill,
    Group,
    GroupMember,
    ObligationLedger,
    PaymentProfile,
    PaymentReceipt,
    SettlementBatch,
    SettlementBatchSource,
    TransferItem,
    TransferSourceAllocation,
    User,
)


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
    require_group_owner: bool = False,
) -> tuple[list[ObligationLedger], bool]:
    """Select OPEN obligations matching scope (PAIR or GROUP) ordered by id ASC.

    Returns:
        (obligations, can_user_issue_in_scope)
    """
    if scope == "PAIR":
        if not counterparty_id:
            raise AppError(
                status_code=400,
                code="BAD_REQUEST",
                message="Phạm vi PAIR bắt buộc phải có counterparty_id.",
            )
        if counterparty_id == current_user_id:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Không thể quyết toán với chính mình.",
            )
        stmt = (
            select(ObligationLedger)
            .join(Bill, Bill.id == ObligationLedger.bill_id)
            .where(
                Bill.status == "CONFIRMED",
                ObligationLedger.status == "OPEN",
                ObligationLedger.reserved_amount_vnd < ObligationLedger.remaining_amount_vnd,
                or_(
                    (ObligationLedger.debtor_id == current_user_id)
                    & (ObligationLedger.creditor_id == counterparty_id),
                    (ObligationLedger.debtor_id == counterparty_id)
                    & (ObligationLedger.creditor_id == current_user_id),
                ),
            )
            .order_by(ObligationLedger.id.asc())
        )
        can_issue_role = True
    else:  # GROUP
        if not group_id:
            raise AppError(
                status_code=400,
                code="BAD_REQUEST",
                message="Phạm vi GROUP bắt buộc phải có group_id.",
            )
        group = db.get(Group, group_id)
        if group is None:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy nhóm.",
            )
        member_role = db.scalar(
            select(GroupMember.role).where(
                GroupMember.group_id == group_id,
                GroupMember.user_id == current_user_id,
            )
        )
        if member_role is None:
            raise AppError(
                status_code=403,
                code="FORBIDDEN",
                message="Bạn không phải thành viên của nhóm này.",
            )
        is_owner = group.owner_id == current_user_id or member_role == "OWNER"
        if require_group_owner and not is_owner:
            raise AppError(
                status_code=403,
                code="FORBIDDEN",
                message="Chỉ chủ nhóm mới có quyền phát hành đợt tất toán nhóm.",
            )
        can_issue_role = is_owner
        stmt = (
            select(ObligationLedger)
            .join(Bill, Bill.id == ObligationLedger.bill_id)
            .where(
                Bill.status == "CONFIRMED",
                Bill.group_id == group_id,
                ObligationLedger.status == "OPEN",
                ObligationLedger.reserved_amount_vnd < ObligationLedger.remaining_amount_vnd,
            )
            .order_by(ObligationLedger.id.asc())
        )

    if bill_ids is not None:
        if len(bill_ids) == 0:
            return [], can_issue_role
        stmt = stmt.where(ObligationLedger.bill_id.in_(bill_ids))
    if obligation_ids is not None:
        if len(obligation_ids) == 0:
            return [], can_issue_role
        stmt = stmt.where(ObligationLedger.id.in_(obligation_ids))

    if lock:
        stmt = stmt.with_for_update(of=ObligationLedger).execution_options(
            populate_existing=True
        )

    return list(db.scalars(stmt).all()), can_issue_role


def _serialize_transfer_item(t: TransferItem, users_map: dict[str, User]) -> TransferItemOut:
    return TransferItemOut(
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
        report_note=t.report_note,
        dispute_reason=t.dispute_reason,
        reported_at=to_utc_iso(t.reported_at),
        confirmed_at=to_utc_iso(t.confirmed_at),
    )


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
    transfer_dtos = [_serialize_transfer_item(t, users_map) for t in transfers]

    return SettlementBatchOut(
        id=batch.id,
        scope=batch.scope,
        group_id=batch.group_id,
        created_by=batch.created_by,
        status=batch.status,
        total_transfer_count=len(transfers),
        confirmed_transfer_count=confirmed_count,
        version=batch.version,
        created_at=to_utc_iso(batch.created_at) or "",
        completed_at=to_utc_iso(batch.completed_at),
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
            status_code=422,
            code="VALIDATION_ERROR",
            message="scope phải là PERSONAL, PAIR hoặc GROUP.",
        )

    stmt = (
        select(ObligationLedger, Bill.group_id)
        .join(Bill, Bill.id == ObligationLedger.bill_id)
        .where(ObligationLedger.status.in_(["OPEN", "RESERVED"]))
    )
    initial_user_ids: set[str] = {current_user_id}
    my_group_ids: set[str] = set()

    if scope == "GROUP":
        if not group_id:
            raise AppError(status_code=400, code="BAD_REQUEST", message="Cần group_id.")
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
        initial_user_ids.update(group_members)
        my_group_ids.add(group_id)
        stmt = stmt.where(Bill.group_id == group_id)
    elif scope == "PAIR":
        if not counterparty_id:
            raise AppError(
                status_code=400, code="BAD_REQUEST", message="Cần counterparty_id."
            )
        initial_user_ids.add(counterparty_id)
        stmt = stmt.where(
            or_(
                (ObligationLedger.debtor_id == current_user_id)
                & (ObligationLedger.creditor_id == counterparty_id),
                (ObligationLedger.debtor_id == counterparty_id)
                & (ObligationLedger.creditor_id == current_user_id),
            )
        )
    else:  # PERSONAL — only obligations involving current_user_id (exclude 3rd-party group debts)
        my_group_ids = set(
            db.scalars(
                select(GroupMember.group_id).where(
                    GroupMember.user_id == current_user_id
                )
            ).all()
        )
        stmt = stmt.where(
            or_(
                ObligationLedger.debtor_id == current_user_id,
                ObligationLedger.creditor_id == current_user_id,
            )
        )

    rows = db.execute(stmt.order_by(ObligationLedger.id.asc())).all()
    ob_rows = [
        SummaryObligationRow(
            id=ob.id,
            bill_id=ob.bill_id,
            debtor_id=ob.debtor_id,
            creditor_id=ob.creditor_id,
            remaining_amount_vnd=ob.remaining_amount_vnd,
            status=ob.status,
            version=ob.version,
            group_id=ob_group_id,
            reserved_amount_vnd=ob.reserved_amount_vnd,
        )
        for ob, ob_group_id in rows
    ]

    # Query HD06 §1.3 indirect transfer receipt rows strictly scoped to caller's visibility
    issued_alloc_stmt = (
        select(
            TransferSourceAllocation,
            TransferItem,
            ObligationLedger,
            SettlementBatch.scope,
            SettlementBatch.group_id,
            Bill.group_id,
        )
        .join(TransferItem, TransferItem.id == TransferSourceAllocation.transfer_id)
        .join(SettlementBatch, SettlementBatch.id == TransferItem.batch_id)
        .join(ObligationLedger, ObligationLedger.id == TransferSourceAllocation.obligation_id)
        .join(Bill, Bill.id == ObligationLedger.bill_id)
        .where(
            SettlementBatch.status == "ISSUED",
            TransferItem.status == "CONFIRMED",
        )
    )
    if scope == "GROUP":
        issued_alloc_stmt = issued_alloc_stmt.where(SettlementBatch.group_id == group_id)
    elif scope == "PAIR":
        issued_alloc_stmt = issued_alloc_stmt.where(
            SettlementBatch.scope == "PAIR",
            or_(
                (TransferItem.payer_id == current_user_id)
                & (TransferItem.payee_id == counterparty_id),
                (TransferItem.payer_id == counterparty_id)
                & (TransferItem.payee_id == current_user_id),
            ),
        )
    else:  # PERSONAL — strictly restrict to allocations involving current_user_id
        issued_alloc_stmt = issued_alloc_stmt.where(
            or_(
                TransferItem.payer_id == current_user_id,
                TransferItem.payee_id == current_user_id,
                ObligationLedger.debtor_id == current_user_id,
                ObligationLedger.creditor_id == current_user_id,
            )
        )

    alloc_rows = [
        IssuedConfirmedAllocationRow(
            allocated_amount_vnd=alloc.allocated_amount_vnd,
            payer_id=tr.payer_id,
            payee_id=tr.payee_id,
            debtor_id=ob.debtor_id,
            creditor_id=ob.creditor_id,
            batch_scope=b_scope,
            batch_group_id=b_group_id,
            bill_group_id=ob_group_id,
        )
        for alloc, tr, ob, b_scope, b_group_id, ob_group_id in db.execute(
            issued_alloc_stmt
        ).all()
    ]

    # Active ISSUED batches scoped strictly to GROUP / PAIR / PERSONAL
    batch_stmt = select(SettlementBatch).where(SettlementBatch.status == "ISSUED")
    if scope == "GROUP":
        batch_stmt = batch_stmt.where(
            SettlementBatch.scope == "GROUP",
            SettlementBatch.group_id == group_id,
        )
    elif scope == "PAIR":
        pair_tr_batches = set(
            db.scalars(
                select(TransferItem.batch_id).where(
                    or_(
                        (TransferItem.payer_id == current_user_id)
                        & (TransferItem.payee_id == counterparty_id),
                        (TransferItem.payer_id == counterparty_id)
                        & (TransferItem.payee_id == current_user_id),
                    )
                )
            ).all()
        )
        pair_src_batches = set(
            db.scalars(
                select(SettlementBatchSource.batch_id)
                .join(
                    ObligationLedger,
                    ObligationLedger.id == SettlementBatchSource.obligation_id,
                )
                .where(
                    or_(
                        (ObligationLedger.debtor_id == current_user_id)
                        & (ObligationLedger.creditor_id == counterparty_id),
                        (ObligationLedger.debtor_id == counterparty_id)
                        & (ObligationLedger.creditor_id == current_user_id),
                    )
                )
            ).all()
        )
        pair_batch_ids = pair_tr_batches | pair_src_batches
        if pair_batch_ids:
            batch_stmt = batch_stmt.where(
                SettlementBatch.scope == "PAIR",
                SettlementBatch.id.in_(pair_batch_ids),
            )
        else:
            batch_stmt = batch_stmt.where(SettlementBatch.id == "")
    else:  # PERSONAL
        personal_batch_conds = [SettlementBatch.created_by == current_user_id]
        if my_group_ids:
            personal_batch_conds.append(SettlementBatch.group_id.in_(my_group_ids))
        my_tr_batches = set(
            db.scalars(
                select(TransferItem.batch_id).where(
                    or_(
                        TransferItem.payer_id == current_user_id,
                        TransferItem.payee_id == current_user_id,
                    )
                )
            ).all()
        )
        my_src_batches = set(
            db.scalars(
                select(SettlementBatchSource.batch_id)
                .join(
                    ObligationLedger,
                    ObligationLedger.id == SettlementBatchSource.obligation_id,
                )
                .where(
                    or_(
                        ObligationLedger.debtor_id == current_user_id,
                        ObligationLedger.creditor_id == current_user_id,
                    )
                )
            ).all()
        )
        rel_batches = my_tr_batches | my_src_batches
        if rel_batches:
            personal_batch_conds.append(SettlementBatch.id.in_(rel_batches))
        batch_stmt = batch_stmt.where(or_(*personal_batch_conds))

    active_batches_raw = list(
        db.scalars(batch_stmt.order_by(SettlementBatch.created_at.desc())).all()
    )
    candidate_batches: list[ActiveBatchCandidate] = []
    for b in active_batches_raw:
        trs = list(
            db.scalars(select(TransferItem).where(TransferItem.batch_id == b.id)).all()
        )
        src_parties = [
            (d_id, c_id)
            for d_id, c_id in db.execute(
                select(ObligationLedger.debtor_id, ObligationLedger.creditor_id)
                .join(
                    SettlementBatchSource,
                    SettlementBatchSource.obligation_id == ObligationLedger.id,
                )
                .where(SettlementBatchSource.batch_id == b.id)
            ).all()
        ]
        candidate_batches.append(
            ActiveBatchCandidate(
                batch_id=b.id,
                scope=b.scope,
                group_id=b.group_id,
                status=b.status,
                transfers=[(t.payer_id, t.payee_id, t.status) for t in trs],
                source_parties=src_parties,
            )
        )

    computed = compute_debts_summary_data(
        current_user_id=current_user_id,
        scope=scope,
        group_id=group_id,
        counterparty_id=counterparty_id,
        my_group_ids=my_group_ids,
        initial_user_ids=initial_user_ids,
        obligations=ob_rows,
        issued_confirmed_allocs=alloc_rows,
        candidate_batches=candidate_batches,
    )

    users_map = _load_users_map(db, set(computed.user_ids))
    member_balances = [
        MemberBalanceOut(
            user_id=uid,
            display_name=users_map[uid].display_name if uid in users_map else uid,
            net_balance_vnd=computed.net_by_user.get(uid, 0),
        )
        for uid in computed.user_ids
    ]
    active_batches = [
        ActiveBatchSummaryOut(**ab) for ab in computed.active_batches
    ]

    return DebtsSummaryOut(
        scope=scope,
        group_id=group_id if scope == "GROUP" else None,
        my_to_pay_vnd=computed.my_to_pay_vnd,
        my_to_receive_vnd=computed.my_to_receive_vnd,
        member_balances=member_balances,
        open_sources=computed.open_sources,
        active_batches=active_batches,
    ).model_dump()


def preview_settlement(
    db: Session,
    *,
    current_user_id: str,
    body: SettlementPreviewRequest,
) -> dict:
    obligations, can_issue_role = _select_candidate_obligations(
        db,
        current_user_id=current_user_id,
        scope=body.scope,
        group_id=body.group_id,
        counterparty_id=body.counterparty_id,
        bill_ids=body.bill_ids,
        obligation_ids=body.obligation_ids,
        lock=False,
        require_group_owner=False,
    )
    plan = compute_settlement_plan(
        [
            ObligationInput(
                id=ob.id,
                bill_id=ob.bill_id,
                debtor_id=ob.debtor_id,
                creditor_id=ob.creditor_id,
                remaining_amount_vnd=ob.remaining_amount_vnd - ob.reserved_amount_vnd,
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
        can_issue=len(obligations) > 0 and can_issue_role,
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

    obligations, _ = _select_candidate_obligations(
        db,
        current_user_id=current_user_id,
        scope=body.scope,
        group_id=body.group_id,
        counterparty_id=body.counterparty_id,
        bill_ids=body.bill_ids,
        obligation_ids=target_ob_ids or None,
        lock=True,
        require_group_owner=True,
    )

    if body.bill_ids is not None and len(body.bill_ids) > 0:
        covered_bill_ids = {ob.bill_id for ob in obligations}
        missing_bills = set(body.bill_ids) - covered_bill_ids
        if missing_bills:
            has_reserved = (
                db.scalar(
                    select(ObligationLedger.id).where(
                        ObligationLedger.bill_id.in_(missing_bills),
                        ObligationLedger.status == "RESERVED",
                    )
                )
                is not None
            )
            if has_reserved:
                raise AppError(
                    status_code=409,
                    code="SOURCE_ALREADY_RESERVED",
                    message="Một số hóa đơn đã được giữ chỗ trong đợt tất toán khác.",
                    details={"unavailable_bill_ids": sorted(missing_bills)},
                )
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Một số hóa đơn được chọn không còn khoản nợ mở.",
                details={"unavailable_bill_ids": sorted(missing_bills)},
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
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Không có khoản nợ mở nào để phát hành đợt tất toán.",
        )

    plan = compute_settlement_plan(
        [
            ObligationInput(
                id=ob.id,
                bill_id=ob.bill_id,
                debtor_id=ob.debtor_id,
                creditor_id=ob.creditor_id,
                remaining_amount_vnd=ob.remaining_amount_vnd - ob.reserved_amount_vnd,
            )
            for ob in obligations
        ]
    )

    now = utc_now()
    batch_id = uuid7_str()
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
        locked_amt = ob_plan.reserved_vnd + ob_plan.netted_vnd
        is_partial_src = locked_amt < ob.remaining_amount_vnd
        if is_netted_complete:
            # Zero-netting (HD06 §1.2.5): apply netted_vnd immediately and link settled sources
            if ob_plan.netted_vnd > 0:
                ob.netted_settled_vnd += ob_plan.netted_vnd
                ob.remaining_amount_vnd -= ob_plan.netted_vnd
            if ob.remaining_amount_vnd == 0:
                ob.status = "SETTLED"
            elif ob.reserved_amount_vnd >= ob.remaining_amount_vnd:
                ob.status = "RESERVED"
            else:
                ob.status = "OPEN"
            src_status = "SETTLED"
        else:
            # ISSUED batch (HD06 §1.3 & §2.5): DO NOT subtract netted_vnd prematurely!
            ob.reserved_amount_vnd += locked_amt
            ob.status = (
                "RESERVED"
                if ob.reserved_amount_vnd >= ob.remaining_amount_vnd
                else "OPEN"
            )
            src_status = "ACTIVE"

        db.add(
            SettlementBatchSource(
                id=uuid7_str(),
                batch_id=batch_id,
                obligation_id=ob.id,
                reserved_amount_vnd=ob_plan.reserved_vnd,
                netted_amount_vnd=ob_plan.netted_vnd,
                is_partial=is_partial_src,
                source_status=src_status,
                created_at=now,
            )
        )
        ob.version += 1
        ob.updated_at = now

    for planned_t in plan.transfers:
        transfer_id = uuid7_str()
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
                    id=uuid7_str(),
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


def _select_pair_available_sources(
    db: Session,
    *,
    current_user_id: str,
    counterparty_id: str,
    lock: bool = False,
    allowed_bill_ids: set[str] | None = None,
) -> tuple[list[ObligationLedger], list[ObligationInput], int]:
    """Select OPEN unreserved pair sources and compute signed available_net_vnd."""
    obligations, _ = _select_candidate_obligations(
        db,
        current_user_id=current_user_id,
        scope="PAIR",
        group_id=None,
        counterparty_id=counterparty_id,
        lock=lock,
    )
    if allowed_bill_ids is not None:
        obligations = [ob for ob in obligations if ob.bill_id in allowed_bill_ids]

    avail_inputs = [
        ObligationInput(
            id=ob.id,
            bill_id=ob.bill_id,
            debtor_id=ob.debtor_id,
            creditor_id=ob.creditor_id,
            remaining_amount_vnd=ob.remaining_amount_vnd - ob.reserved_amount_vnd,
        )
        for ob in obligations
        if (ob.remaining_amount_vnd - ob.reserved_amount_vnd) > 0
    ]
    me_owes_peer = sum(
        inp.remaining_amount_vnd
        for inp in avail_inputs
        if inp.debtor_id == current_user_id
    )
    peer_owes_me = sum(
        inp.remaining_amount_vnd
        for inp in avail_inputs
        if inp.debtor_id == counterparty_id
    )
    return obligations, avail_inputs, peer_owes_me - me_owes_peer


def issue_quick_pair_settlement(
    db: Session,
    *,
    current_user_id: str,
    body: QuickPairSettlementRequest,
) -> dict:
    """Tất toán nhanh 1-1: trả đủ số dư ròng hoặc trả trước một phần theo FIFO (BE15)."""
    counterparty_id = body.counterparty_id
    if counterparty_id == current_user_id:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Không thể quyết toán với chính mình.",
        )
    if body.amount_vnd is not None and body.amount_vnd <= 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Số tiền tất toán phải lớn hơn 0.",
        )

    peer = db.get(User, counterparty_id)
    if peer is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy người đối ứng.",
        )

    obligations, avail_inputs, available_net_vnd = _select_pair_available_sources(
        db,
        current_user_id=current_user_id,
        counterparty_id=counterparty_id,
        lock=True,
    )
    # Check the same locked inputs used for the plan, before taking abs().
    expected = body.expected_available_net_vnd
    if expected is not None and expected != available_net_vnd:
        raise AppError(
            status_code=409,
            code="PAIR_BALANCE_CHANGED",
            message="Số dư khả dụng đã thay đổi. Hãy kiểm tra lại người trả và số tiền.",
        )
    net_pair_amount = abs(available_net_vnd)

    if net_pair_amount == 0:
        if body.amount_vnd is not None:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Hai bên hiện không có số dư nợ ròng khả dụng để trả một phần.",
            )
        # If no available obligations at all, check whether debt is locked in active batch
        if not avail_inputs:
            has_locked = (
                db.scalar(
                    select(ObligationLedger.id)
                    .where(
                        ObligationLedger.status.in_(["OPEN", "RESERVED"]),
                        ObligationLedger.remaining_amount_vnd > 0,
                        or_(
                            (ObligationLedger.debtor_id == current_user_id)
                            & (ObligationLedger.creditor_id == counterparty_id),
                            (ObligationLedger.debtor_id == counterparty_id)
                            & (ObligationLedger.creditor_id == current_user_id),
                        ),
                    )
                    .limit(1)
                )
                is not None
            )
            if has_locked:
                raise AppError(
                    status_code=409,
                    code="SOURCE_ALREADY_RESERVED",
                    message="Khoản nợ giữa hai bên đang được giữ chỗ trong đợt tất toán khác.",
                )
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Hai bên hiện không có khoản nợ ròng nào cần tất toán.",
            )

    if body.amount_vnd is not None and body.amount_vnd > net_pair_amount:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message=(
                f"Số tiền trả ({body.amount_vnd} đ) vượt quá số dư nợ ròng khả dụng "
                f"({net_pair_amount} đ)."
            ),
            details={"net_pair_amount_vnd": net_pair_amount},
        )

    is_partial_payment = (
        body.amount_vnd is not None and body.amount_vnd < net_pair_amount
    )

    if is_partial_payment:
        assert body.amount_vnd is not None
        if available_net_vnd < 0:
            payer_id, payee_id = current_user_id, counterparty_id
        else:
            payer_id, payee_id = counterparty_id, current_user_id
        plan = compute_fifo_partial_plan(
            avail_inputs,
            payer_id=payer_id,
            payee_id=payee_id,
            amount_vnd=body.amount_vnd,
        )
    else:
        plan = compute_settlement_plan(avail_inputs)

    now = utc_now()
    batch_id = uuid7_str()
    is_netted_complete = len(plan.transfers) == 0

    batch = SettlementBatch(
        id=batch_id,
        scope="PAIR",
        group_id=None,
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
        locked_amt = ob_plan.reserved_vnd + ob_plan.netted_vnd
        is_partial_src = locked_amt < ob.remaining_amount_vnd
        if is_netted_complete:
            if ob_plan.netted_vnd > 0:
                ob.netted_settled_vnd += ob_plan.netted_vnd
                ob.remaining_amount_vnd -= ob_plan.netted_vnd
            if ob.remaining_amount_vnd == 0:
                ob.status = "SETTLED"
            elif ob.reserved_amount_vnd >= ob.remaining_amount_vnd:
                ob.status = "RESERVED"
            else:
                ob.status = "OPEN"
            src_status = "SETTLED"
        else:
            ob.reserved_amount_vnd += locked_amt
            ob.status = (
                "RESERVED"
                if ob.reserved_amount_vnd >= ob.remaining_amount_vnd
                else "OPEN"
            )
            src_status = "ACTIVE"

        db.add(
            SettlementBatchSource(
                id=uuid7_str(),
                batch_id=batch_id,
                obligation_id=ob.id,
                reserved_amount_vnd=ob_plan.reserved_vnd,
                netted_amount_vnd=ob_plan.netted_vnd,
                is_partial=is_partial_src,
                source_status=src_status,
                created_at=now,
            )
        )
        ob.version += 1
        ob.updated_at = now

    for planned_t in plan.transfers:
        transfer_id = uuid7_str()
        db.add(
            TransferItem(
                id=transfer_id,
                batch_id=batch_id,
                payer_id=planned_t.payer_id,
                payee_id=planned_t.payee_id,
                amount_vnd=planned_t.amount_vnd,
                status="UNREPORTED",
                version=1,
                report_note=body.note,
            )
        )
        db.flush()
        for alloc in planned_t.allocations:
            db.add(
                TransferSourceAllocation(
                    id=uuid7_str(),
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
    source_batch_ids = set(
        db.scalars(
            select(SettlementBatchSource.batch_id)
            .join(
                ObligationLedger,
                ObligationLedger.id == SettlementBatchSource.obligation_id,
            )
            .where(
                or_(
                    ObligationLedger.debtor_id == current_user_id,
                    ObligationLedger.creditor_id == current_user_id,
                )
            )
        ).all()
    )
    related_batch_ids = transfer_batch_ids | source_batch_ids
    group_ids = set(
        db.scalars(
            select(GroupMember.group_id).where(GroupMember.user_id == current_user_id)
        ).all()
    )

    conditions = [SettlementBatch.created_by == current_user_id]
    if related_batch_ids:
        conditions.append(SettlementBatch.id.in_(related_batch_ids))
    if group_ids:
        conditions.append(SettlementBatch.group_id.in_(group_ids))

    stmt = (
        select(SettlementBatch)
        .where(or_(*conditions))
        .order_by(SettlementBatch.created_at.desc())
    )
    batches = list(db.scalars(stmt).all())
    return [_serialize_batch(db, b) for b in batches]


def get_batch(db: Session, *, batch_id: str, current_user_id: str) -> dict:
    batch = db.get(SettlementBatch, batch_id)
    if batch is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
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
        allowed = (
            db.scalar(
                select(SettlementBatchSource.id)
                .join(
                    ObligationLedger,
                    ObligationLedger.id == SettlementBatchSource.obligation_id,
                )
                .where(
                    SettlementBatchSource.batch_id == batch.id,
                    or_(
                        ObligationLedger.debtor_id == current_user_id,
                        ObligationLedger.creditor_id == current_user_id,
                    ),
                )
                .limit(1)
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


def get_transfer_detail(db: Session, *, transfer_id: str, current_user_id: str) -> dict:
    """Return full TransferDetailOut + recipient payment profile for party members."""
    transfer = db.get(TransferItem, transfer_id)
    if transfer is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )

    batch = db.get(SettlementBatch, transfer.batch_id)
    if current_user_id not in (transfer.payer_id, transfer.payee_id):
        if batch and batch.group_id:
            is_group_member = db.scalar(
                select(GroupMember.id).where(
                    GroupMember.group_id == batch.group_id,
                    GroupMember.user_id == current_user_id,
                )
            )
            if is_group_member is not None:
                raise AppError(
                    status_code=403,
                    code="FORBIDDEN",
                    message="Chỉ bên chuyển hoặc bên nhận mới được xem chi tiết khoản chuyển này.",
                )
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )

    users_map = _load_users_map(db, {transfer.payer_id, transfer.payee_id})
    base_dto = _serialize_transfer_item(transfer, users_map)
    profile = db.scalar(
        select(PaymentProfile).where(PaymentProfile.user_id == transfer.payee_id)
    )
    qr = qr_availability(profile.qr_storage_key if profile else None)

    return TransferDetailOut(
        **base_dto.model_dump(),
        batch_status=batch.status if batch else "ISSUED",
        scope=batch.scope if batch else "PAIR",
        group_id=batch.group_id if batch else None,
        recipient_id=transfer.payee_id,
        recipient_name=base_dto.to_display_name,
        bank_name=profile.bank_name if profile else None,
        account_holder=profile.account_holder if profile else None,
        account_number=profile.account_number if profile else None,
        has_qr=qr.has_qr,
        qr_unavailable=qr.unavailable,
    ).model_dump()


def _lock_batch_then_transfer(
    db: Session,
    transfer_id: str,
    expected_version: int,
    *,
    current_user_id: str,
    required_party: str,
) -> tuple[SettlementBatch, TransferItem]:
    """Enforce HD06 Section 2 lock order: settlement_batches FIRST, then transfer_items.

    Checks caller access/party BEFORE version so unauthorized callers never see
    409 VERSION_CONFLICT version details.
    """
    batch_id = db.scalar(
        select(TransferItem.batch_id).where(TransferItem.id == transfer_id)
    )
    if batch_id is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )

    batch = db.scalar(
        select(SettlementBatch)
        .where(SettlementBatch.id == batch_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    transfer = db.scalar(
        select(TransferItem)
        .where(TransferItem.id == transfer_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if transfer is None or batch is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy lệnh chuyển tiền.",
        )

    if current_user_id not in (transfer.payer_id, transfer.payee_id):
        in_group = bool(
            batch.group_id
            and db.scalar(
                select(GroupMember.id).where(
                    GroupMember.group_id == batch.group_id,
                    GroupMember.user_id == current_user_id,
                )
            )
            is not None
        )
        if not in_group:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy lệnh chuyển tiền.",
            )
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không phải bên liên quan của lệnh chuyển tiền này.",
        )

    if required_party == "payer" and transfer.payer_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ người chuyển tiền mới có thể báo đã chuyển.",
        )
    if required_party == "payee" and transfer.payee_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ người nhận tiền mới có thể thực hiện thao tác này.",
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
    note: str | None = None,
) -> dict:
    batch, transfer = _lock_batch_then_transfer(
        db,
        transfer_id,
        expected_version,
        current_user_id=current_user_id,
        required_party="payer",
    )
    if transfer.status not in ("UNREPORTED", "DISPUTED"):
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể báo chuyển khi lệnh ở trạng thái UNREPORTED hoặc DISPUTED.",
        )

    transfer.status = "PENDING_CONFIRMATION"
    transfer.report_note = note
    transfer.reported_at = utc_now()
    transfer.version += 1
    db.flush()
    return _serialize_batch(db, batch)


def dispute_transfer(
    db: Session,
    *,
    transfer_id: str,
    current_user_id: str,
    expected_version: int,
    reason: str | None = None,
) -> dict:
    batch, transfer = _lock_batch_then_transfer(
        db,
        transfer_id,
        expected_version,
        current_user_id=current_user_id,
        required_party="payee",
    )
    if transfer.status != "PENDING_CONFIRMATION":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể khiếu nại khi lệnh đang chờ xác nhận (PENDING_CONFIRMATION).",
        )

    transfer.status = "DISPUTED"
    transfer.dispute_reason = reason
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
    batch, transfer = _lock_batch_then_transfer(
        db,
        transfer_id,
        expected_version,
        current_user_id=current_user_id,
        required_party="payee",
    )
    if transfer.status not in ("PENDING_CONFIRMATION", "DISPUTED"):
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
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

    # 4. Lock ALL batch sources & obligation_ledger rows of this batch ordered by obligation_id ASC
    batch_sources = list(
        db.scalars(
            select(SettlementBatchSource)
            .where(SettlementBatchSource.batch_id == batch.id)
            .order_by(SettlementBatchSource.obligation_id.asc())
            .with_for_update()
        ).all()
    )
    all_ob_ids = [s.obligation_id for s in batch_sources]
    sources_by_ob = {s.obligation_id: s for s in batch_sources}

    allocs = list(
        db.scalars(
            select(TransferSourceAllocation)
            .where(TransferSourceAllocation.transfer_id == transfer.id)
            .order_by(TransferSourceAllocation.obligation_id.asc())
        ).all()
    )
    for a in allocs:
        if a.obligation_id not in sources_by_ob:
            all_ob_ids.append(a.obligation_id)

    obs: dict[str, ObligationLedger] = {}
    if all_ob_ids:
        for ob in db.scalars(
            select(ObligationLedger)
            .where(ObligationLedger.id.in_(sorted(set(all_ob_ids))))
            .order_by(ObligationLedger.id.asc())
            .with_for_update()
        ).all():
            obs[ob.id] = ob

    # 5. Atomic update
    now = utc_now()
    db.add(
        PaymentReceipt(
            id=uuid7_str(),
            transfer_id=transfer.id,
            confirmed_by=current_user_id,
            received_amount_vnd=transfer.amount_vnd,
            confirmed_at=now,
        )
    )

    transfer.status = "CONFIRMED"
    transfer.confirmed_at = now
    transfer.version += 1

    touched_obs: set[str] = set()
    for alloc in allocs:
        ob = obs[alloc.obligation_id]
        ob.paid_settled_vnd += alloc.allocated_amount_vnd
        ob.remaining_amount_vnd -= alloc.allocated_amount_vnd
        ob.reserved_amount_vnd = max(
            0, ob.reserved_amount_vnd - alloc.allocated_amount_vnd
        )
        if ob.remaining_amount_vnd == 0:
            ob.status = "SETTLED"
            src = sources_by_ob.get(ob.id)
            if src is not None:
                src.source_status = "SETTLED"
        elif ob.reserved_amount_vnd >= ob.remaining_amount_vnd:
            ob.status = "RESERVED"
        else:
            ob.status = "OPEN"
        ob.version += 1
        ob.updated_at = now
        touched_obs.add(ob.id)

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
        # Finalize cross-netting amounts across all batch sources on full batch completion (HD06 §2.5)
        for src in batch_sources:
            ob = obs[src.obligation_id]
            if src.netted_amount_vnd > 0:
                ob.netted_settled_vnd += src.netted_amount_vnd
                ob.remaining_amount_vnd -= src.netted_amount_vnd
                ob.reserved_amount_vnd = max(
                    0, ob.reserved_amount_vnd - src.netted_amount_vnd
                )
            if ob.remaining_amount_vnd == 0:
                ob.status = "SETTLED"
            elif ob.reserved_amount_vnd >= ob.remaining_amount_vnd:
                ob.status = "RESERVED"
            else:
                ob.status = "OPEN"
            src.source_status = "SETTLED"
            if ob.id not in touched_obs:
                ob.version += 1
            ob.updated_at = now
        batch.status = "COMPLETED"
        batch.completed_at = now
    db.flush()

    return _serialize_batch(db, batch)


def list_debt_counterparties(
    db: Session,
    *,
    current_user_id: str,
) -> list[dict]:
    """Danh sách người quen kèm số dư ròng 1-1, số hóa đơn chung/mở và transfer đang hoạt động.

    Quy ước dấu net_balance_vnd:
    - > 0: họ nợ bạn (creditor_id == current_user_id)
    - < 0: bạn nợ họ (debtor_id == current_user_id)
    - = 0: đã cân bằng
    """
    ob_rows = db.execute(
        select(ObligationLedger, Bill)
        .join(Bill, Bill.id == ObligationLedger.bill_id)
        .where(
            Bill.status == "CONFIRMED",
            ObligationLedger.status.in_(["OPEN", "RESERVED", "SETTLED"]),
            or_(
                ObligationLedger.debtor_id == current_user_id,
                ObligationLedger.creditor_id == current_user_id,
            ),
        )
    ).all()

    net_by_peer: dict[str, int] = {}
    shared_bills_by_peer: dict[str, set[str]] = {}
    open_bills_by_peer: dict[str, set[str]] = {}

    for ob, bill in ob_rows:
        if not can_view_bill(db, bill, current_user_id):
            continue
        if ob.creditor_id == current_user_id:
            peer_id = ob.debtor_id
            delta = ob.remaining_amount_vnd
        else:
            peer_id = ob.creditor_id
            delta = -ob.remaining_amount_vnd

        shared_bills_by_peer.setdefault(peer_id, set()).add(ob.bill_id)
        if ob.status in ("OPEN", "RESERVED"):
            net_by_peer[peer_id] = net_by_peer.get(peer_id, 0) + delta
            open_bills_by_peer.setdefault(peer_id, set()).add(ob.bill_id)
        else:
            net_by_peer.setdefault(peer_id, 0)

    active_transfers = db.scalars(
        select(TransferItem)
        .where(
            TransferItem.status.in_(
                ["UNREPORTED", "PENDING_CONFIRMATION", "DISPUTED"]
            ),
            or_(
                TransferItem.payer_id == current_user_id,
                TransferItem.payee_id == current_user_id,
            ),
        )
        .order_by(TransferItem.id.desc())
    ).all()

    active_transfer_by_peer: dict[str, str] = {}
    for tr in active_transfers:
        peer_id = tr.payee_id if tr.payer_id == current_user_id else tr.payer_id
        active_transfer_by_peer.setdefault(peer_id, tr.id)
        net_by_peer.setdefault(peer_id, 0)

    peer_ids = set(net_by_peer.keys())
    if not peer_ids:
        return []

    users_map = _load_users_map(db, peer_ids)
    items = [
        CounterpartyDebtOut(
            user_id=pid,
            display_name=users_map[pid].display_name if pid in users_map else pid,
            net_balance_vnd=net_by_peer.get(pid, 0),
            shared_bill_count=len(shared_bills_by_peer.get(pid, set())),
            open_bill_count=len(open_bills_by_peer.get(pid, set())),
            active_transfer_id=active_transfer_by_peer.get(pid),
        )
        for pid in peer_ids
    ]
    items.sort(
        key=lambda x: (
            -abs(x.net_balance_vnd),
            -x.open_bill_count,
            x.display_name.lower(),
            x.user_id,
        )
    )
    return [item.model_dump() for item in items]


def get_counterparty_debt_detail(
    db: Session,
    *,
    current_user_id: str,
    counterparty_id: str,
    limit: int = 20,
    offset: int = 0,
) -> dict:
    """Chi tiết sổ nợ theo cặp (BE17): tổng ròng, khả dụng, transfer đang mở và lịch sử theo hóa đơn."""
    not_found_err = AppError(
        status_code=404,
        code="NOT_FOUND",
        message="Không tìm thấy dữ liệu công nợ với người dùng này.",
    )
    clean_peer_id = counterparty_id.strip()
    if not clean_peer_id or clean_peer_id == current_user_id:
        raise not_found_err

    peer = db.get(User, clean_peer_id)
    if peer is None:
        raise not_found_err

    rows = db.execute(
        select(ObligationLedger, Bill)
        .join(Bill, Bill.id == ObligationLedger.bill_id)
        .where(
            Bill.status == "CONFIRMED",
            ObligationLedger.status.in_(["OPEN", "RESERVED", "SETTLED"]),
            or_(
                (ObligationLedger.debtor_id == current_user_id)
                & (ObligationLedger.creditor_id == clean_peer_id),
                (ObligationLedger.debtor_id == clean_peer_id)
                & (ObligationLedger.creditor_id == current_user_id),
            ),
        )
        .order_by(Bill.purchase_date.desc(), Bill.id.desc(), ObligationLedger.id.asc())
    ).all()

    bills_by_id: dict[str, Bill] = {}
    obs_by_bill: dict[str, list[ObligationLedger]] = {}
    for ob, bill in rows:
        if bill.id not in bills_by_id:
            if not can_view_bill(db, bill, current_user_id):
                continue
            bills_by_id[bill.id] = bill
            obs_by_bill[bill.id] = []
        obs_by_bill[bill.id].append(ob)

    active_transfers_raw = list(
        db.scalars(
            select(TransferItem)
            .join(SettlementBatch, SettlementBatch.id == TransferItem.batch_id)
            .where(
                SettlementBatch.status == "ISSUED",
                TransferItem.status.in_(
                    ["UNREPORTED", "PENDING_CONFIRMATION", "DISPUTED"]
                ),
                or_(
                    (TransferItem.payer_id == current_user_id)
                    & (TransferItem.payee_id == clean_peer_id),
                    (TransferItem.payer_id == clean_peer_id)
                    & (TransferItem.payee_id == current_user_id),
                ),
            )
            .order_by(TransferItem.id.desc())
        ).all()
    )

    if not bills_by_id and not active_transfers_raw:
        raise not_found_err

    _, _, available_net_vnd = _select_pair_available_sources(
        db,
        current_user_id=current_user_id,
        counterparty_id=clean_peer_id,
        lock=False,
        allowed_bill_ids=set(bills_by_id.keys()),
    )

    group_ids = {b.group_id for b in bills_by_id.values() if b.group_id}
    group_names: dict[str, str] = (
        {
            g.id: g.name
            for g in db.scalars(select(Group).where(Group.id.in_(group_ids))).all()
        }
        if group_ids
        else {}
    )

    sorted_bills = sorted(
        bills_by_id.values(),
        key=lambda b: (b.purchase_date, b.id),
        reverse=True,
    )

    net_balance_vnd = 0
    open_bill_count = 0
    all_items: list[PairDebtBillItemOut] = []
    for bill in sorted_bills:
        bill_obs = obs_by_bill[bill.id]
        net_orig = 0
        net_rem = 0
        res_total = 0
        avail_bill_net = 0
        has_open_or_reserved = False
        has_unreserved_open = False

        for ob in bill_obs:
            sign = 1 if ob.creditor_id == current_user_id else -1
            net_orig += sign * ob.original_amount_vnd
            if ob.status in ("OPEN", "RESERVED"):
                has_open_or_reserved = True
                net_rem += sign * ob.remaining_amount_vnd
                res_total += ob.reserved_amount_vnd
                unreserved = ob.remaining_amount_vnd - ob.reserved_amount_vnd
                if ob.status == "OPEN" and unreserved > 0:
                    has_unreserved_open = True
                    avail_bill_net += sign * unreserved

        if not has_open_or_reserved:
            bill_pair_status = "SETTLED"
        elif has_unreserved_open:
            bill_pair_status = "OPEN"
        else:
            bill_pair_status = "RESERVED"

        if has_open_or_reserved:
            open_bill_count += 1
            net_balance_vnd += net_rem

        all_items.append(
            PairDebtBillItemOut(
                bill_id=bill.id,
                title=bill.title,
                purchase_date=bill.purchase_date.isoformat(),
                scope=bill.scope,
                group_id=bill.group_id,
                group_name=group_names.get(bill.group_id) if bill.group_id else None,
                status=bill_pair_status,
                net_original_vnd=net_orig,
                net_remaining_vnd=net_rem,
                reserved_vnd=res_total,
                available_net_vnd=avail_bill_net,
            )
        )

    users_map = _load_users_map(db, {current_user_id, clean_peer_id})
    active_transfer_dtos = [
        _serialize_transfer_item(t, users_map) for t in active_transfers_raw
    ]

    total = len(all_items)
    paged_items = all_items[offset : offset + limit]

    return PairDebtDetailOut(
        user_id=peer.id,
        display_name=peer.display_name,
        net_balance_vnd=net_balance_vnd,
        available_net_vnd=available_net_vnd,
        open_bill_count=open_bill_count,
        limit=limit,
        offset=offset,
        has_more=(offset + len(paged_items)) < total,
        active_transfers=active_transfer_dtos,
        total=total,
        items=paged_items,
    ).model_dump()
