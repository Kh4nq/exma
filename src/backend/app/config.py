from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables / .env."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "ExMa Backend API"
    app_version: str = "0.1.0"
    app_env: str = "development"
    api_prefix: str = "/api/v1"
    database_url: str = "postgresql://admin:exmapostgres@localhost:5432/fastapidb"
    jwt_secret: str = "exma_dev_only_jwt_secret_key_min_32_bytes_2026"
    cors_origins: str = "*"

    # HTTP Email API settings (preferred over SMTP on Cloud Hosting)
    email_provider: str = ""  # "", "http", "smtp", "console"
    email_api_provider: str = "brevo"  # "brevo" | "resend"
    email_api_key: str = ""
    email_api_url: str = ""
    email_from: str = "noreply@exma.app"
    email_from_name: str = "ExMa"
    email_http_timeout_seconds: float = 4.0
    email_http_max_retries: int = 2

    # SMTP settings (fallback in staging/production when smtp_host & smtp_user are configured)
    smtp_host: str = "smtp.gmail.com"
    smtp_port: int = 465
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_from: str = "noreply@exma.app"
    smtp_use_tls: bool = True
    smtp_use_ssl: bool | None = None

    @field_validator("smtp_use_ssl", mode="before")
    @classmethod
    def _empty_str_to_none(cls, value: object) -> object:
        if isinstance(value, str) and not value.strip():
            return None
        return value

    # Dev-only fixed OTP for multi-account stage demo (ONLY active when app_env == "development")
    demo_fixed_otp: str = ""

    # Firebase Cloud Messaging service account path or JSON/base64 env var
    firebase_credentials_path: str = ""
    firebase_credentials_json: str = ""


settings = Settings()
