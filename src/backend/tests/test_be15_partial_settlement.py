"""PostgreSQL integration, concurrency & ledger reconciliation tests for BE15 / BE16."""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session, sessionmaker

from app.core.ids import uuid7_str
from app.features.bills.splitter import allocate_bill_adjustments
from app.features.settlements import service as settlement_service
from app.features.settlements.schemas import QuickPairSettlementRequest
from app.models import (
    Bill,
    BillItem,
    Group,
    GroupMember,
    ItemAllocation,
    Notification,
    ObligationLedger,
    PaymentReceipt,
    SettlementBatch,
    SettlementBatchSource,
    TransferItem,
)
from scripts.restore_drill import _collect_metrics
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def _create_confirmed_direct_bill(
    client: TestClient,
    payer_token: str,
    *,
    title: str,
    amount_vnd: int,
    beneficiary_ids: list[str],
) -> dict:
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(payer_token),
            json={
                "title": title,
                "purchase_date": "2026-12-15",
                "scope": "DIRECT",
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
            },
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


def _report_and_confirm_transfer(
    client: TestClient,
    *,
    transfer: dict,
    payer_token: str,
    payee_token: str,
    note: str | None = None,
) -> dict:
    reported = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{transfer['id']}/report-paid",
            headers=auth_headers(payer_token),
            json={"expected_version": transfer["version"], "note": note},
        ),
        200,
    )
    tr_next = next(t for t in reported["transfers"] if t["id"] == transfer["id"])
    return assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{transfer['id']}/confirm-received",
            headers=auth_headers(payee_token),
            json={"expected_version": tr_next["version"]},
        ),
        200,
    )


def test_quick_pair_rejects_changed_signed_balance_before_reserving(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="guard.an@example.com", display_name="An")
    binh, binh_tok = create_verified_user(
        db_session, email="guard.binh@example.com", display_name="Bình"
    )
    _create_confirmed_direct_bill(
        client, an_tok, title="Lunch", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )
    endpoint = "/api/v1/settlements/quick-pair"
    preview = assert_ok_envelope(
        client.get(f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)), 200
    )
    assert preview["available_net_vnd"] == -250_000
    # Another transaction commits between the last GET and POST. Same magnitude,
    # opposite direction, so a check against abs(available) alone is insufficient.
    _create_confirmed_direct_bill(
        client, binh_tok, title="Dinner", amount_vnd=500_000, beneficiary_ids=[an.id]
    )
    for token, peer, expected in (
        (binh_tok, an.id, preview["available_net_vnd"]),
        (an_tok, binh.id, 250_000),
        (binh_tok, an.id, 300_000),
    ):
        for amount in (100_000, 250_000, None):
            resp = client.post(
                endpoint,
                headers=auth_headers(token, idempotency_key=uuid7_str()),
                json={
                    "counterparty_id": peer,
                    "amount_vnd": amount,
                    "expected_available_net_vnd": expected,
                },
            )
            assert_error_envelope(resp, 409, "PAIR_BALANCE_CHANGED")
    assert db_session.scalar(select(SettlementBatch.id)) is None
    assert db_session.scalar(select(TransferItem.id)) is None
    assert all(ob.reserved_amount_vnd == 0 for ob in db_session.scalars(select(ObligationLedger)))

    # After explicit review the creditor can collect. Retries return the original
    # transfer even though that transfer has already reduced the available sum.
    headers = auth_headers(binh_tok, idempotency_key=uuid7_str())
    payload = {
        "counterparty_id": an.id,
        "amount_vnd": 100_000,
        "expected_available_net_vnd": 250_000,
    }
    batch = assert_ok_envelope(client.post(endpoint, headers=headers, json=payload), 201)
    assert batch["transfers"][0]["from_user_id"] == an.id
    assert batch["transfers"][0]["to_user_id"] == binh.id
    replay = assert_ok_envelope(client.post(endpoint, headers=headers, json=payload), 201)
    assert replay["id"] == batch["id"]
    assert_error_envelope(
        client.post(
            endpoint, headers=headers, json={**payload, "expected_available_net_vnd": -250_000}
        ),
        409,
        "IDEMPOTENCY_PAYLOAD_MISMATCH",
    )


def test_quick_pair_partial_then_confirm_keeps_remaining_open_and_bill_in_progress(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.an1@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.binh1@example.com", display_name="Bình"
    )
    # Bình owes An 250k
    bill = _create_confirmed_direct_bill(
        client,
        an_tok,
        title="Ăn trưa 250k",
        amount_vnd=250_000,
        beneficiary_ids=[binh.id],
    )

    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok, idempotency_key="be15-qp-1"),
            json={
                "counterparty_id": an.id,
                "amount_vnd": 100_000,
                "note": "Trả trước 100k",
            },
        ),
        201,
    )
    assert batch["scope"] == "PAIR"
    assert batch["status"] == "ISSUED"
    assert len(batch["transfers"]) == 1
    tr = batch["transfers"][0]
    assert tr["from_user_id"] == binh.id
    assert tr["to_user_id"] == an.id
    assert tr["amount_vnd"] == 100_000
    assert tr["report_note"] == "Trả trước 100k"

    # Before confirm: bill is IN_PROGRESS, balance still 250k
    bill_during = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)), 200
    )
    assert bill_during["payment_status"] == "IN_PROGRESS"

    completed = _report_and_confirm_transfer(
        client, transfer=tr, payer_token=binh_tok, payee_token=an_tok
    )
    assert completed["status"] == "COMPLETED"

    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.original_amount_vnd == 250_000
    assert ob.paid_settled_vnd == 100_000
    assert ob.remaining_amount_vnd == 150_000
    assert ob.reserved_amount_vnd == 0
    assert ob.status == "OPEN"

    # Bill stays IN_PROGRESS; counterparties & summary show 150k remaining
    bill_after = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)), 200
    )
    assert bill_after["payment_status"] == "IN_PROGRESS"

    cp = assert_ok_envelope(
        client.get("/api/v1/debts/counterparties", headers=auth_headers(an_tok)), 200
    )["items"]
    assert len(cp) == 1
    assert cp[0]["net_balance_vnd"] == 150_000
    assert cp[0]["open_bill_count"] == 1
    assert cp[0]["active_transfer_id"] is None


def test_quick_pair_second_installment_null_settles_remaining_to_paid(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.an2@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.binh2@example.com", display_name="Bình"
    )
    bill = _create_confirmed_direct_bill(
        client,
        an_tok,
        title="Lẩu 250k",
        amount_vnd=250_000,
        beneficiary_ids=[binh.id],
    )

    # Installment 1: 100k
    b1 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    _report_and_confirm_transfer(
        client, transfer=b1["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    # Installment 2: null -> full remaining 150k
    b2 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": None},
        ),
        201,
    )
    assert b2["transfers"][0]["amount_vnd"] == 150_000
    _report_and_confirm_transfer(
        client, transfer=b2["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.paid_settled_vnd == 250_000
    assert ob.remaining_amount_vnd == 0
    assert ob.reserved_amount_vnd == 0
    assert ob.status == "SETTLED"

    bill_paid = assert_ok_envelope(
        client.get(f"/api/v1/bills/{bill['id']}", headers=auth_headers(an_tok)), 200
    )
    assert bill_paid["payment_status"] == "PAID"


def test_quick_pair_fifo_across_three_bills(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.fifo.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.fifo.binh@example.com", display_name="Bình"
    )
    bill1 = _create_confirmed_direct_bill(
        client, an_tok, title="B1 80k", amount_vnd=80_000, beneficiary_ids=[binh.id]
    )
    bill2 = _create_confirmed_direct_bill(
        client, an_tok, title="B2 100k", amount_vnd=100_000, beneficiary_ids=[binh.id]
    )
    bill3 = _create_confirmed_direct_bill(
        client, an_tok, title="B3 70k", amount_vnd=70_000, beneficiary_ids=[binh.id]
    )

    # Partial 120k -> FIFO takes 80k from bill1 + 40k from bill2 + 0 from bill3
    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 120_000},
        ),
        201,
    )
    _report_and_confirm_transfer(
        client, transfer=batch["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    db_session.expire_all()
    ob1 = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill1["id"])
    )
    ob2 = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill2["id"])
    )
    ob3 = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill3["id"])
    )
    assert ob1 is not None and ob1.status == "SETTLED" and ob1.remaining_amount_vnd == 0
    assert ob2 is not None and ob2.status == "OPEN" and ob2.remaining_amount_vnd == 60_000
    assert ob3 is not None and ob3.status == "OPEN" and ob3.remaining_amount_vnd == 70_000


def test_quick_pair_with_mutual_reverse_debts_partial_then_full_netting(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.mut.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.mut.binh@example.com", display_name="Bình"
    )
    # Bình owes An 250k; An owes Bình 50k -> Net = Bình owes An 200k
    _create_confirmed_direct_bill(
        client, an_tok, title="An ứng 250k", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )
    _create_confirmed_direct_bill(
        client, binh_tok, title="Bình ứng 50k", amount_vnd=50_000, beneficiary_ids=[an.id]
    )

    # Exceeding net 200k (even though gross is 250k) must be rejected 422!
    over_net = client.post(
        "/api/v1/settlements/quick-pair",
        headers=auth_headers(binh_tok),
        json={"counterparty_id": an.id, "amount_vnd": 210_000},
    )
    assert_error_envelope(over_net, 422, "VALIDATION_ERROR")

    # Partial 80k -> confirmed -> remaining net is 120k
    b1 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 80_000},
        ),
        201,
    )
    _report_and_confirm_transfer(
        client, transfer=b1["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    # Full settlement of remaining 120k cross-nets the 50k counter-debt
    b2 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": None},
        ),
        201,
    )
    assert b2["transfers"][0]["amount_vnd"] == 120_000
    _report_and_confirm_transfer(
        client, transfer=b2["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    db_session.expire_all()
    all_obs = db_session.scalars(select(ObligationLedger)).all()
    assert all(ob.status == "SETTLED" and ob.remaining_amount_vnd == 0 for ob in all_obs)


def test_quick_pair_overlapping_unconfirmed_partial_batches_within_limit(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.ov.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.ov.binh@example.com", display_name="Bình"
    )
    bill = _create_confirmed_direct_bill(
        client, an_tok, title="HĐ 250k", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )

    b1 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    b2 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 60_000},
        ),
        201,
    )

    # Only 90k unreserved left -> trying 100k must fail 422
    b3_over = client.post(
        "/api/v1/settlements/quick-pair",
        headers=auth_headers(binh_tok),
        json={"counterparty_id": an.id, "amount_vnd": 100_000},
    )
    assert_error_envelope(b3_over, 422, "VALIDATION_ERROR")

    _report_and_confirm_transfer(
        client, transfer=b1["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )
    _report_and_confirm_transfer(
        client, transfer=b2["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.paid_settled_vnd == 160_000
    assert ob.remaining_amount_vnd == 90_000
    assert ob.reserved_amount_vnd == 0
    assert ob.status == "OPEN"


def test_quick_pair_validation_errors_and_fully_reserved_409(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.val.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.val.binh@example.com", display_name="Bình"
    )

    # Self settlement -> 422
    assert_error_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(an_tok),
            json={"counterparty_id": an.id, "amount_vnd": 10_000},
        ),
        422,
        "VALIDATION_ERROR",
    )
    # Nonexistent peer -> 404
    assert_error_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(an_tok),
            json={"counterparty_id": "01930000-0000-7000-8000-ffffffffffff"},
        ),
        404,
        "NOT_FOUND",
    )
    # Zero / negative amount -> 422
    for bad_amt in (0, -5_000):
        assert_error_envelope(
            client.post(
                "/api/v1/settlements/quick-pair",
                headers=auth_headers(an_tok),
                json={"counterparty_id": binh.id, "amount_vnd": bad_amt},
            ),
            422,
            "VALIDATION_ERROR",
        )
    # No open debt -> 422
    assert_error_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(an_tok),
            json={"counterparty_id": binh.id},
        ),
        422,
        "VALIDATION_ERROR",
    )

    # Create 100k debt, reserve full 100k -> second null call gets 409 SOURCE_ALREADY_RESERVED
    _create_confirmed_direct_bill(
        client, an_tok, title="HĐ 100k", amount_vnd=100_000, beneficiary_ids=[binh.id]
    )
    assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    assert_error_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id},
        ),
        409,
        "SOURCE_ALREADY_RESERVED",
    )


def test_quick_pair_creditor_initiates_notifies_debtor_and_idempotency_replay(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.cred.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="be15.cred.binh@example.com", display_name="Bình"
    )
    _create_confirmed_direct_bill(
        client, an_tok, title="Thu nhanh", amount_vnd=200_000, beneficiary_ids=[binh.id]
    )

    r1 = client.post(
        "/api/v1/settlements/quick-pair",
        headers=auth_headers(an_tok, idempotency_key="be15-cred-idem-1"),
        json={"counterparty_id": binh.id, "amount_vnd": 80_000, "note": "Thu đợt 1"},
    )
    b1 = assert_ok_envelope(r1, 201)
    tr = b1["transfers"][0]
    assert tr["from_user_id"] == binh.id
    assert tr["to_user_id"] == an.id

    # Idempotent replay
    r2 = client.post(
        "/api/v1/settlements/quick-pair",
        headers=auth_headers(an_tok, idempotency_key="be15-cred-idem-1"),
        json={"counterparty_id": binh.id, "amount_vnd": 80_000, "note": "Thu đợt 1"},
    )
    assert r2.status_code == 201
    assert r2.headers.get("X-Idempotent-Replayed") == "true"
    assert assert_ok_envelope(r2, 201)["id"] == b1["id"]

    notif = db_session.scalar(
        select(Notification).where(
            Notification.user_id == binh.id,
            Notification.event_type == "SETTLEMENT_TRANSFER_ISSUED",
            Notification.resource_id == tr["id"],
        )
    )
    assert notif is not None


def test_cancel_bill_2a_2b_2c_priority_under_partial_settlement(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.cxl.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.cxl.binh@example.com", display_name="Bình"
    )
    bill = _create_confirmed_direct_bill(
        client, an_tok, title="HĐ test hủy", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )

    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    tr = batch["transfers"][0]

    # 2a: UNREPORTED partial batch -> BILL_LOCKED_IN_SETTLEMENT
    r_2a = client.post(
        f"/api/v1/bills/{bill['id']}/cancel",
        headers=auth_headers(an_tok),
        json={"expected_version": bill["version"], "reason": "Hủy khi đang 2a"},
    )
    assert_error_envelope(r_2a, 409, "BILL_LOCKED_IN_SETTLEMENT")

    # 2b: PENDING_CONFIRMATION partial transfer -> BILL_HAS_PENDING_TRANSFER
    rep = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": tr["version"]},
        ),
        200,
    )
    tr_rep = rep["transfers"][0]
    r_2b = client.post(
        f"/api/v1/bills/{bill['id']}/cancel",
        headers=auth_headers(an_tok),
        json={"expected_version": bill["version"], "reason": "Hủy khi đang 2b"},
    )
    assert_error_envelope(r_2b, 409, "BILL_HAS_PENDING_TRANSFER")

    # 2c: CONFIRMED partial receipt (even though 150k is still OPEN!) -> BILL_HAS_CONFIRMED_RECEIPT
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/confirm-received",
            headers=auth_headers(an_tok),
            json={"expected_version": tr_rep["version"]},
        ),
        200,
    )
    r_2c = client.post(
        f"/api/v1/bills/{bill['id']}/cancel",
        headers=auth_headers(an_tok),
        json={"expected_version": bill["version"], "reason": "Hủy sau khi đã thu 100k"},
    )
    assert_error_envelope(r_2c, 409, "BILL_HAS_CONFIRMED_RECEIPT")


def test_legacy_full_settlement_respects_active_partial_reservation(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.leg.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.leg.binh@example.com", display_name="Bình"
    )
    bill = _create_confirmed_direct_bill(
        client, an_tok, title="HĐ 250k", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )

    # Partial 100k active
    assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )

    # Legacy POST /settlements PAIR only reserves remaining 150k
    legacy_batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(an_tok),
            json={"scope": "PAIR", "counterparty_id": binh.id},
        ),
        201,
    )
    assert legacy_batch["transfers"][0]["amount_vnd"] == 150_000

    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.reserved_amount_vnd == 250_000
    assert ob.status == "RESERVED"
    sources = db_session.scalars(
        select(SettlementBatchSource).where(
            SettlementBatchSource.obligation_id == ob.id,
            SettlementBatchSource.source_status == "ACTIVE",
        )
    ).all()
    assert len(sources) == 2
    assert all(s.is_partial is True for s in sources)


@pytest.mark.parametrize("expected_net", [None, -250_000])
def test_concurrent_quick_pair_partial_never_over_reserves(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
    expected_net: int | None,
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.race1.an@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="be15.race1.binh@example.com", display_name="Bình"
    )
    bill = _create_confirmed_direct_bill(
        client, an_tok, title="Race 250k", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )

    # With a reviewed balance only the first reservation may use that snapshot.
    an_id, binh_id = an.id, binh.id
    def _issue_100k() -> int:
        with pg_session_factory() as s:
            try:
                settlement_service.issue_quick_pair_settlement(
                    s,
                    current_user_id=binh_id,
                    body=QuickPairSettlementRequest(
                        counterparty_id=an_id,
                        amount_vnd=100_000,
                        expected_available_net_vnd=expected_net,
                    ),
                )
                s.commit()
                return 201
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return getattr(exc, "status_code", 500)

    with ThreadPoolExecutor(max_workers=4) as pool:
        codes = list(pool.map(lambda _: _issue_100k(), range(4)))

    assert sorted(codes) == (
        [201, 201, 422, 422] if expected_net is None else [201, 409, 409, 409]
    )
    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.reserved_amount_vnd == (200_000 if expected_net is None else 100_000)
    assert ob.remaining_amount_vnd == 250_000
    assert ob.status == "OPEN"


def test_concurrent_confirm_received_on_partial_transfers_no_double_deduction(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.race2.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.race2.binh@example.com", display_name="Bình"
    )
    bill = _create_confirmed_direct_bill(
        client, an_tok, title="Race Confirm 250k", amount_vnd=250_000, beneficiary_ids=[binh.id]
    )

    b1 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    b2 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 60_000},
        ),
        201,
    )
    t1 = b1["transfers"][0]
    t2 = b2["transfers"][0]

    for t in (t1, t2):
        assert_ok_envelope(
            client.post(
                f"/api/v1/transfers/{t['id']}/report-paid",
                headers=auth_headers(binh_tok),
                json={"expected_version": t["version"]},
            ),
            200,
        )

    db_session.expire_all()
    tr1_db = db_session.get(TransferItem, t1["id"])
    tr2_db = db_session.get(TransferItem, t2["id"])
    assert tr1_db is not None and tr2_db is not None

    # 3 concurrent confirms: t1 twice (race!) + t2 once -> t1 succeeds once (1 gets 409), t2 succeeds once
    tasks = [
        (tr1_db.id, tr1_db.version),
        (tr1_db.id, tr1_db.version),
        (tr2_db.id, tr2_db.version),
    ]

    def _confirm_task(args: tuple[str, int]) -> int:
        tid, ver = args
        with pg_session_factory() as s:
            try:
                settlement_service.confirm_received(
                    s,
                    transfer_id=tid,
                    current_user_id=an.id,
                    expected_version=ver,
                )
                s.commit()
                return 200
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return getattr(exc, "status_code", 500)

    with ThreadPoolExecutor(max_workers=3) as pool:
        outcomes = list(pool.map(_confirm_task, tasks))

    assert sorted(outcomes) == [200, 200, 409]
    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.paid_settled_vnd == 160_000
    assert ob.remaining_amount_vnd == 90_000
    assert ob.reserved_amount_vnd == 0
    assert ob.status == "OPEN"
    assert db_session.query(PaymentReceipt).count() == 2


def test_quick_pair_exact_net_amount_vnd_runs_full_settlement_plan(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.exact.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.exact.binh@example.com", display_name="Bình"
    )
    # Bình owes An 200k, An owes Bình 50k -> net = 150k
    _create_confirmed_direct_bill(
        client, an_tok, title="An ứng 200k", amount_vnd=200_000, beneficiary_ids=[binh.id]
    )
    _create_confirmed_direct_bill(
        client, binh_tok, title="Bình ứng 50k", amount_vnd=50_000, beneficiary_ids=[an.id]
    )

    # Passing amount_vnd == 150_000 (exact net) must cross-net 50k and settle both bills
    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 150_000},
        ),
        201,
    )
    assert batch["transfers"][0]["amount_vnd"] == 150_000
    _report_and_confirm_transfer(
        client, transfer=batch["transfers"][0], payer_token=binh_tok, payee_token=an_tok
    )

    db_session.expire_all()
    all_obs = db_session.scalars(select(ObligationLedger)).all()
    assert len(all_obs) == 2
    assert all(ob.status == "SETTLED" and ob.remaining_amount_vnd == 0 for ob in all_obs)


def test_quick_pair_direction_auto_detected_when_caller_is_net_debtor(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="be15.dir.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be15.dir.binh@example.com", display_name="Bình"
    )
    # An owes Bình 150k
    _create_confirmed_direct_bill(
        client, binh_tok, title="Bình ứng 150k", amount_vnd=150_000, beneficiary_ids=[an.id]
    )

    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(an_tok),
            json={"counterparty_id": binh.id, "amount_vnd": 60_000},
        ),
        201,
    )
    tr = batch["transfers"][0]
    assert tr["from_user_id"] == an.id
    assert tr["to_user_id"] == binh.id
    assert tr["amount_vnd"] == 60_000
    _report_and_confirm_transfer(
        client, transfer=tr, payer_token=an_tok, payee_token=binh_tok
    )

    cp = assert_ok_envelope(
        client.get("/api/v1/debts/counterparties", headers=auth_headers(an_tok)), 200
    )["items"]
    assert cp[0]["net_balance_vnd"] == -90_000
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )


# ---------------------------------------------------------------------------
# BE16: Step-by-step Ledger <-> BE17 <-> Home <-> DebtsSummary <-> MonthlyStats
# reconciliation across FIFO, reverse debts, multi-batch, competing sources,
# bill cancellation, and concurrent confirmations
# ---------------------------------------------------------------------------


def _create_group_for_be16(
    db: Session, *, owner_id: str, member_ids: list[str], name: str = "Nhóm BE16"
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


def _assert_pair_reconciled_with_ledger(
    client: TestClient,
    db_session: Session,
    *,
    user_a_id: str,
    user_a_token: str,
    user_b_id: str,
    user_b_token: str,
    month: str = "2026-12",
) -> None:
    """Verify exact consistency between DB obligation_ledger, BE17, Home, DebtsSummary, and MonthlyStats."""
    db_session.expire_all()

    all_obs = list(db_session.scalars(select(ObligationLedger)).all())
    for ob in all_obs:
        assert (
            ob.original_amount_vnd - ob.paid_settled_vnd - ob.netted_settled_vnd
            == ob.remaining_amount_vnd
        )
        assert 0 <= ob.reserved_amount_vnd <= ob.remaining_amount_vnd
        active_locked = sum(
            s.reserved_amount_vnd + s.netted_amount_vnd
            for s in db_session.scalars(
                select(SettlementBatchSource).where(
                    SettlementBatchSource.obligation_id == ob.id,
                    SettlementBatchSource.source_status == "ACTIVE",
                )
            ).all()
        )
        if ob.status != "VOIDED":
            assert ob.reserved_amount_vnd == active_locked
            if ob.remaining_amount_vnd == 0:
                assert ob.status == "SETTLED"
            elif ob.reserved_amount_vnd == ob.remaining_amount_vnd:
                assert ob.status == "RESERVED"
            else:
                assert ob.status == "OPEN"

    pair_obs = [
        ob
        for ob in all_obs
        if {ob.debtor_id, ob.creditor_id} == {user_a_id, user_b_id}
        and ob.status in ("OPEN", "RESERVED", "SETTLED")
    ]
    expected_net_for_a = sum(
        (
            ob.remaining_amount_vnd
            if ob.creditor_id == user_a_id
            else -ob.remaining_amount_vnd
        )
        for ob in pair_obs
        if ob.status in ("OPEN", "RESERVED")
    )
    expected_avail_for_a = sum(
        (
            (ob.remaining_amount_vnd - ob.reserved_amount_vnd)
            if ob.creditor_id == user_a_id
            else -(ob.remaining_amount_vnd - ob.reserved_amount_vnd)
        )
        for ob in pair_obs
        if ob.status == "OPEN" and ob.remaining_amount_vnd > ob.reserved_amount_vnd
    )
    shared_bill_ids = {ob.bill_id for ob in pair_obs}
    open_bill_ids = {
        ob.bill_id for ob in pair_obs if ob.status in ("OPEN", "RESERVED")
    }
    open_transfers = list(
        db_session.scalars(
            select(TransferItem)
            .join(SettlementBatch, SettlementBatch.id == TransferItem.batch_id)
            .where(
                SettlementBatch.status == "ISSUED",
                TransferItem.status.in_(
                    ["UNREPORTED", "PENDING_CONFIRMATION", "DISPUTED"]
                ),
                (
                    (TransferItem.payer_id == user_a_id)
                    & (TransferItem.payee_id == user_b_id)
                )
                | (
                    (TransferItem.payer_id == user_b_id)
                    & (TransferItem.payee_id == user_a_id)
                ),
            )
            .order_by(TransferItem.id.desc())
        ).all()
    )

    for _me_id, me_tok, peer_id, exp_net, exp_avail in (
        (user_a_id, user_a_token, user_b_id, expected_net_for_a, expected_avail_for_a),
        (
            user_b_id,
            user_b_token,
            user_a_id,
            -expected_net_for_a,
            -expected_avail_for_a,
        ),
    ):
        home_list = assert_ok_envelope(
            client.get("/api/v1/debts/counterparties", headers=auth_headers(me_tok)),
            200,
        )["items"]
        home_peer = next((x for x in home_list if x["user_id"] == peer_id), None)

        if not shared_bill_ids and not open_transfers:
            assert home_peer is None
            assert_error_envelope(
                client.get(
                    f"/api/v1/debts/counterparties/{peer_id}",
                    headers=auth_headers(me_tok),
                ),
                404,
                "NOT_FOUND",
            )
        else:
            assert home_peer is not None
            assert home_peer["net_balance_vnd"] == exp_net
            assert home_peer["shared_bill_count"] == len(shared_bill_ids)
            assert home_peer["open_bill_count"] == len(open_bill_ids)
            assert home_peer["active_transfer_id"] == (
                open_transfers[0].id if open_transfers else None
            )

            be17 = assert_ok_envelope(
                client.get(
                    f"/api/v1/debts/counterparties/{peer_id}?limit=100&offset=0",
                    headers=auth_headers(me_tok),
                ),
                200,
            )
            assert be17["user_id"] == peer_id
            assert be17["net_balance_vnd"] == exp_net
            assert be17["available_net_vnd"] == exp_avail
            assert be17["total"] == len(shared_bill_ids)
            assert be17["open_bill_count"] == len(open_bill_ids)
            assert [t["id"] for t in be17["active_transfers"]] == [
                t.id for t in open_transfers
            ]
            assert sum(it["net_remaining_vnd"] for it in be17["items"]) == exp_net
            assert sum(it["available_net_vnd"] for it in be17["items"]) == exp_avail

        pair_sum = assert_ok_envelope(
            client.get(
                f"/api/v1/debts/summary?scope=PAIR&counterparty_id={peer_id}",
                headers=auth_headers(me_tok),
            ),
            200,
        )
        assert pair_sum["my_to_receive_vnd"] - pair_sum["my_to_pay_vnd"] == exp_net

    year_num, month_num = int(month[:4]), int(month[5:7])
    confirmed_bills = [
        b
        for b in db_session.scalars(
            select(Bill).where(Bill.status == "CONFIRMED")
        ).all()
        if b.purchase_date.year == year_num and b.purchase_date.month == month_num
    ]
    for uid, tok in ((user_a_id, user_a_token), (user_b_id, user_b_token)):
        expected_adv = sum(
            b.total_amount_vnd for b in confirmed_bills if b.payer_id == uid
        )
        expected_spent = 0
        for b in confirmed_bills:
            alloc_rows = db_session.execute(
                select(ItemAllocation.beneficiary_id, ItemAllocation.share_amount_vnd)
                .join(BillItem, BillItem.id == ItemAllocation.bill_item_id)
                .where(BillItem.bill_id == b.id)
            ).all()
            raw_map: dict[str, int] = {}
            for bid_uid, share_vnd in alloc_rows:
                raw_map[bid_uid] = raw_map.get(bid_uid, 0) + share_vnd
            if uid not in raw_map:
                continue
            if b.discount_vnd > 0 or b.extra_fee_vnd > 0:
                adj_map = allocate_bill_adjustments(
                    raw_map,
                    discount_vnd=b.discount_vnd,
                    extra_fee_vnd=b.extra_fee_vnd,
                )
                expected_spent += adj_map.get(uid, 0)
            else:
                expected_spent += raw_map.get(uid, 0)

        stats = assert_ok_envelope(
            client.get(
                f"/api/v1/stats/monthly?month={month}", headers=auth_headers(tok)
            ),
            200,
        )
        assert stats["total_advanced_vnd"] == expected_adv
        assert stats["total_spent_vnd"] == expected_spent
        assert sum(c["spent_vnd"] for c in stats["by_category"]) == expected_spent


def test_be16_fifo_reverse_debts_and_multi_installments_reconcile_every_step(
    client: TestClient, db_session: Session
) -> None:
    """BE16 đối soát từng bước: FIFO nhiều hóa đơn, nợ ngược hai chiều và nhiều đợt trả chờ/tranh chấp."""
    an, an_tok = create_verified_user(
        db_session, email="be16.rec1.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be16.rec1.binh@example.com", display_name="Bình"
    )

    # 1. FIFO: Bình owes An across 3 bills (80k + 100k + 70k = 250k)
    b1 = _create_confirmed_direct_bill(
        client, an_tok, title="FIFO 1", amount_vnd=80_000, beneficiary_ids=[binh.id]
    )
    b2 = _create_confirmed_direct_bill(
        client, an_tok, title="FIFO 2", amount_vnd=100_000, beneficiary_ids=[binh.id]
    )
    b3 = _create_confirmed_direct_bill(
        client, an_tok, title="FIFO 3", amount_vnd=70_000, beneficiary_ids=[binh.id]
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # 2. Issue Batch 1 (100k: reserves 80k on b1 + 20k on b2) + Batch 2 (50k: reserves 50k on b2)
    batch1 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 100_000},
        ),
        201,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    batch2 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 50_000},
        ),
        201,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # Per-bill reservation check via BE17: b1=80k, b2=70k, b3=0, available=-100k
    be17_mid = assert_ok_envelope(
        client.get(
            f"/api/v1/debts/counterparties/{an.id}", headers=auth_headers(binh_tok)
        ),
        200,
    )
    by_bill = {it["bill_id"]: it for it in be17_mid["items"]}
    assert by_bill[b1["id"]]["reserved_vnd"] == 80_000
    assert by_bill[b2["id"]]["reserved_vnd"] == 70_000
    assert by_bill[b3["id"]]["reserved_vnd"] == 0
    assert be17_mid["available_net_vnd"] == -100_000

    # 3. Report -> Dispute -> Re-report -> Confirm Batch 1
    t1 = batch1["transfers"][0]
    t1_rep = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t1['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": t1["version"]},
        ),
        200,
    )["transfers"][0]
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    t1_disp = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t1['id']}/dispute",
            headers=auth_headers(an_tok),
            json={"expected_version": t1_rep["version"], "reason": "Kiểm tra lại"},
        ),
        200,
    )["transfers"][0]
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t1['id']}/confirm-received",
            headers=auth_headers(an_tok),
            json={"expected_version": t1_disp["version"]},
        ),
        200,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # 4. Add reverse debt (An owes Bình 40k) while Batch 2 (50k) is still open -> net = -(150k - 40k) = -110k, available = -(100k - 40k) = -60k
    _create_confirmed_direct_bill(
        client,
        binh_tok,
        title="Nợ ngược Bình ứng",
        amount_vnd=40_000,
        beneficiary_ids=[an.id],
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # Confirm Batch 2 (50k) -> remaining net = -60k (b2 has 30k + b3 has 70k - 40k reverse = 60k)
    _report_and_confirm_transfer(
        client,
        transfer=batch2["transfers"][0],
        payer_token=binh_tok,
        payee_token=an_tok,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # Full settlement (amount_vnd=None) cross-nets the 40k reverse debt and issues 60k transfer
    batch3 = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": None},
        ),
        201,
    )
    assert batch3["transfers"][0]["amount_vnd"] == 60_000
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    _report_and_confirm_transfer(
        client,
        transfer=batch3["transfers"][0],
        payer_token=binh_tok,
        payee_token=an_tok,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )


def test_be16_competing_pair_and_group_sources_bill_cancel_and_concurrent_confirm_reconciliation(
    client: TestClient,
    db_session: Session,
    pg_engine: Engine,
    pg_session_factory: sessionmaker[Session],
) -> None:
    """BE16 đối soát trùng nguồn PAIR/GROUP, hủy hóa đơn (giảm đúng thống kê tháng & sổ nợ), và xác nhận đồng thời."""
    an, an_tok = create_verified_user(
        db_session, email="be16.rec2.an@example.com", display_name="An"
    )
    binh, binh_tok = create_verified_user(
        db_session, email="be16.rec2.binh@example.com", display_name="Bình"
    )
    chi, chi_tok = create_verified_user(
        db_session, email="be16.rec2.chi@example.com", display_name="Chi"
    )
    grp = _create_group_for_be16(
        db_session, owner_id=an.id, member_ids=[binh.id, chi.id]
    )

    # 1. Bill cancellation reconciliation: create 2 bills, cancel untouched bill_to_cancel -> stats, BE17, Home drop immediately
    bill_to_cancel = _create_confirmed_direct_bill(
        client,
        an_tok,
        title="HĐ sẽ hủy",
        amount_vnd=90_000,
        beneficiary_ids=[an.id, binh.id],
    )
    group_draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "Ăn nhóm 300k",
                "purchase_date": "2026-12-18",
                "scope": "GROUP",
                "group_id": grp.id,
                "items": [
                    {
                        "name": "Combo nhóm",
                        "unit": "set",
                        "unit_price_vnd": 300_000,
                        "quantity": "1",
                        "category_code": "FOOD_DRINK",
                        "beneficiary_ids": [an.id, binh.id, chi.id],
                    }
                ],
            },
        ),
        201,
    )
    group_bill = assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{group_draft['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": group_draft["version"]},
        ),
        200,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # Cancel bill_to_cancel -> obligation becomes VOIDED, An's monthly spent drops from 145k to 100k, Bình's from 145k to 100k
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{bill_to_cancel['id']}/cancel",
            headers=auth_headers(an_tok),
            json={"expected_version": bill_to_cancel["version"], "reason": "Hủy đối soát"},
        ),
        200,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # 2. Competing PAIR + GROUP reservation on the same 100k group obligation (Bình -> An):
    #    - Quick-pair reserves 40k of Bình -> An 100k
    qp_batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id, "amount_vnd": 40_000},
        ),
        201,
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    #    - Group settlement now reserves ONLY the remaining 60k of Bình -> An (plus 100k Chi -> An)
    grp_batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(an_tok),
            json={"scope": "GROUP", "group_id": grp.id},
        ),
        201,
    )
    grp_tr_by_payer = {t["from_user_id"]: t for t in grp_batch["transfers"]}
    assert grp_tr_by_payer[binh.id]["amount_vnd"] == 60_000
    assert grp_tr_by_payer[chi.id]["amount_vnd"] == 100_000

    #    - All 100k of Bình -> An is now reserved (40k PAIR + 60k GROUP); another quick-pair must return 409 SOURCE_ALREADY_RESERVED
    assert_error_envelope(
        client.post(
            "/api/v1/settlements/quick-pair",
            headers=auth_headers(binh_tok),
            json={"counterparty_id": an.id},
        ),
        409,
        "SOURCE_ALREADY_RESERVED",
    )
    #    - Cancelling group_bill while locked in settlement fails with 409 BILL_LOCKED_IN_SETTLEMENT
    assert_error_envelope(
        client.post(
            f"/api/v1/bills/{group_bill['id']}/cancel",
            headers=auth_headers(an_tok),
            json={"expected_version": group_bill["version"], "reason": "Đang giữ chỗ"},
        ),
        409,
        "BILL_LOCKED_IN_SETTLEMENT",
    )
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # 3. Report paid on all 3 transfers (qp 40k, grp Bình 60k, grp Chi 100k); wrong account (Bình) cannot confirm-received (403)
    qp_tr = qp_batch["transfers"][0]
    qp_rep = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{qp_tr['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": qp_tr["version"]},
        ),
        200,
    )["transfers"][0]
    assert_error_envelope(
        client.post(
            f"/api/v1/transfers/{qp_tr['id']}/confirm-received",
            headers=auth_headers(binh_tok),
            json={"expected_version": qp_rep["version"]},
        ),
        403,
        "FORBIDDEN",
    )

    grp_binh_tr = grp_tr_by_payer[binh.id]
    grp_binh_rep = next(
        t
        for t in assert_ok_envelope(
            client.post(
                f"/api/v1/transfers/{grp_binh_tr['id']}/report-paid",
                headers=auth_headers(binh_tok),
                json={"expected_version": grp_binh_tr["version"]},
            ),
            200,
        )["transfers"]
        if t["id"] == grp_binh_tr["id"]
    )
    grp_chi_tr = grp_tr_by_payer[chi.id]
    grp_chi_rep = next(
        t
        for t in assert_ok_envelope(
            client.post(
                f"/api/v1/transfers/{grp_chi_tr['id']}/report-paid",
                headers=auth_headers(chi_tok),
                json={"expected_version": grp_chi_tr["version"]},
            ),
            200,
        )["transfers"]
        if t["id"] == grp_chi_tr["id"]
    )

    # 4. Concurrent confirm-received across two sessions on qp_rep + concurrent confirm on grp_binh_rep -> single deduction!
    confirm_jobs = [
        (qp_rep["id"], qp_rep["version"]),
        (qp_rep["id"], qp_rep["version"]),
        (grp_binh_rep["id"], grp_binh_rep["version"]),
        (grp_chi_rep["id"], grp_chi_rep["version"]),
    ]

    def _run_confirm(job: tuple[str, int]) -> int:
        tid, ver = job
        with pg_session_factory() as s:
            try:
                settlement_service.confirm_received(
                    s,
                    transfer_id=tid,
                    current_user_id=an.id,
                    expected_version=ver,
                )
                s.commit()
                return 200
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return getattr(exc, "status_code", 500)

    with ThreadPoolExecutor(max_workers=4) as pool:
        codes = list(pool.map(_run_confirm, confirm_jobs))

    assert sorted(codes) == [200, 200, 200, 409]
    _assert_pair_reconciled_with_ledger(
        client,
        db_session,
        user_a_id=an.id,
        user_a_token=an_tok,
        user_b_id=binh.id,
        user_b_token=binh_tok,
    )

    # Verify global restore_drill metrics have 0 violations across all tables
    metrics = _collect_metrics(pg_engine.url.render_as_string(hide_password=False))
    assert metrics["ledger_invariant_violations"] == 0
    assert metrics["reservation_mismatch_violations"] == 0
    assert metrics["bill_adjustment_violations"] == 0

