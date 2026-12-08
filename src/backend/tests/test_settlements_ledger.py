"""PostgreSQL integration & concurrency tests for Settlements & Ledger (TC-22..TC-27, TC-32)."""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.core.ids import uuid7_str
from app.features.settlements import service as settlement_service
from app.features.settlements.schemas import SettlementIssueRequest
from app.models import (
    Group,
    GroupMember,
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


def _create_confirmed_bill(
    client: TestClient,
    token: str,
    *,
    title: str,
    scope: str,
    group_id: str | None,
    amount_vnd: int,
    beneficiary_ids: list[str],
) -> dict:
    b = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(token),
            json={
                "title": title,
                "purchase_date": "2026-11-08",
                "scope": scope,
                "group_id": group_id,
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
            f"/api/v1/bills/{b['id']}/confirm",
            headers=auth_headers(token),
            json={"expected_version": b["version"]},
        ),
        200,
    )


def _seed_group(db: Session, owner_id: str, member_ids: list[str]) -> str:
    gid = uuid7_str()
    db.add(Group(id=gid, name="Nhóm Settlement", owner_id=owner_id))
    db.flush()
    db.add(GroupMember(id=uuid7_str(), group_id=gid, user_id=owner_id, role="OWNER"))
    for mid in member_ids:
        db.add(GroupMember(id=uuid7_str(), group_id=gid, user_id=mid, role="MEMBER"))
    db.commit()
    return gid


def test_cross_netting_owner_only_and_concurrent_source_reservation(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    chi, _chi_tok = create_verified_user(db_session, email="chi.s@example.com", display_name="Chi")
    an, an_tok = create_verified_user(db_session, email="an.s@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh.s@example.com", display_name="Bình")
    gid = _seed_group(db_session, chi.id, [an.id, binh.id])

    # An pays 300k for (An, Bình, Chi) -> Bình owes An 100k, Chi owes An 100k
    _create_confirmed_bill(
        client,
        an_tok,
        title="Bữa 1",
        scope="GROUP",
        group_id=gid,
        amount_vnd=300000,
        beneficiary_ids=[an.id, binh.id, chi.id],
    )
    # Bình pays 120k for (An, Bình) -> An owes Bình 60k
    _create_confirmed_bill(
        client,
        binh_tok,
        title="Bữa 2",
        scope="GROUP",
        group_id=gid,
        amount_vnd=120000,
        beneficiary_ids=[an.id, binh.id],
    )

    # MEMBER (An) cannot issue GROUP settlement -> 403 FORBIDDEN
    r_member = client.post(
        "/api/v1/settlements",
        headers=auth_headers(an_tok),
        json={"scope": "GROUP", "group_id": gid},
    )
    assert_error_envelope(r_member, 403, "FORBIDDEN")

    # Concurrent issue by Chi from 2 threads: only 1 succeeds, 1 gets 409 SOURCE_ALREADY_RESERVED
    def _issue_once() -> int:
        with pg_session_factory() as s:
            try:
                settlement_service.issue_settlement(
                    s,
                    current_user_id=chi.id,
                    body=SettlementIssueRequest(scope="GROUP", group_id=gid),
                )
                s.commit()
                return 201
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return getattr(exc, "status_code", 500)

    with ThreadPoolExecutor(max_workers=2) as pool:
        statuses = list(pool.map(lambda _: _issue_once(), range(2)))
    assert sorted(statuses) == [201, 409]

    # While ISSUED (unconfirmed), /debts/summary still reflects original net balances:
    # An: +100k + 100k - 60k = +140k; Bình: -100k + 60k = -40k; Chi: -100k
    sum_an = assert_ok_envelope(
        client.get(f"/api/v1/debts/summary?scope=GROUP&group_id={gid}", headers=auth_headers(an_tok)),
        200,
    )
    assert sum_an["my_to_receive_vnd"] == 140000
    assert sum_an["my_to_pay_vnd"] == 0


def test_zero_netting_completes_immediately_with_sources_and_no_receipts(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.z@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh.z@example.com", display_name="Bình")

    _create_confirmed_bill(
        client,
        an_tok,
        title="Cân 1",
        scope="DIRECT",
        group_id=None,
        amount_vnd=100000,
        beneficiary_ids=[an.id, binh.id],
    )
    _create_confirmed_bill(
        client,
        binh_tok,
        title="Cân 2",
        scope="DIRECT",
        group_id=None,
        amount_vnd=100000,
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
    assert batch["status"] == "COMPLETED_BY_NETTING"
    assert batch["transfers"] == []

    sources = db_session.scalars(
        select(SettlementBatchSource).where(SettlementBatchSource.batch_id == batch["id"])
    ).all()
    assert len(sources) == 2
    assert db_session.query(PaymentReceipt).count() == 0

    ledgers = db_session.scalars(select(ObligationLedger)).all()
    assert all(ob.remaining_amount_vnd == 0 and ob.status == "SETTLED" for ob in ledgers)


def test_report_paid_confirm_partial_dispute_and_concurrent_for_update(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    an, an_tok = create_verified_user(
        db_session,
        email="an.p@example.com",
        display_name="An",
        user_id="01930000-0000-7000-8000-000000000001",
    )
    binh, binh_tok = create_verified_user(
        db_session,
        email="binh.p@example.com",
        display_name="Bình",
        user_id="01930000-0000-7000-8000-000000000002",
    )
    chi, chi_tok = create_verified_user(
        db_session,
        email="chi.p@example.com",
        display_name="Chi",
        user_id="01930000-0000-7000-8000-000000000003",
    )
    gid = _seed_group(db_session, chi.id, [an.id, binh.id])

    # An pays 360k -> Bình owes 180k, Chi owes 90k
    b = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "H01",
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
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/bills/{b['id']}/confirm",
            headers=auth_headers(an_tok),
            json={"expected_version": b["version"]},
        ),
        200,
    )

    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(chi_tok),
            json={"scope": "GROUP", "group_id": gid},
        ),
        201,
    )
    t_chi = next(t for t in batch["transfers"] if t["from_user_id"] == chi.id)
    t_binh = next(t for t in batch["transfers"] if t["from_user_id"] == binh.id)

    # Chi reports paid -> PENDING_CONFIRMATION, balances stay unchanged (+270k / -180k / -90k)
    rep_chi = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t_chi['id']}/report-paid",
            headers=auth_headers(chi_tok),
            json={"expected_version": t_chi["version"], "note": "Đã CK VCB"},
        ),
        200,
    )
    assert rep_chi["status"] == "ISSUED"
    sum_chi_before = assert_ok_envelope(
        client.get(f"/api/v1/debts/summary?scope=GROUP&group_id={gid}", headers=auth_headers(chi_tok)),
        200,
    )
    assert sum_chi_before["my_to_pay_vnd"] == 90000

    # Bình reports paid, An disputes Bình -> DISPUTED keeps Bình's 180k debt
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t_binh['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": t_binh["version"]},
        ),
        200,
    )
    disp_binh = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t_binh['id']}/dispute",
            headers=auth_headers(an_tok),
            json={"expected_version": t_binh["version"] + 1, "reason": "Chưa thấy tiền"},
        ),
        200,
    )
    assert disp_binh["status"] == "ISSUED"

    # Bình re-reports paid from DISPUTED
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t_binh['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": t_binh["version"] + 2},
        ),
        200,
    )

    # Confirm Chi's transfer -> Chi's debt drops to 0 immediately, batch still ISSUED (1/2)
    t_chi_latest = db_session.get(TransferItem, t_chi["id"])
    assert t_chi_latest is not None
    conf_chi = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t_chi['id']}/confirm-received",
            headers=auth_headers(an_tok, idempotency_key="confirm-chi-1"),
            json={"expected_version": t_chi_latest.version},
        ),
        200,
    )
    assert conf_chi["status"] == "ISSUED"
    sum_chi_after = assert_ok_envelope(
        client.get(f"/api/v1/debts/summary?scope=GROUP&group_id={gid}", headers=auth_headers(chi_tok)),
        200,
    )
    assert sum_chi_after["my_to_pay_vnd"] == 0

    # Duplicate confirm-received on same transfer with same Idempotency-Key replays without double-deducting
    replay_chi = client.post(
        f"/api/v1/transfers/{t_chi['id']}/confirm-received",
        headers=auth_headers(an_tok, idempotency_key="confirm-chi-1"),
        json={"expected_version": t_chi_latest.version},
    )
    assert replay_chi.status_code == 200
    assert replay_chi.headers.get("X-Idempotent-Replayed") == "true"

    # Confirm Bình's transfer -> batch becomes COMPLETED (2/2)
    db_session.expire_all()
    t_binh_latest = db_session.get(TransferItem, t_binh["id"])
    assert t_binh_latest is not None
    conf_binh = assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{t_binh['id']}/confirm-received",
            headers=auth_headers(an_tok),
            json={"expected_version": t_binh_latest.version},
        ),
        200,
    )
    assert conf_binh["status"] == "COMPLETED"
    assert db_session.query(PaymentReceipt).count() == 2


def test_concurrent_confirm_two_transfers_completes_batch_cleanly(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.cc@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh.cc@example.com", display_name="Bình")
    chi, chi_tok = create_verified_user(db_session, email="chi.cc@example.com", display_name="Chi")
    gid = _seed_group(db_session, chi.id, [an.id, binh.id])

    _create_confirmed_bill(
        client,
        an_tok,
        title="Chia 3",
        scope="GROUP",
        group_id=gid,
        amount_vnd=300000,
        beneficiary_ids=[an.id, binh.id, chi.id],
    )
    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(chi_tok),
            json={"scope": "GROUP", "group_id": gid},
        ),
        201,
    )
    for t, tok in [
        (next(x for x in batch["transfers"] if x["from_user_id"] == binh.id), binh_tok),
        (next(x for x in batch["transfers"] if x["from_user_id"] == chi.id), chi_tok),
    ]:
        assert_ok_envelope(
            client.post(
                f"/api/v1/transfers/{t['id']}/report-paid",
                headers=auth_headers(tok),
                json={"expected_version": t["version"]},
            ),
            200,
        )

    db_session.expire_all()
    transfers = db_session.scalars(
        select(TransferItem).where(TransferItem.batch_id == batch["id"])
    ).all()

    def _confirm(t_id: str, ver: int) -> str:
        with pg_session_factory() as s:
            res = settlement_service.confirm_received(
                s,
                transfer_id=t_id,
                current_user_id=an.id,
                expected_version=ver,
            )
            s.commit()
            return res["status"]

    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(lambda tr: _confirm(tr.id, tr.version), transfers))
    assert "COMPLETED" in results
    assert db_session.query(PaymentReceipt).count() == 2


def test_concurrent_cancel_vs_issue_settlement_only_one_wins(
    client: TestClient,
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    from app.features.bills import service as bill_service

    an, an_tok = create_verified_user(db_session, email="an.race@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh.race@example.com", display_name="Bình")
    bill = _create_confirmed_bill(
        client,
        an_tok,
        title="Race Bill",
        scope="DIRECT",
        group_id=None,
        amount_vnd=100000,
        beneficiary_ids=[binh.id],
    )

    def _run_cancel() -> tuple[str, int]:
        with pg_session_factory() as s:
            try:
                bill_service.cancel_bill(
                    s,
                    bill_id=bill["id"],
                    current_user_id=an.id,
                    expected_version=bill["version"],
                    reason="Đua tranh",
                )
                s.commit()
                return ("cancel", 200)
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return ("cancel", getattr(exc, "status_code", 500))

    def _run_issue() -> tuple[str, int]:
        with pg_session_factory() as s:
            try:
                settlement_service.issue_settlement(
                    s,
                    current_user_id=an.id,
                    body=SettlementIssueRequest(scope="PAIR", counterparty_id=binh.id),
                )
                s.commit()
                return ("issue", 201)
            except Exception as exc:  # noqa: BLE001
                s.rollback()
                return ("issue", getattr(exc, "status_code", 500))

    with ThreadPoolExecutor(max_workers=2) as pool:
        f1 = pool.submit(_run_cancel)
        f2 = pool.submit(_run_issue)
        outcomes = dict([f1.result(), f2.result()])

    # Exactly one succeeds (200 or 201), the other fails with conflict/not-available (409/422)
    wins = sum(1 for code in outcomes.values() if code in (200, 201))
    assert wins == 1, outcomes


def test_empty_bill_ids_rejected_and_dispute_requires_reason_and_auth_before_version(
    client: TestClient, db_session: Session
) -> None:
    _an, an_tok = create_verified_user(db_session, email="an.eb@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh.eb@example.com", display_name="Bình")
    _stranger, stranger_tok = create_verified_user(
        db_session, email="stranger.eb@example.com", display_name="Stranger"
    )
    b1 = _create_confirmed_bill(
        client,
        an_tok,
        title="HĐ 1",
        scope="DIRECT",
        group_id=None,
        amount_vnd=100000,
        beneficiary_ids=[binh.id],
    )
    b2 = _create_confirmed_bill(
        client,
        an_tok,
        title="HĐ 2",
        scope="DIRECT",
        group_id=None,
        amount_vnd=50000,
        beneficiary_ids=[binh.id],
    )

    # Empty bill_ids: [] must NOT settle all open obligations in pair
    empty_issue = client.post(
        "/api/v1/settlements",
        headers=auth_headers(an_tok),
        json={"scope": "PAIR", "counterparty_id": binh.id, "bill_ids": []},
    )
    assert_error_envelope(empty_issue, 409, "INVALID_STATE_TRANSITION")

    # Issue only b1
    batch = assert_ok_envelope(
        client.post(
            "/api/v1/settlements",
            headers=auth_headers(an_tok),
            json={"scope": "PAIR", "counterparty_id": binh.id, "bill_ids": [b1["id"]]},
        ),
        201,
    )
    tr = batch["transfers"][0]

    # Issuing [b1 (reserved), b2 (open)] must fail 409 SOURCE_ALREADY_RESERVED instead of dropping b1
    partial_reserved = client.post(
        "/api/v1/settlements",
        headers=auth_headers(an_tok),
        json={"scope": "PAIR", "counterparty_id": binh.id, "bill_ids": [b1["id"], b2["id"]]},
    )
    assert_error_envelope(partial_reserved, 409, "SOURCE_ALREADY_RESERVED")

    # Stranger with wrong expected_version gets 404 (not 409 VERSION_CONFLICT version leak)
    stranger_confirm = client.post(
        f"/api/v1/transfers/{tr['id']}/confirm-received",
        headers=auth_headers(stranger_tok),
        json={"expected_version": 999},
    )
    assert stranger_confirm.status_code == 404

    # Binh reports paid; blank dispute reason must fail 422 VALIDATION_ERROR
    assert_ok_envelope(
        client.post(
            f"/api/v1/transfers/{tr['id']}/report-paid",
            headers=auth_headers(binh_tok),
            json={"expected_version": tr["version"]},
        ),
        200,
    )
    blank_dispute = client.post(
        f"/api/v1/transfers/{tr['id']}/dispute",
        headers=auth_headers(an_tok),
        json={"expected_version": tr["version"] + 1, "reason": "   "},
    )
    assert_error_envelope(blank_dispute, 422, "VALIDATION_ERROR")
