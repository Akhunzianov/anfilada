from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.models.user import User


def draft() -> dict[str, object]:
    return {
        "title": {"ru": "Мой квест", "en": "My quest"},
        "intro": {"ru": "Найди детали", "en": "Find details"},
        "mode": "museum",
        "task_ids": ["249-table"],
    }


def test_organizer_is_server_authorized(client: TestClient, auth_headers: dict[str, str]) -> None:
    assert client.post("/organizer/quests", headers=auth_headers, json=draft()).status_code == 403
    assert client.get("/organizer/quests").status_code == 401


def test_publish_freezes_versions_and_checks_content(
    client: TestClient, auth_headers: dict[str, str], user: User
) -> None:
    settings = get_settings()
    previous = settings.organizer_user_ids
    settings.organizer_user_ids = [user.id]
    try:
        invalid = {**draft(), "task_ids": ["missing"]}
        assert (
            client.post("/organizer/quests", headers=auth_headers, json=invalid).status_code == 422
        )
        created = client.post("/organizer/quests", headers=auth_headers, json=draft()).json()
        for invalid in [
            {**draft(), "task_ids": ["249-table", "249-table"]},
            {**draft(), "mode": "home"},
            {**draft(), "title": {"ru": "Квест", "en": " "}},
            {**draft(), "task_ids": ["postcard-home-final"], "mode": "home"},
        ]:
            assert (
                client.post("/organizer/quests", headers=auth_headers, json=invalid).status_code
                == 422
            )
        path = f"/organizer/quests/{created['id']}"
        same = client.put(
            path, headers=auth_headers, json={**draft(), "revision": created["revision"]}
        ).json()
        assert same["revision"] == created["revision"]
        first = client.post(path + "/publish", headers=auth_headers).json()
        assert client.post(path + "/publish", headers=auth_headers).json()["code"] == first["code"]
        joined = client.post(f"/organized/{first['code']}/join", headers=auth_headers).json()
        assert joined["snapshot"]["title"]["en"] == "My quest"
        assert joined["completed"] == []
        updated = {
            **draft(),
            "title": {"ru": "Новый", "en": "New"},
            "revision": created["revision"],
        }
        assert client.put(path, headers=auth_headers, json=updated).status_code == 200
        assert client.put(path, headers=auth_headers, json=updated).status_code == 409
        second = client.post(path + "/publish", headers=auth_headers).json()
        assert first["code"] != second["code"]
        assert (
            client.post(f"/organized/{first['code']}/join", headers=auth_headers).json()[
                "snapshot"
            ]["title"]["en"]
            == "My quest"
        )
        stats = client.get(path + "/results", headers=auth_headers).json()
        assert stats["releases"][0]["joined"] == 1
    finally:
        settings.organizer_user_ids = previous


def test_other_organizer_cannot_read_or_publish_draft(
    client: TestClient, auth_headers: dict[str, str], user: User, session: Session
) -> None:
    from anfilada.services.accounts import issue_session

    settings = get_settings()
    other = User(email="other@example.org", display_name="Other")
    session.add(other)
    session.flush()
    previous = settings.organizer_user_ids
    settings.organizer_user_ids = [user.id, other.id]
    try:
        quest = client.post("/organizer/quests", headers=auth_headers, json=draft()).json()
        headers = {"Authorization": f"Bearer {issue_session(session, other.id).access_token}"}
        path = f"/organizer/quests/{quest['id']}"
        assert client.get(path + "/results", headers=headers).status_code == 404
        assert client.post(path + "/publish", headers=headers).status_code == 404
        assert client.put(path, headers=headers, json={**draft(), "revision": 1}).status_code == 404
        assert client.get("/organizer/quests", headers=headers).json()["quests"] == []
    finally:
        settings.organizer_user_ids = previous


def test_custom_progress_validates_answers_and_replays_once(
    client: TestClient, auth_headers: dict[str, str], user: User
) -> None:
    from test_adventure_game import event

    settings = get_settings()
    previous = settings.organizer_user_ids
    settings.organizer_user_ids = [user.id]
    try:
        quest = client.post("/organizer/quests", headers=auth_headers, json=draft()).json()
        release = client.post(
            f"/organizer/quests/{quest['id']}/publish", headers=auth_headers
        ).json()
        path = f"/organized/{release['code']}"
        assert (
            client.post(path + "/sync", headers=auth_headers, json={"events": []}).status_code
            == 404
        )
        client.post(path + "/join", headers=auth_headers)
        wrong = {**event(), "answers": [99]}
        assert (
            client.post(path + "/sync", headers=auth_headers, json={"events": [wrong]}).json()[
                "completed"
            ]
            == []
        )
        correct = event()
        first = client.post(path + "/sync", headers=auth_headers, json={"events": [correct]}).json()
        assert first["completed"] == ["249-table"]
        again = client.post(path + "/sync", headers=auth_headers, json={"events": [correct]}).json()
        assert again["coins"] == first["coins"]
        stats = client.get(f"/organizer/quests/{quest['id']}/results", headers=auth_headers).json()
        assert stats["releases"][0]["finished"] == 1
    finally:
        settings.organizer_user_ids = previous
