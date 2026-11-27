"""Pydantic schemas for Search & Monthly Stats (BE6), aligned with FE search_stats_repository.dart."""

from __future__ import annotations

from pydantic import BaseModel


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


class MonthlyStatsOut(BaseModel):
    month: str
    total_spent_vnd: int
    total_advanced_vnd: int
