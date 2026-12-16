"""Pydantic schemas cho Auth & Users (BE2), chuẩn HD04 §1."""

from __future__ import annotations

from pydantic import BaseModel, EmailStr, Field, field_validator

# ---------------------------------------------------------------------------
# Auth — Request bodies
# ---------------------------------------------------------------------------


class RegisterRequest(BaseModel):
    display_name: str = Field(..., min_length=1, max_length=120, description="Tên hiển thị")
    email: EmailStr = Field(..., description="Email đăng ký")
    password: str = Field(..., min_length=8, description="Mật khẩu tối thiểu 8 ký tự")

    @field_validator("display_name")
    @classmethod
    def strip_display_name(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("Tên hiển thị không được để trống.")
        return v


class LoginRequest(BaseModel):
    email: EmailStr = Field(..., description="Email đã đăng ký")
    password: str = Field(..., min_length=1, description="Mật khẩu")
    device_id: str | None = Field(
        default=None,
        max_length=128,
        description="UUID thiết bị bền vững để nhận diện máy quen",
    )

    @field_validator("device_id")
    @classmethod
    def strip_device_id(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class VerifyOtpRequest(BaseModel):
    challenge_id: str = Field(..., min_length=1, description="ID challenge OTP")
    purpose: str = Field(..., description="REGISTER hoặc LOGIN")
    code: str = Field(..., min_length=6, max_length=6, description="Mã OTP 6 chữ số")
    device_id: str | None = Field(
        default=None,
        max_length=128,
        description="UUID thiết bị bền vững để đánh dấu thiết bị tin cậy",
    )

    @field_validator("purpose")
    @classmethod
    def validate_purpose(cls, v: str) -> str:
        v = v.upper()
        if v not in ("REGISTER", "LOGIN"):
            raise ValueError("purpose phải là REGISTER hoặc LOGIN.")
        return v

    @field_validator("code")
    @classmethod
    def validate_code_digits(cls, v: str) -> str:
        if not v.isdigit():
            raise ValueError("Mã OTP chỉ được chứa chữ số.")
        return v

    @field_validator("device_id")
    @classmethod
    def strip_device_id(cls, v: str | None) -> str | None:
        if v is None:
            return None
        s = v.strip()
        return s if s else None


class ResendOtpRequest(BaseModel):
    challenge_id: str = Field(..., min_length=1, description="ID challenge cần gửi lại OTP")


class RefreshTokenRequest(BaseModel):
    refresh_token: str = Field(..., min_length=1, max_length=512)

    @field_validator("refresh_token")
    @classmethod
    def strip_refresh_token(cls, v: str) -> str:
        s = v.strip()
        if not s:
            raise ValueError("refresh_token không được để trống.")
        return s


class LogoutRequest(BaseModel):
    fcm_token: str | None = Field(default=None, max_length=512)
    refresh_token: str | None = Field(default=None, max_length=512)


# ---------------------------------------------------------------------------
# Auth — Response bodies (HD04 §1 & BE13)
# ---------------------------------------------------------------------------


class ChallengeOut(BaseModel):
    """Phản hồi sau register / login / resend-otp — KHÔNG chứa token."""

    challenge_id: str
    purpose: str
    masked_email: str
    expires_in_seconds: int
    resend_after_seconds: int


class AuthUserOut(BaseModel):
    id: str
    email: str
    display_name: str


class TokenOut(BaseModel):
    """Phản hồi sau verify-otp / refresh / trusted login thành công — chứa JWT & refresh token."""

    access_token: str
    refresh_token: str
    token_type: str = "Bearer"
    expires_at: str
    user: AuthUserOut


class LoginOut(BaseModel):
    """Phản hồi /auth/login: có thể bỏ qua OTP trên thiết bị tin cậy."""

    otp_required: bool
    challenge: ChallengeOut | None = None
    # Các trường tương thích ngược khi otp_required=True
    challenge_id: str | None = None
    purpose: str | None = None
    masked_email: str | None = None
    expires_in_seconds: int | None = None
    resend_after_seconds: int | None = None
    # Các trường token khi otp_required=False
    access_token: str | None = None
    refresh_token: str | None = None
    token_type: str | None = None
    expires_at: str | None = None
    user: AuthUserOut | None = None


# ---------------------------------------------------------------------------
# Users — Response bodies
# ---------------------------------------------------------------------------


class UserOut(BaseModel):
    """Thông tin user trả về công khai (không có password_hash)."""

    id: str
    email: str
    display_name: str
    is_verified: bool
    created_at: str  # ISO-8601 string


class UserLookupOut(BaseModel):
    """Kết quả tra cứu user theo email."""

    id: str
    email: str
    display_name: str
