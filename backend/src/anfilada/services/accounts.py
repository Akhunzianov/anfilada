import hashlib
import logging
import secrets
import smtplib
import ssl
from datetime import UTC, datetime, timedelta
from email.message import EmailMessage
from uuid import UUID, uuid4

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.core.errors import AuthError
from anfilada.core.security import create_token, hash_password, token_payload
from anfilada.models.account import AccountSession, PasswordReset
from anfilada.models.user import User
from anfilada.schemas.auth import TokenPair


def digest(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def expired(value: datetime) -> bool:
    timestamp = value.replace(tzinfo=UTC) if value.tzinfo is None else value.astimezone(UTC)
    return timestamp <= datetime.now(UTC)


def issue_session(session: Session, user_id: UUID) -> TokenPair:
    session_id = uuid4()
    refresh = create_token(user_id, "refresh", session_id=session_id)
    session.add(
        AccountSession(
            id=session_id,
            user_id=user_id,
            refresh_hash=digest(refresh),
            expires_at=datetime.now(UTC) + timedelta(days=get_settings().refresh_token_ttl_days),
        )
    )
    session.flush()
    return TokenPair(
        access_token=create_token(user_id, "access", session_id=session_id), refresh_token=refresh
    )


def session_from_token(session: Session, token: str, kind: str = "access") -> AccountSession:
    payload = token_payload(token, "refresh" if kind == "refresh" else "access")
    try:
        session_id = UUID(payload["sid"])
        user_id = UUID(payload["sub"])
    except (KeyError, ValueError, TypeError) as exc:
        raise AuthError("Session token required; sign in again") from exc
    account = session.get(AccountSession, session_id)
    if account is None or account.user_id != user_id or account.revoked_at is not None:
        raise AuthError("Session revoked")
    if expired(account.expires_at):
        raise AuthError("Session expired")
    return account


def rotate_session(session: Session, token: str) -> TokenPair:
    account = session_from_token(session, token, "refresh")
    fresh = create_token(account.user_id, "refresh", session_id=account.id)
    result = session.execute(
        update(AccountSession)
        .where(
            AccountSession.id == account.id,
            AccountSession.refresh_hash == digest(token),
            AccountSession.revoked_at.is_(None),
        )
        .values(refresh_hash=digest(fresh))
    )
    if result.rowcount != 1:  # type: ignore[attr-defined]
        raise AuthError("Refresh token already used")
    return TokenPair(
        access_token=create_token(account.user_id, "access", session_id=account.id),
        refresh_token=fresh,
    )


def revoke_all(session: Session, user_id: UUID) -> None:
    session.execute(
        update(AccountSession)
        .where(AccountSession.user_id == user_id, AccountSession.revoked_at.is_(None))
        .values(revoked_at=datetime.now(UTC))
    )


def issue_password_reset(session: Session, email: str) -> str | None:
    user = session.scalar(select(User).where(User.email == email))
    if user is None or user.password_hash is None:
        return None
    token = secrets.token_urlsafe(32)
    session.add(
        PasswordReset(
            token_hash=digest(token),
            user_id=user.id,
            expires_at=datetime.now(UTC) + timedelta(minutes=20),
        )
    )
    session.flush()
    return token


def reset_password(session: Session, token: str, password: str) -> None:
    reset = session.get(PasswordReset, digest(token))
    if reset is None or reset.used_at is not None or expired(reset.expires_at):
        raise AuthError("Invalid or expired recovery code")
    result = session.execute(
        update(PasswordReset)
        .where(PasswordReset.token_hash == reset.token_hash, PasswordReset.used_at.is_(None))
        .values(used_at=datetime.now(UTC))
    )
    if result.rowcount != 1:  # type: ignore[attr-defined]
        raise AuthError("Recovery code already used")
    user = session.get(User, reset.user_id)
    if user is None:
        raise AuthError("Account no longer exists")
    user.password_hash = hash_password(password)
    session.execute(
        update(PasswordReset)
        .where(PasswordReset.user_id == user.id, PasswordReset.used_at.is_(None))
        .values(used_at=datetime.now(UTC))
    )
    revoke_all(session, user.id)


def send_recovery(email: str, token: str) -> None:
    settings = get_settings()
    message = EmailMessage()
    message["Subject"] = "Anfilada: восстановление пароля / password recovery"
    message["From"] = settings.smtp_from
    message["To"] = email
    message.set_content(
        "Код действует 20 минут. Введите код в приложении.\n"
        f"Code expires in 20 minutes. Enter it in the app.\n\n{token}"
    )
    try:
        with smtplib.SMTP(settings.smtp_host, settings.smtp_port, timeout=10) as smtp:
            smtp.starttls(context=ssl.create_default_context())
            if settings.smtp_user:
                smtp.login(settings.smtp_user, settings.smtp_password)
            smtp.send_message(message)
    except (OSError, smtplib.SMTPException):
        logging.getLogger(__name__).error("Password recovery delivery failed")
