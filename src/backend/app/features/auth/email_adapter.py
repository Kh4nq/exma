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
    """Prod adapter: gửi email qua SMTP thật."""

    def __init__(
        self,
        host: str,
        port: int,
        user: str,
        password: str,
        from_addr: str,
        use_tls: bool = True,
    ) -> None:
        self.host = host
        self.port = port
        self.user = user
        self.password = password
        self.from_addr = from_addr
        self.use_tls = use_tls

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

        try:
            if self.use_tls:
                with smtplib.SMTP_SSL(self.host, self.port) as smtp:
                    smtp.login(self.user, self.password)
                    smtp.sendmail(self.from_addr, [to_email], msg.as_string())
            else:
                with smtplib.SMTP(self.host, self.port) as smtp:
                    smtp.starttls()
                    smtp.login(self.user, self.password)
                    smtp.sendmail(self.from_addr, [to_email], msg.as_string())
        except Exception as exc:
            logger.error("[SMTP ERROR] Không gửi được email đến %s: %s", to_email, type(exc).__name__)
            raise


def get_email_sender(app_env: str = "development") -> EmailSender:
    """Factory: trả adapter phù hợp với môi trường."""
    if app_env.lower() == "production":
        from app.config import settings as s

        return SmtpEmailAdapter(
            host=s.smtp_host,
            port=int(s.smtp_port),
            user=s.smtp_user,
            password=s.smtp_password,
            from_addr=s.smtp_from,
            use_tls=s.smtp_use_tls,
        )
    return ConsoleEmailAdapter()
