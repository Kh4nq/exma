"""Unit & PostgreSQL integration tests for BE-SYS1: HttpEmailAdapter, 503 OTP handling, FirebaseFcmAdapter & BackgroundTasks."""

from __future__ import annotations

import base64
import json
import sys
from datetime import UTC, datetime, timedelta
from types import SimpleNamespace
from unittest.mock import MagicMock, patch

import httpx
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.config import settings
from app.features.auth.deps import get_email_adapter
from app.features.auth.email_adapter import (
    ConsoleEmailAdapter,
    HttpEmailAdapter,
    SmtpEmailAdapter,
    get_email_sender,
)
from app.features.notifications import service as notif_service
from app.features.notifications.fcm_adapter import (
    ConsoleFcmAdapter,
    FcmSender,
    FirebaseFcmAdapter,
    _parse_credentials_json,
    get_fcm_sender,
)
from app.main import app
from app.models import DeviceToken, EmailChallenge
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)

# ---------------------------------------------------------------------------
# Unit tests (HttpEmailAdapter & FirebaseFcmAdapter)
# ---------------------------------------------------------------------------


def test_http_email_adapter_retries_on_5xx_and_succeeds_brevo() -> None:
    calls: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        calls.append(request)
        if len(calls) < 3:
            return httpx.Response(503, json={"message": "temporary outage"})
        return httpx.Response(201, json={"messageId": "msg-123"})

    adapter = HttpEmailAdapter(
        api_key="xkeysib-test-secret",
        from_addr="noreply@exma.app",
        provider="brevo",
        timeout=3.0,
        max_retries=2,
        transport=httpx.MockTransport(handler),
    )
    adapter.send_otp(to_email="an@example.com", otp_code="123456", purpose="LOGIN")

    assert len(calls) == 3
    assert calls[0].headers["api-key"] == "xkeysib-test-secret"
    body = json.loads(calls[0].content.decode("utf-8"))
    assert body["to"] == [{"email": "an@example.com"}]
    assert "123456" in body["textContent"]


def test_http_email_adapter_no_retry_on_401_and_supports_resend_payload() -> None:
    calls: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        calls.append(request)
        return httpx.Response(401, json={"message": "invalid api key"})

    adapter = HttpEmailAdapter(
        api_key="re_test_key",
        from_addr="noreply@exma.app",
        provider="resend",
        max_retries=2,
        transport=httpx.MockTransport(handler),
    )
    with pytest.raises(RuntimeError, match="401"):
        adapter.send_otp(to_email="binh@example.com", otp_code="654321", purpose="REGISTER")

    assert len(calls) == 1
    assert calls[0].headers["Authorization"] == "Bearer re_test_key"
    body = json.loads(calls[0].content.decode("utf-8"))
    assert body["to"] == ["binh@example.com"]


def test_http_email_adapter_retries_network_timeout_then_raises() -> None:
    attempts = 0

    def handler(request: httpx.Request) -> httpx.Response:
        nonlocal attempts
        attempts += 1
        raise httpx.ConnectTimeout("timed out", request=request)

    adapter = HttpEmailAdapter(
        api_key="xkeysib-test",
        from_addr="noreply@exma.app",
        max_retries=1,
        transport=httpx.MockTransport(handler),
    )
    with pytest.raises(httpx.ConnectTimeout):
        adapter.send_otp(to_email="chi@example.com", otp_code="111222", purpose="LOGIN")
    assert attempts == 2


def test_get_email_sender_prefers_http_in_staging_and_production() -> None:
    with (
        patch.object(settings, "email_provider", ""),
        patch.object(settings, "email_api_key", "xkeysib-live"),
        patch.object(settings, "smtp_host", "smtp.gmail.com"),
        patch.object(settings, "smtp_user", "user@gmail.com"),
    ):
        assert isinstance(get_email_sender("development"), ConsoleEmailAdapter)
        assert isinstance(get_email_sender("staging"), HttpEmailAdapter)
        assert isinstance(get_email_sender("production"), HttpEmailAdapter)

    with (
        patch.object(settings, "email_provider", "smtp"),
        patch.object(settings, "email_api_key", "xkeysib-live"),
        patch.object(settings, "smtp_host", "smtp.gmail.com"),
        patch.object(settings, "smtp_user", "user@gmail.com"),
    ):
        assert isinstance(get_email_sender("production"), SmtpEmailAdapter)


def test_fcm_adapter_parses_raw_and_base64_json_and_collects_invalid_tokens() -> None:
    sample = {"type": "service_account", "project_id": "exma-demo"}
    raw_json = json.dumps(sample)
    b64_json = base64.b64encode(raw_json.encode("utf-8")).decode("ascii")
    assert _parse_credentials_json(raw_json) == sample
    assert _parse_credentials_json(b64_json) == sample

    assert isinstance(
        get_fcm_sender("staging", credentials_json=b64_json), FirebaseFcmAdapter
    )
    assert isinstance(
        get_fcm_sender("production", credentials_path="/tmp/sa.json"),
        FirebaseFcmAdapter,
    )
    assert isinstance(get_fcm_sender("development", credentials_json=b64_json), ConsoleFcmAdapter)

    class _FakeUnregistered(Exception):
        code = "UNREGISTERED"

    class _FakeTransient(Exception):
        code = "UNAVAILABLE"

    fake_messaging = SimpleNamespace(
        UnregisteredError=_FakeUnregistered,
        SenderIdMismatchError=type("SenderIdMismatchError", (Exception,), {}),
        MulticastMessage=lambda **kw: SimpleNamespace(**kw),
        Notification=lambda **kw: SimpleNamespace(**kw),
        send_each_for_multicast=lambda _msg: SimpleNamespace(
            responses=[
                SimpleNamespace(success=True, exception=None),
                SimpleNamespace(success=False, exception=_FakeUnregistered("not found")),
                SimpleNamespace(success=False, exception=_FakeTransient("retry later")),
            ]
        ),
    )
    fake_admin = SimpleNamespace(
        _apps=[object()],
        messaging=fake_messaging,
        credentials=SimpleNamespace(Certificate=lambda x: x),
        initialize_app=MagicMock(),
    )
    with patch.dict(
        sys.modules,
        {"firebase_admin": fake_admin, "firebase_admin.messaging": fake_messaging},
    ):
        adapter = FirebaseFcmAdapter(credentials_json=raw_json)
        dead = adapter.send_push(
            tokens=["tok_ok", "tok_dead", "tok_transient"],
            title="Test",
            body="Body",
            data={"event_type": "DEBT_REMINDER"},
        )
    assert dead == ["tok_dead"]


# ---------------------------------------------------------------------------
# PostgreSQL integration tests (503 OTP rollback + BackgroundTasks FCM)
# ---------------------------------------------------------------------------


class _FailingEmailSender:
    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        raise RuntimeError("Email API down")


class _CapturingEmailSender:
    def __init__(self) -> None:
        self.sent: list[tuple[str, str, str]] = []

    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        self.sent.append((to_email, otp_code, purpose))


def test_register_and_login_email_failure_returns_503_without_cooldown_lock(
    client: TestClient, db_session: Session
) -> None:
    # 1. Register fails with 503 when email delivery fails
    app.dependency_overrides[get_email_adapter] = lambda: _FailingEmailSender()
    try:
        r_fail = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": "An",
                "email": "sys1.fail@example.com",
                "password": "Password123!",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    assert_error_envelope(r_fail, 503, "EMAIL_DELIVERY_FAILED")
    assert (
        db_session.scalar(
            select(EmailChallenge).where(EmailChallenge.email == "sys1.fail@example.com")
        )
        is None
    )

    # 2. Immediate retry succeeds once email service recovers
    ok_sender = _CapturingEmailSender()
    app.dependency_overrides[get_email_adapter] = lambda: ok_sender
    try:
        r_ok = client.post(
            "/api/v1/auth/register",
            json={
                "display_name": "An",
                "email": "sys1.fail@example.com",
                "password": "Password123!",
            },
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    reg_data = assert_ok_envelope(r_ok, 201)
    assert len(ok_sender.sent) == 1

    # 3. Failing resend_otp (after cooldown) returns 503 and preserves original challenge so retry works
    ch = db_session.get(EmailChallenge, reg_data["challenge_id"])
    assert ch is not None
    ch.created_at = datetime.now(UTC) - timedelta(seconds=65)
    db_session.commit()

    app.dependency_overrides[get_email_adapter] = lambda: _FailingEmailSender()
    try:
        r_resend_fail = client.post(
            "/api/v1/auth/resend-otp",
            json={"challenge_id": reg_data["challenge_id"]},
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    assert_error_envelope(r_resend_fail, 503, "EMAIL_DELIVERY_FAILED")
    db_session.expire_all()
    ch_after = db_session.get(EmailChallenge, reg_data["challenge_id"])
    assert ch_after is not None and ch_after.consumed_at is None

    # Immediate resend retry succeeds when email recovers (not stuck in 60s cooldown)
    app.dependency_overrides[get_email_adapter] = lambda: ok_sender
    try:
        r_resend_ok = client.post(
            "/api/v1/auth/resend-otp",
            json={"challenge_id": reg_data["challenge_id"]},
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    assert_ok_envelope(r_resend_ok, 200)

    # 4. Verified user login failure returns 503 and deletes challenge
    create_verified_user(
        db_session,
        email="sys1.login@example.com",
        display_name="Bình",
        password="Password123!",
    )
    app.dependency_overrides[get_email_adapter] = lambda: _FailingEmailSender()
    try:
        r_login_fail = client.post(
            "/api/v1/auth/login",
            json={"email": "sys1.login@example.com", "password": "Password123!"},
        )
    finally:
        app.dependency_overrides.pop(get_email_adapter, None)
    assert_error_envelope(r_login_fail, 503, "EMAIL_DELIVERY_FAILED")
    assert (
        db_session.scalar(
            select(EmailChallenge).where(EmailChallenge.email == "sys1.login@example.com")
        )
        is None
    )


def test_dispatch_fcm_background_uses_own_session_and_cleans_invalid_tokens(
    db_session: Session,
    pg_session_factory: sessionmaker[Session],
) -> None:
    user, _ = create_verified_user(
        db_session, email="sys1.fcm@example.com", display_name="Chi"
    )
    db_session.add_all(
        [
            DeviceToken(
                id="01930000-0000-7000-8900-000000000001",
                user_id=user.id,
                fcm_token="fcm_alive_token_001",
                platform="ANDROID",
            ),
            DeviceToken(
                id="01930000-0000-7000-8900-000000000002",
                user_id=user.id,
                fcm_token="fcm_dead_token_002",
                platform="ANDROID",
            ),
        ]
    )
    db_session.commit()

    class _MockFcmSender(FcmSender):
        def __init__(self) -> None:
            self.calls: list[list[str]] = []

        def send_push(
            self, *, tokens: list[str], title: str, body: str, data: dict[str, str]
        ) -> list[str]:
            self.calls.append(list(tokens))
            return [t for t in tokens if "dead" in t]

    sender = _MockFcmSender()
    event = notif_service.NotificationEvent(
        user_id=user.id,
        event_type="BILL_CONFIRMED",
        resource_type="BILL",
        resource_id="01930000-0000-7000-8200-000000000099",
        event_dedup_key="sys1_bg_test_1",
        title="Test",
        body="Body",
    )

    with patch.object(notif_service, "SessionLocal", pg_session_factory):
        notif_service.dispatch_fcm_background([event], fcm_sender=sender)

    assert len(sender.calls) == 1
    assert set(sender.calls[0]) == {"fcm_alive_token_001", "fcm_dead_token_002"}

    db_session.expire_all()
    remaining = db_session.scalars(
        select(DeviceToken.fcm_token).where(DeviceToken.user_id == user.id)
    ).all()
    assert remaining == ["fcm_alive_token_001"]


def test_confirm_bill_schedules_background_task_once_and_skips_idempotent_replay(
    client: TestClient, db_session: Session
) -> None:
    owner, owner_tok = create_verified_user(
        db_session, email="sys1.bg.an@example.com", display_name="An"
    )
    debtor, _ = create_verified_user(
        db_session, email="sys1.bg.binh@example.com", display_name="Bình"
    )
    draft = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(owner_tok, idempotency_key="sys1-bg-create"),
            json={
                "title": "Test BG",
                "purchase_date": "2026-12-16",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Cơm",
                        "unit": "phần",
                        "unit_price_vnd": 100_000,
                        "quantity": "1",
                        "beneficiary_ids": [owner.id, debtor.id],
                    }
                ],
            },
        ),
        201,
    )

    bg_calls: list[list] = []

    def _capture_bg(events, fcm_sender=None) -> None:
        bg_calls.append(list(events))

    with patch(
        "app.features.bills.router.dispatch_fcm_background", side_effect=_capture_bg
    ):
        r1 = client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_tok, idempotency_key="sys1-bg-confirm"),
            json={"expected_version": draft["version"]},
        )
        assert_ok_envelope(r1, 200)

        # Idempotent replay must NOT re-dispatch FCM background task
        r2 = client.post(
            f"/api/v1/bills/{draft['id']}/confirm",
            headers=auth_headers(owner_tok, idempotency_key="sys1-bg-confirm"),
            json={"expected_version": draft["version"]},
        )
        assert r2.status_code == 200
        assert r2.headers.get("X-Idempotent-Replayed") == "true"

    assert len(bg_calls) == 1
    assert len(bg_calls[0]) == 1
    assert bg_calls[0][0].user_id == debtor.id
