from functools import lru_cache
from typing import Literal
from uuid import UUID

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_prefix="ANFILADA_", extra="ignore")

    env: Literal["dev", "test", "prod"] = "dev"
    database_url: str = "postgresql+psycopg://anfilada:anfilada@localhost:5432/anfilada"

    # Override in every non-dev environment.
    jwt_secret: str = "dev-only-insecure-secret-change-me"
    jwt_algorithm: str = "HS256"
    access_token_ttl_minutes: int = 30
    refresh_token_ttl_days: int = 30
    redis_url: str = "redis://127.0.0.1:6379/0"
    smtp_host: str = ""
    smtp_port: int = 587
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_from: str = ""

    @model_validator(mode="after")
    def production_settings(self) -> "Settings":
        if self.env == "prod":
            if len(self.jwt_secret) < 48 or self.jwt_secret.startswith("dev-only"):
                raise ValueError(
                    "Production requires a random JWT secret of at least 48 characters"
                )
            if not self.cors_origins or any(
                not origin.startswith("https://") or "*" in origin for origin in self.cors_origins
            ):
                raise ValueError("Production requires explicit HTTPS CORS origins")
        return self

    yandex_client_id: str = ""
    yandex_client_secret: str = ""

    content_root: str = "../content"
    organizer_user_ids: list[UUID] = []

    # JSON list in ANFILADA_CORS_ORIGINS. "*" is for dev, where phones on the LAN reach
    # the laptop by IP; production must list its real origins.
    cors_origins: list[str] = ["*"]

    # Live battles. Tests shrink these so a whole battle plays out in well under a second.
    battle_round_seconds: float = 15.0
    battle_countdown_seconds: float = 3.0
    # One countdown number per tick ("3", "2", "1"), so both players see it count down.
    battle_tick_seconds: float = 1.0
    # How long a round's result stays up before the next round, so it can be read.
    battle_result_seconds: float = 3.0


@lru_cache
def get_settings() -> Settings:
    return Settings()
