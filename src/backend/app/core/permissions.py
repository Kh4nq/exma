"""Unified bill read-visibility policy can_view_bill per HD03 §2 (FR-042)."""

from __future__ import annotations

from sqlalchemy import and_, or_, select
from sqlalchemy.orm import Session, aliased

from app.models import (
    Bill,
    BillItem,
    GroupMember,
    ItemAllocation,
    ObligationLedger,
)

# DRAFT group bills stay readable by members while claims are open or after they are closed.
_MEMBER_VISIBLE_DRAFT_CLAIM_STATUSES = ("COLLECTING", "CLOSED")


def can_view_bill(db: Session, bill: Bill, user_id: str) -> bool:
    """Evaluate HD03 §2 unified read visibility for a single Bill ORM instance.

    Rules:
      1. owner_id (or payer_id) sees bill in all statuses (DRAFT, TRASHED, CONFIRMED, CANCELLED).
      2. TRASHED is hidden from all non-owners.
      3. DRAFT is visible to non-owners ONLY when scope == 'GROUP',
         claim_status in ('COLLECTING', 'CLOSED'), and user_id is a current GroupMember
         (CLOSED keeps the draft readable so members can open CLAIM_APPROVED /
         CLAIM_REJECTED notifications after the owner closes the claim request).
      4. CONFIRMED / CANCELLED is visible to current GroupMember, any ItemAllocation
         beneficiary, or any ObligationLedger debtor/creditor on the bill.
    """
    if bill.owner_id == user_id or bill.payer_id == user_id:
        return True

    if bill.status == "TRASHED":
        return False

    if bill.status == "DRAFT":
        if (
            bill.scope != "GROUP"
            or bill.claim_status not in _MEMBER_VISIBLE_DRAFT_CLAIM_STATUSES
            or not bill.group_id
        ):
            return False
        is_member = db.scalar(
            select(GroupMember.id)
            .where(
                GroupMember.group_id == bill.group_id,
                GroupMember.user_id == user_id,
            )
            .limit(1)
        )
        return is_member is not None

    if bill.status not in ("CONFIRMED", "CANCELLED"):
        return False

    if bill.group_id:
        is_member = db.scalar(
            select(GroupMember.id)
            .where(
                GroupMember.group_id == bill.group_id,
                GroupMember.user_id == user_id,
            )
            .limit(1)
        )
        if is_member is not None:
            return True

    has_alloc = db.scalar(
        select(ItemAllocation.id)
        .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
        .where(
            BillItem.bill_id == bill.id,
            ItemAllocation.beneficiary_id == user_id,
        )
        .limit(1)
    )
    if has_alloc is not None:
        return True

    has_obligation = db.scalar(
        select(ObligationLedger.id)
        .where(
            ObligationLedger.bill_id == bill.id,
            or_(
                ObligationLedger.debtor_id == user_id,
                ObligationLedger.creditor_id == user_id,
            ),
        )
        .limit(1)
    )
    return has_obligation is not None


def visible_bills_clause(user_id: str, *, confirmed_only: bool = False):
    """Build SQLAlchemy WHERE clause matching can_view_bill without outer-correlation bugs.

    Uses explicit table aliases and .correlate(Bill) so outer queries joining
    BillItem / ItemAllocation / ObligationLedger never shadow inner EXISTS tables.
    """
    gm_alias = aliased(GroupMember, name="perm_gm")
    bi_alias = aliased(BillItem, name="perm_bi")
    ia_alias = aliased(ItemAllocation, name="perm_ia")
    ob_alias = aliased(ObligationLedger, name="perm_ob")

    is_group_member = (
        select(1)
        .select_from(gm_alias)
        .where(
            Bill.group_id.is_not(None),
            gm_alias.group_id == Bill.group_id,
            gm_alias.user_id == user_id,
        )
        .correlate(Bill)
        .exists()
    )

    is_beneficiary = (
        select(1)
        .select_from(ia_alias)
        .join(bi_alias, bi_alias.id == ia_alias.bill_item_id)
        .where(
            bi_alias.bill_id == Bill.id,
            ia_alias.beneficiary_id == user_id,
        )
        .correlate(Bill)
        .exists()
    )

    has_obligation = (
        select(1)
        .select_from(ob_alias)
        .where(
            ob_alias.bill_id == Bill.id,
            or_(
                ob_alias.debtor_id == user_id,
                ob_alias.creditor_id == user_id,
            ),
        )
        .correlate(Bill)
        .exists()
    )

    if confirmed_only:
        return and_(
            Bill.status == "CONFIRMED",
            or_(
                Bill.owner_id == user_id,
                Bill.payer_id == user_id,
                is_group_member,
                is_beneficiary,
                has_obligation,
            ),
        )

    return or_(
        Bill.owner_id == user_id,
        Bill.payer_id == user_id,
        and_(
            Bill.status == "DRAFT",
            Bill.scope == "GROUP",
            Bill.claim_status.in_(_MEMBER_VISIBLE_DRAFT_CLAIM_STATUSES),
            is_group_member,
        ),
        and_(
            Bill.status.in_(["CONFIRMED", "CANCELLED"]),
            or_(is_group_member, is_beneficiary, has_obligation),
        ),
    )
