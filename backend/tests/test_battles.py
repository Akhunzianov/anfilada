from typing import Any

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.models.battle import Battle, BattleRound, RoundKind
from anfilada.models.content import Course
from anfilada.models.ledger import Currency, EventKind
from anfilada.models.user import User
from anfilada.services import battle, ledger
from battle_helpers import add_battle_content, add_user, headers_for


@pytest.fixture
def rival(session: Session) -> User:
    return add_user(session, "Murka")


@pytest.fixture
def rival_headers(rival: User) -> dict[str, str]:
    return headers_for(rival)


@pytest.fixture
def battle_course(session: Session, course: Course) -> Course:
    add_battle_content(session, course)
    return course


def _create(client: TestClient, headers: dict[str, str], mode: str = "async") -> dict[str, Any]:
    r = client.post(
        "/battles",
        json={"course_slug": "hermitage.dutch-golden-age", "mode": mode},
        headers=headers,
    )
    assert r.status_code == 201, r.text
    body: dict[str, Any] = r.json()
    return body


def _answers(session: Session, code: str) -> dict[int, int]:
    b = session.scalar(select(Battle).where(Battle.code == code))
    assert b is not None
    return {
        r.index: r.answer
        for r in session.scalars(select(BattleRound).where(BattleRound.battle_id == b.id))
    }


def _wrong(kind: str, answer: int) -> int:
    return answer + 30 if kind == "year" else 1 - answer


def _play_all(
    client: TestClient,
    headers: dict[str, str],
    state: dict[str, Any],
    answers: dict[int, int],
    *,
    correct: bool,
    key_prefix: str,
) -> dict[str, Any]:
    for rnd in state["rounds"]:
        answer = answers[rnd["index"]]
        value = answer if correct else _wrong(rnd["kind"], answer)
        r = client.post(
            f"/battles/{state['code']}/answers",
            json={
                "round_index": rnd["index"],
                "value": value,
                "idempotency_key": f"{key_prefix}-{rnd['index']:04d}",
            },
            headers=headers,
        )
        assert r.status_code == 200, r.text
        state = r.json()
    return state


def test_choice_round_scores_all_or_nothing() -> None:
    assert battle.points_for(RoundKind.CHOICE, answer=2, value=2) == 100
    assert battle.points_for(RoundKind.CHOICE, answer=2, value=1) == 0


def test_year_round_loses_two_points_per_year_off() -> None:
    assert battle.points_for(RoundKind.YEAR, answer=1650, value=1650) == 100
    assert battle.points_for(RoundKind.YEAR, answer=1650, value=1640) == 80
    assert battle.points_for(RoundKind.YEAR, answer=1650, value=1700) == 0
    assert battle.points_for(RoundKind.YEAR, answer=1650, value=1500) == 0


def test_speed_bonus_shrinks_linearly_to_zero_at_the_deadline() -> None:
    assert battle.speed_bonus(elapsed_seconds=0, round_seconds=15) == 50
    assert battle.speed_bonus(elapsed_seconds=7.5, round_seconds=15) == 25
    assert battle.speed_bonus(elapsed_seconds=15, round_seconds=15) == 0
    assert battle.speed_bonus(elapsed_seconds=20, round_seconds=15) == 0


def test_create_battle_draws_five_rounds_without_leaking_answers(
    client: TestClient, auth_headers: dict[str, str], battle_course: Course, user: User
) -> None:
    state = _create(client, auth_headers)
    assert state["status"] == "waiting"
    assert len(state["code"]) == 6
    assert set(state["code"]) <= set("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    assert state["me"] == str(user.id)
    assert [p["user_id"] for p in state["players"]] == [str(user.id)]
    assert [r["index"] for r in state["rounds"]] == [0, 1, 2, 3, 4]
    for rnd in state["rounds"]:
        assert rnd["resolved"] is False
        assert rnd["answer"] is None
        assert rnd["answers"] is None
        assert rnd["answered_by"] == []
        assert rnd["prompt"]["en"] != "Only in the room"
        if rnd["kind"] == "year":
            assert (rnd["range_start"], rnd["range_end"]) == (1600, 1700)
            assert rnd["picture"] == f"year-{rnd['prompt']['en'][5]}.jpg"
        else:
            assert len(rnd["options"]) == 2


def test_battle_needs_anywhere_quests_or_year_exercises(
    client: TestClient, auth_headers: dict[str, str], course: Course
) -> None:
    r = client.post(
        "/battles", json={"course_slug": course.slug, "mode": "async"}, headers=auth_headers
    )
    assert r.status_code == 409
    assert r.json()["code"] == "battle_no_questions"


def test_unknown_course_is_not_found(client: TestClient, auth_headers: dict[str, str]) -> None:
    r = client.post("/battles", json={"course_slug": "nope", "mode": "async"}, headers=auth_headers)
    assert r.status_code == 404


def test_second_player_joins_and_a_third_is_turned_away(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    code = _create(client, auth_headers)["code"]

    again = client.post(f"/battles/{code}/join", headers=auth_headers)
    assert again.status_code == 200
    assert len(again.json()["players"]) == 1

    joined = client.post(f"/battles/{code.lower()}/join", headers=rival_headers)
    assert joined.status_code == 200
    assert joined.json()["status"] == "active"
    assert [p["display_name"] for p in joined.json()["players"]] == ["Vasily", "Murka"]

    third = client.post(f"/battles/{code}/join", headers=headers_for(add_user(session, "Barsik")))
    assert third.status_code == 409
    assert third.json()["code"] == "battle_full"

    assert client.post("/battles/ZZZZZZ/join", headers=auth_headers).status_code == 404


def test_round_is_revealed_only_after_both_players_answered(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    code = _create(client, auth_headers)["code"]
    client.post(f"/battles/{code}/join", headers=rival_headers)
    answer = _answers(session, code)[0]

    def submit(headers: dict[str, str], key: str) -> dict[str, Any]:
        r = client.post(
            f"/battles/{code}/answers",
            json={"round_index": 0, "value": answer, "idempotency_key": key},
            headers=headers,
        )
        assert r.status_code == 200, r.text
        body: dict[str, Any] = r.json()
        return body

    mine = submit(auth_headers, "key-round0-me")
    assert mine["rounds"][0]["resolved"] is False
    assert mine["rounds"][0]["answer"] is None
    assert mine["rounds"][0]["answered_by"] == [mine["me"]]
    assert "value" not in str(mine["rounds"][0])
    assert all(p["score"] == 0 for p in mine["players"])

    theirs = submit(rival_headers, "key-round0-them")
    revealed = theirs["rounds"][0]
    assert sorted(revealed["answered_by"]) == sorted(p["user_id"] for p in theirs["players"])
    assert revealed["resolved"] is True
    assert revealed["answer"] == answer
    assert {a["points"] for a in revealed["answers"]} == {100}
    assert [p["score"] for p in theirs["players"]] == [100, 100]


def test_async_battle_finishes_and_awards_the_winner_once(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
    user: User,
    rival: User,
) -> None:
    state = _create(client, auth_headers)
    code = state["code"]
    answers = _answers(session, code)
    _play_all(client, auth_headers, state, answers, correct=True, key_prefix="key-me")
    client.post(f"/battles/{code}/join", headers=rival_headers)
    final = _play_all(client, rival_headers, state, answers, correct=False, key_prefix="key-rv")

    assert final["status"] == "finished"
    assert final["result"] == "lost"
    assert final["winner_user_id"] == str(user.id)
    assert all(p["finished"] for p in final["players"])
    assert client.get(f"/battles/{code}", headers=auth_headers).json()["result"] == "won"

    replay = client.post(
        f"/battles/{code}/answers",
        json={"round_index": 4, "value": 0, "idempotency_key": "key-rv-0004"},
        headers=rival_headers,
    )
    assert replay.status_code == 200
    assert replay.json() == final

    won = ledger.AWARDS[EventKind.DUEL_WON][Currency.XP]
    played = ledger.AWARDS[EventKind.DUEL_PLAYED][Currency.XP]
    assert ledger.balances(session, user.id)[Currency.XP] == played + won
    assert ledger.balances(session, rival.id)[Currency.XP] == played


def test_a_draw_awards_both_players_only_for_playing(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
    user: User,
    rival: User,
) -> None:
    state = _create(client, auth_headers)
    client.post(f"/battles/{state['code']}/join", headers=rival_headers)
    answers = _answers(session, state["code"])
    _play_all(client, auth_headers, state, answers, correct=True, key_prefix="key-me")
    final = _play_all(client, rival_headers, state, answers, correct=True, key_prefix="key-rv")

    assert final["result"] == "draw"
    assert final["winner_user_id"] is None
    played = ledger.AWARDS[EventKind.DUEL_PLAYED][Currency.XP]
    assert ledger.balances(session, user.id)[Currency.XP] == played
    assert ledger.balances(session, rival.id)[Currency.XP] == played


def test_answering_a_round_twice_is_a_conflict(
    client: TestClient, auth_headers: dict[str, str], battle_course: Course
) -> None:
    code = _create(client, auth_headers)["code"]
    first = {"round_index": 1, "value": 1, "idempotency_key": "key-twice-01"}
    second = {**first, "idempotency_key": "key-twice-02"}
    assert client.post(f"/battles/{code}/answers", json=first, headers=auth_headers).is_success
    r = client.post(f"/battles/{code}/answers", json=second, headers=auth_headers)
    assert r.status_code == 409
    assert r.json()["code"] == "battle_round_already_answered"


def test_only_players_may_answer(
    client: TestClient,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    code = _create(client, auth_headers)["code"]
    r = client.post(
        f"/battles/{code}/answers",
        json={"round_index": 0, "value": 1, "idempotency_key": "key-outsider"},
        headers=rival_headers,
    )
    assert r.status_code == 403
    assert r.json()["code"] == "battle_not_player"


def test_live_battles_do_not_take_http_answers(
    client: TestClient, auth_headers: dict[str, str], battle_course: Course
) -> None:
    code = _create(client, auth_headers, mode="live")["code"]
    r = client.post(
        f"/battles/{code}/answers",
        json={"round_index": 0, "value": 1, "idempotency_key": "key-live-http"},
        headers=auth_headers,
    )
    assert r.status_code == 409
    assert r.json()["code"] == "battle_wrong_mode"


def test_answer_body_rejects_a_score_from_the_client(
    client: TestClient, auth_headers: dict[str, str], battle_course: Course
) -> None:
    code = _create(client, auth_headers)["code"]
    r = client.post(
        f"/battles/{code}/answers",
        json={"round_index": 0, "value": 1, "idempotency_key": "key-cheat-01", "points": 999},
        headers=auth_headers,
    )
    assert r.status_code == 422


def test_my_battles_lists_recent_battles_newest_first(
    client: TestClient,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    first = _create(client, auth_headers)["code"]
    second = _create(client, auth_headers)["code"]
    _create(client, rival_headers)
    r = client.get("/battles", headers=auth_headers)
    assert r.status_code == 200
    assert [b["code"] for b in r.json()] == [second, first]


def test_a_battle_waiting_for_a_friend_can_be_cancelled(
    client: TestClient, auth_headers: dict[str, str], battle_course: Course
) -> None:
    code = _create(client, auth_headers)["code"]

    r = client.post(f"/battles/{code}/cancel", headers=auth_headers)

    assert r.status_code == 200
    assert r.json()["status"] == "cancelled"
    listed = client.get("/battles", headers=auth_headers).json()
    assert code not in [b["code"] for b in listed]


def test_a_cancelled_battle_cannot_be_joined_or_answered(
    client: TestClient,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    state = _create(client, auth_headers)
    client.post(f"/battles/{state['code']}/cancel", headers=auth_headers)

    joined = client.post(f"/battles/{state['code']}/join", headers=rival_headers)
    assert joined.status_code == 409
    assert joined.json()["code"] == "battle_cancelled"

    answered = client.post(
        f"/battles/{state['code']}/answers",
        json={"round_index": 0, "value": 0, "idempotency_key": "cancelled-0001"},
        headers=auth_headers,
    )
    assert answered.status_code == 409


def test_a_battle_that_has_started_cannot_be_cancelled(
    client: TestClient,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    code = _create(client, auth_headers)["code"]
    client.post(f"/battles/{code}/join", headers=rival_headers)

    r = client.post(f"/battles/{code}/cancel", headers=auth_headers)

    assert r.status_code == 409
    assert r.json()["code"] == "battle_already_started"


def test_only_a_player_can_cancel(
    client: TestClient,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    code = _create(client, auth_headers)["code"]
    assert client.post(f"/battles/{code}/cancel", headers=rival_headers).status_code == 403


@pytest.mark.parametrize("mode", ["async", "live"])
def test_only_members_can_read_battle_state(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
    mode: str,
) -> None:
    code = _create(client, auth_headers, mode)["code"]
    path = f"/battles/{code}"
    outsider = headers_for(add_user(session, "Visitor"))
    assert client.get(path).status_code == 401
    assert client.get(path, headers=auth_headers).is_success
    assert client.get(path, headers=rival_headers).status_code == 403
    assert client.post(f"{path}/join", headers=rival_headers).is_success
    assert client.get(path, headers=rival_headers).is_success
    assert client.get("/battles", headers=outsider).json() == []
    denied = client.get(path, headers=outsider)
    assert denied.status_code == 403
    assert denied.json()["code"] == "battle_not_player"
    assert not {"rounds", "players", "winner_user_id"} & denied.json().keys()


@pytest.mark.parametrize("variant", ["dates", "compare", "detail", "flash", "restore"])
@pytest.mark.parametrize("mode", ["live", "async"])
def test_specialist_battles(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
    variant: str,
    mode: str,
) -> None:
    created = client.post(
        "/battles",
        headers=auth_headers,
        json={
            "course_slug": battle_course.slug,
            "mode": mode,
            "variant": variant,
        },
    )
    assert created.status_code == 201, created.text
    state = created.json()
    assert state["variant"] == variant
    assert len(state["rounds"]) == 3
    answers = _answers(session, state["code"])
    for rnd in state["rounds"]:
        answer = answers[rnd["index"]]
        assert rnd.get("answer") is None
        assert rnd["kind"] == ("year" if variant == "dates" else "choice")
        if variant in {"detail", "flash"}:
            assert len(set(rnd["picture_choices"])) == len(rnd["options"]) == 3
            assert rnd["picture_choices"][answer] == rnd["picture"]
        elif variant == "restore":
            assert len(set(rnd["tiles"])) == 3
            assert set(rnd["tiles"]) <= set(range(9))
            assert rnd["tiles"][answer] == rnd["gap"]
        elif variant == "compare":
            assert len(rnd["options"]) == 2
            pivot = int(rnd["options"][0]["en"].split()[-1])
            year = 1640 + int(rnd["picture"].split("-")[1][0])
            assert rnd["prompt"]["en"] == f"Year {year - 1640}?"
            assert rnd.get("explanation") is None
            assert year != pivot
            assert answer == int(year > pivot)
        else:
            assert 1640 <= answer <= 1642
    joined = client.post(f"/battles/{state['code']}/join", headers=rival_headers)
    assert joined.status_code == 200
    assert joined.json()["variant"] == variant
    if mode == "async":
        _play_all(client, auth_headers, state, answers, correct=True, key_prefix="first")
        final = _play_all(client, rival_headers, state, answers, correct=True, key_prefix="second")
        assert final["result"] == "draw"
        if variant == "compare":
            for rnd in final["rounds"]:
                assert int(rnd["explanation"]["en"]) == 1640 + int(rnd["picture"].split("-")[1][0])


def test_rematch_needs_both_original_players_and_is_idempotent(
    client: TestClient,
    session: Session,
    auth_headers: dict[str, str],
    rival_headers: dict[str, str],
    battle_course: Course,
) -> None:
    outsider = headers_for(add_user(session, "Visitor"))
    game = client.post(
        "/battles",
        headers=auth_headers,
        json={"course_slug": battle_course.slug, "mode": "async", "variant": "restore"},
    ).json()
    path = f"/battles/{game['code']}"
    url = f"{path}/rematch"
    client.post(f"{path}/join", headers=rival_headers).raise_for_status()
    assert client.post(url, headers=auth_headers).status_code == 409
    answers = _answers(session, game["code"])
    _play_all(client, auth_headers, game, answers, correct=True, key_prefix="first")
    _play_all(client, rival_headers, game, answers, correct=True, key_prefix="other")
    before = client.get("/profile", headers=auth_headers).json()["balances"]
    assert client.get(url).status_code == 401
    for method in (client.get, client.post, client.delete):
        assert method(url, headers=outsider).status_code == 403
    pending = client.post(url, headers=auth_headers).json()
    assert pending == {"requested_by": game["me"], "code": None}
    assert client.post(url, headers=auth_headers).json() == pending
    assert client.get(url, headers=rival_headers).json() == pending
    assert client.delete(url, headers=auth_headers).json()["requested_by"] is None
    client.post(url, headers=rival_headers).raise_for_status()
    ready = client.post(url, headers=auth_headers).json()
    assert ready["code"] and ready["code"] != game["code"]
    assert client.post(url, headers=rival_headers).json() == ready
    assert client.delete(url, headers=rival_headers).json() == ready
    for headers in (auth_headers, rival_headers):
        fresh = client.get(f"/battles/{ready['code']}", headers=headers).json()
        assert fresh["variant"] == "restore"
        assert fresh["mode"] == "async"
        assert fresh["status"] == "active"
        assert len(fresh["players"]) == 2
        assert all(player["score"] == 0 for player in fresh["players"])
        assert all(r["answer"] is None for r in fresh["rounds"])
        assert len(client.get("/battles", headers=headers).json()) == 2
    assert client.get("/profile", headers=auth_headers).json()["balances"] == before
