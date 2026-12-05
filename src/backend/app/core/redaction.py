"""Sensitive data redaction helpers for backend error/access logging (NFR-01, NFR-11)."""

from __future__ import annotations

import logging
import re

_BEARER_RE = re.compile(r"(?i)\bBearer\s+[A-Za-z0-9._\-~+/]+=*")
_JWT_RE = re.compile(r"\beyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\b")
_JSON_SECRET_RE = re.compile(
    r'(?i)("(?:password|password_hash|access_token|refresh_token|fcm_token|'
    r'jwt_secret|smtp_password|otp|otp_code|code|account_number|qr_storage_key)"\s*:\s*)"[^"]*"'
)
_KV_SECRET_RE = re.compile(
    r"(?i)\b(password|password_hash|access_token|refresh_token|fcm_token|"
    r"jwt_secret|smtp_password|otp|otp_code|account_number|qr_storage_key)\s*=\s*([^\s,&;'\"]+)"
)
_QR_PATH_RE = re.compile(
    r"(?:(?:[A-Za-z]:)?[/\\](?:[^\s\"'<>\\/]+[/\\])*)?private_qr[/\\][^\s\"'<>]+"
)


def redact_sensitive_text(value: str) -> str:
    """Redact tokens, passwords, OTP codes, account numbers, and QR file paths from log strings."""
    if not value:
        return value
    redacted = _BEARER_RE.sub("Bearer [REDACTED]", value)
    redacted = _JWT_RE.sub("[REDACTED_JWT]", redacted)
    redacted = _JSON_SECRET_RE.sub(r'\1"[REDACTED]"', redacted)
    redacted = _KV_SECRET_RE.sub(r"\1=[REDACTED]", redacted)
    redacted = _QR_PATH_RE.sub("[REDACTED_QR_PATH]", redacted)
    return redacted


class SensitiveLogRedactionFilter(logging.Filter):
    """Logging filter that redacts secrets from log record messages."""

    def filter(self, record: logging.LogRecord) -> bool:
        try:
            rendered = record.getMessage()
            record.msg = redact_sensitive_text(rendered)
            record.args = ()
        except Exception:  # noqa: BLE001
            record.msg = "[REDACTED_UNFORMATTABLE_LOG]"
            record.args = ()
        return True


class RedactingFormatter(logging.Formatter):
    """Formatter that redacts secrets from both log messages and formatted tracebacks."""

    def format(self, record: logging.LogRecord) -> str:
        return redact_sensitive_text(super().format(record))
