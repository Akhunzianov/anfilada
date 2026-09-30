from fastapi import APIRouter, status
from sqlalchemy import select

from anfilada.api.deps import SessionDep
from anfilada.core.errors import AuthError, ConflictError
from anfilada.core.security import create_token, decode_token, hash_password, verify_password
from anfilada.models.user import User
from anfilada.schemas.auth import LoginRequest, RefreshRequest, RegisterRequest, TokenPair

router = APIRouter(prefix="/auth", tags=["auth"])


def _tokens(user: User) -> TokenPair:
    return TokenPair(
        access_token=create_token(user.id, "access"),
        refresh_token=create_token(user.id, "refresh"),
    )


@router.post("/register", response_model=TokenPair, status_code=status.HTTP_201_CREATED)
def register(body: RegisterRequest, session: SessionDep) -> TokenPair:
    if session.scalar(select(User).where(User.email == body.email)):
        raise ConflictError("That email is already registered")
    user = User(
        email=body.email,
        display_name=body.display_name,
        password_hash=hash_password(body.password),
    )
    session.add(user)
    session.flush()
    return _tokens(user)


@router.post("/login", response_model=TokenPair)
def login(body: LoginRequest, session: SessionDep) -> TokenPair:
    user = session.scalar(select(User).where(User.email == body.email))
    # Same message for unknown email and wrong password: do not leak which accounts exist.
    if user is None or user.password_hash is None:
        raise AuthError("Incorrect email or password")
    if not verify_password(body.password, user.password_hash):
        raise AuthError("Incorrect email or password")
    return _tokens(user)


@router.post("/refresh", response_model=TokenPair)
def refresh(body: RefreshRequest, session: SessionDep) -> TokenPair:
    user_id = decode_token(body.refresh_token, "refresh")
    user = session.get(User, user_id)
    if user is None:
        raise AuthError("Token refers to a user that no longer exists")
    return _tokens(user)
