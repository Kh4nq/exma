"""Unit tests for Cloud DB URL normalization, PgBouncer safety, and QrStorageBackend (DP-SYS2)."""

from __future__ import annotations

import os
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

import httpx
import psycopg2
import yaml
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.config import Settings, has_pgbouncer_query_param, normalize_database_url
from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.qr_storage import (
    LocalQrStorageBackend,
    S3QrStorageBackend,
    get_qr_storage_backend,
)
from app.database import (
    _set_pgbouncer_timeouts,
    build_engine_kwargs,
    get_db,
    is_pgbouncer_url,
)
from app.features.auth.service import make_password_hash
from app.features.notifications import service as notif_service
from app.main import app
from app.models import PaymentProfile, User

REPO_ROOT = Path(__file__).resolve().parents[3]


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

    def test_pgbouncer_query_param_stripped_and_flag_enabled(self) -> None:
        raw_url = (
            "postgres://exma:pw@127.0.0.1:1/exma"
            "?pgbouncer=true&connection_limit=5&sslmode=require"
        )
        self.assertTrue(has_pgbouncer_query_param(raw_url))
        normalized = normalize_database_url(raw_url)
        self.assertEqual(
            normalized,
            "postgresql://exma:pw@127.0.0.1:1/exma?connection_limit=5&sslmode=require",
        )
        self.assertNotIn("pgbouncer", normalized.lower())

        s = Settings(_env_file=None, database_url=raw_url)
        self.assertTrue(s.database_pgbouncer_safe)
        self.assertNotIn("pgbouncer", s.database_url.lower())
        self.assertTrue(s.database_url.startswith("postgresql://"))

        # Confirm psycopg2 rejects the raw ?pgbouncer=true DSN (URI query param or keyword option)
        # while our normalized DSN parses cleanly and only fails at TCP connect.
        with self.assertRaises(psycopg2.ProgrammingError) as raw_err:
            psycopg2.connect(raw_url, connect_timeout=1)
        self.assertIn("pgbouncer", str(raw_err.exception).lower())
        self.assertRegex(
            str(raw_err.exception),
            r"invalid (?:URI query parameter|connection option)",
        )

        norm_for_psycopg2 = normalize_database_url(
            "postgres://exma:pw@127.0.0.1:1/exma?pgbouncer=true"
        )
        with self.assertRaises(psycopg2.OperationalError) as norm_err:
            psycopg2.connect(norm_for_psycopg2, connect_timeout=1)
        self.assertNotIn("invalid URI query parameter", str(norm_err.exception))
        self.assertNotIn("invalid connection option", str(norm_err.exception))

    def test_set_pgbouncer_timeouts_commit_rollback_and_autocommit(self) -> None:
        class _FakeCursor:
            def __init__(self, fail: bool = False) -> None:
                self.commands: list[str] = []
                self.fail = fail
                self.closed = False

            def execute(self, sql: str) -> None:
                self.commands.append(sql)
                if self.fail:
                    raise psycopg2.OperationalError("SET not allowed")

            def close(self) -> None:
                self.closed = True

        class _FakeConn:
            def __init__(self, *, autocommit: bool = False, fail: bool = False) -> None:
                self.autocommit = autocommit
                self.cursor_obj = _FakeCursor(fail=fail)
                self.commits = 0
                self.rollbacks = 0

            def cursor(self) -> _FakeCursor:
                return self.cursor_obj

            def commit(self) -> None:
                self.commits += 1

            def rollback(self) -> None:
                self.rollbacks += 1

        ok_conn = _FakeConn(autocommit=False, fail=False)
        _set_pgbouncer_timeouts(ok_conn, None)
        self.assertEqual(len(ok_conn.cursor_obj.commands), 2)
        self.assertEqual(ok_conn.commits, 1)
        self.assertEqual(ok_conn.rollbacks, 0)
        self.assertTrue(ok_conn.cursor_obj.closed)

        err_conn = _FakeConn(autocommit=False, fail=True)
        _set_pgbouncer_timeouts(err_conn, None)
        self.assertEqual(err_conn.commits, 0)
        self.assertEqual(err_conn.rollbacks, 1)
        self.assertTrue(err_conn.cursor_obj.closed)

        auto_conn = _FakeConn(autocommit=True, fail=False)
        _set_pgbouncer_timeouts(auto_conn, None)
        self.assertEqual(auto_conn.commits, 0)
        self.assertEqual(auto_conn.rollbacks, 0)
        self.assertTrue(auto_conn.cursor_obj.closed)

    def test_settings_commit_sha_and_health_endpoint(self) -> None:
        with patch.dict(
            os.environ,
            {"APP_COMMIT_SHA": "", "RENDER_GIT_COMMIT": "abcdef1234567890"},
            clear=False,
        ):
            s = Settings(_env_file=None, app_commit_sha="")
        self.assertEqual(s.app_commit_sha, "abcdef1234567890")

        class _FakeDb:
            def execute(self, _stmt) -> None:
                return None

        def _override_db():
            yield _FakeDb()

        patched_settings = Settings(_env_file=None, app_commit_sha="deadbeef123456")
        app.dependency_overrides[get_db] = _override_db
        try:
            with (
                patch("app.main.settings", patched_settings),
                TestClient(app) as client,
            ):
                res = client.get("/health")
                self.assertEqual(res.status_code, 200)
                data = res.json()["data"]
                self.assertEqual(data["status"], "ok")
                self.assertEqual(data["commit_sha"], "deadbeef123456")
        finally:
            app.dependency_overrides.clear()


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

    def test_s3_head_distinguishes_missing_from_unavailable(self) -> None:
        for status in (200, 404, 403, 500, 503):
            with self.subTest(status=status):
                storage = self._build_mock_s3({}, [], fail_status=status)
                if status in (200, 404):
                    self.assertIs(storage.exists("user_03.png"), status == 200)
                else:
                    with self.assertRaises(AppError) as err:
                        storage.exists("user_03.png")
                    self.assertEqual(err.exception.status_code, 503)
                    self.assertEqual(err.exception.code, "QR_STORAGE_UNAVAILABLE")

    def test_s3_head_timeout_is_unavailable(self) -> None:
        storage = self._build_mock_s3({}, [])
        with patch.object(storage, "_request", side_effect=httpx.ReadTimeout("timeout")):
            with self.assertRaises(AppError) as err:
                storage.exists("user_03.png")
            self.assertEqual(err.exception.status_code, 503)
            self.assertEqual(err.exception.code, "QR_STORAGE_UNAVAILABLE")

    def test_s3_error_handling_and_key_validation(self) -> None:
        store: dict[str, tuple[bytes, str]] = {}
        recorded: list[httpx.Request] = []
        broken = self._build_mock_s3(store, recorded, fail_status=500)

        with self.assertRaises(AppError) as err:
            broken.put_bytes("user_03.png", b"data", "image/png")
        self.assertEqual(err.exception.status_code, 503)
        self.assertEqual(err.exception.code, "QR_STORAGE_UNAVAILABLE")

        # Traversal keys must be rejected before issuing HTTP requests
        recorded.clear()
        self.assertFalse(broken.exists("../bad.png"))
        with self.assertRaises(AppError) as bad_key_err:
            broken.get_bytes("../bad.png")
        self.assertEqual(bad_key_err.exception.status_code, 422)
        self.assertEqual(recorded, [])

        # Delete failures MUST raise 503 so callers preserve qr_storage_key for retry
        with self.assertRaises(AppError) as del_http_err:
            broken.delete("user_03.png")
        self.assertEqual(del_http_err.exception.status_code, 503)
        self.assertEqual(del_http_err.exception.code, "QR_STORAGE_UNAVAILABLE")

        def conn_err_handler(_request: httpx.Request) -> httpx.Response:
            raise httpx.ConnectError("network down")

        offline_s3 = S3QrStorageBackend(
            bucket="exma-qr",
            endpoint="https://proj.supabase.co/storage/v1/s3",
            access_key="AKIA_TEST",
            secret_key="SECRET_TEST_KEY",
            transport=httpx.MockTransport(conn_err_handler),
        )
        with self.assertRaises(AppError) as del_net_err:
            offline_s3.delete("user_03.png")
        self.assertEqual(del_net_err.exception.status_code, 503)
        self.assertEqual(del_net_err.exception.code, "QR_STORAGE_UNAVAILABLE")

        for ok_status in (200, 204, 404):
            def ok_handler(_request: httpx.Request, status: int = ok_status) -> httpx.Response:
                return httpx.Response(status)

            ok_s3 = S3QrStorageBackend(
                bucket="exma-qr",
                endpoint="https://proj.supabase.co/storage/v1/s3",
                access_key="AKIA_TEST",
                secret_key="SECRET_TEST_KEY",
                transport=httpx.MockTransport(ok_handler),
            )
            ok_s3.delete("user_03.png")

    def test_delete_and_replace_qr_preserve_key_when_storage_delete_fails(self) -> None:
        engine = create_engine(
            "sqlite:///:memory:",
            connect_args={"check_same_thread": False},
            poolclass=StaticPool,
        )

        @event.listens_for(engine, "connect")
        def _register_collation(dbapi_conn, _record) -> None:
            dbapi_conn.create_collation("C", lambda a, b: (a > b) - (a < b))

        User.__table__.create(bind=engine)
        PaymentProfile.__table__.create(bind=engine)
        session_factory = sessionmaker(autocommit=False, autoflush=False, bind=engine)

        class _FlakyDeleteStorage:
            def __init__(self) -> None:
                self.blobs: dict[str, bytes] = {}
                self.fail_delete = True
                self.fail_delete_keys: set[str] | None = None
                self.fail_once: set[str] = set()
                self.delete_calls: list[str] = []

            def put_bytes(self, storage_key: str, content: bytes, _content_type: str) -> None:
                self.blobs[storage_key] = content

            def get_bytes(self, storage_key: str) -> bytes | None:
                return self.blobs.get(storage_key)

            def delete(self, storage_key: str) -> None:
                self.delete_calls.append(storage_key)
                should_fail = (
                    storage_key in self.fail_delete_keys
                    if self.fail_delete_keys is not None
                    else self.fail_delete
                )
                if should_fail or storage_key in self.fail_once:
                    self.fail_once.discard(storage_key)
                    raise AppError(
                        status_code=503,
                        code="QR_STORAGE_UNAVAILABLE",
                        message="Không thể xóa ảnh QR lúc này. Vui lòng thử lại.",
                    )
                self.blobs.pop(storage_key, None)

            def exists(self, storage_key: str) -> bool:
                return storage_key in self.blobs

        storage = _FlakyDeleteStorage()
        user_id = uuid7_str()
        old_key = f"{user_id}.png"
        new_key = f"{user_id}.jpg"
        storage.blobs[old_key] = b"\x89PNG\r\n\x1a\nold"

        db = session_factory()
        try:
            user = User(
                id=user_id,
                email="qr.retry@example.com",
                display_name="QR Retry",
                password_hash=make_password_hash("StrongPass!123"),
                is_verified=True,
            )
            profile = PaymentProfile(
                id=uuid7_str(),
                user_id=user_id,
                qr_storage_key=old_key,
                version=2,
            )
            db.add_all([user, profile])
            db.commit()

            with patch("app.features.notifications.service._get_qr_storage", return_value=storage):
                # Delete failure keeps qr_storage_key & version intact so caller can retry
                with self.assertRaises(AppError) as del_err:
                    notif_service.delete_my_qr_image(db, current_user=user)
                self.assertEqual(del_err.exception.status_code, 503)
                db.refresh(profile)
                self.assertEqual(profile.qr_storage_key, old_key)
                self.assertEqual(profile.version, 2)
                self.assertIn(old_key, storage.blobs)

                # Extension replacement (.png -> .jpg) when old PNG delete fails (503)
                # must clean up the newly uploaded JPEG and preserve old DB key & version.
                storage.delete_calls.clear()
                storage.fail_delete_keys = {old_key}
                with self.assertRaises(AppError) as rep_err:
                    notif_service.save_my_qr_image(
                        db,
                        current_user=user,
                        content=b"\xff\xd8\xff\xe0newjpg",
                        content_type="image/jpeg",
                    )
                self.assertEqual(rep_err.exception.status_code, 503)
                db.refresh(profile)
                self.assertEqual(profile.qr_storage_key, old_key)
                self.assertEqual(profile.version, 2)
                self.assertIn(old_key, storage.blobs)
                self.assertNotIn(new_key, storage.blobs)
                self.assertEqual(storage.delete_calls, [old_key, new_key])

                # Transient failure on the first rollback attempt recovers under the same lock.
                storage.delete_calls.clear()
                storage.fail_once.add(new_key)
                with self.assertRaises(AppError) as transient:
                    notif_service.save_my_qr_image(
                        db, current_user=user, content=b"retry", content_type="image/jpeg"
                    )
                self.assertEqual(transient.exception.status_code, 503)
                self.assertEqual(storage.delete_calls, [old_key, new_key, new_key])
                self.assertNotIn(new_key, storage.blobs)

                # Double failure (both old PNG delete and rollback JPEG cleanup fail):
                # still raises the original 503, attempts cleanup of new JPEG, and keeps DB key.
                storage.delete_calls.clear()
                storage.fail_delete_keys = {old_key, new_key}
                with self.assertRaises(AppError) as dbl_err:
                    notif_service.save_my_qr_image(
                        db,
                        current_user=user,
                        content=b"\xff\xd8\xff\xe0newjpg2",
                        content_type="image/jpeg",
                    )
                self.assertEqual(dbl_err.exception.status_code, 503)
                self.assertEqual(dbl_err.exception.code, "QR_STORAGE_UNAVAILABLE")
                db.refresh(profile)
                self.assertEqual(profile.qr_storage_key, old_key)
                self.assertEqual(profile.version, 2)
                self.assertEqual(storage.delete_calls, [old_key, new_key, new_key])
                self.assertIn(new_key, storage.blobs)

                # The orphan is still unavailable. Do not remove the live PNG first.
                db.rollback()
                storage.fail_delete_keys = {new_key}
                with self.assertRaises(AppError) as retry_err:
                    notif_service.delete_my_qr_image(db, current_user=user)
                self.assertEqual(retry_err.exception.status_code, 503)
                self.assertIn(old_key, storage.blobs)
                db.rollback()
                self.assertEqual(profile.qr_storage_key, old_key)
                self.assertEqual(profile.version, 2)

                # Once storage recovers, retrying delete succeeds and clears both keys.
                storage.fail_delete_keys = None
                storage.fail_delete = False
                out = notif_service.delete_my_qr_image(db, current_user=user)
                db.commit()
                self.assertFalse(out["has_qr"])
                self.assertIsNone(out["qr_storage_key"])
                self.assertNotIn(old_key, storage.blobs)
                self.assertEqual(storage.blobs, {})

                # Reverse direction: a new JPEG must survive a failed PNG replacement.
                notif_service.save_my_qr_image(
                    db, current_user=user, content=b"live", content_type="image/jpeg"
                )
                db.commit()
                storage.fail_delete = True
                with self.assertRaises(AppError):
                    notif_service.save_my_qr_image(
                        db, current_user=user, content=b"stale", content_type="image/png"
                    )
                db.rollback()
                storage.fail_delete = False
                # A second HEAD after deleting the old image could fail and roll back the new key.
                with patch.object(storage, "exists", side_effect=AssertionError("unexpected HEAD")):
                    out = notif_service.save_my_qr_image(
                        db, current_user=user, content=b"latest", content_type="image/png"
                    )
                self.assertTrue(out["has_qr"])
                db.commit()
                self.assertEqual(out["qr_storage_key"], old_key)
                self.assertEqual(storage.blobs, {old_key: b"latest"})
        finally:
            db.close()

    def test_workflows_enforce_jdk21_signing_sha_and_cron_retry(self) -> None:
        release_wf = yaml.safe_load(
            (REPO_ROOT / ".github/workflows/release-apk.yml").read_text(encoding="utf-8")
        )
        release_steps = release_wf["jobs"]["build-release-apk"]["steps"]
        java_step = next(s for s in release_steps if s.get("uses") == "actions/setup-java@v4")
        self.assertEqual(str(java_step["with"]["java-version"]), "21")
        inject_step = next(
            s for s in release_steps if "Keystore" in s.get("name", "")
        )
        self.assertIn("refs/tags/v*", inject_step["run"])
        self.assertIn("keytool -list", inject_step["run"])
        self.assertIn("EXMA_REQUIRE_RELEASE_SIGNING=true", inject_step["run"])

        ci_wf = yaml.safe_load(
            (REPO_ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")
        )
        deploy_job = ci_wf["jobs"]["deploy-backend"]
        self.assertEqual(deploy_job["env"]["EXPECTED_SHA"], "${{ github.sha }}")
        verify_step = next(
            s for s in deploy_job["steps"] if "commit SHA" in s.get("name", "")
        )
        self.assertIn("commit_sha", verify_step["run"])
        self.assertIn("EXPECTED_SHA", verify_step["run"])

        cron_wf = yaml.safe_load(
            (REPO_ROOT / ".github/workflows/cron-cleanup.yml").read_text(encoding="utf-8")
        )
        cron_run = cron_wf["jobs"]["cleanup"]["steps"][0]["run"]
        self.assertIn("--max-time 90", cron_run)
        self.assertIn("--retry", cron_run)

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
