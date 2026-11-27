"""Add device_tokens table for FCM push notifications (BE7).

Revision ID: 0004_device_tokens
Revises: 0003_search_indexes
Create Date: 2026-11-27 15:35:00
"""

from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "0004_device_tokens"
down_revision: Union[str, Sequence[str], None] = "0003_search_indexes"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

UUID_COL = sa.String(length=36, collation="C")


def upgrade() -> None:
    op.create_table(
        "device_tokens",
        sa.Column("id", UUID_COL, primary_key=True),
        sa.Column(
            "user_id",
            UUID_COL,
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("fcm_token", sa.Text(), nullable=False, unique=True),
        sa.Column("platform", sa.String(16), nullable=False),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint(
            "platform IN ('ANDROID', 'IOS', 'WEB')",
            name="ck_device_tokens_platform",
        ),
    )
    op.create_index("ix_device_tokens_user_id", "device_tokens", ["user_id"])


def downgrade() -> None:
    op.drop_index("ix_device_tokens_user_id", table_name="device_tokens")
    op.drop_table("device_tokens")
