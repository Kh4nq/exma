"""Auth service — toàn bộ logic nghiệp vụ BE2 chuẩn HD04 §1."""

from __future__ import annotations

import hashlib
import logging
import secrets
from datetime import timedelta

import jwt
from passlib.context import CryptContext
from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError
from app.core.ids import uuid7_str
from app.core.time_utils import ensure_utc, to_utc_iso, utc_now
from app.models import DeviceToken, EmailChallenge, User

logger = logging.getLogger(__name__)

_pwd_ctx = CryptContext(schemes=["argon2", "bcrypt"], deprecated="auto")

OTP_TTL_SECONDS = 300          # 5 phút
OTP_COOLDOWN_SECONDS = 60      # cooldown gửi lại
OTP_MAX_ATTEMPTS = 5           # tối đa sai
JWT_EXPIRE_DAYS = 7


def _hash_password(plain: str) -> str:
    return _pwd_ctx.hash(plain)


def _verify_password(plain: str, hashed: str) -> bool:
    try:
        return _pwd_ctx.verify(plain, hashed)
    except (ValueError, TypeError):
        return False


def _hash_otp(code: str) -> str:
    """SHA-256 hex của mã OTP để lưu DB."""
    return hashlib.sha256(code.encode("utf-8")).hexdigest()


def _generate_otp() -> str:
    """Sinh mã OTP 6 chữ số ngẫu nhiên (hoặc DEMO_FIXED_OTP chỉ khi APP_ENV=development)."""
    fixed = settings.demo_fixed_otp.strip()
    if settings.app_env.lower() == "development" and len(fixed) == 6 and fixed.isdigit():
        return fixed
    return str(secrets.randbelow(1_000_000)).zfill(6)


def _mask_email(email: str) -> str:
    """Mask email per HD04 §1.1: an@example.com -> a***@example.com."""
    local, _, domain = email.partition("@")
    prefix = local[0] if local else "*"
    return f"{prefix}***@{domain}"


def _make_jwt(user_id: str) -> tuple[str, str]:
    """Trả (token_string, expires_at_iso_z)."""
    exp = utc_now() + timedelta(days=JWT_EXPIRE_DAYS)
    payload = {"sub": user_id, "exp": exp}
    token = jwt.encode(payload, settings.jwt_secret, algorithm="HS256")
    return token, to_utc_iso(exp) or ""


def _invalidate_old_challenges(db: Session, email: str, purpose: str) -> None:
    """Đánh dấu tất cả challenge cũ chưa dùng là consumed để vô hiệu hoá."""
    now = utc_now()
    stmt = select(EmailChallenge).where(
        EmailChallenge.email == email,
        EmailChallenge.purpose == purpose,
        EmailChallenge.consumed_at.is_(None),
    )
    for ch in db.scalars(stmt).all():
        ch.consumed_at = now


def _create_challenge(
    db: Session, email: str, purpose: str, user_id: str | None
) -> tuple[str, str]:
    """Tạo challenge mới bằng UUIDv7, trả về (challenge_id, otp_plaintext)."""
    challenge_id = uuid7_str()
    code = _generate_otp()
    ch = EmailChallenge(
        id=challenge_id,
        user_id=user_id,
        email=email,
        purpose=purpose,
        code_hash=_hash_otp(code),
        attempts=0,
        expires_at=utc_now() + timedelta(seconds=OTP_TTL_SECONDS),
    )
    db.add(ch)
    db.flush()
    return challenge_id, code


# ---------------------------------------------------------------------------
# Public service functions
# ---------------------------------------------------------------------------


def register(
    db: Session,
    display_name: str,
    email: str,
    password: str,
    email_sender,
) -> dict:
    """Đăng ký tài khoản mới hoặc gửi lại xác minh cho tài khoản chưa kích hoạt."""
    email = email.lower().strip()

    existing_user = db.scalar(select(User).where(User.email == email))
    if existing_user is not None and existing_user.is_verified:
        raise AppError(
            status_code=409,
            code="EMAIL_ALREADY_EXISTS",
            message="Email này đã được đăng ký và xác minh. Vui lòng đăng nhập.",
        )

    now = utc_now()
    if existing_user is not None:
        existing_user.display_name = display_name
        existing_user.password_hash = _hash_password(password)
        existing_user.updated_at = now
        db.flush()
        user_id = existing_user.id
    else:
        user_id = uuid7_str()
        new_user = User(
            id=user_id,
            email=email,
            display_name=display_name,
            password_hash=_hash_password(password),
            is_verified=False,
            created_at=now,
            updated_at=now,
        )
        db.add(new_user)
        db.flush()

    _invalidate_old_challenges(db, email, "REGISTER")
    challenge_id, code = _create_challenge(db, email, "REGISTER", user_id)
    db.commit()

    try:
        email_sender.send_otp(to_email=email, otp_code=code, purpose="REGISTER")
    except Exception as exc:  # noqa: BLE001
        logger.error("Gửi email OTP thất bại (register): %s", type(exc).__name__)

    return {
        "challenge_id": challenge_id,
        "purpose": "REGISTER",
        "masked_email": _mask_email(email),
        "expires_in_seconds": OTP_TTL_SECONDS,
        "resend_after_seconds": OTP_COOLDOWN_SECONDS,
    }


def login(
    db: Session,
    email: str,
    password: str,
    email_sender,
) -> dict:
    """Đăng nhập bước 1: kiểm tra mật khẩu và phát hành OTP challenge.

    Nếu tài khoản chưa xác minh email nhưng đúng mật khẩu, phát hành lại
    challenge REGISTER để người dùng hoàn tất xác minh ngay mà không bị kẹt.
    """
    email = email.lower().strip()

    user = db.scalar(select(User).where(User.email == email))
    if user is None or not _verify_password(password, user.password_hash):
        raise AppError(
            status_code=401,
            code="INVALID_CREDENTIALS",
            message="Email hoặc mật khẩu không đúng.",
        )

    purpose = "LOGIN" if user.is_verified else "REGISTER"
    _invalidate_old_challenges(db, email, purpose)
    challenge_id, code = _create_challenge(db, email, purpose, user.id)
    db.commit()

    try:
        email_sender.send_otp(to_email=email, otp_code=code, purpose=purpose)
    except Exception as exc:  # noqa: BLE001
        logger.error("Gửi email OTP thất bại (login): %s", type(exc).__name__)

    return {
        "challenge_id": challenge_id,
        "purpose": purpose,
        "masked_email": _mask_email(email),
        "expires_in_seconds": OTP_TTL_SECONDS,
        "resend_after_seconds": OTP_COOLDOWN_SECONDS,
    }


def verify_otp(
    db: Session,
    challenge_id: str,
    purpose: str,
    code: str,
) -> dict:
    """Xác minh mã OTP — bước DUY NHẤT cấp JWT (HD04 §1.2)."""
    now = utc_now()

    challenge = db.scalar(
        select(EmailChallenge)
        .where(
            EmailChallenge.id == challenge_id,
            EmailChallenge.purpose == purpose,
            EmailChallenge.consumed_at.is_(None),
        )
        .with_for_update()
    )

    if challenge is None:
        raise AppError(
            status_code=400,
            code="OTP_INVALID",
            message="Không tìm thấy yêu cầu xác minh hợp lệ. Vui lòng yêu cầu mã mới.",
        )

    if ensure_utc(challenge.expires_at) < now:
        raise AppError(
            status_code=400,
            code="OTP_EXPIRED",
            message="Mã xác minh đã hết hạn. Vui lòng yêu cầu mã mới.",
        )

    if challenge.attempts >= OTP_MAX_ATTEMPTS:
        raise AppError(
            status_code=400,
            code="OTP_MAX_ATTEMPTS",
            message="Đã vượt quá số lần thử. Vui lòng yêu cầu mã mới.",
        )

    challenge.attempts += 1

    if _hash_otp(code) != challenge.code_hash:
        db.flush()
        db.commit()
        remaining = OTP_MAX_ATTEMPTS - challenge.attempts
        if remaining <= 0:
            raise AppError(
                status_code=400,
                code="OTP_MAX_ATTEMPTS",
                message="Đã vượt quá số lần thử. Vui lòng yêu cầu mã mới.",
            )
        raise AppError(
            status_code=400,
            code="OTP_INVALID",
            message=f"Mã xác minh không đúng. Còn {remaining} lần thử.",
            details={"remaining_attempts": remaining},
        )

    challenge.consumed_at = now

    user = db.get(User, challenge.user_id)
    if user is None:
        raise AppError(
            status_code=500,
            code="INTERNAL_ERROR",
            message="Lỗi nội bộ: không tìm thấy user.",
        )

    if not user.is_verified:
        user.is_verified = True
        user.updated_at = now

    db.flush()
    db.commit()

    token, expires_at = _make_jwt(user.id)

    return {
        "access_token": token,
        "token_type": "Bearer",
        "expires_at": expires_at,
        "user": {
            "id": user.id,
            "email": user.email,
            "display_name": user.display_name,
        },
    }


def resend_otp(
    db: Session,
    challenge_id: str,
    email_sender,
) -> dict:
    """Gửi lại OTP theo challenge_id chưa tiêu thụ — cooldown 60s, vô hiệu mã cũ (HD04 §1.2)."""
    now = utc_now()

    prev = db.scalar(
        select(EmailChallenge)
        .where(EmailChallenge.id == challenge_id)
        .with_for_update()
    )
    if prev is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy yêu cầu xác minh.",
        )

    if prev.consumed_at is not None:
        raise AppError(
            status_code=400,
            code="OTP_EXPIRED",
            message="Yêu cầu xác minh này đã được sử dụng hoặc vô hiệu. Vui lòng đăng nhập lại.",
        )

    email = prev.email
    purpose = prev.purpose

    user = db.scalar(select(User).where(User.email == email))
    if user is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy tài khoản với email này.",
        )

    created = ensure_utc(prev.created_at)
    elapsed = (now - created).total_seconds()
    if elapsed < OTP_COOLDOWN_SECONDS:
        wait = max(1, int(OTP_COOLDOWN_SECONDS - elapsed))
        raise AppError(
            status_code=429,
            code="RATE_LIMITED",
            message=f"Vui lòng chờ {wait} giây trước khi gửi lại mã.",
            details={"retry_after_seconds": wait},
        )

    _invalidate_old_challenges(db, email, purpose)
    new_challenge_id, code = _create_challenge(db, email, purpose, user.id)
    db.commit()

    try:
        email_sender.send_otp(to_email=email, otp_code=code, purpose=purpose)
    except Exception as exc:  # noqa: BLE001
        logger.error("Gửi email OTP thất bại (resend): %s", type(exc).__name__)

    return {
        "challenge_id": new_challenge_id,
        "purpose": purpose,
        "masked_email": _mask_email(email),
        "expires_in_seconds": OTP_TTL_SECONDS,
        "resend_after_seconds": OTP_COOLDOWN_SECONDS,
    }


def logout_user(
    db: Session,
    *,
    user_id: str,
    fcm_token: str | None = None,
) -> None:
    """Xóa FCM token của thiết bị hiện tại khi đăng xuất (giữ nguyên token các thiết bị khác)."""
    if not fcm_token or not fcm_token.strip():
        return
    stmt = delete(DeviceToken).where(
        DeviceToken.user_id == user_id,
        DeviceToken.fcm_token == fcm_token.strip(),
    )
    db.execute(stmt)
    db.commit()


def get_user_by_id(db: Session, user_id: str) -> User:
    """Lấy user theo ID; raise 404 nếu không tìm thấy."""
    user = db.get(User, user_id)
    if user is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy người dùng.",
        )
    return user


def lookup_user_by_email(db: Session, email: str) -> User:
    """Tra cứu user theo email (đã verified); raise 404 nếu không thấy."""
    email = email.lower().strip()
    user = db.scalar(
        select(User).where(User.email == email, User.is_verified.is_(True))
    )
    if user is None:
        raise AppError(
            status_code=404,
            code="NOT_FOUND",
            message="Không tìm thấy người dùng với email này.",
        )
    return user


def make_password_hash(plain: str) -> str:
    """Tiện ích public để seed.py dùng."""
    return _hash_password(plain)
