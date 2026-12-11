"""PostgreSQL integration tests for Bills, Remainder Split, Permissions, Trash & Cancel (TC-06..TC-10, TC-28..TC-32)."""

from __future__ import annotations

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.ids import uuid7_str
from app.models import (
    Group,
    GroupMember,
    ObligationLedger,
    PaymentReceipt,
    SettlementBatch,
    SettlementBatchSource,
    TransferItem,
    TransferSourceAllocation,
)
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def _seed_group(db: Session, owner_id: str, member_ids: list[str]) -> str:
    gid = uuid7_str()
    db.add(Group(id=gid, name="Nhóm Test", owner_id=owner_id))
    db.flush()
    db.add(GroupMember(id=uuid7_str(), group_id=gid, user_id=owner_id, role="OWNER"))
    for mid in member_ids:
        db.add(GroupMember(id=uuid7_str(), group_id=gid, user_id=mid, role="MEMBER"))
    db.commit()
    return gid


def test_confirm_group_bill_h01_creates_ledger_without_self_debt(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session,
        email="an@example.com",
        display_name="An",
        user_id="01930000-0000-7000-8000-000000000001",
    )
    binh, _ = create_verified_user(
        db_session,
        email="binh@example.com",
        display_name="Bình",
        user_id="01930000-0000-7000-8000-000000000002",
    )
    chi, _ = create_verified_user(
        db_session,
        email="chi@example.com",
        display_name="Chi",
        user_id="01930000-0000-7000-8000-000000000003",
    )
    gid = _seed_group(db_session, chi.id, [an.id, binh.id])

    create_resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(an_tok),
        json={
            "title": "Bữa tối nhà mình",
            "merchant_name": "Quán Nhà",
            "purchase_date": "2026-11-07",
            "scope": "GROUP",
            "group_id": gid,
            "items": [
                {
                    "name": "Pizza",
                    "unit": "phần",
                    "unit_price_vnd": 180000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [an.id, binh.id, chi.id],
                },
                {
                    "name": "Mì",
                    "unit": "phần",
                    "unit_price_vnd": 120000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [binh.id],
                },
                {
                    "name": "Nước",
                    "unit": "ly",
                    "unit_price_vnd": 20000,
                    "quantity": "3",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [an.id, chi.id],
                },
            ],
        },
    )
    bill = assert_ok_envelope(create_resp, 201)
    assert bill["total_amount_vnd"] == 360000

    confirm_resp = client.post(
        f"/api/v1/bills/{bill['id']}/confirm",
        headers=auth_headers(an_tok),
        json={"expected_version": bill["version"]},
    )
    confirmed = assert_ok_envelope(confirm_resp, 200)
    assert confirmed["status"] == "CONFIRMED"

    ledgers = db_session.scalars(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    ).all()
    by_debtor = {row.debtor_id: row.remaining_amount_vnd for row in ledgers}
    assert an.id not in by_debtor
    assert by_debtor == {binh.id: 180000, chi.id: 90000}


def test_remainder_split_100k_by_3_and_non_integer_line_rejected(
    client: TestClient, db_session: Session
) -> None:
    an, _ = create_verified_user(
        db_session,
        email="an2@example.com",
        display_name="An",
        user_id="01930000-0000-7000-8000-000000000001",
    )
    binh, binh_tok = create_verified_user(
        db_session,
        email="binh2@example.com",
        display_name="Bình",
        user_id="01930000-0000-7000-8000-000000000002",
    )
    chi, _ = create_verified_user(
        db_session,
        email="chi2@example.com",
        display_name="Chi",
        user_id="01930000-0000-7000-8000-000000000003",
    )

    # 100.000 / 3 paid by Bình -> An gets 33.334, Bình 33.333, Chi 33.333
    r = client.post(
        "/api/v1/bills",
        headers=auth_headers(binh_tok),
        json={
            "title": "Chia 100k",
            "purchase_date": "2026-11-08",
            "scope": "DIRECT",
            "items": [
                {
                    "name": "Combo",
                    "unit": "phần",
                    "unit_price_vnd": 100000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [chi.id, an.id, binh.id],
                }
            ],
        },
    )
    bill = assert_ok_envelope(r, 201)
    shares = {s["beneficiary_id"]: s["share_amount_vnd"] for s in bill["items"][0]["allocations"]}
    assert shares == {an.id: 33334, binh.id: 33333, chi.id: 33333}

    # Non-integer line total 0.3333 * 10001 -> 422 NON_INTEGER_LINE_TOTAL
    bad = client.post(
        "/api/v1/bills",
        headers=auth_headers(binh_tok),
        json={
            "title": "Lẻ VND",
            "purchase_date": "2026-11-08",
            "scope": "PERSONAL",
            "items": [
                {
                    "name": "Lẻ",
                    "unit": "kg",
                    "unit_price_vnd": 10001,
                    "quantity": "0.3333",
                    "category_code": "GROCERIES",
                    "beneficiary_ids": [binh.id],
                }
            ],
        },
    )
    assert_error_envelope(bad, 422, "NON_INTEGER_LINE_TOTAL")


def test_personal_scope_enforcement_and_can_view_bill(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an3@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh3@example.com", display_name="Bình")
    gid = _seed_group(db_session, an.id, [binh.id])

    # PERSONAL with another beneficiary -> 422 INVALID_BENEFICIARY_SCOPE
    bad_ben = client.post(
        "/api/v1/bills",
        headers=auth_headers(an_tok),
        json={
            "title": "Cá nhân sai",
            "purchase_date": "2026-11-08",
            "scope": "PERSONAL",
            "items": [
                {
                    "name": "Nước",
                    "unit": "ly",
                    "unit_price_vnd": 20000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [binh.id],
                }
            ],
        },
    )
    assert_error_envelope(bad_ben, 422, "INVALID_BENEFICIARY_SCOPE")

    # PERSONAL with group_id != null -> 422 INVALID_BENEFICIARY_SCOPE
    bad_grp = client.post(
        "/api/v1/bills",
        headers=auth_headers(an_tok),
        json={
            "title": "Cá nhân kèm nhóm",
            "purchase_date": "2026-11-08",
            "scope": "PERSONAL",
            "group_id": gid,
            "items": [
                {
                    "name": "Nước",
                    "unit": "ly",
                    "unit_price_vnd": 20000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [an.id],
                }
            ],
        },
    )
    assert_error_envelope(bad_grp, 422, "INVALID_BENEFICIARY_SCOPE")

    # Unopened GROUP draft hidden from Bình in both list and detail (404)
    draft_resp = client.post(
        "/api/v1/bills",
        headers=auth_headers(an_tok),
        json={
            "title": "Nháp kín",
            "purchase_date": "2026-11-08",
            "scope": "GROUP",
            "group_id": gid,
            "items": [
                {
                    "name": "Bánh",
                    "unit": "cái",
                    "unit_price_vnd": 50000,
                    "quantity": "1",
                    "category_code": "FOOD_DRINK",
                    "beneficiary_ids": [an.id, binh.id],
                }
            ],
        },
    )
    draft_id = assert_ok_envelope(draft_resp, 201)["id"]

    list_binh = assert_ok_envelope(client.get("/api/v1/bills", headers=auth_headers(binh_tok)), 200)
    assert all(b["id"] != draft_id for b in list_binh["items"])
    assert_error_envelope(
        client.get(f"/api/v1/bills/{draft_id}", headers=auth_headers(binh_tok)),
        404,
        "NOT_FOUND",
    )


def test_trash_restore_and_valid_cancel_bill(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an4@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh4@example.com", display_name="Bình")

    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "HĐ nháp",
                "purchase_date": "2026-11-09",
                "scope": "PERSONAL",
                "items": [
                    {
                        "name": "Sữa",
                        "unit": "hộp",
                        "unit_price_vnd": 40000,
                        "quantity": "1",
                        "category_code": "GROCERIES",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        201,
    )

    trashed = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/trash",
            headers=auth_headers(an_tok),
            json={"expected_version": draft["version"]},
        ),
        200,
    )
    assert trashed["status"] == "TRASHED"

    restored = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/restore",
            headers=auth_headers(an_tok),
            json={"expected_version": trashed["version"]},
        ),
        200,
    )
    assert restored["status"] == "DRAFT"

    # Confirm a DIRECT bill with Bình then cancel it -> ledger VOIDED (0đ)
    direct = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "HĐ cần hủy",
                "purchase_date": "2026-11-09",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Cơm",
                        "unit": "phần",
                        "unit_price_vnd": 100000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id, binh.id],
                    }
                ],
            },
        ),
        201,
    )
    conf = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{direct['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": direct["version"]},
        ),
        200,
    )

    cancelled = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{direct['id']}/cancel",
            headers=auth_headers(an_tok),
            json={"expected_version": conf["version"], "reason": "Nhập sai quán"},
        ),
        200,
    )
    assert cancelled["status"] == "CANCELLED"
    ledger = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == direct["id"])
    )
    assert ledger is not None
    assert ledger.status == "VOIDED"
    debts_after = assert_ok_envelope(
        client.get("/api/v1/debts/summary?scope=PERSONAL", headers=auth_headers(an_tok)), 200
    )
    assert debts_after["my_to_receive_vnd"] == 0


def test_cancel_blocks_2a_2b_2c_priority(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an5@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh5@example.com", display_name="Bình")

    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "HĐ khóa",
                "purchase_date": "2026-11-09",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Bún",
                        "unit": "tô",
                        "unit_price_vnd": 100000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [binh.id],
                    }
                ],
            },
        ),
        201,
    )
    conf = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": bill["version"]},
        ),
        200,
    )
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None

    # Create batch + source -> 2a BILL_LOCKED_IN_SETTLEMENT
    batch = SettlementBatch(
        id=uuid7_str(),
        scope="PAIR",
        group_id=None,
        created_by=an.id,
        status="ISSUED",
    )
    db_session.add(batch)
    db_session.flush()
    db_session.add(
        SettlementBatchSource(
            id=uuid7_str(),
            batch_id=batch.id,
            obligation_id=ob.id,
            reserved_amount_vnd=100000,
            netted_amount_vnd=0,
            source_status="ACTIVE",
        )
    )
    db_session.commit()

    r_2a = client.post(
        f"/api/v1/bills/{bill['id']}/cancel",
        headers=auth_headers(an_tok),
        json={"expected_version": conf["version"], "reason": "Test 2a"},
    )
    assert_error_envelope(r_2a, 409, "BILL_LOCKED_IN_SETTLEMENT")

    # Add PENDING_CONFIRMATION transfer -> 2b BILL_HAS_PENDING_TRANSFER (2b > 2a)
    tr = TransferItem(
        id=uuid7_str(),
        batch_id=batch.id,
        payer_id=binh.id,
        payee_id=an.id,
        amount_vnd=100000,
        status="PENDING_CONFIRMATION",
        version=1,
    )
    db_session.add(tr)
    db_session.flush()
    db_session.add(
        TransferSourceAllocation(
            id=uuid7_str(),
            transfer_id=tr.id,
            obligation_id=ob.id,
            allocated_amount_vnd=100000,
        )
    )
    db_session.commit()

    r_2b = client.post(
        f"/api/v1/bills/{bill['id']}/cancel",
        headers=auth_headers(an_tok),
        json={"expected_version": conf["version"], "reason": "Test 2b"},
    )
    assert_error_envelope(r_2b, 409, "BILL_HAS_PENDING_TRANSFER")

    # Add CONFIRMED receipt -> 2c BILL_HAS_CONFIRMED_RECEIPT (2c > 2b > 2a)
    db_session.add(
        PaymentReceipt(
            id=uuid7_str(),
            transfer_id=tr.id,
            confirmed_by=an.id,
            received_amount_vnd=100000,
        )
    )
    db_session.commit()

    r_2c = client.post(
        f"/api/v1/bills/{bill['id']}/cancel",
        headers=auth_headers(an_tok),
        json={"expected_version": conf["version"], "reason": "Test 2c"},
    )
    assert_error_envelope(r_2c, 409, "BILL_HAS_CONFIRMED_RECEIPT")


def test_lookup_user_by_email_and_update_draft_preserves_content_version_on_title_only(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.u@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh.u@example.com", display_name="Bình")

    lookup = assert_ok_envelope(
        client.get("/api/v1/users/lookup?email=binh.u@example.com", headers=auth_headers(an_tok)),
        200,
    )
    assert lookup["id"] == binh.id

    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Tiêu đề cũ",
                "purchase_date": "2026-11-08",
                "scope": "PERSONAL",
                "items": [
                    {
                        "name": "Bánh",
                        "unit": "cái",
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
    upd = assert_ok_envelope(
        client.put(
            f"/api/v1/bills/{draft['id']}",
            headers=auth_headers(an_tok),
            json={
                "expected_version": draft["version"],
                "title": "Tiêu đề mới",
                "purchase_date": "2026-11-08",
                "scope": "PERSONAL",
                "items": [
                    {
                        "name": "Bánh",
                        "unit": "cái",
                        "unit_price_vnd": 30000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id],
                    }
                ],
            },
        ),
        200,
    )
    assert upd["version"] == draft["version"] + 1
    assert upd["content_version"] == draft["content_version"]


def test_list_bills_participant_id_filters_by_actual_beneficiaries(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.part@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh.part@example.com", display_name="Bình")

    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Trả hộ Bình",
                "purchase_date": "2026-11-08",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Cà phê",
                        "unit": "ly",
                        "unit_price_vnd": 45000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [binh.id],
                    }
                ],
            },
        ),
        201,
    )

    by_binh = assert_ok_envelope(
        client.get(f"/api/v1/bills?participant_id={binh.id}", headers=auth_headers(an_tok)),
        200,
    )
    assert [b["id"] for b in by_binh["items"]] == [bill["id"]]

    # An is owner/payer with 0 allocations -> must NOT match participant_id=an.id
    by_an = assert_ok_envelope(
        client.get(f"/api/v1/bills?participant_id={an.id}", headers=auth_headers(an_tok)),
        200,
    )
    assert by_an["items"] == []
