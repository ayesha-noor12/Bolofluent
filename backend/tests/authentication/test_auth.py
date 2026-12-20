import pytest
from supabase_auth.errors import AuthApiError

from tests.authentication.conftest import make_session, make_user

GOOD = {"full_name": "Ayesha", "email": "ayesha@gmail.com", "password": "StrongPassword123!"}


# ---------- signup ----------
def test_signup_success_requires_confirmation(client):
    r = client.post("/api/auth/signup", json=GOOD)
    assert r.status_code == 201
    body = r.json()
    assert body["success"] is True
    assert body["data"]["email_confirmation_required"] is True
    assert body["data"]["user"]["email"] == "ayesha@example.com"


def test_signup_success_with_session(client, fake):
    fake.signup_session = make_session()
    r = client.post("/api/auth/signup", json=GOOD)
    assert r.status_code == 201 and r.json()["data"]["session"]["access_token"]


def test_signup_duplicate_hidden_by_supabase(client, fake):
    fake.signup_user = make_user(identities=[])
    r = client.post("/api/auth/signup", json=GOOD)
    assert r.status_code == 409 and r.json()["success"] is False


def test_signup_duplicate_error(client, fake):
    fake.errors["sign_up"] = AuthApiError("User already registered", 422, "user_already_exists")
    assert client.post("/api/auth/signup", json=GOOD).status_code == 409


def test_signup_weak_password(client):
    r = client.post("/api/auth/signup", json={**GOOD, "password": "weakpass"})
    assert r.status_code == 422
    assert "Password must contain" in r.json()["message"]


@pytest.mark.parametrize("email", ["not-an-email", "a@yahoo.com", "a@gmail.com.pk", "a@notgmail.com", "@gmail.com"])
def test_signup_bad_email(client, fake, email):
    assert client.post("/api/auth/signup", json={**GOOD, "email": email}).status_code == 422
    assert not fake.calls


@pytest.mark.parametrize("name", ["Ayesha1", "123", "Ayesha Noor", "Ayesha!", "A", ""])
def test_signup_bad_name(client, name):
    assert client.post("/api/auth/signup", json={**GOOD, "full_name": name}).status_code == 422


@pytest.mark.parametrize("password", ["Short1!", "nouppercase1!", "NOLOWER123!", "NoNumber!!", "NoSpecial123",
                                      "Only space 123"])
def test_signup_password_rules(client, password):
    assert client.post("/api/auth/signup", json={**GOOD, "password": password}).status_code == 422


# ---------- login ----------
def test_login_success(client):
    r = client.post("/api/auth/login", json={"email": "ayesha@example.com", "password": "StrongPassword123!"})
    assert r.status_code == 200
    d = r.json()["data"]
    assert d["session"]["refresh_token"] == "refresh-1" and d["user"]["full_name"] == "Ayesha Noor"
    assert "password" not in r.text


def test_login_wrong_password(client, fake):
    fake.errors["sign_in_with_password"] = AuthApiError("Invalid login credentials", 400, "invalid_credentials")
    r = client.post("/api/auth/login", json={"email": "ayesha@example.com", "password": "nope"})
    assert r.status_code == 401
    assert r.json() == {"success": False, "message": "Invalid email or password", "data": None}


def test_login_unverified_email(client, fake):
    fake.errors["sign_in_with_password"] = AuthApiError("Email not confirmed", 400, "email_not_confirmed")
    assert client.post("/api/auth/login", json={"email": "a@b.com", "password": "x"}).status_code == 403


def test_login_suspended(client, fake):
    fake.profile["status"] = "suspended"
    r = client.post("/api/auth/login", json={"email": "a@b.com", "password": "x"})
    assert r.status_code == 403 and fake.signed_out


# ---------- google ----------
def test_google_url_json_sets_cookie(client, fake):
    r = client.get("/api/auth/google?mode=json")
    assert r.status_code == 200
    assert r.json()["data"]["url"].startswith("https://test.supabase.co/auth/v1/authorize")
    assert "bf_oauth_verifier" in r.headers["set-cookie"] and "HttpOnly" in r.headers["set-cookie"]
    opts = fake.calls[-1][1]["options"]
    assert opts["redirect_to"] == "http://testserver/api/auth/google/callback"


def test_google_redirect_mode(client):
    r = client.get("/api/auth/google", follow_redirects=False)
    assert r.status_code == 302 and "authorize" in r.headers["location"]


def test_google_callback_success(client, fake):
    client.cookies.set("bf_oauth_verifier", "verifier-123", path="/api/auth/google")
    r = client.get("/api/auth/google/callback?code=abc")
    assert r.status_code == 200
    assert r.json()["data"]["session"]["access_token"]
    assert ("exchange", {"auth_code": "abc", "code_verifier": "verifier-123",
                         "redirect_to": "http://testserver/api/auth/google/callback"}) in fake.calls


def test_google_callback_cancelled(client):
    r = client.get("/api/auth/google/callback?error=access_denied&error_description=cancelled")
    assert r.status_code == 400 and r.json()["message"] == "Google sign-in was cancelled"


def test_google_callback_missing_verifier(client):
    r = client.get("/api/auth/google/callback?code=abc")
    assert r.status_code == 400 and "expired" in r.json()["message"]


def test_google_callback_bad_code(client, fake):
    fake.errors["exchange_code_for_session"] = AuthApiError("invalid flow state", 404, "flow_state_not_found")
    client.cookies.set("bf_oauth_verifier", "verifier-123", path="/api/auth/google")
    assert client.get("/api/auth/google/callback?code=bad").status_code == 400


# ---------- protected routes ----------
def test_me_without_token(client):
    r = client.get("/api/auth/me")
    assert r.status_code == 401 and r.json()["message"] == "Missing access token"


def test_me_invalid_token(client):
    assert client.get("/api/auth/me", headers={"Authorization": "Bearer junk"}).status_code == 401


def test_me_valid_token(client, auth_header):
    r = client.get("/api/auth/me", headers=auth_header)
    assert r.status_code == 200
    u = r.json()["data"]
    assert u["id"] == "user-1" and u["auth_provider"] == "email" and u["full_name"] == "Ayesha Noor"


def test_profile_patch(client, auth_header):
    r = client.patch("/api/profile", headers=auth_header, json={"city": "Wah"})
    assert r.status_code == 200 and r.json()["success"] is True


def test_admin_route_forbidden_for_learner(client, auth_header):
    assert client.get("/api/admin/ping", headers=auth_header).status_code == 403


# ---------- logout / refresh ----------
def test_logout(client, fake, auth_header):
    r = client.post("/api/auth/logout", headers=auth_header)
    assert r.status_code == 200 and fake.signed_out[-1] == ("valid-access-token", "local")


def test_logout_without_token(client):
    assert client.post("/api/auth/logout").status_code == 401


def test_refresh_success(client):
    r = client.post("/api/auth/refresh", json={"refresh_token": "refresh-1"})
    assert r.status_code == 200 and r.json()["data"]["session"]["access_token"]


def test_refresh_invalid(client):
    assert client.post("/api/auth/refresh", json={"refresh_token": "old"}).status_code == 401


# ---------- password recovery ----------
def test_forgot_password_generic(client, fake):
    r = client.post("/api/auth/forgot-password", json={"email": "ayesha@example.com"})
    assert r.status_code == 200 and "If an account exists" in r.json()["message"]
    assert fake.calls[-1][2] == {"redirect_to": "http://localhost:3000/reset-password"}


def test_forgot_password_no_enumeration_on_error(client, fake):
    fake.errors["reset_password_for_email"] = AuthApiError("User not found", 400, "user_not_found")
    r = client.post("/api/auth/forgot-password", json={"email": "ghost@example.com"})
    assert r.status_code == 200 and "If an account exists" in r.json()["message"]


def test_reset_password_success(client, fake):
    r = client.post("/api/auth/reset-password", json={"token_hash": "good-hash", "new_password": "NewStrong123!"})
    assert r.status_code == 200
    assert ("update_user", {"password": "NewStrong123!"}) in fake.calls
    assert fake.signed_out[-1][1] == "global"


def test_reset_password_expired_link(client):
    r = client.post("/api/auth/reset-password", json={"token_hash": "old", "new_password": "NewStrong123!"})
    assert r.status_code == 400 and "expired" in r.json()["message"]


def test_reset_password_with_code(client, fake):
    r = client.post("/api/auth/reset-password",
                    json={"email": "Ayesha@gmail.com", "code": " 123456 ", "new_password": "NewStrong123!"})
    assert r.status_code == 200
    assert ("verify_otp", {"email": "ayesha@gmail.com", "token": "123456", "type": "recovery"}) in fake.calls
    assert ("update_user", {"password": "NewStrong123!"}) in fake.calls


def test_reset_password_wrong_code(client, fake):
    r = client.post("/api/auth/reset-password",
                    json={"email": "ayesha@gmail.com", "code": "999999", "new_password": "NewStrong123!"})
    assert r.status_code == 400 and "expired" in r.json()["message"]
    assert not [c for c in fake.calls if c[0] == "update_user"]


@pytest.mark.parametrize("proof", [{}, {"email": "a@gmail.com"}, {"code": "123456"}])
def test_reset_password_needs_email_and_code(client, proof):
    assert client.post("/api/auth/reset-password", json={**proof, "new_password": "NewStrong123!"}).status_code == 422


def test_reset_password_weak(client):
    r = client.post("/api/auth/reset-password", json={"token_hash": "good-hash", "new_password": "short"})
    assert r.status_code == 422
