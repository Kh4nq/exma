"""Add partial settlement reservation tracking on obligation_ledger and settlement_batch_sources (BE15).

Revision ID: 0009_partial_settlement
Revises: 0008_payer_discount_invite
Create Date: 2026-12-15 19:55:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0009_partial_settlement"
down_revision: str | Sequence[str] | None = "0008_payer_discount_invite"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "obligation_ledger",
        sa.Column(
            "reserved_amount_vnd",
            sa.BigInteger(),
            nullable=False,
            server_default=sa.text("0"),
        ),
    )
    op.execute(
        """
        UPDATE obligation_ledger AS ob
        SET reserved_amount_vnd = LEAST(
            ob.remaining_amount_vnd,
            COALESCE(
                (
                    SELECT SUM(s.reserved_amount_vnd + s.netted_amount_vnd)
                    FROM settlement_batch_sources AS s
                    WHERE s.obligation_id = ob.id AND s.source_status = 'ACTIVE'
                ),
                0
            )
        )
        """
    )
    op.create_check_constraint(
        "ck_obligation_reserved_nn",
        "obligation_ledger",
        "reserved_amount_vnd >= 0",
    )
    op.create_check_constraint(
        "ck_obligation_reserved_le_rem",
        "obligation_ledger",
        "reserved_amount_vnd <= remaining_amount_vnd",
    )

    op.add_column(
        "settlement_batch_sources",
        sa.Column(
            "is_partial",
            sa.Boolean(),
            nullable=False,
            server_default=sa.text("false"),
        ),
    )
    op.drop_index("uq_active_source_reservation", table_name="settlement_batch_sources")
    op.create_index(
        "uq_active_source_reservation",
        "settlement_batch_sources",
        ["obligation_id"],
        unique=True,
        postgresql_where=sa.text("source_status = 'ACTIVE' AND is_partial = false"),
    )


def downgrade() -> None:
    op.drop_index("uq_active_source_reservation", table_name="settlement_batch_sources")
    op.create_index(
        "uq_active_source_reservation",
        "settlement_batch_sources",
        ["obligation_id"],
        unique=True,
        postgresql_where=sa.text("source_status = 'ACTIVE'"),
    )
    op.drop_column("settlement_batch_sources", "is_partial")

    op.drop_constraint(
        "ck_obligation_reserved_le_rem", "obligation_ledger", type_="check"
    )
    op.drop_constraint("ck_obligation_reserved_nn", "obligation_ledger", type_="check")
    op.drop_column("obligation_ledger", "reserved_amount_vnd")
