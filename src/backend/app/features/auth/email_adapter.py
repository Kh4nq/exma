"""Email adapter — tách biệt giao diện gửi email khỏi logic nghiệp vụ.

Môi trường dev/test: ConsoleEmailAdapter (in ra log, không cần SMTP).
Môi trường staging/prod: SmtpEmailAdapter (cần cấu hình SMTP thật).

Chọn adapter qua biến môi trường APP_ENV:
  - APP_ENV=development  → ConsoleEmailAdapter
  - APP_ENV=production   → SmtpEmailAdapter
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
        """Gửi mã OTP đến địa chỉ email.

        Args:
            to_email: Địa chỉ nhận.
            otp_code: Mã 6 chữ số dạng chuỗi, ví dụ "042817".
            purpose: "REGISTER" hoặc "LOGIN".
        """


class ConsoleEmailAdapter(EmailSender):
    """Dev adapter: in ra log thay vì gửi email thật.

    Dùng trong môi trường development và unit test để không cần SMTP.
    """

    def send_otp(self, *, to_email: str, otp_code: str, purpose: str) -> None:
        label = "Đăng ký" if purpose == "REGISTER" else "Đăng nhập"
        logger.info(
            "[DEV EMAIL] To=%s | %s OTP: %s (hết hạn sau 300 giây)",
            to_email,
            label,
            otp_code,
        )
        # In thêm ra stdout để dễ test qua docker logs
        print(
            f"\n{'='*50}\n"
            f"[DEV EMAIL] Gửi đến: {to_email}\n"
            f"Mục đích: {label}\n"
            f"Mã OTP: {otp_code}\n"
            f"{'='*50}\n"
        )


class SmtpEmailAdapter(EmailSender):
    """Prod adapter: gửi email qua SMTP thật.

    Cần các biến môi trường:
        SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD, SMTP_FROM
    """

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
        subject = f"[ExMa] Mã xác minh {label}: {otp_code}"

        body_text = (
            f"Xin chào,\n\n"
            f"Mã xác minh {label.lower()} của bạn là:\n\n"
            f"    {otp_code}\n\n"
            f"Mã có hiệu lực trong 5 phút. Không chia sẻ mã này với bất kỳ ai.\n\n"
            f"Nếu bạn không thực hiện yêu cầu này, hãy bỏ qua email này.\n\n"
            f"— Đội ngũ ExMa"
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
            # Log lỗi nhưng không để lỗi SMTP crash luồng auth
            logger.error("[SMTP ERROR] Không gửi được email đến %s: %s", to_email, exc)
            raise


def get_email_sender(app_env: str = "development") -> EmailSender:
    """Factory: trả adapter phù hợp với môi trường."""
    if app_env == "production":
        # Import settings ở đây để tránh circular import
        from app.config import settings as s  # noqa: PLC0415

        return SmtpEmailAdapter(
            host=getattr(s, "smtp_host", "smtp.gmail.com"),
            port=int(getattr(s, "smtp_port", 465)),
            user=getattr(s, "smtp_user", ""),
            password=getattr(s, "smtp_password", ""),
            from_addr=getattr(s, "smtp_from", "noreply@exma.app"),
        )
    return ConsoleEmailAdapter()
