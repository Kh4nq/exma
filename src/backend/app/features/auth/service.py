"""Auth service — toàn bộ logic nghiệp vụ BE2.

Quy tắc:
  - Băm mật khẩu: Argon2 qua passlib[argon2].
  - OTP: 6 chữ số ngẫu nhiên bằng secrets.randbelow(1_000_000), pad trái bằng 0.
  - Băm OTP lưu DB: SHA-256 (không cần argon2 vì OTP ngắn hạn, 300s).
  - JWT: HS256, payload {sub: user_id, exp: now+7days}, ký bằng settings.jwt_secret.
  - KHÔNG cấp JWT trước khi verify OTP thành công.
  - Cooldown gửi lại OTP: 60 giây.
  - Max sai OTP: 5 lần/challenge → khoá challenge.
  - Email trùng (is_verified=True) → 409.
  - Email đã tồn tại nhưng chưa verify → cho phép đăng ký lại (tạo challenge mới).
"""

from __future__ import annotations

import hashlib
import logging
import secrets
from datetime import UTC, datetime, timedelta

import jwt
from passlib.context import CryptContext
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.config import settings
from app.core.envelope import AppError
from app.models import EmailChallenge, User

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Passlib context — Argon2 primary, bcrypt fallback khi verify hash cũ
# ---------------------------------------------------------------------------
_pwd_ctx = CryptContext(schemes=["argon2", "bcrypt"], deprecated="auto")

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
OTP_TTL_SECONDS = 300          # 5 phút
OTP_COOLDOWN_SECONDS = 60      # cooldown gửi lại
OTP_MAX_ATTEMPTS = 5           # tối đa sai
JWT_EXPIRE_DAYS = 7


# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------

def _now() -> datetime:
    return datetime.now(UTC)


def _hash_password(plain: str) -> str:
    return _pwd_ctx.hash(plain)


def _verify_password(plain: str, hashed: str) -> bool:
    try:
        return _pwd_ctx.verify(plain, hashed)
    except (ValueError, TypeError):
        return False


def _hash_otp(code: str) -> str:
    """SHA-256 hex của mã OTP để lưu DB."""
    return hashlib.sha256(code.encode()).hexdigest()


def _generate_otp() -> str:
    """Sinh mã OTP 6 chữ số ngẫu nhiên, pad trái bằng 0 nếu cần."""
    return str(secrets.randbelow(1_000_000)).zfill(6)


def _mask_email(email: str) -> str:
    """Mask email per HD04 §1.1: an@example.com -> a***@example.com."""
    local, _, domain = email.partition("@")
    prefix = local[0] if local else "*"
    return f"{prefix}***@{domain}"


def _make_jwt(user_id: str) -> tuple[str, str]:
    """Trả (token_string, expires_at_iso_z)."""
    exp = _now() + timedelta(days=JWT_EXPIRE_DAYS)
    payload = {"sub": user_id, "exp": exp}
    token = jwt.encode(payload, settings.jwt_secret, algorithm="HS256")
    return token, exp.strftime("%Y-%m-%dT%H:%M:%SZ")


def _get_active_challenge(
    db: Session, email: str, purpose: str
) -> EmailChallenge | None:
    """Lấy challenge chưa consumed, chưa hết hạn, còn lượt thử."""
    stmt = (
        select(EmailChallenge)
        .where(
            EmailChallenge.email == email,
            EmailChallenge.purpose == purpose,
            EmailChallenge.consumed_at.is_(None),
            EmailChallenge.expires_at > _now(),
            EmailChallenge.attempts < OTP_MAX_ATTEMPTS,
        )
        .order_by(EmailChallenge.created_at.desc())
        .limit(1)
    )
    return db.scalar(stmt)


def _invalidate_old_challenges(db: Session, email: str, purpose: str) -> None:
    """Đánh dấu tất cả challenge cũ là consumed để vô hiệu hoá."""
    stmt = select(EmailChallenge).where(
        EmailChallenge.email == email,
        EmailChallenge.purpose == purpose,
        EmailChallenge.consumed_at.is_(None),
    )
    for ch in db.scalars(stmt).all():
        ch.consumed_at = _now()


def _create_challenge(
    db: Session, email: str, purpose: str, user_id: str | None
) -> tuple[str, str]:
    """Tạo challenge mới, trả về (challenge_id, otp_plaintext)."""
    import uuid

    challenge_id = str(uuid.uuid4())
    code = _generate_otp()
    ch = EmailChallenge(
        id=challenge_id,
        user_id=user_id,
        email=email,
        purpose=purpose,
        code_hash=_hash_otp(code),
        attempts=0,
        expires_at=_now() + timedelta(seconds=OTP_TTL_SECONDS),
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
    """Đăng ký tài khoản mới.

    Returns:
        dict với email, purpose, message để bọc trong ChallengeOut.

    Raises:
        AppError 409: Email đã tồn tại và đã xác minh.
    """
    email = email.lower().strip()

    existing_user = db.scalar(select(User).where(User.email == email))
    if existing_user is not None and existing_user.is_verified:
        raise AppError(
            status_code=409,
            code="EMAIL_ALREADY_EXISTS",
            message="Email này đã được đăng ký và xác minh. Vui lòng đăng nhập.",
        )

    # Nếu user tồn tại nhưng chưa verify → cập nhật thông tin, gửi lại OTP
    if existing_user is not None:
        existing_user.display_name = display_name
        existing_user.password_hash = _hash_password(password)
        db.flush()
        user_id = existing_user.id
    else:
        # Tạo user mới chưa verified
        import uuid
        user_id = str(uuid.uuid4())
        new_user = User(
            id=user_id,
            email=email,
            display_name=display_name,
            password_hash=_hash_password(password),
            is_verified=False,
        )
        db.add(new_user)
        db.flush()

    # Vô hiệu challenge cũ, tạo challenge mới
    _invalidate_old_challenges(db, email, "REGISTER")
    challenge_id, code = _create_challenge(db, email, "REGISTER", user_id)
    db.commit()

    # Gửi email sau khi commit (không rollback tiền nếu gửi lỗi)
    try:
        email_sender.send_otp(to_email=email, otp_code=code, purpose="REGISTER")
    except Exception as exc:  # noqa: BLE001
        logger.error("Gửi email OTP thất bại (register): %s", exc)
        # Không raise — user đã được tạo, có thể resend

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
    """Đăng nhập — kiểm tra credentials, tạo OTP challenge.

    Returns:
        dict với email, purpose, message.

    Raises:
        AppError 401: Sai email hoặc mật khẩu.
        AppError 403: Tài khoản chưa xác minh.
    """
    email = email.lower().strip()

    user = db.scalar(select(User).where(User.email == email))
    if user is None or not _verify_password(password, user.password_hash):
        raise AppError(
            status_code=401,
            code="INVALID_CREDENTIALS",
            message="Email hoặc mật khẩu không đúng.",
        )

    if not user.is_verified:
        raise AppError(
            status_code=403,
            code="EMAIL_NOT_VERIFIED",
            message="Tài khoản chưa xác minh. Vui lòng kiểm tra email đăng ký.",
        )

    _invalidate_old_challenges(db, email, "LOGIN")
    challenge_id, code = _create_challenge(db, email, "LOGIN", user.id)
    db.commit()

    try:
        email_sender.send_otp(to_email=email, otp_code=code, purpose="LOGIN")
    except Exception as exc:  # noqa: BLE001
        logger.error("Gửi email OTP thất bại (login): %s", exc)

    return {
        "challenge_id": challenge_id,
        "purpose": "LOGIN",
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
    """Xác minh mã OTP — đây là bước DUY NHẤT cấp JWT (HD04 §1.2)."""
    now = _now()

    challenge = db.scalar(
        select(EmailChallenge).where(
            EmailChallenge.id == challenge_id,
            EmailChallenge.purpose == purpose,
            EmailChallenge.consumed_at.is_(None),
        )
    )

    if challenge is None:
        raise AppError(
            status_code=400,
            code="OTP_NOT_FOUND",
            message="Không tìm thấy yêu cầu xác minh. Vui lòng đăng nhập lại.",
        )

    # Kiểm tra hết hạn TRƯỚC khi tăng attempts
    if challenge.expires_at.replace(tzinfo=UTC) < now:
        raise AppError(
            status_code=400,
            code="OTP_EXPIRED",
            message="Mã xác minh đã hết hạn. Vui lòng yêu cầu mã mới.",
        )

    # Kiểm tra đã vượt lần thử
    if challenge.attempts >= OTP_MAX_ATTEMPTS:
        raise AppError(
            status_code=400,
            code="OTP_MAX_ATTEMPTS",
            message="Đã vượt quá số lần thử. Vui lòng yêu cầu mã mới.",
        )

    # Tăng attempts và kiểm tra mã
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

    # Mã đúng → consume challenge
    challenge.consumed_at = now

    # Lấy user để cấp JWT
    user = db.get(User, challenge.user_id)
    if user is None:
        raise AppError(
            status_code=500,
            code="INTERNAL_ERROR",
            message="Lỗi nội bộ: không tìm thấy user.",
        )

    # Nếu là REGISTER lần đầu → đánh dấu verified
    if not user.is_verified:
        user.is_verified = True

    db.flush()
    db.commit()

    # Cấp JWT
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
    """Gửi lại OTP theo challenge_id — cooldown 60 giây, vô hiệu mã cũ (HD04 §1.2)."""
    now = _now()

    prev = db.get(EmailChallenge, challenge_id)
    if prev is None:
        raise AppError(
            status_code=404,
            code="OTP_NOT_FOUND",
            message="Không tìm thấy yêu cầu xác minh.",
        )

    email = prev.email
    purpose = prev.purpose

    user = db.scalar(select(User).where(User.email == email))
    if user is None:
        raise AppError(
            status_code=404,
            code="USER_NOT_FOUND",
            message="Không tìm thấy tài khoản với email này.",
        )

    # Kiểm tra cooldown dựa trên challenge chưa consumed gần nhất
    stmt = (
        select(EmailChallenge)
        .where(
            EmailChallenge.email == email,
            EmailChallenge.purpose == purpose,
            EmailChallenge.consumed_at.is_(None),
        )
        .order_by(EmailChallenge.created_at.desc())
        .limit(1)
    )
    last_challenge = db.scalar(stmt)
    if last_challenge is not None:
        created = last_challenge.created_at
        if created.tzinfo is None:
            created = created.replace(tzinfo=UTC)
        elapsed = (now - created).total_seconds()
        if elapsed < OTP_COOLDOWN_SECONDS:
            wait = int(OTP_COOLDOWN_SECONDS - elapsed)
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
        logger.error("Gửi email OTP thất bại (resend): %s", exc)

    return {
        "challenge_id": new_challenge_id,
        "purpose": purpose,
        "masked_email": _mask_email(email),
        "expires_in_seconds": OTP_TTL_SECONDS,
        "resend_after_seconds": OTP_COOLDOWN_SECONDS,
    }


def get_user_by_id(db: Session, user_id: str) -> User:
    """Lấy user theo ID; raise 404 nếu không tìm thấy."""
    user = db.get(User, user_id)
    if user is None:
        raise AppError(
            status_code=404,
            code="USER_NOT_FOUND",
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
            code="USER_NOT_FOUND",
            message="Không tìm thấy người dùng với email này.",
        )
    return user


def make_password_hash(plain: str) -> str:
    """Tiện ích public để seed.py dùng."""
    return _hash_password(plain)
