"""PostgreSQL integration tests for BE17: GET /api/v1/debts/counterparties/{user_id}."""

from __future__ import annotations

from datetime import date

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.core.ids import uuid7_str
from app.models import Bill, Group, GroupMember, ObligationLedger
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def _create_group(
    db: Session, *, owner_id: str, member_ids: list[str], name: str = "Nhóm BE17"
) -> Group:
    group = Group(id=uuid7_str(), name=name, owner_id=owner_id)
    db.add(group)
    db.flush()
    for uid in dict.fromkeys([owner_id, *member_ids]):
        db.add(
            GroupMember(
                id=uuid7_str(),
                group_id=group.id,
                user_id=uid,
                role="OWNER" if uid == owner_id else "MEMBER",
            )
        )
    db.commit()
    db.refresh(group)
    return group


def _create_confirmed_bill(
    client: TestClient,
    owner_token: str,
    *,
    title: str,
    amount_vnd: int,
    beneficiary_ids: list[str],
    purchase_date: str = "2026-12-20",
    scope: str = "DIRECT",
    group_id: str | None = None,
    payer_id: str | None = None,
) -> dict:
    payload: dict = {
        "title": title,
        "purchase_date": purchase_date,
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
    if payer_id is not None:
        payload["payer_id"] = payer_id

    draft = assert_ok_envelope(
        client.post("/api/v1/bills", headers=auth_headers(owner_token), json=payload),
        201,
    )
    return assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_token),
            json={"expected_version": draft["version"]},
        ),
        200,
    )


def test_payer_not_beneficiary_visible_from_debtor_and_matches_home_and_pair_summary(
    client: TestClient, db_session: Session
) -> None:
    """An mua hộ Bình 100.000, An không hưởng -> từ Bình thấy An, 1 hóa đơn, số dư -100.000."""
    an, an_tok = create_verified_user(
        db_session, email="be17.an1@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be17.binh1@example.com", display_name="Bình"
    )

    bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Mua hộ",
        amount_vnd=100_000,
        beneficiary_ids=[binh.id],
    )

    # From Bình's account: Home counterparties, PAIR summary, and BE17 detail all agree
    home_items = assert_ok_envelope(
        client.get("/api/v1/debts/counterparties", headers=auth_headers(binh_tok)),
        200,
    )["items"]
    assert len(home_items) == 1
    assert home_items[0]["user_id"] == an.id
    assert home_items[0]["net_balance_vnd"] == -100_000
    assert home_items[0]["shared_bill_count"] == 1
    assert home_items[0]["open_bill_count"] == 1

    pair_summary = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/summary?scope=PAIR&counterparty_id={an.id}",
            headers=auth_headers(binh_tok),
        ),
        200,
    )
    assert pair_summary["my_to_pay_vnd"] == 100_000
    assert pair_summary["my_to_receive_vnd"] == 0

    binh_detail = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)
        ),
        200,
    )
    assert binh_detail["user_id"] == an.id
    assert binh_detail["display_name"] == "An"
    assert binh_detail["net_balance_vnd"] == -100_000
    assert binh_detail["available_net_vnd"] == -100_000
    assert binh_detail["active_transfers"] == []
    assert binh_detail["total"] == 1
    assert binh_detail["open_bill_count"] == 1
    assert len(binh_detail["items"]) == 1
    assert binh_detail["items"][0]["bill_id"] == bill["id"]
    assert binh_detail["items"][0]["title"] == "Mua hộ"
    assert binh_detail["items"][0]["net_remaining_vnd"] == -100_000
    assert binh_detail["items"][0]["reserved_vnd"] == 0

    # Symmetric view from An's account: +100_000
    an_detail = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{binh.id}", headers=auth_headers(an_tok)
        ),
        200,
    )
    assert an_detail["user_id"] == binh.id
    assert an_detail["display_name"] == "Bình"
    assert an_detail["net_balance_vnd"] == 100_000
    assert an_detail["available_net_vnd"] == 100_000
    assert an_detail["total"] == 1
    assert an_detail["items"][0]["net_remaining_vnd"] == 100_000
    assert an_detail["items"][0]["reserved_vnd"] == 0


def test_co_beneficiaries_owing_third_party_excluded_and_outsider_404_matches_nonexistent(
    client: TestClient, db_session: Session
) -> None:
    """Hai người cùng hưởng nhưng nợ người thứ ba không tạo sổ nợ giữa nhau; người ngoài trả 404 giống ID không tồn tại."""
    an, an_tok = create_verified_user(
        db_session, email="be17.co.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="be17.co.binh@example.com", display_name="Bình"
    )
    chi, chi_tok = create_verified_user(
        db_session, email="be17.co.chi@example.com", display_name="Chi"
    )
    outsider, outsider_tok = create_verified_user(
        db_session, email="be17.co.out@example.com", display_name="Người Ngoài"
    )
    group = _create_group(
        db_session, owner_id=chi.id, member_ids=[an.id, binh.id], name="Nhóm Ăn Chung"
    )

    # Chi pays 300k shared equally by An, Bình, Chi -> An owes Chi 100k, Bình owes Chi 100k; NO debt between An and Bình
    chi_bill = _create_confirmed_bill(
        client,
        chi_tok,
        title="Chi trả tiền lẩu",
        amount_vnd=300_000,
        beneficiary_ids=[an.id, binh.id, chi.id],
        scope="GROUP",
        group_id=group.id,
    )

    # An <-> Bình has no pair obligations -> 404 identical to nonexistent ID & outsider & self
    err_co = assert_error_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{binh.id}", headers=auth_headers(an_tok)
        ),
        404,
        "NOT_FOUND",
    )
    err_outsider = assert_error_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{outsider.id}", headers=auth_headers(an_tok)
        ),
        404,
        "NOT_FOUND",
    )
    err_missing = assert_error_envelope(
        client.get(
            "/api/v1/debts/counterparties/01930000-0000-7000-8000-ffffffffffff",
            headers=auth_headers(an_tok),
        ),
        404,
        "NOT_FOUND",
    )
    err_self = assert_error_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(an_tok)
        ),
        404,
        "NOT_FOUND",
    )
    assert err_co["message"] == err_missing["message"]
    assert err_outsider["message"] == err_missing["message"]
    assert err_self["message"] == err_missing["message"]

    # Outsider probing An or Chi also gets 404
    assert_error_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{chi.id}",
            headers=auth_headers(outsider_tok),
        ),
        404,
        "NOT_FOUND",
    )

    # When An and Bình later add a 50k pair bill, Chi's 300k bill is still NOT included in An <-> Bình
    ab_bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Cafe riêng An Bình",
        amount_vnd=50_000,
        beneficiary_ids=[binh.id],
    )
    ab_detail = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{binh.id}", headers=auth_headers(an_tok)
        ),
        200,
    )
    assert ab_detail["total"] == 1
    assert ab_detail["net_balance_vnd"] == 50_000
    assert [it["bill_id"] for it in ab_detail["items"]] == [ab_bill["id"]]
    assert chi_bill["id"] not in [it["bill_id"] for it in ab_detail["items"]]


def test_cancelled_bills_excluded_and_settled_bills_kept_with_zero_balance(
    client: TestClient, db_session: Session
) -> None:
    """Hủy hóa đơn bỏ nguồn VOIDED (nếu hết dữ liệu trả 404); hết nợ (SETTLED) vẫn hiện lịch sử với số dư 0."""
    an, an_tok = create_verified_user(
        db_session, email="be17.cxl.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be17.cxl.binh@example.com", display_name="Bình"
    )
    chi, _ = create_verified_user(
        db_session, email="be17.cxl.chi@example.com", display_name="Chi"
    )

    # Pair An <-> Chi has a single bill that gets cancelled -> VOIDED -> 404
    only_bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Hóa đơn nhầm",
        amount_vnd=70_000,
        beneficiary_ids=[chi.id],
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{only_bill['id']}/cancel",
            headers=auth_headers(an_tok),
            json={"expected_version": only_bill["version"], "reason": "Nhập nhầm"},
        ),
        200,
    )
    assert_error_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{chi.id}", headers=auth_headers(an_tok)
        ),
        404,
        "NOT_FOUND",
    )

    # Pair An <-> Bình has 2 bills: 1 cancelled (VOIDED), 1 settled in full (SETTLED)
    cancelled_bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Món hủy",
        amount_vnd=60_000,
        beneficiary_ids=[binh.id],
        purchase_date="2026-12-19",
    )
    settled_bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Món đã trả hết",
        amount_vnd=120_000,
        beneficiary_ids=[binh.id],
        purchase_date="2026-12-20",
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{cancelled_bill['id']}/cancel",
            headers=auth_headers(an_tok),
            json={"expected_version": cancelled_bill["version"], "reason": "Hủy món"},
        ),
        200,
    )

    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": None},
        ),
        201,
    )
    tr = batch["transfers"][0]
    rep = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": tr["version"]},
        ),
        200,
    )
    tr_rep = rep["transfers"][0]
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/confirm-received",
            headers=auth_headers(an_tok),
            json={"expected_version": tr_rep["version"]},
        ),
        200,
    )

    detail = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)
        ),
        200,
    )
    assert detail["net_balance_vnd"] == 0
    assert detail["available_net_vnd"] == 0
    assert detail["active_transfers"] == []
    assert detail["total"] == 1
    assert detail["open_bill_count"] == 0
    assert len(detail["items"]) == 1
    assert detail["items"][0]["bill_id"] == settled_bill["id"]
    assert detail["items"][0]["net_remaining_vnd"] == 0
    assert detail["items"][0]["reserved_vnd"] == 0
    assert detail["items"][0]["status"] == "SETTLED"

    # Matches Home counts
    home_cp = assert_ok_envelope(
        client.get("/api/v1/debts/counterparties", headers=auth_headers(binh_tok)),
        200,
    )["items"]
    assert len(home_cp) == 1
    assert home_cp[0]["shared_bill_count"] == detail["total"] == 1
    assert home_cp[0]["open_bill_count"] == detail["open_bill_count"] == 0
    assert home_cp[0]["net_balance_vnd"] == detail["net_balance_vnd"] == 0


def test_partial_transfers_disputed_and_group_reservation_hides_other_transfers(
    client: TestClient, db_session: Session
) -> None:
    """Kiểm tra mẫu JSON trả 1 phần, nhiều giao dịch đang mở gồm DISPUTED, và giữ chỗ đợt nhóm không lộ transfer người khác."""
    an, an_tok = create_verified_user(
        db_session, email="be17.tr.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be17.tr.binh@example.com", display_name="Bình"
    )
    chi, chi_tok = create_verified_user(
        db_session, email="be17.tr.chi@example.com", display_name="Chi"
    )

    bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Mua hộ",
        amount_vnd=250_000,
        beneficiary_ids=[binh.id],
    )

    # Step 1: Bình creates 100k partial transfer (UNREPORTED) -> matches BE17 spec JSON sample
    b1 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    t1 = b1["transfers"][0]

    d1 = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)
        ),
        200,
    )
    assert d1["user_id"] == an.id
    assert d1["display_name"] == "An"
    assert d1["net_balance_vnd"] == -250_000
    assert d1["available_net_vnd"] == -150_000
    assert len(d1["active_transfers"]) == 1
    assert d1["active_transfers"][0]["id"] == t1["id"]
    assert d1["active_transfers"][0]["from_user_id"] == binh.id
    assert d1["active_transfers"][0]["to_user_id"] == an.id
    assert d1["active_transfers"][0]["amount_vnd"] == 100_000
    assert d1["active_transfers"][0]["status"] == "UNREPORTED"
    assert d1["total"] == 1
    assert d1["items"][0]["bill_id"] == bill["id"]
    assert d1["items"][0]["title"] == "Mua hộ"
    assert d1["items"][0]["net_remaining_vnd"] == -250_000
    assert d1["items"][0]["reserved_vnd"] == 100_000

    # Step 2: t1 reported & disputed by An (DISPUTED), plus second partial transfer t2 of 50k (UNREPORTED)
    rep1 = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t1['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": t1["version"]},
        ),
        200,
    )
    t1_rep = rep1["transfers"][0]
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t1['id']}/dispute",
            headers=auth_headers(an_tok),
            json={"expected_version": t1_rep["version"], "reason": "Chưa thấy tiền vào"},
        ),
        200,
    )
    b2 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 50_000},
        ),
        201,
    )
    t2 = b2["transfers"][0]

    d2 = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)
        ),
        200,
    )
    assert d2["net_balance_vnd"] == -250_000
    assert d2["available_net_vnd"] == -100_000
    assert d2["items"][0]["reserved_vnd"] == 150_000
    tr_by_id = {t["id"]: t["status"] for t in d2["active_transfers"]}
    assert tr_by_id == {t1["id"]: "DISPUTED", t2["id"]: "UNREPORTED"}

    # Step 3: Group batch reserves obligation via 3rd-party netting (Bình -> An 80k, An -> Chi 80k => transfer Bình -> Chi 80k)
    group = _create_group(
        db_session, owner_id=an.id, member_ids=[binh.id, chi.id], name="Nhóm Chuyến Đi"
    )
    g_bill_ba = _create_confirmed_bill(
        client,
        an_tok,
        title="Vé xe nhóm",
        amount_vnd=80_000,
        beneficiary_ids=[binh.id],
        scope="GROUP",
        group_id=group.id,
        purchase_date="2026-12-21",
    )
    _create_confirmed_bill(
        client,
        chi_tok,
        title="Nước nhóm",
        amount_vnd=80_000,
        beneficiary_ids=[an.id],
        scope="GROUP",
        group_id=group.id,
        purchase_date="2026-12-21",
    )
    g_batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(an_tok),
            json={"scope": "GROUP", "group_id": group.id},
        ),
        201,
    )
    assert len(g_batch["transfers"]) == 1
    assert g_batch["transfers"][0]["from_user_id"] == binh.id
    assert g_batch["transfers"][0]["to_user_id"] == chi.id

    # Viewing An from Bình: net_balance is -(250k + 80k) = -330k, but group bill 80k is RESERVED so available stays -100k,
    # and Bình -> Chi transfer is NOT leaked on Bình <-> An pair detail!
    d3 = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)
        ),
        200,
    )
    assert d3["net_balance_vnd"] == -330_000
    assert d3["available_net_vnd"] == -100_000
    assert {t["id"] for t in d3["active_transfers"]} == {t1["id"], t2["id"]}
    items_by_bill = {it["bill_id"]: it for it in d3["items"]}
    assert items_by_bill[g_bill_ba["id"]]["net_remaining_vnd"] == -80_000
    assert items_by_bill[g_bill_ba["id"]]["reserved_vnd"] == 80_000


def test_pagination_two_pages_sorting_totals_and_bill_visibility_guard(
    client: TestClient, db_session: Session
) -> None:
    """Hai trang dữ liệu, sắp xếp purchase_date DESC rồi bill_id DESC, tổng tính trên toàn bộ dữ liệu, validate limit/offset và quyền xem bill."""
    an, an_tok = create_verified_user(
        db_session, email="be17.pg.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be17.pg.binh@example.com", display_name="Bình"
    )

    # 3 visible bills: 2 on 2026-12-22 (same date -> ordered by bill_id DESC), 1 on 2026-12-18 (older)
    b_old = _create_confirmed_bill(
        client,
        an_tok,
        title="Hóa đơn cũ 18/12",
        amount_vnd=100_000,
        beneficiary_ids=[binh.id],
        purchase_date="2026-12-18",
    )
    b_same_a = _create_confirmed_bill(
        client,
        an_tok,
        title="Hóa đơn 22/12 A",
        amount_vnd=150_000,
        beneficiary_ids=[binh.id],
        purchase_date="2026-12-22",
    )
    b_same_b = _create_confirmed_bill(
        client,
        binh_tok,
        title="Hóa đơn 22/12 B (ngược chiều)",
        amount_vnd=40_000,
        beneficiary_ids=[an.id],
        purchase_date="2026-12-22",
    )

    # Defensive visibility check: a TRASHED bill owned by An must never leak even if an obligation row existed
    trashed_bill = Bill(
        id=uuid7_str(),
        owner_id=an.id,
        payer_id=an.id,
        scope="DIRECT",
        title="Nháp trong thùng rác",
        purchase_date=date(2026, 12, 25),
        total_amount_vnd=999_000,
        status="TRASHED",
    )
    db_session.add(trashed_bill)
    db_session.flush()
    db_session.add(
        ObligationLedger(
            id=uuid7_str(),
            bill_id=trashed_bill.id,
            debtor_id=binh.id,
            creditor_id=an.id,
            original_amount_vnd=999_000,
            remaining_amount_vnd=999_000,
            status="OPEN",
        )
    )
    db_session.commit()

    expected_same_day = sorted(
        [b_same_a["id"], b_same_b["id"]], reverse=True
    )

    # Page 1: limit=2, offset=0 (from Bình's perspective: -100k - 150k + 40k = -210k)
    page1 = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}?limit=2&offset=0",
            headers=auth_headers(binh_tok),
        ),
        200,
    )
    assert page1["total"] == 3
    assert page1["net_balance_vnd"] == -210_000
    assert page1["available_net_vnd"] == -210_000
    assert [it["bill_id"] for it in page1["items"]] == expected_same_day

    # Page 2: limit=2, offset=2 -> remaining 1 bill, totals unchanged
    page2 = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}?limit=2&offset=2",
            headers=auth_headers(binh_tok),
        ),
        200,
    )
    assert page2["total"] == 3
    assert page2["net_balance_vnd"] == -210_000
    assert page2["available_net_vnd"] == -210_000
    assert [it["bill_id"] for it in page2["items"]] == [b_old["id"]]

    # Query param bounds: limit 1..100, offset >= 0
    for bad_qs in ("limit=0", "limit=101", "offset=-1"):
        assert_error_envelope(
            client.get(
                f"/api/v1/debts/counterparties/{an.id}?{bad_qs}",
                headers=auth_headers(binh_tok),
            ),
            422,
            "VALIDATION_ERROR",
        )
