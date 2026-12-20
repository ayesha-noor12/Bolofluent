from fastapi import APIRouter, Depends, Query, Request, status
from fastapi.responses import JSONResponse, RedirectResponse
from urllib.parse import urlencode

from api.modules.authentication.config import get_settings
from api.modules.authentication.errors import AppError
from api.modules.authentication.middleware import CurrentUser, get_auth_service, get_current_user
from api.modules.authentication.schemas import (ApiResponse, AuthData, ErrorResponse, ForgotPasswordRequest, LoginRequest,
                                     OAuthUrlData, RefreshRequest, ResetPasswordRequest, SignupData,
                                     SignupRequest, UserOut)
from api.modules.authentication.service import AuthService

router = APIRouter(prefix="/api/auth", tags=["Authentication"])

E = {c: {"model": ErrorResponse} for c in (400, 401, 403, 409, 422, 429, 500)}


@router.post("/signup", response_model=ApiResponse[SignupData], status_code=status.HTTP_201_CREATED,
             summary="Register with email and password", responses=E)
def signup(body: SignupRequest, svc: AuthService = Depends(get_auth_service)):
    data = svc.signup(body.full_name, body.email, body.password, body.city, body.is_adult)
    msg = ("Account created. Check your email to verify your account"
           if data["email_confirmation_required"] else "Account created")
    return ApiResponse(message=msg, data=data)


@router.post("/login", response_model=ApiResponse[AuthData], summary="Log in with email and password", responses=E)
def login(body: LoginRequest, svc: AuthService = Depends(get_auth_service)):
    return ApiResponse(message="Login successful", data=svc.login(body.email, body.password))


@router.get("/google", summary="Start Google sign-in",
            description="Open this URL in a browser. `mode=redirect` (default) sends the browser to Google; "
                        "`mode=json` returns the URL. Either way a short-lived httpOnly cookie holds the PKCE "
                        "verifier, so the callback must happen in the same browser.",
            responses={200: {"model": ApiResponse[OAuthUrlData]}, 302: {"description": "Redirect to Google"}, **E})
def google_start(mode: str = Query("redirect", pattern="^(redirect|json)$"),
                 svc: AuthService = Depends(get_auth_service)):
    s = get_settings()
    url, verifier = svc.google_authorize()
    resp = (RedirectResponse(url, status_code=status.HTTP_302_FOUND) if mode == "redirect"
            else JSONResponse(ApiResponse(message="Google authorization URL", data={"url": url}).model_dump()))
    resp.set_cookie(s.oauth_cookie_name, verifier, max_age=s.oauth_cookie_max_age, httponly=True,
                    secure=s.secure_cookies, samesite="lax", path="/api/auth/google")
    return resp


@router.get("/google/callback", response_model=ApiResponse[AuthData], summary="Google OAuth callback",
            description="Supabase redirects here after Google. Exchanges the code for a session. If "
                        "OAUTH_SUCCESS_REDIRECT is set, redirects there with tokens in the URL fragment.",
            responses=E)
def google_callback(request: Request, code: str | None = None, error: str | None = None,
                    error_description: str | None = None, svc: AuthService = Depends(get_auth_service)):
    s = get_settings()
    verifier = request.cookies.get(s.oauth_cookie_name)
    try:
        data = svc.google_callback(code, verifier, error, error_description)
    except AppError as exc:
        resp = (RedirectResponse(f"{s.oauth_success_redirect}#{urlencode({'error': exc.message})}")
                if s.oauth_success_redirect
                else JSONResponse({"success": False, "message": exc.message, "data": None},
                                  status_code=exc.status_code))
        resp.delete_cookie(s.oauth_cookie_name, path="/api/auth/google")
        return resp

    if s.oauth_success_redirect:
        sess = data["session"]
        frag = urlencode({k: sess[k] for k in ("access_token", "refresh_token", "expires_in", "token_type")})
        resp = RedirectResponse(f"{s.oauth_success_redirect}#{frag}", status_code=status.HTTP_302_FOUND)
    else:
        resp = JSONResponse(ApiResponse(message="Login successful", data=data).model_dump())
    resp.delete_cookie(s.oauth_cookie_name, path="/api/auth/google")
    return resp


@router.post("/logout", response_model=ApiResponse[None], summary="Log out (revokes refresh token)", responses=E)
def logout(everywhere: bool = Query(False, description="Log out from all devices"),
           user: CurrentUser = Depends(get_current_user), svc: AuthService = Depends(get_auth_service)):
    svc.logout(user.access_token, everywhere)
    return ApiResponse(message="Logged out")


@router.get("/me", response_model=ApiResponse[UserOut], summary="Current user", responses=E)
def me(user: CurrentUser = Depends(get_current_user)):
    return ApiResponse(message="Current user", data=user.data)


@router.post("/refresh", response_model=ApiResponse[AuthData], summary="Refresh the session", responses=E)
def refresh(body: RefreshRequest, svc: AuthService = Depends(get_auth_service)):
    return ApiResponse(message="Session refreshed", data=svc.refresh(body.refresh_token))


@router.post("/forgot-password", response_model=ApiResponse[None], summary="Send password reset email",
             responses=E)
def forgot_password(body: ForgotPasswordRequest, svc: AuthService = Depends(get_auth_service)):
    svc.forgot_password(body.email)
    return ApiResponse(message="If an account exists for this email, a reset code has been sent")


@router.post("/reset-password", response_model=ApiResponse[None], summary="Set a new password", responses=E)
def reset_password(body: ResetPasswordRequest, svc: AuthService = Depends(get_auth_service)):
    svc.reset_password(body.new_password, body.token_hash, body.email, body.code)
    return ApiResponse(message="Password updated. Please log in with your new password")
