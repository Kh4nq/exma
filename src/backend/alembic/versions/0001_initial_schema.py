"""Initial PostgreSQL schema for ExMa (5 table groups per HD01-HD07).

Revision ID: 0001_initial_schema
Revises:
Create Date: 2026-11-27 14:15:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "0001_initial_schema"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

UUID_COL = sa.String(length=36, collation="C")


def upgrade() -> None:
    # -----------------------------------------------------------------------
    # Group 1: Accounts, OTP Challenges, Groups & Invitations
    # -----------------------------------------------------------------------
    op.create_table(
        "users",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("email", sa.String(255), nullable=False, unique=True),
        sa.Column("display_name", sa.String(120), nullable=False),
        sa.Column("password_hash", sa.Text(), nullable=False),
        sa.Column("is_verified", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )

    op.create_table(
        "email_challenges",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("user_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=True),
        sa.Column("email", sa.String(255), nullable=False),
        sa.Column("purpose", sa.String(16), nullable=False),
        sa.Column("code_hash", sa.Text(), nullable=False),
        sa.Column("attempts", sa.Integer(), nullable=False, server_default=sa.text("0")),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("consumed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.CheckConstraint("purpose IN ('REGISTER', 'LOGIN')", name="ck_email_challenges_purpose"),
        sa.CheckConstraint("attempts >= 0", name="ck_email_challenges_attempts"),
    )
    op.create_index("ix_email_challenges_email_purpose", "email_challenges", ["email", "purpose"])

    op.create_table(
        "groups",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("name", sa.String(120), nullable=False),
        sa.Column("owner_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("is_archived", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.CheckConstraint("version >= 1", name="ck_groups_version"),
    )

    op.create_table(
        "group_members",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("group_id", UUID_COL, sa.ForeignKey("groups.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("user_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("role", sa.String(16), nullable=False),
        sa.Column("joined_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("group_id", "user_id", name="uq_group_members_group_user"),
        sa.CheckConstraint("role IN ('OWNER', 'MEMBER')", name="ck_group_members_role"),
    )
    op.create_index("ix_group_members_user_id", "group_members", ["user_id"])

    op.create_table(
        "group_invitations",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("group_id", UUID_COL, sa.ForeignKey("groups.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("inviter_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("invitee_user_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default=sa.text("'PENDING'")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("responded_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("status IN ('PENDING', 'ACCEPTED', 'DECLINED')", name="ck_group_invitations_status"),
    )
    op.create_index("ix_group_invitations_invitee_status", "group_invitations", ["invitee_user_id", "status"])

    # -----------------------------------------------------------------------
    # Group 2: Bills, Items, Allocations & Claims
    # -----------------------------------------------------------------------
    op.create_table(
        "bills",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("owner_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("payer_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("scope", sa.String(16), nullable=False),
        sa.Column("group_id", UUID_COL, sa.ForeignKey("groups.id", ondelete="RESTRICT"), nullable=True),
        sa.Column("title", sa.Text(), nullable=False),
        sa.Column("merchant_name", sa.Text(), nullable=True),
        sa.Column("purchase_date", sa.Date(), nullable=False),
        sa.Column("total_amount_vnd", sa.BigInteger(), nullable=False, server_default=sa.text("0")),
        sa.Column("status", sa.String(16), nullable=False, server_default=sa.text("'DRAFT'")),
        sa.Column("claim_status", sa.String(16), nullable=False, server_default=sa.text("'NONE'")),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("content_version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("confirmed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("trashed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("cancel_reason", sa.Text(), nullable=True),
        sa.Column("cancelled_by", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=True),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("payer_id = owner_id", name="ck_bills_mvp_payer_is_owner"),
        sa.CheckConstraint("scope IN ('PERSONAL', 'DIRECT', 'GROUP')", name="ck_bills_scope"),
        sa.CheckConstraint(
            "(scope = 'GROUP' AND group_id IS NOT NULL) OR "
            "(scope IN ('PERSONAL', 'DIRECT') AND group_id IS NULL)",
            name="ck_bills_scope_group_consistency",
        ),
        sa.CheckConstraint("total_amount_vnd >= 0", name="ck_bills_total_non_negative"),
        sa.CheckConstraint("status IN ('DRAFT', 'TRASHED', 'CONFIRMED', 'CANCELLED')", name="ck_bills_status"),
        sa.CheckConstraint("claim_status IN ('NONE', 'COLLECTING', 'CLOSED')", name="ck_bills_claim_status"),
        sa.CheckConstraint("version >= 1", name="ck_bills_version"),
        sa.CheckConstraint("content_version >= 1", name="ck_bills_content_version"),
    )
    op.create_index("ix_bills_owner_status_date", "bills", ["owner_id", "status", "purchase_date"])
    op.create_index("ix_bills_group_status", "bills", ["group_id", "status"])

    op.create_table(
        "bill_items",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("bill_id", UUID_COL, sa.ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default=sa.text("0")),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("normalized_name", sa.String(200), nullable=False),
        sa.Column("unit", sa.String(50), nullable=False),
        sa.Column("unit_price_vnd", sa.BigInteger(), nullable=False),
        sa.Column("quantity", sa.Numeric(12, 4), nullable=False),
        sa.Column("line_total_vnd", sa.BigInteger(), nullable=False),
        sa.Column("category_code", sa.String(32), nullable=False, server_default=sa.text("'UNCATEGORIZED'")),
        sa.CheckConstraint("unit_price_vnd >= 0", name="ck_bill_items_unit_price"),
        sa.CheckConstraint("quantity > 0", name="ck_bill_items_quantity"),
        sa.CheckConstraint("line_total_vnd >= 0", name="ck_bill_items_line_total"),
        sa.CheckConstraint(
            "category_code IN ("
            "'FOOD_DRINK', 'GROCERIES', 'TRANSPORT', 'UTILITIES', "
            "'ENTERTAINMENT', 'SHOPPING', 'HEALTH', 'TRAVEL', 'UNCATEGORIZED'"
            ")",
            name="ck_bill_items_category",
        ),
    )
    op.create_index("ix_bill_items_bill_id_sort", "bill_items", ["bill_id", "sort_order"])

    op.create_table(
        "item_allocations",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("bill_item_id", UUID_COL, sa.ForeignKey("bill_items.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("beneficiary_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("share_amount_vnd", sa.BigInteger(), nullable=False),
        sa.UniqueConstraint("bill_item_id", "beneficiary_id", name="uq_item_allocations_item_beneficiary"),
        sa.CheckConstraint("share_amount_vnd >= 0", name="ck_item_allocations_share"),
    )
    op.create_index("ix_item_allocations_beneficiary", "item_allocations", ["beneficiary_id"])

    op.create_table(
        "claim_requests",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("bill_id", UUID_COL, sa.ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("bill_content_version", sa.Integer(), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default=sa.text("'OPEN'")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("closed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("status IN ('OPEN', 'CLOSED')", name="ck_claim_requests_status"),
        sa.CheckConstraint("bill_content_version >= 1", name="ck_claim_requests_cv"),
    )
    op.create_index("ix_claim_requests_bill_status", "claim_requests", ["bill_id", "status"])

    op.create_table(
        "claim_submissions",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("claim_request_id", UUID_COL, sa.ForeignKey("claim_requests.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("bill_id", UUID_COL, sa.ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("member_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("bill_content_version", sa.Integer(), nullable=False),
        sa.Column("selected_item_ids_json", sa.Text(), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default=sa.text("'PENDING'")),
        sa.Column("reject_reason", sa.Text(), nullable=True),
        sa.Column("submitted_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("reviewed_by", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=True),
        sa.CheckConstraint("status IN ('PENDING', 'APPROVED', 'REJECTED', 'SUPERSEDED')", name="ck_claim_submissions_status"),
        sa.CheckConstraint("bill_content_version >= 1", name="ck_claim_submissions_cv"),
    )
    op.create_index("ix_claim_submissions_request_member", "claim_submissions", ["claim_request_id", "member_id", "status"])

    # -----------------------------------------------------------------------
    # Group 3: Obligation Ledger
    # -----------------------------------------------------------------------
    op.create_table(
        "obligation_ledger",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("bill_id", UUID_COL, sa.ForeignKey("bills.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("debtor_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("creditor_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("original_amount_vnd", sa.BigInteger(), nullable=False),
        sa.Column("paid_settled_vnd", sa.BigInteger(), nullable=False, server_default=sa.text("0")),
        sa.Column("netted_settled_vnd", sa.BigInteger(), nullable=False, server_default=sa.text("0")),
        sa.Column("remaining_amount_vnd", sa.BigInteger(), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default=sa.text("'OPEN'")),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("bill_id", "debtor_id", name="uq_obligation_bill_debtor"),
        sa.CheckConstraint("debtor_id <> creditor_id", name="ck_obligation_no_self_debt"),
        sa.CheckConstraint("original_amount_vnd > 0", name="ck_obligation_original_pos"),
        sa.CheckConstraint("paid_settled_vnd >= 0", name="ck_obligation_paid_nn"),
        sa.CheckConstraint("netted_settled_vnd >= 0", name="ck_obligation_netted_nn"),
        sa.CheckConstraint("remaining_amount_vnd >= 0", name="ck_obligation_rem_nn"),
        sa.CheckConstraint(
            "original_amount_vnd - paid_settled_vnd - netted_settled_vnd = remaining_amount_vnd",
            name="ck_obligation_balance_equation",
        ),
        sa.CheckConstraint("status IN ('OPEN', 'RESERVED', 'SETTLED', 'VOIDED')", name="ck_obligation_status"),
        sa.CheckConstraint("version >= 1", name="ck_obligation_version"),
    )
    op.create_index("ix_obligation_debtor_status", "obligation_ledger", ["debtor_id", "status"])
    op.create_index("ix_obligation_creditor_status", "obligation_ledger", ["creditor_id", "status"])

    # -----------------------------------------------------------------------
    # Group 4: Settlement Batches, Transfers & Payment Receipts
    # -----------------------------------------------------------------------
    op.create_table(
        "settlement_batches",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("scope", sa.String(16), nullable=False),
        sa.Column("group_id", UUID_COL, sa.ForeignKey("groups.id", ondelete="RESTRICT"), nullable=True),
        sa.Column("created_by", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("status", sa.String(32), nullable=False, server_default=sa.text("'ISSUED'")),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("scope IN ('PAIR', 'GROUP')", name="ck_settlement_scope"),
        sa.CheckConstraint("status IN ('ISSUED', 'COMPLETED_BY_NETTING', 'COMPLETED')", name="ck_settlement_status"),
        sa.CheckConstraint("version >= 1", name="ck_settlement_version"),
    )

    op.create_table(
        "settlement_batch_sources",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("batch_id", UUID_COL, sa.ForeignKey("settlement_batches.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("obligation_id", UUID_COL, sa.ForeignKey("obligation_ledger.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("reserved_amount_vnd", sa.BigInteger(), nullable=False),
        sa.Column("source_status", sa.String(16), nullable=False, server_default=sa.text("'ACTIVE'")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("batch_id", "obligation_id", name="uq_batch_sources_batch_obligation"),
        sa.CheckConstraint("source_status IN ('ACTIVE', 'SETTLED')", name="ck_batch_sources_status"),
        sa.CheckConstraint("reserved_amount_vnd > 0", name="ck_batch_sources_reserved_pos"),
    )
    op.create_index(
        "uq_active_source_reservation",
        "settlement_batch_sources",
        ["obligation_id"],
        unique=True,
        postgresql_where=sa.text("source_status = 'ACTIVE'"),
    )

    op.create_table(
        "transfer_items",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("batch_id", UUID_COL, sa.ForeignKey("settlement_batches.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("payer_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("payee_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("amount_vnd", sa.BigInteger(), nullable=False),
        sa.Column("status", sa.String(32), nullable=False, server_default=sa.text("'UNREPORTED'")),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("reported_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("confirmed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("payer_id <> payee_id", name="ck_transfer_no_self_pay"),
        sa.CheckConstraint("amount_vnd > 0", name="ck_transfer_amount_pos"),
        sa.CheckConstraint(
            "status IN ('UNREPORTED', 'PENDING_CONFIRMATION', 'DISPUTED', 'CONFIRMED')",
            name="ck_transfer_status",
        ),
        sa.CheckConstraint("version >= 1", name="ck_transfer_version"),
    )
    op.create_index("ix_transfer_items_batch_id", "transfer_items", ["batch_id"])

    op.create_table(
        "transfer_source_allocations",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("transfer_id", UUID_COL, sa.ForeignKey("transfer_items.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("obligation_id", UUID_COL, sa.ForeignKey("obligation_ledger.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("allocated_amount_vnd", sa.BigInteger(), nullable=False),
        sa.UniqueConstraint("transfer_id", "obligation_id", name="uq_transfer_source_alloc"),
        sa.CheckConstraint("allocated_amount_vnd > 0", name="ck_transfer_alloc_pos"),
    )

    op.create_table(
        "payment_receipts",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("transfer_id", UUID_COL, sa.ForeignKey("transfer_items.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("confirmed_by", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("received_amount_vnd", sa.BigInteger(), nullable=False),
        sa.Column("confirmed_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("transfer_id", name="uq_payment_receipts_transfer"),
        sa.CheckConstraint("received_amount_vnd > 0", name="ck_payment_receipts_pos"),
    )

    # -----------------------------------------------------------------------
    # Group 5: Payment Profiles, Notifications & Idempotency Records
    # -----------------------------------------------------------------------
    op.create_table(
        "payment_profiles",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("user_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("bank_name", sa.String(120), nullable=True),
        sa.Column("account_number", sa.String(64), nullable=True),
        sa.Column("account_holder", sa.String(120), nullable=True),
        sa.Column("qr_storage_key", sa.Text(), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default=sa.text("1")),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("user_id", name="uq_payment_profiles_user"),
        sa.CheckConstraint("version >= 1", name="ck_payment_profiles_version"),
    )

    op.create_table(
        "notifications",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("user_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("event_type", sa.String(64), nullable=False),
        sa.Column("resource_type", sa.String(32), nullable=False),
        sa.Column("resource_id", UUID_COL, nullable=False),
        sa.Column("event_dedup_key", sa.String(128), nullable=False),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("is_read", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("event_dedup_key", name="uq_notifications_dedup_key"),
    )
    op.create_index("ix_notifications_user_read_created", "notifications", ["user_id", "is_read", "created_at"])

    op.create_table(
        "idempotency_records",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column("actor_user_id", UUID_COL, sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("http_method", sa.String(10), nullable=False),
        sa.Column("request_path", sa.Text(), nullable=False),
        sa.Column("idempotency_key", sa.String(128), nullable=False),
        sa.Column("request_hash", sa.String(64), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default=sa.text("'IN_PROGRESS'")),
        sa.Column("response_status_code", sa.Integer(), nullable=True),
        sa.Column("response_body", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint(
            "actor_user_id",
            "http_method",
            "request_path",
            "idempotency_key",
            name="uq_idempotency_actor_method_path_key",
        ),
        sa.CheckConstraint("status IN ('IN_PROGRESS', 'COMPLETED')", name="ck_idempotency_status"),
    )
    op.create_index("ix_idempotency_expires_at", "idempotency_records", ["expires_at"])


def downgrade() -> None:
    op.drop_table("idempotency_records")
    op.drop_table("notifications")
    op.drop_table("payment_profiles")
    op.drop_table("payment_receipts")
    op.drop_table("transfer_source_allocations")
    op.drop_table("transfer_items")
    op.drop_table("settlement_batch_sources")
    op.drop_table("settlement_batches")
    op.drop_table("obligation_ledger")
    op.drop_table("claim_submissions")
    op.drop_table("claim_requests")
    op.drop_table("item_allocations")
    op.drop_table("bill_items")
    op.drop_table("bills")
    op.drop_table("group_invitations")
    op.drop_table("group_members")
    op.drop_table("groups")
    op.drop_table("email_challenges")
    op.drop_table("users")
