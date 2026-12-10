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


def get_email_sender(app_env: str = "development") -> EmailSender:
    """Factory: trả adapter phù hợp với môi trường (bật SMTP ở staging/prod khi có cấu hình)."""
    env = app_env.strip().lower()
    if env in ("staging", "production"):
        from app.config import settings as s

        if s.smtp_host.strip() and s.smtp_user.strip():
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
