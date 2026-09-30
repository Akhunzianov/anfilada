from fastapi.testclient import TestClient


def test_the_user_can_choose_their_display_name(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    r = client.patch("/profile", json={"display_name": "Nina"}, headers=auth_headers)

    assert r.status_code == 200
    assert r.json()["display_name"] == "Nina"
    assert client.get("/profile", headers=auth_headers).json()["display_name"] == "Nina"


def test_surrounding_whitespace_is_trimmed(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    r = client.patch("/profile", json={"display_name": "  Nina  "}, headers=auth_headers)
    assert r.json()["display_name"] == "Nina"


def test_a_blank_name_is_rejected(client: TestClient, auth_headers: dict[str, str]) -> None:
    r = client.patch("/profile", json={"display_name": "   "}, headers=auth_headers)
    assert r.status_code == 422


def test_an_overlong_name_is_rejected(client: TestClient, auth_headers: dict[str, str]) -> None:
    r = client.patch("/profile", json={"display_name": "N" * 65}, headers=auth_headers)
    assert r.status_code == 422


def test_renaming_needs_a_signed_in_user(client: TestClient) -> None:
    assert client.patch("/profile", json={"display_name": "Nina"}).status_code == 401
