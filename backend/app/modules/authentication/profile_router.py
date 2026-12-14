"""Example protected routes. Uses the user's own token so Supabase RLS is enforced."""
from fastapi import APIRouter, Depends

from app.modules.authentication.middleware import CurrentUser, get_auth_service, get_current_user, require_admin
from app.modules.authentication.schemas import ApiResponse, ErrorResponse, ProfileUpdateRequest
from app.modules.authentication.service import AuthService

router = APIRouter(prefix="/api", tags=["Profile (protected)"])
E = {c: {"model": ErrorResponse} for c in (400, 401, 403, 404, 422)}


@router.get("/profile", response_model=ApiResponse[dict], responses=E)
def get_profile(user: CurrentUser = Depends(get_current_user), svc: AuthService = Depends(get_auth_service)):
    return ApiResponse(message="Profile", data=svc.get_profile(user.access_token, user.id))


@router.patch("/profile", response_model=ApiResponse[dict], responses=E)
def update_profile(body: ProfileUpdateRequest, user: CurrentUser = Depends(get_current_user),
                   svc: AuthService = Depends(get_auth_service)):
    changes = body.model_dump(exclude_unset=True)
    return ApiResponse(message="Profile updated", data=svc.update_profile(user.access_token, user.id, changes))


@router.get("/admin/ping", response_model=ApiResponse[None], responses=E, tags=["Admin"])
def admin_ping(_: CurrentUser = Depends(require_admin)):
    return ApiResponse(message="Hello admin")
