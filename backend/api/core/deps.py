import uuid

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt import PyJWKClient
from sqlalchemy.orm import Session

from api.core.config import settings
from database.connection import get_db
from database.tables.profile import Profile

# Reads the "Authorization: Bearer <token>" header.
# auto_error=False → we give our own clear error message when it's missing.
bearer_scheme = HTTPBearer(auto_error=False)

# Downloads Supabase's PUBLIC keys once and caches them.
_jwks_client: PyJWKClient | None = None


def _get_jwks_client() -> PyJWKClient:
    global _jwks_client
    if _jwks_client is None:
        _jwks_client = PyJWKClient(f"{settings.supabase_url}/auth/v1/.well-known/jwks.json")
    return _jwks_client


def _verify_token(token: str) -> dict:
    """Check the token's signature, expiry and audience. Return its claims."""
    try:
        signing_key = _get_jwks_client().get_signing_key_from_jwt(token)
        return jwt.decode(
            token,
            signing_key.key,
            algorithms=["ES256", "RS256"],   # Supabase's public-key algorithms
            audience="authenticated",        # tokens for logged-in users
        )
    except jwt.PyJWTError:
        # Covers: bad signature, expired, wrong audience, keys not reachable
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Your login is invalid or expired. Please log in again.",
        )


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> Profile:
    """Find out who is calling. Every protected endpoint uses this."""

    # 1) Who is it?
    if settings.dev_auth_bypass:
        user_id = uuid.UUID(settings.dev_user_id)   # pretend user (development only)
        claims: dict = {}
    else:
        if credentials is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Please log in first.",
            )
        claims = _verify_token(credentials.credentials)
        user_id = uuid.UUID(claims["sub"])          # "sub" = the user's UUID

    # 2) Find their profile; create it on their very first request
    profile = db.get(Profile, user_id)
    if profile is None:
        metadata = claims.get("user_metadata", {})
        profile = Profile(
            user_id=user_id,
            full_name=metadata.get("full_name") or "Learner",
            is_adult=bool(metadata.get("is_adult", False)),
        )
        db.add(profile)
        db.commit()
        db.refresh(profile)

    # 3) Suspended users are blocked (SRDS UC-09)
    if profile.status == "suspended":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Your account is suspended.",
        )

    return profile


def require_admin(user: Profile = Depends(get_current_user)) -> Profile:
    """Only for admin endpoints (SRDS 4.2.2: admin endpoints restricted by role)."""
    if user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admins only.",
        )
    return user