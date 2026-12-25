import asyncio
from collections.abc import Iterator
from contextlib import AbstractContextManager, nullcontext
from datetime import timedelta
from typing import Any
from unittest.mock import AsyncMock

import pytest
from fastapi import WebSocket
from fastapi.testclient import TestClient
from sqlalchemy import select
from sqlalchemy.orm import Session
from starlette.websockets import WebSocketDisconnect

from anfilada.core.config import get_settings
from anfilada.core.errors import BattleRoundNotOpenError
from anfilada.db.base import utcnow
from anfilada.db.session import get_session_factory
from anfilada.main import app
from anfilada.models.battle import Battle, BattleRound
from anfilada.models.content import Course
from anfilada.models.ledger import Currency, EventKind
from anfilada.models.user import User
from anfilada.services import battle as battles
from anfilada.services import battle_live, ledger
from battle_helpers import add_battle_content, add_user, headers_for

ROUND_SECONDS = 0.5


@pytest.fixture
def rival(session: Session) -> User:
    return add_user(session, "Murka")


@pytest.fixture
def live_client(
    client: TestClient, session: Session, course: Course, monkeypatch: pytest.MonkeyPatch
) -> Iterator[TestClient]:
    add_battle_content(session, course)
    monkeypatch.setattr(get_settings(), "battle_countdown_seconds", 0.01)
    monkeypatch.setattr(get_settings(), "battle_round_seconds", ROUND_SECONDS)
    monkeypatch.setattr(get_settings(), "battle_tick_seconds", 0.01)
    monkeypatch.setattr(get_settings(), "battle_result_seconds", 0.01)

    def _factory() -> AbstractContextManager[Session]:
        return nullcontext(session)

    app.dependency_overrides[get_session_factory] = lambda: _factory
    yield client


def _create_live(client: TestClient, creator: User, rival: User | None) -> str:
    r = client.post(
        "/battles",
        json={"course_slug": "hermitage.dutch-golden-age", "mode": "live"},
        headers=headers_for(creator),
    )
    assert r.status_code == 201, r.text
    code: str = r.json()["code"]
    if rival is not None:
        assert client.post(f"/battles/{code}/join", headers=headers_for(rival)).is_success
    return code


def _round_answers(session: Session, code: str) -> list[BattleRound]:
    battle = session.scalar(select(Battle).where(Battle.code == code))
    assert battle is not None
    return list(battle.rounds)


def _url(code: str, user: User) -> str:
    return f"/battles/{code}/live?token={headers_for(user)['Authorization'].split(' ', 1)[1]}"


def _wrong(rnd: BattleRound) -> int:
    return rnd.answer + 30 if rnd.kind == "year" else 1 - rnd.answer


def test_live_battle_plays_every_round_and_rewards_the_faster_correct_player(
    live_client: TestClient, session: Session, user: User, rival: User
) -> None:
    code = _create_live(live_client, user, rival)
    rounds = _round_answers(session, code)

    with live_client.websocket_connect(_url(code, user)) as me:
        hello = me.receive_json()
        assert hello["type"] == "state"
        assert hello["status"] == "active"
        assert all(r["answer"] is None for r in hello["rounds"])

        with live_client.websocket_connect(_url(code, rival)) as them:
            assert them.receive_json()["type"] == "state"
            assert len(me.receive_json()["players"]) == 2
            assert me.receive_json() == {"type": "countdown", "seconds": 1}
            assert them.receive_json() == {"type": "countdown", "seconds": 1}

            for rnd in rounds:
                for socket in (me, them):
                    message = socket.receive_json()
                    assert message["type"] == "round"
                    assert message["index"] == rnd.index
                    assert message["deadline_ms"] == int(ROUND_SECONDS * 1000)
                    assert "answer" not in message
                me.send_json({"type": "answer", "round_index": rnd.index, "value": rnd.answer})
                them.send_json({"type": "answer", "round_index": rnd.index, "value": _wrong(rnd)})

                result: dict[str, Any] = me.receive_json()
                assert them.receive_json() == result
                assert result["type"] == "round_result"
                assert result["index"] == rnd.index
                assert result["answer"] == rnd.answer
                points = {a["user_id"]: a["points"] for a in result["answers"]}
                assert points[str(user.id)] > 100
                assert points[str(rival.id)] < points[str(user.id)]
                assert set(result["totals"]) == {str(user.id), str(rival.id)}

            mine = me.receive_json()
            theirs = them.receive_json()

    assert mine["type"] == theirs["type"] == "finished"
    assert mine["status"] == "finished"
    assert mine["result"] == "won"
    assert theirs["result"] == "lost"
    assert mine["winner_user_id"] == str(user.id)
    assert all(r["resolved"] for r in mine["rounds"])

    won = ledger.AWARDS[EventKind.DUEL_WON][Currency.XP]
    played = ledger.AWARDS[EventKind.DUEL_PLAYED][Currency.XP]
    assert ledger.balances(session, user.id)[Currency.XP] == played + won
    assert ledger.balances(session, rival.id)[Currency.XP] == played

    invitation = f"/battles/{code}/rematch"
    assert live_client.post(invitation, headers=headers_for(user)).json()["code"] is None
    rematch = live_client.post(invitation, headers=headers_for(rival)).json()["code"]
    assert rematch and rematch != code
    assert live_client.get(invitation, headers=headers_for(user)).json()["code"] == rematch
    with live_client.websocket_connect(_url(rematch, user)) as reconnected:
        game = reconnected.receive_json()
        assert game["mode"] == "live"
        assert game["status"] == "active"
        assert len(game["players"]) == 2
        assert all(player["score"] == 0 for player in game["players"])


def test_territory_live_capture_reconnect_and_rewards(
    live_client: TestClient, session: Session, user: User, rival: User
) -> None:
    response = live_client.post(
        "/battles",
        headers=headers_for(user),
        json={"course_slug": "hermitage.dutch-golden-age", "mode": "live", "variant": "territory"},
    )
    assert response.status_code == 201
    code = response.json()["code"]
    live_client.post(f"/battles/{code}/join", headers=headers_for(rival))
    rounds = _round_answers(session, code)
    with live_client.websocket_connect(_url(code, user)) as me:
        assert me.receive_json()["variant"] == "territory"
        with live_client.websocket_connect(_url(code, rival)) as them:
            assert them.receive_json()["type"] == "state"
            me.receive_json()
            assert me.receive_json()["type"] == "countdown"
            assert them.receive_json()["type"] == "countdown"
            held = {}
            for rnd in rounds:
                for socket in (me, them):
                    question = socket.receive_json()
                    assert question["type"] == "round"
                    assert "answer" not in question
                    assert "explanation" not in question
                    assert "capture_owner" not in question
                me.send_json({"type": "answer", "round_index": rnd.index, "value": rnd.answer})
                them.send_json(
                    {"type": "answer", "round_index": rnd.index, "value": (rnd.answer + 1) % 6}
                )
                result = me.receive_json()
                assert them.receive_json() == result
                number = rnd.question["territory_locations"][rnd.answer]["number"]
                held[number] = str(user.id)
                assert result["territory_owners"] == held
                assert result["capture_owner"] == str(user.id)
                assert result["explanation"]["ru"]
                assert result["totals"] == {str(user.id): len(held), str(rival.id): 0}
            finished = me.receive_json()
            assert finished["result"] == "won"
            assert them.receive_json()["result"] == "lost"
    assert finished["players"][0]["score"] == 6
    assert len(finished["territory_owners"]) == 6
    with live_client.websocket_connect(_url(code, user)) as resumed:
        restored = resumed.receive_json()
        assert restored["status"] == "finished"
        assert restored["territory_owners"] == held
    assert ledger.balances(session, user.id)[Currency.XP] == (
        ledger.AWARDS[EventKind.DUEL_WON][Currency.XP]
        + ledger.AWARDS[EventKind.DUEL_PLAYED][Currency.XP]
    )


def test_a_live_round_resolves_at_the_deadline_without_a_missing_answer(
    live_client: TestClient, session: Session, user: User, rival: User
) -> None:
    code = _create_live(live_client, user, rival)
    rounds = _round_answers(session, code)

    with (
        live_client.websocket_connect(_url(code, user)) as me,
        live_client.websocket_connect(_url(code, rival)) as them,
    ):
        for _ in range(2):
            me.receive_json()
        them.receive_json()
        assert me.receive_json()["type"] == them.receive_json()["type"] == "countdown"

        for rnd in rounds:
            assert me.receive_json()["type"] == them.receive_json()["type"] == "round"
            me.send_json({"type": "answer", "round_index": rnd.index, "value": rnd.answer})
            result = me.receive_json()
            assert them.receive_json() == result
            assert [a["user_id"] for a in result["answers"]] == [str(user.id)]
            assert result["totals"][str(rival.id)] == 0

        assert me.receive_json()["result"] == "won"
        assert them.receive_json()["result"] == "lost"


def test_live_socket_reports_bad_messages_and_unopened_rounds(
    live_client: TestClient, user: User
) -> None:
    code = _create_live(live_client, user, None)
    with live_client.websocket_connect(_url(code, user)) as me:
        assert me.receive_json()["status"] == "waiting"
        me.send_text("not json")
        assert me.receive_json() == {"type": "error", "code": "invalid_message"}
        me.send_json({"type": "answer", "round_index": 0, "value": 1})
        assert me.receive_json() == {"type": "error", "code": "battle_round_not_open"}


def test_live_socket_rejects_bad_tokens_outsiders_and_async_battles(
    live_client: TestClient, session: Session, user: User, rival: User
) -> None:
    code = _create_live(live_client, user, None)

    with (
        pytest.raises(WebSocketDisconnect) as bad_token,
        live_client.websocket_connect(f"/battles/{code}/live?token=nonsense"),
    ):
        pass
    assert bad_token.value.code == 4401

    with (
        pytest.raises(WebSocketDisconnect) as outsider,
        live_client.websocket_connect(_url(code, rival)),
    ):
        pass
    assert outsider.value.code == 4403

    async_code = live_client.post(
        "/battles",
        json={"course_slug": "hermitage.dutch-golden-age", "mode": "async"},
        headers=headers_for(user),
    ).json()["code"]
    with (
        pytest.raises(WebSocketDisconnect) as wrong_mode,
        live_client.websocket_connect(_url(async_code, user)),
    ):
        pass
    assert wrong_mode.value.code == 4409


def test_the_countdown_ticks_once_a_second(
    live_client: TestClient,
    session: Session,
    user: User,
    rival: User,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(get_settings(), "battle_countdown_seconds", 3)
    monkeypatch.setattr(get_settings(), "battle_tick_seconds", 0.01)
    code = _create_live(live_client, user, rival)

    with live_client.websocket_connect(_url(code, user)) as me:
        me.receive_json()
        with live_client.websocket_connect(_url(code, rival)) as them:
            them.receive_json()
            me.receive_json()
            ticks = [me.receive_json() for _ in range(3)]

    assert ticks == [{"type": "countdown", "seconds": s} for s in (3, 2, 1)]


def test_a_waiting_live_battle_tells_the_player_when_it_is_cancelled(
    live_client: TestClient, user: User
) -> None:
    code = _create_live(live_client, user, None)

    with live_client.websocket_connect(_url(code, user)) as me:
        assert me.receive_json()["status"] == "waiting"
        assert live_client.post(f"/battles/{code}/cancel", headers=headers_for(user)).is_success
        assert me.receive_json() == {"type": "cancelled"}


@pytest.mark.parametrize("already_answered", [False, True])
def test_reconnect_restores_current_round_time_and_submission_without_leaking_answers(
    live_client: TestClient,
    session: Session,
    user: User,
    rival: User,
    monkeypatch: pytest.MonkeyPatch,
    already_answered: bool,
) -> None:
    code = _create_live(live_client, user, rival)
    battle = battles.find_battle(session, code)
    now = utcnow()
    rnd = battle.rounds[0]
    rnd.started_at = now - timedelta(seconds=0.2)
    if already_answered:
        battles.record_answer(
            session,
            battle,
            user_id=user.id,
            round_index=0,
            value=rnd.answer,
            idempotency_key=None,
            now=now,
        )
    session.commit()
    monkeypatch.setattr(battle_live, "utcnow", lambda: now)
    websocket = AsyncMock(spec=WebSocket)
    service = battle_live.LiveBattles()

    asyncio.run(service.connect(code, user.id, websocket, lambda: nullcontext(session)))

    messages = [call.args[0] for call in websocket.send_json.call_args_list]
    assert len(messages) == 2
    assert messages[0]["type"] == "state"
    restored = messages[1]
    assert restored["type"] == "round"
    assert restored["index"] == 0
    assert restored["deadline_ms"] == 300
    assert restored["answered"] is already_answered
    assert not {"answer", "answers", "answered_by"} & restored.keys()


@pytest.mark.parametrize("elapsed", [ROUND_SECONDS, ROUND_SECONDS + 0.1])
def test_live_answer_at_or_after_deadline_cannot_score_before_runner_resolves(
    live_client: TestClient, session: Session, user: User, rival: User, elapsed: float
) -> None:
    code = _create_live(live_client, user, rival)
    battle = battles.find_battle(session, code)
    now = utcnow()
    rnd = battle.rounds[0]
    rnd.started_at = now - timedelta(seconds=elapsed)
    session.commit()

    with pytest.raises(BattleRoundNotOpenError):
        battles.record_answer(
            session,
            battle,
            user_id=user.id,
            round_index=0,
            value=rnd.answer,
            idempotency_key=None,
            now=now,
        )

    assert battle.answers == []
    assert all(player.score == 0 for player in battle.players)


def test_flash_reconnect_preserves_preview_and_blocks_early_guesses(
    live_client: TestClient,
    session: Session,
    user: User,
    rival: User,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(get_settings(), "battle_round_seconds", 15)
    code = live_client.post(
        "/battles",
        json={"course_slug": "hermitage.dutch-golden-age", "mode": "live", "variant": "flash"},
        headers=headers_for(user),
    ).json()["code"]
    assert live_client.post(f"/battles/{code}/join", headers=headers_for(rival)).is_success
    battle = battles.find_battle(session, code)
    start = utcnow()
    rnd = battle.rounds[0]
    rnd.started_at = start
    session.commit()
    monkeypatch.setattr(battle_live, "utcnow", lambda: start + timedelta(seconds=2))
    with live_client.websocket_connect(_url(code, user)) as socket:
        assert socket.receive_json()["type"] == "state"
        assert socket.receive_json()["preview_ms"] == 1000

    def guess(elapsed: float) -> None:
        battles.record_answer(
            session,
            battle,
            user_id=user.id,
            round_index=0,
            value=rnd.answer,
            idempotency_key=None,
            now=start + timedelta(seconds=elapsed),
        )

    with pytest.raises(BattleRoundNotOpenError):
        guess(2.999)
    guess(3)
    assert len(battle.answers) == 1
