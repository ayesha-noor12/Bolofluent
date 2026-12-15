import os

os.environ.setdefault("SUPABASE_URL", "https://test.supabase.co")
os.environ.setdefault("SUPABASE_ANON_KEY", "anon-test")
os.environ.setdefault("SUPABASE_SERVICE_ROLE_KEY", "service-test")
os.environ.setdefault("BACKEND_URL", "http://testserver")
os.environ.setdefault("FRONTEND_URL", "http://localhost:3000")
# The tests expect the Google callback to answer with JSON, whatever the real .env says
os.environ["OAUTH_SUCCESS_REDIRECT"] = ""
os.environ["SUPABASE_REDIRECT_URL"] = ""

from types import SimpleNamespace  # noqa: E402

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402
from supabase_auth.errors import AuthApiError  # noqa: E402

from app.modules.authentication.config import get_settings  # noqa: E402
from app.main import app  # noqa: E402
from app.modules.authentication.middleware import get_auth_service  # noqa: E402
from app.modules.authentication.service import AuthService  # noqa: E402

# app.main may already have read the real .env; use the test values above instead
get_settings.cache_clear()

VALID_TOKEN = "valid-access-token"


def make_user(**kw):
    base = dict(id="user-1", email="ayesha@example.com", user_metadata={"full_name": "Ayesha Noor"},
                app_metadata={"provider": "email", "providers": ["email"]}, identities=[{"id": "i1"}],
                email_confirmed_at="2026-12-01T00:00:00Z")
    base.update(kw)
    return SimpleNamespace(**base)


def make_session():
    return SimpleNamespace(access_token=VALID_TOKEN, refresh_token="refresh-1", expires_in=3600,
                           expires_at=9999999999, token_type="bearer")


class FakeQuery:
    def __init__(self, row):
        self._row = row
        self._write = False

    def __getattr__(self, name):  # select/eq/update/upsert/maybe_single chain
        def step(*a, **k):
            if name in ("update", "upsert"):
                self._write = True
            return self
        return step

    def execute(self):
        if self._row is None:
            return None
        return SimpleNamespace(data=[self._row] if self._write else self._row)


class FakeAuth:
    def __init__(self, fake):
        self.f = fake

    def _maybe_raise(self, name):
        if name in self.f.errors:
            raise self.f.errors[name]

    def sign_up(self, creds):
        self._maybe_raise("sign_up")
        self.f.calls.append(("sign_up", creds))
        return SimpleNamespace(user=self.f.signup_user or make_user(), session=self.f.signup_session)

    def sign_in_with_password(self, creds):
        self._maybe_raise("sign_in_with_password")
        return SimpleNamespace(user=make_user(), session=make_session())

    def sign_in_with_oauth(self, creds):
        self.f.calls.append(("sign_in_with_oauth", creds))
        self.f.last_storage.set_item("sb-test-auth-token-code-verifier", "verifier-123")
        return SimpleNamespace(provider="google", url="https://test.supabase.co/auth/v1/authorize?provider=google")

    def exchange_code_for_session(self, params):
        self._maybe_raise("exchange_code_for_session")
        self.f.calls.append(("exchange", params))
        return SimpleNamespace(user=make_user(app_metadata={"provider": "google", "providers": ["google"]}),
                               session=make_session())

    def get_user(self, jwt):
        if jwt != VALID_TOKEN:
            raise AuthApiError("invalid JWT", 403, "bad_jwt")
        return SimpleNamespace(user=make_user())

    def refresh_session(self, token):
        if token != "refresh-1":
            raise AuthApiError("Invalid Refresh Token", 400, "refresh_token_not_found")
        return SimpleNamespace(user=make_user(), session=make_session())

    def reset_password_for_email(self, email, options=None):
        self.f.calls.append(("reset_password_for_email", email, options))
        self._maybe_raise("reset_password_for_email")

    def verify_otp(self, params):
        self.f.calls.append(("verify_otp", params))
        if params.get("token_hash") != "good-hash" and params.get("token") != "123456":
            raise AuthApiError("Token has expired or is invalid", 403, "otp_expired")
        return SimpleNamespace(user=make_user(), session=make_session())

    def update_user(self, attrs):
        self.f.calls.append(("update_user", attrs))
        return SimpleNamespace(user=make_user())


class FakeSupabase:
    def __init__(self):
        self.errors: dict[str, Exception] = {}
        self.calls: list = []
        self.profile = {"id": "user-1", "full_name": "Ayesha Noor", "email": "ayesha@example.com",
                        "auth_provider": "email", "role": "learner", "status": "active", "is_adult": True}
        self.signup_user = None
        self.signup_session = None
        self.last_storage = None
        self.auth = FakeAuth(self)
        self.signed_out = []
        fake = self
        self.auth.admin = SimpleNamespace(sign_out=lambda jwt, scope="global": fake.signed_out.append((jwt, scope)))
        self.postgrest = SimpleNamespace(auth=lambda token: None)

    def table(self, _name):
        return FakeQuery(self.profile)

    def anon_factory(self, storage=None, flow_type="pkce"):
        self.last_storage = storage
        return self


@pytest.fixture
def fake():
    return FakeSupabase()


@pytest.fixture
def client(fake):
    svc = AuthService(get_settings(), fake.anon_factory, fake, lambda token: fake)
    app.dependency_overrides[get_auth_service] = lambda: svc
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


@pytest.fixture
def auth_header():
    return {"Authorization": f"Bearer {VALID_TOKEN}"}
