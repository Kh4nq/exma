"""Safe path resolution guard and pluggable QR image storage backends (HD06 §3.4, DP-SYS2)."""

from __future__ import annotations

import hashlib
import hmac
import logging
import re
from datetime import UTC, datetime
from pathlib import Path
from typing import Protocol
from urllib.parse import quote, urlsplit

import httpx

from app.config import settings
from app.core.errors import AppError

_SAFE_KEY_RE = re.compile(r"^[A-Za-z0-9._-]+\.(?:png|jpg|jpeg)$")
logger = logging.getLogger(__name__)


def validate_safe_qr_key(storage_key: str) -> str:
    """Validate and return a clean QR filename, rejecting path traversal characters."""
    if (
        not storage_key
        or "\x00" in storage_key
        or "/" in storage_key
        or "\\" in storage_key
        or ".." in storage_key
        or ":" in storage_key
    ):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Khóa lưu trữ ảnh QR không hợp lệ.",
        )

    clean_key = storage_key.strip()
    if Path(clean_key).name != clean_key or not _SAFE_KEY_RE.match(clean_key):
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Tên tệp ảnh QR không hợp lệ.",
        )
    return clean_key


def resolve_safe_qr_path(storage_key: str, base_dir: Path) -> Path:
    """Resolve storage_key inside base_dir, strictly rejecting path traversal."""
    clean_key = validate_safe_qr_key(storage_key)
    base_resolved = base_dir.resolve()
    target = (base_resolved / clean_key).resolve()
    if not target.is_relative_to(base_resolved) or target == base_resolved:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Đường dẫn ảnh QR vượt ngoài thư mục an toàn.",
        )
    return target


class QrStorageBackend(Protocol):
    """Abstract storage backend for private QR image blobs."""

    def put_bytes(self, storage_key: str, content: bytes, content_type: str) -> None: ...

    def get_bytes(self, storage_key: str) -> bytes | None: ...

    def delete(self, storage_key: str) -> None: ...

    def exists(self, storage_key: str) -> bool: ...


class LocalQrStorageBackend:
    """Filesystem/Persistent-Volume QR storage guarded against path traversal."""

    def __init__(self, base_dir: Path) -> None:
        self.base_dir = base_dir

    def put_bytes(self, storage_key: str, content: bytes, content_type: str) -> None:
        self.base_dir.mkdir(parents=True, exist_ok=True)
        target = resolve_safe_qr_path(storage_key, self.base_dir)
        target.write_bytes(content)

    def get_bytes(self, storage_key: str) -> bytes | None:
        target = resolve_safe_qr_path(storage_key, self.base_dir)
        if not target.is_file():
            return None
        return target.read_bytes()

    def delete(self, storage_key: str) -> None:
        target = resolve_safe_qr_path(storage_key, self.base_dir)
        if target.is_file():
            target.unlink(missing_ok=True)

    def exists(self, storage_key: str) -> bool:
        try:
            target = resolve_safe_qr_path(storage_key, self.base_dir)
        except AppError:
            return False
        return target.is_file()


def _hmac_sha256(key: bytes, msg: str) -> bytes:
    return hmac.new(key, msg.encode("utf-8"), hashlib.sha256).digest()


class S3QrStorageBackend:
    """Minimal S3-compatible (Cloudflare R2 / AWS S3 / Supabase S3) backend using httpx + SigV4."""

    def __init__(
        self,
        *,
        bucket: str,
        endpoint: str,
        access_key: str,
        secret_key: str,
        region: str = "auto",
        key_prefix: str = "private_qr",
        timeout_seconds: float = 10.0,
        transport: httpx.BaseTransport | None = None,
    ) -> None:
        self.bucket = bucket.strip().strip("/")
        self.endpoint = endpoint.strip().rstrip("/")
        self.access_key = access_key.strip()
        self.secret_key = secret_key.strip()
        self.region = (region or "auto").strip()
        self.key_prefix = key_prefix.strip().strip("/")
        self.timeout_seconds = timeout_seconds
        self._transport = transport

    def _object_url(self, storage_key: str) -> str:
        clean_key = validate_safe_qr_key(storage_key)
        object_key = f"{self.key_prefix}/{clean_key}" if self.key_prefix else clean_key
        return f"{self.endpoint}/{self.bucket}/{object_key}"

    def _sign_headers(
        self,
        *,
        method: str,
        url: str,
        body: bytes = b"",
        content_type: str | None = None,
        now: datetime | None = None,
    ) -> dict[str, str]:
        ts = (now or datetime.now(UTC)).astimezone(UTC)
        amz_date = ts.strftime("%Y%m%dT%H%M%SZ")
        date_stamp = ts.strftime("%Y%m%d")
        parsed = urlsplit(url)
        canonical_uri = quote(parsed.path or "/", safe="/-_.~")
        payload_hash = hashlib.sha256(body).hexdigest()

        headers_to_sign: dict[str, str] = {
            "host": parsed.netloc,
            "x-amz-content-sha256": payload_hash,
            "x-amz-date": amz_date,
        }
        if content_type:
            headers_to_sign["content-type"] = content_type

        sorted_keys = sorted(headers_to_sign.keys())
        canonical_headers = "".join(f"{k}:{headers_to_sign[k].strip()}\n" for k in sorted_keys)
        signed_headers = ";".join(sorted_keys)

        canonical_request = (
            f"{method.upper()}\n"
            f"{canonical_uri}\n"
            "\n"
            f"{canonical_headers}\n"
            f"{signed_headers}\n"
            f"{payload_hash}"
        )
        credential_scope = f"{date_stamp}/{self.region}/s3/aws4_request"
        canonical_hash = hashlib.sha256(canonical_request.encode()).hexdigest()
        string_to_sign = (
            "AWS4-HMAC-SHA256\n"
            f"{amz_date}\n"
            f"{credential_scope}\n"
            f"{canonical_hash}"
        )

        k_date = _hmac_sha256(f"AWS4{self.secret_key}".encode(), date_stamp)
        k_region = _hmac_sha256(k_date, self.region)
        k_service = _hmac_sha256(k_region, "s3")
        k_signing = _hmac_sha256(k_service, "aws4_request")
        signature = hmac.new(
            k_signing, string_to_sign.encode("utf-8"), hashlib.sha256
        ).hexdigest()

        out_headers = dict(headers_to_sign)
        out_headers["authorization"] = (
            f"AWS4-HMAC-SHA256 Credential={self.access_key}/{credential_scope}, "
            f"SignedHeaders={signed_headers}, Signature={signature}"
        )
        return out_headers

    def _request(
        self,
        method: str,
        storage_key: str,
        *,
        body: bytes = b"",
        content_type: str | None = None,
    ) -> httpx.Response:
        url = self._object_url(storage_key)
        headers = self._sign_headers(
            method=method,
            url=url,
            body=body,
            content_type=content_type,
        )
        client_kwargs: dict = {"timeout": self.timeout_seconds}
        if self._transport is not None:
            client_kwargs["transport"] = self._transport
        with httpx.Client(**client_kwargs) as client:
            return client.request(
                method,
                url,
                headers=headers,
                content=body if body else None,
            )

    def put_bytes(self, storage_key: str, content: bytes, content_type: str) -> None:
        try:
            resp = self._request("PUT", storage_key, body=content, content_type=content_type)
        except httpx.HTTPError as exc:
            logger.warning("S3 QR PUT failed key=%s err=%s", storage_key, exc)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể lưu ảnh QR lúc này. Vui lòng thử lại.",
            ) from exc
        if resp.status_code >= 300:
            logger.warning("S3 QR PUT status=%s key=%s", resp.status_code, storage_key)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể lưu ảnh QR lúc này. Vui lòng thử lại.",
            )

    def get_bytes(self, storage_key: str) -> bytes | None:
        try:
            resp = self._request("GET", storage_key)
        except httpx.HTTPError as exc:
            logger.warning("S3 QR GET failed key=%s err=%s", storage_key, exc)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể tải ảnh QR lúc này. Vui lòng thử lại.",
            ) from exc
        if resp.status_code == 404:
            return None
        if resp.status_code >= 300:
            logger.warning("S3 QR GET status=%s key=%s", resp.status_code, storage_key)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể tải ảnh QR lúc này. Vui lòng thử lại.",
            )
        return resp.content

    def delete(self, storage_key: str) -> None:
        try:
            resp = self._request("DELETE", storage_key)
        except httpx.HTTPError as exc:
            logger.warning("S3 QR DELETE failed key=%s err=%s", storage_key, exc)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể xóa ảnh QR lúc này. Vui lòng thử lại.",
            ) from exc
        if resp.status_code not in (200, 204, 404):
            logger.warning("S3 QR DELETE status=%s key=%s", resp.status_code, storage_key)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể xóa ảnh QR lúc này. Vui lòng thử lại.",
            )

    def exists(self, storage_key: str) -> bool:
        try:
            validate_safe_qr_key(storage_key)
        except AppError:
            return False
        try:
            resp = self._request("HEAD", storage_key)
        except httpx.HTTPError as exc:
            logger.warning("S3 QR HEAD failed: %s", type(exc).__name__)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể kiểm tra ảnh QR lúc này. Vui lòng thử lại.",
            ) from exc
        if resp.status_code == 404:
            return False
        if resp.status_code != 200:
            logger.warning("S3 QR HEAD status=%s", resp.status_code)
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Không thể kiểm tra ảnh QR lúc này. Vui lòng thử lại.",
            )
        return True


def get_qr_storage_backend(*, local_base_dir: Path | None = None) -> QrStorageBackend:
    """Return the configured QR storage backend (local volume or S3-compatible)."""
    backend = (settings.qr_storage_backend or "local").strip().lower()
    if backend == "local":
        return LocalQrStorageBackend(local_base_dir or Path(settings.private_qr_dir))
    if backend == "s3":
        if not (
            settings.qr_s3_bucket.strip()
            and settings.qr_s3_endpoint.strip()
            and settings.qr_s3_access_key.strip()
            and settings.qr_s3_secret_key.strip()
        ):
            raise AppError(
                status_code=503,
                code="QR_STORAGE_UNAVAILABLE",
                message="Chưa cấu hình đầy đủ lưu trữ ảnh QR trên S3/R2.",
            )
        return S3QrStorageBackend(
            bucket=settings.qr_s3_bucket,
            endpoint=settings.qr_s3_endpoint,
            access_key=settings.qr_s3_access_key,
            secret_key=settings.qr_s3_secret_key,
            region=settings.qr_s3_region,
            key_prefix=settings.qr_s3_key_prefix,
            timeout_seconds=settings.qr_s3_timeout_seconds,
        )
    raise ValueError(f"Unsupported QR_STORAGE_BACKEND: {backend!r}")
