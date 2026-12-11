"""PostgreSQL integration tests for Groups, Invitations & Claims (TC-17..TC-21, BE5)."""

from __future__ import annotations

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def test_group_invite_accept_and_member_permission_blocks(
    client: TestClient, db_session: Session
) -> None:
    _chi, chi_tok = create_verified_user(db_session, email="chi.g@example.com", display_name="Chi")
    an, an_tok = create_verified_user(db_session, email="an.g@example.com", display_name="An")
    mai, mai_tok = create_verified_user(db_session, email="mai.g@example.com", display_name="Mai")

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhà chung", "description": "Chi tiêu hàng tháng"},
        ),
        201,
    )

    # Invite An & Mai
    inv_an = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": an.email},
        ),
        201,
    )
    inv_mai = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": mai.email},
        ),
        201,
    )

    # An accepts, Mai declines via /respond
    acc = assert_ok_envelope(
        client.post(
            f"/api/v1/invitations/{inv_an['id']}/respond",
            headers=auth_headers(an_tok),
            json={"action": "ACCEPT"},
        ),
        200,
    )
    assert acc["status"] == "ACCEPTED"

    dec = assert_ok_envelope(
        client.post(
            f"/api/v1/invitations/{inv_mai['id']}/respond",
            headers=auth_headers(mai_tok),
            json={"action": "DECLINE"},
        ),
        200,
    )
    assert dec["status"] == "DECLINED"

    # MEMBER (An) cannot PATCH group or invite -> 403 FORBIDDEN
    r_patch = client.patch(
        f"/api/v1/groups/{grp['id']}",
        headers=auth_headers(an_tok),
        json={"expected_version": grp["version"], "name": "Đổi tên lén"},
    )
    assert_error_envelope(r_patch, 403, "FORBIDDEN")

    r_inv = client.post(
        f"/api/v1/groups/{grp['id']}/invitations",
        headers=auth_headers(an_tok),
        json={"email": mai.email},
    )
    assert_error_envelope(r_inv, 403, "FORBIDDEN")

    # OWNER inviting existing member An -> 409 ALREADY_MEMBER
    r_dup = client.post(
        f"/api/v1/groups/{grp['id']}/invitations",
        headers=auth_headers(chi_tok),
        json={"email": an.email},
    )
    assert_error_envelope(r_dup, 409, "ALREADY_MEMBER")


def test_parallel_claims_not_used_and_content_version_supersession(
    client: TestClient, db_session: Session
) -> None:
    _chi, chi_tok = create_verified_user(db_session, email="chi.c@example.com", display_name="Chi")
    an, an_tok = create_verified_user(db_session, email="an.c@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh.c@example.com", display_name="Bình")

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm Claim"},
        ),
        201,
    )
    for uid, tok in [(an.id, an_tok), (binh.id, binh_tok)]:
        inv = assert_ok_envelope(
            client.post(
                f"/api/v1/groups/{grp['id']}/invitations",
                headers=auth_headers(chi_tok),
                json={"invitee_user_id": uid},
            ),
            201,
        )
        assert_ok_envelope(
            client.post(
                f"/api/v1/invitations/{inv['id']}/accept",
                headers=auth_headers(tok),
            ),
            200,
        )

    # An creates GROUP draft H02
    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Lẩu cuối tuần",
                "purchase_date": "2026-11-08",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Nồi lẩu",
                        "unit": "nồi",
                        "unit_price_vnd": 240000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        201,
    )
    item_id = bill["items"][0]["id"]

    # Open claim request
    cr = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claim-requests",
            headers=auth_headers(an_tok),
            json={"expected_version": bill["version"]},
        ),
        200,
    )
    assert cr["status"] == "OPEN"

    # Bình selects item, Chi submits not_used=True (empty items)
    sub_binh_req = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(binh_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [item_id],
            },
        ),
        201,
    )
    sub_binh = next(s for s in sub_binh_req["submissions"] if s["member_id"] == binh.id)

    sub_chi_req = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(chi_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [],
                "not_used": True,
            },
        ),
        201,
    )
    sub_chi = next(s for s in sub_chi_req["submissions"] if s["member_id"] == _chi.id)
    assert sub_chi["not_used"] is True

    # Group owner (Chi) CANNOT approve Bình's claim instead of Bill owner (An) -> 403
    r_chi_approve = client.post(
        f"/api/v1/bills/{bill['id']}/claims/{sub_binh['id']}/approve",
        headers=auth_headers(chi_tok),
        json={},
    )
    assert_error_envelope(r_chi_approve, 403, "FORBIDDEN")

    # An approves Bình; Chi's submission remains valid (content_version unchanged)
    app_binh = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/{sub_binh['id']}/approve",
            headers=auth_headers(an_tok),
            json={},
        ),
        200,
    )
    app_binh_sub = next(s for s in app_binh["submissions"] if s["id"] == sub_binh["id"])
    assert app_binh_sub["status"] == "APPROVED"

    # Reject without reason -> 422
    r_bad_rej = client.post(
        f"/api/v1/bills/{bill['id']}/claims/{sub_chi['id']}/reject",
        headers=auth_headers(an_tok),
        json={"reason": "   "},
    )
    assert_error_envelope(r_bad_rej, 422, "VALIDATION_ERROR")

    # An edits bill items -> content_version bumps, pending claims become SUPERSEDED
    bill_latest = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)), 200
    )
    updated = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{bill['id']}",
            headers=auth_headers(an_tok),
            json={
                "expected_version": bill_latest["version"],
                "title": "Lẩu cuối tuần (sửa món)",
                "purchase_date": "2026-11-08",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Nồi lẩu lớn",
                        "unit": "nồi",
                        "unit_price_vnd": 300000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id, binh.id],
                    }
                ],
            },
        ),
        200,
    )
    assert updated["content_version"] == bill["content_version"] + 1

    # Submitting with stale content_version -> 409 CONTENT_VERSION_CONFLICT / CLAIM_NOT_OPEN
    stale_sub = client.post(
        f"/api/v1/bills/{bill['id']}/claims/submit",
        headers=auth_headers(chi_tok),
        json={
            "expected_content_version": bill["content_version"],
            "selected_item_ids": [],
            "not_used": True,
        },
    )
    assert stale_sub.status_code == 409

    # Confirm bill then try late submit -> 409
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": updated["version"]},
        ),
        200,
    )
    late_sub = client.post(
        f"/api/v1/bills/{bill['id']}/claims/submit",
        headers=auth_headers(chi_tok),
        json={
            "expected_content_version": updated["content_version"],
            "selected_item_ids": [],
            "not_used": True,
        },
    )
    assert late_sub.status_code == 409


def test_owner_patch_group_and_close_claim_request(
    client: TestClient, db_session: Session
) -> None:
    _chi, chi_tok = create_verified_user(db_session, email="chi.p2@example.com", display_name="Chi")
    an, an_tok = create_verified_user(db_session, email="an.p2@example.com", display_name="An")

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm Cũ", "description": "Mô tả cũ"},
        ),
        201,
    )
    patched = assert_ok_envelope(
        client.patch(
            f"/api/v1/groups/{grp['id']}",
            headers=auth_headers(chi_tok),
            json={"expected_version": grp["version"], "name": "Nhóm Mới"},
        ),
        200,
    )
    assert patched["name"] == "Nhóm Mới"
    assert patched["version"] == grp["version"] + 1

    inv = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": an.email},
        ),
        201,
    )
    assert_ok_envelope(
        client.post(f"/api/v1/invitations/{inv['id']}/accept", headers=auth_headers(an_tok)),
        200,
    )

    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Đóng khai phần",
                "purchase_date": "2026-11-08",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Nước",
                        "unit": "chai",
                        "unit_price_vnd": 20000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claim-requests",
            headers=auth_headers(an_tok),
            json={"expected_version": bill["version"]},
        ),
        200,
    )
    closed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claim-requests/close",
            headers=auth_headers(an_tok),
            json={},
        ),
        200,
    )
    assert closed["status"] == "CLOSED"

    # Members must still read the DRAFT bill after the claim request is closed
    # (needed to open CLAIM_APPROVED / CLAIM_REJECTED notifications).
    detail = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(chi_tok)),
        200,
    )
    assert detail["claim_status"] == "CLOSED"
    listing = assert_ok_envelope(client.get("/api/v1/bills", headers=auth_headers(chi_tok)), 200)
    assert bill["id"] in {b["id"] for b in listing["items"]}


def test_claim_proposals_and_review_dto_and_reject_with_reason(
    client: TestClient, db_session: Session
) -> None:
    _chi, chi_tok = create_verified_user(db_session, email="chi.r2@example.com", display_name="Chi")
    an, an_tok = create_verified_user(db_session, email="an.r2@example.com", display_name="An")

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm Review"},
        ),
        201,
    )
    inv = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": an.email},
        ),
        201,
    )
    assert_ok_envelope(
        client.post(f"/api/v1/invitations/{inv['id']}/accept", headers=auth_headers(an_tok)),
        200,
    )

    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Review HD04",
                "purchase_date": "2026-11-08",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Bánh",
                        "unit": "hộp",
                        "unit_price_vnd": 80000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        201,
    )
    cr = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claim-requests",
            headers=auth_headers(an_tok),
            json={"expected_version": bill["version"]},
        ),
        200,
    )
    prop_req = assert_ok_envelope(
        client.post(
            f"/api/v1/claim-requests/{cr['id']}/proposals",
            headers=auth_headers(chi_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [bill["items"][0]["id"]],
            },
        ),
        201,
    )
    prop_id = prop_req["submissions"][0]["id"]
    rev = assert_ok_envelope(
        client.post(
            f"/api/v1/claim-proposals/{prop_id}/review",
            headers=auth_headers(an_tok),
            json={"action": "REJECT", "reject_reason": "Bạn không ăn món này"},
        ),
        200,
    )
    assert rev["proposal_id"] == prop_id
    assert rev["status"] == "REJECTED"
    assert rev["reject_reason"] == "Bạn không ăn món này"
    assert rev["bill_version"] >= bill["version"] + 1


def test_approve_not_used_removes_prior_allocation_and_trashed_hides_claims(
    client: TestClient, db_session: Session
) -> None:
    chi, chi_tok = create_verified_user(db_session, email="chi.edge1@example.com", display_name="Chi")
    an, an_tok = create_verified_user(db_session, email="an.edge1@example.com", display_name="An")

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm Edge 1"},
        ),
        201,
    )
    inv = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": an.email},
        ),
        201,
    )
    assert "invitee_email" in inv
    assert inv["invitee_email"] == an.email
    assert_ok_envelope(
        client.post(f"/api/v1/invitations/{inv['id']}/accept", headers=auth_headers(an_tok)),
        200,
    )

    # Pre-assign BOTH An and Chi to item 0
    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Bỏ chọn món",
                "purchase_date": "2026-11-08",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Mì",
                        "unit": "tô",
                        "unit_price_vnd": 120000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id, chi.id],
                    }
                ],
            },
        ),
        201,
    )
    cr = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claim-requests",
            headers=auth_headers(an_tok),
            json={"expected_version": bill["version"]},
        ),
        200,
    )

    # GET /claim-requests/{id} accessible for group member, hidden for outsider
    assert_ok_envelope(
        client.get(f"/api/v1/claim-requests/{cr['id']}", headers=auth_headers(chi_tok)),
        200,
    )

    # Chi declares "Không sử dụng món nào" -> selected_item_ids: [], not_used: true
    prop = assert_ok_envelope(
        client.post(
            f"/api/v1/claim-requests/{cr['id']}/proposals",
            headers=auth_headers(chi_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [],
                "not_used": True,
            },
        ),
        201,
    )
    sub_id = prop["submissions"][0]["id"]
    assert_ok_envelope(
        client.post(
            f"/api/v1/claim-proposals/{sub_id}/review",
            headers=auth_headers(an_tok),
            json={
                "expected_version": cr["bill_version"],
                "expected_content_version": bill["content_version"],
                "action": "APPROVE",
            },
        ),
        200,
    )

    # Confirming must produce 0đ obligation for Chi
    latest_bill = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)),
        200,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claim-requests/close",
            headers=auth_headers(an_tok),
            json={"expected_version": latest_bill["version"]},
        ),
        200,
    )
    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": latest_bill["version"] + 1},
        ),
        200,
    )
    assert confirmed["obligations"] == []

    # Separate draft: close manually with PENDING -> blocks opening new claim_request until reviewed;
    # trashing hides claims (404) from non-owner group members.
    bill2 = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Nháp Thùng Rác",
                "purchase_date": "2026-11-08",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Trà",
                        "unit": "ly",
                        "unit_price_vnd": 30000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        201,
    )
    cr2 = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill2['id']}/claim-requests",
            headers=auth_headers(an_tok),
            json={"expected_version": bill2["version"]},
        ),
        200,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/claim-requests/{cr2['id']}/proposals",
            headers=auth_headers(chi_tok),
            json={
                "expected_content_version": bill2["content_version"],
                "selected_item_ids": [bill2["items"][0]["id"]],
            },
        ),
        201,
    )
    closed2 = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill2['id']}/claim-requests/close",
            headers=auth_headers(an_tok),
            json={"expected_version": cr2["bill_version"]},
        ),
        200,
    )
    reopen_blocked = client.post(
        f"/api/v1/bills/{bill2['id']}/claim-requests",
        headers=auth_headers(an_tok),
        json={"expected_version": closed2["bill_version"]},
    )
    assert_error_envelope(reopen_blocked, 409, "INVALID_STATE_TRANSITION")

    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill2['id']}/trash",
            headers=auth_headers(an_tok),
            json={"expected_version": closed2["bill_version"]},
        ),
        200,
    )
    assert (
        client.get(f"/api/v1/bills/{bill2['id']}/claims", headers=auth_headers(chi_tok)).status_code
        == 404
    )
    assert (
        client.get(f"/api/v1/claim-requests/{cr2['id']}", headers=auth_headers(chi_tok)).status_code
        == 404
    )
