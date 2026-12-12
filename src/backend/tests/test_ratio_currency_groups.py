"""PostgreSQL integration tests for ratio/percent splitting, multi-currency, and MR-07 group member removal / leave."""

from __future__ import annotations

from typing import Any

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def _create_group_with_members(
    client: TestClient,
    db_session: Session,
) -> tuple[dict, str, Any, str, Any]:
    chi, chi_tok = create_verified_user(
        db_session, email="chi.mr07@example.com", display_name="Chi"
    )
    an, an_tok = create_verified_user(
        db_session, email="an.mr07@example.com", display_name="An"
    )
    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Chuyến đi Đà Lạt", "description": "Chi tiêu chung"},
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
        client.post(
            f"/api/v1/invitations/{inv['id']}/respond",
            headers=auth_headers(an_tok),
            json={"action": "ACCEPT"},
        ),
        200,
    )
    refreshed = assert_ok_envelope(
        client.get(f"/api/v1/groups/{grp['id']}", headers=auth_headers(chi_tok)),
        200,
    )
    return refreshed, chi_tok, chi, an_tok, an


def test_ratio_percent_split_and_multi_currency_bill_flow(
    client: TestClient, db_session: Session
) -> None:
    grp, chi_tok, chi, _an_tok, an = _create_group_with_members(client, db_session)

    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(chi_tok),
            json={
                "title": "Khách sạn Tokyo",
                "merchant_name": "Hotel Tokyo",
                "purchase_date": "2026-11-20",
                "scope": "GROUP",
                "group_id": grp["id"],
                "currency_code": "USD",
                "exchange_rate_to_vnd": 25000,
                "items": [
                    {
                        "name": "Phòng VIP",
                        "unit": "đêm",
                        "unit_price_vnd": 2500000,
                        "quantity": "1",
                        "category_code": "TRAVEL",
                        "beneficiary_ids": [chi.id, an.id],
                        "split_mode": "PERCENT",
                        "beneficiary_weights": {chi.id: 70, an.id: 30},
                    },
                    {
                        "name": "Bữa sáng",
                        "unit": "phần",
                        "unit_price_vnd": 300000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [chi.id, an.id],
                        "split_mode": "RATIO",
                        "beneficiary_weights": {chi.id: 1, an.id: 2},
                    },
                ],
            },
        ),
        201,
    )
    assert draft["currency_code"] == "USD"
    assert draft["exchange_rate_to_vnd"] == 25000
    assert draft["items"][0]["split_mode"] == "PERCENT"
    shares_0 = {
        a["beneficiary_id"]: (a["share_amount_vnd"], a["split_weight"])
        for a in draft["items"][0]["allocations"]
    }
    assert shares_0[chi.id] == (1750000, 70)
    assert shares_0[an.id] == (750000, 30)

    shares_1 = {
        a["beneficiary_id"]: (a["share_amount_vnd"], a["split_weight"])
        for a in draft["items"][1]["allocations"]
    }
    assert shares_1[chi.id] == (100000, 1)
    assert shares_1[an.id] == (200000, 2)

    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(chi_tok),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    assert confirmed["status"] == "CONFIRMED"
    assert confirmed["total_amount_vnd"] == 2800000


def test_group_leave_and_remove_blocked_by_open_debt_then_succeeds(
    client: TestClient, db_session: Session
) -> None:
    grp, chi_tok, chi, an_tok, an = _create_group_with_members(client, db_session)

    # Create and confirm a group bill so An owes Chi 100_000 VND
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(chi_tok),
            json={
                "title": "Vé vào cổng",
                "purchase_date": "2026-11-21",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Vé",
                        "unit": "vé",
                        "unit_price_vnd": 200000,
                        "quantity": "1",
                        "category_code": "ENTERTAINMENT",
                        "beneficiary_ids": [chi.id, an.id],
                    }
                ],
            },
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(chi_tok),
            json={"expected_version": draft["version"]},
        ),
        200,
    )

    # An cannot leave and Chi cannot remove An while An owes open debt
    r_leave_blocked = client.post(
        f"/api/v1/groups/{grp['id']}/leave",
        headers=auth_headers(an_tok),
    )
    assert_error_envelope(r_leave_blocked, 409, "MEMBER_HAS_OPEN_DEBT")

    r_remove_blocked = client.delete(
        f"/api/v1/groups/{grp['id']}/members/{an.id}",
        headers=auth_headers(chi_tok),
    )
    assert_error_envelope(r_remove_blocked, 409, "MEMBER_HAS_OPEN_DEBT")

    # Owner cannot leave while another member remains
    r_owner_leave = client.post(
        f"/api/v1/groups/{grp['id']}/leave",
        headers=auth_headers(chi_tok),
    )
    assert_error_envelope(r_owner_leave, 409, "OWNER_CANNOT_LEAVE")

    # Create a clean group with Binh and remove / leave cleanly
    binh, binh_tok = create_verified_user(
        db_session, email="binh.mr07@example.com", display_name="Bình"
    )
    clean_grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm sạch"},
        ),
        201,
    )
    inv_b = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{clean_grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": binh.email},
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/invitations/{inv_b['id']}/respond",
            headers=auth_headers(binh_tok),
            json={"action": "ACCEPT"},
        ),
        200,
    )
    left = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{clean_grp['id']}/leave",
            headers=auth_headers(binh_tok),
        ),
        200,
    )
    assert left["left_user_id"] == binh.id
    assert left["group_archived"] is False

    # Invite An to clean_grp, accept, then Owner Chi removes An
    inv_a2 = assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{clean_grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": an.email},
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/invitations/{inv_a2['id']}/respond",
            headers=auth_headers(an_tok),
            json={"action": "ACCEPT"},
        ),
        200,
    )
    removed = assert_ok_envelope(
        client.delete(
            f"/api/v1/groups/{clean_grp['id']}/members/{an.id}",
            headers=auth_headers(chi_tok),
        ),
        200,
    )
    assert an.id not in {m["user_id"] for m in removed["members"]}


def test_claim_approve_resets_percent_split_mode_and_removed_member_cleaned_from_draft(
    client: TestClient, db_session: Session
) -> None:
    grp, chi_tok, chi, an_tok, an = _create_group_with_members(client, db_session)

    # Create a GROUP draft with Item 0 PERCENT split between Chi (70%) and An (30%),
    # and Item 1 EQUAL assigned initially to Chi only.
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(chi_tok),
            json={
                "title": "Lẩu cuối tuần",
                "purchase_date": "2026-11-22",
                "scope": "GROUP",
                "group_id": grp["id"],
                "items": [
                    {
                        "name": "Nồi lẩu",
                        "unit": "nồi",
                        "unit_price_vnd": 300000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [chi.id, an.id],
                        "split_mode": "PERCENT",
                        "beneficiary_weights": {chi.id: 70, an.id: 30},
                    },
                    {
                        "name": "Nước ngọt",
                        "unit": "chai",
                        "unit_price_vnd": 100000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [chi.id],
                    },
                ],
            },
        ),
        201,
    )

    # Open claims, An submits claiming item 1 only -> removes An from item 0 (resets PERCENT -> EQUAL)
    # and adds An to item 1.
    cr = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/claim-requests",
            headers=auth_headers(chi_tok),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    item1_id = draft["items"][1]["id"]
    after_sub = assert_ok_envelope(
        client.post(
            f"/api/v1/claim-requests/{cr['id']}/proposals",
            headers=auth_headers(an_tok),
            json={
                "expected_content_version": draft["content_version"],
                "selected_item_ids": [item1_id],
            },
        ),
        201,
    )
    prop_id = after_sub["submissions"][0]["id"]
    refreshed = assert_ok_envelope(
        client.get(f"/api/v1/bills/{draft['id']}", headers=auth_headers(chi_tok)),
        200,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/claim-proposals/{prop_id}/review",
            headers=auth_headers(chi_tok),
            json={
                "action": "APPROVE",
                "expected_version": refreshed["version"],
                "expected_content_version": refreshed["content_version"],
            },
        ),
        200,
    )
    after_approve = assert_ok_envelope(
        client.get(f"/api/v1/bills/{draft['id']}", headers=auth_headers(chi_tok)),
        200,
    )
    assert after_approve["items"][0]["split_mode"] == "EQUAL"
    assert an.id in {
        a["beneficiary_id"] for a in after_approve["items"][1]["allocations"]
    }
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/claim-requests/close",
            headers=auth_headers(chi_tok),
            json={"expected_version": after_approve["version"]},
        ),
        200,
    )

    # Owner removes An (no open debt yet) -> An is automatically removed from draft's item 1 allocations
    assert_ok_envelope(
        client.delete(
            f"/api/v1/groups/{grp['id']}/members/{an.id}",
            headers=auth_headers(chi_tok),
        ),
        200,
    )
    after_remove = assert_ok_envelope(
        client.get(f"/api/v1/bills/{draft['id']}", headers=auth_headers(chi_tok)),
        200,
    )
    alloc_bids = [a["beneficiary_id"] for a in after_remove["items"][1]["allocations"]]
    assert alloc_bids == [chi.id]
    assert after_remove["items"][1]["allocations"][0]["share_amount_vnd"] == 100000

    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(chi_tok),
            json={"expected_version": after_remove["version"]},
        ),
        200,
    )
    assert confirmed["status"] == "CONFIRMED"
    assert confirmed["obligations"] == []


def test_list_bills_payment_status_paid_includes_confirmed_personal(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="an.paid@example.com", display_name="An"
    )
    personal_draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Cà phê sáng",
                "purchase_date": "2026-11-22",
                "scope": "PERSONAL",
                "items": [
                    {
                        "name": "Cà phê",
                        "unit": "ly",
                        "unit_price_vnd": 45000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        201,
    )
    # Still DRAFT -> not returned under PAID filter
    paid_before = assert_ok_envelope(
        client.get("/api/v1/bills?payment_status=PAID", headers=auth_headers(an_tok)),
        200,
    )
    assert paid_before["items"] == []

    # Confirmed PERSONAL bill (NOT_APPLICABLE) -> included under PAID filter
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{personal_draft['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": personal_draft["version"]},
        ),
        200,
    )
    paid_after = assert_ok_envelope(
        client.get("/api/v1/bills?payment_status=PAID", headers=auth_headers(an_tok)),
        200,
    )
    assert [b["id"] for b in paid_after["items"]] == [personal_draft["id"]]
