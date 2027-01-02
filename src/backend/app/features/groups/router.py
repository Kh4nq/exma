"""FastAPI routers for Groups, Invitations & Claims (BE5) per HD04."""

from __future__ import annotations

from fastapi import APIRouter, BackgroundTasks, Body, Depends, Header, Request
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.envelope import AppError, ok_response
from app.core.idempotency import check_idempotency, save_idempotency_record
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.groups import service
from app.features.groups.schemas import (
    ApproveAllClaimsRequest,
    ApproveClaimRequest,
    ClaimVersionRequest,
    CreateGroupRequest,
    InviteMemberRequest,
    JoinGroupByCodeRequest,
    RejectClaimRequest,
    RespondInvitationRequest,
    ReviewProposalRequest,
    SubmitClaimRequest,
    UpdateGroupRequest,
)
from app.features.notifications.service import (
    NotificationEvent,
    dispatch_fcm_background,
    persist_notifications,
)
from app.models import (
    Bill,
    ClaimRequest,
    ClaimSubmission,
    Group,
    GroupInvitation,
    GroupMember,
    User,
)

groups_router = APIRouter(prefix="/groups", tags=["Groups"])
invitations_router = APIRouter(prefix="/invitations", tags=["Invitations"])
claims_router = APIRouter(prefix="/bills", tags=["Claims"])
claim_requests_router = APIRouter(prefix="/claim-requests", tags=["Claims"])
claim_proposals_router = APIRouter(prefix="/claim-proposals", tags=["Claims"])


def _authorize_group_owner(db: Session, group_id: str, user_id: str) -> None:
    owner_id = db.scalar(select(Group.owner_id).where(Group.id == group_id))
    if owner_id is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")
    if owner_id != user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ nhóm mới có quyền thực hiện thao tác này.",
        )


def _authorize_group_member(db: Session, group_id: str, user_id: str) -> None:
    exists = db.scalar(select(Group.id).where(Group.id == group_id))
    if exists is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy nhóm.")
    is_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == user_id,
        )
    )
    if is_member is None:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không phải thành viên của nhóm này.",
        )


def _authorize_invitee(db: Session, invitation_id: str, user_id: str) -> None:
    invitee_id = db.scalar(
        select(GroupInvitation.invitee_user_id).where(
            GroupInvitation.id == invitation_id
        )
    )
    if invitee_id is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy lời mời.")
    if invitee_id != user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Bạn không phải người nhận lời mời này.",
        )


def _authorize_bill_owner(db: Session, bill_id: str, user_id: str) -> None:
    owner_id = db.scalar(select(Bill.owner_id).where(Bill.id == bill_id))
    if owner_id is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")
    if owner_id != user_id:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ chủ hóa đơn mới có quyền thực hiện thao tác này.",
        )


def _authorize_group_member_for_bill(db: Session, bill_id: str, user_id: str) -> None:
    group_id = db.scalar(select(Bill.group_id).where(Bill.id == bill_id))
    if group_id is None:
        raise AppError(status_code=404, code="NOT_FOUND", message="Không tìm thấy hóa đơn.")
    is_member = db.scalar(
        select(GroupMember.id).where(
            GroupMember.group_id == group_id,
            GroupMember.user_id == user_id,
        )
    )
    if is_member is None:
        raise AppError(
            status_code=403,
            code="FORBIDDEN",
            message="Chỉ thành viên của nhóm mới có thể gửi đề nghị khai phần.",
        )


def _authorize_claim_request_member(
    db: Session, claim_request_id: str, user_id: str
) -> None:
    bill_id = db.scalar(
        select(ClaimRequest.bill_id).where(ClaimRequest.id == claim_request_id)
    )
    if bill_id is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy yêu cầu khai phần.",
        )
    _authorize_group_member_for_bill(db, bill_id, user_id)


def _authorize_proposal_owner(db: Session, proposal_id: str, user_id: str) -> None:
    bill_id = db.scalar(
        select(ClaimSubmission.bill_id).where(ClaimSubmission.id == proposal_id)
    )
    if bill_id is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy đề nghị khai phần.",
        )
    _authorize_bill_owner(db, bill_id, user_id)


@groups_router.post("", status_code=201)
def create_group(
    body: CreateGroupRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
    )
    if cached is not None:
        return cached

    data = service.create_group(db, current_user_id=current_user.id, body=body)
    resp = ok_response(data, request, status_code=201)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@groups_router.get("")
def list_groups(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_my_groups(db, current_user_id=current_user.id)
    return ok_response({"items": data}, request)


@groups_router.post("/join-by-code")
def join_group_by_code(
    body: JoinGroupByCodeRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: service.authorize_join_code_replay(
            db, code=body.code, user_id=current_user.id
        ),
    )
    if cached is not None:
        return cached

    data = service.join_group_by_code(
        db,
        code=body.code,
        current_user_id=current_user.id,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@groups_router.post("/{group_id}/invite-code")
def generate_group_invite_code(
    group_id: str,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = {"group_id": group_id, "action": "INVITE_CODE"}
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_group_owner(db, group_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.get_or_create_invite_code(
        db,
        group_id=group_id,
        current_user_id=current_user.id,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@groups_router.get("/{group_id}")
def get_group(
    group_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_group(db, group_id=group_id, current_user_id=current_user.id)
    return ok_response(data, request)


@groups_router.patch("/{group_id}")
def update_group(
    group_id: str,
    body: UpdateGroupRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_group_owner(db, group_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.update_group(
        db,
        group_id=group_id,
        current_user_id=current_user.id,
        body=body,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@groups_router.post("/{group_id}/invitations", status_code=201)
def invite_member(
    group_id: str,
    body: InviteMemberRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_group_owner(db, group_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.invite_member(
        db,
        group_id=group_id,
        current_user_id=current_user.id,
        invitee_user_id=body.invitee_user_id,
        email=str(body.email) if body.email else None,
    )
    resp = ok_response(data, request, status_code=201)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    events = [
        NotificationEvent(
            user_id=data["invitee_user_id"],
            event_type="GROUP_INVITATION",
            resource_type="INVITATION",
            resource_id=data["id"],
            event_dedup_key=f"group_invite:{data['id']}",
            title="Lời mời tham gia nhóm",
            body=f"{data['inviter_name']} đã mời bạn tham gia nhóm {data['group_name']}.",
        )
    ]
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@groups_router.post("/{group_id}/leave")
def leave_group(
    group_id: str,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = {"group_id": group_id, "action": "LEAVE"}
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_group_member(db, group_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.leave_group(
        db,
        group_id=group_id,
        current_user_id=current_user.id,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    saved_events = []
    if not data["group_archived"] and data["owner_id"] != current_user.id:
        saved_events = persist_notifications(
            db,
            [
                NotificationEvent(
                    user_id=data["owner_id"],
                    event_type="GROUP_MEMBER_LEFT",
                    resource_type="GROUP",
                    resource_id=group_id,
                    event_dedup_key=(
                        f"group_left:{group_id}:{current_user.id}:{data['group_version']}"
                    ),
                    title="Thành viên đã rời nhóm",
                    body=(
                        f"{current_user.display_name} đã rời nhóm {data['group_name']}."
                    ),
                )
            ],
        )
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@groups_router.delete("/{group_id}/members/{member_user_id}")
def remove_member(
    group_id: str,
    member_user_id: str,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = {"group_id": group_id, "member_user_id": member_user_id}
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_group_owner(db, group_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.remove_member(
        db,
        group_id=group_id,
        current_user_id=current_user.id,
        member_user_id=member_user_id,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    saved_events = persist_notifications(
        db,
        [
            NotificationEvent(
                user_id=member_user_id,
                event_type="GROUP_MEMBER_REMOVED",
                resource_type="GROUP",
                resource_id=group_id,
                event_dedup_key=(
                    f"group_removed:{group_id}:{member_user_id}:{data['version']}"
                ),
                title="Bạn đã được gỡ khỏi nhóm",
                body=f"Chủ nhóm đã gỡ bạn khỏi nhóm {data['name']}.",
            )
        ],
    )
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@invitations_router.get("/incoming")
@invitations_router.get("")
def list_invitations(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_my_invitations(db, current_user_id=current_user.id)
    return ok_response({"items": data}, request)


@invitations_router.post("/{invitation_id}/respond")
def respond_invitation(
    invitation_id: str,
    body: RespondInvitationRequest,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_invitee(db, invitation_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.respond_invitation(
        db,
        invitation_id=invitation_id,
        current_user_id=current_user.id,
        action=body.action,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@invitations_router.post("/{invitation_id}/accept")
def accept_invitation(
    invitation_id: str,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=None,
        authorize=lambda: _authorize_invitee(db, invitation_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.accept_invitation(
        db, invitation_id=invitation_id, current_user_id=current_user.id
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@invitations_router.post("/{invitation_id}/decline")
def decline_invitation(
    invitation_id: str,
    request: Request,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=None,
        authorize=lambda: _authorize_invitee(db, invitation_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.decline_invitation(
        db, invitation_id=invitation_id, current_user_id=current_user.id
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


# ---------------------------------------------------------------------------
# Claims
# ---------------------------------------------------------------------------


@claims_router.post("/{bill_id}/claim-requests")
@claims_router.post("/{bill_id}/claim-request")
def open_claim_request(
    bill_id: str,
    request: Request,
    background_tasks: BackgroundTasks,
    body: ClaimVersionRequest | None = Body(default=None),
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json") if body is not None else None
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data, bill_title, recipient_ids = service.open_claim_request(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version if body else None,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    events = [
        NotificationEvent(
            user_id=uid,
            event_type="CLAIM_REQUEST_OPENED",
            resource_type="CLAIM_REQUEST",
            resource_id=data["id"],
            event_dedup_key=f"claim_request_opened:{data['id']}:{uid}",
            title="Yêu cầu chọn món mới",
            body=f"Chủ hóa đơn đã mở yêu cầu chọn món cho \"{bill_title}\".",
        )
        for uid in recipient_ids
    ]
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@claims_router.get("/{bill_id}/claims")
def get_claims(
    bill_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_claims(db, bill_id=bill_id, current_user_id=current_user.id)
    return ok_response(data, request)


@claims_router.post("/{bill_id}/claims/submit", status_code=201)
def submit_claim(
    bill_id: str,
    body: SubmitClaimRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_group_member_for_bill(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data, sub_id, owner_id, bill_title = service.submit_claim(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        bill_content_version=body.expected_content_version,
        selected_item_ids=body.selected_item_ids,
    )
    resp = ok_response(data, request, status_code=201)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    events = (
        [
            NotificationEvent(
                user_id=owner_id,
                event_type="CLAIM_SUBMITTED",
                resource_type="BILL",
                resource_id=bill_id,
                event_dedup_key=f"claim_submitted:{sub_id}",
                title="Có đề nghị khai phần mới",
                body=f"{current_user.display_name} đã gửi phần dùng cho \"{bill_title}\".",
            )
        ]
        if owner_id != current_user.id
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@claims_router.post("/{bill_id}/claims/{submission_id}/approve")
def approve_submission(
    bill_id: str,
    submission_id: str,
    request: Request,
    background_tasks: BackgroundTasks,
    body: ApproveClaimRequest | None = Body(default=None),
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json") if body is not None else None
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data, bill_title = service.approve_submission(
        db,
        bill_id=bill_id,
        submission_id=submission_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version if body else None,
        expected_content_version=body.expected_content_version if body else None,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    sub = next((s for s in data.get("submissions", []) if s["id"] == submission_id), None)
    events = (
        [
            NotificationEvent(
                user_id=sub["member_id"],
                event_type="CLAIM_APPROVED",
                resource_type="BILL",
                resource_id=bill_id,
                event_dedup_key=f"claim_approved:{submission_id}",
                title="Đề nghị khai phần được duyệt",
                body=f"Chủ hóa đơn đã duyệt phần bạn khai trên \"{bill_title}\".",
            )
        ]
        if sub and sub["member_id"] != current_user.id
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@claims_router.post("/{bill_id}/claims/approve-all")
def approve_all_claims(
    bill_id: str,
    body: ApproveAllClaimsRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json", exclude_none=True)
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data, approved_pairs = service.approve_all_claims(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version,
        expected_content_version=body.expected_content_version,
        expected_pending_ids=body.expected_pending_ids,
        close_collection=body.close_collection,
        confirm_bill=body.confirm_bill,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    events = [
        NotificationEvent(
            user_id=member_id,
            event_type="CLAIM_APPROVED",
            resource_type="BILL",
            resource_id=bill_id,
            event_dedup_key=f"claim_approved:{sub_id}",
            title="Đề nghị khai phần được duyệt",
            body=f"Chủ hóa đơn đã duyệt phần bạn khai trên \"{data['title']}\".",
        )
        for sub_id, member_id in approved_pairs
        if member_id != current_user.id
    ]
    if body.confirm_bill and data.get("status") == "CONFIRMED":
        notify_targets = {
            *(ob["debtor_id"] for ob in data.get("obligations", [])),
            data["payer_id"],
        } - {current_user.id}
        events.extend(
            NotificationEvent(
                user_id=target_uid,
                event_type="BILL_CONFIRMED",
                resource_type="BILL",
                resource_id=bill_id,
                event_dedup_key=(
                    f"bill_confirmed:{bill_id}:{target_uid}:v{data['version']}"
                ),
                title="Có hóa đơn mới được xác nhận",
                body=f"Hóa đơn \"{data['title']}\" đã được xác nhận.",
            )
            for target_uid in sorted(notify_targets)
        )
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@claims_router.post("/{bill_id}/claims/{submission_id}/reject")
def reject_submission(
    bill_id: str,
    submission_id: str,
    body: RejectClaimRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data, bill_title = service.reject_submission(
        db,
        bill_id=bill_id,
        submission_id=submission_id,
        current_user_id=current_user.id,
        reason=body.reason,
        expected_version=body.expected_version,
        expected_content_version=body.expected_content_version,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    sub = next((s for s in data.get("submissions", []) if s["id"] == submission_id), None)
    events = (
        [
            NotificationEvent(
                user_id=sub["member_id"],
                event_type="CLAIM_REJECTED",
                resource_type="CLAIM_REQUEST",
                resource_id=sub["claim_request_id"],
                event_dedup_key=f"claim_rejected:{submission_id}",
                title="Yêu cầu chọn lại phần dùng",
                body=(
                    f"Chủ hóa đơn yêu cầu chọn lại phần trên \"{bill_title}\": "
                    f"{body.reason}"
                ),
            )
        ]
        if sub and sub["member_id"] != current_user.id
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@claims_router.post("/{bill_id}/claim-requests/close")
@claims_router.post("/{bill_id}/claim-request/close")
def close_claim_request(
    bill_id: str,
    request: Request,
    body: ClaimVersionRequest | None = Body(default=None),
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json") if body is not None else None
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_bill_owner(db, bill_id, current_user.id),
    )
    if cached is not None:
        return cached

    data = service.close_claim_request(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        expected_version=body.expected_version if body else None,
    )
    resp = ok_response(data, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    db.commit()
    return resp


@claim_requests_router.get("/{claim_request_id}")
def get_claim_request(
    claim_request_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_claim_request_detail(
        db,
        claim_request_id=claim_request_id,
        current_user_id=current_user.id,
    )
    return ok_response(data, request)


@claim_requests_router.post("/{claim_request_id}/proposals", status_code=201)
def submit_claim_by_request_id(
    claim_request_id: str,
    body: SubmitClaimRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_claim_request_member(
            db, claim_request_id, current_user.id
        ),
    )
    if cached is not None:
        return cached

    bill_id = service.get_bill_id_for_claim_request(db, claim_request_id)
    data, sub_id, owner_id, bill_title = service.submit_claim(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        bill_content_version=body.expected_content_version,
        selected_item_ids=body.selected_item_ids,
        claim_request_id=claim_request_id,
    )
    resp = ok_response(data, request, status_code=201)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )
    events = (
        [
            NotificationEvent(
                user_id=owner_id,
                event_type="CLAIM_SUBMITTED",
                resource_type="BILL",
                resource_id=bill_id,
                event_dedup_key=f"claim_submitted:{sub_id}",
                title="Có đề nghị khai phần mới",
                body=f"{current_user.display_name} đã gửi phần dùng cho \"{bill_title}\".",
            )
        ]
        if owner_id != current_user.id
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp


@claim_proposals_router.post("/{proposal_id}/review")
def review_proposal(
    proposal_id: str,
    body: ReviewProposalRequest,
    request: Request,
    background_tasks: BackgroundTasks,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    payload = body.model_dump(mode="json")
    cached, req_hash = check_idempotency(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        payload=payload,
        authorize=lambda: _authorize_proposal_owner(db, proposal_id, current_user.id),
    )
    if cached is not None:
        return cached

    bill_id = service.get_bill_id_for_submission(db, proposal_id)
    if body.action == "APPROVE":
        cr_data, bill_title = service.approve_submission(
            db,
            bill_id=bill_id,
            submission_id=proposal_id,
            current_user_id=current_user.id,
            expected_version=body.expected_version,
            expected_content_version=body.expected_content_version,
        )
        ev_type = "CLAIM_APPROVED"
        ev_res_type = "BILL"
        ev_res_id = bill_id
        ev_title = "Đề nghị khai phần được duyệt"
        ev_body = f"Chủ hóa đơn đã duyệt phần bạn khai trên \"{bill_title}\"."
    else:
        reason = (body.reject_reason or "").strip()
        if not reason:
            raise AppError(
                status_code=422,
                code="VALIDATION_ERROR",
                message="Lý do từ chối không được để trống.",
            )
        cr_data, bill_title = service.reject_submission(
            db,
            bill_id=bill_id,
            submission_id=proposal_id,
            current_user_id=current_user.id,
            reason=reason,
            expected_version=body.expected_version,
            expected_content_version=body.expected_content_version,
        )
        ev_type = "CLAIM_REJECTED"
        ev_res_type = "CLAIM_REQUEST"
        ev_res_id = cr_data["id"]
        ev_title = "Yêu cầu chọn lại phần dùng"
        ev_body = f"Chủ hóa đơn yêu cầu chọn lại phần trên \"{bill_title}\": {reason}"

    review_out = service.build_proposal_review_out(cr_data, proposal_id)
    resp = ok_response(review_out, request)
    save_idempotency_record(
        db,
        actor_user_id=current_user.id,
        request=request,
        idempotency_key=idempotency_key,
        request_hash=req_hash,
        response=resp,
    )

    sub = next((s for s in cr_data.get("submissions", []) if s["id"] == proposal_id), None)
    events = (
        [
            NotificationEvent(
                user_id=sub["member_id"],
                event_type=ev_type,
                resource_type=ev_res_type,
                resource_id=ev_res_id,
                event_dedup_key=f"{ev_type.lower()}:{proposal_id}",
                title=ev_title,
                body=ev_body,
            )
        ]
        if sub and sub["member_id"] != current_user.id
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    if saved_events:
        background_tasks.add_task(dispatch_fcm_background, saved_events)
    return resp
