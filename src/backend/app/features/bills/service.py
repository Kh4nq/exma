"""Bills business logic: draft CRUD, VND splitting, atomic confirm, trash/restore, cancel."""

from __future__ import annotations

from collections import defaultdict
from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.permissions import can_view_bill, visible_bills_clause
from app.core.time_utils import to_utc_iso, utc_now
from app.features.bills.schemas import (
    BillDetailOut,
    BillItemOut,
    BillItemShareOut,
    CancelPreviewOut,
    CreateBillRequest,
    ObligationOut,
    ParticipantSummaryOut,
    UpdateBillRequest,
    VoidedObligationOut,
)
from app.features.bills.splitter import (
    compute_line_total_vnd,
    normalize_beneficiary_id,
    normalize_text,
    parse_exact_quantity,
    split_amount_vnd,
)
from app.models import (
    Bill,
    BillItem,
    ClaimRequest,
    ClaimSubmission,
    Group,
    GroupMember,
    ItemAllocation,
    ObligationLedger,
    PaymentReceipt,
    SettlementBatchSource,
    TransferItem,
    TransferSourceAllocation,
    User,
)


def _format_quantity(qty: Decimal) -> str:
    """Format Decimal NUMERIC(12,4) without scientific notation."""
    s = format(qty, "f")
    if "." in s:
        s = s.rstrip("0").rstrip(".")
    return s


def allocate_bill_adjustments(
    consumed_by_user: dict[str, int],
    discount_vnd: int = 0,
    extra_fee_vnd: int = 0,
) -> dict[str, int]:
    """Allocate discount_vnd & extra_fee_vnd proportionally across users (BE14).

    Uses exact integer Largest Remainder + ascending ASCII user_id tie-breaker
    so sum(result.values()) == sum(consumed_by_user.values()) - discount_vnd + extra_fee_vnd.
    """
    if discount_vnd < 0 or extra_fee_vnd < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Giảm giá và phụ phí phải là số nguyên không âm.",
        )

    keys = sorted(consumed_by_user.keys())
    subtotal = sum(consumed_by_user[k] for k in keys)
    net_total = subtotal - discount_vnd + extra_fee_vnd

    if net_total < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Giảm giá không được vượt quá tổng tiền hàng cộng phụ phí.",
        )

    if not keys:
        return {}

    if discount_vnd == 0 and extra_fee_vnd == 0:
        return {k: consumed_by_user[k] for k in keys}

    if subtotal == 0:
        if net_total == 0:
            return {k: 0 for k in keys}
        base, rem = divmod(net_total, len(keys))
        return {k: base + (1 if idx < rem else 0) for idx, k in enumerate(keys)}

    base_map: dict[str, int] = {}
    remainders: list[tuple[int, str]] = []
    for k in keys:
        numerator = net_total * consumed_by_user[k]
        base, rem = divmod(numerator, subtotal)
        base_map[k] = base
        remainders.append((-rem, k))

    leftover = net_total - sum(base_map.values())
    remainders.sort()
    for i in range(leftover):
        _, uid = remainders[i]
        base_map[uid] += 1

    return base_map


def _compute_net_total_vnd(subtotal_vnd: int, discount_vnd: int, extra_fee_vnd: int) -> int:
    net_total = subtotal_vnd - discount_vnd + extra_fee_vnd
    if net_total < 0:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Giảm giá không được vượt quá tổng tiền hàng cộng phụ phí.",
        )
    if net_total > 9_223_372_036_854_775_807:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Tổng tiền hóa đơn vượt quá giới hạn int64.",
        )
    return net_total


def _validate_payer_id(
    db: Session,
    *,
    owner_id: str,
    payer_id: str,
    scope: str,
    group_member_ids: set[str],
    beneficiary_ids: set[str],
    for_confirmation: bool,
) -> None:
    """Validate payer_id against bill scope rules (BE14)."""
    if scope == "PERSONAL":
        if payer_id != owner_id:
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message="Hóa đơn cá nhân bắt buộc người trả phải là chủ hóa đơn.",
            )
    elif scope == "GROUP":
        if payer_id not in group_member_ids:
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message="Người ứng tiền phải là thành viên của nhóm.",
            )
    else:  # DIRECT
        exists = db.scalar(select(User.id).where(User.id == payer_id))
        if exists is None:
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message=f"Không tìm thấy người ứng tiền: {payer_id}",
            )
        if (for_confirmation or beneficiary_ids) and payer_id not in (
            beneficiary_ids | {owner_id}
        ):
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message="Người ứng tiền của hóa đơn trực tiếp phải là chủ hóa đơn hoặc một trong các người hưởng.",
            )


def _validate_scope_and_members(
    db: Session,
    *,
    owner_id: str,
    scope: str,
    group_id: str | None,
    items_beneficiaries: list[list[str]],
    for_confirmation: bool,
) -> tuple[set[str], list[list[str]]]:
    """Validate scope, group membership, and normalize/assign beneficiaries (HD03 §1.2)."""
    if scope == "GROUP":
        if not group_id:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Hóa đơn nhóm bắt buộc phải có group_id.",
            )
        group = db.get(Group, group_id)
        if group is None:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy nhóm.",
            )
        member_ids = set(
            db.scalars(
                select(GroupMember.user_id).where(GroupMember.group_id == group_id)
            ).all()
        )
        if owner_id not in member_ids:
            raise AppError(
                status_code=403,
                code="FORBIDDEN",
                message="Bạn không phải thành viên của nhóm này.",
            )
    else:
        if group_id is not None and group_id != "":
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message="Hóa đơn cá nhân hoặc trực tiếp không được gắn group_id.",
            )
        member_ids = set()

    resolved_list: list[list[str]] = []
    all_user_ids: set[str] = {owner_id}

    for raw_bids in items_beneficiaries:
        bids = [normalize_beneficiary_id(b) for b in raw_bids]
        if len(set(bids)) != len(bids):
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Danh sách người hưởng trong một dòng bị trùng lặp.",
            )

        if scope == "PERSONAL":
            if any(b != owner_id for b in bids):
                raise AppError(
                    status_code=422,
                    code="INVALID_BENEFICIARY_SCOPE",
                    message="Hóa đơn cá nhân chỉ được gán cho chính chủ hóa đơn.",
                )
            resolved = [owner_id]
        elif scope == "GROUP":
            if not all(b in member_ids for b in bids):
                raise AppError(
                    status_code=422,
                    code="INVALID_BENEFICIARY_SCOPE",
                    message="Người hưởng phải là thành viên của nhóm.",
                )
            if for_confirmation and not bids:
                raise AppError(
                    status_code=422,
                    code="VALIDATION_ERROR",
                    message="Mỗi dòng hàng phải có ít nhất một người hưởng khi xác nhận.",
                )
            resolved = sorted(bids)
        else:  # DIRECT
            if for_confirmation and not bids:
                raise AppError(
                    status_code=422,
                    code="VALIDATION_ERROR",
                    message="Mỗi dòng hàng phải có ít nhất một người hưởng khi xác nhận.",
                )
            resolved = sorted(bids)

        all_user_ids.update(resolved)
        resolved_list.append(resolved)

    if all_user_ids:
        existing_ids = set(
            db.scalars(select(User.id).where(User.id.in_(all_user_ids))).all()
        )
        missing = all_user_ids - existing_ids
        if missing:
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message=f"Không tìm thấy người dùng: {', '.join(sorted(missing))}",
            )

    return all_user_ids, resolved_list


def _compute_payment_status(
    bill_status: str, obligations: list[ObligationLedger], active_batch_id: str | None
) -> str:
    if bill_status != "CONFIRMED" or not obligations:
        return "NOT_APPLICABLE"
    if all(ob.status == "SETTLED" or ob.remaining_amount_vnd == 0 for ob in obligations):
        return "PAID"
    if active_batch_id is not None or any(
        ob.paid_settled_vnd > 0
        or ob.netted_settled_vnd > 0
        or ob.reserved_amount_vnd > 0
        or ob.status == "RESERVED"
        for ob in obligations
    ):
        return "IN_PROGRESS"
    return "UNPAID"


def _build_bill_detail(db: Session, bill: Bill) -> dict:
    """Serialize Bill ORM + items + allocations + participant_summaries + obligations."""
    group_name: str | None = None
    if bill.group_id:
        group = db.get(Group, bill.group_id)
        group_name = group.name if group else None

    items = list(
        db.scalars(
            select(BillItem)
            .where(BillItem.bill_id == bill.id)
            .order_by(BillItem.sort_order.asc())
        ).all()
    )
    item_ids = [it.id for it in items]

    allocs_by_item: dict[str, list[ItemAllocation]] = defaultdict(list)
    user_ids: set[str] = {bill.owner_id, bill.payer_id}

    if item_ids:
        all_allocs = db.scalars(
            select(ItemAllocation)
            .where(ItemAllocation.bill_item_id.in_(item_ids))
            .order_by(ItemAllocation.beneficiary_id.asc())
        ).all()
        for al in all_allocs:
            allocs_by_item[al.bill_item_id].append(al)
            user_ids.add(al.beneficiary_id)

    obligations = list(
        db.scalars(
            select(ObligationLedger)
            .where(ObligationLedger.bill_id == bill.id)
            .order_by(ObligationLedger.debtor_id.asc())
        ).all()
    )
    for ob in obligations:
        user_ids.add(ob.debtor_id)
        user_ids.add(ob.creditor_id)

    users_map: dict[str, User] = {}
    if user_ids:
        for u in db.scalars(select(User).where(User.id.in_(user_ids))).all():
            users_map[u.id] = u

    active_batch_id: str | None = None
    if obligations:
        ob_ids = [ob.id for ob in obligations]
        active_src = db.scalar(
            select(SettlementBatchSource)
            .where(
                SettlementBatchSource.obligation_id.in_(ob_ids),
                SettlementBatchSource.source_status == "ACTIVE",
            )
            .limit(1)
        )
        if active_src is not None:
            active_batch_id = active_src.batch_id

    payment_status = _compute_payment_status(bill.status, obligations, active_batch_id)

    consumed_by_user: dict[str, int] = defaultdict(int)
    item_dtos: list[BillItemOut] = []
    for it in items:
        item_allocs = allocs_by_item.get(it.id, [])
        share_dtos: list[BillItemShareOut] = []
        for al in item_allocs:
            consumed_by_user[al.beneficiary_id] += al.share_amount_vnd
            u = users_map.get(al.beneficiary_id)
            share_dtos.append(
                BillItemShareOut(
                    beneficiary_id=al.beneficiary_id,
                    display_name=u.display_name if u else al.beneficiary_id,
                    share_amount_vnd=al.share_amount_vnd,
                    split_weight=al.split_weight,
                )
            )
        item_dtos.append(
            BillItemOut(
                id=it.id,
                name=it.name,
                unit=it.unit,
                unit_price_vnd=it.unit_price_vnd,
                quantity=_format_quantity(it.quantity),
                line_total_vnd=it.line_total_vnd,
                category_code=it.category_code,
                split_mode=it.split_mode,
                allocations=share_dtos,
            )
        )

    participant_dtos: list[ParticipantSummaryOut] = []
    subtotal_vnd = (
        bill.subtotal_vnd
        if bill.subtotal_vnd is not None
        else sum(it.line_total_vnd for it in items)
    )
    adjusted_consumed: dict[str, int] = dict(consumed_by_user)
    if consumed_by_user and (bill.discount_vnd > 0 or bill.extra_fee_vnd > 0):
        try:
            adjusted_consumed = allocate_bill_adjustments(
                consumed_by_user,
                discount_vnd=bill.discount_vnd,
                extra_fee_vnd=bill.extra_fee_vnd,
            )
        except AppError:
            adjusted_consumed = dict(consumed_by_user)

    for uid in sorted(user_ids):
        u = users_map.get(uid)
        consumed = adjusted_consumed.get(uid, 0)
        paid_advance = bill.total_amount_vnd if uid == bill.payer_id else 0
        participant_dtos.append(
            ParticipantSummaryOut(
                user_id=uid,
                display_name=u.display_name if u else uid,
                consumed_vnd=consumed,
                paid_advance_vnd=paid_advance,
                net_obligation_vnd=paid_advance - consumed,
            )
        )

    obligation_dtos = [
        ObligationOut(
            id=ob.id,
            bill_id=ob.bill_id,
            debtor_id=ob.debtor_id,
            creditor_id=ob.creditor_id,
            original_amount_vnd=ob.original_amount_vnd,
            paid_settled_vnd=ob.paid_settled_vnd,
            netted_settled_vnd=ob.netted_settled_vnd,
            remaining_amount_vnd=ob.remaining_amount_vnd,
            status=ob.status,
            version=ob.version,
        )
        for ob in obligations
    ]

    return BillDetailOut(
        id=bill.id,
        owner_id=bill.owner_id,
        payer_id=bill.payer_id,
        scope=bill.scope,
        group_id=bill.group_id,
        group_name=group_name,
        title=bill.title,
        merchant_name=bill.merchant_name,
        purchase_date=bill.purchase_date.isoformat(),
        subtotal_vnd=subtotal_vnd,
        discount_vnd=bill.discount_vnd,
        extra_fee_vnd=bill.extra_fee_vnd,
        total_amount_vnd=bill.total_amount_vnd,
        currency_code=bill.currency_code,
        exchange_rate_to_vnd=bill.exchange_rate_to_vnd,
        status=bill.status,
        claim_status=bill.claim_status,
        payment_status=payment_status,
        cancel_reason=bill.cancel_reason,
        cancelled_by=bill.cancelled_by,
        cancelled_at=to_utc_iso(bill.cancelled_at),
        active_settlement_batch_id=active_batch_id,
        version=bill.version,
        content_version=bill.content_version,
        created_at=to_utc_iso(bill.created_at) or "",
        confirmed_at=to_utc_iso(bill.confirmed_at),
        items=item_dtos,
        participant_summaries=participant_dtos,
        obligations=obligation_dtos,
    ).model_dump()


def _get_bill_or_404(db: Session, bill_id: str, lock: bool = False) -> Bill:
    stmt = select(Bill).where(Bill.id == bill_id)
    if lock:
        stmt = stmt.with_for_update()
    bill = db.scalar(stmt)
    if bill is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy hóa đơn.",
        )
    return bill


def _assert_owner(bill: Bill, user_id: str) -> None:
    if bill.owner_id != user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền thực hiện thao tác này.",
        )


def _assert_version(bill: Bill, expected_version: int) -> None:
    if bill.version != expected_version:
        raise AppError(
            status_code=409,
            code="VERSION_CONFLICT",
            message="Hóa đơn đã được cập nhật bởi thao tác khác. Vui lòng tải lại.",
            details={
                "resource_type": "BILL",
                "resource_id": bill.id,
                "current_version": bill.version,
                "expected_version": expected_version,
            },
        )


def _save_items_and_allocations(
    db: Session,
    *,
    bill_id: str,
    scope: str,
    items_input: list,
    resolved_beneficiaries: list[list[str]],
) -> int:
    """Persist BillItem & ItemAllocation rows and return total_amount_vnd."""
    total_bill_vnd = 0
    for idx, (item_in, bids) in enumerate(zip(items_input, resolved_beneficiaries)):
        qty_dec, scaled_qty = parse_exact_quantity(item_in.quantity)
        line_total = compute_line_total_vnd(item_in.unit_price_vnd, scaled_qty)
        total_bill_vnd += line_total
        if total_bill_vnd > 9_223_372_036_854_775_807:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Tổng tiền hóa đơn vượt quá giới hạn int64.",
            )

        effective_mode = "EQUAL" if scope == "PERSONAL" else item_in.split_mode
        norm_weights = (
            {normalize_beneficiary_id(k): v for k, v in item_in.beneficiary_weights.items()}
            if effective_mode != "EQUAL"
            else {}
        )

        item_id = uuid7_str()
        db.add(
            BillItem(
                id=item_id,
                bill_id=bill_id,
                sort_order=idx,
                name=item_in.name,
                normalized_name=normalize_text(item_in.name),
                unit=item_in.unit,
                unit_price_vnd=item_in.unit_price_vnd,
                quantity=qty_dec,
                line_total_vnd=line_total,
                category_code=item_in.category_code,
                split_mode=effective_mode,
            )
        )
        db.flush()

        shares = split_amount_vnd(
            line_total,
            bids,
            split_mode=effective_mode,
            beneficiary_weights=norm_weights,
        )
        for bid, share_vnd in shares.items():
            db.add(
                ItemAllocation(
                    id=uuid7_str(),
                    bill_item_id=item_id,
                    beneficiary_id=bid,
                    share_amount_vnd=share_vnd,
                    split_weight=norm_weights.get(bid) if effective_mode != "EQUAL" else None,
                )
            )
    return total_bill_vnd


# ---------------------------------------------------------------------------
# Public service operations
# ---------------------------------------------------------------------------


def list_bills(
    db: Session,
    *,
    current_user_id: str,
    view: str = "VAULT",
    from_date: date | None = None,
    to_date: date | None = None,
    scope: str | None = None,
    group_id: str | None = None,
    participant_id: str | None = None,
    payment_status: str | None = None,
    limit: int = 50,
    offset: int = 0,
) -> list[dict]:
    if from_date is not None and to_date is not None and from_date > to_date:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Khoảng ngày lọc không hợp lệ (from_date > to_date).",
        )

    stmt = select(Bill).order_by(Bill.purchase_date.desc(), Bill.created_at.desc())

    if view.upper() == "TRASH":
        stmt = stmt.where(Bill.status == "TRASHED", Bill.owner_id == current_user_id)
    else:
        stmt = stmt.where(
            Bill.status != "TRASHED",
            visible_bills_clause(current_user_id),
        )

    if from_date is not None:
        stmt = stmt.where(Bill.purchase_date >= from_date)
    if to_date is not None:
        stmt = stmt.where(Bill.purchase_date <= to_date)
    if scope:
        stmt = stmt.where(Bill.scope == scope.upper())
    if group_id:
        stmt = stmt.where(Bill.group_id == group_id)

    candidates = list(db.scalars(stmt).all())

    results: list[dict] = []
    for bill in candidates:
        if not can_view_bill(db, bill, current_user_id):
            continue
        detail = _build_bill_detail(db, bill)
        if participant_id:
            beneficiary_ids = {
                al["beneficiary_id"]
                for it in detail["items"]
                for al in it["allocations"]
            }
            if participant_id not in beneficiary_ids:
                continue
        if payment_status:
            target_ps = payment_status.upper()
            if target_ps == "PAID":
                if not (
                    detail["status"] == "CONFIRMED"
                    and detail["payment_status"] in ("PAID", "NOT_APPLICABLE")
                ):
                    continue
            elif detail["payment_status"] != target_ps:
                continue
        results.append(detail)

    return results[offset : offset + limit]


def get_bill_detail(db: Session, *, bill_id: str, current_user_id: str) -> dict:
    bill = _get_bill_or_404(db, bill_id)
    if not can_view_bill(db, bill, current_user_id):
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy hóa đơn.",
        )
    return _build_bill_detail(db, bill)


def create_draft(
    db: Session,
    *,
    current_user_id: str,
    body: CreateBillRequest,
) -> dict:
    _, resolved_bids = _validate_scope_and_members(
        db,
        owner_id=current_user_id,
        scope=body.scope,
        group_id=body.group_id,
        items_beneficiaries=[it.beneficiary_ids for it in body.items],
        for_confirmation=False,
    )
    effective_payer_id = body.payer_id or current_user_id
    group_member_ids = (
        set(
            db.scalars(
                select(GroupMember.user_id).where(GroupMember.group_id == body.group_id)
            ).all()
        )
        if body.scope == "GROUP" and body.group_id
        else set()
    )
    beneficiary_ids = {bid for bids in resolved_bids for bid in bids}
    _validate_payer_id(
        db,
        owner_id=current_user_id,
        payer_id=effective_payer_id,
        scope=body.scope,
        group_member_ids=group_member_ids,
        beneficiary_ids=beneficiary_ids,
        for_confirmation=False,
    )

    now = utc_now()
    bill_id = uuid7_str()
    bill = Bill(
        id=bill_id,
        owner_id=current_user_id,
        payer_id=effective_payer_id,
        scope=body.scope,
        group_id=body.group_id if body.scope == "GROUP" else None,
        title=body.title,
        merchant_name=body.merchant_name,
        purchase_date=body.purchase_date,
        subtotal_vnd=0,
        discount_vnd=body.discount_vnd,
        extra_fee_vnd=body.extra_fee_vnd,
        total_amount_vnd=0,
        currency_code=body.currency_code,
        exchange_rate_to_vnd=body.exchange_rate_to_vnd,
        status="DRAFT",
        claim_status="NONE",
        version=1,
        content_version=1,
        created_at=now,
        updated_at=now,
    )
    db.add(bill)
    db.flush()

    subtotal_vnd = _save_items_and_allocations(
        db,
        bill_id=bill_id,
        scope=body.scope,
        items_input=body.items,
        resolved_beneficiaries=resolved_bids,
    )
    net_total_vnd = _compute_net_total_vnd(
        subtotal_vnd, body.discount_vnd, body.extra_fee_vnd
    )
    bill.subtotal_vnd = subtotal_vnd
    bill.total_amount_vnd = net_total_vnd
    db.flush()

    return _build_bill_detail(db, bill)


def _close_open_claims_and_supersede_pending(
    db: Session, bill: Bill, now: datetime
) -> None:
    """Close any OPEN claim_request and supersede PENDING claim_submissions atomically."""
    open_reqs = list(
        db.scalars(
            select(ClaimRequest).where(
                ClaimRequest.bill_id == bill.id,
                ClaimRequest.status == "OPEN",
            )
        ).all()
    )
    for cr in open_reqs:
        cr.status = "CLOSED"
        cr.closed_at = now

    pending_subs = list(
        db.scalars(
            select(ClaimSubmission).where(
                ClaimSubmission.bill_id == bill.id,
                ClaimSubmission.status == "PENDING",
            )
        ).all()
    )
    for sub in pending_subs:
        sub.status = "SUPERSEDED"

    if bill.claim_status == "COLLECTING":
        bill.claim_status = "CLOSED"


def update_draft(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    body: UpdateBillRequest,
) -> dict:
    bill = _get_bill_or_404(db, bill_id, lock=True)
    _assert_owner(bill, current_user_id)
    _assert_version(bill, body.expected_version)

    if bill.status != "DRAFT":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể chỉnh sửa hóa đơn ở trạng thái nháp (DRAFT).",
        )

    _, resolved_bids = _validate_scope_and_members(
        db,
        owner_id=current_user_id,
        scope=body.scope,
        group_id=body.group_id,
        items_beneficiaries=[it.beneficiary_ids for it in body.items],
        for_confirmation=False,
    )
    group_member_ids = (
        set(
            db.scalars(
                select(GroupMember.user_id).where(GroupMember.group_id == body.group_id)
            ).all()
        )
        if body.scope == "GROUP" and body.group_id
        else set()
    )
    beneficiary_ids = {bid for bids in resolved_bids for bid in bids}
    if body.payer_id is not None:
        effective_payer_id = body.payer_id
    elif body.scope == "PERSONAL":
        effective_payer_id = current_user_id
    elif body.scope == "GROUP":
        effective_payer_id = (
            bill.payer_id if bill.payer_id in group_member_ids else current_user_id
        )
    else:  # DIRECT
        effective_payer_id = (
            bill.payer_id
            if (not beneficiary_ids or bill.payer_id in (beneficiary_ids | {current_user_id}))
            else current_user_id
        )
    _validate_payer_id(
        db,
        owner_id=current_user_id,
        payer_id=effective_payer_id,
        scope=body.scope,
        group_member_ids=group_member_ids,
        beneficiary_ids=beneficiary_ids,
        for_confirmation=False,
    )

    new_group_id = body.group_id if body.scope == "GROUP" else None
    existing_items = list(
        db.scalars(
            select(BillItem)
            .where(BillItem.bill_id == bill.id)
            .order_by(BillItem.sort_order.asc())
        ).all()
    )

    parsed_incoming: list[tuple[Decimal, int, int]] = []
    for item_in in body.items:
        qty_dec, scaled_qty = parse_exact_quantity(item_in.quantity)
        line_total = compute_line_total_vnd(item_in.unit_price_vnd, scaled_qty)
        parsed_incoming.append((qty_dec, scaled_qty, line_total))

    existing_sig = [
        (it.name, it.unit, it.unit_price_vnd, _format_quantity(it.quantity))
        for it in existing_items
    ]
    incoming_sig = [
        (
            it_in.name,
            it_in.unit,
            it_in.unit_price_vnd,
            _format_quantity(parsed_incoming[i][0]),
        )
        for i, it_in in enumerate(body.items)
    ]

    # HD03 §3: Only bump content_version and supersede claims when scope, group_id, or item pricing/lines change
    content_changed = (
        bill.scope != body.scope
        or bill.group_id != new_group_id
        or existing_sig != incoming_sig
    )

    now = utc_now()
    existing_item_ids = [it.id for it in existing_items]

    if content_changed:
        _close_open_claims_and_supersede_pending(db, bill, now)
        if existing_item_ids:
            db.execute(
                delete(ItemAllocation).where(
                    ItemAllocation.bill_item_id.in_(existing_item_ids)
                )
            )
            db.execute(delete(BillItem).where(BillItem.bill_id == bill.id))
            db.flush()
        total_vnd = _save_items_and_allocations(
            db,
            bill_id=bill.id,
            scope=body.scope,
            items_input=body.items,
            resolved_beneficiaries=resolved_bids,
        )
        bill.content_version += 1
    else:
        # Preserve BillItem IDs so open claim_submissions selected_item_ids stay valid!
        if existing_item_ids:
            db.execute(
                delete(ItemAllocation).where(
                    ItemAllocation.bill_item_id.in_(existing_item_ids)
                )
            )
            db.flush()
        total_vnd = 0
        for idx, (existing_it, item_in, bids) in enumerate(
            zip(existing_items, body.items, resolved_bids)
        ):
            _, _, line_total = parsed_incoming[idx]
            total_vnd += line_total
            effective_mode = "EQUAL" if body.scope == "PERSONAL" else item_in.split_mode
            norm_weights = (
                {normalize_beneficiary_id(k): v for k, v in item_in.beneficiary_weights.items()}
                if effective_mode != "EQUAL"
                else {}
            )
            existing_it.category_code = item_in.category_code
            existing_it.normalized_name = normalize_text(item_in.name)
            existing_it.split_mode = effective_mode
            shares = split_amount_vnd(
                line_total,
                bids,
                split_mode=effective_mode,
                beneficiary_weights=norm_weights,
            )
            for bid, share_vnd in shares.items():
                db.add(
                    ItemAllocation(
                        id=uuid7_str(),
                        bill_item_id=existing_it.id,
                        beneficiary_id=bid,
                        share_amount_vnd=share_vnd,
                        split_weight=norm_weights.get(bid) if effective_mode != "EQUAL" else None,
                    )
                )

    net_total_vnd = _compute_net_total_vnd(
        total_vnd, body.discount_vnd, body.extra_fee_vnd
    )
    bill.scope = body.scope
    bill.payer_id = effective_payer_id
    bill.group_id = new_group_id
    bill.title = body.title
    bill.merchant_name = body.merchant_name
    bill.purchase_date = body.purchase_date
    bill.currency_code = body.currency_code
    bill.exchange_rate_to_vnd = body.exchange_rate_to_vnd
    bill.subtotal_vnd = total_vnd
    bill.discount_vnd = body.discount_vnd
    bill.extra_fee_vnd = body.extra_fee_vnd
    bill.total_amount_vnd = net_total_vnd
    bill.version += 1
    bill.updated_at = now
    db.flush()

    return _build_bill_detail(db, bill)


def confirm_bill(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    bill = _get_bill_or_404(db, bill_id, lock=True)
    _assert_owner(bill, current_user_id)
    _assert_version(bill, expected_version)

    if bill.status != "DRAFT":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể xác nhận hóa đơn ở trạng thái nháp (DRAFT).",
        )

    has_open_claim = db.scalar(
        select(ClaimRequest.id).where(
            ClaimRequest.bill_id == bill.id, ClaimRequest.status == "OPEN"
        )
    )
    has_pending_sub = db.scalar(
        select(ClaimSubmission.id).where(
            ClaimSubmission.bill_id == bill.id, ClaimSubmission.status == "PENDING"
        )
    )
    if has_open_claim is not None or has_pending_sub is not None:
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Vui lòng đóng yêu cầu khai phần và duyệt hết các đề nghị đang chờ trước khi xác nhận.",
        )

    items = list(
        db.scalars(
            select(BillItem)
            .where(BillItem.bill_id == bill.id)
            .order_by(BillItem.sort_order.asc())
        ).all()
    )
    if not items:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Hóa đơn phải có ít nhất một dòng hàng trước khi xác nhận.",
        )

    item_ids = [it.id for it in items]
    allocs = list(
        db.scalars(
            select(ItemAllocation).where(ItemAllocation.bill_item_id.in_(item_ids))
        ).all()
    )

    allocs_by_item: dict[str, list[ItemAllocation]] = defaultdict(list)
    for al in allocs:
        allocs_by_item[al.bill_item_id].append(al)

    for it in items:
        item_allocs = allocs_by_item.get(it.id, [])
        if not item_allocs:
            if bill.scope == "PERSONAL":
                new_al = ItemAllocation(
                    id=uuid7_str(),
                    bill_item_id=it.id,
                    beneficiary_id=bill.owner_id,
                    share_amount_vnd=it.line_total_vnd,
                )
                db.add(new_al)
                allocs_by_item[it.id].append(new_al)
            else:
                raise AppError(
                    status_code=422,
                    code="VALIDATION_ERROR",
                    message=f"Dòng '{it.name}' chưa có người hưởng.",
                )
        elif bill.scope == "PERSONAL" and (
            len(item_allocs) != 1 or item_allocs[0].beneficiary_id != bill.owner_id
        ):
            raise AppError(
                status_code=422,
                code="INVALID_BENEFICIARY_SCOPE",
                message="Hóa đơn cá nhân chỉ được có chính chủ hóa đơn làm người hưởng.",
            )

    active_member_ids: set[str] = set()
    if bill.scope == "GROUP" and bill.group_id:
        active_member_ids = set(
            db.scalars(
                select(GroupMember.user_id).where(
                    GroupMember.group_id == bill.group_id
                )
            ).all()
        )
        for it in items:
            for al in allocs_by_item.get(it.id, []):
                if al.beneficiary_id not in active_member_ids:
                    raise AppError(
                        status_code=409,
                        code="INVALID_BENEFICIARY_SCOPE",
                        message="Có người hưởng không còn là thành viên của nhóm. Vui lòng cập nhật lại hóa đơn.",
                    )

    all_beneficiaries = {
        al.beneficiary_id
        for it in items
        for al in allocs_by_item.get(it.id, [])
    }
    _validate_payer_id(
        db,
        owner_id=bill.owner_id,
        payer_id=bill.payer_id,
        scope=bill.scope,
        group_member_ids=active_member_ids,
        beneficiary_ids=all_beneficiaries,
        for_confirmation=True,
    )

    subtotal_vnd = sum(it.line_total_vnd for it in items)
    net_total_vnd = _compute_net_total_vnd(
        subtotal_vnd, bill.discount_vnd, bill.extra_fee_vnd
    )

    consumed_by_user: dict[str, int] = defaultdict(int)
    for it in items:
        for al in allocs_by_item[it.id]:
            consumed_by_user[al.beneficiary_id] += al.share_amount_vnd

    adjusted_consumed = allocate_bill_adjustments(
        consumed_by_user,
        discount_vnd=bill.discount_vnd,
        extra_fee_vnd=bill.extra_fee_vnd,
    )

    now = utc_now()
    for debtor_id in sorted(adjusted_consumed.keys()):
        if debtor_id == bill.payer_id:
            continue
        amt = adjusted_consumed[debtor_id]
        if amt <= 0:
            continue
        db.add(
            ObligationLedger(
                id=uuid7_str(),
                bill_id=bill.id,
                debtor_id=debtor_id,
                creditor_id=bill.payer_id,
                original_amount_vnd=amt,
                paid_settled_vnd=0,
                netted_settled_vnd=0,
                remaining_amount_vnd=amt,
                status="OPEN",
                version=1,
                created_at=now,
                updated_at=now,
            )
        )

    bill.subtotal_vnd = subtotal_vnd
    bill.total_amount_vnd = net_total_vnd
    bill.status = "CONFIRMED"
    bill.confirmed_at = now
    bill.updated_at = now
    bill.version += 1
    db.flush()

    return _build_bill_detail(db, bill)


def trash_draft(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    bill = _get_bill_or_404(db, bill_id, lock=True)
    _assert_owner(bill, current_user_id)
    _assert_version(bill, expected_version)

    if bill.status != "DRAFT":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể bỏ vào thùng rác hóa đơn ở trạng thái nháp (DRAFT).",
        )

    now = utc_now()
    _close_open_claims_and_supersede_pending(db, bill, now)
    bill.status = "TRASHED"
    bill.trashed_at = now
    bill.updated_at = now
    bill.version += 1
    db.flush()

    return _build_bill_detail(db, bill)


def restore_draft(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int,
) -> dict:
    bill = _get_bill_or_404(db, bill_id, lock=True)
    _assert_owner(bill, current_user_id)
    _assert_version(bill, expected_version)

    if bill.status != "TRASHED":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể khôi phục hóa đơn đang ở trong thùng rác (TRASHED).",
        )

    now = utc_now()
    bill.status = "DRAFT"
    bill.trashed_at = None
    bill.updated_at = now
    bill.version += 1
    db.flush()

    return _build_bill_detail(db, bill)


def _evaluate_cancel_state(
    db: Session, bill: Bill, obligations: list[ObligationLedger]
) -> tuple[bool, str | None, str | None, str | None]:
    """Check whether bill obligations are free of settlement locks/payments per HD03 §4.6.

    Strict priority order:
      (1) 2c: Confirmed cash receipt exists -> BILL_HAS_CONFIRMED_RECEIPT
      (2) 2b: Transfer in PENDING_CONFIRMATION or DISPUTED -> BILL_HAS_PENDING_TRANSFER
      (3) 2a: Ever part of an issued settlement batch (including COMPLETED_BY_NETTING) -> BILL_LOCKED_IN_SETTLEMENT
    """
    if bill.status != "CONFIRMED":
        return False, "INVALID_STATE_TRANSITION", None, None

    if not obligations:
        return True, None, None, None

    ob_ids = [ob.id for ob in obligations]

    # (1) 2c: Actual confirmed payment receipt on any transfer covering this bill's obligations
    confirmed_transfer = db.scalar(
        select(TransferItem)
        .join(PaymentReceipt, PaymentReceipt.transfer_id == TransferItem.id)
        .join(
            TransferSourceAllocation,
            TransferSourceAllocation.transfer_id == TransferItem.id,
        )
        .where(TransferSourceAllocation.obligation_id.in_(ob_ids))
        .limit(1)
    )
    if confirmed_transfer is not None:
        return (
            False,
            "BILL_HAS_CONFIRMED_RECEIPT",
            confirmed_transfer.batch_id,
            confirmed_transfer.id,
        )

    for ob in obligations:
        if ob.paid_settled_vnd > 0:
            alloc = db.scalar(
                select(TransferSourceAllocation)
                .where(TransferSourceAllocation.obligation_id == ob.id)
                .limit(1)
            )
            tr = db.get(TransferItem, alloc.transfer_id) if alloc else None
            return (
                False,
                "BILL_HAS_CONFIRMED_RECEIPT",
                tr.batch_id if tr else None,
                alloc.transfer_id if alloc else None,
            )

    # (2) 2b: Pending / disputed transfer covering this bill's obligations (or in its active batch)
    pending_transfer = db.scalar(
        select(TransferItem)
        .join(
            TransferSourceAllocation,
            TransferSourceAllocation.transfer_id == TransferItem.id,
        )
        .where(
            TransferSourceAllocation.obligation_id.in_(ob_ids),
            TransferItem.status.in_(["PENDING_CONFIRMATION", "DISPUTED"]),
        )
        .limit(1)
    )
    if pending_transfer is not None:
        return (
            False,
            "BILL_HAS_PENDING_TRANSFER",
            pending_transfer.batch_id,
            pending_transfer.id,
        )

    # (3) 2a: Any SettlementBatchSource record (ACTIVE or SETTLED, including COMPLETED_BY_NETTING)
    batch_src = db.scalar(
        select(SettlementBatchSource)
        .where(SettlementBatchSource.obligation_id.in_(ob_ids))
        .order_by(SettlementBatchSource.created_at.desc())
        .limit(1)
    )
    if batch_src is not None:
        return False, "BILL_LOCKED_IN_SETTLEMENT", batch_src.batch_id, None

    for ob in obligations:
        if (
            ob.status in ("RESERVED", "SETTLED")
            or ob.netted_settled_vnd > 0
            or ob.reserved_amount_vnd > 0
        ):
            return False, "BILL_LOCKED_IN_SETTLEMENT", None, None

    return True, None, None, None


def get_cancel_preview(db: Session, *, bill_id: str, current_user_id: str) -> dict:
    bill = _get_bill_or_404(db, bill_id)
    _assert_owner(bill, current_user_id)

    if bill.status != "CONFIRMED":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể xem trước hủy cho hóa đơn ở trạng thái CONFIRMED.",
        )

    obligations = list(
        db.scalars(
            select(ObligationLedger)
            .where(ObligationLedger.bill_id == bill.id)
            .order_by(ObligationLedger.debtor_id.asc())
        ).all()
    )

    can_cancel, block_code, blocking_batch_id, blocking_transfer_id = _evaluate_cancel_state(
        db, bill, obligations
    )

    alloc_rows = db.execute(
        select(ItemAllocation.beneficiary_id, ItemAllocation.share_amount_vnd)
        .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
        .where(BillItem.bill_id == bill.id)
    ).all()
    consumed_by_user: dict[str, int] = defaultdict(int)
    for bid_uid, share_vnd in alloc_rows:
        consumed_by_user[bid_uid] += share_vnd
    if consumed_by_user and (bill.discount_vnd > 0 or bill.extra_fee_vnd > 0):
        owner_reduction = allocate_bill_adjustments(
            dict(consumed_by_user),
            discount_vnd=bill.discount_vnd,
            extra_fee_vnd=bill.extra_fee_vnd,
        ).get(bill.owner_id, 0)
    else:
        owner_reduction = consumed_by_user.get(bill.owner_id, 0)

    debtor_ids = [ob.debtor_id for ob in obligations]
    users_map: dict[str, User] = {}
    if debtor_ids:
        for u in db.scalars(select(User).where(User.id.in_(debtor_ids))).all():
            users_map[u.id] = u

    voided = [
        VoidedObligationOut(
            debtor_id=ob.debtor_id,
            display_name=users_map[ob.debtor_id].display_name
            if ob.debtor_id in users_map
            else ob.debtor_id,
            before_vnd=ob.remaining_amount_vnd,
            after_vnd=0,
        )
        for ob in obligations
    ]

    return CancelPreviewOut(
        bill_id=bill.id,
        version=bill.version,
        can_cancel=can_cancel,
        block_code=block_code,
        blocking_batch_id=blocking_batch_id,
        blocking_transfer_id=blocking_transfer_id,
        owner_stats_reduction_vnd=owner_reduction,
        voided_obligations=voided,
    ).model_dump()


def cancel_bill(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int,
    reason: str,
) -> dict:
    bill = _get_bill_or_404(db, bill_id, lock=True)
    _assert_owner(bill, current_user_id)
    _assert_version(bill, expected_version)

    if bill.status != "CONFIRMED":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể hủy hóa đơn đã xác nhận (CONFIRMED).",
        )

    obligations = list(
        db.scalars(
            select(ObligationLedger)
            .where(ObligationLedger.bill_id == bill.id)
            .order_by(ObligationLedger.id.asc())
            .with_for_update()
        ).all()
    )

    can_cancel, block_code, blocking_batch_id, blocking_transfer_id = _evaluate_cancel_state(
        db, bill, obligations
    )
    if not can_cancel:
        raise AppError(
            status_code=409,
            code=block_code or "BILL_LOCKED_IN_SETTLEMENT",
            message="Không thể hủy hóa đơn vì có nghĩa vụ nợ đang trong đợt thanh toán hoặc đã đối trừ.",
            details={
                "blocking_batch_id": blocking_batch_id,
                "blocking_transfer_id": blocking_transfer_id,
            },
        )

    now = utc_now()
    for ob in obligations:
        ob.status = "VOIDED"
        ob.version += 1
        ob.updated_at = now

    bill.status = "CANCELLED"
    bill.cancel_reason = reason
    bill.cancelled_by = current_user_id
    bill.cancelled_at = now
    bill.updated_at = now
    bill.version += 1
    db.flush()

    return _build_bill_detail(db, bill)
