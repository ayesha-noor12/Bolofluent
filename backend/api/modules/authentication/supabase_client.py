"""Supabase client factories.

Auth calls (sign in, refresh, OAuth) store session state on the client object, so a
NEW anon client is created per request. Sharing one would leak sessions between users.
The service-role client is shared because it is only used for admin/table calls.
"""
from functools import lru_cache

from supabase import Client, ClientOptions, create_client
from supabase_auth import SyncMemoryStorage

from api.modules.authentication.config import get_settings


def new_anon_client(storage: SyncMemoryStorage | None = None, flow_type: str = "pkce") -> Client:
    """Google sign-in needs "pkce". Emails use "implicit", because the link or code may be
    opened on another device, where the PKCE secret does not exist."""
    s = get_settings()
    return create_client(
        s.supabase_url,
        s.supabase_anon_key,
        options=ClientOptions(
            auto_refresh_token=False,
            persist_session=False,
            flow_type=flow_type,
            storage=storage or SyncMemoryStorage(),
        ),
    )


def user_scoped_client(access_token: str) -> Client:
    """Anon client acting as the user, so Row Level Security applies."""
    client = new_anon_client()
    client.postgrest.auth(access_token)
    return client


@lru_cache
def get_admin_client() -> Client:
    s = get_settings()
    return create_client(
        s.supabase_url,
        s.supabase_service_role_key,
        options=ClientOptions(auto_refresh_token=False, persist_session=False),
    )
