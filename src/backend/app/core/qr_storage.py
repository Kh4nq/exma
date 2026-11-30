"""Safe path resolution guard for private QR image storage (HD06 §3.4)."""

from __future__ import annotations

import re
from pathlib import Path

from app.core.errors import AppError

_SAFE_KEY_RE = re.compile(r"^[A-Za-z0-9._-]+\.(?:png|jpg|jpeg)$")


def resolve_safe_qr_path(storage_key: str, base_dir: Path) -> Path:
    """Resolve storage_key inside base_dir, strictly rejecting path traversal."""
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

    base_resolved = base_dir.resolve()
    target = (base_resolved / clean_key).resolve()
    if not target.is_relative_to(base_resolved) or target == base_resolved:
        raise AppError(
            status_code=422,
            code="VALIDATION_ERROR",
            message="Đường dẫn ảnh QR vượt ngoài thư mục an toàn.",
        )
    return target
