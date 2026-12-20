from functools import lru_cache
from pathlib import Path

from pydantic import AliasChoices, Field
from pydantic_settings import BaseSettings, SettingsConfigDict

_ROOT = Path(__file__).resolve().parents[4]


class Settings(BaseSettings):
    # Same .env files as api/core/config.py (BoloFluent/.env, then backend/.env)
    model_config = SettingsConfigDict(env_file=(_ROOT / ".env", _ROOT / "backend" / ".env"), env_file_encoding="utf-8", extra="ignore")

    supabase_url: str
    # Supabase calls these "anon / publishable" and "service_role / secret" keys; either name works
    supabase_anon_key: str = Field(
        validation_alias=AliasChoices("SUPABASE_ANON_KEY", "SUPABASE_PUBLISHABLE_KEY"))
    supabase_service_role_key: str = Field(
        validation_alias=AliasChoices("SUPABASE_SERVICE_ROLE_KEY", "SUPABASE_SECRET_KEY"))

    backend_url: str = "http://localhost:8000"
    frontend_url: str = "http://localhost:3000"
    supabase_redirect_url: str | None = None  # page opened by the password-reset email link
    oauth_success_redirect: str | None = None

    oauth_cookie_name: str = "bf_oauth_verifier"
    oauth_cookie_max_age: int = 600  # seconds

    @property
    def cors_origins(self) -> list[str]:
        return [o.strip().rstrip("/") for o in self.frontend_url.split(",") if o.strip()]

    @property
    def google_callback_url(self) -> str:
        return f"{self.backend_url.rstrip('/')}/api/auth/google/callback"

    @property
    def signup_email_url(self) -> str:
        """Page opened by the "confirm your email" link."""
        return self.oauth_success_redirect or self.cors_origins[0]

    @property
    def reset_email_url(self) -> str:
        """Page opened by the "reset your password" link."""
        return (self.supabase_redirect_url or self.oauth_success_redirect
                or f"{self.cors_origins[0]}/reset-password")

    @property
    def secure_cookies(self) -> bool:
        return self.backend_url.startswith("https://")


@lru_cache
def get_settings() -> Settings:
    return Settings()
