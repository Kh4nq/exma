"""PostgreSQL integration tests for BE13: Refresh Tokens, Trusted Devices & GET /debts/counterparties."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.ids import uuid7_str
from app.features.auth.deps import get_email_adapter
from app.features.auth.service import _hash_refresh_token
from app.main import app
from app.models import (
    Bill,
    ObligationLedger,
    RefreshToken,
    SettlementBatch,
    TransferItem,
    TrustedDevice,
)
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


class _CapturingEmailSender:
    def __init__(self) -> None:
        self.sent: list[tuple[str, str, str]] = []

    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        self.sent.append((to_email, otp_code, purpose))


def _register_and_verify(
    client: TestClient,
    *,
    email: str,
    display_name: str,
    password: str = "Password123!",
    device_id: str | None = None,
) -> dict:
    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        reg_resp = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": display_name,
                "email": email,
                "password": password,
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    reg_data = assert_ok_envelope(reg_resp, 201)
    otp_code = sender.sent[0][1]

    payload: dict = {
        "challenge_id": reg_data["challenge_id"],
        "purpose": "REGISTER",
        "code": otp_code,
    }
    if device_id is not None:
        payload["device_id"] = device_id
    verify_resp = client.post("/api/v1/auth/verify-otp", json=payload)
    return assert_ok_envelope(verify_resp, 200)


def test_register_verify_with_device_id_returns_refresh_and_marks_trusted(
    client: TestClient, db_session: Session
) -> None:
    token_data = _register_and_verify(
        client,
        email="be13.trusted@example.com",
        display_name="Trường",
        device_id="device-uuid-001",
    )
    assert token_data["access_token"]
    assert token_data["refresh_token"]
    assert token_data["token_type"] == "Bearer"

    user_id = token_data["user"]["id"]
    td = db_session.scalar(
        select(TrustedDevice).where(
            TrustedDevice.user_id == user_id,
            TrustedDevice.device_id == "device-uuid-001",
        )
    )
    assert td is not None
    assert td.revoked_at is None

    rt = db_session.scalar(
        select(RefreshToken).where(
            RefreshToken.token_hash == _hash_refresh_token(token_data["refresh_token"])
        )
    )
    assert rt is not None
    assert rt.user_id == user_id
    assert rt.device_id == "device-uuid-001"
    assert rt.revoked_at is None


def test_login_trusted_device_skips_otp(client: TestClient) -> None:
    _register_and_verify(
        client,
        email="skip.otp@example.com",
        display_name="An",
        device_id="dev-known-1",
    )

    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        login_resp = client.post(
            "/api/v1/auth/login",
            json={
                "email": "skip.otp@example.com",
                "password": "Password123!",
                "device_id": "dev-known-1",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)

    data = assert_ok_envelope(login_resp, 200)
    assert data["otp_required"] is False
    assert data["challenge"] is None
    assert data["access_token"]
    assert data["refresh_token"]
    assert data["user"]["email"] == "skip.otp@example.com"
    assert len(sender.sent) == 0

    me_resp = client.get("/api/v1/users/me", headers=auth_headers(data["access_token"]))
    assert assert_ok_envelope(me_resp, 200)["display_name"] == "An"


def test_login_unknown_device_requires_otp(client: TestClient) -> None:
    _register_and_verify(
        client,
        email="new.dev@example.com",
        display_name="Bình",
        device_id="dev-known-1",
    )

    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        login_resp = client.post(
            "/api/v1/auth/login",
            json={
                "email": "new.dev@example.com",
                "password": "Password123!",
                "device_id": "dev-stranger-2",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)

    data = assert_ok_envelope(login_resp, 200)
    assert data["otp_required"] is True
    assert data["challenge"] is not None
    assert data["purpose"] == "LOGIN"
    assert data["challenge"]["challenge_id"] == data["challenge_id"]
    assert data["access_token"] is None
    assert len(sender.sent) == 1


def test_login_revoked_trusted_device_requires_otp(
    client: TestClient, db_session: Session
) -> None:
    token_data = _register_and_verify(
        client,
        email="revoked.dev@example.com",
        display_name="Chi",
        device_id="dev-revoked-1",
    )
    td = db_session.scalar(
        select(TrustedDevice).where(
            TrustedDevice.user_id == token_data["user"]["id"],
            TrustedDevice.device_id == "dev-revoked-1",
        )
    )
    assert td is not None
    td.revoked_at = datetime.now(UTC)
    db_session.commit()

    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        login_resp = client.post(
            "/api/v1/auth/login",
            json={
                "email": "revoked.dev@example.com",
                "password": "Password123!",
                "device_id": "dev-revoked-1",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)

    data = assert_ok_envelope(login_resp, 200)
    assert data["otp_required"] is True
    assert data["purpose"] == "LOGIN"
    assert len(sender.sent) == 1


def test_refresh_token_rotates_and_revokes_old_token(client: TestClient) -> None:
    token_data = _register_and_verify(
        client,
        email="rotate@example.com",
        display_name="Dũng",
        device_id="dev-rotate-1",
    )
    old_refresh = token_data["refresh_token"]

    r1 = client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    new_data = assert_ok_envelope(r1, 200)
    assert new_data["access_token"]
    assert new_data["refresh_token"]
    assert new_data["refresh_token"] != old_refresh
    assert new_data["user"]["email"] == "rotate@example.com"

    # Reusing rotated old token must fail with 401 TOKEN_EXPIRED
    r2 = client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    assert_error_envelope(r2, 401, "TOKEN_EXPIRED")

    # New token still works
    r3 = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": new_data["refresh_token"]}
    )
    assert_ok_envelope(r3, 200)


def test_refresh_token_expired_or_invalid_returns_401(
    client: TestClient, db_session: Session
) -> None:
    r_bad = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": "totally-invalid-token"}
    )
    assert_error_envelope(r_bad, 401, "TOKEN_EXPIRED")

    token_data = _register_and_verify(
        client, email="expired.rt@example.com", display_name="Hoa"
    )
    rt = db_session.scalar(
        select(RefreshToken).where(
            RefreshToken.token_hash == _hash_refresh_token(token_data["refresh_token"])
        )
    )
    assert rt is not None
    rt.expires_at = datetime.now(UTC) - timedelta(seconds=5)
    db_session.commit()

    r_exp = client.post(
        "/api/v1/auth/refresh", json={"refresh_token": token_data["refresh_token"]}
    )
    assert_error_envelope(r_exp, 401, "TOKEN_EXPIRED")


def test_logout_revokes_refresh_token_only_for_current_device(
    client: TestClient,
) -> None:
    t1 = _register_and_verify(
        client,
        email="logout.rt@example.com",
        display_name="Khánh",
        device_id="dev-a",
    )
    # Second session on trusted device
    login2 = assert_ok_envelope(
        client.post(
            "/api/v1/auth/login",
            json={
                "email": "logout.rt@example.com",
                "password": "Password123!",
                "device_id": "dev-a",
            },
        ),
        200,
    )
    rt1 = t1["refresh_token"]
    rt2 = login2["refresh_token"]

    logout_resp = client.post(
        "/api/v1/auth/logout",
        headers=auth_headers(t1["access_token"]),
        json={"refresh_token": rt1},
    )
    assert_ok_envelope(logout_resp, 200)

    # rt1 revoked
    assert_error_envelope(
        client.post("/api/v1/auth/refresh", json={"refresh_token": rt1}),
        401,
        "TOKEN_EXPIRED",
    )
    # rt2 unaffected
    assert_ok_envelope(
        client.post("/api/v1/auth/refresh", json={"refresh_token": rt2}),
        200,
    )


def test_debts_counterparties_empty_for_new_user(
    client: TestClient, db_session: Session
) -> None:
    _, token = create_verified_user(
        db_session, email="empty.cp@example.com", display_name="No Debts"
    )
    resp = client.get("/api/v1/debts/counterparties", headers=auth_headers(token))
    data = assert_ok_envelope(resp, 200)
    assert data == {"items": []}


def test_debts_counterparties_balances_counts_and_active_transfer(
    client: TestClient, db_session: Session
) -> None:
    me, me_token = create_verified_user(
        db_session, email="me.cp@example.com", display_name="An"
    )
    binh, _ = create_verified_user(
        db_session, email="binh.cp@example.com", display_name="Bình"
    )
    chi, _ = create_verified_user(
        db_session, email="chi.cp@example.com", display_name="Chi"
    )
    dung, _ = create_verified_user(
        db_session, email="dung.cp@example.com", display_name="Dũng"
    )

    today = datetime.now(UTC).date()
    b1 = Bill(
        id=uuid7_str(),
        owner_id=me.id,
        payer_id=me.id,
        scope="DIRECT",
        title="Lẩu",
        purchase_date=today,
        total_amount_vnd=200000,
        status="CONFIRMED",
    )
    b2 = Bill(
        id=uuid7_str(),
        owner_id=binh.id,
        payer_id=binh.id,
        scope="DIRECT",
        title="Cafe",
        purchase_date=today,
        total_amount_vnd=50000,
        status="CONFIRMED",
    )
    b3 = Bill(
        id=uuid7_str(),
        owner_id=chi.id,
        payer_id=chi.id,
        scope="DIRECT",
        title="Phở",
        purchase_date=today,
        total_amount_vnd=300000,
        status="CONFIRMED",
    )
    b4 = Bill(
        id=uuid7_str(),
        owner_id=me.id,
        payer_id=me.id,
        scope="DIRECT",
        title="Cũ đã xong",
        purchase_date=today,
        total_amount_vnd=100000,
        status="CONFIRMED",
    )
    db_session.add_all([b1, b2, b3, b4])
    db_session.flush()

    # Bình owes An 200k (OPEN), An owes Bình 20k (OPEN) -> net +180k (Bình nợ An)
    ob1 = ObligationLedger(
        id=uuid7_str(),
        bill_id=b1.id,
        debtor_id=binh.id,
        creditor_id=me.id,
        original_amount_vnd=200000,
        remaining_amount_vnd=200000,
        status="OPEN",
    )
    ob2 = ObligationLedger(
        id=uuid7_str(),
        bill_id=b2.id,
        debtor_id=me.id,
        creditor_id=binh.id,
        original_amount_vnd=20000,
        remaining_amount_vnd=20000,
        status="OPEN",
    )
    # An owes Chi 300k (RESERVED) -> net -300k (An nợ Chi)
    ob3 = ObligationLedger(
        id=uuid7_str(),
        bill_id=b3.id,
        debtor_id=me.id,
        creditor_id=chi.id,
        original_amount_vnd=300000,
        remaining_amount_vnd=300000,
        status="RESERVED",
    )
    # Dũng settled 100k -> net 0, shared=1, open=0
    ob4 = ObligationLedger(
        id=uuid7_str(),
        bill_id=b4.id,
        debtor_id=dung.id,
        creditor_id=me.id,
        original_amount_vnd=100000,
        paid_settled_vnd=100000,
        remaining_amount_vnd=0,
        status="SETTLED",
    )
    db_session.add_all([ob1, ob2, ob3, ob4])
    db_session.flush()

    batch = SettlementBatch(
        id=uuid7_str(),
        scope="PAIR",
        created_by=me.id,
        status="ISSUED",
    )
    db_session.add(batch)
    db_session.flush()
    transfer = TransferItem(
        id=uuid7_str(),
        batch_id=batch.id,
        payer_id=me.id,
        payee_id=chi.id,
        amount_vnd=300000,
        status="PENDING_CONFIRMATION",
    )
    db_session.add(transfer)
    db_session.commit()

    resp = client.get("/api/v1/debts/counterparties", headers=auth_headers(me_token))
    items = assert_ok_envelope(resp, 200)["items"]
    assert len(items) == 3

    # Sorted by abs(net_balance_vnd) desc: Chi (-300k), Bình (+180k), Dũng (0)
    assert items[0] == {
        "user_id": chi.id,
        "display_name": "Chi",
        "net_balance_vnd": -300000,
        "shared_bill_count": 1,
        "open_bill_count": 1,
        "active_transfer_id": transfer.id,
    }
    assert items[1] == {
        "user_id": binh.id,
        "display_name": "Bình",
        "net_balance_vnd": 180000,
        "shared_bill_count": 2,
        "open_bill_count": 2,
        "active_transfer_id": None,
    }
    assert items[2] == {
        "user_id": dung.id,
        "display_name": "Dũng",
        "net_balance_vnd": 0,
        "shared_bill_count": 1,
        "open_bill_count": 0,
        "active_transfer_id": None,
    }
