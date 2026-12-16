from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import Field, SecretStr, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=Path(__file__).resolve().parents[1] / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: Literal["development", "test", "production"] = "development"
    db_host: str = "127.0.0.1"
    db_port: int = Field(default=3306, ge=1, le=65535)
    db_name: Literal["water_monitoring"] = "water_monitoring"
    db_user: str = Field(min_length=1)
    db_password: SecretStr
    db_pool_size: int = Field(default=5, ge=1, le=32)
    db_connect_timeout: int = Field(default=5, ge=1, le=60)
    db_unix_socket: str | None = None
    jwt_secret: SecretStr = Field(min_length=32)
    jwt_issuer: str = "water-monitoring-api"
    jwt_audience: str = "water-monitoring-react"
    access_token_minutes: int = Field(default=30, ge=1, le=120)
    cors_origins: list[str] = ["http://localhost:5173", "http://127.0.0.1:5173"]

    @field_validator("jwt_secret")
    @classmethod
    def validate_secret(cls, value: SecretStr) -> SecretStr:
        secret = value.get_secret_value()
        if secret.startswith("replace-") or len(set(secret)) < 12:
            raise ValueError("JWT_SECRET must be a randomly generated secret")
        return value

    @field_validator("db_unix_socket", mode="before")
    @classmethod
    def empty_socket(cls, value: str | None) -> str | None:
        return value or None

    @field_validator("cors_origins")
    @classmethod
    def explicit_origins(cls, value: list[str]) -> list[str]:
        if any(origin == "*" or not origin.startswith(("http://", "https://")) for origin in value):
            raise ValueError("CORS_ORIGINS must contain explicit HTTP(S) origins")
        return value

    def connection_options(self) -> dict:
        options = {
            "host": self.db_host,
            "port": self.db_port,
            "database": self.db_name,
            "user": self.db_user,
            "password": self.db_password.get_secret_value(),
            "connection_timeout": self.db_connect_timeout,
            "autocommit": False,
            "charset": "utf8mb4",
            "time_zone": "+00:00",
        }
        if self.db_unix_socket:
            options["unix_socket"] = self.db_unix_socket
        return options


@lru_cache
def get_settings() -> Settings:
    return Settings()
