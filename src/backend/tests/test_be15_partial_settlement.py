"""PostgreSQL integration & concurrency tests for BE15: POST /settlements/quick-pair & partial settlement."""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.features.settlements import service as settlement_service
from app.features.settlements.schemas import QuickPairSettlementRequest
from app.models import (
    Notification,
    ObligationLedger,
    PaymentReceipt,
    SettlementBatchSource,
    TransferItem,
)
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


def test_concurrent_quick_pair_partial_never_over_reserves(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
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

    # 4 threads each trying to reserve 100k out of 250k -> exactly 2 succeed (200k), 2 get 422
    def _issue_100k() -> int:
        with pg_session_factory() as s:
            try:
                settlement_service.issue_quick_pair_settlement(
                    s,
                    current_user_id=binh.id,
                    body=QuickPairSettlementRequest(
                        counterparty_id=an.id, amount_vnd=100_000
                    ),
                )
                s.commit()
                return 201
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return getattr(exc, "status_code", 500)

    with ThreadPoolExecutor(max_workers=4) as pool:
        codes = list(pool.map(lambda _: _issue_100k(), range(4)))

    assert sorted(codes) == [201, 201, 422, 422]
    db_session.expire_all()
    ob = db_session.scalar(
        select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])
    )
    assert ob is not None
    assert ob.reserved_amount_vnd == 200_000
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

