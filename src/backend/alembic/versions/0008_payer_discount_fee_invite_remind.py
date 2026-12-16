"""Unlock payer_id, add bill discount/fee columns, and pre-create group_invite_codes & debt_reminders (BE14).

Revision ID: 0008_payer_discount_invite
Revises: 0007_refresh_trusted_devices
Create Date: 2026-12-15 16:20:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0008_payer_discount_invite"
down_revision: str | Sequence[str] | None = "0007_refresh_trusted_devices"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_constraint("ck_bills_mvp_payer_is_owner", "bills", type_="check")

    op.add_column(
        "bills",
        sa.Column("subtotal_vnd", sa.BigInteger(), nullable=True),
    )
    op.add_column(
        "bills",
        sa.Column(
            "discount_vnd",
            sa.BigInteger(),
            nullable=False,
            server_default=sa.text("0"),
        ),
    )
    op.add_column(
        "bills",
        sa.Column(
            "extra_fee_vnd",
            sa.BigInteger(),
            nullable=False,
            server_default=sa.text("0"),
        ),
    )
    op.execute("UPDATE bills SET subtotal_vnd = total_amount_vnd WHERE subtotal_vnd IS NULL")

    op.create_check_constraint(
        "ck_bills_subtotal_non_negative",
        "bills",
        "subtotal_vnd IS NULL OR subtotal_vnd >= 0",
    )
    op.create_check_constraint(
        "ck_bills_discount_non_negative",
        "bills",
        "discount_vnd >= 0",
    )
    op.create_check_constraint(
        "ck_bills_extra_fee_non_negative",
        "bills",
        "extra_fee_vnd >= 0",
    )

    op.create_table(
        "group_invite_codes",
        sa.Column("id", sa.String(length=36, collation="C"), nullable=False),
        sa.Column("group_id", sa.String(length=36, collation="C"), nullable=False),
        sa.Column("code", sa.String(length=16), nullable=False),
        sa.Column("created_by", sa.String(length=36, collation="C"), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(["created_by"], ["users.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["group_id"], ["groups.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("code"),
    )
    op.create_index("ix_group_invite_codes_group_id", "group_invite_codes", ["group_id"])
    op.create_index(
        "ix_group_invite_codes_expires_at", "group_invite_codes", ["expires_at"]
    )

    op.create_table(
        "debt_reminders",
        sa.Column("id", sa.String(length=36, collation="C"), nullable=False),
        sa.Column("sender_id", sa.String(length=36, collation="C"), nullable=False),
        sa.Column("target_user_id", sa.String(length=36, collation="C"), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(["sender_id"], ["users.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["target_user_id"], ["users.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_debt_reminders_sender_target_created",
        "debt_reminders",
        ["sender_id", "target_user_id", "created_at"],
    )


def downgrade() -> None:
    op.drop_index("ix_debt_reminders_sender_target_created", table_name="debt_reminders")
    op.drop_table("debt_reminders")

    op.drop_index("ix_group_invite_codes_expires_at", table_name="group_invite_codes")
    op.drop_index("ix_group_invite_codes_group_id", table_name="group_invite_codes")
    op.drop_table("group_invite_codes")

    op.drop_constraint("ck_bills_extra_fee_non_negative", "bills", type_="check")
    op.drop_constraint("ck_bills_discount_non_negative", "bills", type_="check")
    op.drop_constraint("ck_bills_subtotal_non_negative", "bills", type_="check")
    op.drop_column("bills", "extra_fee_vnd")
    op.drop_column("bills", "discount_vnd")
    op.drop_column("bills", "subtotal_vnd")

    op.create_check_constraint(
        "ck_bills_mvp_payer_is_owner",
        "bills",
        "payer_id = owner_id",
    )
