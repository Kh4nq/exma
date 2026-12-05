"""Add netted_amount_vnd to settlement_batch_sources and notes/reasons to transfer_items.

Revision ID: 0005_ledger_qr_claims_hardening
Revises: 0004_device_tokens
Create Date: 2026-11-30 22:55:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0005_ledger_qr_claims_hardening"
down_revision: str | Sequence[str] | None = "0004_device_tokens"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "settlement_batch_sources",
        sa.Column(
            "netted_amount_vnd",
            sa.BigInteger(),
            nullable=False,
            server_default=sa.text("0"),
        ),
    )
    op.drop_constraint(
        "ck_batch_sources_reserved_pos",
        "settlement_batch_sources",
        type_="check",
    )
    op.create_check_constraint(
        "ck_batch_sources_reserved_pos",
        "settlement_batch_sources",
        "reserved_amount_vnd >= 0 AND netted_amount_vnd >= 0 "
        "AND (reserved_amount_vnd > 0 OR netted_amount_vnd > 0)",
    )

    op.add_column(
        "transfer_items",
        sa.Column("report_note", sa.Text(), nullable=True),
    )
    op.add_column(
        "transfer_items",
        sa.Column("dispute_reason", sa.Text(), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("transfer_items", "dispute_reason")
    op.drop_column("transfer_items", "report_note")

    op.execute(
        "DELETE FROM settlement_batch_sources WHERE reserved_amount_vnd = 0"
    )
    op.drop_constraint(
        "ck_batch_sources_reserved_pos",
        "settlement_batch_sources",
        type_="check",
    )
    op.create_check_constraint(
        "ck_batch_sources_reserved_pos",
        "settlement_batch_sources",
        "reserved_amount_vnd > 0",
    )
    op.drop_column("settlement_batch_sources", "netted_amount_vnd")
