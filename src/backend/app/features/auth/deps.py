"""JWT authentication dependencies for FastAPI."""

from __future__ import annotations

import jwt
from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError
from app.database import get_db
from app.features.auth.email_adapter import EmailSender, get_email_sender
from app.models import User


def get_email_adapter() -> EmailSender:
    """Dependency cung cấp EmailSender theo môi trường."""
    return get_email_sender(settings.app_env)


def _extract_bearer_token(request: Request) -> str:
    auth_header = request.headers.get("Authorization")
    if not auth_header:
        raise AppError(
            status_code=401,
            code="UNAUTHORIZED",
            message="Thiếu header Authorization.",
        )

    parts = auth_header.split(" ", 1)
    if len(parts) != 2 or parts[0].lower() != "bearer" or not parts[1].strip():
        raise AppError(
            status_code=401,
            code="UNAUTHORIZED",
            message="Định dạng Authorization Bearer token không hợp lệ.",
        )
    return parts[1].strip()


def get_current_user(
    request: Request,
    db: Session = Depends(get_db),
) -> User:
    """Giải mã JWT HS256 và trả về User hiện tại đã xác minh."""
    token = _extract_bearer_token(request)

    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=["HS256"])
    except jwt.ExpiredSignatureError:
        raise AppError(
            status_code=401,
            code="TOKEN_EXPIRED",
            message="Phiên đăng nhập đã hết hạn.",
        )
    except jwt.InvalidTokenError:
        raise AppError(
            status_code=401,
            code="UNAUTHORIZED",
            message="Token không hợp lệ.",
        )

    user_id = payload.get("sub")
    if not user_id or not isinstance(user_id, str):
        raise AppError(
            status_code=401,
            code="UNAUTHORIZED",
            message="Token thiếu thông tin định danh người dùng.",
        )

    user = db.get(User, user_id)
    if user is None or not user.is_verified:
        raise AppError(
            status_code=401,
            code="UNAUTHORIZED",
            message="Tài khoản không tồn tại hoặc chưa được xác minh.",
        )

    return user
