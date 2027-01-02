"""Pydantic schemas for Groups, Invitations & Claims (BE5) per HD04."""

from __future__ import annotations

from typing import Any, Literal

from pydantic import (
    AliasChoices,
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    field_validator,
    model_validator,
)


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


class UpdateGroupRequest(BaseModel):
    expected_version: int = Field(..., ge=1)
    name: str | None = Field(default=None, min_length=1, max_length=120)
    description: str | None = Field(default=None, max_length=500)

    @field_validator("name")
    @classmethod
    def strip_optional_name(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        if not s:
            raise ValueError("Tên nhóm không được để trống.")
        return s

    @field_validator("description")
    @classmethod
    def strip_optional_desc(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class InviteMemberRequest(BaseModel):
    invitee_user_id: str | None = None
    email: EmailStr | None = None


class RespondInvitationRequest(BaseModel):
    action: Literal["ACCEPT", "DECLINE"]

    @field_validator("action", mode="before")
    @classmethod
    def normalize_action(cls, v: Any) -> Any:
        return v.strip().upper() if isinstance(v, str) else v


class GroupMemberOut(BaseModel):
    user_id: str
    display_name: str
    email: str
    role: str
    joined_at: str


class InvitationOut(BaseModel):
    id: str
    group_id: str
    group_name: str
    inviter_id: str
    inviter_name: str
    invitee_user_id: str
    invitee_email: str | None = None
    invitee_display_name: str | None = None
    status: str
    created_at: str
    responded_at: str | None


class GroupOut(BaseModel):
    id: str
    name: str
    description: str | None
    owner_id: str
    is_archived: bool
    version: int
    created_at: str
    members: list[GroupMemberOut]
    pending_invitations: list[InvitationOut] = Field(default_factory=list)


class GroupInviteCodeOut(BaseModel):
    code: str
    expires_at: str
    group_id: str


class JoinGroupByCodeRequest(BaseModel):
    code: str = Field(..., min_length=1, max_length=32)

    @field_validator("code")
    @classmethod
    def normalize_code(cls, v: str) -> str:
        s = v.strip().upper()
        if not s:
            raise ValueError("Mã mời nhóm không được để trống.")
        return s


class JoinGroupByCodeOut(BaseModel):
    group_id: str
    group_name: str
    role: str
    already_member: bool
    group: GroupOut


# ---------------------------------------------------------------------------
# Claims
# ---------------------------------------------------------------------------


class ClaimVersionRequest(BaseModel):
    expected_version: int | None = Field(default=None, ge=1)


class SubmitClaimRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    expected_content_version: int = Field(
        ...,
        ge=1,
        validation_alias=AliasChoices("expected_content_version", "bill_content_version"),
    )
    selected_item_ids: list[str] = Field(default_factory=list)
    not_used: bool = False

    @model_validator(mode="after")
    def check_not_used_consistency(self) -> SubmitClaimRequest:
        if self.not_used and self.selected_item_ids:
            raise ValueError(
                "Khi chọn 'Không sử dụng' (not_used=true), danh sách món phải rỗng."
            )
        return self

    @property
    def bill_content_version(self) -> int:
        return self.expected_content_version


class ApproveClaimRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    expected_version: int | None = Field(default=None, ge=1)
    expected_content_version: int | None = Field(
        default=None,
        ge=1,
        validation_alias=AliasChoices("expected_content_version", "bill_content_version"),
    )


class ApproveAllClaimsRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    expected_version: int = Field(..., ge=1)
    expected_content_version: int = Field(
        ...,
        ge=1,
        validation_alias=AliasChoices("expected_content_version", "bill_content_version"),
    )
    expected_pending_ids: list[str] | None = None
    close_collection: bool = True
    confirm_bill: bool = False


class RejectClaimRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    reason: str = Field(
        ...,
        min_length=1,
        max_length=500,
        validation_alias=AliasChoices("reason", "reject_reason"),
    )
    expected_version: int | None = Field(default=None, ge=1)
    expected_content_version: int | None = Field(
        default=None,
        ge=1,
        validation_alias=AliasChoices("expected_content_version", "bill_content_version"),
    )

    @field_validator("reason")
    @classmethod
    def strip_reason(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("Lý do từ chối không được để trống.")
        return s


class ReviewProposalRequest(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    action: Literal["APPROVE", "REJECT"]
    expected_version: int | None = Field(default=None, ge=1)
    expected_content_version: int | None = Field(
        default=None,
        ge=1,
        validation_alias=AliasChoices("expected_content_version", "bill_content_version"),
    )
    reject_reason: str | None = Field(
        default=None,
        max_length=500,
        validation_alias=AliasChoices("reject_reason", "reason"),
    )

    @field_validator("action", mode="before")
    @classmethod
    def normalize_action(cls, v: Any) -> Any:
        return v.strip().upper() if isinstance(v, str) else v

    @property
    def reason(self) -> str | None:
        return self.reject_reason


class ClaimSubmissionOut(BaseModel):
    id: str
    claim_request_id: str
    bill_id: str
    member_id: str
    member_name: str
    bill_content_version: int
    selected_item_ids: list[str]
    not_used: bool = False
    status: str
    reject_reason: str | None
    submitted_at: str
    reviewed_at: str | None
    reviewed_by: str | None


class ClaimRequestOut(BaseModel):
    id: str
    bill_id: str
    bill_version: int = 1
    bill_content_version: int
    status: str
    created_at: str
    closed_at: str | None
    submissions: list[ClaimSubmissionOut]


class ProposalReviewOut(BaseModel):
    """HD04 §3.3 response DTO for POST /api/v1/claim-proposals/{proposal_id}/review."""

    proposal_id: str
    bill_id: str
    status: str
    reject_reason: str | None
    bill_version: int
    bill_content_version: int
