"""Add ratio/percentage split fields and multi-currency snapshot metadata.

Revision ID: 0006_ratio_currency_support
Revises: 0005_ledger_qr_claims_hardening
Create Date: 2026-12-11 23:50:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0006_ratio_currency_support"
down_revision: str | Sequence[str] | None = "0005_ledger_qr_claims_hardening"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "bills",
        sa.Column(
            "currency_code",
            sa.String(length=8),
            nullable=False,
            server_default=sa.text("'VND'"),
        ),
    )
    op.add_column(
        "bills",
        sa.Column(
            "exchange_rate_to_vnd",
            sa.BigInteger(),
            nullable=False,
            server_default=sa.text("1"),
        ),
    )
    op.create_check_constraint(
        "ck_bills_exchange_rate_pos",
        "bills",
        "exchange_rate_to_vnd >= 1",
    )

    op.add_column(
        "bill_items",
        sa.Column(
            "split_mode",
            sa.String(length=16),
            nullable=False,
            server_default=sa.text("'EQUAL'"),
        ),
    )
    op.create_check_constraint(
        "ck_bill_items_split_mode",
        "bill_items",
        "split_mode IN ('EQUAL', 'PERCENT', 'RATIO')",
    )

    op.add_column(
        "item_allocations",
        sa.Column("split_weight", sa.Integer(), nullable=True),
    )
    op.create_check_constraint(
        "ck_item_allocations_split_weight",
        "item_allocations",
        "split_weight IS NULL OR split_weight > 0",
    )


def downgrade() -> None:
    op.drop_constraint(
        "ck_item_allocations_split_weight",
        "item_allocations",
        type_="check",
    )
    op.drop_column("item_allocations", "split_weight")

    op.drop_constraint("ck_bill_items_split_mode", "bill_items", type_="check")
    op.drop_column("bill_items", "split_mode")

    op.drop_constraint("ck_bills_exchange_rate_pos", "bills", type_="check")
    op.drop_column("bills", "exchange_rate_to_vnd")
    op.drop_column("bills", "currency_code")
