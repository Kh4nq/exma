"""FastAPI routers for Groups, Invitations & Claims (BE5)."""

from __future__ import annotations

from fastapi import APIRouter, Depends, Request
from sqlalchemy.orm import Session

from app.core.envelope import ok_response
from app.database import get_db
from app.features.auth.deps import get_current_user
from app.features.groups import service
from app.features.groups.schemas import (
    CreateGroupRequest,
    InviteMemberRequest,
    RejectClaimRequest,
    SubmitClaimRequest,
)
from app.features.notifications.service import (
    NotificationEvent,
    dispatch_fcm_post_commit,
    persist_notifications,
)
from app.models import User

groups_router = APIRouter(prefix="/groups", tags=["Groups"])
invitations_router = APIRouter(prefix="/invitations", tags=["Invitations"])
claims_router = APIRouter(prefix="/bills", tags=["Claims"])


@groups_router.post("", status_code=201)
def create_group(
    body: CreateGroupRequest,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.create_group(db, current_user_id=current_user.id, body=body)
    db.commit()
    return ok_response(data, request, status_code=201)


@groups_router.get("")
def list_groups(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_my_groups(db, current_user_id=current_user.id)
    return ok_response(data, request)


@groups_router.get("/{group_id}")
def get_group(
    group_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.get_group(db, group_id=group_id, current_user_id=current_user.id)
    return ok_response(data, request)


@groups_router.post("/{group_id}/invitations", status_code=201)
def invite_member(
    group_id: str,
    body: InviteMemberRequest,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.invite_member(
        db,
        group_id=group_id,
        current_user_id=current_user.id,
        invitee_user_id=body.invitee_user_id,
        email=str(body.email) if body.email else None,
    )
    events = [
        NotificationEvent(
            user_id=data["invitee_user_id"],
            event_type="GROUP_INVITATION",
            resource_type="GROUP",
            resource_id=group_id,
            event_dedup_key=f"group_invite:{data['id']}",
            title="Lời mời tham gia nhóm",
            body=f"{data['inviter_name']} đã mời bạn tham gia nhóm {data['group_name']}.",
        )
    ]
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return ok_response(data, request, status_code=201)


@invitations_router.get("")
def list_invitations(
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.list_my_invitations(db, current_user_id=current_user.id)
    return ok_response(data, request)


@invitations_router.post("/{invitation_id}/accept")
def accept_invitation(
    invitation_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.accept_invitation(
        db, invitation_id=invitation_id, current_user_id=current_user.id
    )
    db.commit()
    return ok_response(data, request)


@invitations_router.post("/{invitation_id}/decline")
def decline_invitation(
    invitation_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.decline_invitation(
        db, invitation_id=invitation_id, current_user_id=current_user.id
    )
    db.commit()
    return ok_response(data, request)


# ---------------------------------------------------------------------------
# Claims
# ---------------------------------------------------------------------------


@claims_router.post("/{bill_id}/claim-request")
def open_claim_request(
    bill_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.open_claim_request(
        db, bill_id=bill_id, current_user_id=current_user.id
    )
    db.commit()
    return ok_response(data, request)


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
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.submit_claim(
        db,
        bill_id=bill_id,
        current_user_id=current_user.id,
        bill_content_version=body.bill_content_version,
        selected_item_ids=body.selected_item_ids,
    )
    db.commit()
    return ok_response(data, request, status_code=201)


@claims_router.post("/{bill_id}/claims/{submission_id}/approve")
def approve_submission(
    bill_id: str,
    submission_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.approve_submission(
        db,
        bill_id=bill_id,
        submission_id=submission_id,
        current_user_id=current_user.id,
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
                body="Chủ hóa đơn đã duyệt phần bạn khai.",
            )
        ]
        if sub
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return ok_response(data, request)


@claims_router.post("/{bill_id}/claims/{submission_id}/reject")
def reject_submission(
    bill_id: str,
    submission_id: str,
    body: RejectClaimRequest,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.reject_submission(
        db,
        bill_id=bill_id,
        submission_id=submission_id,
        current_user_id=current_user.id,
        reason=body.reason,
    )
    sub = next((s for s in data.get("submissions", []) if s["id"] == submission_id), None)
    events = (
        [
            NotificationEvent(
                user_id=sub["member_id"],
                event_type="CLAIM_REJECTED",
                resource_type="BILL",
                resource_id=bill_id,
                event_dedup_key=f"claim_rejected:{submission_id}",
                title="Đề nghị khai phần bị từ chối",
                body="Chủ hóa đơn đã từ chối đề nghị khai phần của bạn.",
            )
        ]
        if sub
        else []
    )
    saved_events = persist_notifications(db, events)
    db.commit()
    dispatch_fcm_post_commit(db, saved_events)
    return ok_response(data, request)


@claims_router.post("/{bill_id}/claim-request/close")
def close_claim_request(
    bill_id: str,
    request: Request,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    data = service.close_claim_request(
        db, bill_id=bill_id, current_user_id=current_user.id
    )
    db.commit()
    return ok_response(data, request)
