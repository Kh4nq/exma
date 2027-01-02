"""Pydantic schemas for Debts, Settlements & Transfers per HD06."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field, field_validator


class SourceSnapshotIn(BaseModel):
    obligation_id: str
    version: int = Field(..., ge=1)


class SettlementPreviewRequest(BaseModel):
    scope: Literal["PAIR", "GROUP"]
    group_id: str | None = None
    counterparty_id: str | None = None
    bill_ids: list[str] | None = None
    obligation_ids: list[str] | None = None


class SettlementIssueRequest(BaseModel):
    scope: Literal["PAIR", "GROUP"]
    group_id: str | None = None
    counterparty_id: str | None = None
    source_snapshots: list[SourceSnapshotIn] | None = None
    obligation_ids: list[str] | None = None
    bill_ids: list[str] | None = None


class QuickPairSettlementRequest(BaseModel):
    """Yêu cầu tất toán nhanh 1-1 (trả đủ hoặc trả nợ một phần — BE15)."""

    counterparty_id: str = Field(..., min_length=1)
    amount_vnd: int | None = Field(default=None, le=1_000_000_000_000)
    expected_available_net_vnd: int | None = Field(
        default=None,
        strict=True,
        description="Signed available_net_vnd reviewed by the caller. Negative to pay, positive to collect.",
    )
    note: str | None = Field(default=None, max_length=300)

    @field_validator("counterparty_id")
    @classmethod
    def strip_counterparty_id(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("counterparty_id không được để trống.")
        return s

    @field_validator("note")
    @classmethod
    def strip_note(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class TransferReportPaidRequest(BaseModel):
    expected_version: int = Field(..., ge=1)
    note: str | None = Field(default=None, max_length=300)

    @field_validator("note")
    @classmethod
    def strip_note(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class TransferDisputeRequest(BaseModel):
    expected_version: int = Field(..., ge=1)
    reason: str = Field(..., min_length=1, max_length=500)

    @field_validator("reason")
    @classmethod
    def strip_reason(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Lý do cần đối chiếu không được để trống.")
        return s


class TransferConfirmRequest(BaseModel):
    expected_version: int = Field(..., ge=1)


# ---------------------------------------------------------------------------
# Response DTOs (HD06 Section 3)
# ---------------------------------------------------------------------------


class MemberBalanceOut(BaseModel):
    user_id: str
    display_name: str
    net_balance_vnd: int


class CounterpartyDebtOut(BaseModel):
    """Tóm tắt công nợ 1-1 với từng người quen (BE13)."""

    user_id: str
    display_name: str
    net_balance_vnd: int
    shared_bill_count: int
    open_bill_count: int
    active_transfer_id: str | None = None


class ActiveBatchSummaryOut(BaseModel):
    batch_id: str
    status: str
    confirmed_transfer_count: int
    total_transfer_count: int


class DebtsSummaryOut(BaseModel):
    scope: str
    group_id: str | None
    my_to_pay_vnd: int
    my_to_receive_vnd: int
    member_balances: list[MemberBalanceOut]
    open_sources: list[dict]
    active_batches: list[ActiveBatchSummaryOut]


class SourceSnapshotOut(BaseModel):
    obligation_id: str
    version: int


class ProposedTransferOut(BaseModel):
    from_user_id: str
    from_display_name: str
    to_user_id: str
    to_display_name: str
    amount_vnd: int


class SettlementPreviewOut(BaseModel):
    scope: str
    group_id: str | None
    can_issue: bool
    is_zero_netting: bool
    selected_bills_count: int
    selected_bills_total_vnd: int
    total_transfer_amount_vnd: int
    total_netted_vnd: int
    source_snapshots: list[SourceSnapshotOut]
    proposed_transfers: list[ProposedTransferOut]


class TransferItemOut(BaseModel):
    id: str
    batch_id: str
    from_user_id: str
    from_display_name: str
    to_user_id: str
    to_display_name: str
    amount_vnd: int
    status: str
    version: int
    report_note: str | None = None
    dispute_reason: str | None = None
    reported_at: str | None = None
    confirmed_at: str | None = None


class TransferDetailOut(TransferItemOut):
    batch_status: str
    scope: str
    group_id: str | None = None
    recipient_id: str
    recipient_name: str
    bank_name: str | None = None
    account_holder: str | None = None
    account_number: str | None = None
    has_qr: bool = False
    qr_unavailable: bool = False


class SettlementBatchOut(BaseModel):
    id: str
    scope: str
    group_id: str | None
    created_by: str
    status: str
    total_transfer_count: int
    confirmed_transfer_count: int
    version: int
    created_at: str
    completed_at: str | None
    transfers: list[TransferItemOut]


class PairDebtBillItemOut(BaseModel):
    bill_id: str
    title: str
    purchase_date: str
    scope: str
    group_id: str | None = None
    group_name: str | None = None
    status: str
    net_original_vnd: int
    net_remaining_vnd: int
    reserved_vnd: int
    available_net_vnd: int


class PairDebtDetailOut(BaseModel):
    user_id: str
    display_name: str
    net_balance_vnd: int
    available_net_vnd: int
    open_bill_count: int
    limit: int
    offset: int
    has_more: bool
    active_transfers: list[TransferItemOut]
    total: int
    items: list[PairDebtBillItemOut]
