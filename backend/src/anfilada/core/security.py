from datetime import UTC, datetime, timedelta
from typing import Any, Literal
from uuid import UUID

import bcrypt
import jwt

from anfilada.core.config import get_settings
from anfilada.core.errors import AuthError

TokenKind = Literal["access", "refresh"]

# bcrypt is used directly rather than through passlib: passlib is unmaintained and
# imports the `crypt` stdlib module, which was removed in Python 3.13.


def hash_password(raw: str) -> str:
    return bcrypt.hashpw(raw.encode(), bcrypt.gensalt()).decode()


def verify_password(raw: str, hashed: str) -> bool:
    return bcrypt.checkpw(raw.encode(), hashed.encode())


def create_token(user_id: UUID, kind: TokenKind) -> str:
    s = get_settings()
    ttl = (
        timedelta(minutes=s.access_token_ttl_minutes)
        if kind == "access"
        else timedelta(days=s.refresh_token_ttl_days)
    )
    now = datetime.now(UTC)
    payload: dict[str, Any] = {
        "sub": str(user_id),
        "kind": kind,
        "iat": now,
        "exp": now + ttl,
    }
    return jwt.encode(payload, s.jwt_secret, algorithm=s.jwt_algorithm)


def decode_token(token: str, expected_kind: TokenKind) -> UUID:
    s = get_settings()
    try:
        payload = jwt.decode(token, s.jwt_secret, algorithms=[s.jwt_algorithm])
    except jwt.PyJWTError as exc:
        raise AuthError("Invalid or expired token") from exc

    # A refresh token must never be accepted where an access token is required, so the
    # kind is part of the signed payload and is checked on every decode.
    if payload.get("kind") != expected_kind:
        raise AuthError(f"Expected a {expected_kind} token")
    try:
        return UUID(payload["sub"])
    except (KeyError, ValueError) as exc:
        raise AuthError("Malformed token subject") from exc
