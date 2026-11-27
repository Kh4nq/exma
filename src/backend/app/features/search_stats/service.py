"""Search, price history & monthly stats service (BE6)."""

from __future__ import annotations

import calendar
import re
from collections import defaultdict
from datetime import date
from decimal import Decimal

from sqlalchemy import exists, or_, select
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.features.bills.splitter import normalize_text
from app.features.search_stats.schemas import (
    ItemSearchHitOut,
    MonthlyStatsOut,
    PriceHistoryEntryOut,
    PriceHistoryOut,
    PriceHistoryUnitGroupOut,
)
from app.models import Bill, BillItem, GroupMember, ItemAllocation

_MONTH_RE = re.compile(r"^\d{4}-(0[1-9]|1[0-2])$")


def _format_quantity(qty: Decimal) -> str:
    s = format(qty, "f")
    if "." in s:
        s = s.rstrip("0").rstrip(".")
    return s


def _trigram_similarity(a: str, b: str) -> float:
    """Deterministic character trigram Jaccard similarity (0.0..1.0)."""
    if not a or not b:
        return 0.0
    if a == b:
        return 1.0
    pa = f"  {a} "
    pb = f"  {b} "
    ta = {pa[i : i + 3] for i in range(len(pa) - 2)}
    tb = {pb[i : i + 3] for i in range(len(pb) - 2)}
    union = ta | tb
    if not union:
        return 0.0
    return round(len(ta & tb) / len(union), 6)


def _visible_confirmed_bills_clause(current_user_id: str):
    """SQLAlchemy filter enforcing user permission & CONFIRMED-only bills."""
    is_group_member = exists().where(
        GroupMember.group_id == Bill.group_id,
        GroupMember.user_id == current_user_id,
    )
    is_beneficiary = exists().where(
        BillItem.bill_id == Bill.id,
        ItemAllocation.bill_item_id == BillItem.id,
        ItemAllocation.beneficiary_id == current_user_id,
    )
    return (Bill.status == "CONFIRMED") & or_(
        Bill.owner_id == current_user_id,
        Bill.payer_id == current_user_id,
        is_group_member,
        is_beneficiary,
    )


def search_items(
    db: Session,
    *,
    current_user_id: str,
    q: str | None = None,
    from_date: date | None = None,
    to_date: date | None = None,
    merchant: str | None = None,
    category_code: str | None = None,
    min_unit_price_vnd: int | None = None,
    max_unit_price_vnd: int | None = None,
    limit: int = 20,
    offset: int = 0,
) -> list[dict]:
    stmt = (
        select(BillItem, Bill)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(_visible_confirmed_bills_clause(current_user_id))
    )

    if from_date is not None:
        stmt = stmt.where(Bill.purchase_date >= from_date)
    if to_date is not None:
        stmt = stmt.where(Bill.purchase_date <= to_date)
    if merchant:
        m_norm = merchant.strip().lower()
        stmt = stmt.where(Bill.merchant_name.ilike(f"%{m_norm}%"))
    if category_code:
        stmt = stmt.where(BillItem.category_code == category_code.strip().upper())
    if min_unit_price_vnd is not None:
        stmt = stmt.where(BillItem.unit_price_vnd >= min_unit_price_vnd)
    if max_unit_price_vnd is not None:
        stmt = stmt.where(BillItem.unit_price_vnd <= max_unit_price_vnd)

    rows = db.execute(stmt).all()

    norm_q = normalize_text(q) if q and q.strip() else None
    scored: list[tuple[tuple, ItemSearchHitOut]] = []

    for item, bill in rows:
        if norm_q is None:
            tier = 1
            sim = 1.0
        else:
            if item.normalized_name == norm_q:
                tier = 1
                sim = 1.0
            elif norm_q in item.normalized_name:
                tier = 2
                sim = max(0.75, _trigram_similarity(norm_q, item.normalized_name))
            else:
                sim = _trigram_similarity(norm_q, item.normalized_name)
                if sim < 0.2:
                    continue
                tier = 3

        hit = ItemSearchHitOut(
            bill_item_id=item.id,
            bill_id=bill.id,
            bill_title=bill.title,
            name=item.name,
            normalized_name=item.normalized_name,
            unit=item.unit,
            unit_price_vnd=item.unit_price_vnd,
            quantity=_format_quantity(item.quantity),
            line_total_vnd=item.line_total_vnd,
            category_code=item.category_code,
            merchant_name=bill.merchant_name,
            purchase_date=bill.purchase_date.isoformat(),
            match_tier=tier,
            similarity_score=sim,
        )
        # Deterministic tie-break: match_tier ASC, similarity DESC, purchase_date DESC, id ASC
        sort_key = (tier, -sim, -bill.purchase_date.toordinal(), item.id)
        scored.append((sort_key, hit))

    scored.sort(key=lambda x: x[0])
    return [hit.model_dump() for _, hit in scored[offset : offset + limit]]


def get_price_history(
    db: Session,
    *,
    current_user_id: str,
    normalized_name: str,
    unit: str | None = None,
) -> dict:
    norm_target = normalize_text(normalized_name)
    if not norm_target:
        raise AppError(
            status_code=400,
            code="INVALID_QUERY",
            message="normalized_name không được để trống.",
        )

    stmt = (
        select(BillItem, Bill)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(
            _visible_confirmed_bills_clause(current_user_id),
            BillItem.normalized_name == norm_target,
        )
        .order_by(Bill.purchase_date.desc(), BillItem.id.asc())
    )
    rows = db.execute(stmt).all()

    norm_unit_filter = normalize_text(unit) if unit and unit.strip() else None

    # Group strictly by normalized unit so different units (e.g. kg vs gói) are never merged
    groups_map: dict[str, list[tuple[BillItem, Bill]]] = defaultdict(list)
    display_name = normalized_name

    for item, bill in rows:
        item_unit_norm = normalize_text(item.unit) if item.unit else ""
        if norm_unit_filter is not None and item_unit_norm != norm_unit_filter:
            continue
        groups_map[item_unit_norm].append((item, bill))
        display_name = item.name

    unit_groups: list[PriceHistoryUnitGroupOut] = []
    for unit_key in sorted(groups_map.keys()):
        entries_raw = groups_map[unit_key]
        # Already ordered by purchase_date DESC, bill_item_id ASC
        latest_item, latest_bill = entries_raw[0]
        history = [
            PriceHistoryEntryOut(
                bill_item_id=it.id,
                bill_id=b.id,
                bill_title=b.title,
                purchase_date=b.purchase_date.isoformat(),
                merchant_name=b.merchant_name,
                quantity=_format_quantity(it.quantity),
                unit=it.unit,
                unit_price_vnd=it.unit_price_vnd,
                line_total_vnd=it.line_total_vnd,
            )
            for it, b in entries_raw
        ]
        unit_groups.append(
            PriceHistoryUnitGroupOut(
                unit=latest_item.unit,
                latest_unit_price_vnd=latest_item.unit_price_vnd,
                latest_purchase_date=latest_bill.purchase_date.isoformat(),
                latest_merchant_name=latest_bill.merchant_name,
                occurrences_count=len(history),
                history=history,
            )
        )

    return PriceHistoryOut(
        normalized_name=norm_target,
        display_name=display_name,
        unit_groups=unit_groups,
    ).model_dump()


def get_monthly_stats(
    db: Session,
    *,
    current_user_id: str,
    month: str,
) -> dict:
    if not _MONTH_RE.match(month):
        raise AppError(
            status_code=400,
            code="INVALID_MONTH",
            message="Tham số month phải có định dạng YYYY-MM.",
        )
    year_num, month_num = int(month[:4]), int(month[5:7])
    last_day = calendar.monthrange(year_num, month_num)[1]
    start_date = date(year_num, month_num, 1)
    end_date = date(year_num, month_num, last_day)

    # Total spent = sum of ItemAllocation.share_amount_vnd for current_user on CONFIRMED bills
    # (Excludes DRAFT, TRASHED, and CANCELLED bills)
    spent_shares = db.scalars(
        select(ItemAllocation.share_amount_vnd)
        .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(
            ItemAllocation.beneficiary_id == current_user_id,
            Bill.status == "CONFIRMED",
            Bill.purchase_date >= start_date,
            Bill.purchase_date <= end_date,
        )
    ).all()
    total_spent = sum(spent_shares)

    # Total advanced = sum of Bill.total_amount_vnd where payer_id == current_user on CONFIRMED bills
    advanced_bills = db.scalars(
        select(Bill.total_amount_vnd).where(
            Bill.payer_id == current_user_id,
            Bill.status == "CONFIRMED",
            Bill.purchase_date >= start_date,
            Bill.purchase_date <= end_date,
        )
    ).all()
    total_advanced = sum(advanced_bills)

    return MonthlyStatsOut(
        month=month,
        total_spent_vnd=total_spent,
        total_advanced_vnd=total_advanced,
    ).model_dump()
