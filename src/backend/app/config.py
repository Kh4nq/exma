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
    jwt_secret: str = "change_me_dev_secret_key"
    firebase_credentials_path: str = ""


settings = Settings()
