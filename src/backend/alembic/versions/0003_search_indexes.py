"""Add search & stats indexes (including pg_trgm) for BE6.

Revision ID: 0003_search_indexes
Revises: 0002_add_group_description
Create Date: 2026-11-27 15:16:00
"""

from typing import Sequence, Union

from alembic import op

revision: str = "0003_search_indexes"
down_revision: Union[str, Sequence[str], None] = "0002_add_group_description"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute("CREATE EXTENSION IF NOT EXISTS pg_trgm;")
    op.execute(
        "CREATE INDEX IF NOT EXISTS ix_bill_items_normalized_name_trgm "
        "ON bill_items USING gin (normalized_name gin_trgm_ops);"
    )
    op.create_index(
        "ix_bill_items_category_price",
        "bill_items",
        ["category_code", "unit_price_vnd"],
        if_not_exists=True,
    )
    op.create_index(
        "ix_bills_status_purchase_date",
        "bills",
        ["status", "purchase_date"],
        if_not_exists=True,
    )


def downgrade() -> None:
    op.drop_index("ix_bills_status_purchase_date", table_name="bills", if_exists=True)
    op.drop_index("ix_bill_items_category_price", table_name="bill_items", if_exists=True)
    op.execute("DROP INDEX IF EXISTS ix_bill_items_normalized_name_trgm;")
