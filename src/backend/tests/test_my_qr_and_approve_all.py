"""PostgreSQL integration & concurrency tests for BE-Q1 (my QR) and BE-Q2 (POST /bills/{id}/claims/approve-all)."""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.core.ids import uuid7_str
from app.features.groups import router as groups_router_module
from app.features.groups import service as groups_service
from app.features.notifications import service as notif_service
from app.models import (
    ClaimSubmission,
    Group,
    GroupMember,
    Notification,
    ObligationLedger,
)
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def test_get_my_qr_requires_authentication(client: TestClient) -> None:
    resp = client.get("/api/v1/users/me/payment-profile/qr")
    assert resp.status_code == 401


def test_get_my_qr_returns_404_when_no_profile_or_no_qr(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    _, user_tok = create_verified_user(
        db_session, email="noqr@example.com", display_name="NoQR"
    )

    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        resp = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(user_tok),
        )
        assert_error_envelope(resp, 404, "NOT_FOUND")


def test_get_my_qr_returns_uploaded_png_jpeg_isolates_users_and_404_after_delete(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    _, an_tok = create_verified_user(
        db_session, email="an.myqr@example.com", display_name="An"
    )
    _, binh_tok = create_verified_user(
        db_session, email="binh.myqr@example.com", display_name="Bình"
    )

    png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32
    jpg_bytes = b"\xff\xd8\xff\xe0" + b"\x11" * 32

    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        up_png = assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.png", png_bytes, "image/png")},
            ),
            200,
        )
        assert up_png["has_qr"] is True

        got_png = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert got_png.status_code == 200
        assert got_png.content == png_bytes
        assert got_png.headers["content-type"].startswith("image/png")
        assert got_png.headers.get("cache-control") == "private, no-store"

        # Other user cannot read An's own QR via /users/me/payment-profile/qr
        other_resp = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(binh_tok),
        )
        assert_error_envelope(other_resp, 404, "NOT_FOUND")

        # Replacing PNG with JPEG serves the new JPEG bytes cleanly
        up_jpg = assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.jpg", jpg_bytes, "image/jpeg")},
            ),
            200,
        )
        assert up_jpg["has_qr"] is True

        got_jpg = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert got_jpg.status_code == 200
        assert got_jpg.content == jpg_bytes
        assert got_jpg.headers["content-type"].startswith("image/jpeg")

        # Deleting QR removes access and returns 404 afterwards
        del_resp = assert_ok_envelope(
            client.delete(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
            ),
            200,
        )
        assert del_resp["has_qr"] is False

        after_del = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert_error_envelope(after_del, 404, "NOT_FOUND")


def test_get_my_qr_returns_404_when_file_missing_on_disk(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="an.missingqr@example.com", display_name="AnMissing"
    )
    png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 16

    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.png", png_bytes, "image/png")},
            ),
            200,
        )
        saved_file = tmp_path / f"{an.id}.png"
        assert saved_file.is_file()
        saved_file.unlink()

        resp = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert_error_envelope(resp, 404, "NOT_FOUND")


# ---------------------------------------------------------------------------
# BE-Q2: POST /api/v1/bills/{bill_id}/claims/approve-all
# ---------------------------------------------------------------------------


def _create_group(
    db: Session, *, owner_id: str, member_ids: list[str], name: str = "Nhóm BE-Q2"
) -> Group:
    grp = Group(id=uuid7_str(), name=name, owner_id=owner_id)
    db.add(grp)
    db.flush()
    for uid in dict.fromkeys([owner_id, *member_ids]):
        db.add(
            GroupMember(
                id=uuid7_str(),
                group_id=grp.id,
                user_id=uid,
                role="OWNER" if uid == owner_id else "MEMBER",
            )
        )
    db.commit()
    db.refresh(grp)
    return grp


def _create_group_draft_and_open_claims(
    client: TestClient,
    owner_token: str,
    *,
    group_id: str,
    items: list[dict],
    title: str = "Lẩu nhóm BE-Q2",
    discount_vnd: int = 0,
    extra_fee_vnd: int = 0,
) -> tuple[dict, dict]:
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token),
            json={
                "title": title,
                "purchase_date": "2026-12-22",
                "scope": "GROUP",
                "group_id": group_id,
                "discount_vnd": discount_vnd,
                "extra_fee_vnd": extra_fee_vnd,
                "items": items,
            },
        ),
        201,
    )
    cr = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/claim-requests",
            headers=auth_headers(owner_token),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    refreshed_bill = assert_ok_envelope(
        client.get(f"/api/v1/bills/{draft['id']}", headers=auth_headers(owner_token)),
        200,
    )
    return refreshed_bill, cr


def test_approve_all_permissions_stale_versions_and_invalid_flags(
    client: TestClient, db_session: Session
) -> None:
    """Kiểm tra quyền chủ hóa đơn vs người ngoài/chủ nhóm khác, version/content_version cũ (409) và chốt nhưng không đóng (422)."""
    group_owner, group_owner_tok = create_verified_user(
        db_session, email="beq2.go@example.com", display_name="Chủ Nhóm"
    )
    bill_owner, bill_owner_tok = create_verified_user(
        db_session, email="beq2.bo@example.com", display_name="An"
    )
    member, member_tok = create_verified_user(
        db_session, email="beq2.mem@example.com", display_name="Bình"
    )
    _outsider, outsider_tok = create_verified_user(
        db_session, email="beq2.out@example.com", display_name="Người Ngoài"
    )
    grp = _create_group(
        db_session,
        owner_id=group_owner.id,
        member_ids=[bill_owner.id, member.id],
    )

    bill, _ = _create_group_draft_and_open_claims(
        client,
        bill_owner_tok,
        group_id=grp.id,
        items=[
            {
                "name": "Thịt bò",
                "unit": "đĩa",
                "unit_price_vnd": 120_000,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": [bill_owner.id],
            }
        ],
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(member_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [bill["items"][0]["id"]],
            },
        ),
        201,
    )

    valid_body = {
        "expected_version": bill["version"],
        "expected_content_version": bill["content_version"],
    }

    # Unauthenticated -> 401
    assert (
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all", json=valid_body
        ).status_code
        == 401
    )

    # Outsider & non-owner group members (including group_owner!) -> 403 FORBIDDEN
    for bad_tok in (outsider_tok, member_tok, group_owner_tok):
        assert_error_envelope(
            client.post(
                f"/api/v1/bills/{bill['id']}/claims/approve-all",
                headers=auth_headers(bad_tok),
                json=valid_body,
            ),
            403,
            "FORBIDDEN",
        )

    # Nonexistent bill -> 404
    assert_error_envelope(
        client.post(
            "/api/v1/bills/01930000-0000-7000-8200-ffffffffffff/claims/approve-all",
            headers=auth_headers(bill_owner_tok),
            json=valid_body,
        ),
        404,
        "NOT_FOUND",
    )

    # confirm_bill=True with close_collection=False -> 422 VALIDATION_ERROR
    assert_error_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(bill_owner_tok),
            json={
                **valid_body,
                "close_collection": False,
                "confirm_bill": True,
            },
        ),
        422,
        "VALIDATION_ERROR",
    )

    # Stale expected_version -> 409 VERSION_CONFLICT
    assert_error_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(bill_owner_tok),
            json={
                "expected_version": bill["version"] - 1,
                "expected_content_version": bill["content_version"],
            },
        ),
        409,
        "VERSION_CONFLICT",
    )

    # Stale expected_content_version -> 409 CONTENT_VERSION_CONFLICT
    assert_error_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(bill_owner_tok),
            json={
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"] + 1,
            },
        ),
        409,
        "CONTENT_VERSION_CONFLICT",
    )

    # Submissions remain PENDING after all rejected attempts
    claims_after = assert_ok_envelope(
        client.get(
            f"/api/v1/bills/{bill['id']}/claims",
            headers=auth_headers(bill_owner_tok),
        ),
        200,
    )
    assert claims_after["status"] == "OPEN"
    assert claims_after["submissions"][0]["status"] == "PENDING"


def test_approve_all_shared_item_preserves_approved_ignores_stale_and_no_pending(
    client: TestClient, db_session: Session
) -> None:
    """Hai người chọn cùng món, giữ phần đã duyệt trước đó, bỏ qua PENDING sai content_version và xử lý khi không còn khai phần chờ."""
    an, an_tok = create_verified_user(
        db_session,
        email="beq2.sh.an@example.com",
        display_name="An",
        user_id="01930000-0000-7000-8000-00000000010a",
    )
    binh, binh_tok = create_verified_user(
        db_session,
        email="beq2.sh.binh@example.com",
        display_name="Bình",
        user_id="01930000-0000-7000-8000-00000000010b",
    )
    chi, chi_tok = create_verified_user(
        db_session,
        email="beq2.sh.chi@example.com",
        display_name="Chi",
        user_id="01930000-0000-7000-8000-00000000010c",
    )
    dung, dung_tok = create_verified_user(
        db_session,
        email="beq2.sh.dung@example.com",
        display_name="Dũng",
        user_id="01930000-0000-7000-8000-00000000010d",
    )
    mai, mai_tok = create_verified_user(
        db_session,
        email="beq2.sh.mai@example.com",
        display_name="Mai",
        user_id="01930000-0000-7000-8000-00000000010e",
    )
    grp = _create_group(
        db_session,
        owner_id=an.id,
        member_ids=[binh.id, chi.id, dung.id, mai.id],
    )

    # Item 0 (100k): initially [an]; Item 1 (90k): initially [an, mai]
    bill, cr = _create_group_draft_and_open_claims(
        client,
        an_tok,
        group_id=grp.id,
        items=[
            {
                "name": "Lẩu hải sản",
                "unit": "nồi",
                "unit_price_vnd": 100_000,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": [an.id],
            },
            {
                "name": "Nước ép",
                "unit": "bình",
                "unit_price_vnd": 90_000,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": [an.id, mai.id],
            },
        ],
    )
    item0_id = bill["items"][0]["id"]
    item1_id = bill["items"][1]["id"]

    # Bình submits Item 1 and gets approved individually FIRST -> must be preserved later!
    sub_binh_data = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(binh_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [item1_id],
            },
        ),
        201,
    )
    sub_binh_id = sub_binh_data["submissions"][0]["id"]
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/{sub_binh_id}/approve",
            headers=auth_headers(an_tok),
            json={
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"],
            },
        ),
        200,
    )

    # Chi and Dũng BOTH select Item 0 ("hai người chọn cùng món"); Chi also selects Item 1;
    # Mai submits not_used=True (removes Mai from Item 1).
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(chi_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [item0_id, item1_id],
            },
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(dung_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [item0_id],
            },
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(mai_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [],
                "not_used": True,
            },
        ),
        201,
    )

    # Inject a stale-content-version PENDING row to verify ONLY matching content_version is approved
    stale_sub = ClaimSubmission(
        id=uuid7_str(),
        claim_request_id=cr["id"],
        bill_id=bill["id"],
        member_id=binh.id,
        bill_content_version=bill["content_version"] + 99,
        selected_item_ids_json=f'["{item0_id}"]',
        status="PENDING",
    )
    db_session.add(stale_sub)
    db_session.commit()

    bill_before = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)),
        200,
    )

    # 1) Approve all & keep open (close_collection=False, confirm_bill=False)
    after_keep_open = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-keep-open-1"),
            json={
                "expected_version": bill_before["version"],
                "expected_content_version": bill_before["content_version"],
                "close_collection": False,
                "confirm_bill": False,
            },
        ),
        200,
    )
    assert after_keep_open["status"] == "DRAFT"
    assert after_keep_open["claim_status"] == "COLLECTING"
    # Item 0: [an, chi, dung] -> 33_334, 33_333, 33_333 (Bình NOT added from stale_sub!)
    alloc0 = {
        a["beneficiary_id"]: a["share_amount_vnd"]
        for a in after_keep_open["items"][0]["allocations"]
    }
    assert alloc0 == {an.id: 33_334, chi.id: 33_333, dung.id: 33_333}
    # Item 1: [an, binh (preserved!), chi] (Mai removed!) -> 30_000 each
    alloc1 = {
        a["beneficiary_id"]: a["share_amount_vnd"]
        for a in after_keep_open["items"][1]["allocations"]
    }
    assert alloc1 == {an.id: 30_000, binh.id: 30_000, chi.id: 30_000}

    db_session.expire_all()
    stale_after = db_session.get(ClaimSubmission, stale_sub.id)
    assert stale_after is not None and stale_after.status == "PENDING"

    # 2) Calling approve-all when NO matching pending claims remain ("không có khai phần chờ"):
    #    - With close_collection=False, confirm_bill=False -> 200 no-op, allocations intact
    no_pending_open = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-nopending-open"),
            json={
                "expected_version": after_keep_open["version"],
                "expected_content_version": after_keep_open["content_version"],
                "close_collection": False,
                "confirm_bill": False,
            },
        ),
        200,
    )
    assert no_pending_open["claim_status"] == "COLLECTING"
    assert no_pending_open["status"] == "DRAFT"

    #    - With close_collection=True, confirm_bill=True -> closes collection, supersedes stale row & confirms bill!
    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-nopending-confirm"),
            json={
                "expected_version": no_pending_open["version"],
                "expected_content_version": no_pending_open["content_version"],
                "close_collection": True,
                "confirm_bill": True,
            },
        ),
        200,
    )
    assert confirmed["status"] == "CONFIRMED"
    assert confirmed["claim_status"] == "CLOSED"
    obs_by_debtor = {
        ob["debtor_id"]: ob["original_amount_vnd"] for ob in confirmed["obligations"]
    }
    assert obs_by_debtor == {
        binh.id: 30_000,
        chi.id: 63_333,
        dung.id: 33_333,
    }


def test_approve_all_empty_item_confirm_rolls_back_atomically_and_idempotency_push_after_commit(
    client: TestClient, db_session: Session
) -> None:
    """Món bỏ trống khi confirm_bill=True phải rollback cả duyệt, đóng và ghi sổ; gửi lại Idempotency-Key không lặp nợ/thông báo/push."""
    an, an_tok = create_verified_user(
        db_session, email="beq2.rb.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="beq2.rb.binh@example.com", display_name="Bình"
    )
    chi, chi_tok = create_verified_user(
        db_session, email="beq2.rb.chi@example.com", display_name="Chi"
    )
    grp = _create_group(db_session, owner_id=an.id, member_ids=[binh.id, chi.id])

    # Item 0 has no beneficiaries initially; Item 1 also has no beneficiaries initially ("món bỏ trống")
    bill, _ = _create_group_draft_and_open_claims(
        client,
        an_tok,
        group_id=grp.id,
        discount_vnd=10_000,
        extra_fee_vnd=0,
        items=[
            {
                "name": "Món đã có người chọn",
                "unit": "đĩa",
                "unit_price_vnd": 100_000,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": [],
            },
            {
                "name": "Món bỏ trống",
                "unit": "đĩa",
                "unit_price_vnd": 100_000,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": [],
            },
        ],
    )
    item0_id = bill["items"][0]["id"]
    item1_id = bill["items"][1]["id"]

    # Bình only claims Item 0 -> Item 1 remains empty!
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(binh_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [item0_id],
            },
        ),
        201,
    )

    with patch.object(groups_router_module, "dispatch_fcm_background") as mock_fcm:
        fail_resp = client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-empty-item-fail"),
            json={
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"],
                "close_collection": True,
                "confirm_bill": True,
            },
        )
        assert_error_envelope(fail_resp, 422, "VALIDATION_ERROR")
        assert mock_fcm.call_count == 0

    # Verify FULL rollback: submission still PENDING, claim_request still OPEN, item 0 still unallocated, 0 obligations, 0 approve/confirm notifications
    bill_after_fail = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)),
        200,
    )
    assert bill_after_fail["status"] == "DRAFT"
    assert bill_after_fail["claim_status"] == "COLLECTING"
    assert bill_after_fail["version"] == bill["version"]
    assert bill_after_fail["items"][0]["allocations"] == []
    assert bill_after_fail["obligations"] == []

    claims_after_fail = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}/claims", headers=auth_headers(an_tok)),
        200,
    )
    assert claims_after_fail["status"] == "OPEN"
    assert claims_after_fail["submissions"][0]["status"] == "PENDING"

    db_session.expire_all()
    assert (
        db_session.scalars(
            select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
        ).all()
        == []
    )
    assert (
        db_session.scalars(
            select(Notification).where(
                Notification.resource_id == bill["id"],
                Notification.event_type.in_(["CLAIM_APPROVED", "BILL_CONFIRMED"]),
            )
        ).all()
        == []
    )

    # Chi claims Item 1 after the owner opened the review dialog.
    latest = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/claims/submit",
            headers=auth_headers(chi_tok),
            json={
                "expected_content_version": bill["content_version"],
                "selected_item_ids": [item1_id],
            },
        ),
        201,
    )

    with patch.object(groups_router_module, "dispatch_fcm_background") as mock_fcm:
        stale = client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-stale-review"),
            json={
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"],
                "expected_pending_ids": [claims_after_fail["submissions"][0]["id"]],
                "close_collection": True,
                "confirm_bill": True,
            },
        )
        assert_error_envelope(stale, 409, "VERSION_CONFLICT")
        assert mock_fcm.call_count == 0

        ok_resp = client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-close-confirm-ok"),
            json={
                "expected_pending_ids": [s["id"] for s in latest["submissions"]],
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"],
                "close_collection": True,
                "confirm_bill": True,
            },
        )
        confirmed = assert_ok_envelope(ok_resp, 200)
        assert confirmed["status"] == "CONFIRMED"
        assert confirmed["claim_status"] == "CLOSED"
        # Subtotal 200k - discount 10k = 190k -> Bình 95k, Chi 95k
        assert {
            ob["debtor_id"]: ob["original_amount_vnd"]
            for ob in confirmed["obligations"]
        } == {binh.id: 95_000, chi.id: 95_000}
        assert mock_fcm.call_count == 1
        dispatched_events = mock_fcm.call_args[0][0]
        assert len(dispatched_events) == 4  # 2 CLAIM_APPROVED + 2 BILL_CONFIRMED

        # Idempotent replay with same key & body -> replayed 200, NO extra obligations/notifications/FCM push!
        replay_resp = client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-close-confirm-ok"),
            json={
                "expected_pending_ids": [s["id"] for s in latest["submissions"]],
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"],
                "close_collection": True,
                "confirm_bill": True,
            },
        )
        assert replay_resp.headers.get("X-Idempotent-Replayed") == "true"
        assert assert_ok_envelope(replay_resp, 200)["id"] == bill["id"]
        assert mock_fcm.call_count == 1

        # Payload mismatch on same Idempotency-Key -> 409
        mismatch_resp = client.post(
            f"/api/v1/bills/{bill['id']}/claims/approve-all",
            headers=auth_headers(an_tok, idempotency_key="beq2-close-confirm-ok"),
            json={
                "expected_pending_ids": [s["id"] for s in latest["submissions"]],
                "expected_version": bill["version"],
                "expected_content_version": bill["content_version"],
                "close_collection": True,
                "confirm_bill": False,
            },
        )
        assert_error_envelope(mismatch_resp, 409, "IDEMPOTENCY_PAYLOAD_MISMATCH")

    db_session.expire_all()
    assert (
        len(
            db_session.scalars(
                select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
            ).all()
        )
        == 2
    )
    assert (
        len(
            db_session.scalars(
                select(Notification).where(
                    Notification.resource_id == bill["id"],
                    Notification.event_type.in_(["CLAIM_APPROVED", "BILL_CONFIRMED"]),
                )
            ).all()
        )
        == 4
    )


def test_approve_all_concurrent_transactions_confirm_exactly_once(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    """Hai giao dịch approve-all đồng thời: đúng 1 thành công (200), 1 bị chặn (409), không nhân đôi nghĩa vụ nợ."""
    an, an_tok = create_verified_user(
        db_session, email="beq2.conc.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="beq2.conc.binh@example.com", display_name="Bình"
    )
    chi, chi_tok = create_verified_user(
        db_session, email="beq2.conc.chi@example.com", display_name="Chi"
    )
    grp = _create_group(db_session, owner_id=an.id, member_ids=[binh.id, chi.id])

    bill, _ = _create_group_draft_and_open_claims(
        client,
        an_tok,
        group_id=grp.id,
        items=[
            {
                "name": "Combo nướng",
                "unit": "set",
                "unit_price_vnd": 300_000,
                "quantity": "1",
                "category_code": "FOOD_DRINK",
                "beneficiary_ids": [an.id],
            }
        ],
    )
    item_id = bill["items"][0]["id"]

    for tok in (binh_tok, chi_tok):
        assert_ok_envelope(
            client.post(
                f"/api/v1/bills/{bill['id']}/claims/submit",
                headers=auth_headers(tok),
                json={
                    "expected_content_version": bill["content_version"],
                    "selected_item_ids": [item_id],
                },
            ),
            201,
        )

    expected_ver = bill["version"]
    expected_cv = bill["content_version"]

    def _worker() -> int:
        with pg_session_factory() as s:
            try:
                groups_service.approve_all_claims(
                    s,
                    bill_id=bill["id"],
                    current_user_id=an.id,
                    expected_version=expected_ver,
                    expected_content_version=expected_cv,
                    close_collection=True,
                    confirm_bill=True,
                )
                s.commit()
                return 200
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return getattr(exc, "status_code", 500)

    with ThreadPoolExecutor(max_workers=2) as pool:
        outcomes = list(pool.map(lambda _: _worker(), range(2)))

    assert sorted(outcomes) == [200, 409]

    db_session.expire_all()
    obs = db_session.scalars(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    ).all()
    assert len(obs) == 2
    assert {ob.debtor_id: ob.original_amount_vnd for ob in obs} == {
        binh.id: 100_000,
        chi.id: 100_000,
    }
