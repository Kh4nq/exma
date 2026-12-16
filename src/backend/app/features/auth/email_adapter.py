"""Email adapter — tách biệt giao diện gửi email khỏi logic nghiệp vụ.

Môi trường dev/test: ConsoleEmailAdapter (không cần SMTP).
Môi trường staging/prod: SmtpEmailAdapter (cần cấu hình SMTP thật).
"""

from __future__ import annotations

import logging
import smtplib
from abc import ABC, abstractmethod
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from typing import ClassVar

import httpx

logger = logging.getLogger(__name__)


class EmailSender(ABC):
    """Interface gửi email OTP."""

    @abstractmethod
    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        """Gửi mã OTP đến địa chỉ email."""


class ConsoleEmailAdapter(EmailSender):
    """Dev adapter: chỉ in mã OTP trong môi trường development, không lộ ở production."""

    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        from app.config import settings as s

        label = "Đăng ký" if purpose == "REGISTER" else "Đăng nhập"
        if s.app_env.lower() == "development":
            print(
                f"\n{'='*50}\n"
                f"[DEV EMAIL] Gửi đến: {to_email}\n"
                f"Mục đích: {label}\n"
                f"Mã OTP: {otp_code}\n"
                f"{'='*50}\n"
            )
        else:
            logger.info("[EMAIL MOCK] Sent %s OTP challenge to %s", purpose, to_email)


class SmtpEmailAdapter(EmailSender):
    """Staging/Prod adapter: gửi email qua SMTP thật (hỗ trợ cả SMTP_SSL 465 và STARTTLS 587)."""

    def __init__(
        self,
        host: str,
        port: int,
        user: str,
        password: str,
        from_addr: str,
        use_tls: bool = True,
        use_ssl: bool | None = None,
        timeout: int = 15,
    ) -> None:
        self.host = host
        self.port = port
        self.user = user
        self.password = password
        self.from_addr = from_addr
        self.use_tls = use_tls
        self.use_ssl = use_ssl
        self.timeout = timeout

    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        label = "Đăng ký" if purpose == "REGISTER" else "Đăng nhập"
        subject = f"[ExMa] Mã xác minh {label}"

        body_text = (
            "Xin chào,\n\n"
            f"Mã xác minh {label.lower()} của bạn là:\n\n"
            f"    {otp_code}\n\n"
            "Mã có hiệu lực trong 5 phút. Không chia sẻ mã này với bất kỳ ai.\n\n"
            "Nếu bạn không thực hiện yêu cầu này, hãy bỏ qua email này.\n\n"
            "— Đội ngũ ExMa"
        )

        msg = MIMEMultipart("alternative")
        msg["Subject"] = subject
        msg["From"] = self.from_addr
        msg["To"] = to_email
        msg.attach(MIMEText(body_text, "plain", "utf-8"))

        use_ssl = self.use_ssl if self.use_ssl is not None else (self.port == 465)
        try:
            if use_ssl:
                with smtplib.SMTP_SSL(self.host, self.port, timeout=self.timeout) as smtp:
                    if self.user:
                        smtp.login(self.user, self.password)
                    smtp.sendmail(self.from_addr, [to_email], msg.as_string())
            else:
                with smtplib.SMTP(self.host, self.port, timeout=self.timeout) as smtp:
                    smtp.ehlo()
                    if self.use_tls:
                        smtp.starttls()
                        smtp.ehlo()
                    if self.user:
                        smtp.login(self.user, self.password)
                    smtp.sendmail(self.from_addr, [to_email], msg.as_string())
        except Exception as exc:
            logger.error("[SMTP ERROR] Không gửi được email đến %s: %s", to_email, type(exc).__name__)
            raise


class HttpEmailAdapter(EmailSender):
    """Staging/Prod adapter: gửi OTP qua HTTP Email API (Brevo / Resend) dùng httpx."""

    DEFAULT_URLS: ClassVar[dict[str, str]] = {
        "brevo": "https://api.brevo.com/v3/smtp/email",
        "resend": "https://api.resend.com/emails",
    }

    def __init__(
        self,
        *,
        api_key: str,
        from_addr: str,
        from_name: str = "ExMa",
        provider: str = "brevo",
        api_url: str = "",
        timeout: float = 4.0,
        max_retries: int = 2,
        transport: httpx.BaseTransport | None = None,
    ) -> None:
        self.api_key = api_key
        self.from_addr = from_addr
        self.from_name = from_name
        self.provider = provider.strip().lower() or "brevo"
        self.api_url = api_url.strip() or self.DEFAULT_URLS.get(
            self.provider, self.DEFAULT_URLS["brevo"]
        )
        self.timeout = max(1.0, float(timeout))
        self.max_retries = max(0, min(2, int(max_retries)))
        self._transport = transport

    def _build_request(
        self, *, to_email: str, otp_code: str, purpose: str
    ) -> tuple[dict[str, str], dict]:
        label = "Đăng ký" if purpose == "REGISTER" else "Đăng nhập"
        subject = f"[ExMa] Mã xác minh {label}"
        body_text = (
            "Xin chào,\n\n"
            f"Mã xác minh {label.lower()} của bạn là:\n\n"
            f"    {otp_code}\n\n"
            "Mã có hiệu lực trong 5 phút. Không chia sẻ mã này với bất kỳ ai.\n\n"
            "Nếu bạn không thực hiện yêu cầu này, hãy bỏ qua email này.\n\n"
            "— Đội ngũ ExMa"
        )
        if self.provider == "resend":
            headers = {
                "Authorization": f"Bearer {self.api_key}",
                "Content-Type": "application/json",
            }
            payload = {
                "from": f"{self.from_name} <{self.from_addr}>",
                "to": [to_email],
                "subject": subject,
                "text": body_text,
            }
            return headers, payload

        # Default: Brevo v3 transactional email API
        headers = {
            "api-key": self.api_key,
            "Content-Type": "application/json",
            "Accept": "application/json",
        }
        payload = {
            "sender": {"name": self.from_name, "email": self.from_addr},
            "to": [{"email": to_email}],
            "subject": subject,
            "textContent": body_text,
        }
        return headers, payload

    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        headers, payload = self._build_request(
            to_email=to_email, otp_code=otp_code, purpose=purpose
        )
        last_exc: Exception | None = None
        client_kwargs: dict = {"timeout": self.timeout}
        if self._transport is not None:
            client_kwargs["transport"] = self._transport

        with httpx.Client(**client_kwargs) as client:
            for attempt in range(self.max_retries + 1):
                try:
                    resp = client.post(self.api_url, headers=headers, json=payload)
                    if 200 <= resp.status_code < 300:
                        return
                    # Retry only on 429 or 5xx; never retry 4xx client/config errors
                    if resp.status_code != 429 and resp.status_code < 500:
                        logger.error(
                            "[HTTP EMAIL ERROR] provider=%s status=%s",
                            self.provider,
                            resp.status_code,
                        )
                        raise RuntimeError(
                            f"HTTP email provider returned {resp.status_code}"
                        )
                    last_exc = RuntimeError(
                        f"HTTP email transient status {resp.status_code}"
                    )
                except httpx.RequestError as exc:
                    last_exc = exc

                if attempt < self.max_retries:
                    continue

        logger.error(
            "[HTTP EMAIL ERROR] provider=%s failed after %d attempt(s): %s",
            self.provider,
            self.max_retries + 1,
            type(last_exc).__name__ if last_exc else "UnknownError",
        )
        if last_exc is not None:
            raise last_exc
        raise RuntimeError("HTTP email delivery failed")


def get_email_sender(app_env: str = "development") -> EmailSender:
    """Factory: ưu tiên HttpEmailAdapter ở staging/prod khi có API key, fallback SMTP hoặc Console."""
    env = app_env.strip().lower()
    if env in ("staging", "production"):
        from app.config import settings as s

        provider_mode = s.email_provider.strip().lower()
        if provider_mode == "console":
            return ConsoleEmailAdapter()

        if provider_mode in ("", "http") and s.email_api_key.strip():
            return HttpEmailAdapter(
                api_key=s.email_api_key.strip(),
                from_addr=(s.email_from or s.smtp_from).strip(),
                from_name=s.email_from_name.strip() or "ExMa",
                provider=s.email_api_provider.strip() or "brevo",
                api_url=s.email_api_url.strip(),
                timeout=s.email_http_timeout_seconds,
                max_retries=s.email_http_max_retries,
            )

        if provider_mode in ("", "smtp") and s.smtp_host.strip() and s.smtp_user.strip():
            return SmtpEmailAdapter(
                host=s.smtp_host.strip(),
                port=int(s.smtp_port),
                user=s.smtp_user.strip(),
                password=s.smtp_password,
                from_addr=s.smtp_from.strip(),
                use_tls=s.smtp_use_tls,
                use_ssl=s.smtp_use_ssl,
            )
    return ConsoleEmailAdapter()
