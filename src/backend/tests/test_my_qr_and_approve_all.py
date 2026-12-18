"""PostgreSQL integration tests for GET /users/me/payment-profile/qr (BE-Q1)."""

from __future__ import annotations

from pathlib import Path
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from app.features.notifications import service as notif_service
from tests.conftest import (
    assert_error_envelope,
    assert_ok_envelope,
    auth_headers,
    create_verified_user,
)


def test_get_my_qr_requires_authentication(client: TestClient) -> None:
    resp = client.get("/api/v1/users/me/payment-profile/qr")
    assert resp.status_code == 401


def test_get_my_qr_returns_404_when_no_profile_or_no_qr(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    _, user_tok = create_verified_user(
        db_session, email="noqr@example.com", display_name="NoQR"
    )

    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        resp = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(user_tok),
        )
        assert_error_envelope(resp, 404, "NOT_FOUND")


def test_get_my_qr_returns_uploaded_png_jpeg_isolates_users_and_404_after_delete(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    _, an_tok = create_verified_user(
        db_session, email="an.myqr@example.com", display_name="An"
    )
    _, binh_tok = create_verified_user(
        db_session, email="binh.myqr@example.com", display_name="Bình"
    )

    png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32
    jpg_bytes = b"\xff\xd8\xff\xe0" + b"\x11" * 32

    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        up_png = assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.png", png_bytes, "image/png")},
            ),
            200,
        )
        assert up_png["has_qr"] is True

        got_png = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert got_png.status_code == 200
        assert got_png.content == png_bytes
        assert got_png.headers["content-type"].startswith("image/png")
        assert got_png.headers.get("cache-control") == "private, no-store"

        # Other user cannot read An's own QR via /users/me/payment-profile/qr
        other_resp = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(binh_tok),
        )
        assert_error_envelope(other_resp, 404, "NOT_FOUND")

        # Replacing PNG with JPEG serves the new JPEG bytes cleanly
        up_jpg = assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.jpg", jpg_bytes, "image/jpeg")},
            ),
            200,
        )
        assert up_jpg["has_qr"] is True

        got_jpg = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert got_jpg.status_code == 200
        assert got_jpg.content == jpg_bytes
        assert got_jpg.headers["content-type"].startswith("image/jpeg")

        # Deleting QR removes access and returns 404 afterwards
        del_resp = assert_ok_envelope(
            client.delete(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
            ),
            200,
        )
        assert del_resp["has_qr"] is False

        after_del = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert_error_envelope(after_del, 404, "NOT_FOUND")


def test_get_my_qr_returns_404_when_file_missing_on_disk(
    client: TestClient, db_session: Session, tmp_path: Path
) -> None:
    an, an_tok = create_verified_user(
        db_session, email="an.missingqr@example.com", display_name="AnMissing"
    )
    png_bytes = b"\x89PNG\r\n\x1a\n" + b"\x00" * 16

    with patch.object(notif_service, "PRIVATE_QR_DIR", tmp_path):
        assert_ok_envelope(
            client.post(
                "/api/v1/users/me/payment-profile/qr",
                headers=auth_headers(an_tok),
                files={"file": ("qr.png", png_bytes, "image/png")},
            ),
            200,
        )
        saved_file = tmp_path / f"{an.id}.png"
        assert saved_file.is_file()
        saved_file.unlink()

        resp = client.get(
            "/api/v1/users/me/payment-profile/qr",
            headers=auth_headers(an_tok),
        )
        assert_error_envelope(resp, 404, "NOT_FOUND")
