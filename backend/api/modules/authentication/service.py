"""All Supabase Auth logic lives here; routes stay thin."""
import logging
from collections.abc import Callable
from datetime import datetime, timezone
from typing import Any

import httpx
from fastapi import status
from supabase import Client
from supabase_auth import SyncMemoryStorage
from supabase_auth.errors import AuthApiError, AuthError

from api.modules.authentication.config import Settings
from api.modules.authentication.errors import AppError

logger = logging.getLogger("api.auth")

# Supabase error code -> (HTTP status, user-safe message)
_ERROR_MAP: dict[str, tuple[int, str]] = {
    "invalid_credentials": (401, "Invalid email or password"),
    "email_not_confirmed": (403, "Please verify your email before logging in"),
    "user_already_exists": (409, "An account with this email already exists"),
    "email_exists": (409, "An account with this email already exists"),
    "weak_password": (400, "Password is too weak"),
    "same_password": (400, "New password must be different from the old one. Request a new code and try again"),
    "otp_expired": (400, "This code or link is wrong or has expired. Request a new one"),
    "email_address_not_authorized": (503, "We could not send the email. Please try again later"),
    "bad_jwt": (401, "Invalid or expired token"),
    "session_not_found": (401, "Session not found. Please log in again"),
    "session_expired": (401, "Session expired. Please log in again"),
    "refresh_token_not_found": (401, "Invalid or expired refresh token"),
    "refresh_token_already_used": (401, "Invalid or expired refresh token"),
    "user_not_found": (401, "Invalid or expired token"),
    "user_banned": (403, "This account is suspended"),
    "over_request_rate_limit": (429, "Too many requests. Please wait and try again"),
    "over_email_send_rate_limit": (429, "Too many emails sent. Please wait and try again"),
    "flow_state_not_found": (400, "Sign-in session expired. Please start again"),
    "flow_state_expired": (400, "Sign-in session expired. Please start again"),
    "bad_code_verifier": (400, "Sign-in session expired. Please start again"),
}


def _to_app_error(exc: Exception, fallback_status: int = 400, fallback_msg: str = "Authentication failed") -> AppError:
    if isinstance(exc, AuthApiError):
        code = str(exc.code) if exc.code else ""
        if code in _ERROR_MAP:
            return AppError(*_ERROR_MAP[code])
        if exc.status and exc.status >= 500:
            return AppError(status.HTTP_502_BAD_GATEWAY, "Authentication service unavailable. Try again later")
        logger.info("Unmapped Supabase auth error code=%s status=%s", code, exc.status)
        return AppError(fallback_status, fallback_msg)
    if isinstance(exc, httpx.HTTPError):
        return AppError(status.HTTP_503_SERVICE_UNAVAILABLE, "Authentication service unreachable. Try again later")
    if isinstance(exc, AuthError):
        return AppError(fallback_status, fallback_msg)
    raise exc


class AuthService:
    def __init__(
        self,
        settings: Settings,
        anon_factory: Callable[..., Client],
        admin_client: Client,
        user_client_factory: Callable[[str], Client],
    ):
        self.s = settings
        self.new_anon = anon_factory
        self.admin = admin_client
        self.user_client = user_client_factory

    # ---------------- helpers ----------------
    def _get_profile(self, user_id: str) -> dict[str, Any] | None:
        try:
            res = self.admin.table("profiles").select("*").eq("user_id", user_id).maybe_single().execute()
        except Exception:
            logger.exception("Profile lookup failed")
            return None
        return res.data if res else None

    def _user_out(self, user: Any, profile: dict[str, Any] | None = None) -> dict[str, Any]:
        meta = user.user_metadata or {}
        app_meta = user.app_metadata or {}
        p = profile or {}
        return {
            "id": str(user.id),
            "full_name": p.get("full_name") or meta.get("full_name") or meta.get("name"),
            "email": user.email,
            "avatar_url": p.get("avatar_url") or meta.get("avatar_url") or meta.get("picture"),
            "auth_provider": p.get("auth_provider") or app_meta.get("provider"),
            "providers": app_meta.get("providers") or [],
            "email_verified": bool(getattr(user, "email_confirmed_at", None)),
            "role": p.get("role", "learner"),
            "city": p.get("city") or meta.get("city"),
            "is_adult": bool(p.get("is_adult", meta.get("is_adult", False))),
            "status": p.get("status", "active"),
        }

    @staticmethod
    def _session_out(session: Any) -> dict[str, Any] | None:
        if not session:
            return None
        return {
            "access_token": session.access_token,
            "refresh_token": session.refresh_token,
            "expires_in": session.expires_in,
            "expires_at": session.expires_at,
            "token_type": session.token_type or "bearer",
        }

    def _ensure_active(self, profile: dict[str, Any] | None, access_token: str | None = None) -> None:
        if profile and profile.get("status") == "suspended":
            if access_token:
                try:
                    self.admin.auth.admin.sign_out(access_token, "local")
                except Exception:
                    pass
            raise AppError(status.HTTP_403_FORBIDDEN, "This account is suspended")

    # ---------------- email / password ----------------
    def signup(self, full_name: str, email: str, password: str, city: str | None, is_adult: bool) -> dict:
        client = self.new_anon(flow_type="implicit")
        try:
            res = client.auth.sign_up({
                "email": email.lower(),
                "password": password,
                "options": {
                    "data": {"full_name": full_name, "city": city, "is_adult": is_adult},
                    "email_redirect_to": self.s.signup_email_url,
                },
            })
        except Exception as exc:
            raise _to_app_error(exc, fallback_msg="Could not create account")

        user = res.user
        if user is None:
            raise AppError(status.HTTP_400_BAD_REQUEST, "Could not create account")
        # With email confirmation ON, Supabase hides duplicates by returning a user with no identities.
        if user.identities is not None and len(user.identities) == 0:
            raise AppError(*_ERROR_MAP["user_already_exists"])

        profile = self._get_profile(str(user.id))
        return {
            "user": self._user_out(user, profile),
            "session": self._session_out(res.session),
            "email_confirmation_required": res.session is None,
        }

    def login(self, email: str, password: str) -> dict:
        client = self.new_anon()
        try:
            res = client.auth.sign_in_with_password({"email": email.lower(), "password": password})
        except Exception as exc:
            raise _to_app_error(exc, status.HTTP_401_UNAUTHORIZED, "Invalid email or password")
        if not res.session or not res.user:
            raise AppError(status.HTTP_401_UNAUTHORIZED, "Invalid email or password")
        profile = self._get_profile(str(res.user.id))
        self._ensure_active(profile, res.session.access_token)
        return {"user": self._user_out(res.user, profile), "session": self._session_out(res.session)}

    # ---------------- Google OAuth (PKCE) ----------------
    def google_authorize(self) -> tuple[str, str]:
        """Returns (google_url, code_verifier). The verifier must come back on the callback."""
        storage = SyncMemoryStorage()
        client = self.new_anon(storage)
        try:
            res = client.auth.sign_in_with_oauth({
                "provider": "google",
                "options": {
                    "redirect_to": self.s.google_callback_url,
                    "query_params": {"prompt": "select_account"},
                },
            })
        except Exception as exc:
            raise _to_app_error(exc, fallback_msg="Could not start Google sign-in")
        verifier = next((v for k, v in storage.storage.items() if k.endswith("-code-verifier")), None)
        if not verifier:
            raise AppError(status.HTTP_500_INTERNAL_SERVER_ERROR, "Could not start Google sign-in")
        return res.url, verifier.partition("/")[0]

    def google_callback(self, code: str | None, verifier: str | None,
                        error: str | None = None, error_description: str | None = None) -> dict:
        if error:
            logger.info("Google OAuth returned error=%s", error)
            if error == "access_denied":
                raise AppError(status.HTTP_400_BAD_REQUEST, "Google sign-in was cancelled")
            raise AppError(status.HTTP_400_BAD_REQUEST, "Google sign-in failed. Please try again")
        if not code:
            raise AppError(status.HTTP_400_BAD_REQUEST, "Missing authorization code")
        if not verifier:
            raise AppError(status.HTTP_400_BAD_REQUEST, "Sign-in session expired. Please start again")

        client = self.new_anon()
        try:
            res = client.auth.exchange_code_for_session({
                "auth_code": code,
                "code_verifier": verifier,
                "redirect_to": self.s.google_callback_url,
            })
        except Exception as exc:
            raise _to_app_error(exc, fallback_msg="Google sign-in failed. Please try again")
        if not res.session or not res.user:
            raise AppError(status.HTTP_400_BAD_REQUEST, "Google sign-in failed. Please try again")

        profile = self._upsert_oauth_profile(res.user)
        self._ensure_active(profile, res.session.access_token)
        return {"user": self._user_out(res.user, profile), "session": self._session_out(res.session)}

    def _upsert_oauth_profile(self, user: Any) -> dict[str, Any] | None:
        meta = user.user_metadata or {}
        existing = self._get_profile(str(user.id)) or {}
        row = {
            "user_id": str(user.id),
            "email": user.email,
            # keep a name the user already edited; fill it only if empty
            "full_name": existing.get("full_name") or meta.get("full_name") or meta.get("name"),
            "avatar_url": existing.get("avatar_url") or meta.get("avatar_url") or meta.get("picture"),
            "auth_provider": existing.get("auth_provider") or (user.app_metadata or {}).get("provider") or "google",
        }
        try:
            res = self.admin.table("profiles").upsert(row, on_conflict="user_id").execute()
            return (res.data or [existing or row])[0]
        except Exception:
            logger.exception("Profile upsert after Google sign-in failed")
            return existing or None

    # ---------------- session ----------------
    def get_user(self, access_token: str) -> dict:
        client = self.new_anon()
        try:
            res = client.auth.get_user(access_token)
        except Exception as exc:
            raise _to_app_error(exc, status.HTTP_401_UNAUTHORIZED, "Invalid or expired token")
        if not res or not res.user:
            raise AppError(status.HTTP_401_UNAUTHORIZED, "Invalid or expired token")
        profile = self._get_profile(str(res.user.id))
        self._ensure_active(profile)
        return self._user_out(res.user, profile)

    def refresh(self, refresh_token: str) -> dict:
        client = self.new_anon()
        try:
            res = client.auth.refresh_session(refresh_token)
        except Exception as exc:
            raise _to_app_error(exc, status.HTTP_401_UNAUTHORIZED, "Invalid or expired refresh token")
        if not res.session or not res.user:
            raise AppError(status.HTTP_401_UNAUTHORIZED, "Invalid or expired refresh token")
        profile = self._get_profile(str(res.user.id))
        self._ensure_active(profile, res.session.access_token)
        return {"user": self._user_out(res.user, profile), "session": self._session_out(res.session)}

    def logout(self, access_token: str, everywhere: bool = False) -> None:
        """Revokes the refresh token(s). The access token itself stays valid until it expires."""
        try:
            self.admin.auth.admin.sign_out(access_token, "global" if everywhere else "local")
        except Exception as exc:
            raise _to_app_error(exc, status.HTTP_401_UNAUTHORIZED, "Invalid or expired session")

    # ---------------- password recovery ----------------
    def forgot_password(self, email: str) -> None:
        client = self.new_anon(flow_type="implicit")
        try:
            client.auth.reset_password_for_email(email.lower(), {"redirect_to": self.s.reset_email_url})
        except Exception as exc:
            # Never reveal whether the email exists; just log the reason.
            logger.warning("Password reset email not sent: %s (%s)", type(exc).__name__, getattr(exc, "code", None))

    def reset_password(self, new_password: str, token_hash: str | None = None,
                       email: str | None = None, code: str | None = None) -> None:
        """Checks the emailed link (token_hash) or the emailed code, then sets the new password."""
        proof = {"token_hash": token_hash} if token_hash else {"email": email.lower(), "token": code.strip()}
        client = self.new_anon()
        try:
            res = client.auth.verify_otp({**proof, "type": "recovery"})
        except Exception as exc:
            raise _to_app_error(exc, fallback_msg=_ERROR_MAP["otp_expired"][1])
        if not res.session:
            raise AppError(*_ERROR_MAP["otp_expired"])
        try:
            client.auth.update_user({"password": new_password})
        except Exception as exc:
            raise _to_app_error(exc, fallback_msg="Could not update password")
        # Log out every session so the old password's sessions die too.
        try:
            self.admin.auth.admin.sign_out(res.session.access_token, "global")
        except Exception:
            logger.warning("Could not revoke sessions after password reset")

    # ---------------- profile (RLS-protected) ----------------
    def get_profile(self, access_token: str, user_id: str) -> dict[str, Any]:
        client = self.user_client(access_token)
        res = client.table("profiles").select("*").eq("user_id", user_id).maybe_single().execute()
        if not res or not res.data:
            raise AppError(status.HTTP_404_NOT_FOUND, "Profile not found")
        return res.data

    def update_profile(self, access_token: str, user_id: str, changes: dict[str, Any]) -> dict[str, Any]:
        if not changes:
            raise AppError(status.HTTP_400_BAD_REQUEST, "Nothing to update")
        changes["updated_at"] = datetime.now(timezone.utc).isoformat()
        client = self.user_client(access_token)
        res = client.table("profiles").update(changes).eq("user_id", user_id).execute()
        if not res.data:
            raise AppError(status.HTTP_404_NOT_FOUND, "Profile not found")
        return res.data[0]
