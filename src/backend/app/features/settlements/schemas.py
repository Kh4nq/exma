"""Pydantic schemas for Obligations & Settlements (BE4)."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field


class SettlementRequest(BaseModel):
    scope: Literal["PAIR", "GROUP"]
    counterparty_id: str | None = None
    group_id: str | None = None
    obligation_ids: list[str] | None = None


class TransferActionRequest(BaseModel):
    expected_version: int = Field(..., ge=1)


# ---------------------------------------------------------------------------
# Response DTOs
# ---------------------------------------------------------------------------


class NetBalanceOut(BaseModel):
    user_id: str
    display_name: str
    net_amount_vnd: int  # >0: they owe you; <0: you owe them


class BalancesSummaryOut(BaseModel):
    total_receivable_vnd: int
    total_payable_vnd: int
    net_balance_vnd: int
    counterparties: list[NetBalanceOut]
    obligations: list[dict]


class PlannedTransferOut(BaseModel):
    payer_id: str
    payer_name: str
    payee_id: str
    payee_name: str
    amount_vnd: int


class SettlementPreviewOut(BaseModel):
    scope: str
    group_id: str | None
    total_gross_vnd: int
    total_netted_vnd: int
    total_transfer_vnd: int
    obligation_ids: list[str]
    transfers: list[PlannedTransferOut]


class TransferItemOut(BaseModel):
    id: str
    batch_id: str
    payer_id: str
    payer_name: str
    payee_id: str
    payee_name: str
    amount_vnd: int
    status: str
    version: int
    reported_at: str | None
    confirmed_at: str | None


class SettlementBatchOut(BaseModel):
    id: str
    scope: str
    group_id: str | None
    created_by: str
    status: str
    version: int
    created_at: str
    completed_at: str | None
    transfers: list[TransferItemOut]
