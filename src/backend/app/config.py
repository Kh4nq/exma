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

    # SMTP settings (used when app_env == "production")
    smtp_host: str = "smtp.gmail.com"
    smtp_port: int = 465
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_from: str = "noreply@exma.app"
    smtp_use_tls: bool = True

    # Dev-only fixed OTP for multi-account stage demo (ONLY active when app_env == "development")
    demo_fixed_otp: str = ""

    # Firebase Cloud Messaging service account path
    firebase_credentials_path: str = ""


settings = Settings()
