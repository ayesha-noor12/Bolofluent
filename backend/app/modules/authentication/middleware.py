"""Auth guard implemented as FastAPI dependencies (the idiomatic way to protect routes)."""
from dataclasses import dataclass
from typing import Any

from fastapi import Depends, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.modules.authentication.config import get_settings
from app.modules.authentication.errors import AppError
from app.modules.authentication.supabase_client import get_admin_client, new_anon_client, user_scoped_client
from app.modules.authentication.service import AuthService

bearer_scheme = HTTPBearer(auto_error=False, description="Supabase access token")


def get_auth_service() -> AuthService:
    return AuthService(get_settings(), new_anon_client, get_admin_client(), user_scoped_client)


def get_access_token(creds: HTTPAuthorizationCredentials | None = Depends(bearer_scheme)) -> str:
    if creds is None or creds.scheme.lower() != "bearer" or not creds.credentials:
        raise AppError(status.HTTP_401_UNAUTHORIZED, "Missing access token")
    return creds.credentials


@dataclass
class CurrentUser:
    id: str
    access_token: str
    data: dict[str, Any]

    @property
    def is_admin(self) -> bool:
        return self.data.get("role") == "admin"


def get_current_user(
    token: str = Depends(get_access_token),
    service: AuthService = Depends(get_auth_service),
) -> CurrentUser:
    user = service.get_user(token)
    return CurrentUser(id=user["id"], access_token=token, data=user)


def require_admin(user: CurrentUser = Depends(get_current_user)) -> CurrentUser:
    if not user.is_admin:
        raise AppError(status.HTTP_403_FORBIDDEN, "Administrators only")
    return user
