from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base

UUID_COL = String(36, collation="C")


# ---------------------------------------------------------------------------
# Group 1: Accounts, OTP Challenges, Groups & Invitations
# ---------------------------------------------------------------------------


class User(Base):
    __tablename__ = "users"

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    email: Mapped[str] = mapped_column(String(255), unique=True, nullable=False)
    display_name: Mapped[str] = mapped_column(String(120), nullable=False)
    password_hash: Mapped[str] = mapped_column(Text, nullable=False)
    is_verified: Mapped[bool] = mapped_column(
        Boolean, nullable=False, server_default=text("false")
    )
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class EmailChallenge(Base):
    __tablename__ = "email_challenges"
    __table_args__ = (
        CheckConstraint("purpose IN ('REGISTER', 'LOGIN')", name="ck_email_challenges_purpose"),
        CheckConstraint("attempts >= 0", name="ck_email_challenges_attempts"),
        Index("ix_email_challenges_email_purpose", "email", "purpose"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    user_id: Mapped[str | None] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=True
    )
    email: Mapped[str] = mapped_column(String(255), nullable=False)
    purpose: Mapped[str] = mapped_column(String(16), nullable=False)
    code_hash: Mapped[str] = mapped_column(Text, nullable=False)
    attempts: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("0")
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    consumed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class RefreshToken(Base):
    __tablename__ = "refresh_tokens"
    __table_args__ = (
        Index("ix_refresh_tokens_user_id", "user_id"),
        Index("ix_refresh_tokens_expires_at", "expires_at"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, nullable=False)
    device_id: Mapped[str | None] = mapped_column(String(128), nullable=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class TrustedDevice(Base):
    __tablename__ = "trusted_devices"
    __table_args__ = (
        UniqueConstraint("user_id", "device_id", name="uq_trusted_devices_user_device"),
        Index("ix_trusted_devices_user_id", "user_id"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    device_id: Mapped[str] = mapped_column(String(128), nullable=False)
    last_used_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    revoked_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class Group(Base):
    __tablename__ = "groups"
    __table_args__ = (
        CheckConstraint("version >= 1", name="ck_groups_version"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    owner_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    is_archived: Mapped[bool] = mapped_column(
        Boolean, nullable=False, server_default=text("false")
    )
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class GroupMember(Base):
    __tablename__ = "group_members"
    __table_args__ = (
        UniqueConstraint("group_id", "user_id", name="uq_group_members_group_user"),
        CheckConstraint("role IN ('OWNER', 'MEMBER')", name="ck_group_members_role"),
        Index("ix_group_members_user_id", "user_id"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    group_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("groups.id", ondelete="RESTRICT"), nullable=False
    )
    user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    role: Mapped[str] = mapped_column(String(16), nullable=False)
    joined_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class GroupInvitation(Base):
    __tablename__ = "group_invitations"
    __table_args__ = (
        CheckConstraint(
            "status IN ('PENDING', 'ACCEPTED', 'DECLINED')",
            name="ck_group_invitations_status",
        ),
        Index("ix_group_invitations_invitee_status", "invitee_user_id", "status"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    group_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("groups.id", ondelete="RESTRICT"), nullable=False
    )
    inviter_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    invitee_user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'PENDING'")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    responded_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class GroupInviteCode(Base):
    """Bảng mã mời nhóm 8 ký tự (tạo sẵn schema cho BE-K2)."""

    __tablename__ = "group_invite_codes"
    __table_args__ = (
        Index("ix_group_invite_codes_group_id", "group_id"),
        Index("ix_group_invite_codes_expires_at", "expires_at"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    group_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("groups.id", ondelete="RESTRICT"), nullable=False
    )
    code: Mapped[str] = mapped_column(String(16), unique=True, nullable=False)
    created_by: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class DebtReminder(Base):
    """Bảng lưu lịch sử nhắc nợ kiểm tra cooldown 24h (tạo sẵn schema cho BE-K2)."""

    __tablename__ = "debt_reminders"
    __table_args__ = (
        Index(
            "ix_debt_reminders_sender_target_created",
            "sender_id",
            "target_user_id",
            "created_at",
        ),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    sender_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    target_user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


# ---------------------------------------------------------------------------
# Group 2: Bills, Items, Allocations & Claims
# ---------------------------------------------------------------------------


class Bill(Base):
    __tablename__ = "bills"
    __table_args__ = (
        CheckConstraint(
            "scope IN ('PERSONAL', 'DIRECT', 'GROUP')", name="ck_bills_scope"
        ),
        CheckConstraint(
            "(scope = 'GROUP' AND group_id IS NOT NULL) OR "
            "(scope IN ('PERSONAL', 'DIRECT') AND group_id IS NULL)",
            name="ck_bills_scope_group_consistency",
        ),
        CheckConstraint("total_amount_vnd >= 0", name="ck_bills_total_non_negative"),
        CheckConstraint(
            "subtotal_vnd IS NULL OR subtotal_vnd >= 0",
            name="ck_bills_subtotal_non_negative",
        ),
        CheckConstraint("discount_vnd >= 0", name="ck_bills_discount_non_negative"),
        CheckConstraint("extra_fee_vnd >= 0", name="ck_bills_extra_fee_non_negative"),
        CheckConstraint(
            "status IN ('DRAFT', 'TRASHED', 'CONFIRMED', 'CANCELLED')",
            name="ck_bills_status",
        ),
        CheckConstraint(
            "claim_status IN ('NONE', 'COLLECTING', 'CLOSED')",
            name="ck_bills_claim_status",
        ),
        CheckConstraint("version >= 1", name="ck_bills_version"),
        CheckConstraint("content_version >= 1", name="ck_bills_content_version"),
        CheckConstraint("exchange_rate_to_vnd >= 1", name="ck_bills_exchange_rate_pos"),
        Index("ix_bills_owner_status_date", "owner_id", "status", "purchase_date"),
        Index("ix_bills_group_status", "group_id", "status"),
        Index("ix_bills_status_purchase_date", "status", "purchase_date"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    owner_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    payer_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    scope: Mapped[str] = mapped_column(String(16), nullable=False)
    group_id: Mapped[str | None] = mapped_column(
        UUID_COL, ForeignKey("groups.id", ondelete="RESTRICT"), nullable=True
    )
    title: Mapped[str] = mapped_column(Text, nullable=False)
    merchant_name: Mapped[str | None] = mapped_column(Text, nullable=True)
    purchase_date: Mapped[date] = mapped_column(Date, nullable=False)
    subtotal_vnd: Mapped[int | None] = mapped_column(BigInteger, nullable=True)
    discount_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    extra_fee_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    total_amount_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    currency_code: Mapped[str] = mapped_column(
        String(8), nullable=False, server_default=text("'VND'")
    )
    exchange_rate_to_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("1")
    )
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'DRAFT'")
    )
    claim_status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'NONE'")
    )
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    content_version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    confirmed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    trashed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    cancel_reason: Mapped[str | None] = mapped_column(Text, nullable=True)
    cancelled_by: Mapped[str | None] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=True
    )
    cancelled_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class BillItem(Base):
    __tablename__ = "bill_items"
    __table_args__ = (
        CheckConstraint("unit_price_vnd >= 0", name="ck_bill_items_unit_price"),
        CheckConstraint("quantity > 0", name="ck_bill_items_quantity"),
        CheckConstraint("line_total_vnd >= 0", name="ck_bill_items_line_total"),
        CheckConstraint(
            "category_code IN ("
            "'FOOD_DRINK', 'GROCERIES', 'TRANSPORT', 'UTILITIES', "
            "'ENTERTAINMENT', 'SHOPPING', 'HEALTH', 'TRAVEL', 'UNCATEGORIZED'"
            ")",
            name="ck_bill_items_category",
        ),
        CheckConstraint(
            "split_mode IN ('EQUAL', 'PERCENT', 'RATIO')",
            name="ck_bill_items_split_mode",
        ),
        Index("ix_bill_items_bill_id_sort", "bill_id", "sort_order"),
        Index("ix_bill_items_category_price", "category_code", "unit_price_vnd"),
        Index(
            "ix_bill_items_normalized_name_trgm",
            "normalized_name",
            postgresql_using="gin",
            postgresql_ops={"normalized_name": "gin_trgm_ops"},
        ),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    bill_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False
    )
    sort_order: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("0")
    )
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    normalized_name: Mapped[str] = mapped_column(String(200), nullable=False)
    unit: Mapped[str] = mapped_column(String(50), nullable=False)
    unit_price_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    quantity: Mapped[Decimal] = mapped_column(Numeric(12, 4), nullable=False)
    line_total_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    category_code: Mapped[str] = mapped_column(
        String(32), nullable=False, server_default=text("'UNCATEGORIZED'")
    )
    split_mode: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'EQUAL'")
    )


class ItemAllocation(Base):
    __tablename__ = "item_allocations"
    __table_args__ = (
        UniqueConstraint(
            "bill_item_id", "beneficiary_id", name="uq_item_allocations_item_beneficiary"
        ),
        CheckConstraint("share_amount_vnd >= 0", name="ck_item_allocations_share"),
        CheckConstraint(
            "split_weight IS NULL OR split_weight > 0",
            name="ck_item_allocations_split_weight",
        ),
        Index("ix_item_allocations_beneficiary", "beneficiary_id"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    bill_item_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("bill_items.id", ondelete="RESTRICT"), nullable=False
    )
    beneficiary_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    share_amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    split_weight: Mapped[int | None] = mapped_column(Integer, nullable=True)


class ClaimRequest(Base):
    __tablename__ = "claim_requests"
    __table_args__ = (
        CheckConstraint("status IN ('OPEN', 'CLOSED')", name="ck_claim_requests_status"),
        CheckConstraint("bill_content_version >= 1", name="ck_claim_requests_cv"),
        Index("ix_claim_requests_bill_status", "bill_id", "status"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    bill_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False
    )
    bill_content_version: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'OPEN'")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    closed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class ClaimSubmission(Base):
    __tablename__ = "claim_submissions"
    __table_args__ = (
        CheckConstraint(
            "status IN ('PENDING', 'APPROVED', 'REJECTED', 'SUPERSEDED')",
            name="ck_claim_submissions_status",
        ),
        CheckConstraint("bill_content_version >= 1", name="ck_claim_submissions_cv"),
        Index(
            "ix_claim_submissions_request_member",
            "claim_request_id",
            "member_id",
            "status",
        ),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    claim_request_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("claim_requests.id", ondelete="RESTRICT"), nullable=False
    )
    bill_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False
    )
    member_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    bill_content_version: Mapped[int] = mapped_column(Integer, nullable=False)
    selected_item_ids_json: Mapped[str] = mapped_column(Text, nullable=False)
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'PENDING'")
    )
    reject_reason: Mapped[str | None] = mapped_column(Text, nullable=True)
    submitted_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    reviewed_by: Mapped[str | None] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=True
    )


# ---------------------------------------------------------------------------
# Group 3: Obligation Ledger
# ---------------------------------------------------------------------------


class ObligationLedger(Base):
    __tablename__ = "obligation_ledger"
    __table_args__ = (
        UniqueConstraint("bill_id", "debtor_id", name="uq_obligation_bill_debtor"),
        CheckConstraint("debtor_id <> creditor_id", name="ck_obligation_no_self_debt"),
        CheckConstraint("original_amount_vnd > 0", name="ck_obligation_original_pos"),
        CheckConstraint("paid_settled_vnd >= 0", name="ck_obligation_paid_nn"),
        CheckConstraint("netted_settled_vnd >= 0", name="ck_obligation_netted_nn"),
        CheckConstraint("remaining_amount_vnd >= 0", name="ck_obligation_rem_nn"),
        CheckConstraint("reserved_amount_vnd >= 0", name="ck_obligation_reserved_nn"),
        CheckConstraint(
            "reserved_amount_vnd <= remaining_amount_vnd",
            name="ck_obligation_reserved_le_rem",
        ),
        CheckConstraint(
            "original_amount_vnd - paid_settled_vnd - netted_settled_vnd = remaining_amount_vnd",
            name="ck_obligation_balance_equation",
        ),
        CheckConstraint(
            "status IN ('OPEN', 'RESERVED', 'SETTLED', 'VOIDED')",
            name="ck_obligation_status",
        ),
        CheckConstraint("version >= 1", name="ck_obligation_version"),
        Index("ix_obligation_debtor_status", "debtor_id", "status"),
        Index("ix_obligation_creditor_status", "creditor_id", "status"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    bill_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False
    )
    debtor_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    creditor_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    original_amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    paid_settled_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    netted_settled_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    remaining_amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    reserved_amount_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'OPEN'")
    )
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


# ---------------------------------------------------------------------------
# Group 4: Settlement Batches, Transfers & Payment Receipts
# ---------------------------------------------------------------------------


class SettlementBatch(Base):
    __tablename__ = "settlement_batches"
    __table_args__ = (
        CheckConstraint("scope IN ('PAIR', 'GROUP')", name="ck_settlement_scope"),
        CheckConstraint(
            "status IN ('ISSUED', 'COMPLETED_BY_NETTING', 'COMPLETED')",
            name="ck_settlement_status",
        ),
        CheckConstraint("version >= 1", name="ck_settlement_version"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    scope: Mapped[str] = mapped_column(String(16), nullable=False)
    group_id: Mapped[str | None] = mapped_column(
        UUID_COL, ForeignKey("groups.id", ondelete="RESTRICT"), nullable=True
    )
    created_by: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    status: Mapped[str] = mapped_column(
        String(32), nullable=False, server_default=text("'ISSUED'")
    )
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    completed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class SettlementBatchSource(Base):
    __tablename__ = "settlement_batch_sources"
    __table_args__ = (
        UniqueConstraint(
            "batch_id", "obligation_id", name="uq_batch_sources_batch_obligation"
        ),
        CheckConstraint(
            "source_status IN ('ACTIVE', 'SETTLED')",
            name="ck_batch_sources_status",
        ),
        CheckConstraint(
            "reserved_amount_vnd >= 0 AND netted_amount_vnd >= 0 "
            "AND (reserved_amount_vnd > 0 OR netted_amount_vnd > 0)",
            name="ck_batch_sources_reserved_pos",
        ),
        Index(
            "uq_active_source_reservation",
            "obligation_id",
            unique=True,
            postgresql_where=text("source_status = 'ACTIVE' AND is_partial = false"),
        ),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    batch_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("settlement_batches.id", ondelete="RESTRICT"), nullable=False
    )
    obligation_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("obligation_ledger.id", ondelete="RESTRICT"), nullable=False
    )
    reserved_amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    netted_amount_vnd: Mapped[int] = mapped_column(
        BigInteger, nullable=False, server_default=text("0")
    )
    is_partial: Mapped[bool] = mapped_column(
        Boolean, nullable=False, server_default=text("false")
    )
    source_status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'ACTIVE'")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class TransferItem(Base):
    __tablename__ = "transfer_items"
    __table_args__ = (
        CheckConstraint("payer_id <> payee_id", name="ck_transfer_no_self_pay"),
        CheckConstraint("amount_vnd > 0", name="ck_transfer_amount_pos"),
        CheckConstraint(
            "status IN ('UNREPORTED', 'PENDING_CONFIRMATION', 'DISPUTED', 'CONFIRMED')",
            name="ck_transfer_status",
        ),
        CheckConstraint("version >= 1", name="ck_transfer_version"),
        Index("ix_transfer_items_batch_id", "batch_id"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    batch_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("settlement_batches.id", ondelete="RESTRICT"), nullable=False
    )
    payer_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    payee_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    status: Mapped[str] = mapped_column(
        String(32), nullable=False, server_default=text("'UNREPORTED'")
    )
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    report_note: Mapped[str | None] = mapped_column(Text, nullable=True)
    dispute_reason: Mapped[str | None] = mapped_column(Text, nullable=True)
    reported_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    confirmed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


class TransferSourceAllocation(Base):
    __tablename__ = "transfer_source_allocations"
    __table_args__ = (
        UniqueConstraint(
            "transfer_id", "obligation_id", name="uq_transfer_source_alloc"
        ),
        CheckConstraint("allocated_amount_vnd > 0", name="ck_transfer_alloc_pos"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    transfer_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("transfer_items.id", ondelete="RESTRICT"), nullable=False
    )
    obligation_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("obligation_ledger.id", ondelete="RESTRICT"), nullable=False
    )
    allocated_amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)


class PaymentReceipt(Base):
    __tablename__ = "payment_receipts"
    __table_args__ = (
        UniqueConstraint("transfer_id", name="uq_payment_receipts_transfer"),
        CheckConstraint("received_amount_vnd > 0", name="ck_payment_receipts_pos"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    transfer_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("transfer_items.id", ondelete="RESTRICT"), nullable=False
    )
    confirmed_by: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    received_amount_vnd: Mapped[int] = mapped_column(BigInteger, nullable=False)
    confirmed_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


# ---------------------------------------------------------------------------
# Group 5: Payment Profiles, Notifications & Idempotency Records
# ---------------------------------------------------------------------------


class PaymentProfile(Base):
    __tablename__ = "payment_profiles"
    __table_args__ = (
        UniqueConstraint("user_id", name="uq_payment_profiles_user"),
        CheckConstraint("version >= 1", name="ck_payment_profiles_version"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    bank_name: Mapped[str | None] = mapped_column(String(120), nullable=True)
    account_number: Mapped[str | None] = mapped_column(String(64), nullable=True)
    account_holder: Mapped[str | None] = mapped_column(String(120), nullable=True)
    qr_storage_key: Mapped[str | None] = mapped_column(Text, nullable=True)
    version: Mapped[int] = mapped_column(
        Integer, nullable=False, server_default=text("1")
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class DeviceToken(Base):
    __tablename__ = "device_tokens"
    __table_args__ = (
        CheckConstraint(
            "platform IN ('ANDROID', 'IOS', 'WEB')",
            name="ck_device_tokens_platform",
        ),
        Index("ix_device_tokens_user_id", "user_id"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    fcm_token: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    platform: Mapped[str] = mapped_column(String(16), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class Notification(Base):
    __tablename__ = "notifications"
    __table_args__ = (
        UniqueConstraint("event_dedup_key", name="uq_notifications_dedup_key"),
        Index(
            "ix_notifications_user_read_created",
            "user_id",
            "is_read",
            "created_at",
        ),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    event_type: Mapped[str] = mapped_column(String(64), nullable=False)
    resource_type: Mapped[str] = mapped_column(String(32), nullable=False)
    resource_id: Mapped[str] = mapped_column(UUID_COL, nullable=False)
    event_dedup_key: Mapped[str] = mapped_column(String(128), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False)
    is_read: Mapped[bool] = mapped_column(
        Boolean, nullable=False, server_default=text("false")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )


class IdempotencyRecord(Base):
    __tablename__ = "idempotency_records"
    __table_args__ = (
        UniqueConstraint(
            "actor_user_id",
            "http_method",
            "request_path",
            "idempotency_key",
            name="uq_idempotency_actor_method_path_key",
        ),
        CheckConstraint(
            "status IN ('IN_PROGRESS', 'COMPLETED')",
            name="ck_idempotency_status",
        ),
        Index("ix_idempotency_expires_at", "expires_at"),
    )

    id: Mapped[str] = mapped_column(UUID_COL, primary_key=True)
    actor_user_id: Mapped[str] = mapped_column(
        UUID_COL, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    http_method: Mapped[str] = mapped_column(String(10), nullable=False)
    request_path: Mapped[str] = mapped_column(Text, nullable=False)
    idempotency_key: Mapped[str] = mapped_column(String(128), nullable=False)
    request_hash: Mapped[str] = mapped_column(String(64), nullable=False)
    status: Mapped[str] = mapped_column(
        String(16), nullable=False, server_default=text("'IN_PROGRESS'")
    )
    response_status_code: Mapped[int | None] = mapped_column(Integer, nullable=True)
    response_body: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
