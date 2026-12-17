"""Pydantic schemas for Bills (BE3), aligned with FE bill_models.dart & bill_input.dart."""

from __future__ import annotations

from datetime import date
from typing import Literal

from pydantic import BaseModel, Field, field_validator, model_validator

VALID_SCOPES = ("PERSONAL", "DIRECT", "GROUP")
VALID_CURRENCIES = (
    "VND",
    "USD",
    "EUR",
    "JPY",
    "KRW",
    "THB",
    "SGD",
    "GBP",
    "AUD",
    "CNY",
)
VALID_CATEGORIES = (
    "FOOD_DRINK",
    "GROCERIES",
    "TRANSPORT",
    "UTILITIES",
    "ENTERTAINMENT",
    "SHOPPING",
    "HEALTH",
    "TRAVEL",
    "UNCATEGORIZED",
)


class BillItemInputSchema(BaseModel):
    name: str = Field(..., min_length=1, max_length=200)
    unit: str = Field(..., min_length=1, max_length=50)
    unit_price_vnd: int = Field(..., ge=0, le=1_000_000_000_000)
    quantity: str = Field(..., min_length=1)
    category_code: str = Field(default="UNCATEGORIZED")
    beneficiary_ids: list[str] = Field(default_factory=list)
    split_mode: Literal["EQUAL", "PERCENT", "RATIO"] = "EQUAL"
    beneficiary_weights: dict[str, int] = Field(default_factory=dict)

    @field_validator("split_mode", mode="before")
    @classmethod
    def normalize_split_mode(cls, v: object) -> object:
        return v.strip().upper() if isinstance(v, str) else v

    @field_validator("name", "unit")
    @classmethod
    def strip_non_empty(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Trường này không được để trống.")
        return s

    @field_validator("category_code")
    @classmethod
    def check_category(cls, v: str) -> str:
        code = v.strip().upper()
        if code not in VALID_CATEGORIES:
            raise ValueError(f"category_code không hợp lệ: {v}")
        return code


class CreateBillRequest(BaseModel):
    title: str = Field(..., min_length=1, max_length=300)
    merchant_name: str | None = Field(default=None, max_length=300)
    purchase_date: date
    scope: Literal["PERSONAL", "DIRECT", "GROUP"]
    group_id: str | None = None
    payer_id: str | None = None
    discount_vnd: int = Field(default=0, ge=0, le=1_000_000_000_000)
    extra_fee_vnd: int = Field(default=0, ge=0, le=1_000_000_000_000)
    currency_code: str = Field(default="VND", min_length=3, max_length=8)
    exchange_rate_to_vnd: int = Field(default=1, ge=1, le=1_000_000_000)
    items: list[BillItemInputSchema] = Field(default_factory=list)

    @field_validator("payer_id")
    @classmethod
    def strip_payer_id(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip().lower()
        return s if s else None

    @field_validator("currency_code")
    @classmethod
    def check_currency_code(cls, v: str) -> str:
        code = v.strip().upper()
        if code not in VALID_CURRENCIES:
            raise ValueError(f"Mã tiền tệ không được hỗ trợ: {v}")
        return code

    @model_validator(mode="after")
    def normalize_vnd_rate(self) -> CreateBillRequest:
        if self.currency_code == "VND":
            self.exchange_rate_to_vnd = 1
        return self

    @field_validator("title")
    @classmethod
    def strip_title(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Tiêu đề hóa đơn không được để trống.")
        return s

    @field_validator("merchant_name")
    @classmethod
    def strip_merchant(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class UpdateBillRequest(CreateBillRequest):
    expected_version: int = Field(..., ge=1)


class VersionActionRequest(BaseModel):
    expected_version: int = Field(..., ge=1)


class CancelBillRequest(BaseModel):
    expected_version: int = Field(..., ge=1)
    reason: str = Field(..., min_length=1, max_length=500)

    @field_validator("reason")
    @classmethod
    def strip_reason(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Lý do hủy hóa đơn không được để trống.")
        return s


# ---------------------------------------------------------------------------
# Response DTOs
# ---------------------------------------------------------------------------


class BillItemShareOut(BaseModel):
    beneficiary_id: str
    display_name: str
    share_amount_vnd: int
    split_weight: int | None = None


class ParticipantSummaryOut(BaseModel):
    user_id: str
    display_name: str
    consumed_vnd: int
    paid_advance_vnd: int
    net_obligation_vnd: int


class ObligationOut(BaseModel):
    id: str
    bill_id: str
    debtor_id: str
    creditor_id: str
    original_amount_vnd: int
    paid_settled_vnd: int
    netted_settled_vnd: int
    remaining_amount_vnd: int
    status: str
    version: int


class BillItemOut(BaseModel):
    id: str
    name: str
    unit: str
    unit_price_vnd: int
    quantity: str
    line_total_vnd: int
    category_code: str
    split_mode: str = "EQUAL"
    allocations: list[BillItemShareOut]


class BillDetailOut(BaseModel):
    id: str
    owner_id: str
    payer_id: str
    scope: str
    group_id: str | None
    group_name: str | None
    title: str
    merchant_name: str | None
    purchase_date: str
    subtotal_vnd: int
    discount_vnd: int = 0
    extra_fee_vnd: int = 0
    total_amount_vnd: int
    currency_code: str = "VND"
    exchange_rate_to_vnd: int = 1
    status: str
    claim_status: str
    payment_status: str
    cancel_reason: str | None
    cancelled_by: str | None
    cancelled_at: str | None
    active_settlement_batch_id: str | None
    version: int
    content_version: int
    created_at: str
    confirmed_at: str | None
    items: list[BillItemOut]
    participant_summaries: list[ParticipantSummaryOut]
    obligations: list[ObligationOut]


class VoidedObligationOut(BaseModel):
    debtor_id: str
    display_name: str
    before_vnd: int
    after_vnd: int


class CancelPreviewOut(BaseModel):
    bill_id: str
    version: int
    can_cancel: bool
    block_code: str | None
    blocking_batch_id: str | None
    blocking_transfer_id: str | None
    owner_stats_reduction_vnd: int
    voided_obligations: list[VoidedObligationOut]
