"""Unit tests for Cloud DB URL normalization, PgBouncer safety, and QrStorageBackend (DP-SYS2)."""

from __future__ import annotations

import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

import httpx

from app.config import Settings, normalize_database_url
from app.core.envelope import AppError
from app.core.qr_storage import (
    LocalQrStorageBackend,
    S3QrStorageBackend,
    get_qr_storage_backend,
)
from app.database import build_engine_kwargs, is_pgbouncer_url


class CloudDatabaseConfigTests(unittest.TestCase):
    def test_normalize_database_url_prefixes_and_sslmode(self) -> None:
        self.assertEqual(
            normalize_database_url("  postgres://user:pass@db.example.com:5432/exma  "),
            "postgresql://user:pass@db.example.com:5432/exma",
        )
        self.assertEqual(
            normalize_database_url(
                "postgres://user:pass@db.example.com:5432/exma",
                ssl_require=True,
            ),
            "postgresql://user:pass@db.example.com:5432/exma?sslmode=require",
        )
        self.assertEqual(
            normalize_database_url(
                "postgresql+psycopg2://user:pass@db.example.com:5432/exma?sslmode=verify-full",
                ssl_require=True,
            ),
            "postgresql+psycopg2://user:pass@db.example.com:5432/exma?sslmode=verify-full",
        )

    def test_settings_auto_normalizes_database_url(self) -> None:
        s = Settings(
            _env_file=None,
            database_url="postgres://exma:pw@host:5432/db",
            database_ssl_require=True,
        )
        self.assertEqual(s.database_url, "postgresql://exma:pw@host:5432/db?sslmode=require")

    def test_pgbouncer_detection_and_engine_kwargs(self) -> None:
        direct_url = "postgresql://exma:pw@db.example.com:5432/exma"
        self.assertFalse(is_pgbouncer_url(direct_url))
        direct_kwargs, apply_on_connect = build_engine_kwargs(direct_url)
        self.assertFalse(apply_on_connect)
        self.assertIn("options", direct_kwargs["connect_args"])

        pooler_urls = [
            "postgresql://exma:pw@aws-0-ap-southeast-1.pooler.supabase.com:6543/postgres",
            "postgresql://exma:pw@db.example.com:5432/exma?pgbouncer=true",
        ]
        for pooler_url in pooler_urls:
            self.assertTrue(is_pgbouncer_url(pooler_url))
            kwargs, hook = build_engine_kwargs(pooler_url)
            self.assertTrue(hook)
            self.assertNotIn("options", kwargs["connect_args"])

        forced_kwargs, forced_hook = build_engine_kwargs(direct_url, pgbouncer_safe=True)
        self.assertTrue(forced_hook)
        self.assertNotIn("options", forced_kwargs["connect_args"])


class LocalQrStorageBackendTests(unittest.TestCase):
    def test_roundtrip_persistence_across_instances_and_traversal_guard(self) -> None:
        with TemporaryDirectory() as tmp:
            base = Path(tmp) / "private_qr"
            writer = LocalQrStorageBackend(base)
            payload = b"\x89PNG\r\n\x1a\nfakeqr"
            writer.put_bytes("user_01.png", payload, "image/png")

            # Simulate container restart / redeploy reading the same persistent volume
            reader = LocalQrStorageBackend(base)
            self.assertTrue(reader.exists("user_01.png"))
            self.assertEqual(reader.get_bytes("user_01.png"), payload)

            reader.delete("user_01.png")
            self.assertFalse(reader.exists("user_01.png"))
            self.assertIsNone(reader.get_bytes("user_01.png"))

            self.assertFalse(reader.exists("../escape.png"))
            with self.assertRaises(AppError):
                reader.put_bytes("../escape.png", payload, "image/png")


class S3QrStorageBackendTests(unittest.TestCase):
    def _build_mock_s3(
        self,
        store: dict[str, tuple[bytes, str]],
        recorded: list[httpx.Request],
        *,
        endpoint: str = "https://proj.supabase.co/storage/v1/s3",
        fail_status: int | None = None,
    ) -> S3QrStorageBackend:
        def handler(request: httpx.Request) -> httpx.Response:
            recorded.append(request)
            if fail_status is not None:
                return httpx.Response(fail_status)
            key = request.url.path
            if request.method == "PUT":
                store[key] = (request.content, request.headers.get("content-type", ""))
                return httpx.Response(200)
            if request.method == "HEAD":
                return httpx.Response(200 if key in store else 404)
            if request.method == "GET":
                if key not in store:
                    return httpx.Response(404)
                body, ctype = store[key]
                return httpx.Response(200, content=body, headers={"content-type": ctype})
            if request.method == "DELETE":
                store.pop(key, None)
                return httpx.Response(204)
            return httpx.Response(405)

        return S3QrStorageBackend(
            bucket="exma-qr",
            endpoint=endpoint,
            access_key="AKIA_TEST",
            secret_key="SECRET_TEST_KEY",
            region="ap-southeast-1",
            key_prefix="private_qr",
            transport=httpx.MockTransport(handler),
        )

    def test_s3_put_exists_get_delete_across_redeploy_and_sigv4_headers(self) -> None:
        store: dict[str, tuple[bytes, str]] = {}
        recorded: list[httpx.Request] = []
        writer = self._build_mock_s3(store, recorded)
        payload = b"\x89PNG\r\n\x1a\nredeployqr"

        writer.put_bytes("user_02.png", payload, "image/png")

        # Fresh instance simulates a new container after Cloud redeploy
        reader = self._build_mock_s3(store, recorded)
        self.assertTrue(reader.exists("user_02.png"))
        self.assertEqual(reader.get_bytes("user_02.png"), payload)

        put_req = recorded[0]
        self.assertEqual(put_req.url.path, "/storage/v1/s3/exma-qr/private_qr/user_02.png")
        auth = put_req.headers.get("authorization", "")
        self.assertTrue(auth.startswith("AWS4-HMAC-SHA256 "))
        self.assertIn("SignedHeaders=content-type;host;x-amz-content-sha256;x-amz-date", auth)
        self.assertIn("x-amz-date", put_req.headers)
        self.assertIn("x-amz-content-sha256", put_req.headers)

        reader.delete("user_02.png")
        self.assertFalse(reader.exists("user_02.png"))
        self.assertIsNone(reader.get_bytes("user_02.png"))

    def test_s3_error_handling_and_key_validation(self) -> None:
        store: dict[str, tuple[bytes, str]] = {}
        recorded: list[httpx.Request] = []
        broken = self._build_mock_s3(store, recorded, fail_status=500)

        with self.assertRaises(AppError) as err:
            broken.put_bytes("user_03.png", b"data", "image/png")
        self.assertEqual(err.exception.status_code, 503)
        self.assertEqual(err.exception.code, "QR_STORAGE_UNAVAILABLE")

        self.assertFalse(broken.exists("user_03.png"))

        # Traversal keys must be rejected before issuing HTTP requests
        recorded.clear()
        self.assertFalse(broken.exists("../bad.png"))
        with self.assertRaises(AppError) as bad_key_err:
            broken.get_bytes("../bad.png")
        self.assertEqual(bad_key_err.exception.status_code, 422)
        self.assertEqual(recorded, [])

    def test_factory_selection_and_validation(self) -> None:
        local_settings = Settings(_env_file=None, qr_storage_backend="local", private_qr_dir="/tmp/qr")
        with patch("app.core.qr_storage.settings", local_settings):
            self.assertIsInstance(get_qr_storage_backend(), LocalQrStorageBackend)

        s3_settings = Settings(
            _env_file=None,
            qr_storage_backend="s3",
            qr_s3_bucket="bkt",
            qr_s3_endpoint="https://r2.example.com",
            qr_s3_access_key="ak",
            qr_s3_secret_key="sk",
        )
        with patch("app.core.qr_storage.settings", s3_settings):
            self.assertIsInstance(get_qr_storage_backend(), S3QrStorageBackend)

        incomplete_s3 = Settings(_env_file=None, qr_storage_backend="s3", qr_s3_bucket="bkt")
        with (
            patch("app.core.qr_storage.settings", incomplete_s3),
            self.assertRaises(AppError) as err,
        ):
            get_qr_storage_backend()
        self.assertEqual(err.exception.code, "QR_STORAGE_UNAVAILABLE")

        bad_backend = Settings(_env_file=None, qr_storage_backend="ftp")
        with (
            patch("app.core.qr_storage.settings", bad_backend),
            self.assertRaises(ValueError),
        ):
            get_qr_storage_backend()


if __name__ == "__main__":
    unittest.main()
