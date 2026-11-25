from datetime import UTC, datetime

from fastapi import APIRouter, BackgroundTasks, Header, Response, status
from sqlalchemy import select

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.core.config import get_settings
from anfilada.core.errors import AuthError, ConflictError
from anfilada.core.security import hash_password, verify_password
from anfilada.models.user import User
from anfilada.schemas.auth import (
    ForgotPasswordRequest,
    LoginRequest,
    RefreshRequest,
    RegisterRequest,
    ResetPasswordRequest,
    TokenPair,
)
from anfilada.services import accounts

router = APIRouter(prefix="/auth", tags=["auth"])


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
    return accounts.issue_session(session, user.id)


@router.post("/login", response_model=TokenPair)
def login(body: LoginRequest, session: SessionDep) -> TokenPair:
    user = session.scalar(select(User).where(User.email == body.email))
    # Same message for unknown email and wrong password: do not leak which accounts exist.
    if user is None or user.password_hash is None:
        raise AuthError("Incorrect email or password")
    if not verify_password(body.password, user.password_hash):
        raise AuthError("Incorrect email or password")
    return accounts.issue_session(session, user.id)


@router.post("/refresh", response_model=TokenPair)
def refresh(body: RefreshRequest, session: SessionDep) -> TokenPair:
    return accounts.rotate_session(session, body.refresh_token)


@router.post("/logout", status_code=204)
def logout(user: CurrentUser, session: SessionDep, authorization: str = Header()) -> Response:
    account = accounts.session_from_token(session, authorization.split(" ", 1)[1])
    account.revoked_at = datetime.now(UTC)
    session.flush()
    return Response(status_code=204)


@router.post("/logout-all", status_code=204)
def logout_all(user: CurrentUser, session: SessionDep) -> Response:
    accounts.revoke_all(session, user.id)
    return Response(status_code=204)


@router.post("/forgot-password", status_code=202)
def forgot_password(
    body: ForgotPasswordRequest, session: SessionDep, tasks: BackgroundTasks
) -> dict[str, str]:
    if get_settings().smtp_host:
        token = accounts.issue_password_reset(session, str(body.email))
        if token is not None:
            tasks.add_task(accounts.send_recovery, str(body.email), token)
    return {"status": "accepted"}


@router.post("/reset-password", status_code=204)
def reset_password(body: ResetPasswordRequest, session: SessionDep) -> Response:
    accounts.reset_password(session, body.token, body.password)
    return Response(status_code=204)
