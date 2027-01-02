"""Service logic for Groups, Invitations & Claims (BE5) per HD04."""

from __future__ import annotations

import json
import secrets
from datetime import timedelta

from sqlalchemy import delete, func, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.permissions import can_view_bill
from app.core.time_utils import ensure_utc, to_utc_iso, utc_now
from app.features.bills import service as bills_service
from app.features.bills.splitter import split_amount_vnd
from app.features.groups.schemas import (
    ClaimRequestOut,
    ClaimSubmissionOut,
    CreateGroupRequest,
    GroupInviteCodeOut,
    GroupMemberOut,
    GroupOut,
    InvitationOut,
    JoinGroupByCodeOut,
    ProposalReviewOut,
    UpdateGroupRequest,
)
from app.models import (
    Bill,
    BillItem,
    ClaimRequest,
    ClaimSubmission,
    Group,
    GroupInvitation,
    GroupInviteCode,
    GroupMember,
    ItemAllocation,
    ObligationLedger,
    SettlementBatch,
    TransferItem,
    User,
)

# Ambiguous characters 0, 1, I, O are omitted from the 32-char [A-Z2-9] invite alphabet.
INVITE_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
INVITE_CODE_LENGTH = 8
INVITE_CODE_TTL_DAYS = 7
MAX_INVITE_CODE_ATTEMPTS = 8


def _serialize_invitation(db: Session, inv: GroupInvitation) -> dict:
    group = db.get(Group, inv.group_id)
    inviter = db.get(User, inv.inviter_id)
    invitee = db.get(User, inv.invitee_user_id)
    return InvitationOut(
        id=inv.id,
        group_id=inv.group_id,
        group_name=group.name if group else inv.group_id,
        inviter_id=inv.inviter_id,
        inviter_name=inviter.display_name if inviter else inv.inviter_id,
        invitee_user_id=inv.invitee_user_id,
        invitee_email=invitee.email if invitee else None,
        invitee_display_name=invitee.display_name if invitee else None,
        status=inv.status,
        created_at=to_utc_iso(inv.created_at) or "",
        responded_at=to_utc_iso(inv.responded_at),
    ).model_dump()


def _serialize_group(
    db: Session, group: Group, *, viewer_id: str | None = None
) -> dict:
    members = list(
        db.scalars(
            select(GroupMember)
            .where(GroupMember.group_id == group.id)
            .order_by(GroupMember.joined_at.asc())
        ).all()
    )
    user_ids = {m.user_id for m in members}
    users_map = (
        {
            u.id: u
            for u in db.scalars(select(User).where(User.id.in_(user_ids))).all()
        }
        if user_ids
        else {}
    )

    member_dtos = [
        GroupMemberOut(
            user_id=m.user_id,
            display_name=users_map[m.user_id].display_name
            if m.user_id in users_map
            else m.user_id,
            email=users_map[m.user_id].email if m.user_id in users_map else "",
            role=m.role,
            joined_at=to_utc_iso(m.joined_at) or "",
        )
        for m in members
    ]

    pending_invs: list[InvitationOut] = []
    if viewer_id and viewer_id == group.owner_id:
        invs = list(
            db.scalars(
                select(GroupInvitation)
                .where(
                    GroupInvitation.group_id == group.id,
                    GroupInvitation.status == "PENDING",
                )
                .order_by(GroupInvitation.created_at.desc())
            ).all()
        )
        pending_invs = [InvitationOut(**_serialize_invitation(db, inv)) for inv in invs]

    return GroupOut(
        id=group.id,
        name=group.name,
        description=group.description,
        owner_id=group.owner_id,
        is_archived=group.is_archived,
        version=group.version,
        created_at=to_utc_iso(group.created_at) or "",
        members=member_dtos,
        pending_invitations=pending_invs,
    ).model_dump()


# ---------------------------------------------------------------------------
# Groups & Invitations
# ---------------------------------------------------------------------------


def create_group(db: Session, *, current_user_id: str, body: CreateGroupRequest) -> dict:
    now = utc_now()
    group_id = uuid7_str()
    group = Group(
        id=group_id,
        name=body.name,
        description=body.description,
        owner_id=current_user_id,
        is_archived=False,
        version=1,
        created_at=now,
        updated_at=now,
    )
    db.add(group)
    db.flush()

    db.add(
        GroupMember(
            id=uuid7_str(),
            group_id=group_id,
            user_id=current_user_id,
            role="OWNER",
            joined_at=now,
        )
    )
    db.flush()
    return _serialize_group(db, group, viewer_id=current_user_id)


def update_group(
    db: Session,
    *,
    group_id: str,
    current_user_id: str,
    body: UpdateGroupRequest,
) -> dict:
    group = db.scalar(select(Group).where(Group.id == group_id).with_for_update())
    if group is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy nhóm.",
        )

    is_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user_id,
        )
    )
    if is_member is None and group.owner_id != current_user_id:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy nhóm.",
        )
    if group.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ nhóm mới có quyền chỉnh sửa thông tin nhóm.",
        )
    if group.version != body.expected_version:
        raise AppError(
            status_code=409,
            code="VERSION_CONFLICT",
            message="Thông tin nhóm đã thay đổi trên thiết bị khác. Vui lòng tải lại.",
            details={
                "resource_type": "GROUP",
                "resource_id": group.id,
                "current_version": group.version,
                "expected_version": body.expected_version,
            },
        )

    if body.name is not None:
        group.name = body.name
    if "description" in body.model_fields_set:
        group.description = body.description

    group.version += 1
    group.updated_at = utc_now()
    db.flush()
    return _serialize_group(db, group, viewer_id=current_user_id)


def list_my_groups(db: Session, *, current_user_id: str) -> list[dict]:
    group_ids = list(
        db.scalars(
            select(GroupMember.group_id).where(GroupMember.user_id == current_user_id)
        ).all()
    )
    if not group_ids:
        return []
    groups = list(
        db.scalars(
            select(Group).where(Group.id.in_(group_ids)).order_by(Group.created_at.desc())
        ).all()
    )
    return [_serialize_group(db, g, viewer_id=current_user_id) for g in groups]


def _assert_member_can_leave_or_be_removed(
    db: Session,
    *,
    group_id: str,
    target_user_id: str,
) -> None:
    """Prevent leaving/removing a member who still has open debts or unsettled transfers in the group."""
    open_debt_id = db.scalar(
        select(ObligationLedger.id)
        .join(Bill, Bill.id == ObligationLedger.bill_id)
        .where(
            Bill.group_id == group_id,
            ObligationLedger.status.in_(("OPEN", "RESERVED")),
            or_(
                ObligationLedger.debtor_id == target_user_id,
                ObligationLedger.creditor_id == target_user_id,
            ),
        )
        .limit(1)
    )
    if open_debt_id is not None:
        raise AppError(
            status_code=409,
            code="MEMBER_HAS_OPEN_DEBT",
            message="Không thể rời/gỡ thành viên khi vẫn còn công nợ mở trong nhóm.",
        )

    active_transfer_id = db.scalar(
        select(TransferItem.id)
        .join(SettlementBatch, SettlementBatch.id == TransferItem.batch_id)
        .where(
            SettlementBatch.group_id == group_id,
            SettlementBatch.status == "ISSUED",
            TransferItem.status != "CONFIRMED",
            or_(
                TransferItem.payer_id == target_user_id,
                TransferItem.payee_id == target_user_id,
            ),
        )
        .limit(1)
    )
    if active_transfer_id is not None:
        raise AppError(
            status_code=409,
            code="MEMBER_IN_ACTIVE_SETTLEMENT",
            message="Thành viên đang có khoản chuyển chưa hoàn tất trong đợt tất toán của nhóm.",
        )


def _supersede_member_pending_claims(
    db: Session,
    *,
    group_id: str,
    target_user_id: str,
) -> None:
    """Supersede any pending claim submissions by the departing member on DRAFT bills in this group."""
    draft_bill_ids = list(
        db.scalars(
            select(Bill.id).where(
                Bill.group_id == group_id,
                Bill.status == "DRAFT",
            )
        ).all()
    )
    if not draft_bill_ids:
        return
    pending = list(
        db.scalars(
            select(ClaimSubmission).where(
                ClaimSubmission.bill_id.in_(draft_bill_ids),
                ClaimSubmission.member_id == target_user_id,
                ClaimSubmission.status == "PENDING",
            )
        ).all()
    )
    for sub in pending:
        sub.status = "SUPERSEDED"


def _cleanup_member_from_draft_bills(
    db: Session,
    *,
    group_id: str,
    target_user_id: str,
) -> None:
    """Remove departing member from DRAFT group bill allocations so owners can still edit/confirm."""
    draft_bills = list(
        db.scalars(
            select(Bill)
            .where(
                Bill.group_id == group_id,
                Bill.status == "DRAFT",
            )
            .order_by(Bill.id.asc())
            .with_for_update()
        ).all()
    )
    if not draft_bills:
        return
    now = utc_now()
    for bill in draft_bills:
        items = list(
            db.scalars(
                select(BillItem)
                .where(BillItem.bill_id == bill.id)
                .order_by(BillItem.sort_order.asc(), BillItem.id.asc())
            ).all()
        )
        bill_changed = False
        for item in items:
            existing_bids = list(
                db.scalars(
                    select(ItemAllocation.beneficiary_id).where(
                        ItemAllocation.bill_item_id == item.id
                    )
                ).all()
            )
            if target_user_id not in existing_bids:
                continue
            bill_changed = True
            remaining_bids = [b for b in existing_bids if b != target_user_id]
            db.execute(
                delete(ItemAllocation).where(ItemAllocation.bill_item_id == item.id)
            )
            db.flush()
            item.split_mode = "EQUAL"
            if remaining_bids:
                shares = split_amount_vnd(item.line_total_vnd, remaining_bids)
                for bid, share_vnd in shares.items():
                    db.add(
                        ItemAllocation(
                            id=uuid7_str(),
                            bill_item_id=item.id,
                            beneficiary_id=bid,
                            share_amount_vnd=share_vnd,
                        )
                    )
        if bill_changed:
            bill.version += 1
            bill.content_version += 1
            bill.updated_at = now
            db.flush()


def leave_group(
    db: Session,
    *,
    group_id: str,
    current_user_id: str,
) -> dict:
    group = db.scalar(
        select(Group)
        .where(Group.id == group_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if group is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")

    membership = db.scalar(
        select(GroupMember).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user_id,
        )
    )
    if membership is None:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không phải thành viên của nhóm này.",
        )

    member_count = db.scalar(
        select(func.count(GroupMember.id)).where(GroupMember.group_id == group_id)
    ) or 0
    if group.owner_id == current_user_id and member_count > 1:
        raise AppError(
            status_code=409,
            code="OWNER_CANNOT_LEAVE",
            message="Chủ nhóm không thể tự rời khi nhóm vẫn còn thành viên khác. Hãy gỡ các thành viên trước.",
        )

    _assert_member_can_leave_or_be_removed(
        db,
        group_id=group_id,
        target_user_id=current_user_id,
    )
    _supersede_member_pending_claims(
        db,
        group_id=group_id,
        target_user_id=current_user_id,
    )
    _cleanup_member_from_draft_bills(
        db,
        group_id=group_id,
        target_user_id=current_user_id,
    )

    db.delete(membership)
    if group.owner_id == current_user_id:
        group.is_archived = True
    group.version += 1
    group.updated_at = utc_now()
    db.flush()

    return {
        "group_id": group.id,
        "group_name": group.name,
        "owner_id": group.owner_id,
        "left_user_id": current_user_id,
        "group_archived": group.is_archived,
        "group_version": group.version,
    }


def remove_member(
    db: Session,
    *,
    group_id: str,
    current_user_id: str,
    member_user_id: str,
) -> dict:
    group = db.scalar(
        select(Group)
        .where(Group.id == group_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if group is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")

    if group.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ nhóm mới có quyền gỡ thành viên.",
        )

    if member_user_id == group.owner_id:
        raise AppError(
            status_code=409,
            code="CANNOT_REMOVE_OWNER",
            message="Không thể gỡ chủ nhóm.",
        )

    membership = db.scalar(
        select(GroupMember).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == member_user_id,
        )
    )
    if membership is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Thành viên không thuộc nhóm này.",
        )

    _assert_member_can_leave_or_be_removed(
        db,
        group_id=group_id,
        target_user_id=member_user_id,
    )
    _supersede_member_pending_claims(
        db,
        group_id=group_id,
        target_user_id=member_user_id,
    )
    _cleanup_member_from_draft_bills(
        db,
        group_id=group_id,
        target_user_id=member_user_id,
    )

    db.delete(membership)
    group.version += 1
    group.updated_at = utc_now()
    db.flush()
    return _serialize_group(db, group, viewer_id=current_user_id)


def get_group(db: Session, *, group_id: str, current_user_id: str) -> dict:
    group = db.scalar(select(Group).where(Group.id == group_id))
    if group is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")
    is_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == current_user_id,
        )
    )
    if is_member is None:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không phải thành viên của nhóm này.",
        )
    return _serialize_group(db, group, viewer_id=current_user_id)


def invite_member(
    db: Session,
    *,
    group_id: str,
    current_user_id: str,
    invitee_user_id: str | None,
    email: str | None,
) -> dict:
    group = db.scalar(
        select(Group)
        .where(Group.id == group_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if group is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")

    if group.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ nhóm mới có quyền mời thành viên.",
        )

    if invitee_user_id:
        invitee = db.get(User, invitee_user_id)
    elif email:
        invitee = db.scalar(
            select(User).where(User.email == email.lower().strip(), User.is_verified.is_(True))
        )
    else:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Cần cung cấp invitee_user_id hoặc email người được mời.",
        )

    if invitee is None or not invitee.is_verified:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy người dùng hợp lệ để mời.",
        )

    existing_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == invitee.id,
        )
    )
    if existing_member is not None:
        raise AppError(
            status_code=409,
            code="ALREADY_MEMBER",
            message="Người dùng này đã là thành viên của nhóm.",
        )

    existing_pending = db.scalar(
        select(GroupInvitation).where(
            GroupInvitation.group_id == group_id,
            GroupInvitation.invitee_user_id == invitee.id,
            GroupInvitation.status == "PENDING",
        )
    )
    if existing_pending is not None:
        return _serialize_invitation(db, existing_pending)

    inv = GroupInvitation(
        id=uuid7_str(),
        group_id=group_id,
        inviter_id=current_user_id,
        invitee_user_id=invitee.id,
        status="PENDING",
        created_at=utc_now(),
    )
    db.add(inv)
    db.flush()
    return _serialize_invitation(db, inv)


def list_my_invitations(db: Session, *, current_user_id: str) -> list[dict]:
    invs = list(
        db.scalars(
            select(GroupInvitation)
            .where(
                GroupInvitation.invitee_user_id == current_user_id,
                GroupInvitation.status == "PENDING",
            )
            .order_by(GroupInvitation.created_at.desc())
        ).all()
    )
    return [_serialize_invitation(db, inv) for inv in invs]


def accept_invitation(db: Session, *, invitation_id: str, current_user_id: str) -> dict:
    inv = db.scalar(
        select(GroupInvitation)
        .where(GroupInvitation.id == invitation_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if inv is None:
        raise AppError(
            status_code=404, code="NOT_FOUND", message="Không tìm thấy lời mời."
        )
    if inv.invitee_user_id != current_user_id:
        raise AppError(
            status_code=403, code="FORBIDDEN", message="Bạn không phải người nhận lời mời này."
        )
    if inv.status != "PENDING":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Lời mời này đã được xử lý trước đó.",
        )

    now = utc_now()
    inv.status = "ACCEPTED"
    inv.responded_at = now

    sibling_pending = list(
        db.scalars(
            select(GroupInvitation).where(
                GroupInvitation.group_id == inv.group_id,
                GroupInvitation.invitee_user_id == current_user_id,
                GroupInvitation.status == "PENDING",
                GroupInvitation.id != inv.id,
            )
        ).all()
    )
    for sib in sibling_pending:
        sib.status = "ACCEPTED"
        sib.responded_at = now

    already_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == inv.group_id,
            GroupMember.user_id == current_user_id,
        )
    )
    if already_member is None:
        db.add(
            GroupMember(
                id=uuid7_str(),
                group_id=inv.group_id,
                user_id=current_user_id,
                role="MEMBER",
                joined_at=now,
            )
        )
    db.flush()
    return _serialize_invitation(db, inv)


def decline_invitation(db: Session, *, invitation_id: str, current_user_id: str) -> dict:
    inv = db.scalar(
        select(GroupInvitation)
        .where(GroupInvitation.id == invitation_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if inv is None:
        raise AppError(
            status_code=404, code="NOT_FOUND", message="Không tìm thấy lời mời."
        )
    if inv.invitee_user_id != current_user_id:
        raise AppError(
            status_code=403, code="FORBIDDEN", message="Bạn không phải người nhận lời mời này."
        )
    if inv.status != "PENDING":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Lời mời này đã được xử lý trước đó.",
        )

    inv.status = "DECLINED"
    inv.responded_at = utc_now()
    db.flush()
    return _serialize_invitation(db, inv)


def respond_invitation(
    db: Session,
    *,
    invitation_id: str,
    current_user_id: str,
    action: str,
) -> dict:
    if action.upper() == "ACCEPT":
        return accept_invitation(db, invitation_id=invitation_id, current_user_id=current_user_id)
    return decline_invitation(db, invitation_id=invitation_id, current_user_id=current_user_id)


def _generate_invite_code() -> str:
    return "".join(secrets.choice(INVITE_CODE_ALPHABET) for _ in range(INVITE_CODE_LENGTH))


def get_or_create_invite_code(
    db: Session,
    *,
    group_id: str,
    current_user_id: str,
) -> dict:
    """Return an active 8-char invite code for the group or generate a new one (OWNER only)."""
    group = db.scalar(
        select(Group)
        .where(Group.id == group_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if group is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")
    if group.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ nhóm mới có quyền tạo mã mời nhóm.",
        )
    if group.is_archived:
        raise AppError(
            status_code=409,
            code="GROUP_ARCHIVED",
            message="Nhóm đã được lưu trữ, không thể tạo mã mời.",
        )

    now = utc_now()
    existing = db.scalar(
        select(GroupInviteCode)
        .where(
            GroupInviteCode.group_id == group.id,
            GroupInviteCode.expires_at > now,
        )
        .order_by(GroupInviteCode.expires_at.desc(), GroupInviteCode.id.desc())
        .limit(1)
    )
    if existing is not None:
        return GroupInviteCodeOut(
            code=existing.code,
            expires_at=to_utc_iso(existing.expires_at) or "",
            group_id=group.id,
        ).model_dump()

    for _ in range(MAX_INVITE_CODE_ATTEMPTS):
        candidate = _generate_invite_code()
        expires_at = now + timedelta(days=INVITE_CODE_TTL_DAYS)
        try:
            with db.begin_nested():
                db.add(
                    GroupInviteCode(
                        id=uuid7_str(),
                        group_id=group.id,
                        code=candidate,
                        created_by=current_user_id,
                        expires_at=expires_at,
                        created_at=now,
                    )
                )
                db.flush()
            return GroupInviteCodeOut(
                code=candidate,
                expires_at=to_utc_iso(expires_at) or "",
                group_id=group.id,
            ).model_dump()
        except IntegrityError:
            continue

    raise AppError(
        status_code=503,
        code="INVITE_CODE_GENERATION_FAILED",
        message="Không thể tạo mã mời nhóm lúc này. Vui lòng thử lại.",
    )


def authorize_join_code_replay(db: Session, *, code: str, user_id: str) -> None:
    group_id = db.scalar(
        select(GroupInviteCode.group_id).where(
            GroupInviteCode.code == code.strip().upper()
        )
    )
    if group_id is None:
        raise AppError(
            status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm."
        )
    member = db.scalar(
        select(GroupMember.id)
        .where(GroupMember.group_id == group_id, GroupMember.user_id == user_id)
        .with_for_update(read=True)
    )
    if member is None:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không còn quyền truy cập nhóm này.",
        )


def join_group_by_code(
    db: Session,
    *,
    code: str,
    current_user_id: str,
) -> dict:
    """Join a group immediately using an active 8-char invite code (idempotent for existing members)."""
    normalized = code.strip().upper()
    invite = db.scalar(
        select(GroupInviteCode).where(GroupInviteCode.code == normalized)
    )
    if invite is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Mã mời nhóm không hợp lệ hoặc đã hết hạn.",
        )

    group = db.scalar(
        select(Group)
        .where(Group.id == invite.group_id)
        .with_for_update(key_share=True)
        .execution_options(populate_existing=True)
    )
    if group is None or group.is_archived:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Mã mời nhóm không hợp lệ hoặc đã hết hạn.",
        )

    # Recheck after waiting for the group, using the current code row and clock.
    invite = db.scalar(
        select(GroupInviteCode)
        .where(GroupInviteCode.code == normalized)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    now = utc_now()
    if (
        invite is None
        or invite.group_id != group.id
        or ensure_utc(invite.expires_at) <= now
    ):
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Mã mời nhóm không hợp lệ hoặc đã hết hạn.",
        )

    # Invitation acceptance locks invitation -> membership. Match that order.
    # NO KEY UPDATE on the group permits the FK KEY SHARE of an accepting request.
    pending_invs = list(
        db.scalars(
            select(GroupInvitation)
            .where(
                GroupInvitation.group_id == group.id,
                GroupInvitation.invitee_user_id == current_user_id,
                GroupInvitation.status == "PENDING",
            )
            .order_by(GroupInvitation.id)
            .with_for_update()
            .execution_options(populate_existing=True)
        ).all()
    )

    existing_member = db.scalar(
        select(GroupMember).where(
            GroupMember.group_id == group.id,
            GroupMember.user_id == current_user_id,
        )
    )
    if existing_member is not None:
        already_member = True
        role = existing_member.role
    else:
        try:
            with db.begin_nested():
                db.add(
                    GroupMember(
                        id=uuid7_str(),
                        group_id=group.id,
                        user_id=current_user_id,
                        role="MEMBER",
                        joined_at=now,
                    )
                )
                db.flush()
            already_member = False
            role = "MEMBER"
        except IntegrityError:
            # Concurrent join request for the same user/group landed first.
            reread = db.scalar(
                select(GroupMember).where(
                    GroupMember.group_id == group.id,
                    GroupMember.user_id == current_user_id,
                )
            )
            already_member = True
            role = reread.role if reread is not None else "MEMBER"

    for inv in pending_invs:
        inv.status = "ACCEPTED"
        inv.responded_at = now
    if pending_invs:
        db.flush()

    group_data = _serialize_group(db, group, viewer_id=current_user_id)
    return JoinGroupByCodeOut(
        group_id=group.id,
        group_name=group.name,
        role=role,
        already_member=already_member,
        group=GroupOut(**group_data),
    ).model_dump()


# ---------------------------------------------------------------------------
# Claims (Khai & Duyệt phần per HD04 §3)
# ---------------------------------------------------------------------------


def _serialize_claim_request(db: Session, cr: ClaimRequest, bill: Bill | None = None) -> dict:
    b = bill or db.get(Bill, cr.bill_id)
    subs = list(
        db.scalars(
            select(ClaimSubmission)
            .where(ClaimSubmission.claim_request_id == cr.id)
            .order_by(ClaimSubmission.submitted_at.desc())
        ).all()
    )
    user_ids = {s.member_id for s in subs}
    users_map = (
        {
            u.id: u
            for u in db.scalars(select(User).where(User.id.in_(user_ids))).all()
        }
        if user_ids
        else {}
    )

    sub_dtos: list[ClaimSubmissionOut] = []
    for s in subs:
        selected = json.loads(s.selected_item_ids_json)
        sub_dtos.append(
            ClaimSubmissionOut(
                id=s.id,
                claim_request_id=s.claim_request_id,
                bill_id=s.bill_id,
                member_id=s.member_id,
                member_name=users_map[s.member_id].display_name
                if s.member_id in users_map
                else s.member_id,
                bill_content_version=s.bill_content_version,
                selected_item_ids=selected,
                not_used=len(selected) == 0,
                status=s.status,
                reject_reason=s.reject_reason,
                submitted_at=to_utc_iso(s.submitted_at) or "",
                reviewed_at=to_utc_iso(s.reviewed_at),
                reviewed_by=s.reviewed_by,
            )
        )

    return ClaimRequestOut(
        id=cr.id,
        bill_id=cr.bill_id,
        bill_version=b.version if b else 1,
        bill_content_version=cr.bill_content_version,
        status=cr.status,
        created_at=to_utc_iso(cr.created_at) or "",
        closed_at=to_utc_iso(cr.closed_at),
        submissions=sub_dtos,
    ).model_dump()


def open_claim_request(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int | None = None,
) -> tuple[dict, str, list[str]]:
    """Open claim request on GROUP DRAFT bill.

    Returns:
        (serialized_claim_request, bill_title, recipient_member_ids_to_notify)
    """
    bill = db.scalar(
        select(Bill)
        .where(Bill.id == bill_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if bill is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền mở đợt khai phần.",
        )
    if bill.scope != "GROUP" or bill.status != "DRAFT" or not bill.group_id:
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể mở khai phần cho hóa đơn nhóm ở trạng thái nháp (DRAFT).",
        )
    if expected_version is not None and bill.version != expected_version:
        raise AppError(
            status_code=409,
            code="VERSION_CONFLICT",
            message="Hóa đơn đã thay đổi phiên bản. Vui lòng tải lại.",
            details={
                "resource_type": "BILL",
                "resource_id": bill.id,
                "current_version": bill.version,
                "expected_version": expected_version,
            },
        )

    item_count = int(
        db.scalar(select(func.count(BillItem.id)).where(BillItem.bill_id == bill.id)) or 0
    )
    if item_count < 1:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Hóa đơn phải có ít nhất một dòng hàng trước khi mở khai phần.",
        )

    existing_open = db.scalar(
        select(ClaimRequest).where(
            ClaimRequest.bill_id == bill_id,
            ClaimRequest.status == "OPEN",
        )
    )
    if existing_open is not None and existing_open.bill_content_version == bill.content_version:
        return _serialize_claim_request(db, existing_open, bill), bill.title, []

    pending_prior = db.scalar(
        select(ClaimSubmission.id).where(
            ClaimSubmission.bill_id == bill_id,
            ClaimSubmission.status == "PENDING",
        )
    )
    if pending_prior is not None and existing_open is None:
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Vui lòng duyệt hoặc từ chối hết các đề nghị đang chờ trước khi mở đợt khai phần mới.",
        )

    now = utc_now()
    if existing_open is not None:
        existing_open.status = "CLOSED"
        existing_open.closed_at = now

    cr = ClaimRequest(
        id=uuid7_str(),
        bill_id=bill.id,
        bill_content_version=bill.content_version,
        status="OPEN",
        created_at=now,
    )
    db.add(cr)
    bill.claim_status = "COLLECTING"
    bill.version += 1
    bill.updated_at = now
    db.flush()

    other_member_ids = [
        uid
        for uid in db.scalars(
            select(GroupMember.user_id).where(GroupMember.group_id == bill.group_id)
        ).all()
        if uid != current_user_id
    ]
    return _serialize_claim_request(db, cr, bill), bill.title, other_member_ids


def get_claims(db: Session, *, bill_id: str, current_user_id: str) -> dict:
    bill = db.get(Bill, bill_id)
    if bill is None or not can_view_bill(db, bill, current_user_id):
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")

    cr = db.scalar(
        select(ClaimRequest)
        .where(ClaimRequest.bill_id == bill_id)
        .order_by(ClaimRequest.created_at.desc(), ClaimRequest.id.desc())
        .limit(1)
    )
    if cr is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Hóa đơn này chưa mở yêu cầu khai phần.",
        )
    return _serialize_claim_request(db, cr, bill)


def get_claim_request_detail(
    db: Session, *, claim_request_id: str, current_user_id: str
) -> dict:
    cr = db.get(ClaimRequest, claim_request_id)
    if cr is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy yêu cầu khai phần.",
        )
    bill = db.get(Bill, cr.bill_id)
    if bill is None or not can_view_bill(db, bill, current_user_id):
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy yêu cầu khai phần.",
        )
    return _serialize_claim_request(db, cr, bill)


def submit_claim(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    bill_content_version: int,
    selected_item_ids: list[str],
    claim_request_id: str | None = None,
) -> tuple[dict, str, str, str]:
    """Submit member item selection (or empty list for 'not_used' per UC-11 3a).

    Returns:
        (serialized_claim_request, submission_id, bill_owner_id, bill_title)
    """
    bill = db.scalar(
        select(Bill)
        .where(Bill.id == bill_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if bill is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.scope != "GROUP" or not bill.group_id:
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ hóa đơn nhóm mới hỗ trợ khai phần.",
        )

    is_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == bill.group_id,
            GroupMember.user_id == current_user_id,
        )
    )
    if is_member is None:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ thành viên của nhóm mới có thể gửi đề nghị khai phần.",
        )

    if bill.status != "DRAFT":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Hóa đơn không còn ở trạng thái nháp, không thể gửi đề nghị.",
        )

    if bill_content_version != bill.content_version:
        raise AppError(
            status_code=409,
            code="CONTENT_VERSION_CONFLICT",
            message="Nội dung hóa đơn đã thay đổi. Vui lòng tải lại trước khi gửi đề nghị.",
            details={
                "current_content_version": bill.content_version,
                "expected_content_version": bill_content_version,
            },
        )

    if claim_request_id is not None:
        target_cr = db.scalar(
            select(ClaimRequest)
            .where(ClaimRequest.id == claim_request_id)
            .with_for_update()
        )
        if target_cr is None or target_cr.bill_id != bill_id:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy yêu cầu khai phần.",
            )
        if target_cr.bill_content_version != bill.content_version:
            raise AppError(
                status_code=409,
                code="CONTENT_VERSION_CONFLICT",
                message="Yêu cầu khai phần này thuộc phiên bản nội dung cũ của hóa đơn.",
                details={
                    "current_content_version": bill.content_version,
                    "expected_content_version": bill_content_version,
                },
            )
        if target_cr.status != "OPEN" or bill.claim_status != "COLLECTING":
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Đợt khai phần đã đóng, không thể gửi đề nghị.",
            )
        cr = target_cr
    else:
        if bill.claim_status != "COLLECTING":
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Đợt khai phần đã đóng, không thể gửi đề nghị.",
            )
        cr = db.scalar(
            select(ClaimRequest)
            .where(ClaimRequest.bill_id == bill_id, ClaimRequest.status == "OPEN")
            .with_for_update()
        )
        if cr is None:
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Không có yêu cầu khai phần đang mở.",
            )
        if cr.bill_content_version != bill_content_version:
            raise AppError(
                status_code=409,
                code="CONTENT_VERSION_CONFLICT",
                message="Phiên bản nội dung yêu cầu khai phần không khớp.",
            )

    valid_item_ids = set(
        db.scalars(select(BillItem.id).where(BillItem.bill_id == bill_id)).all()
    )
    unique_selected = list(dict.fromkeys(selected_item_ids))
    if not all(iid in valid_item_ids for iid in unique_selected):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Danh sách dòng hàng được chọn không thuộc hóa đơn này.",
        )

    prev_pending = db.scalars(
        select(ClaimSubmission).where(
            ClaimSubmission.bill_id == bill.id,
            ClaimSubmission.member_id == current_user_id,
            ClaimSubmission.status == "PENDING",
        )
    ).all()
    for p in prev_pending:
        p.status = "SUPERSEDED"

    submission_id = uuid7_str()
    db.add(
        ClaimSubmission(
            id=submission_id,
            claim_request_id=cr.id,
            bill_id=bill.id,
            member_id=current_user_id,
            bill_content_version=bill_content_version,
            selected_item_ids_json=json.dumps(unique_selected),
            status="PENDING",
            submitted_at=utc_now(),
        )
    )
    db.flush()
    return _serialize_claim_request(db, cr, bill), submission_id, bill.owner_id, bill.title


def _validate_review_preconditions(
    db: Session,
    *,
    bill_id: str,
    submission_id: str,
    current_user_id: str,
    expected_version: int | None,
    expected_content_version: int | None,
) -> tuple[Bill, ClaimSubmission]:
    bill = db.scalar(
        select(Bill)
        .where(Bill.id == bill_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if bill is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")

    # Strictly bill.owner_id ONLY (group owner cannot review someone else's bill per HD04 §3.3 & §4)
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền duyệt hoặc từ chối đề nghị khai phần.",
        )
    if bill.status != "DRAFT":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể xử lý đề nghị khi hóa đơn còn ở trạng thái nháp (DRAFT).",
        )
    if expected_version is not None and bill.version != expected_version:
        raise AppError(
            status_code=409,
            code="VERSION_CONFLICT",
            message="Hóa đơn đã được cập nhật từ thiết bị khác. Vui lòng tải lại.",
            details={
                "resource_type": "BILL",
                "resource_id": bill.id,
                "current_version": bill.version,
                "expected_version": expected_version,
            },
        )
    if expected_content_version is not None and bill.content_version != expected_content_version:
        raise AppError(
            status_code=409,
            code="CONTENT_VERSION_CONFLICT",
            message="Phiên bản nội dung hóa đơn đã thay đổi.",
            details={
                "current_content_version": bill.content_version,
                "expected_content_version": expected_content_version,
            },
        )

    sub = db.scalar(
        select(ClaimSubmission)
        .where(
            ClaimSubmission.id == submission_id,
            ClaimSubmission.bill_id == bill_id,
        )
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if sub is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy đề nghị khai phần.",
        )
    if sub.status != "PENDING":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Chỉ có thể xử lý đề nghị đang ở trạng thái PENDING.",
        )
    if sub.bill_content_version != bill.content_version:
        raise AppError(
            status_code=409,
            code="CONTENT_VERSION_CONFLICT",
            message="Đề nghị này thuộc phiên bản nội dung cũ của hóa đơn.",
            details={
                "current_content_version": bill.content_version,
                "submission_content_version": sub.bill_content_version,
            },
        )

    return bill, sub


def approve_submission(
    db: Session,
    *,
    bill_id: str,
    submission_id: str,
    current_user_id: str,
    expected_version: int | None = None,
    expected_content_version: int | None = None,
) -> tuple[dict, str]:
    bill, sub = _validate_review_preconditions(
        db,
        bill_id=bill_id,
        submission_id=submission_id,
        current_user_id=current_user_id,
        expected_version=expected_version,
        expected_content_version=expected_content_version,
    )

    now = utc_now()
    sub.status = "APPROVED"
    sub.reviewed_at = now
    sub.reviewed_by = current_user_id

    selected_set = set(json.loads(sub.selected_item_ids_json))
    all_items = list(
        db.scalars(
            select(BillItem)
            .where(BillItem.bill_id == bill_id)
            .order_by(BillItem.sort_order.asc(), BillItem.id.asc())
        ).all()
    )
    for item in all_items:
        existing_bids = list(
            db.scalars(
                select(ItemAllocation.beneficiary_id).where(
                    ItemAllocation.bill_item_id == item.id
                )
            ).all()
        )
        if item.id in selected_set:
            if sub.member_id in existing_bids:
                continue
            updated_bids = [*existing_bids, sub.member_id]
        else:
            if sub.member_id not in existing_bids:
                continue
            updated_bids = [b for b in existing_bids if b != sub.member_id]

        db.execute(delete(ItemAllocation).where(ItemAllocation.bill_item_id == item.id))
        db.flush()
        item.split_mode = "EQUAL"
        if updated_bids:
            shares = split_amount_vnd(item.line_total_vnd, updated_bids)
            for bid, share_vnd in shares.items():
                db.add(
                    ItemAllocation(
                        id=uuid7_str(),
                        bill_item_id=item.id,
                        beneficiary_id=bid,
                        share_amount_vnd=share_vnd,
                    )
                )

    bill.version += 1
    bill.updated_at = now
    db.flush()

    cr = db.get(ClaimRequest, sub.claim_request_id)
    return _serialize_claim_request(db, cr, bill), bill.title


def reject_submission(
    db: Session,
    *,
    bill_id: str,
    submission_id: str,
    current_user_id: str,
    reason: str,
    expected_version: int | None = None,
    expected_content_version: int | None = None,
) -> tuple[dict, str]:
    clean_reason = reason.strip()
    if not clean_reason:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Lý do từ chối không được để trống.",
        )

    bill, sub = _validate_review_preconditions(
        db,
        bill_id=bill_id,
        submission_id=submission_id,
        current_user_id=current_user_id,
        expected_version=expected_version,
        expected_content_version=expected_content_version,
    )

    now = utc_now()
    sub.status = "REJECTED"
    sub.reject_reason = clean_reason
    sub.reviewed_at = now
    sub.reviewed_by = current_user_id

    bill.version += 1
    bill.updated_at = now
    db.flush()

    cr = db.get(ClaimRequest, sub.claim_request_id)
    return _serialize_claim_request(db, cr, bill), bill.title


def build_proposal_review_out(
    claim_req_dict: dict, proposal_id: str
) -> dict:
    sub = next(
        (s for s in claim_req_dict.get("submissions", []) if s["id"] == proposal_id),
        None,
    )
    return ProposalReviewOut(
        proposal_id=proposal_id,
        bill_id=claim_req_dict["bill_id"],
        status=sub["status"] if sub else "REJECTED",
        reject_reason=sub["reject_reason"] if sub else None,
        bill_version=claim_req_dict.get("bill_version", 1),
        bill_content_version=claim_req_dict["bill_content_version"],
    ).model_dump()


def close_claim_request(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int | None = None,
) -> dict:
    bill = db.scalar(
        select(Bill)
        .where(Bill.id == bill_id)
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if bill is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền đóng đợt khai phần.",
        )
    if bill.status != "DRAFT":
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Hóa đơn không ở trạng thái nháp.",
        )
    if expected_version is not None and bill.version != expected_version:
        raise AppError(
            status_code=409,
            code="VERSION_CONFLICT",
            message="Hóa đơn đã thay đổi phiên bản. Vui lòng tải lại.",
            details={
                "resource_type": "BILL",
                "resource_id": bill.id,
                "current_version": bill.version,
                "expected_version": expected_version,
            },
        )

    cr = db.scalar(
        select(ClaimRequest)
        .where(ClaimRequest.bill_id == bill_id, ClaimRequest.status == "OPEN")
        .with_for_update()
        .execution_options(populate_existing=True)
    )
    if cr is None:
        raise AppError(
            status_code=409,
            code="INVALID_STATE_TRANSITION",
            message="Không có yêu cầu khai phần đang mở.",
        )

    now = utc_now()
    cr.status = "CLOSED"
    cr.closed_at = now
    bill.claim_status = "CLOSED"
    bill.version += 1
    bill.updated_at = now
    db.flush()
    return _serialize_claim_request(db, cr, bill)


def get_bill_id_for_claim_request(db: Session, claim_request_id: str) -> str:
    bill_id = db.scalar(
        select(ClaimRequest.bill_id).where(ClaimRequest.id == claim_request_id)
    )
    if bill_id is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy yêu cầu khai phần.",
        )
    return bill_id


def get_bill_id_for_submission(db: Session, submission_id: str) -> str:
    bill_id = db.scalar(
        select(ClaimSubmission.bill_id).where(ClaimSubmission.id == submission_id)
    )
    if bill_id is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy đề nghị khai phần.",
        )
    return bill_id


def approve_all_claims(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    expected_version: int,
    expected_content_version: int,
    expected_pending_ids: list[str] | None = None,
    close_collection: bool = True,
    confirm_bill: bool = False,
) -> tuple[dict, list[tuple[str, str]]]:
    """Duyệt hàng loạt mọi đề nghị PENDING khớp content_version, đóng và chốt nguyên tử (BE-Q2)."""
    try:
        bill = db.scalar(
            select(Bill)
            .where(Bill.id == bill_id)
            .with_for_update()
            .execution_options(populate_existing=True)
        )
        if bill is None:
            raise AppError(
                status_code=404,
                code="NOT_FOUND",
                message="Không tìm thấy hóa đơn.",
            )
        if bill.owner_id != current_user_id:
            raise AppError(
                status_code=403,
                code="FORBIDDEN",
                message="Chỉ chủ hóa đơn mới có quyền duyệt đề nghị khai phần.",
            )
        if confirm_bill and not close_collection:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Không thể chốt hóa đơn khi chưa đóng thu thập khai phần (close_collection=false).",
            )
        if bill.scope != "GROUP" or not bill.group_id:
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Chỉ hóa đơn nhóm mới hỗ trợ duyệt khai phần.",
            )
        if bill.status != "DRAFT":
            raise AppError(
                status_code=409,
                code="INVALID_STATE_TRANSITION",
                message="Chỉ có thể xử lý đề nghị khi hóa đơn còn ở trạng thái nháp (DRAFT).",
            )
        if bill.version != expected_version:
            raise AppError(
                status_code=409,
                code="VERSION_CONFLICT",
                message="Hóa đơn đã được cập nhật từ thiết bị khác. Vui lòng tải lại.",
                details={
                    "resource_type": "BILL",
                    "resource_id": bill.id,
                    "current_version": bill.version,
                    "expected_version": expected_version,
                },
            )
        if bill.content_version != expected_content_version:
            raise AppError(
                status_code=409,
                code="CONTENT_VERSION_CONFLICT",
                message="Phiên bản nội dung hóa đơn đã thay đổi.",
                details={
                    "current_content_version": bill.content_version,
                    "expected_content_version": expected_content_version,
                },
            )

        open_reqs = list(
            db.scalars(
                select(ClaimRequest)
                .where(
                    ClaimRequest.bill_id == bill.id,
                    ClaimRequest.status == "OPEN",
                )
                .order_by(ClaimRequest.id.asc())
                .with_for_update()
                .execution_options(populate_existing=True)
            ).all()
        )
        pending_subs = list(
            db.scalars(
                select(ClaimSubmission)
                .where(
                    ClaimSubmission.bill_id == bill.id,
                    ClaimSubmission.status == "PENDING",
                    ClaimSubmission.bill_content_version == bill.content_version,
                )
                .order_by(ClaimSubmission.submitted_at.asc(), ClaimSubmission.id.asc())
                .with_for_update()
                .execution_options(populate_existing=True)
            ).all()
        )

        now = utc_now()
        approved_pairs: list[tuple[str, str]] = []

        # Submitting a new selection does not increment either bill version.
        # Compare under the same bill lock used by submit_claim.
        if expected_pending_ids is not None and sorted(expected_pending_ids) != sorted(
            sub.id for sub in pending_subs
        ):
            raise AppError(
                status_code=409,
                code="VERSION_CONFLICT",
                message="Danh sách khai phần đã thay đổi. Vui lòng xem lại trước khi duyệt.",
            )

        if pending_subs:
            all_items = list(
                db.scalars(
                    select(BillItem)
                    .where(BillItem.bill_id == bill.id)
                    .order_by(BillItem.sort_order.asc(), BillItem.id.asc())
                ).all()
            )
            bids_by_item: dict[str, list[str]] = {
                item.id: list(
                    db.scalars(
                        select(ItemAllocation.beneficiary_id).where(
                            ItemAllocation.bill_item_id == item.id
                        )
                    ).all()
                )
                for item in all_items
            }
            changed_item_ids: set[str] = set()

            for sub in pending_subs:
                sub.status = "APPROVED"
                sub.reviewed_at = now
                sub.reviewed_by = current_user_id
                approved_pairs.append((sub.id, sub.member_id))

                selected_set = set(json.loads(sub.selected_item_ids_json))
                for item in all_items:
                    cur_bids = bids_by_item[item.id]
                    if item.id in selected_set:
                        if sub.member_id not in cur_bids:
                            cur_bids.append(sub.member_id)
                            changed_item_ids.add(item.id)
                    else:
                        if sub.member_id in cur_bids:
                            bids_by_item[item.id] = [
                                b for b in cur_bids if b != sub.member_id
                            ]
                            changed_item_ids.add(item.id)

            for item in all_items:
                if item.id not in changed_item_ids:
                    continue
                db.execute(
                    delete(ItemAllocation).where(
                        ItemAllocation.bill_item_id == item.id
                    )
                )
                db.flush()
                item.split_mode = "EQUAL"
                updated_bids = bids_by_item[item.id]
                if updated_bids:
                    shares = split_amount_vnd(item.line_total_vnd, updated_bids)
                    for bid, share_vnd in shares.items():
                        db.add(
                            ItemAllocation(
                                id=uuid7_str(),
                                bill_item_id=item.id,
                                beneficiary_id=bid,
                                share_amount_vnd=share_vnd,
                            )
                        )

        closed_any = False
        if close_collection:
            for cr in open_reqs:
                cr.status = "CLOSED"
                cr.closed_at = now
                closed_any = True
            if bill.claim_status == "COLLECTING" or closed_any:
                if bill.claim_status != "CLOSED":
                    closed_any = True
                bill.claim_status = "CLOSED"

            stale_pending = list(
                db.scalars(
                    select(ClaimSubmission)
                    .where(
                        ClaimSubmission.bill_id == bill.id,
                        ClaimSubmission.status == "PENDING",
                        ClaimSubmission.bill_content_version != bill.content_version,
                    )
                    .with_for_update()
                    .execution_options(populate_existing=True)
                ).all()
            )
            for stale_sub in stale_pending:
                stale_sub.status = "SUPERSEDED"

        db.flush()

        if confirm_bill:
            detail = bills_service.confirm_bill(
                db,
                bill_id=bill.id,
                current_user_id=current_user_id,
                expected_version=bill.version,
            )
            return detail, approved_pairs

        if pending_subs or closed_any:
            bill.version += 1
            bill.updated_at = now
            db.flush()

        return (
            bills_service.get_bill_detail(
                db, bill_id=bill.id, current_user_id=current_user_id
            ),
            approved_pairs,
        )
    except Exception:
        db.rollback()
        raise
