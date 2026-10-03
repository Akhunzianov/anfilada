from datetime import UTC, datetime

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.core.errors import WrongQuestAnswerError
from anfilada.models.content import Course
from anfilada.models.ledger import Currency
from anfilada.models.quest import Quest, QuestMode
from anfilada.models.user import User
from anfilada.services import ledger, quest


@pytest.fixture
def crab_quest(session: Session, course: Course) -> Quest:
    q = Quest(
        id="crab-for-breakfast",
        course_slug=course.slug,
        hall_slug="hermitage.hall.254",
        mode=QuestMode.HALL,
        prompt_ru="Где спрятался краб?",
        prompt_en="Where is the crab hiding?",
        options=[{"ru": "Под столом", "en": "Under the table"}, {"ru": "Тарелка", "en": "Plate"}],
        answer_index=1,
        story_ru="История про краба.",
        story_en="A story about the crab.",
    )
    session.add(q)
    session.flush()
    return q


def _quest_event(key: str, answer_index: int = 1, quest_id: str = "crab-for-breakfast") -> dict:
    return {
        "kind": "quest",
        "quest_id": quest_id,
        "answer_index": answer_index,
        "occurred_at": datetime.now(UTC).isoformat(),
        "idempotency_key": key,
    }


def _checkin_event(key: str) -> dict[str, object]:
    return {
        "hall_slug": "hermitage.hall.254",
        "mode": "virtual",
        "occurred_at": datetime.now(UTC).isoformat(),
        "idempotency_key": key,
    }


def test_solving_a_quest_awards_xp_and_coins(
    session: Session, user: User, crab_quest: Quest
) -> None:
    quest.solve(
        session,
        user_id=user.id,
        quest_id=crab_quest.id,
        answer_index=1,
        occurred_at=datetime.now(UTC),
        idempotency_key="key-quest-001",
    )
    totals = ledger.balances(session, user.id)
    assert totals[Currency.XP] == 25
    assert totals[Currency.COINS] == 5


def test_wrong_quest_answer_awards_nothing(session: Session, user: User, crab_quest: Quest) -> None:
    with pytest.raises(WrongQuestAnswerError):
        quest.solve(
            session,
            user_id=user.id,
            quest_id=crab_quest.id,
            answer_index=0,
            occurred_at=datetime.now(UTC),
            idempotency_key="key-quest-002",
        )
    assert ledger.balances(session, user.id)[Currency.XP] == 0


def test_quest_sync_is_safe_to_replay(
    client: TestClient, auth_headers: dict[str, str], crab_quest: Quest
) -> None:
    body = {"events": [_quest_event("key-quest-dup1")]}
    first = client.post("/visits/sync", json=body, headers=auth_headers)
    second = client.post("/visits/sync", json=body, headers=auth_headers)
    assert first.json()["results"] == second.json()["results"]
    assert first.json()["results"][0]["accepted"] is True
    assert first.json()["xp"] == second.json()["xp"] == 25


def test_solving_the_same_quest_with_a_new_key_awards_once(
    client: TestClient, auth_headers: dict[str, str], crab_quest: Quest
) -> None:
    client.post(
        "/visits/sync", json={"events": [_quest_event("key-quest-aaa1")]}, headers=auth_headers
    )
    r = client.post(
        "/visits/sync", json={"events": [_quest_event("key-quest-bbb2")]}, headers=auth_headers
    )
    assert r.json()["results"][0]["accepted"] is True
    assert r.json()["xp"] == 25


def test_sync_reports_wrong_and_unknown_quests_per_event(
    client: TestClient, auth_headers: dict[str, str], crab_quest: Quest
) -> None:
    body = {
        "events": [
            _quest_event("key-quest-wrong", answer_index=0),
            _quest_event("key-quest-ghost", quest_id="no-such-quest"),
            _quest_event("key-quest-right"),
        ]
    }
    r = client.post("/visits/sync", json=body, headers=auth_headers)
    assert r.status_code == 200
    results = {x["idempotency_key"]: x for x in r.json()["results"]}
    assert results["key-quest-wrong"] == {
        "idempotency_key": "key-quest-wrong",
        "accepted": False,
        "code": "wrong_quest_answer",
    }
    assert results["key-quest-ghost"]["code"] == "not_found"
    assert results["key-quest-right"]["accepted"] is True


def test_sync_accepts_checkins_without_kind_mixed_with_quests(
    client: TestClient, auth_headers: dict[str, str], crab_quest: Quest
) -> None:
    body = {"events": [_checkin_event("key-checkin-01"), _quest_event("key-quest-mix1")]}
    r = client.post("/visits/sync", json=body, headers=auth_headers)
    assert [x["accepted"] for x in r.json()["results"]] == [True, True]
    assert r.json()["xp"] == 15 + 25


def test_sync_rejects_an_xp_amount_from_the_client(
    client: TestClient, auth_headers: dict[str, str], crab_quest: Quest
) -> None:
    body = {"events": [{**_quest_event("key-quest-xp01"), "xp": 1000}]}
    assert client.post("/visits/sync", json=body, headers=auth_headers).status_code == 422


def test_solved_quests_lists_the_current_users_quests(
    client: TestClient, auth_headers: dict[str, str], crab_quest: Quest
) -> None:
    assert client.get("/quests/solved", headers=auth_headers).json() == {"quest_ids": []}
    client.post(
        "/visits/sync", json={"events": [_quest_event("key-quest-list")]}, headers=auth_headers
    )
    r = client.get("/quests/solved", headers=auth_headers)
    assert r.status_code == 200
    assert r.json() == {"quest_ids": ["crab-for-breakfast"]}
