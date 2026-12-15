"""Search, price history & monthly stats service per HD07 (BE6)."""

from __future__ import annotations

import calendar
import re
from collections import defaultdict
from datetime import date
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.core.permissions import visible_bills_clause
from app.core.search_ranking import (
    FUZZY_MATCH_THRESHOLD,
    score_search_match,
    trigram_similarity,
)
from app.features.bills.schemas import VALID_CATEGORIES
from app.features.bills.service import allocate_bill_adjustments
from app.features.bills.splitter import normalize_text
from app.features.search_stats.schemas import (
    CategorySpendOut,
    ItemSearchAppliedFiltersOut,
    ItemSearchHitOut,
    ItemSearchResponseOut,
    MonthlyStatsItemOut,
    MonthlyStatsItemsResponseOut,
    MonthlyStatsOut,
    PaginationOut,
    PriceHistoryEntryOut,
    PriceHistoryOut,
    PriceHistoryUnitGroupOut,
    RecentMonthSpendOut,
    SourceBillStatsOut,
)
from app.models import Bill, BillItem, ItemAllocation

_MONTH_RE = re.compile(r"^\d{4}-(0[1-9]|1[0-2])$")
__all__ = ["FUZZY_MATCH_THRESHOLD", "score_search_match", "trigram_similarity"]

CATEGORY_DISPLAY_NAMES: dict[str, str] = {
    "FOOD_DRINK": "Ăn uống",
    "GROCERIES": "Đi chợ",
    "TRANSPORT": "Di chuyển",
    "UTILITIES": "Sinh hoạt",
    "ENTERTAINMENT": "Giải trí",
    "SHOPPING": "Mua sắm",
    "HEALTH": "Sức khỏe",
    "TRAVEL": "Du lịch",
    "UNCATEGORIZED": "Chưa phân loại",
}


def _format_quantity(qty: Decimal) -> str:
    s = format(qty, "f")
    if "." in s:
        s = s.rstrip("0").rstrip(".")
    return s


def _parse_and_validate_month(month: str) -> tuple[int, int, date, date]:
    """Parse YYYY-MM and enforce year >= 1970 (raising 422 VALIDATION_ERROR on invalid)."""
    clean = month.strip()
    if not _MONTH_RE.match(clean):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Tham số month phải có định dạng YYYY-MM.",
        )
    year_num = int(clean[:4])
    month_num = int(clean[5:7])
    if year_num < 1970:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Năm thống kê phải từ 1970 trở đi.",
        )
    last_day = calendar.monthrange(year_num, month_num)[1]
    return year_num, month_num, date(year_num, month_num, 1), date(year_num, month_num, last_day)


def _shift_year_month(year_num: int, month_num: int, delta_months: int) -> tuple[int, int]:
    total = year_num * 12 + (month_num - 1) + delta_months
    y, m0 = divmod(total, 12)
    return y, m0 + 1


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
) -> dict:
    if from_date is not None and to_date is not None and from_date > to_date:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Khoảng ngày tìm kiếm không hợp lệ (from_date > to_date).",
        )
    if (
        min_unit_price_vnd is not None
        and max_unit_price_vnd is not None
        and min_unit_price_vnd > max_unit_price_vnd
    ):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Khoảng đơn giá tìm kiếm không hợp lệ (min_unit_price_vnd > max_unit_price_vnd).",
        )

    clean_category: str | None = None
    if category_code and category_code.strip():
        clean_category = category_code.strip().upper()
        if clean_category not in VALID_CATEGORIES:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message=f"category_code không hợp lệ: {category_code}",
            )

    clean_merchant = merchant.strip() if merchant and merchant.strip() else None
    norm_merchant = normalize_text(clean_merchant) if clean_merchant else None

    stmt = (
        select(BillItem, Bill)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(visible_bills_clause(current_user_id, confirmed_only=True))
    )

    if from_date is not None:
        stmt = stmt.where(Bill.purchase_date >= from_date)
    if to_date is not None:
        stmt = stmt.where(Bill.purchase_date <= to_date)
    if clean_category:
        stmt = stmt.where(BillItem.category_code == clean_category)
    if min_unit_price_vnd is not None:
        stmt = stmt.where(BillItem.unit_price_vnd >= min_unit_price_vnd)
    if max_unit_price_vnd is not None:
        stmt = stmt.where(BillItem.unit_price_vnd <= max_unit_price_vnd)

    rows = db.execute(stmt).all()

    raw_query = (q or "").strip()
    norm_q = normalize_text(raw_query)
    scored: list[tuple[tuple, ItemSearchHitOut]] = []

    # Punctuation-only queries (e.g. "!!!" or "---") normalize to "" — return 0 hits instead of all items.
    if raw_query and not norm_q:
        rows = []

    for item, bill in rows:
        if clean_merchant is not None:
            b_merch = bill.merchant_name or ""
            if (
                clean_merchant.lower() not in b_merch.lower()
                and (not norm_merchant or norm_merchant not in normalize_text(b_merch))
            ):
                continue

        target_norm = normalize_text(item.normalized_name or item.name)
        match = score_search_match(norm_q, target_norm)
        if match is None:
            continue
        tier, sim = match

        hit = ItemSearchHitOut(
            bill_item_id=item.id,
            bill_id=bill.id,
            bill_title=bill.title,
            name=item.name,
            normalized_name=target_norm,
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
        # HD07 §1.2 tie-break: match_tier ASC -> similarity DESC -> purchase_date DESC -> bill_item_id ASC
        sort_key = (tier, -sim, -bill.purchase_date.toordinal(), item.id)
        scored.append((sort_key, hit))

    scored.sort(key=lambda x: x[0])
    total = len(scored)
    paged_items = [hit for _, hit in scored[offset : offset + limit]]

    return ItemSearchResponseOut(
        query=raw_query,
        normalized_query=norm_q,
        applied_filters=ItemSearchAppliedFiltersOut(
            from_date=from_date.isoformat() if from_date else None,
            to_date=to_date.isoformat() if to_date else None,
            merchant=clean_merchant,
            category_code=clean_category,
            min_unit_price_vnd=min_unit_price_vnd,
            max_unit_price_vnd=max_unit_price_vnd,
        ),
        items=paged_items,
        pagination=PaginationOut(
            limit=limit,
            offset=offset,
            total=total,
            has_more=(offset + len(paged_items)) < total,
        ),
    ).model_dump()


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
            status_code=422,
            code="VALIDATION_ERROR",
            message="normalized_name không được để trống.",
        )

    stmt = (
        select(BillItem, Bill)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(visible_bills_clause(current_user_id, confirmed_only=True))
        .order_by(Bill.purchase_date.desc(), BillItem.id.asc())
    )
    rows = db.execute(stmt).all()

    norm_unit_filter = normalize_text(unit) if unit and unit.strip() else None

    groups_map: dict[str, list[tuple[BillItem, Bill]]] = defaultdict(list)
    display_name: str | None = None

    for item, bill in rows:
        item_norm_name = normalize_text(item.normalized_name or item.name)
        if item_norm_name != norm_target:
            continue
        item_unit_norm = normalize_text(item.unit) if item.unit else ""
        if norm_unit_filter is not None and item_unit_norm != norm_unit_filter:
            continue
        groups_map[item_unit_norm].append((item, bill))
        # Preserve the NEWEST item's display_name (rows are ordered purchase_date DESC, id ASC)
        if display_name is None:
            display_name = item.name

    unit_groups: list[PriceHistoryUnitGroupOut] = []
    for unit_key in sorted(groups_map.keys()):
        entries_raw = groups_map[unit_key]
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
        display_name=display_name or normalized_name,
        unit_groups=unit_groups,
    ).model_dump()


def get_monthly_stats(
    db: Session,
    *,
    current_user_id: str,
    month: str,
) -> dict:
    year_num, month_num, start_date, end_date = _parse_and_validate_month(month)
    clean_month = f"{year_num:04d}-{month_num:02d}"

    # 4-month window [M-3, M-2, M-1, M] for UI-64 / HD07 §3
    month_specs: list[tuple[str, date, date]] = []
    for delta in (-3, -2, -1, 0):
        ry, rm = _shift_year_month(year_num, month_num, delta)
        r_last = calendar.monthrange(ry, rm)[1]
        month_specs.append((f"{ry:04d}-{rm:02d}", date(ry, rm, 1), date(ry, rm, r_last)))

    window_start = month_specs[0][1]

    # Query user's consumed allocations in the 4-month window
    alloc_rows = db.execute(
        select(ItemAllocation, BillItem, Bill)
        .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(
            ItemAllocation.beneficiary_id == current_user_id,
            visible_bills_clause(current_user_id, confirmed_only=True),
            Bill.purchase_date >= window_start,
            Bill.purchase_date <= end_date,
        )
    ).all()

    # Query user's advanced bills in the 4-month window
    advanced_rows = list(
        db.scalars(
            select(Bill).where(
                Bill.payer_id == current_user_id,
                Bill.status == "CONFIRMED",
                Bill.purchase_date >= window_start,
                Bill.purchase_date <= end_date,
            )
        ).all()
    )

    spent_by_month: dict[str, int] = defaultdict(int)
    has_data_by_month: dict[str, bool] = defaultdict(bool)

    cat_spent: dict[str, int] = defaultdict(int)
    cat_items: dict[str, set[str]] = defaultdict(set)

    bill_map: dict[str, Bill] = {}
    bill_consumed: dict[str, int] = defaultdict(int)
    bill_cats: dict[str, set[str]] = defaultdict(set)
    adjusted_bills: dict[str, Bill] = {}
    user_bill_raw_cat_spent: dict[str, dict[str, int]] = defaultdict(lambda: defaultdict(int))

    for alloc, item, bill in alloc_rows:
        ym = f"{bill.purchase_date.year:04d}-{bill.purchase_date.month:02d}"
        spent_by_month[ym] += alloc.share_amount_vnd
        has_data_by_month[ym] = True
        if bill.discount_vnd > 0 or bill.extra_fee_vnd > 0:
            adjusted_bills[bill.id] = bill

        if start_date <= bill.purchase_date <= end_date:
            cat_spent[item.category_code] += alloc.share_amount_vnd
            cat_items[item.category_code].add(item.id)
            bill_map[bill.id] = bill
            bill_consumed[bill.id] += alloc.share_amount_vnd
            bill_cats[bill.id].add(item.category_code)
            if bill.discount_vnd > 0 or bill.extra_fee_vnd > 0:
                user_bill_raw_cat_spent[bill.id][item.category_code] += alloc.share_amount_vnd

    # Apply proportional discount_vnd / extra_fee_vnd adjustments per bill (BE14)
    if adjusted_bills:
        adj_bill_ids = list(adjusted_bills.keys())
        adj_rows = db.execute(
            select(ItemAllocation.beneficiary_id, ItemAllocation.share_amount_vnd, BillItem.bill_id)
            .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
            .where(BillItem.bill_id.in_(adj_bill_ids))
        ).all()
        consumed_all_by_bill: dict[str, dict[str, int]] = defaultdict(lambda: defaultdict(int))
        for beneficiary_id, share_vnd, bid in adj_rows:
            consumed_all_by_bill[bid][beneficiary_id] += share_vnd

        for bid, adj_bill in adjusted_bills.items():
            raw_map = consumed_all_by_bill.get(bid, {})
            if current_user_id not in raw_map:
                continue
            try:
                adj_map = allocate_bill_adjustments(
                    dict(raw_map),
                    discount_vnd=adj_bill.discount_vnd,
                    extra_fee_vnd=adj_bill.extra_fee_vnd,
                )
            except AppError:
                continue
            delta = adj_map.get(current_user_id, 0) - raw_map.get(current_user_id, 0)
            if delta == 0:
                continue
            ym = f"{adj_bill.purchase_date.year:04d}-{adj_bill.purchase_date.month:02d}"
            spent_by_month[ym] += delta
            if start_date <= adj_bill.purchase_date <= end_date:
                bill_consumed[bid] += delta
                raw_cats = dict(user_bill_raw_cat_spent.get(bid, {}))
                if raw_cats:
                    raw_user_total = sum(raw_cats.values())
                    adj_user_total = adj_map.get(current_user_id, 0)
                    adj_cats = allocate_bill_adjustments(
                        raw_cats,
                        discount_vnd=max(0, raw_user_total - adj_user_total),
                        extra_fee_vnd=max(0, adj_user_total - raw_user_total),
                    )
                    for ccode, raw_c_val in raw_cats.items():
                        cat_spent[ccode] += adj_cats.get(ccode, 0) - raw_c_val

    total_advanced = 0
    for bill in advanced_rows:
        ym = f"{bill.purchase_date.year:04d}-{bill.purchase_date.month:02d}"
        has_data_by_month[ym] = True
        if start_date <= bill.purchase_date <= end_date:
            total_advanced += bill.total_amount_vnd
            bill_map[bill.id] = bill

    if bill_map:
        missing_cat_bills = [bid for bid in bill_map if not bill_cats.get(bid)]
        if missing_cat_bills:
            for bid, ccode in db.execute(
                select(BillItem.bill_id, BillItem.category_code).where(
                    BillItem.bill_id.in_(missing_cat_bills)
                )
            ).all():
                bill_cats[bid].add(ccode)

    total_spent = spent_by_month.get(clean_month, 0)

    recent_months = [
        RecentMonthSpendOut(
            month=m_label,
            total_spent_vnd=spent_by_month.get(m_label, 0),
            has_data=has_data_by_month.get(m_label, False),
        )
        for m_label, _, _ in month_specs
    ]

    by_category: list[CategorySpendOut] = []
    for ccode in sorted(
        cat_items.keys(), key=lambda c: (-cat_spent[c], c)
    ):
        spent = cat_spent[ccode]
        pct = round(spent * 100.0 / total_spent, 2) if total_spent > 0 else 0.0
        by_category.append(
            CategorySpendOut(
                category_code=ccode,
                display_name=CATEGORY_DISPLAY_NAMES.get(ccode, ccode),
                spent_vnd=spent,
                percentage=pct,
                item_count=len(cat_items[ccode]),
            )
        )

    sorted_source_bills = sorted(
        bill_map.values(),
        key=lambda b: (-b.purchase_date.toordinal(), b.id),
    )
    source_bills = [
        SourceBillStatsOut(
            bill_id=b.id,
            title=b.title,
            purchase_date=b.purchase_date.isoformat(),
            category_codes=sorted(bill_cats.get(b.id, set())),
            bill_total_vnd=b.total_amount_vnd,
            user_advanced_vnd=b.total_amount_vnd if b.payer_id == current_user_id else 0,
            user_consumed_vnd=bill_consumed.get(b.id, 0),
        )
        for b in sorted_source_bills
    ]

    return MonthlyStatsOut(
        month=clean_month,
        period_start=start_date.isoformat(),
        period_end=end_date.isoformat(),
        basis_note="CONSUMED_SHARE_BY_PURCHASE_DATE",
        total_spent_vnd=total_spent,
        total_advanced_vnd=total_advanced,
        recent_months=recent_months,
        by_category=by_category,
        source_bills=source_bills,
    ).model_dump()


def get_monthly_stats_items(
    db: Session,
    *,
    current_user_id: str,
    month: str,
    category_code: str | None = None,
    limit: int = 50,
    offset: int = 0,
) -> dict:
    year_num, month_num, start_date, end_date = _parse_and_validate_month(month)
    clean_month = f"{year_num:04d}-{month_num:02d}"

    clean_category: str | None = None
    if category_code and category_code.strip():
        clean_category = category_code.strip().upper()
        if clean_category not in VALID_CATEGORIES:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message=f"category_code không hợp lệ: {category_code}",
            )

    stmt = (
        select(ItemAllocation, BillItem, Bill)
        .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
        .join(Bill, Bill.id == BillItem.bill_id)
        .where(
            ItemAllocation.beneficiary_id == current_user_id,
            visible_bills_clause(current_user_id, confirmed_only=True),
            Bill.purchase_date >= start_date,
            Bill.purchase_date <= end_date,
        )
        .order_by(Bill.purchase_date.desc(), BillItem.id.asc())
    )
    if clean_category:
        stmt = stmt.where(BillItem.category_code == clean_category)

    rows = db.execute(stmt).all()
    all_items = [
        MonthlyStatsItemOut(
            bill_item_id=item.id,
            bill_id=bill.id,
            bill_title=bill.title,
            purchase_date=bill.purchase_date.isoformat(),
            merchant_name=bill.merchant_name,
            name=item.name,
            unit=item.unit,
            quantity=_format_quantity(item.quantity),
            unit_price_vnd=item.unit_price_vnd,
            line_total_vnd=item.line_total_vnd,
            user_share_vnd=alloc.share_amount_vnd,
            category_code=item.category_code,
        )
        for alloc, item, bill in rows
    ]

    total = len(all_items)
    total_spent = sum(it.user_share_vnd for it in all_items)
    paged = all_items[offset : offset + limit]

    return MonthlyStatsItemsResponseOut(
        month=clean_month,
        category_code=clean_category,
        total_spent_vnd=total_spent,
        items=paged,
        pagination=PaginationOut(
            limit=limit,
            offset=offset,
            total=total,
            has_more=(offset + len(paged)) < total,
        ),
    ).model_dump()
