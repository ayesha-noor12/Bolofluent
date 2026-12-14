# Authentication module (FastAPI + Supabase Auth)

Email/password + Google sign-in, sessions, password recovery. Supabase owns passwords, tokens and the database; this API is a thin, secure layer on top.

All login code is in this folder (`backend/app/modules/authentication/`):

| File | Purpose |
|---|---|
| `router.py` | `/api/auth/*` endpoints (signup, login, Google, logout, refresh, password reset) |
| `profile_router.py` | `/api/profile` (my profile) and `/api/admin/ping` |
| `service.py` | All Supabase Auth logic |
| `middleware.py` | Token guard: `get_current_user`, `require_admin` |
| `schemas.py` | Request/response shapes |
| `validators.py` | Name and password rules |
| `supabase_client.py` | Supabase client factories |
| `config.py` | Login settings (read from `backend/.env`) |
| `errors.py` | `{success, message, data}` error format for `/api/...` routes |
| `001_create_profiles_reference.sql` | Original SQL, kept for reference only. It is now applied by the Alembic migration `b2d4f6a8c0e1_auth_profile_fields.py`, so **do not run it**. |

Tests: `backend/tests/authentication/`.

## 1. Supabase setup
1. Create a project at supabase.com.
2. From `backend/`, run `alembic upgrade head` (creates the profiles table, its access rules and the sign-up trigger).
3. **Project Settings -> API**: copy Project URL, anon/publishable key, service-role/secret key into `.env`.
4. **Authentication -> Providers -> Email**: enabled. Keep "Confirm email" ON for production (OFF is fine while developing).
5. **Authentication -> Sessions / JWT expiry**: set access token expiry to `900` (15 min).

### Google OAuth
1. Google Cloud Console -> APIs & Services -> **OAuth consent screen** (External) -> then **Credentials -> Create OAuth client ID -> Web application**.
2. **Authorized redirect URI** = the callback shown in Supabase under *Authentication -> Providers -> Google* (looks like `https://<ref>.supabase.co/auth/v1/callback`). This is Supabase's URL, not your backend's.
3. Copy the Client ID and Secret into Supabase (*Providers -> Google -> enable*). They never touch this backend.
4. **Authentication -> URL Configuration**:
   - Site URL: your frontend URL.
   - Redirect URLs (allow-list), add: `http://localhost:8000/api/auth/google/callback` (and your deployed `BACKEND_URL` version).

### Reset-password email template
Needed so the backend can verify the link server-side. **Authentication -> Email Templates -> Reset Password**, change the link to:
```html
<a href="{{ .RedirectTo }}?token_hash={{ .TokenHash }}&type=recovery">Reset password</a>
```
Your reset page reads `token_hash` from the URL and calls `POST /api/auth/reset-password`. Add the page URL (`SUPABASE_REDIRECT_URL`) to the Redirect URLs allow-list.

## 2. Run and test
See the main `README.md` in the project root: the login module runs as part of the one backend server.

## 3. Endpoints
All responses: `{ "success": bool, "message": str, "data": ... | null }`

| Method | Path | Auth | Purpose | Errors |
|---|---|---|---|---|
| POST | `/api/auth/signup` | no | Register (`full_name,email,password,city?,is_adult?`) | 409 duplicate, 422 invalid/weak password |
| POST | `/api/auth/login` | no | Returns `user` + `session` | 401 wrong creds, 403 unverified/suspended |
| GET | `/api/auth/google` | no | Starts Google sign-in. `?mode=json` returns the URL | |
| GET | `/api/auth/google/callback` | cookie | Exchanges code -> session | 400 cancelled/expired |
| POST | `/api/auth/logout` | Bearer | Revokes refresh token (`?everywhere=true` for all devices) | 401 |
| GET | `/api/auth/me` | Bearer | id, full_name, email, avatar_url, auth_provider | 401 |
| POST | `/api/auth/refresh` | no | `{refresh_token}` -> new session | 401 |
| POST | `/api/auth/forgot-password` | no | Always the same generic 200 | |
| POST | `/api/auth/reset-password` | no | `{token_hash,new_password}` | 400 expired link, 422 weak |
| GET/PATCH | `/api/profile` | Bearer | Own profile via RLS | 401, 404 |
| GET | `/api/admin/ping` | Bearer (admin) | Role-guard example | 403 |

Protect any new route with `user: CurrentUser = Depends(get_current_user)` (or `require_admin`).

## 4. Google flow
`GET /api/auth/google` (open in a browser) -> Google -> Supabase -> `GET /api/auth/google/callback`.
A short-lived httpOnly cookie carries the PKCE verifier, so start and callback must be in the same browser.
- **Web/testing:** callback returns the JSON session.
- **Flutter:** set `OAUTH_SUCCESS_REDIRECT=bolofluent://auth-callback`, open `/api/auth/google` with `flutter_web_auth_2`, and read `access_token` / `refresh_token` from the returned URL fragment.

## 5. Notes
- Endpoints are plain `def` on purpose: `supabase-py` is synchronous, and FastAPI runs these in a thread pool so the event loop is never blocked.
- A fresh Supabase client is created per auth call (clients hold session state). The service-role key is only used server-side.
- Logout revokes refresh tokens; an already-issued access token stays valid until it expires (hence the 15-min expiry).
- `get_current_user` calls Supabase `get_user` on every request (always accurate, one network hop).
- Not included yet: per-account lockout (5 wrong passwords -> 15 min, SRDS UC-01 A2). Supabase applies its own rate limits; add `slowapi` or a lockout table if your supervisor requires the exact rule.
