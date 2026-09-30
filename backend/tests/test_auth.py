from fastapi.testclient import TestClient

from sainprpg.models.user import User


def test_register_returns_token_pair(client: TestClient) -> None:
    r = client.post(
        "/auth/register",
        json={"email": "new@test.io", "password": "long-enough-pw", "display_name": "Nina"},
    )
    assert r.status_code == 201
    assert r.json()["access_token"]
    assert r.json()["refresh_token"]


def test_register_rejects_duplicate_email(client: TestClient, user: User) -> None:
    r = client.post(
        "/auth/register",
        json={"email": user.email, "password": "long-enough-pw", "display_name": "Imposter"},
    )
    assert r.status_code == 409
    assert r.json()["code"] == "conflict"


def test_login_with_wrong_password_does_not_reveal_account_exists(
    client: TestClient, user: User
) -> None:
    wrong_pw = client.post("/auth/login", json={"email": user.email, "password": "nope"})
    unknown = client.post("/auth/login", json={"email": "ghost@test.io", "password": "nope"})
    assert wrong_pw.status_code == unknown.status_code == 401
    assert wrong_pw.json()["detail"] == unknown.json()["detail"]


def test_access_token_is_not_accepted_as_refresh_token(client: TestClient, user: User) -> None:
    tokens = client.post(
        "/auth/login", json={"email": user.email, "password": "correct-horse-battery"}
    ).json()
    r = client.post("/auth/refresh", json={"refresh_token": tokens["access_token"]})
    assert r.status_code == 401


def test_profile_requires_a_token(client: TestClient) -> None:
    assert client.get("/profile").status_code == 401
