"""Pydantic schemas for Groups, Invitations & Claims (BE5)."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, EmailStr, Field, field_validator


class CreateGroupRequest(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    description: str | None = Field(default=None, max_length=500)

    @field_validator("name")
    @classmethod
    def strip_name(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Tên nhóm không được để trống.")
        return s

    @field_validator("description")
    @classmethod
    def strip_desc(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class InviteMemberRequest(BaseModel):
    invitee_user_id: str | None = None
    email: EmailStr | None = None


class GroupMemberOut(BaseModel):
    user_id: str
    display_name: str
    email: str
    role: str
    joined_at: str


class GroupOut(BaseModel):
    id: str
    name: str
    description: str | None
    owner_id: str
    is_archived: bool
    version: int
    created_at: str
    members: list[GroupMemberOut]


class InvitationOut(BaseModel):
    id: str
    group_id: str
    group_name: str
    inviter_id: str
    inviter_name: str
    invitee_user_id: str
    status: str
    created_at: str
    responded_at: str | None


# ---------------------------------------------------------------------------
# Claims
# ---------------------------------------------------------------------------


class SubmitClaimRequest(BaseModel):
    bill_content_version: int = Field(..., ge=1)
    selected_item_ids: list[str] = Field(..., min_length=1)


class RejectClaimRequest(BaseModel):
    reason: str = Field(..., min_length=1, max_length=500)

    @field_validator("reason")
    @classmethod
    def strip_reason(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Lý do từ chối không được để trống.")
        return s


class ReviewProposalRequest(BaseModel):
    action: Literal["APPROVE", "REJECT"]
    reason: str | None = Field(default=None, max_length=500)


class ClaimSubmissionOut(BaseModel):
    id: str
    claim_request_id: str
    bill_id: str
    member_id: str
    member_name: str
    bill_content_version: int
    selected_item_ids: list[str]
    status: str
    reject_reason: str | None
    submitted_at: str
    reviewed_at: str | None
    reviewed_by: str | None


class ClaimRequestOut(BaseModel):
    id: str
    bill_id: str
    bill_content_version: int
    status: str
    created_at: str
    closed_at: str | None
    submissions: list[ClaimSubmissionOut]
