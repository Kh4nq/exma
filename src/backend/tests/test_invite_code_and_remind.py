"""Real PostgreSQL 16 integration & concurrency tests for BE-K2:
- POST /api/v1/groups/{group_id}/invite-code
- POST /api/v1/groups/join-by-code
- POST /api/v1/debts/remind
"""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.core.errors import AppError
from app.features.groups import service as group_service
from app.features.notifications import service as notif_service
from app.features.notifications.schemas import DebtRemindRequest
from app.models import (
    DebtReminder,
    Group,
    GroupInvitation,
    GroupInviteCode,
    GroupMember,
    Notification,
)
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)

ALLOWED_CODE_CHARS = set("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
FORBIDDEN_CODE_CHARS = set("01IO")


def _create_group(client: TestClient, owner_token: str, *, name: str = "Nhóm Du Lịch") -> dict:
    return assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(owner_token),
            json={"name": name, "description": "Nhóm test BE-K2"},
        ),
        201,
    )


def _create_confirmed_bill(
    client: TestClient,
    payer_token: str,
    *,
    title: str,
    amount_vnd: int,
    beneficiary_ids: list[str],
    scope: str = "DIRECT",
    group_id: str | None = None,
) -> dict:
    payload: dict = {
        "title": title,
        "purchase_date": "2026-12-16",
        "scope": scope,
        "items": [
            {
                "name": title,
                "unit": "phần",
                "unit_price_vnd": amount_vnd,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": beneficiary_ids,
            }
        ],
    }
    if group_id is not None:
        payload["group_id"] = group_id

    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(payer_token),
            json=payload,
        ),
        201,
    )
    return assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(payer_token),
            json={"expected_version": draft["version"]},
        ),
        200,
    )


# ---------------------------------------------------------------------------
# Group Invite Code & Join-by-Code Tests
# ---------------------------------------------------------------------------


def test_invite_code_owner_only_alphabet_ttl_and_archived(
    client: TestClient, db_session: Session
) -> None:
    _owner, owner_tok = create_verified_user(
        db_session, email="k2.ic.owner@example.com", display_name="An"
    )
    member, member_tok = create_verified_user(
        db_session, email="k2.ic.member@example.com", display_name="Bình"
    )
    _outsider, outsider_tok = create_verified_user(
        db_session, email="k2.ic.outsider@example.com", display_name="Chi"
    )
    group = _create_group(client, owner_tok, name="Nhóm Mã Mời")

    # Add member via owner invitation + accept
    inv = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invitations",
            headers=auth_headers(owner_tok),
            json={"invitee_user_id": member.id},
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/invitations/{inv['id']}/respond",
            headers=auth_headers(member_tok),
            json={"action": "ACCEPT"},
        ),
        200,
    )

    # Non-owner member and outsider receive 403 FORBIDDEN; unknown group returns 404
    assert_error_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(member_tok),
        ),
        403,
        "FORBIDDEN",
    )
    assert_error_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(outsider_tok),
        ),
        403,
        "FORBIDDEN",
    )
    assert_error_envelope(
        client.post(
            "/api/v1/groups/01930000-0000-7000-8999-000000000000/invite-code",
            headers=auth_headers(owner_tok),
        ),
        404,
        "NOT_FOUND",
    )

    before = datetime.now(UTC)
    data = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok, idempotency_key="ic-create-1"),
        ),
        200,
    )
    code = data["code"]
    assert len(code) == 8
    assert set(code) <= ALLOWED_CODE_CHARS
    assert not (set(code) & FORBIDDEN_CODE_CHARS)
    assert data["group_id"] == group["id"]

    exp = datetime.fromisoformat(data["expires_at"])
    ttl_seconds = (exp - before).total_seconds()
    assert 7 * 86400 - 30 <= ttl_seconds <= 7 * 86400 + 30

    # Archived group rejects generating invite code (409 GROUP_ARCHIVED)
    solo_group = _create_group(client, outsider_tok, name="Nhóm Tự Rời")
    assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{solo_group['id']}/leave",
            headers=auth_headers(outsider_tok),
        ),
        200,
    )
    assert_error_envelope(
        client.post(
            f"/api/v1/groups/{solo_group['id']}/invite-code",
            headers=auth_headers(outsider_tok),
        ),
        409,
        "GROUP_ARCHIVED",
    )


def test_invite_code_reuses_active_and_regenerates_after_expiry(
    client: TestClient, db_session: Session
) -> None:
    _, owner_tok = create_verified_user(
        db_session, email="k2.ic.reuse@example.com", display_name="An"
    )
    group = _create_group(client, owner_tok)

    first = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok, idempotency_key="ic-reuse-1"),
        ),
        200,
    )
    second = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok, idempotency_key="ic-reuse-2"),
        ),
        200,
    )
    assert second["code"] == first["code"]

    rows = db_session.scalars(
        select(GroupInviteCode).where(GroupInviteCode.group_id == group["id"])
    ).all()
    assert len(rows) == 1

    # Expire existing code -> next call mints a fresh code
    rows[0].expires_at = datetime.now(UTC) - timedelta(minutes=5)
    db_session.commit()

    third = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok, idempotency_key="ic-reuse-3"),
        ),
        200,
    )
    assert third["code"] != first["code"]
    assert set(third["code"]) <= ALLOWED_CODE_CHARS


def test_invite_code_collision_retries_via_savepoint_and_succeeds(
    client: TestClient, db_session: Session
) -> None:
    _, owner_tok = create_verified_user(
        db_session, email="k2.ic.col@example.com", display_name="An"
    )
    group_a = _create_group(client, owner_tok, name="Group A")
    group_b = _create_group(client, owner_tok, name="Group B")

    code_a = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group_a['id']}/invite-code",
            headers=auth_headers(owner_tok),
        ),
        200,
    )["code"]

    candidates = iter([code_a, "EXMA7K9P"])
    with patch.object(
        group_service, "_generate_invite_code", side_effect=lambda: next(candidates)
    ):
        data_b = assert_ok_envelope(
            client.post(
                f"/api/v1/groups/{group_b['id']}/invite-code",
                headers=auth_headers(owner_tok),
            ),
            200,
        )
    assert data_b["code"] == "EXMA7K9P"


def test_concurrent_invite_code_generation_returns_single_active_code(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    owner, owner_tok = create_verified_user(
        db_session, email="k2.ic.race@example.com", display_name="An"
    )
    group = _create_group(client, owner_tok, name="Concurrent Group")

    def _mint() -> str:
        with pg_session_factory() as s:
            res = group_service.get_or_create_invite_code(
                s, group_id=group["id"], current_user_id=owner.id
            )
            s.commit()
            return res["code"]

    with ThreadPoolExecutor(max_workers=4) as pool:
        codes = list(pool.map(lambda _: _mint(), range(4)))

    assert len(set(codes)) == 1
    db_session.expire_all()
    rows = db_session.scalars(
        select(GroupInviteCode).where(GroupInviteCode.group_id == group["id"])
    ).all()
    assert len(rows) == 1


def test_join_by_code_normalizes_input_adds_member_and_accepts_pending_invitation(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_tok = create_verified_user(
        db_session, email="k2.join.owner@example.com", display_name="An"
    )
    guest, guest_tok = create_verified_user(
        db_session, email="k2.join.guest@example.com", display_name="Bình"
    )
    group = _create_group(client, owner_tok, name="Nhóm Quán Lẩu")

    # Create pending invitation first so we verify joining via code also clears it
    inv = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invitations",
            headers=auth_headers(owner_tok),
            json={"invitee_user_id": guest.id},
        ),
        201,
    )
    code = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok),
        ),
        200,
    )["code"]

    joined = assert_ok_envelope(
        client.post(
            "/api/v1/groups/join-by-code",
            headers=auth_headers(guest_tok, idempotency_key="join-1"),
            json={"code": f"  {code.lower()} \n"},
        ),
        200,
    )
    assert joined["group_id"] == group["id"]
    assert joined["group_name"] == "Nhóm Quán Lẩu"
    assert joined["role"] == "MEMBER"
    assert joined["already_member"] is False
    member_ids = {m["user_id"] for m in joined["group"]["members"]}
    assert member_ids == {owner.id, guest.id}

    db_session.expire_all()
    refreshed_inv = db_session.get(GroupInvitation, inv["id"])
    assert refreshed_inv is not None
    assert refreshed_inv.status == "ACCEPTED"


def test_join_by_code_idempotent_existing_member_and_idempotency_key_replay(
    client: TestClient, db_session: Session
) -> None:
    _, owner_tok = create_verified_user(
        db_session, email="k2.joinid.owner@example.com", display_name="An"
    )
    guest, guest_tok = create_verified_user(
        db_session, email="k2.joinid.guest@example.com", display_name="Bình"
    )
    group = _create_group(client, owner_tok)
    code = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok),
        ),
        200,
    )["code"]

    # First join with Idempotency-Key
    r1 = client.post(
        "/api/v1/groups/join-by-code",
        headers=auth_headers(guest_tok, idempotency_key="idem-join-1"),
        json={"code": code},
    )
    d1 = assert_ok_envelope(r1, 200)
    assert d1["already_member"] is False

    # Same Idempotency-Key replay returns cached response cleanly
    r_replay = client.post(
        "/api/v1/groups/join-by-code",
        headers=auth_headers(guest_tok, idempotency_key="idem-join-1"),
        json={"code": code},
    )
    assert r_replay.status_code == 200
    assert r_replay.headers.get("X-Idempotent-Replayed") == "true"

    # Different Idempotency-Key when already member -> 200 idempotent with already_member=True & group_id
    d2 = assert_ok_envelope(
        client.post(
            "/api/v1/groups/join-by-code",
            headers=auth_headers(guest_tok, idempotency_key="idem-join-2"),
            json={"code": code},
        ),
        200,
    )
    assert d2["already_member"] is True
    assert d2["group_id"] == group["id"]

    # Owner calling join-by-code on own group -> also 200 idempotent with role OWNER
    d_owner = assert_ok_envelope(
        client.post(
            "/api/v1/groups/join-by-code",
            headers=auth_headers(owner_tok),
            json={"code": code},
        ),
        200,
    )
    assert d_owner["already_member"] is True
    assert d_owner["role"] == "OWNER"

    rows = db_session.scalars(
        select(GroupMember).where(
            GroupMember.group_id == group["id"],
            GroupMember.user_id == guest.id,
        )
    ).all()
    assert len(rows) == 1


def test_join_by_code_invalid_expired_and_archived_return_404(
    client: TestClient, db_session: Session
) -> None:
    _, owner_tok = create_verified_user(
        db_session, email="k2.joinerr.owner@example.com", display_name="An"
    )
    _, guest_tok = create_verified_user(
        db_session, email="k2.joinerr.guest@example.com", display_name="Bình"
    )
    group = _create_group(client, owner_tok)
    code = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok),
        ),
        200,
    )["code"]

    # Unknown & ambiguous-char malformed code -> 404 NOT_FOUND
    for bad_code in ("UNKNOWN8", "0000IIII", "ab"):
        assert_error_envelope(
            client.post(
                "/api/v1/groups/join-by-code",
                headers=auth_headers(guest_tok),
                json={"code": bad_code},
            ),
            404,
            "NOT_FOUND",
        )

    # Expired code -> 404 NOT_FOUND
    ic_row = db_session.scalar(
        select(GroupInviteCode).where(GroupInviteCode.code == code)
    )
    assert ic_row is not None
    ic_row.expires_at = datetime.now(UTC) - timedelta(seconds=1)
    db_session.commit()

    assert_error_envelope(
        client.post(
            "/api/v1/groups/join-by-code",
            headers=auth_headers(guest_tok),
            json={"code": code},
        ),
        404,
        "NOT_FOUND",
    )

    # Archived group invite code -> 404 NOT_FOUND
    ic_row.expires_at = datetime.now(UTC) + timedelta(days=5)
    grp_row = db_session.get(Group, group["id"])
    assert grp_row is not None
    grp_row.is_archived = True
    db_session.commit()

    assert_error_envelope(
        client.post(
            "/api/v1/groups/join-by-code",
            headers=auth_headers(guest_tok),
            json={"code": code},
        ),
        404,
        "NOT_FOUND",
    )


def test_concurrent_join_by_code_adds_member_once(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    _, owner_tok = create_verified_user(
        db_session, email="k2.joinrace.owner@example.com", display_name="An"
    )
    guest, _ = create_verified_user(
        db_session, email="k2.joinrace.guest@example.com", display_name="Bình"
    )
    group = _create_group(client, owner_tok)
    code = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{group['id']}/invite-code",
            headers=auth_headers(owner_tok),
        ),
        200,
    )["code"]

    def _join() -> str:
        with pg_session_factory() as s:
            res = group_service.join_group_by_code(
                s, code=code, current_user_id=guest.id
            )
            s.commit()
            return res["group_id"]

    with ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(lambda _: _join(), range(4)))

    assert results == [group["id"]] * 4
    db_session.expire_all()
    members = db_session.scalars(
        select(GroupMember).where(
            GroupMember.group_id == group["id"],
            GroupMember.user_id == guest.id,
        )
    ).all()
    assert len(members) == 1


# ---------------------------------------------------------------------------
# Debt Remind Tests
# ---------------------------------------------------------------------------


def test_debt_remind_open_direct_debt_persists_notification_and_schedules_fcm(
    client: TestClient, db_session: Session
) -> None:
    creditor, creditor_tok = create_verified_user(
        db_session, email="k2.rem.cred@example.com", display_name="An"
    )
    debtor, debtor_tok = create_verified_user(
        db_session, email="k2.rem.debt@example.com", display_name="Bình"
    )
    _create_confirmed_bill(
        client,
        creditor_tok,
        title="Bữa tối 200k",
        amount_vnd=200_000,
        beneficiary_ids=[creditor.id, debtor.id],
    )

    bg_calls: list[list] = []

    def _capture_bg(events, fcm_sender=None) -> None:
        bg_calls.append(list(events))

    with patch(
        "app.features.notifications.router.service.dispatch_fcm_background",
        side_effect=_capture_bg,
    ):
        data = assert_ok_envelope(
            client.post(
                "/api/v1/debts/remind",
                headers=auth_headers(creditor_tok, idempotency_key="rem-direct-1"),
                json={"target_user_id": debtor.id, "message": "Nhớ chuyển khoản giúp mình nhé"},
            ),
            200,
        )

    assert data["sender_id"] == creditor.id
    assert data["target_user_id"] == debtor.id
    assert data["resource_type"] == "DEBTS"
    assert data["resource_id"] == creditor.id
    assert len(bg_calls) == 1
    assert len(bg_calls[0]) == 1
    assert bg_calls[0][0].event_type == "DEBT_REMINDER"
    assert bg_calls[0][0].resource_type == "DEBTS"
    assert bg_calls[0][0].resource_id == creditor.id
    assert "Bữa tối" not in bg_calls[0][0].body
    assert "Nhớ chuyển khoản giúp mình nhé" in bg_calls[0][0].body

    notifs = assert_ok_envelope(
        client.get("/api/v1/notifications", headers=auth_headers(debtor_tok)),
        200,
    )
    remind_notifs = [n for n in notifs["items"] if n["event_type"] == "DEBT_REMINDER"]
    assert len(remind_notifs) == 1
    assert remind_notifs[0]["resource_type"] == "DEBTS"
    assert remind_notifs[0]["resource_id"] == creditor.id


def test_debt_remind_with_transfer_id_directions_and_confirmed_state(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="k2.tr.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="k2.tr.binh@example.com", display_name="Bình"
    )
    _, outsider_tok = create_verified_user(
        db_session, email="k2.tr.out@example.com", display_name="Chi"
    )
    _create_confirmed_bill(
        client,
        an_tok,
        title="Cafe 120k",
        amount_vnd=120_000,
        beneficiary_ids=[an.id, binh.id],
    )
    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(an_tok),
            json={"scope": "PAIR", "counterparty_id": binh.id},
        ),
        201,
    )
    tr = batch["transfers"][0]

    # Outsider gets 403 FORBIDDEN on transfer_id
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(outsider_tok),
            json={"target_user_id": binh.id, "transfer_id": tr["id"]},
        ),
        403,
        "FORBIDDEN",
    )

    # UNREPORTED transfer: debtor (binh) cannot remind creditor (an) -> 422
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(binh_tok),
            json={"target_user_id": an.id, "transfer_id": tr["id"]},
        ),
        422,
        "VALIDATION_ERROR",
    )

    # UNREPORTED transfer: payee (an) reminds payer (binh) -> 200 with resource_type=TRANSFER
    with patch(
        "app.features.notifications.router.service.dispatch_fcm_background"
    ):
        rem1 = assert_ok_envelope(
            client.post(
                "/api/v1/debts/remind",
                headers=auth_headers(an_tok, idempotency_key="tr-rem-1"),
                json={"target_user_id": binh.id, "transfer_id": tr["id"]},
            ),
            200,
        )
    assert rem1["resource_type"] == "TRANSFER"
    assert rem1["resource_id"] == tr["id"]

    # Binh reports paid -> PENDING_CONFIRMATION: payer (binh) can remind payee (an) to confirm
    rep = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": tr["version"], "note": "Đã CK"},
        ),
        200,
    )
    tr_rep = rep["transfers"][0]

    with patch(
        "app.features.notifications.router.service.dispatch_fcm_background"
    ):
        rem2 = assert_ok_envelope(
            client.post(
                "/api/v1/debts/remind",
                headers=auth_headers(binh_tok, idempotency_key="tr-rem-2"),
                json={"target_user_id": an.id, "transfer_id": tr["id"]},
            ),
            200,
        )
    assert rem2["resource_type"] == "TRANSFER"
    assert rem2["resource_id"] == tr["id"]

    # Confirm receipt -> transfer CONFIRMED -> further remind with transfer_id rejected (409)
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/confirm-received",
            headers=auth_headers(an_tok),
            json={"expected_version": tr_rep["version"]},
        ),
        200,
    )
    # Expire cooldown for An -> Binh manually to test CONFIRMED state check cleanly
    db_session.query(DebtReminder).filter(DebtReminder.sender_id == an.id).delete()
    db_session.commit()

    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok),
            json={"target_user_id": binh.id, "transfer_id": tr["id"]},
        ),
        409,
        "INVALID_STATE_TRANSITION",
    )


def test_debt_remind_scope_isolation_and_no_open_debt_checks(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="k2.scope.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="k2.scope.binh@example.com", display_name="Bình"
    )
    _chi, chi_tok = create_verified_user(
        db_session, email="k2.scope.chi@example.com", display_name="Chi"
    )

    # Create DIRECT debt: Binh owes An 100k
    _create_confirmed_bill(
        client,
        an_tok,
        title="Direct 200k",
        amount_vnd=200_000,
        beneficiary_ids=[an.id, binh.id],
    )

    # Create Group A (An + Binh) with a group transfer, and Group B (An + Binh) with no debt
    grp_a = _create_group(client, an_tok, name="Group A")
    grp_b = _create_group(client, an_tok, name="Group B")
    for grp in (grp_a, grp_b):
        code = assert_ok_envelope(
            client.post(
                f"/api/v1/groups/{grp['id']}/invite-code",
                headers=auth_headers(an_tok),
            ),
            200,
        )["code"]
        assert_ok_envelope(
            client.post(
                "/api/v1/groups/join-by-code",
                headers=auth_headers(binh_tok),
                json={"code": code},
            ),
            200,
        )

    _create_confirmed_bill(
        client,
        an_tok,
        title="Group A Bill",
        amount_vnd=100_000,
        beneficiary_ids=[an.id, binh.id],
        scope="GROUP",
        group_id=grp_a["id"],
    )
    batch_a = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(an_tok),
            json={"scope": "GROUP", "group_id": grp_a["id"]},
        ),
        201,
    )
    tr_a = batch_a["transfers"][0]

    # Non-member Chi passing group_id=grp_b -> 403 FORBIDDEN
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(chi_tok),
            json={"target_user_id": binh.id, "group_id": grp_b["id"]},
        ),
        403,
        "FORBIDDEN",
    )

    # Direct debt does NOT count inside grp_b -> 422 NO_OPEN_DEBT
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok),
            json={"target_user_id": binh.id, "group_id": grp_b["id"]},
        ),
        422,
        "NO_OPEN_DEBT",
    )

    # Transfer from Group A paired with group_id=Group B -> 422 VALIDATION_ERROR
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok),
            json={
                "target_user_id": binh.id,
                "group_id": grp_b["id"],
                "transfer_id": tr_a["id"],
            },
        ),
        422,
        "VALIDATION_ERROR",
    )

    # Debtor Binh reminding creditor An (net owed to Binh < 0) without pending transfer -> 422 NO_OPEN_DEBT
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(binh_tok),
            json={"target_user_id": an.id},
        ),
        422,
        "NO_OPEN_DEBT",
    )

    # Self-remind & unknown target
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok),
            json={"target_user_id": an.id},
        ),
        422,
        "VALIDATION_ERROR",
    )
    assert_error_envelope(
        client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok),
            json={"target_user_id": "01930000-0000-7000-8999-999999999999"},
        ),
        404,
        "NOT_FOUND",
    )


def test_debt_remind_24h_cooldown_pair_isolation_and_expiry(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="k2.cd.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="k2.cd.binh@example.com", display_name="Bình"
    )
    chi, _ = create_verified_user(
        db_session, email="k2.cd.chi@example.com", display_name="Chi"
    )
    _create_confirmed_bill(
        client,
        an_tok,
        title="Lẩu 300k",
        amount_vnd=300_000,
        beneficiary_ids=[an.id, binh.id, chi.id],
    )

    bg_calls: list[list] = []
    with patch(
        "app.features.notifications.router.service.dispatch_fcm_background",
        side_effect=lambda events, fcm_sender=None: bg_calls.append(list(events)),
    ):
        r1 = assert_ok_envelope(
            client.post(
                "/api/v1/debts/remind",
                headers=auth_headers(an_tok, idempotency_key="cd-1"),
                json={"target_user_id": binh.id},
            ),
            200,
        )

        # Second remind within 24h (new Idempotency-Key) -> 429 RATE_LIMITED
        r2 = client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok, idempotency_key="cd-2"),
            json={"target_user_id": binh.id},
        )
        err = assert_error_envelope(r2, 429, "RATE_LIMITED")
        retry_after = err["details"]["retry_after_seconds"]
        assert isinstance(retry_after, int)
        assert 1 <= retry_after <= 24 * 3600

        # Different target (an -> chi) is NOT blocked by (an -> binh) cooldown
        assert_ok_envelope(
            client.post(
                "/api/v1/debts/remind",
                headers=auth_headers(an_tok, idempotency_key="cd-chi-1"),
                json={"target_user_id": chi.id},
            ),
            200,
        )

        # Age (an -> binh) reminder beyond 24h -> allowed again
        rem_row = db_session.get(DebtReminder, r1["reminder_id"])
        assert rem_row is not None
        rem_row.created_at = datetime.now(UTC) - timedelta(hours=24, minutes=1)
        db_session.commit()

        assert_ok_envelope(
            client.post(
                "/api/v1/debts/remind",
                headers=auth_headers(an_tok, idempotency_key="cd-3"),
                json={"target_user_id": binh.id},
            ),
            200,
        )

    # Exactly 3 pushes: binh #1, chi #1, binh #2 (none on 429)
    assert len(bg_calls) == 3
    binh_notifs = db_session.scalars(
        select(Notification).where(
            Notification.user_id == binh.id,
            Notification.event_type == "DEBT_REMINDER",
        )
    ).all()
    assert len(binh_notifs) == 2


def test_concurrent_debt_remind_enforces_24h_cooldown_atomically(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="k2.race.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="k2.race.binh@example.com", display_name="Bình"
    )
    _create_confirmed_bill(
        client,
        an_tok,
        title="Race Debt 200k",
        amount_vnd=200_000,
        beneficiary_ids=[an.id, binh.id],
    )

    def _send_remind() -> int:
        with pg_session_factory() as s:
            sender = s.get(type(an), an.id)
            assert sender is not None
            try:
                notif_service.create_debt_reminder(
                    s,
                    current_user=sender,
                    body=DebtRemindRequest(target_user_id=binh.id),
                )
                s.commit()
                return 200
            except AppError as exc:
                s.rollback()
                return exc.status_code

    with ThreadPoolExecutor(max_workers=4) as pool:
        statuses = list(pool.map(lambda _: _send_remind(), range(4)))

    assert sorted(statuses) == [200, 429, 429, 429]

    db_session.expire_all()
    reminders = db_session.scalars(
        select(DebtReminder).where(
            DebtReminder.sender_id == an.id,
            DebtReminder.target_user_id == binh.id,
        )
    ).all()
    notifs = db_session.scalars(
        select(Notification).where(
            Notification.user_id == binh.id,
            Notification.event_type == "DEBT_REMINDER",
        )
    ).all()
    assert len(reminders) == 1
    assert len(notifs) == 1


def test_debt_remind_idempotency_replay_and_payload_mismatch(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="k2.idem.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="k2.idem.binh@example.com", display_name="Bình"
    )
    chi, _ = create_verified_user(
        db_session, email="k2.idem.chi@example.com", display_name="Chi"
    )
    _create_confirmed_bill(
        client,
        an_tok,
        title="Idem Debt 300k",
        amount_vnd=300_000,
        beneficiary_ids=[an.id, binh.id, chi.id],
    )

    bg_calls: list[list] = []
    with patch(
        "app.features.notifications.router.service.dispatch_fcm_background",
        side_effect=lambda events, fcm_sender=None: bg_calls.append(list(events)),
    ):
        r1 = client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok, idempotency_key="rem-idem-1"),
            json={"target_user_id": binh.id, "message": "Nhắc lần 1"},
        )
        d1 = assert_ok_envelope(r1, 200)

        # Exact retry replays cached 200 instead of triggering 429 or duplicate FCM
        r2 = client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok, idempotency_key="rem-idem-1"),
            json={"target_user_id": binh.id, "message": "Nhắc lần 1"},
        )
        assert r2.status_code == 200
        assert r2.headers.get("X-Idempotent-Replayed") == "true"
        assert r2.json()["data"]["reminder_id"] == d1["reminder_id"]

        # Reusing same Idempotency-Key with different payload -> 409 IDEMPOTENCY_PAYLOAD_MISMATCH
        r_mismatch = client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok, idempotency_key="rem-idem-1"),
            json={"target_user_id": chi.id, "message": "Nhắc người khác"},
        )
        assert_error_envelope(r_mismatch, 409, "IDEMPOTENCY_PAYLOAD_MISMATCH")

    assert len(bg_calls) == 1
    assert len(
        db_session.scalars(
            select(DebtReminder).where(DebtReminder.sender_id == an.id)
        ).all()
    ) == 1
    assert len(
        db_session.scalars(
            select(Notification).where(
                Notification.user_id == binh.id,
                Notification.event_type == "DEBT_REMINDER",
            )
        ).all()
    ) == 1


def test_debt_remind_rollback_leaves_no_reminder_notification_or_fcm(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="k2.rb.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="k2.rb.binh@example.com", display_name="Bình"
    )
    _create_confirmed_bill(
        client,
        an_tok,
        title="Rollback Debt 100k",
        amount_vnd=100_000,
        beneficiary_ids=[an.id, binh.id],
    )

    bg_calls: list[list] = []
    with (
        patch(
            "app.features.notifications.router.save_idempotency_record",
            side_effect=RuntimeError("simulated failure before commit"),
        ),
        patch(
            "app.features.notifications.router.service.dispatch_fcm_background",
            side_effect=lambda events, fcm_sender=None: bg_calls.append(list(events)),
        ),
        TestClient(client.app, raise_server_exceptions=False) as no_raise_client,
    ):
        resp = no_raise_client.post(
            "/api/v1/debts/remind",
            headers=auth_headers(an_tok, idempotency_key="rem-rb-1"),
            json={"target_user_id": binh.id},
        )
        assert resp.status_code == 500

    assert len(bg_calls) == 0
    db_session.expire_all()
    assert (
        db_session.scalar(
            select(DebtReminder).where(DebtReminder.sender_id == an.id)
        )
        is None
    )
    assert (
        db_session.scalar(
            select(Notification).where(
                Notification.user_id == binh.id,
                Notification.event_type == "DEBT_REMINDER",
            )
        )
        is None
    )
