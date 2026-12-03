"""Pydantic schemas for Search & Monthly Stats (BE6), aligned with HD07."""

from __future__ import annotations

from pydantic import BaseModel


class ItemSearchAppliedFiltersOut(BaseModel):
    from_date: str | None = None
    to_date: str | None = None
    merchant: str | None = None
    category_code: str | None = None
    min_unit_price_vnd: int | None = None
    max_unit_price_vnd: int | None = None


class PaginationOut(BaseModel):
    limit: int
    offset: int
    total: int
    has_more: bool


class ItemSearchHitOut(BaseModel):
    bill_item_id: str
    bill_id: str
    bill_title: str
    name: str
    normalized_name: str
    unit: str | None
    unit_price_vnd: int
    quantity: str
    line_total_vnd: int
    category_code: str
    merchant_name: str | None
    purchase_date: str
    match_tier: int
    similarity_score: float


class ItemSearchResponseOut(BaseModel):
    query: str
    normalized_query: str
    applied_filters: ItemSearchAppliedFiltersOut
    items: list[ItemSearchHitOut]
    pagination: PaginationOut


class PriceHistoryEntryOut(BaseModel):
    bill_item_id: str
    bill_id: str
    bill_title: str
    purchase_date: str
    merchant_name: str | None
    quantity: str
    unit: str | None
    unit_price_vnd: int
    line_total_vnd: int


class PriceHistoryUnitGroupOut(BaseModel):
    unit: str | None
    latest_unit_price_vnd: int
    latest_purchase_date: str
    latest_merchant_name: str | None
    occurrences_count: int
    history: list[PriceHistoryEntryOut]


class PriceHistoryOut(BaseModel):
    normalized_name: str
    display_name: str
    unit_groups: list[PriceHistoryUnitGroupOut]


class RecentMonthSpendOut(BaseModel):
    month: str
    total_spent_vnd: int
    has_data: bool


class CategorySpendOut(BaseModel):
    category_code: str
    display_name: str
    spent_vnd: int
    percentage: float
    item_count: int


class SourceBillStatsOut(BaseModel):
    bill_id: str
    title: str
    purchase_date: str
    category_codes: list[str]
    bill_total_vnd: int
    user_advanced_vnd: int
    user_consumed_vnd: int


class MonthlyStatsOut(BaseModel):
    month: str
    period_start: str
    period_end: str
    basis_note: str = "CONSUMED_SHARE_BY_PURCHASE_DATE"
    total_spent_vnd: int
    total_advanced_vnd: int
    recent_months: list[RecentMonthSpendOut]
    by_category: list[CategorySpendOut]
    source_bills: list[SourceBillStatsOut]


class MonthlyStatsItemOut(BaseModel):
    bill_item_id: str
    bill_id: str
    bill_title: str
    purchase_date: str
    merchant_name: str | None
    name: str
    unit: str | None
    quantity: str
    unit_price_vnd: int
    line_total_vnd: int
    user_share_vnd: int
    category_code: str


class MonthlyStatsItemsResponseOut(BaseModel):
    month: str
    category_code: str | None
    total_spent_vnd: int
    items: list[MonthlyStatsItemOut]
    pagination: PaginationOut
