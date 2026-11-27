"""Service logic for Groups, Invitations & Claims (BE5)."""

from __future__ import annotations

import json
import uuid
from datetime import UTC, datetime

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.core.envelope import AppError
from app.features.bills.splitter import split_amount_vnd
from app.features.groups.schemas import (
    ClaimRequestOut,
    ClaimSubmissionOut,
    CreateGroupRequest,
    GroupMemberOut,
    GroupOut,
    InvitationOut,
)
from app.models import (
    Bill,
    BillItem,
    ClaimRequest,
    ClaimSubmission,
    Group,
    GroupInvitation,
    GroupMember,
    ItemAllocation,
    User,
)


def _now() -> datetime:
    return datetime.now(UTC)


def _iso(dt: datetime | None) -> str | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=UTC)
    return dt.strftime("%Y-%m-%dT%H:%M:%SZ")


def _serialize_group(db: Session, group: Group) -> dict:
    members = list(
        db.scalars(
            select(GroupMember)
            .where(GroupMember.group_id == group.id)
            .order_by(GroupMember.joined_at.asc())
        ).all()
    )
    user_ids = {m.user_id for m in members}
    users_map = {
        u.id: u
        for u in db.scalars(select(User).where(User.id.in_(user_ids))).all()
    } if user_ids else {}

    member_dtos = [
        GroupMemberOut(
            user_id=m.user_id,
            display_name=users_map[m.user_id].display_name if m.user_id in users_map else m.user_id,
            email=users_map[m.user_id].email if m.user_id in users_map else "",
            role=m.role,
            joined_at=_iso(m.joined_at) or "",
        )
        for m in members
    ]
    return GroupOut(
        id=group.id,
        name=group.name,
        description=group.description,
        owner_id=group.owner_id,
        is_archived=group.is_archived,
        version=group.version,
        created_at=_iso(group.created_at) or "",
        members=member_dtos,
    ).model_dump()


def _serialize_invitation(db: Session, inv: GroupInvitation) -> dict:
    group = db.get(Group, inv.group_id)
    inviter = db.get(User, inv.inviter_id)
    return InvitationOut(
        id=inv.id,
        group_id=inv.group_id,
        group_name=group.name if group else inv.group_id,
        inviter_id=inv.inviter_id,
        inviter_name=inviter.display_name if inviter else inv.inviter_id,
        invitee_user_id=inv.invitee_user_id,
        status=inv.status,
        created_at=_iso(inv.created_at) or "",
        responded_at=_iso(inv.responded_at),
    ).model_dump()


# ---------------------------------------------------------------------------
# Groups & Invitations
# ---------------------------------------------------------------------------


def create_group(db: Session, *, current_user_id: str, body: CreateGroupRequest) -> dict:
    now = _now()
    group_id = str(uuid.uuid4())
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
            id=str(uuid.uuid4()),
            group_id=group_id,
            user_id=current_user_id,
            role="OWNER",
            joined_at=now,
        )
    )
    db.flush()
    return _serialize_group(db, group)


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
    return [_serialize_group(db, g) for g in groups]


def get_group(db: Session, *, group_id: str, current_user_id: str) -> dict:
    group = db.get(Group, group_id)
    if group is None:
        raise AppError(status_code=404, code="GROUP_NOT_FOUND", message="Không tìm thấy nhóm.")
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
    return _serialize_group(db, group)


def invite_member(
    db: Session,
    *,
    group_id: str,
    current_user_id: str,
    invitee_user_id: str | None,
    email: str | None,
) -> dict:
    group = db.get(Group, group_id)
    if group is None:
        raise AppError(status_code=404, code="GROUP_NOT_FOUND", message="Không tìm thấy nhóm.")

    # Only group OWNER can invite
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
            status_code=400,
            code="INVALID_INVITATION",
            message="Cần cung cấp invitee_user_id hoặc email người được mời.",
        )

    if invitee is None or not invitee.is_verified:
        raise AppError(
            status_code=404,
            code="USER_NOT_FOUND",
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
        id=str(uuid.uuid4()),
        group_id=group_id,
        inviter_id=current_user_id,
        invitee_user_id=invitee.id,
        status="PENDING",
        created_at=_now(),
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
    )
    if inv is None:
        raise AppError(
            status_code=404, code="INVITATION_NOT_FOUND", message="Không tìm thấy lời mời."
        )
    if inv.invitee_user_id != current_user_id:
        raise AppError(
            status_code=403, code="FORBIDDEN", message="Bạn không phải người nhận lời mời này."
        )
    if inv.status != "PENDING":
        raise AppError(
            status_code=400,
            code="INVALID_INVITATION_STATUS",
            message="Lời mời này đã được xử lý trước đó.",
        )

    now = _now()
    inv.status = "ACCEPTED"
    inv.responded_at = now

    already_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == inv.group_id,
            GroupMember.user_id == current_user_id,
        )
    )
    if already_member is None:
        db.add(
            GroupMember(
                id=str(uuid.uuid4()),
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
    )
    if inv is None:
        raise AppError(
            status_code=404, code="INVITATION_NOT_FOUND", message="Không tìm thấy lời mời."
        )
    if inv.invitee_user_id != current_user_id:
        raise AppError(
            status_code=403, code="FORBIDDEN", message="Bạn không phải người nhận lời mời này."
        )
    if inv.status != "PENDING":
        raise AppError(
            status_code=400,
            code="INVALID_INVITATION_STATUS",
            message="Lời mời này đã được xử lý trước đó.",
        )

    inv.status = "DECLINED"
    inv.responded_at = _now()
    db.flush()
    return _serialize_invitation(db, inv)


# ---------------------------------------------------------------------------
# Claims (Khai & Duyệt phần)
# ---------------------------------------------------------------------------


def _serialize_claim_request(db: Session, cr: ClaimRequest) -> dict:
    subs = list(
        db.scalars(
            select(ClaimSubmission)
            .where(ClaimSubmission.claim_request_id == cr.id)
            .order_by(ClaimSubmission.submitted_at.desc())
        ).all()
    )
    user_ids = {s.member_id for s in subs}
    users_map = {
        u.id: u
        for u in db.scalars(select(User).where(User.id.in_(user_ids))).all()
    } if user_ids else {}

    sub_dtos = [
        ClaimSubmissionOut(
            id=s.id,
            claim_request_id=s.claim_request_id,
            bill_id=s.bill_id,
            member_id=s.member_id,
            member_name=users_map[s.member_id].display_name
            if s.member_id in users_map
            else s.member_id,
            bill_content_version=s.bill_content_version,
            selected_item_ids=json.loads(s.selected_item_ids_json),
            status=s.status,
            reject_reason=s.reject_reason,
            submitted_at=_iso(s.submitted_at) or "",
            reviewed_at=_iso(s.reviewed_at),
            reviewed_by=s.reviewed_by,
        )
        for s in subs
    ]
    return ClaimRequestOut(
        id=cr.id,
        bill_id=cr.bill_id,
        bill_content_version=cr.bill_content_version,
        status=cr.status,
        created_at=_iso(cr.created_at) or "",
        closed_at=_iso(cr.closed_at),
        submissions=sub_dtos,
    ).model_dump()


def open_claim_request(db: Session, *, bill_id: str, current_user_id: str) -> dict:
    bill = db.scalar(select(Bill).where(Bill.id == bill_id).with_for_update())
    if bill is None:
        raise AppError(status_code=404, code="BILL_NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền mở đợt khai phần.",
        )
    if bill.scope != "GROUP" or bill.status != "DRAFT":
        raise AppError(
            status_code=400,
            code="INVALID_BILL_STATUS",
            message="Chỉ có thể mở khai phần cho hóa đơn nhóm ở trạng thái nháp (DRAFT).",
        )

    existing_open = db.scalar(
        select(ClaimRequest).where(
            ClaimRequest.bill_id == bill_id, ClaimRequest.status == "OPEN"
        )
    )
    if existing_open is not None:
        return _serialize_claim_request(db, existing_open)

    cr = ClaimRequest(
        id=str(uuid.uuid4()),
        bill_id=bill.id,
        bill_content_version=bill.content_version,
        status="OPEN",
        created_at=_now(),
    )
    db.add(cr)
    bill.claim_status = "COLLECTING"
    bill.version += 1
    bill.updated_at = _now()
    db.flush()
    return _serialize_claim_request(db, cr)


def get_claims(db: Session, *, bill_id: str, current_user_id: str) -> dict:
    bill = db.get(Bill, bill_id)
    if bill is None:
        raise AppError(status_code=404, code="BILL_NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.owner_id != current_user_id and (
        not bill.group_id
        or db.scalar(
            select(GroupMember.id).where(
                GroupMember.group_id == bill.group_id,
                GroupMember.user_id == current_user_id,
            )
        )
        is None
    ):
        raise AppError(
            status_code=403, code="FORBIDDEN", message="Bạn không có quyền xem khai phần."
        )

    cr = db.scalar(
        select(ClaimRequest)
        .where(ClaimRequest.bill_id == bill_id)
        .order_by(ClaimRequest.created_at.desc())
        .limit(1)
    )
    if cr is None:
        raise AppError(
            status_code=404,
            code="CLAIM_REQUEST_NOT_FOUND",
            message="Hóa đơn này chưa mở yêu cầu khai phần.",
        )
    return _serialize_claim_request(db, cr)


def submit_claim(
    db: Session,
    *,
    bill_id: str,
    current_user_id: str,
    bill_content_version: int,
    selected_item_ids: list[str],
) -> dict:
    bill = db.scalar(select(Bill).where(Bill.id == bill_id).with_for_update())
    if bill is None:
        raise AppError(status_code=404, code="BILL_NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.scope != "GROUP" or not bill.group_id:
        raise AppError(
            status_code=400, code="INVALID_BILL_SCOPE", message="Chỉ hóa đơn nhóm mới hỗ trợ khai phần."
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

    if bill.status != "DRAFT" or bill.claim_status != "COLLECTING":
        raise AppError(
            status_code=400,
            code="CLAIM_CLOSED",
            message="Đợt khai phần đã đóng hoặc hóa đơn đã xác nhận, không thể gửi đề nghị.",
        )

    cr = db.scalar(
        select(ClaimRequest)
        .where(ClaimRequest.bill_id == bill_id, ClaimRequest.status == "OPEN")
        .with_for_update()
    )
    if cr is None:
        raise AppError(
            status_code=400,
            code="CLAIM_CLOSED",
            message="Không có yêu cầu khai phần đang mở.",
        )

    if bill_content_version != bill.content_version:
        raise AppError(
            status_code=409,
            code="CONTENT_VERSION_CONFLICT",
            message="Nội dung hóa đơn đã thay đổi. Vui lòng tải lại trước khi gửi đề nghị.",
            details={
                "current_content_version": bill.content_version,
                "submitted_content_version": bill_content_version,
            },
        )

    valid_item_ids = set(
        db.scalars(select(BillItem.id).where(BillItem.bill_id == bill_id)).all()
    )
    unique_selected = list(dict.fromkeys(selected_item_ids))
    if not all(iid in valid_item_ids for iid in unique_selected):
        raise AppError(
            status_code=400,
            code="INVALID_ITEM_ID",
            message="Danh sách dòng hàng được chọn không thuộc hóa đơn này.",
        )

    # Supersede previous PENDING submissions by this member on this claim_request
    prev_pending = db.scalars(
        select(ClaimSubmission).where(
            ClaimSubmission.claim_request_id == cr.id,
            ClaimSubmission.member_id == current_user_id,
            ClaimSubmission.status == "PENDING",
        )
    ).all()
    for p in prev_pending:
        p.status = "SUPERSEDED"

    db.add(
        ClaimSubmission(
            id=str(uuid.uuid4()),
            claim_request_id=cr.id,
            bill_id=bill.id,
            member_id=current_user_id,
            bill_content_version=bill_content_version,
            selected_item_ids_json=json.dumps(unique_selected),
            status="PENDING",
            submitted_at=_now(),
        )
    )
    db.flush()
    return _serialize_claim_request(db, cr)


def approve_submission(
    db: Session,
    *,
    bill_id: str,
    submission_id: str,
    current_user_id: str,
) -> dict:
    bill = db.scalar(select(Bill).where(Bill.id == bill_id).with_for_update())
    if bill is None:
        raise AppError(status_code=404, code="BILL_NOT_FOUND", message="Không tìm thấy hóa đơn.")

    # IMPORTANT: Only bill.owner_id can approve; group.owner_id cannot approve someone else's bill!
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền duyệt đề nghị khai phần.",
        )
    if bill.status != "DRAFT":
        raise AppError(
            status_code=400,
            code="INVALID_BILL_STATUS",
            message="Chỉ có thể duyệt đề nghị khi hóa đơn còn ở trạng thái nháp (DRAFT).",
        )

    sub = db.scalar(
        select(ClaimSubmission)
        .where(
            ClaimSubmission.id == submission_id,
            ClaimSubmission.bill_id == bill_id,
        )
        .with_for_update()
    )
    if sub is None:
        raise AppError(
            status_code=404, code="SUBMISSION_NOT_FOUND", message="Không tìm thấy đề nghị khai phần."
        )
    if sub.status != "PENDING":
        raise AppError(
            status_code=400,
            code="INVALID_SUBMISSION_STATUS",
            message="Chỉ có thể duyệt đề nghị đang ở trạng thái PENDING.",
        )
    if sub.bill_content_version != bill.content_version:
        raise AppError(
            status_code=409,
            code="CONTENT_VERSION_CONFLICT",
            message="Đề nghị này thuộc phiên bản nội dung cũ của hóa đơn.",
        )

    now = _now()
    sub.status = "APPROVED"
    sub.reviewed_at = now
    sub.reviewed_by = current_user_id

    # Add member to item_allocations for each selected item and re-split deterministically
    selected_ids = json.loads(sub.selected_item_ids_json)
    items = list(
        db.scalars(
            select(BillItem).where(BillItem.bill_id == bill_id, BillItem.id.in_(selected_ids))
        ).all()
    )
    for item in items:
        existing_bids = list(
            db.scalars(
                select(ItemAllocation.beneficiary_id).where(
                    ItemAllocation.bill_item_id == item.id
                )
            ).all()
        )
        if sub.member_id not in existing_bids:
            existing_bids.append(sub.member_id)
        shares = split_amount_vnd(item.line_total_vnd, existing_bids)
        db.execute(delete(ItemAllocation).where(ItemAllocation.bill_item_id == item.id))
        db.flush()
        for bid, share_vnd in shares.items():
            db.add(
                ItemAllocation(
                    id=str(uuid.uuid4()),
                    bill_item_id=item.id,
                    beneficiary_id=bid,
                    share_amount_vnd=share_vnd,
                )
            )

    bill.version += 1
    bill.updated_at = now
    db.flush()

    cr = db.get(ClaimRequest, sub.claim_request_id)
    return _serialize_claim_request(db, cr)


def reject_submission(
    db: Session,
    *,
    bill_id: str,
    submission_id: str,
    current_user_id: str,
    reason: str,
) -> dict:
    bill = db.scalar(select(Bill).where(Bill.id == bill_id).with_for_update())
    if bill is None:
        raise AppError(status_code=404, code="BILL_NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền từ chối đề nghị khai phần.",
        )

    sub = db.scalar(
        select(ClaimSubmission)
        .where(
            ClaimSubmission.id == submission_id,
            ClaimSubmission.bill_id == bill_id,
        )
        .with_for_update()
    )
    if sub is None:
        raise AppError(
            status_code=404, code="SUBMISSION_NOT_FOUND", message="Không tìm thấy đề nghị khai phần."
        )
    if sub.status != "PENDING":
        raise AppError(
            status_code=400,
            code="INVALID_SUBMISSION_STATUS",
            message="Chỉ có thể từ chối đề nghị đang ở trạng thái PENDING.",
        )

    sub.status = "REJECTED"
    sub.reject_reason = reason
    sub.reviewed_at = _now()
    sub.reviewed_by = current_user_id
    db.flush()

    cr = db.get(ClaimRequest, sub.claim_request_id)
    return _serialize_claim_request(db, cr)


def close_claim_request(db: Session, *, bill_id: str, current_user_id: str) -> dict:
    bill = db.scalar(select(Bill).where(Bill.id == bill_id).with_for_update())
    if bill is None:
        raise AppError(status_code=404, code="BILL_NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if bill.owner_id != current_user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền đóng đợt khai phần.",
        )

    cr = db.scalar(
        select(ClaimRequest)
        .where(ClaimRequest.bill_id == bill_id, ClaimRequest.status == "OPEN")
        .with_for_update()
    )
    if cr is None:
        raise AppError(
            status_code=400,
            code="CLAIM_CLOSED",
            message="Không có yêu cầu khai phần đang mở.",
        )

    now = _now()
    cr.status = "CLOSED"
    cr.closed_at = now
    bill.claim_status = "CLOSED"
    bill.version += 1
    bill.updated_at = now
    db.flush()
    return _serialize_claim_request(db, cr)


def get_bill_id_for_claim_request(db: Session, claim_request_id: str) -> str:
    cr = db.get(ClaimRequest, claim_request_id)
    if cr is None:
        raise AppError(
            status_code=404,
            code="CLAIM_REQUEST_NOT_FOUND",
            message="Không tìm thấy yêu cầu khai phần.",
        )
    return cr.bill_id


def get_bill_id_for_submission(db: Session, submission_id: str) -> str:
    sub = db.get(ClaimSubmission, submission_id)
    if sub is None:
        raise AppError(
            status_code=404,
            code="SUBMISSION_NOT_FOUND",
            message="Không tìm thấy đề nghị khai phần.",
        )
    return sub.bill_id
