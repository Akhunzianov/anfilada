from uuid import uuid4

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.models.user import User


def event(
    kind: str = "photo", target: str = "assets/pictures/steen-idlers.jpg", score: float = 80
) -> dict[str, object]:
    return {"idempotency_key": str(uuid4()), "kind": kind, "target": target, "score": score}


def test_progress_requires_login(client: TestClient) -> None:
    assert client.get("/progress").status_code == 401


def test_progress_merges_best_score_and_retries_once(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    first = event()
    for _ in range(2):
        response = client.post("/progress/sync", json={"events": [first]}, headers=auth_headers)
        assert response.status_code == 200
        assert response.json()["results"][0]["accepted"] is True
    client.post("/progress/sync", json={"events": [event(score=74)]}, headers=auth_headers)
    response = client.get("/progress", headers=auth_headers)
    assert response.json()["entries"] == [{"kind": "photo", "target": first["target"], "score": 80}]
    assert client.get("/profile", headers=auth_headers).json()["balances"] == {"xp": 0, "coins": 0}


def test_progress_isolated_between_accounts(
    client: TestClient, auth_headers: dict[str, str], session: Session
) -> None:
    from anfilada.services.accounts import issue_session

    client.post("/progress/sync", json={"events": [event()]}, headers=auth_headers)
    other = User(email="other@example.org", display_name="Other")
    session.add(other)
    session.flush()
    headers = {"Authorization": f"Bearer {issue_session(session, other.id).access_token}"}
    assert client.get("/progress", headers=headers).json()["entries"] == []


def test_progress_partial_failure_and_idempotency_conflict(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    good = event()
    invalid = event(target="assets/pictures/missing.jpg")
    response = client.post("/progress/sync", json={"events": [good, invalid]}, headers=auth_headers)
    assert [r["accepted"] for r in response.json()["results"]] == [True, False]
    conflict = {**good, "score": 99}
    response = client.post("/progress/sync", json={"events": [conflict]}, headers=auth_headers)
    assert response.json()["results"][0]["accepted"] is False
    assert client.get("/progress", headers=auth_headers).json()["entries"][0]["score"] == 80


def test_progress_rejects_reward_amounts(client: TestClient, auth_headers: dict[str, str]) -> None:
    bad = {**event(), "xp": 9000}
    assert (
        client.post("/progress/sync", json={"events": [bad]}, headers=auth_headers).status_code
        == 422
    )
