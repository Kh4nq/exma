"""Pydantic schemas for Payment Profiles, Device Tokens & Notifications (BE7)."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field


class PaymentProfileUpdateRequest(BaseModel):
    expected_version: int = Field(default=1, ge=1)
    bank_name: str | None = Field(default=None, max_length=120)
    account_number: str | None = Field(default=None, max_length=64)
    account_holder: str | None = Field(default=None, max_length=120)
    qr_storage_key: str | None = Field(default=None, max_length=500)


class PaymentProfileOut(BaseModel):
    id: str | None
    user_id: str
    display_name: str
    bank_name: str | None
    account_number: str | None
    account_holder: str | None
    qr_storage_key: str | None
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
