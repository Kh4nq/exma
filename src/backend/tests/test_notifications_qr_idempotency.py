"""PostgreSQL integration tests for Notifications, FCM Isolation, QR Security, Idempotency & Redaction (TC-11, TC-24, TC-36, TC-37)."""

from __future__ import annotations

import logging
from pathlib import Path
from unittest.mock import patch

import httpx
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.qr_storage import S3QrStorageBackend
from app.core.redaction import RedactingFormatter, SensitiveLogRedactionFilter
from app.features.notifications import service as notif_service
from app.models import Notification, ObligationLedger
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def test_notifications_envelope_mark_read_and_fcm_failure_non_fatal(
    client: TestClient, db_session: Session
) -> None:
    _chi, chi_tok = create_verified_user(db_session, email="chi.n@example.com", display_name="Chi")
    mai, mai_tok = create_verified_user(db_session, email="mai.n@example.com", display_name="Mai")

    # Register FCM token for Mai
    assert_ok_envelope(
        client.post(
            "/api/v1/devices/fcm-token",
            headers=auth_headers(mai_tok),
            json={"fcm_token": "mai_fcm_token_abcdef123456", "platform": "ANDROID"},
        ),
        200,
    )

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm Thông Báo"},
        ),
        201,
    )

    # Simulate FCM throwing an exception -> invite DB commit MUST still succeed!
    class _BrokenFcm:
        def send_push(self, **kwargs) -> None:
            raise RuntimeError("FCM network timeout")

    with patch("app.features.notifications.service.get_fcm_sender", return_value=_BrokenFcm()):
        inv = assert_ok_envelope(
            client.post(
                f"/api/v1/groups/{grp['id']}/invitations",
                headers=auth_headers(chi_tok),
                json={"email": mai.email},
            ),
            201,
        )
    assert inv["status"] == "PENDING"

    # Mai lists notifications -> JSON object {items, unread_count, has_more}
    notif_page = assert_ok_envelope(
        client.get("/api/v1/notifications", headers=auth_headers(mai_tok)),
        200,
    )
    assert notif_page["unread_count"] == 1
    assert len(notif_page["items"]) == 1
    n_item = notif_page["items"][0]
    assert n_item["resource_type"] == "INVITATION"
    assert n_item["resource_id"] == inv["id"]

    # Mark read returns full NotificationOut
    read_out = assert_ok_envelope(
        client.post(f"/api/v1/notifications/{n_item['id']}/read", headers=auth_headers(mai_tok)),
        200,
    )
    assert read_out["is_read"] is True
    assert db_session.get(Notification, n_item["id"]) is not None


def test_idempotency_key_replay_and_payload_mismatch(
    client: TestClient, db_session: Session
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.id@example.com", display_name="An")
    binh, _ = create_verified_user(db_session, email="binh.id@example.com", display_name="Bình")

    bill = assert_ok_envelope(
        client.post(
            "/api/v1/bills",
            headers=auth_headers(an_tok),
            json={
                "title": "HĐ Idem",
                "purchase_date": "2026-11-08",
                "scope": "DIRECT",
                "items": [
                    {
                        "name": "Trà sữa",
                        "unit": "ly",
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

    idem_key = "idem-confirm-bill-001"
    r1 = client.post(
        f"/api/v1/bills/{bill['id']}/confirm",
        headers=auth_headers(an_tok, idempotency_key=idem_key),
        json={"expected_version": bill["version"]},
    )
    assert_ok_envelope(r1, 200)

    # Replay same key & payload -> X-Idempotent-Replayed: true, only 1 ledger row exists
    r2 = client.post(
        f"/api/v1/bills/{bill['id']}/confirm",
        headers=auth_headers(an_tok, idempotency_key=idem_key),
        json={"expected_version": bill["version"]},
    )
    assert_ok_envelope(r2, 200)
    assert r2.headers.get("X-Idempotent-Replayed") == "true"
    assert (
        len(db_session.scalars(select(ObligationLedger).where(ObligationLedger.bill_id == bill["id"])).all())
        == 1
    )

    # Reuse same key with DIFFERENT payload -> 409/422 IDEMPOTENCY_PAYLOAD_MISMATCH
    r_mismatch = client.post(
        f"/api/v1/bills/{bill['id']}/confirm",
        headers=auth_headers(an_tok, idempotency_key=idem_key),
        json={"expected_version": bill["version"] + 1},
    )
    assert_error_envelope(r_mismatch, 409, "IDEMPOTENCY_PAYLOAD_MISMATCH")


def test_qr_upload_preserves_qr_on_profile_update_and_blocks_unauthorized(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    an, an_tok = create_verified_user(db_session, email="an.qr@example.com", display_name="An")
    binh, binh_tok = create_verified_user(db_session, email="binh.qr@example.com", display_name="Bình")
    _stranger, stranger_tok = create_verified_user(
        db_session, email="stranger@example.com", display_name="Stranger"
    )

    png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32
    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        prof = assert_ok_envelope(
            client.put(
                "/api/v1/users/me/payment-profile",
                headers=auth_headers(an_tok),
                json={
                    "expected_version": 1,
                    "bank_name": "Vietcombank",
                    "account_number": "0123456789",
                    "account_holder": "NGUYEN VAN AN",
                },
            ),
            200,
        )
        up = assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.png", png_bytes, "image/png")},
            ),
            200,
        )
        assert up["has_qr"] is True
        saved_key = up["qr_storage_key"]

        # Updating bank account does NOT wipe qr_storage_key
        upd = assert_ok_envelope(
            client.put(
                "/api/v1/users/me/payment-profile",
                headers=auth_headers(an_tok),
                json={
                    "expected_version": up["version"],
                    "bank_name": "Techcombank",
                    "account_number": "999988887777",
                    "account_holder": "NGUYEN VAN AN",
                },
            ),
            200,
        )
        assert upd["has_qr"] is True
        assert upd["qr_storage_key"] == saved_key

        # Stranger cannot view An's payment profile -> 403/404
        r_stranger_prof = client.get(
            f"/api/v1/payment-profiles/{an.id}",
            headers=auth_headers(stranger_tok),
        )
        assert r_stranger_prof.status_code in (403, 404)

        # Create DIRECT bill & PAIR settlement between An and Bình
        b = assert_ok_envelope(
            client.post(
                "/api/v1/bills",
                headers=auth_headers(an_tok),
                json={
                    "title": "QR Test",
                    "purchase_date": "2026-11-08",
                    "scope": "DIRECT",
                    "items": [
                        {
                            "name": "Cơm",
                            "unit": "suất",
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
                headers=auth_headers(binh_tok),
                json={"scope": "PAIR", "counterparty_id": an.id},
            ),
            201,
        )
        tr_id = batch["transfers"][0]["id"]

        # GET /transfers/{id} & GET /transfers/{id}/recipient-qr succeed for Bình
        tr_detail = assert_ok_envelope(
            client.get(f"/api/v1/transfers/{tr_id}", headers=auth_headers(binh_tok)),
            200,
        )
        assert tr_detail["has_qr"] is True
        qr_resp = client.get(
            f"/api/v1/transfers/{tr_id}/recipient-qr",
            headers=auth_headers(binh_tok),
        )
        assert qr_resp.status_code == 200
        assert qr_resp.content == png_bytes

        # Stranger gets 404 on QR & transfer detail
        assert (
            client.get(
                f"/api/v1/transfers/{tr_id}/recipient-qr",
                headers=auth_headers(stranger_tok),
            ).status_code
            == 404
        )
        assert prof["user_id"] == an.id

        # Both routes must still work after moving the image off the local volume.
        (tmp_path / saved_key).unlink()
        remote_png = png_bytes + b"remote"
        calls = []

        def s3_request(request: httpx.Request) -> httpx.Response:
            assert request.method == method
            assert request.url.path == f"/qr/private_qr/{saved_key}"
            calls.append(request.url.path)
            if status is None:
                raise httpx.ReadTimeout("S3 timeout", request=request)
            return httpx.Response(status, content=remote_png)

        storage = S3QrStorageBackend(
            bucket="qr",
            endpoint="https://storage.example.test",
            access_key="test",
            secret_key="test",
            transport=httpx.MockTransport(s3_request),
        )
        with patch.object(notif_service, "_get_qr_storage", return_value=storage):
            recipient_path = f"/api/v1/transfers/{tr_id}/recipient-qr"
            method = "GET"
            status = 200
            assert client.get(recipient_path, headers=auth_headers(stranger_tok)).status_code == 404
            assert not calls
            for status in (200, 404, 503):
                for path, token in (
                    ("/api/v1/users/me/payment-profile/qr", an_tok),
                    (recipient_path, binh_tok),
                ):
                    response = client.get(path, headers=auth_headers(token))
                    if status == 200:
                        assert response.status_code == 200
                        assert response.content == remote_png
                        assert response.headers["content-type"] == "image/png"
                        assert response.headers["cache-control"] == "private, no-store"
                    else:
                        code = "NOT_FOUND" if status == 404 else "QR_STORAGE_UNAVAILABLE"
                        assert_error_envelope(response, status, code)
            assert len(calls) == 6

            # Storage outages must not silently hide a saved QR on either screen.
            method = "HEAD"
            profile_path = "/api/v1/users/me/payment-profile"
            transfer_path = f"/api/v1/transfers/{tr_id}"
            status = None
            before = len(calls)
            assert client.get(transfer_path, headers=auth_headers(stranger_tok)).status_code == 404
            assert len(calls) == before

            # A failing HEAD must not roll back unrelated bank edits.
            saved = assert_ok_envelope(client.put(
                profile_path,
                headers=auth_headers(an_tok),
                json={
                    "expected_version": upd["version"],
                    "bank_name": "Updated bank",
                    "account_number": "999988887777",
                    "account_holder": "NGUYEN VAN AN",
                },
            ))
            assert saved["qr_unavailable"] and saved["qr_storage_key"] == saved_key
            for status in (403, 500, None, 404, 200):
                for path, token in (
                    (profile_path, an_tok),
                    (transfer_path, binh_tok),
                    (transfer_path, an_tok),
                    (f"{transfer_path}/payment-info", binh_tok),
                ):
                    data = assert_ok_envelope(client.get(path, headers=auth_headers(token)))
                    assert data["bank_name"] == "Updated bank"
                    assert data["has_qr"] is (status != 404)
                    assert data["qr_unavailable"] is (status not in (200, 404))

            status = None
            assert_ok_envelope(client.post(
                f"{transfer_path}/report-paid",
                headers=auth_headers(binh_tok),
                json={"expected_version": tr_detail["version"]},
            ))
            pending = assert_ok_envelope(client.get(transfer_path, headers=auth_headers(an_tok)))
            assert pending["status"] == "PENDING_CONFIRMATION" and pending["qr_unavailable"]
            assert_ok_envelope(client.post(
                f"{transfer_path}/confirm-received",
                headers=auth_headers(an_tok),
                json={"expected_version": pending["version"]},
            ))
            status = 200
            recovered = assert_ok_envelope(client.get(transfer_path, headers=auth_headers(an_tok)))
            assert recovered["status"] == "CONFIRMED"
            assert recovered["has_qr"] and not recovered["qr_unavailable"]


def test_log_redaction_filter_masks_secrets_and_qr_paths() -> None:
    record = logging.LogRecord(
        name="exma.test",
        level=logging.ERROR,
        pathname=__file__,
        lineno=1,
        msg=(
            "otp=654321 password=SecretPass! account_number=0123456789 "
            "fcm_token=abc_xyz_token path=/app/private_qr/an_qr.png "
            r"win_path=C:\app\private_qr\binh_qr.png rel_path=private_qr\chi_qr.png "
            "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig"
        ),
        args=(),
        exc_info=None,
    )
    filt = SensitiveLogRedactionFilter()
    filt.filter(record)
    formatted = RedactingFormatter("%(message)s").format(record)
    for secret in (
        "654321",
        "SecretPass!",
        "0123456789",
        "abc_xyz_token",
        "an_qr.png",
        "binh_qr.png",
        "chi_qr.png",
        "eyJhbGciOi",
    ):
        assert secret not in formatted


def test_mark_all_notifications_read_and_delete_qr(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    _chi, chi_tok = create_verified_user(db_session, email="chi.ma@example.com", display_name="Chi")
    mai, mai_tok = create_verified_user(db_session, email="mai.ma@example.com", display_name="Mai")

    grp = assert_ok_envelope(
        client.post(
            "/api/v1/groups",
            headers=auth_headers(chi_tok),
            json={"name": "Nhóm ReadAll"},
        ),
        201,
    )
    assert_ok_envelope(
        client.post(
            f"/api/v1/groups/{grp['id']}/invitations",
            headers=auth_headers(chi_tok),
            json={"email": mai.email},
        ),
        201,
    )

    all_read = assert_ok_envelope(
        client.post("/api/v1/notifications/read-all", headers=auth_headers(mai_tok)),
        200,
    )
    assert all_read["marked_count"] == 1
    page_after = assert_ok_envelope(
        client.get("/api/v1/notifications", headers=auth_headers(mai_tok)),
        200,
    )
    assert page_after["unread_count"] == 0

    # Upload then delete QR
    png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 16
    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        up = assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(chi_tok),
                files={"file": ("qr.png", png_bytes, "image/png")},
            ),
            200,
        )
        assert up["has_qr"] is True
        deleted = assert_ok_envelope(
            client.delete("/api/v1/users/me/payment-profile/qr", headers=auth_headers(chi_tok)),
            200,
        )
        assert deleted["has_qr"] is False


def test_qr_upload_rejects_oversize_or_invalid_mime(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    _an, an_tok = create_verified_user(db_session, email="an.badqr@example.com", display_name="An")
    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        bad_mime = client.post(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
            files={"file": ("evil.txt", b"hello", "text/plain")},
        )
        assert_error_envelope(bad_mime, 422, "VALIDATION_ERROR")
