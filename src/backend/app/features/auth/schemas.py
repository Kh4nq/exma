"""Pydantic schemas cho Auth & Users (BE2).

Convention:
  - Request schemas: tên kết thúc bằng ...Request
  - Response schemas: tên kết thúc bằng ...Out hoặc ...Response
  - Mọi field tiền tệ dùng int (VND), không dùng float.
"""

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


class VerifyOtpRequest(BaseModel):
    email: EmailStr = Field(..., description="Email đang xác minh")
    purpose: str = Field(..., description="REGISTER hoặc LOGIN")
    code: str = Field(..., min_length=6, max_length=6, description="Mã OTP 6 chữ số")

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


class ResendOtpRequest(BaseModel):
    email: EmailStr = Field(..., description="Email cần gửi lại OTP")
    purpose: str = Field(..., description="REGISTER hoặc LOGIN")

    @field_validator("purpose")
    @classmethod
    def validate_purpose(cls, v: str) -> str:
        v = v.upper()
        if v not in ("REGISTER", "LOGIN"):
            raise ValueError("purpose phải là REGISTER hoặc LOGIN.")
        return v


# ---------------------------------------------------------------------------
# Auth — Response bodies
# ---------------------------------------------------------------------------


class ChallengeOut(BaseModel):
    """Phản hồi sau register / login / resend-otp — KHÔNG chứa token."""

    email: str
    purpose: str
    message: str


class TokenOut(BaseModel):
    """Phản hồi sau verify-otp thành công — chứa JWT."""

    access_token: str
    token_type: str = "bearer"
    expires_in: int  # giây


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
