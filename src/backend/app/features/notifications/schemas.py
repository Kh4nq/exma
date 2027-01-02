"""Pydantic schemas for Payment Profiles, Device Tokens & Notifications (BE7)."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field, field_validator


class PaymentProfileUpdateRequest(BaseModel):
    expected_version: int = Field(default=1, ge=1)
    bank_name: str | None = Field(default=None, max_length=120)
    account_number: str | None = Field(default=None, max_length=64)
    account_holder: str | None = Field(default=None, max_length=120)

    @field_validator("bank_name", "account_number", "account_holder")
    @classmethod
    def strip_optional_text(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class PaymentProfileOut(BaseModel):
    id: str | None
    user_id: str
    display_name: str
    bank_name: str | None
    account_number: str | None
    account_holder: str | None
    has_qr: bool = False
    qr_unavailable: bool = False
    qr_storage_key: str | None = None
    version: int
    updated_at: str | None


class FcmTokenRequest(BaseModel):
    fcm_token: str = Field(..., min_length=10, max_length=512)
    platform: Literal["ANDROID", "IOS", "WEB"] = "ANDROID"


class NotificationOut(BaseModel):
    id: str
    event_type: str
    resource_type: str
    resource_id: str
    title: str
    body: str
    is_read: bool
    created_at: str


class NotificationListOut(BaseModel):
    items: list[NotificationOut]
    unread_count: int
    has_more: bool


class DebtRemindRequest(BaseModel):
    target_user_id: str = Field(..., min_length=1, max_length=64)
    group_id: str | None = Field(default=None, max_length=64)
    transfer_id: str | None = Field(default=None, max_length=64)
    message: str | None = Field(default=None, max_length=300)

    @field_validator("target_user_id")
    @classmethod
    def strip_target_user_id(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("target_user_id không được để trống.")
        return s

    @field_validator("group_id", "transfer_id", "message")
    @classmethod
    def strip_optional_fields(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class DebtRemindOut(BaseModel):
    reminder_id: str
    notification_id: str
    sender_id: str
    target_user_id: str
    group_id: str | None
    transfer_id: str | None
    resource_type: str
    resource_id: str
    created_at: str
    cooldown_until: str
