from datetime import UTC, datetime, timedelta
from uuid import uuid4

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.models.user import User


def event(task: str = "249-table", when: datetime | None = None) -> dict[str, object]:
    from anfilada.services.adventure_game import catalogue

    item = next((item for item in catalogue()["tasks"] if item["id"] == task), None)
    answers = [1]
    if item:
        if item["kind"] == "evidence":
            answers = item["questions"][0]["answers"]
        elif item["kind"] == "match":
            answers = item["solution"]
        elif item["kind"] == "inspect":
            answers = [
                round((target["rect"][axis] + target["rect"][axis + 2]) * 500)
                for target in item["targets"]
                for axis in [0, 1]
            ]
        elif item["mode"] == "museum" or item["kind"] in {"observation", "deduction", "difference"}:
            answers = [question["answer"] for question in item["questions"]]
    return {
        "idempotency_key": str(uuid4()),
        "task_id": task,
        "answers": answers,
        "occurred_at": (when or datetime.now(UTC)).isoformat(),
    }


def test_task_rewards_and_daily_challenge_are_replay_safe(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    first = event()
    for submitted in [first, first, event()]:
        response = client.post(
            "/adventures/sync", json={"events": [submitted]}, headers=auth_headers
        )
        assert response.status_code == 200
        assert response.json()["results"][0]["accepted"]
    state = client.get("/adventures/state", headers=auth_headers).json()
    assert state["xp"] == 50
    assert state["coins"] == 10
    assert len(state["events"]) == 1


def test_unknown_tasks_wrong_duels_and_future_dates_are_rejected(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    for submitted in [
        event("invented-task"),
        event("home-vasily-duel"),
        event(when=datetime.now(UTC) + timedelta(days=3)),
    ]:
        response = client.post(
            "/adventures/sync", json={"events": [submitted]}, headers=auth_headers
        )
        assert response.json()["results"][0]["accepted"] is False
    assert client.get("/adventures/state", headers=auth_headers).json()["xp"] == 0


def test_repeat_on_another_day_counts_activity_not_another_task_reward(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    for day in [datetime.now(UTC) - timedelta(days=1), datetime.now(UTC)]:
        response = client.post(
            "/adventures/sync", json={"events": [event(when=day)]}, headers=auth_headers
        )
        assert response.json()["results"][0]["accepted"]
    state = client.get("/adventures/state", headers=auth_headers).json()
    assert state["xp"] == 80
    assert len(state["events"]) == 2


def test_activity_requires_login_and_cannot_submit_xp(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    assert client.get("/adventures/state").status_code == 401
    bad = {**event(), "xp": 9999}
    assert (
        client.post("/adventures/sync", json={"events": [bad]}, headers=auth_headers).status_code
        == 422
    )


def test_new_outfits_require_explorer_level_not_only_coins(
    client: TestClient, auth_headers: dict[str, str], session: Session, user: User
) -> None:
    from anfilada.models.ledger import Currency, EventKind, LedgerEntry
    from anfilada.services import ledger

    session.add(
        LedgerEntry(
            user_id=user.id,
            currency=Currency.COINS,
            amount=100,
            kind=EventKind.CORRECTION,
            idempotency_key="fund-test-wallet",
        )
    )
    session.flush()
    response = client.post(
        "/shop/purchase",
        headers=auth_headers,
        json={"item": "vasily.astronaut", "idempotency_key": "buy-space-cat"},
    )
    assert response.status_code == 409
    assert response.json()["code"] == "level_required"
    for index in range(8):
        ledger.award(
            session,
            user_id=user.id,
            kind=EventKind.HALL_CHECKIN_PHYSICAL,
            idempotency_key=f"room-reward-{index}",
        )
    assert (
        client.post(
            "/shop/purchase",
            headers=auth_headers,
            json={"item": "vasily.astronaut", "idempotency_key": "buy-space-cat"},
        ).status_code
        == 200
    )


def test_weekly_monthly_bonuses_and_catalogue_rules_match(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    from anfilada.services.adventure_game import catalogue
    from anfilada.services.shop import CATALOGUE, ITEM_LEVELS

    content = catalogue()
    items = content["game"]["items"]
    assert {item["slug"]: item["price"] for item in items} == CATALOGUE
    assert all(ITEM_LEVELS.get(item["slug"], 1) == item["level"] for item in items)
    tasks = [task for task in content["tasks"] if task["kind"] in {"field", "legacy"}][:15]
    response = client.post(
        "/adventures/sync",
        headers=auth_headers,
        json={"events": [event(task["id"]) for task in tasks]},
    )
    assert all(result["accepted"] for result in response.json()["results"])
    assert response.json()["xp"] == 730
    assert response.json()["coins"] == 146
    replay = client.post(
        "/adventures/sync",
        headers=auth_headers,
        json={"events": [event(task["id"]) for task in tasks]},
    )
    assert replay.json()["xp"] == 730


def test_museum_checkbox_claim_and_wrong_answer_cannot_earn_rewards(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    for answers in [[1], [], [2, 2]]:
        submitted = {**event(), "answers": answers}
        response = client.post(
            "/adventures/sync", headers=auth_headers, json={"events": [submitted]}
        )
        assert response.json()["results"][0]["accepted"] is False
        assert response.json()["xp"] == 0
    correct = {**event(), "answers": [2]}
    response = client.post(
        "/adventures/sync", headers=auth_headers, json={"events": [correct, correct]}
    )
    assert all(result["accepted"] for result in response.json()["results"])
    assert response.json()["xp"] == 50
    assert response.json()["coins"] == 10


def test_every_museum_task_rejects_wrong_answers_and_accepts_observed_answers(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    from anfilada.services.adventure_game import catalogue

    tasks = [task for task in catalogue()["tasks"] if task["mode"] == "museum"]
    assert len(tasks) == 27
    for task in tasks:
        correct = event(task["id"])
        question = task["questions"][0]
        wrong = {
            **correct,
            "answers": (
                question["answers"][:-1]
                if task["kind"] == "evidence"
                else [(question["answer"] + 1) % len(question["options"])]
            ),
        }
        response = client.post("/adventures/sync", headers=auth_headers, json={"events": [wrong]})
        assert not response.json()["results"][0]["accepted"], task["id"]
        accepted = client.post("/adventures/sync", headers=auth_headers, json={"events": [correct]})
        assert accepted.json()["results"][0]["accepted"], task["id"]
    assert accepted.json()["xp"] == 970
    assert accepted.json()["coins"] == 194


def test_evidence_matching_and_detail_hunts_need_complete_correct_results(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    cases = [
        ("195-evidence", [[0], [0, 1, 2], [0, 0, 2, 3]], [3, 0, 2]),
        ("home-genre-match", [[0], [0, 0, 0], [0, 1, 2]], [2, 0, 1]),
        ("home-breakfast-hunt", [[1], [0, 1], [0, 1, 1]], [230, 635, 265, 500, 580, 530]),
    ]
    for task, wrong_results, correct in cases:
        for answers in wrong_results:
            response = client.post(
                "/adventures/sync",
                headers=auth_headers,
                json={"events": [{**event(task), "answers": answers}]},
            )
            assert not response.json()["results"][0]["accepted"]
        solved = {**event(task), "answers": correct}
        response = client.post(
            "/adventures/sync", headers=auth_headers, json={"events": [solved, solved]}
        )
        assert all(result["accepted"] for result in response.json()["results"])
    assert response.json()["xp"] == 90
    assert response.json()["coins"] == 18


def test_case_deduction_requires_all_accepted_clues(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    final = {**event("postcard-museum-final"), "answers": [2]}
    response = client.post("/adventures/sync", headers=auth_headers, json={"events": [final]})
    assert not response.json()["results"][0]["accepted"]
    for task in [
        "postcard-museum-portrait",
        "postcard-museum-table",
        "postcard-museum-return",
        "postcard-museum-evidence",
    ]:
        response = client.post(
            "/adventures/sync", headers=auth_headers, json={"events": [event(task)]}
        )
        assert response.json()["results"][0]["accepted"]
    response = client.post(
        "/adventures/sync", headers=auth_headers, json={"events": [final, final]}
    )
    assert all(result["accepted"] for result in response.json()["results"])
    assert response.json()["xp"] == 230
    assert response.json()["coins"] == 46


def test_altered_copies_accept_only_the_correct_answer(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    for task, answer in [
        ("home-changes-glove", 0),
        ("home-changes-cup", 1),
        ("home-changes-mirror", 0),
    ]:
        submission = event(task)
        submission["answers"] = [(answer + 1) % 3]
        response = client.post(
            "/adventures/sync", json={"events": [submission]}, headers=auth_headers
        )
        assert response.json()["results"][0]["accepted"] is False
        submission = event(task)
        submission["answers"] = [answer]
        response = client.post(
            "/adventures/sync", json={"events": [submission]}, headers=auth_headers
        )
        assert response.json()["results"][0]["accepted"] is True
    assert client.get("/adventures/state", headers=auth_headers).json()["xp"] == 90
