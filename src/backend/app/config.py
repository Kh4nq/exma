import os
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit

from pydantic import field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


def has_pgbouncer_query_param(url: str) -> bool:
    """Return True when the URL carries a truthy pgbouncer query parameter."""
    parsed = urlsplit(url.strip())
    return any(
        k.lower() == "pgbouncer" and v.strip().lower() in ("true", "1", "yes")
        for k, v in parse_qsl(parsed.query, keep_blank_values=True)
    )


def normalize_database_url(url: str, *, ssl_require: bool = False) -> str:
    """Normalize Cloud PostgreSQL URL prefixes, strip unsupported pgbouncer param, and optionally add sslmode=require."""
    normalized = url.strip()
    if normalized.startswith("postgres://"):
        normalized = "postgresql://" + normalized[len("postgres://") :]

    if normalized.startswith("postgresql"):
        parsed = urlsplit(normalized)
        query_items = parse_qsl(parsed.query, keep_blank_values=True)
        filtered_items = [
            (k, v) for k, v in query_items if k.lower() != "pgbouncer"
        ]
        changed = len(filtered_items) != len(query_items)
        if ssl_require and not any(k.lower() == "sslmode" for k, _ in filtered_items):
            filtered_items.append(("sslmode", "require"))
            changed = True
        if changed:
            normalized = urlunsplit(
                parsed._replace(query=urlencode(filtered_items))
            )
    return normalized


class Settings(BaseSettings):
    """Application settings loaded from environment variables / .env."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "ExMa Backend API"
    app_version: str = "0.1.0"
    app_commit_sha: str = ""
    app_env: str = "development"
    api_prefix: str = "/api/v1"
    database_url: str = "postgresql://admin:exmapostgres@localhost:5432/fastapidb"
    database_ssl_require: bool = False
    database_pgbouncer_safe: bool = False
    jwt_secret: str = "exma_dev_only_jwt_secret_key_min_32_bytes_2026"
    cors_origins: str = "*"

    # QR storage backend: "local" (Persistent Volume / local disk) or "s3" (R2 / S3 / Supabase S3)
    qr_storage_backend: str = "local"
    private_qr_dir: str = "/app/private_qr"
    qr_s3_bucket: str = ""
    qr_s3_endpoint: str = ""
    qr_s3_region: str = "auto"
    qr_s3_access_key: str = ""
    qr_s3_secret_key: str = ""
    qr_s3_key_prefix: str = "private_qr"
    qr_s3_timeout_seconds: float = 10.0

    # Optional HTTP Cron secret for POST /api/v1/internal/cron/cleanup
    cron_secret: str = ""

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

    @model_validator(mode="after")
    def _normalize_db_url(self) -> "Settings":
        if has_pgbouncer_query_param(self.database_url):
            self.database_pgbouncer_safe = True
        self.database_url = normalize_database_url(
            self.database_url,
            ssl_require=self.database_ssl_require,
        )
        if not self.app_commit_sha.strip():
            for env_name in (
                "APP_COMMIT_SHA",
                "RENDER_GIT_COMMIT",
                "RAILWAY_GIT_COMMIT_SHA",
                "GIT_COMMIT_SHA",
            ):
                val = os.getenv(env_name, "").strip()
                if val:
                    self.app_commit_sha = val
                    break
        return self


settings = Settings()
