import secrets
from datetime import UTC, datetime
from uuid import uuid4

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.models.content import Course
from anfilada.models.user import User
from battle_helpers import add_battle_content


def _guest(client: TestClient, secret: str) -> dict[str, str]:
    response = client.post("/auth/guest", json={"secret": secret})
    assert response.status_code == 200
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def test_guest_sync_keeps_adventure_and_practice_results_separate(client: TestClient) -> None:
    headers = _guest(client, secrets.token_hex(32))
    task = {
        "idempotency_key": str(uuid4()),
        "task_id": "249-table",
        "occurred_at": datetime.now(UTC).isoformat(),
        "answers": [2],
    }
    photo = {"kind": "photo", "target": "assets/pictures/steen-idlers.jpg", "score": 80}
    practice = {**photo, "idempotency_key": str(uuid4())}
    for path, event in [("/adventures/sync", task), ("/progress/sync", practice)]:
        response = client.post(path, headers=headers, json={"events": [event]})
        assert response.json()["results"][0]["accepted"]
    assert client.get("/progress", headers=headers).json()["entries"] == [photo]
    state = client.get("/adventures/state", headers=headers).json()
    assert [entry["task_id"] for entry in state["events"]] == ["249-table"]
    assert (state["xp"], state["coins"]) == (50, 10)


def test_guest_match_and_registration_keep_one_player(
    client: TestClient, session: Session, course: Course
) -> None:
    add_battle_content(session, course)
    key = secrets.token_hex(32)
    a = _guest(client, key)
    b = _guest(client, secrets.token_hex(32))
    profile = client.get("/profile", headers=a).json()
    assert profile["email"] == ""
    assert profile["id"] != client.get("/profile", headers=b).json()["id"]
    assert client.get("/profile", headers=_guest(client, key)).json()["id"] == profile["id"]
    created = client.post("/battles", json={"mode": "async", "course_slug": course.slug}, headers=a)
    assert created.status_code == 201
    code = created.json()["code"]
    assert client.post(f"/battles/{code}/join", headers=b).status_code == 200
    for headers in [a, b]:
        for rnd in created.json()["rounds"]:
            result = client.post(
                f"/battles/{code}/answers",
                headers=headers,
                json={
                    "round_index": rnd["index"],
                    "value": 1641 if rnd["kind"] == "year" else 0,
                    "idempotency_key": secrets.token_hex(12),
                },
            )
            assert result.status_code == 200
    before = client.get("/profile", headers=a).json()
    assert before["balances"]["xp"] > 0
    data = {"display_name": "Alice", "email": "alice@example.org", "password": "one-two-three"}
    upgraded = client.post("/auth/upgrade", json=data, headers=a)
    assert upgraded.status_code == 200
    assert client.get("/profile", headers=a).status_code == 401
    assert client.post("/auth/guest", json={"secret": key}).status_code == 409
    login = client.post("/auth/login", json={"email": data["email"], "password": data["password"]})
    registered = {"Authorization": f"Bearer {login.json()['access_token']}"}
    after = client.get("/profile", headers=registered).json()
    assert after["id"] == before["id"]
    assert after["balances"] == before["balances"]
    assert after["display_name"] == "Alice"
    assert client.get("/battles", headers=registered).json()[0]["code"] == code
    assert client.get(f"/battles/{code}", headers=b).json()["status"] == "finished"


def test_upgrade_requires_guest_and_preserves_guest_on_conflict(
    client: TestClient, user: User, auth_headers: dict[str, str]
) -> None:
    guest = _guest(client, secrets.token_hex(32))
    data = {"display_name": "Alex", "email": user.email, "password": "test-guest-pass"}
    assert client.post("/auth/upgrade", json=data).status_code == 401
    assert client.post("/auth/upgrade", json=data, headers=guest).status_code == 409
    assert client.get("/profile", headers=guest).status_code == 200
    data["email"] = "different@example.org"
    assert client.post("/auth/upgrade", json=data, headers=auth_headers).status_code == 409
    assert client.post("/auth/upgrade", json=data, headers=guest).status_code == 200
    assert client.post("/auth/guest", json={"secret": "short"}).status_code == 422


def test_guest_checkin_purchase_and_equipment_survive_upgrade(
    client: TestClient, course: Course
) -> None:
    guest = _guest(client, secrets.token_hex(32))
    visit = {
        "hall_slug": "hermitage.hall.254",
        "mode": "physical",
        "answer": "3",
        "occurred_at": datetime.now(UTC).isoformat(),
        "idempotency_key": "guest-visit-01",
    }
    purchase = {"item": "vasily.bow", "idempotency_key": "guest-buy-01"}
    for _ in range(2):
        response = client.post("/visits/sync", json={"events": [visit]}, headers=guest)
        assert response.json()["results"][0]["accepted"]
        assert client.post("/shop/purchase", json=purchase, headers=guest).status_code == 200
    equip = client.post("/shop/equip", json={"item": "vasily.bow"}, headers=guest)
    assert equip.status_code == 200
    data = {"display_name": "A", "email": "bow@example.org", "password": "test-outfit"}
    account = client.post("/auth/upgrade", json=data, headers=guest).json()
    headers = {"Authorization": f"Bearer {account['access_token']}"}
    profile = client.get("/profile", headers=headers).json()
    assert profile["balances"] == {"xp": 50, "coins": 0}
    assert profile["halls_visited"] == 1
    assert profile["equipped_skin"] == "vasily.bow"
    assert client.get("/shop", headers=headers).json() == equip.json()
