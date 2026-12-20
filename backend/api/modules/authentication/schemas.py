from typing import Generic, TypeVar

from pydantic import BaseModel, EmailStr, Field, field_validator, model_validator

from api.modules.authentication.validators import (clean_full_name, validate_gmail, validate_password_strength,
                                                   validate_signup_name)

T = TypeVar("T")


class ApiResponse(BaseModel, Generic[T]):
    success: bool = True
    message: str
    data: T | None = None


class ErrorResponse(BaseModel):
    success: bool = False
    message: str
    data: None = None


# ---------- requests ----------
class SignupRequest(BaseModel):
    full_name: str = Field(examples=["Ayesha"], description="One name, letters only")
    email: EmailStr = Field(examples=["ayesha@gmail.com"], description="Must end in @gmail.com")
    password: str = Field(examples=["StrongPassword123!"])
    city: str | None = Field(default=None, max_length=100, description="Used later for peer matching")
    is_adult: bool = Field(default=False, description="Confirms 18+ (required for peer features)")

    _name = field_validator("full_name")(classmethod(lambda cls, v: validate_signup_name(v)))
    _email = field_validator("email")(classmethod(lambda cls, v: validate_gmail(v)))
    _pw = field_validator("password")(classmethod(lambda cls, v: validate_password_strength(v)))


class LoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=200)


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=1)


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    """Prove who you are with email + code, or with the token_hash from the email link."""
    email: EmailStr | None = None
    code: str | None = Field(default=None, pattern=r"^\s*\d{6,10}\s*$", description="Code from the reset email")
    token_hash: str | None = Field(default=None, min_length=1, description="token_hash from the reset email link")
    new_password: str = Field(examples=["StrongPassword123!"])

    _pw = field_validator("new_password")(classmethod(lambda cls, v: validate_password_strength(v)))

    @model_validator(mode="after")
    def _has_proof(self):
        if not self.token_hash and not (self.email and self.code):
            raise ValueError("Enter your email and the code from the reset email")
        return self


class ProfileUpdateRequest(BaseModel):
    full_name: str | None = None
    avatar_url: str | None = Field(default=None, max_length=500)
    city: str | None = Field(default=None, max_length=100)
    is_adult: bool | None = None

    @field_validator("full_name")
    @classmethod
    def _name(cls, v: str | None) -> str | None:
        return clean_full_name(v) if v is not None else v


# ---------- responses ----------
class UserOut(BaseModel):
    id: str
    full_name: str | None = None
    email: str | None = None
    avatar_url: str | None = None
    auth_provider: str | None = None
    providers: list[str] = []
    email_verified: bool = False
    role: str = "learner"
    city: str | None = None
    is_adult: bool = False
    status: str = "active"


class SessionOut(BaseModel):
    access_token: str
    refresh_token: str
    expires_in: int | None = None
    expires_at: int | None = None
    token_type: str = "bearer"


class AuthData(BaseModel):
    user: UserOut
    session: SessionOut | None = None


class SignupData(BaseModel):
    user: UserOut
    session: SessionOut | None = None
    email_confirmation_required: bool


class OAuthUrlData(BaseModel):
    url: str
