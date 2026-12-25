from typing import Annotated

from pydantic import AfterValidator, EmailStr, Field

from anfilada.schemas.common import ApiModel


def password_bytes(value: str) -> str:
    if len(value.encode()) > 72:
        raise ValueError("Password exceeds bcrypt's 72-byte limit")
    return value


Password = Annotated[str, Field(min_length=8, max_length=72), AfterValidator(password_bytes)]


class RegisterRequest(ApiModel):
    email: EmailStr
    password: Password
    display_name: str = Field(min_length=1, max_length=64)


class LoginRequest(ApiModel):
    email: EmailStr
    password: Annotated[str, Field(max_length=72), AfterValidator(password_bytes)]


class TokenPair(ApiModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class RefreshRequest(ApiModel):
    refresh_token: str = Field(max_length=2048)


class ForgotPasswordRequest(ApiModel):
    email: EmailStr


class ResetPasswordRequest(ApiModel):
    token: str = Field(min_length=20, max_length=128)
    password: Password


class GuestRequest(ApiModel):
    # A random device credential. Neither an email address nor a caller-selected user ID.
    secret: str = Field(pattern=r"^[a-f0-9]{64}$")
    display_name: str | None = Field(default=None, min_length=1, max_length=64)
