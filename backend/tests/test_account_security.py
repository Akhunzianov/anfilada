from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError
from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.core.config import Settings
from anfilada.models.account import AccountSession
from anfilada.models.user import User


def login(client: TestClient, user: User) -> dict[str, str]:
    response = client.post(
        "/auth/login", json={"email": user.email, "password": "correct-horse-battery"}
    )
    assert response.status_code == 200
    return dict(response.json())


def test_refresh_rotates_and_old_token_cannot_be_reused(client: TestClient, user: User) -> None:
    original = login(client, user)
    rotated = client.post("/auth/refresh", json={"refresh_token": original["refresh_token"]})
    assert rotated.status_code == 200
    assert rotated.json()["refresh_token"] != original["refresh_token"]
    assert (
        client.post("/auth/refresh", json={"refresh_token": original["refresh_token"]}).status_code
        == 401
    )


def test_logout_revokes_current_session_only(client: TestClient, user: User) -> None:
    first, second = login(client, user), login(client, user)
    headers = {"Authorization": f"Bearer {first['access_token']}"}
    assert client.post("/auth/logout", headers=headers).status_code == 204
    assert client.get("/profile", headers=headers).status_code == 401
    assert (
        client.post("/auth/refresh", json={"refresh_token": first["refresh_token"]}).status_code
        == 401
    )
    assert (
        client.get(
            "/profile", headers={"Authorization": f"Bearer {second['access_token']}"}
        ).status_code
        == 200
    )


def test_logout_all_revokes_every_session(client: TestClient, user: User) -> None:
    first, second = login(client, user), login(client, user)
    headers = {"Authorization": f"Bearer {first['access_token']}"}
    assert client.post("/auth/logout-all", headers=headers).status_code == 204
    assert (
        client.get(
            "/profile", headers={"Authorization": f"Bearer {second['access_token']}"}
        ).status_code
        == 401
    )


def test_password_reset_is_single_use_and_revokes_sessions(
    client: TestClient, user: User, session: Session
) -> None:
    from anfilada.services.accounts import issue_password_reset

    tokens = login(client, user)
    token = issue_password_reset(session, user.email)
    assert token is not None
    body = {"token": token, "password": "new-long-password"}
    assert client.post("/auth/reset-password", json=body).status_code == 204
    assert client.post("/auth/reset-password", json=body).status_code == 401
    assert (
        client.get(
            "/profile", headers={"Authorization": f"Bearer {tokens['access_token']}"}
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/auth/login", json={"email": user.email, "password": body["password"]}
        ).status_code
        == 200
    )


def test_forgot_password_does_not_disclose_account(client: TestClient, user: User) -> None:
    known = client.post("/auth/forgot-password", json={"email": user.email})
    unknown = client.post("/auth/forgot-password", json={"email": "missing@example.org"})
    assert known.status_code == unknown.status_code == 202
    assert known.json() == unknown.json()


def test_production_rejects_insecure_defaults() -> None:
    with pytest.raises(ValidationError):
        Settings(env="prod", _env_file=None)
    with pytest.raises(ValidationError):
        Settings(env="prod", jwt_secret="a" * 64, cors_origins=["*"], _env_file=None)


def test_password_length_is_checked_in_bytes(client: TestClient) -> None:
    result = client.post(
        "/auth/register",
        json={"email": "long@example.org", "display_name": "Test", "password": "я" * 40},
    )
    assert result.status_code == 422


def test_expired_session_is_rejected_in_database_timezone(
    client: TestClient, user: User, session: Session
) -> None:
    tokens = login(client, user)
    account = session.scalar(select(AccountSession).where(AccountSession.user_id == user.id))
    assert account is not None
    account.expires_at = datetime.now(UTC) - timedelta(seconds=1)
    session.flush()
    session.expire_all()
    assert (
        client.get(
            "/profile", headers={"Authorization": f"Bearer {tokens['access_token']}"}
        ).status_code
        == 401
    )
