"""PostgreSQL integration tests for BE14: payer_id, discount_vnd/extra_fee_vnd & migration 0008."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.ids import uuid7_str
from app.models import DebtReminder, Group, GroupInviteCode, GroupMember, Notification
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def _create_group(
    db: Session, *, owner_id: str, member_ids: list[str], name: str = "Nhóm BE14"
) -> Group:
    g = Group(id=uuid7_str(), name=name, owner_id=owner_id)
    db.add(g)
    db.flush()
    all_members = list(dict.fromkeys([owner_id, *member_ids]))
    for uid in all_members:
        db.add(
            GroupMember(
                id=uuid7_str(),
                group_id=g.id,
                user_id=uid,
                role="OWNER" if uid == owner_id else "MEMBER",
            )
        )
    db.commit()
    db.refresh(g)
    return g


def test_personal_bill_rejects_other_payer(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="p1.owner@example.com", display_name="An"
    )
    other, _ = create_verified_user(
        db_session, email="p1.other@example.com", display_name="Bình"
    )
    resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-personal-payer-1"),
        json={
            "title": "Ăn trưa",
            "purchase_date": "2026-12-15",
            "scope": "PERSONAL",
            "payer_id": other.id,
            "items": [
                {
                    "name": "Cơm",
                    "unit": "phần",
                    "unit_price_vnd": 45000,
                    "quantity": "1",
                    "beneficiary_ids": [owner.id],
                }
            ],
        },
    )
    assert_error_envelope(resp, 422, "INVALID_BENEFICIARY_SCOPE")


def test_direct_bill_other_payer_creates_obligation_to_payer_and_allows_view(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="d1.owner@example.com", display_name="An"
    )
    payer, payer_token = create_verified_user(
        db_session, email="d1.payer@example.com", display_name="Bình"
    )
    create_resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-direct-payer-1"),
        json={
            "title": "Lẩu chung",
            "purchase_date": "2026-12-15",
            "scope": "DIRECT",
            "payer_id": payer.id,
            "items": [
                {
                    "name": "Lẩu thái",
                    "unit": "nồi",
                    "unit_price_vnd": 300000,
                    "quantity": "1",
                    "beneficiary_ids": [owner.id, payer.id],
                }
            ],
        },
    )
    draft = assert_ok_envelope(create_resp, 201)
    assert draft["payer_id"] == payer.id
    assert draft["owner_id"] == owner.id

    # Payer can view draft bill
    view_resp = client.get(f"/api/v1/bills/{draft['id']}", headers=auth_headers(payer_token))
    assert assert_ok_envelope(view_resp, 200)["id"] == draft["id"]

    # Confirm -> owner owes payer 150k
    confirm_resp = client.post(
        f"/api/v1/bills/{draft['id']}/confirm",
        headers=auth_headers(owner_token, idempotency_key="be14-direct-confirm-1"),
        json={"expected_version": draft["version"]},
    )
    confirmed = assert_ok_envelope(confirm_resp, 200)
    assert len(confirmed["obligations"]) == 1
    ob = confirmed["obligations"][0]
    assert ob["debtor_id"] == owner.id
    assert ob["creditor_id"] == payer.id
    assert ob["original_amount_vnd"] == 150000


def test_direct_bill_rejects_outsider_payer(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="d2.owner@example.com", display_name="An"
    )
    friend, _ = create_verified_user(
        db_session, email="d2.friend@example.com", display_name="Bình"
    )
    outsider, _ = create_verified_user(
        db_session, email="d2.out@example.com", display_name="Chi"
    )
    resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-direct-outsider-1"),
        json={
            "title": "Cafe",
            "purchase_date": "2026-12-15",
            "scope": "DIRECT",
            "payer_id": outsider.id,
            "items": [
                {
                    "name": "Bạc xỉu",
                    "unit": "ly",
                    "unit_price_vnd": 60000,
                    "quantity": "1",
                    "beneficiary_ids": [owner.id, friend.id],
                }
            ],
        },
    )
    assert_error_envelope(resp, 422, "INVALID_BENEFICIARY_SCOPE")


def test_group_bill_member_payer_and_reject_non_member(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="g1.owner@example.com", display_name="An"
    )
    payer, _ = create_verified_user(
        db_session, email="g1.payer@example.com", display_name="Bình"
    )
    third, _ = create_verified_user(
        db_session, email="g1.third@example.com", display_name="Chi"
    )
    outsider, _ = create_verified_user(
        db_session, email="g1.out@example.com", display_name="Dũng"
    )
    group = _create_group(db_session, owner_id=owner.id, member_ids=[payer.id, third.id])

    # Non-member rejected
    bad = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-group-bad-payer"),
        json={
            "title": "Bữa tối",
            "purchase_date": "2026-12-15",
            "scope": "GROUP",
            "group_id": group.id,
            "payer_id": outsider.id,
            "items": [
                {
                    "name": "Cơm tấm",
                    "unit": "đĩa",
                    "unit_price_vnd": 150000,
                    "quantity": "1",
                    "beneficiary_ids": [owner.id, payer.id, third.id],
                }
            ],
        },
    )
    assert_error_envelope(bad, 422, "INVALID_BENEFICIARY_SCOPE")

    # Valid member payer
    ok = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-group-ok-payer"),
        json={
            "title": "Bữa tối",
            "purchase_date": "2026-12-15",
            "scope": "GROUP",
            "group_id": group.id,
            "payer_id": payer.id,
            "items": [
                {
                    "name": "Cơm tấm",
                    "unit": "đĩa",
                    "unit_price_vnd": 150000,
                    "quantity": "1",
                    "beneficiary_ids": [owner.id, payer.id, third.id],
                }
            ],
        },
    )
    draft = assert_ok_envelope(ok, 201)
    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_token, idempotency_key="be14-group-confirm"),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    assert len(confirmed["obligations"]) == 2
    assert {ob["creditor_id"] for ob in confirmed["obligations"]} == {payer.id}
    assert {ob["debtor_id"] for ob in confirmed["obligations"]} == {owner.id, third.id}
    assert all(ob["original_amount_vnd"] == 50000 for ob in confirmed["obligations"])


def test_discount_and_extra_fee_conservation_and_monthly_stats(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="adj.owner@example.com", display_name="An"
    )
    friend, _ = create_verified_user(
        db_session, email="adj.friend@example.com", display_name="Bình"
    )
    # subtotal = 200k, discount = 30k, extra_fee = 10k -> net_total = 180k (90k each)
    create_resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-adj-create"),
        json={
            "title": "BBQ có giảm giá",
            "purchase_date": "2026-12-15",
            "scope": "DIRECT",
            "discount_vnd": 30000,
            "extra_fee_vnd": 10000,
            "items": [
                {
                    "name": "Thịt nướng",
                    "unit": "combo",
                    "unit_price_vnd": 200000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [owner.id, friend.id],
                }
            ],
        },
    )
    draft = assert_ok_envelope(create_resp, 201)
    assert draft["subtotal_vnd"] == 200000
    assert draft["discount_vnd"] == 30000
    assert draft["extra_fee_vnd"] == 10000
    assert draft["total_amount_vnd"] == 180000
    assert (
        sum(p["consumed_vnd"] for p in draft["participant_summaries"])
        == draft["total_amount_vnd"]
    )

    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_token, idempotency_key="be14-adj-confirm"),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    assert len(confirmed["obligations"]) == 1
    assert confirmed["obligations"][0]["original_amount_vnd"] == 90000

    # Monthly stats for owner should reflect adjusted 90k (not raw 100k)
    stats_resp = client.get(
        "/api/v1/stats/monthly?month=2026-12", headers=auth_headers(owner_token)
    )
    stats = assert_ok_envelope(stats_resp, 200)
    assert stats["total_spent_vnd"] == 90000
    assert stats["total_advanced_vnd"] == 180000
    assert stats["by_category"][0]["spent_vnd"] == 90000


def test_discount_exceeding_subtotal_plus_fee_rejected(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="neg.owner@example.com", display_name="An"
    )
    resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(owner_token, idempotency_key="be14-neg-total"),
        json={
            "title": "Voucher quá lớn",
            "purchase_date": "2026-12-15",
            "scope": "PERSONAL",
            "discount_vnd": 100000,
            "extra_fee_vnd": 10000,
            "items": [
                {
                    "name": "Trà sữa",
                    "unit": "ly",
                    "unit_price_vnd": 50000,
                    "quantity": "1",
                    "beneficiary_ids": [owner.id],
                }
            ],
        },
    )
    assert_error_envelope(resp, 422, "VALIDATION_ERROR")


def test_update_draft_updates_payer_and_adjustments(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="upd.owner@example.com", display_name="An"
    )
    friend, _ = create_verified_user(
        db_session, email="upd.friend@example.com", display_name="Bình"
    )
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token, idempotency_key="be14-upd-create"),
            json={
                "title": "Ăn vặt",
                "purchase_date": "2026-12-15",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Bánh tráng",
                        "unit": "phần",
                        "unit_price_vnd": 100000,
                        "quantity": "1",
                        "beneficiary_ids": [owner.id, friend.id],
                    }
                ],
            },
        ),
        201,
    )
    updated = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{draft['id']}",
            headers=auth_headers(owner_token, idempotency_key="be14-upd-put"),
            json={
                "expected_version": draft["version"],
                "title": "Ăn vặt",
                "purchase_date": "2026-12-15",
                "scope": "DIRECT",
                "payer_id": friend.id,
                "discount_vnd": 20000,
                "extra_fee_vnd": 10000,
                "items": [
                    {
                        "name": "Bánh tráng",
                        "unit": "phần",
                        "unit_price_vnd": 100000,
                        "quantity": "1",
                        "beneficiary_ids": [owner.id, friend.id],
                    }
                ],
            },
        ),
        200,
    )
    assert updated["payer_id"] == friend.id
    assert updated["subtotal_vnd"] == 100000
    assert updated["discount_vnd"] == 20000
    assert updated["extra_fee_vnd"] == 10000
    assert updated["total_amount_vnd"] == 90000


def test_discount_odd_vnd_largest_remainder_conservation(
    client: TestClient, db_session: Session
) -> None:
    u_a, tok_a = create_verified_user(
        db_session,
        email="odd.a@example.com",
        display_name="A",
        user_id="01930000-0000-7000-8000-00000000000a",
    )
    u_b, _ = create_verified_user(
        db_session,
        email="odd.b@example.com",
        display_name="B",
        user_id="01930000-0000-7000-8000-00000000000b",
    )
    u_c, _ = create_verified_user(
        db_session,
        email="odd.c@example.com",
        display_name="C",
        user_id="01930000-0000-7000-8000-00000000000c",
    )
    # 300k split equally (100k each), extra fee 1000 -> 100334, 100333, 100333
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(tok_a, idempotency_key="be14-odd-create"),
            json={
                "title": "Chia lẻ phí",
                "purchase_date": "2026-12-15",
                "scope": "DIRECT",
                "extra_fee_vnd": 1000,
                "items": [
                    {
                        "name": "Món chung",
                        "unit": "phần",
                        "unit_price_vnd": 300000,
                        "quantity": "1",
                        "beneficiary_ids": [u_a.id, u_b.id, u_c.id],
                    }
                ],
            },
        ),
        201,
    )
    assert draft["total_amount_vnd"] == 301000
    by_user = {p["user_id"]: p["consumed_vnd"] for p in draft["participant_summaries"]}
    assert by_user[u_a.id] == 100334
    assert by_user[u_b.id] == 100333
    assert by_user[u_c.id] == 100333
    assert sum(by_user.values()) == 301000


def test_migration_0008_invite_codes_and_debt_reminders_tables(
    db_session: Session,
) -> None:
    u1, _ = create_verified_user(
        db_session, email="m8.u1@example.com", display_name="An"
    )
    u2, _ = create_verified_user(
        db_session, email="m8.u2@example.com", display_name="Bình"
    )
    g = _create_group(db_session, owner_id=u1.id, member_ids=[u2.id])

    ic = GroupInviteCode(
        id=uuid7_str(),
        group_id=g.id,
        code="EXMA7K9P",
        created_by=u1.id,
        expires_at=datetime.now(UTC) + timedelta(days=7),
    )
    dr = DebtReminder(
        id=uuid7_str(),
        sender_id=u1.id,
        target_user_id=u2.id,
    )
    db_session.add_all([ic, dr])
    db_session.commit()

    assert (
        db_session.scalar(
            select(GroupInviteCode).where(GroupInviteCode.code == "EXMA7K9P")
        )
        is not None
    )
    assert (
        db_session.scalar(
            select(DebtReminder).where(
                DebtReminder.sender_id == u1.id,
                DebtReminder.target_user_id == u2.id,
            )
        )
        is not None
    )


def test_multi_category_large_discount_non_negative_and_cancel_preview(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="mc.owner@example.com", display_name="An"
    )
    # 2 categories: FOOD_DRINK 60k + SHOPPING 40k = 100k, discount 80k -> net 20k (12k + 8k)
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token, idempotency_key="be14-mc-create"),
            json={
                "title": "Siêu thị voucher 80%",
                "purchase_date": "2026-12-15",
                "scope": "PERSONAL",
                "discount_vnd": 80000,
                "items": [
                    {
                        "name": "Trà",
                        "unit": "hộp",
                        "unit_price_vnd": 60000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [owner.id],
                    },
                    {
                        "name": "Khăn giấy",
                        "unit": "gói",
                        "unit_price_vnd": 40000,
                        "quantity": "1",
                        "category_code": "SHOPPING",
                        "beneficiary_ids": [owner.id],
                    },
                ],
            },
        ),
        201,
    )
    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_token, idempotency_key="be14-mc-confirm"),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    stats = assert_ok_envelope(
        client.get("/api/v1/stats/monthly?month=2026-12", headers=auth_headers(owner_token)),
        200,
    )
    assert stats["total_spent_vnd"] == 20000
    by_cat = {c["category_code"]: c["spent_vnd"] for c in stats["by_category"]}
    assert by_cat == {"FOOD_DRINK": 12000, "SHOPPING": 8000}
    assert all(v >= 0 for v in by_cat.values())

    preview = assert_ok_envelope(
        client.get(
            f"/api/v1/bills/{confirmed['id']}/cancel-preview",
            headers=auth_headers(owner_token),
        ),
        200,
    )
    assert preview["owner_stats_reduction_vnd"] == 20000


def test_payer_notified_on_confirm_and_cancel_when_payer_differs_from_owner(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="lends.owner@example.com", display_name="An"
    )
    payer, _payer_token = create_verified_user(
        db_session, email="lends.payer@example.com", display_name="Bình"
    )
    # Bình pays for a shared DIRECT bill created by An -> Bình is notified on confirm & cancel
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token, idempotency_key="be14-lends-create"),
            json={
                "title": "Bình trả tiền vé",
                "purchase_date": "2026-12-15",
                "scope": "DIRECT",
                "payer_id": payer.id,
                "items": [
                    {
                        "name": "Vé xem phim",
                        "unit": "vé",
                        "unit_price_vnd": 120000,
                        "quantity": "1",
                        "beneficiary_ids": [owner.id, payer.id],
                    }
                ],
            },
        ),
        201,
    )
    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_token, idempotency_key="be14-lends-confirm"),
            json={"expected_version": draft["version"]},
        ),
        200,
    )

    # Payer receives BILL_CONFIRMED notification
    notif = db_session.scalar(
        select(Notification).where(
            Notification.user_id == payer.id,
            Notification.event_type == "BILL_CONFIRMED",
            Notification.resource_id == confirmed["id"],
        )
    )
    assert notif is not None

    # Cancel -> payer also receives BILL_CANCELLED notification
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{confirmed['id']}/cancel",
            headers=auth_headers(owner_token, idempotency_key="be14-lends-cancel"),
            json={"expected_version": confirmed["version"], "reason": "Đổi ý"},
        ),
        200,
    )
    cancel_notif = db_session.scalar(
        select(Notification).where(
            Notification.user_id == payer.id,
            Notification.event_type == "BILL_CANCELLED",
            Notification.resource_id == confirmed["id"],
        )
    )
    assert cancel_notif is not None


def test_update_omitted_adjustments_preserves_values(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="be14r.owner@example.com", display_name="An"
    )
    friend, _ = create_verified_user(
        db_session, email="be14r.friend@example.com", display_name="Bình"
    )

    base_items = [
        {
            "name": "Cơm phần",
            "unit": "suất",
            "unit_price_vnd": 100000,
            "quantity": "1",
            "category_code": "FOOD_DRINK",
            "beneficiary_ids": [owner.id, friend.id],
        }
    ]

    # New POST omitting adjustments still defaults both to 0
    plain_draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token, idempotency_key="be14r-post-default"),
            json={
                "title": "Nháp mặc định",
                "purchase_date": "2026-12-20",
                "scope": "DIRECT",
                "items": base_items,
            },
        ),
        201,
    )
    assert plain_draft["discount_vnd"] == 0
    assert plain_draft["extra_fee_vnd"] == 0
    assert plain_draft["total_amount_vnd"] == 100000

    # Draft 100_000, discount 10_000, extra_fee 5_000 -> total 95_000
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token, idempotency_key="be14r-create"),
            json={
                "title": "Bữa trưa văn phòng",
                "purchase_date": "2026-12-20",
                "scope": "DIRECT",
                "discount_vnd": 10000,
                "extra_fee_vnd": 5000,
                "items": base_items,
            },
        ),
        201,
    )
    bill_id = draft["id"]
    assert draft["subtotal_vnd"] == 100000
    assert draft["discount_vnd"] == 10000
    assert draft["extra_fee_vnd"] == 5000
    assert draft["total_amount_vnd"] == 95000

    # PUT with required fields only (rename title, omit discount_vnd & extra_fee_vnd) -> preserves 95_000
    after_put = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{bill_id}",
            headers=auth_headers(owner_token, idempotency_key="be14r-put-omit"),
            json={
                "expected_version": draft["version"],
                "title": "Bữa trưa văn phòng (PUT)",
                "purchase_date": "2026-12-20",
                "scope": "DIRECT",
                "items": base_items,
            },
        ),
        200,
    )
    assert after_put["title"] == "Bữa trưa văn phòng (PUT)"
    assert after_put["discount_vnd"] == 10000
    assert after_put["extra_fee_vnd"] == 5000
    assert after_put["total_amount_vnd"] == 95000

    # PATCH with required fields only (rename title, omit discount_vnd & extra_fee_vnd) -> preserves 95_000
    patch_omit_body = {
        "expected_version": after_put["version"],
        "title": "Bữa trưa văn phòng (PATCH)",
        "purchase_date": "2026-12-20",
        "scope": "DIRECT",
        "items": base_items,
    }
    after_patch = assert_ok_envelope(
        client.patch(
            f"/api/v1/bills/{bill_id}",
            headers=auth_headers(owner_token, idempotency_key="be14r-patch-omit"),
            json=patch_omit_body,
        ),
        200,
    )
    assert after_patch["title"] == "Bữa trưa văn phòng (PATCH)"
    assert after_patch["discount_vnd"] == 10000
    assert after_patch["extra_fee_vnd"] == 5000
    assert after_patch["total_amount_vnd"] == 95000

    # Idempotency hash distinguishes omitted fields from explicit 0
    replay_resp = client.patch(
        f"/api/v1/bills/{bill_id}",
        headers=auth_headers(owner_token, idempotency_key="be14r-patch-omit"),
        json=patch_omit_body,
    )
    assert replay_resp.headers.get("X-Idempotent-Replayed") == "true"
    assert assert_ok_envelope(replay_resp, 200)["total_amount_vnd"] == 95000

    mismatch_discount_zero = client.patch(
        f"/api/v1/bills/{bill_id}",
        headers=auth_headers(owner_token, idempotency_key="be14r-patch-omit"),
        json={**patch_omit_body, "discount_vnd": 0},
    )
    assert_error_envelope(mismatch_discount_zero, 409, "IDEMPOTENCY_PAYLOAD_MISMATCH")

    mismatch_fee_zero = client.patch(
        f"/api/v1/bills/{bill_id}",
        headers=auth_headers(owner_token, idempotency_key="be14r-patch-omit"),
        json={**patch_omit_body, "extra_fee_vnd": 0},
    )
    assert_error_envelope(mismatch_fee_zero, 409, "IDEMPOTENCY_PAYLOAD_MISMATCH")

    # Stale expected_version must not overwrite title or adjustments
    stale_resp = client.put(
        f"/api/v1/bills/{bill_id}",
        headers=auth_headers(owner_token, idempotency_key="be14r-put-stale"),
        json={
            "expected_version": draft["version"],
            "title": "Ghi đè lỗi thời",
            "purchase_date": "2026-12-20",
            "scope": "DIRECT",
            "discount_vnd": 0,
            "extra_fee_vnd": 0,
            "items": base_items,
        },
    )
    assert_error_envelope(stale_resp, 409, "VERSION_CONFLICT")
    reopened = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill_id}", headers=auth_headers(owner_token)),
        200,
    )
    assert reopened["version"] == after_patch["version"]
    assert reopened["title"] == "Bữa trưa văn phòng (PATCH)"
    assert reopened["discount_vnd"] == 10000
    assert reopened["extra_fee_vnd"] == 5000
    assert reopened["total_amount_vnd"] == 95000

    # Explicitly send discount_vnd = 0 alone (omit extra_fee_vnd) -> total 105_000
    after_clear_discount = assert_ok_envelope(
        client.patch(
            f"/api/v1/bills/{bill_id}",
            headers=auth_headers(owner_token, idempotency_key="be14r-clear-discount"),
            json={
                "expected_version": after_patch["version"],
                "title": "Bữa trưa văn phòng (PATCH)",
                "purchase_date": "2026-12-20",
                "scope": "DIRECT",
                "discount_vnd": 0,
                "items": base_items,
            },
        ),
        200,
    )
    assert after_clear_discount["discount_vnd"] == 0
    assert after_clear_discount["extra_fee_vnd"] == 5000
    assert after_clear_discount["total_amount_vnd"] == 105000

    # Re-apply discount_vnd = 10_000 while omitting extra_fee_vnd -> back to 95_000, then clear both to 0 -> 100_000
    restored_discount = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{bill_id}",
            headers=auth_headers(owner_token, idempotency_key="be14r-restore-discount"),
            json={
                "expected_version": after_clear_discount["version"],
                "title": "Bữa trưa văn phòng (PATCH)",
                "purchase_date": "2026-12-20",
                "scope": "DIRECT",
                "discount_vnd": 10000,
                "items": base_items,
            },
        ),
        200,
    )
    assert restored_discount["discount_vnd"] == 10000
    assert restored_discount["extra_fee_vnd"] == 5000
    assert restored_discount["total_amount_vnd"] == 95000

    after_clear_both = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{bill_id}",
            headers=auth_headers(owner_token, idempotency_key="be14r-clear-both"),
            json={
                "expected_version": restored_discount["version"],
                "title": "Bữa trưa văn phòng (PATCH)",
                "purchase_date": "2026-12-20",
                "scope": "DIRECT",
                "discount_vnd": 0,
                "extra_fee_vnd": 0,
                "items": base_items,
            },
        ),
        200,
    )
    assert after_clear_both["discount_vnd"] == 0
    assert after_clear_both["extra_fee_vnd"] == 0
    assert after_clear_both["total_amount_vnd"] == 100000


def test_update_omitted_adjustments_item_edit_validation_reopen_confirm_and_stats(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_token = create_verified_user(
        db_session, email="be14r.flow.owner@example.com", display_name="An"
    )
    friend, _ = create_verified_user(
        db_session, email="be14r.flow.friend@example.com", display_name="Bình"
    )

    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_token, idempotency_key="be14r-flow-create"),
            json={
                "title": "Mua đồ chung",
                "purchase_date": "2026-12-21",
                "scope": "DIRECT",
                "discount_vnd": 20000,
                "extra_fee_vnd": 10000,
                "items": [
                    {
                        "name": "Món ban đầu",
                        "unit": "phần",
                        "unit_price_vnd": 100000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [owner.id, friend.id],
                    }
                ],
            },
        ),
        201,
    )
    bill_id = draft["id"]
    assert draft["total_amount_vnd"] == 90000

    # Validation uses effective preserved discount/fee: 5_000 - 20_000 + 10_000 = -5_000 -> 422
    invalid_edit = client.put(
        f"/api/v1/bills/{bill_id}",
        headers=auth_headers(owner_token, idempotency_key="be14r-flow-invalid"),
        json={
            "expected_version": draft["version"],
            "title": "Mua đồ chung",
            "purchase_date": "2026-12-21",
            "scope": "DIRECT",
            "items": [
                {
                    "name": "Món quá nhỏ",
                    "unit": "phần",
                    "unit_price_vnd": 5000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [owner.id, friend.id],
                }
            ],
        },
    )
    assert_error_envelope(invalid_edit, 422, "VALIDATION_ERROR")

    # Edit items (subtotal -> 200_000 across 2 categories) while omitting adjustments -> net 190_000
    edited = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{bill_id}",
            headers=auth_headers(owner_token, idempotency_key="be14r-flow-edit-items"),
            json={
                "expected_version": draft["version"],
                "title": "Mua đồ chung đã sửa món",
                "purchase_date": "2026-12-21",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Đồ ăn",
                        "unit": "phần",
                        "unit_price_vnd": 120000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [owner.id, friend.id],
                    },
                    {
                        "name": "Đồ gia dụng",
                        "unit": "món",
                        "unit_price_vnd": 80000,
                        "quantity": "1",
                        "category_code": "SHOPPING",
                        "beneficiary_ids": [owner.id, friend.id],
                    },
                ],
            },
        ),
        200,
    )
    assert edited["subtotal_vnd"] == 200000
    assert edited["discount_vnd"] == 20000
    assert edited["extra_fee_vnd"] == 10000
    assert edited["total_amount_vnd"] == 190000
    assert sum(p["consumed_vnd"] for p in edited["participant_summaries"]) == 190000

    # Trash -> restore -> reopen draft preserves adjustments
    trashed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill_id}/trash",
            headers=auth_headers(owner_token, idempotency_key="be14r-flow-trash"),
            json={"expected_version": edited["version"]},
        ),
        200,
    )
    restored = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill_id}/restore",
            headers=auth_headers(owner_token, idempotency_key="be14r-flow-restore"),
            json={"expected_version": trashed["version"]},
        ),
        200,
    )
    reopened = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill_id}", headers=auth_headers(owner_token)),
        200,
    )
    assert reopened["version"] == restored["version"]
    assert reopened["discount_vnd"] == 20000
    assert reopened["extra_fee_vnd"] == 10000
    assert reopened["total_amount_vnd"] == 190000

    # Confirm bill -> obligation & monthly stats reflect preserved adjustments (95_000 each)
    confirmed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill_id}/confirm",
            headers=auth_headers(owner_token, idempotency_key="be14r-flow-confirm"),
            json={"expected_version": reopened["version"]},
        ),
        200,
    )
    assert confirmed["status"] == "CONFIRMED"
    assert confirmed["total_amount_vnd"] == 190000
    assert len(confirmed["obligations"]) == 1
    assert confirmed["obligations"][0]["debtor_id"] == friend.id
    assert confirmed["obligations"][0]["creditor_id"] == owner.id
    assert confirmed["obligations"][0]["original_amount_vnd"] == 95000

    stats = assert_ok_envelope(
        client.get(
            "/api/v1/stats/monthly?month=2026-12", headers=auth_headers(owner_token)
        ),
        200,
    )
    assert stats["total_spent_vnd"] == 95000
    assert stats["total_advanced_vnd"] == 190000
    by_cat = {c["category_code"]: c["spent_vnd"] for c in stats["by_category"]}
    assert by_cat == {"FOOD_DRINK": 57000, "SHOPPING": 38000}

