"""PostgreSQL integration tests for Auth, OTP 6-digit, JWT & Logout (TC-02..TC-04, BE2)."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.features.auth.deps import get_email_adapter
from app.main import app
from app.models import DeviceToken, EmailChallenge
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


def test_register_and_verify_otp_returns_jwt(
    client: TestClient,
) -> None:
    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        reg_resp = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": "Nguyễn Văn An",
                "email": "an.test@example.com",
                "password": "Password123!",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    reg_data = assert_ok_envelope(reg_resp, 201)
    assert reg_data["purpose"] == "REGISTER"
    assert len(sender.sent) == 1
    otp_code = sender.sent[0][1]
    assert len(otp_code) == 6 and otp_code.isdigit()

    verify_resp = client.post(
        "/api/v1/auth/verify-otp",
        json={
            "challenge_id": reg_data["challenge_id"],
            "purpose": "REGISTER",
            "code": otp_code,
        },
    )
    token_data = assert_ok_envelope(verify_resp, 200)
    assert token_data["token_type"] == "Bearer"
    assert token_data["user"]["email"] == "an.test@example.com"

    me_resp = client.get(
        "/api/v1/users/me",
        headers=auth_headers(token_data["access_token"]),
    )
    me_data = assert_ok_envelope(me_resp, 200)
    assert me_data["display_name"] == "Nguyễn Văn An"


def test_otp_wrong_5_times_locks_and_resend_cooldown_and_401(
    client: TestClient, db_session: Session
) -> None:
    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        reg_resp = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": "Bình",
                "email": "binh.otp@example.com",
                "password": "Password123!",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    challenge_id = assert_ok_envelope(reg_resp, 201)["challenge_id"]
    real_otp = sender.sent[0][1]
    wrong_otp = "000000" if real_otp != "000000" else "999999"

    # Attempts 1..4 fail with OTP_INVALID; attempt 5 locks with OTP_MAX_ATTEMPTS
    for attempt in range(1, 6):
        r = client.post(
            "/api/v1/auth/verify-otp",
            json={
                "challenge_id": challenge_id,
                "purpose": "REGISTER",
                "code": wrong_otp,
            },
        )
        expected_code = "OTP_MAX_ATTEMPTS" if attempt == 5 else "OTP_INVALID"
        assert_error_envelope(r, 400, expected_code)

    # Cooldown 60s on resend-otp
    resend_resp = client.post(
        "/api/v1/auth/resend-otp",
        json={"challenge_id": challenge_id},
    )
    assert_error_envelope(resend_resp, 429, "RATE_LIMITED")

    # Missing or invalid JWT -> 401
    assert_error_envelope(client.get("/api/v1/users/me"), 401)
    assert_error_envelope(
        client.get("/api/v1/users/me", headers=auth_headers("invalid.jwt.token")),
        401,
    )

    # Expired OTP challenge check
    ch = db_session.get(EmailChallenge, challenge_id)
    assert ch is not None
    assert ch.attempts == 5


def test_register_duplicate_verified_email_and_short_password(
    client: TestClient, db_session: Session
) -> None:
    create_verified_user(db_session, email="dup@example.com", display_name="Dup")

    dup_resp = client.post(
        "/api/v1/auth/register",
        json={
            "display_name": "Another",
            "email": "dup@example.com",
            "password": "Password123!",
        },
    )
    assert_error_envelope(dup_resp, 409, "EMAIL_ALREADY_EXISTS")

    short_resp = client.post(
        "/api/v1/auth/register",
        json={
            "display_name": "Short",
            "email": "short@example.com",
            "password": "1234567",
        },
    )
    assert_error_envelope(short_resp, 422, "VALIDATION_ERROR")


def test_unverified_login_reissues_register_and_logout_removes_fcm(
    client: TestClient, db_session: Session
) -> None:
    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        r1 = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": "Chi",
                "email": "chi.unverified@example.com",
                "password": "Password123!",
            },
        )
        ch1 = assert_ok_envelope(r1, 201)["challenge_id"]

        # Login before verify must re-issue REGISTER challenge
        r_login = client.post(
            "/api/v1/auth/login",
            json={"email": "chi.unverified@example.com", "password": "Password123!"},
        )
        login_data = assert_ok_envelope(r_login, 200)
        assert login_data["purpose"] == "REGISTER"
        assert login_data["challenge_id"] != ch1
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)

    # Verify latest challenge
    otp = sender.sent[-1][1]
    verify_resp = client.post(
        "/api/v1/auth/verify-otp",
        json={
            "challenge_id": login_data["challenge_id"],
            "purpose": "REGISTER",
            "code": otp,
        },
    )
    token = assert_ok_envelope(verify_resp, 200)["access_token"]

    # Resend on consumed challenge must fail
    consumed_resend = client.post(
        "/api/v1/auth/resend-otp",
        json={"challenge_id": login_data["challenge_id"]},
    )
    assert_error_envelope(consumed_resend, 400, "OTP_EXPIRED")

    # Register FCM token then logout -> token must be deleted
    fcm_resp = client.post(
        "/api/v1/devices/fcm-token",
        headers=auth_headers(token),
        json={"fcm_token": "fcm_test_token_1234567890", "platform": "ANDROID"},
    )
    assert_ok_envelope(fcm_resp, 200)

    logout_resp = client.post(
        "/api/v1/auth/logout",
        headers=auth_headers(token),
        json={"fcm_token": "fcm_test_token_1234567890"},
    )
    assert_ok_envelope(logout_resp, 200)
    db_session.expire_all()
    assert (
        db_session.query(DeviceToken)
        .filter(DeviceToken.fcm_token == "fcm_test_token_1234567890")
        .count()
        == 0
    )

    # Multi-device: empty logout body must NOT wipe another device's FCM token
    assert_ok_envelope(
        client.post(
            "/api/v1/devices/fcm-token",
            headers=auth_headers(token),
            json={"fcm_token": "fcm_other_device_token_99999", "platform": "ANDROID"},
        ),
        200,
    )
    assert_ok_envelope(
        client.post(
            "/api/v1/auth/logout",
            headers=auth_headers(token),
            json={},
        ),
        200,
    )
    db_session.expire_all()
    assert (
        db_session.query(DeviceToken)
        .filter(DeviceToken.fcm_token == "fcm_other_device_token_99999")
        .count()
        == 1
    )


def test_expired_otp_rejected(client: TestClient, db_session: Session) -> None:
    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        r1 = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": "Expired",
                "email": "expired@example.com",
                "password": "Password123!",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    ch_id = assert_ok_envelope(r1, 201)["challenge_id"]
    otp = sender.sent[0][1]

    ch = db_session.get(EmailChallenge, ch_id)
    assert ch is not None
    ch.expires_at = datetime.now(UTC) - timedelta(seconds=10)
    db_session.commit()

    r_verify = client.post(
        "/api/v1/auth/verify-otp",
        json={"challenge_id": ch_id, "purpose": "REGISTER", "code": otp},
    )
    assert_error_envelope(r_verify, 400, "OTP_EXPIRED")


def test_verified_login_otp_and_wrong_password_rejected(
    client: TestClient, db_session: Session
) -> None:
    create_verified_user(
        db_session,
        email="login.ok@example.com",
        display_name="Login User",
        password="Password123!",
    )
    bad_pw = client.post(
        "/api/v1/auth/login",
        json={"email": "login.ok@example.com", "password": "WrongPassword!"},
    )
    assert_error_envelope(bad_pw, 401, "INVALID_CREDENTIALS")

    sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: sender
    try:
        r_login = client.post(
            "/api/v1/auth/login",
            json={"email": "login.ok@example.com", "password": "Password123!"},
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    ch = assert_ok_envelope(r_login, 200)
    assert ch["purpose"] == "LOGIN"

    token_data = assert_ok_envelope(
        client.post(
            "/api/v1/auth/verify-otp",
            json={
                "challenge_id": ch["challenge_id"],
                "purpose": "LOGIN",
                "code": sender.sent[0][1],
            },
        ),
        200,
    )
    assert token_data["user"]["email"] == "login.ok@example.com"
