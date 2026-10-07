from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.models.battle import BattleMode, BattleStatus
from anfilada.models.content import Course
from anfilada.models.user import User
from anfilada.services import battle, territory
from battle_helpers import add_user


def test_create_requires_live_and_returns_no_locations_answer(
    client: TestClient, course: Course, auth_headers: dict[str, str]
) -> None:
    response = client.post(
        "/battles",
        headers=auth_headers,
        json={"course_slug": course.slug, "mode": "async", "variant": "territory"},
    )
    assert response.status_code == 422
    response = client.post(
        "/battles",
        headers=auth_headers,
        json={"course_slug": course.slug, "mode": "live", "variant": "territory"},
    )
    assert response.status_code == 201, response.text
    state = response.json()
    assert state["variant"] == "territory"
    assert len(state["territory_locations"]) == 6
    assert len(state["rounds"]) == 9
    assert state["territory_owners"] == {}
    for rnd in state["rounds"]:
        assert rnd["answer"] is None
        assert rnd["explanation"] is None
        assert rnd["capture_owner"] is None
        assert rnd["kind"] == "choice"
        assert rnd["picture"].startswith("geo-")


def test_fastest_correct_captures_wrong_answer_cannot_steal_and_tie_preserves_owner(
    session: Session, course: Course, user: User
) -> None:
    rival = add_user(session, "Rival")
    match = battle.create_battle(
        session, user_id=user.id, course_slug=course.slug, mode=BattleMode.LIVE, variant="territory"
    )
    battle.join_battle(session, user_id=rival.id, code=match.code)
    first, second, third = match.rounds[:3]
    # Repeated room lets us exercise recapture instead of accumulating quiz points.
    second.answer = first.answer
    third.answer = first.answer
    start = datetime(2026, 10, 7, tzinfo=UTC)
    for index, rnd in enumerate((first, second, third)):
        rnd.started_at = start + timedelta(minutes=index)
        if index == 0:
            values, seconds = (rnd.answer, rnd.answer), (2, 5)
        elif index == 1:
            values, seconds = ((rnd.answer + 1) % 6, rnd.answer), (1, 4)
        else:
            values, seconds = (rnd.answer, rnd.answer), (3, 3)
        for player, value, elapsed in zip((user, rival), values, seconds, strict=True):
            battle.record_answer(
                session,
                match,
                user_id=player.id,
                round_index=rnd.index,
                value=value,
                idempotency_key=None,
                now=rnd.started_at + timedelta(seconds=elapsed),
            )
        number = rnd.question["territory_locations"][rnd.answer]["number"]
        owner = user.id if index == 0 else rival.id
        assert territory.owners(match)[number] == owner
        assert [p.score for p in match.players] == ([1, 0] if index == 0 else [0, 1])
        battle.resolve_round(session, match, rnd.index, now=rnd.started_at + timedelta(seconds=10))
        assert sum(p.score for p in match.players) == 1
    assert battle.round_state(match, third).capture_owner is None
    assert battle.round_state(match, second).explanation is not None
    assert match.status is BattleStatus.ACTIVE


def test_invalid_room_and_deadline_leave_territory_unchanged(
    session: Session, course: Course, user: User
) -> None:
    from anfilada.core.errors import DomainError

    match = battle.create_battle(
        session, user_id=user.id, course_slug=course.slug, mode=BattleMode.LIVE, variant="territory"
    )
    rnd = match.rounds[0]
    rnd.started_at = datetime(2026, 10, 7, tzinfo=UTC)
    for value, seconds in ((99, 2), (-1, 2), (rnd.answer, 60)):
        with pytest.raises(DomainError):
            battle.record_answer(
                session,
                match,
                user_id=user.id,
                round_index=0,
                value=value,
                idempotency_key=None,
                now=rnd.started_at + timedelta(seconds=seconds),
            )
    assert match.answers == []
    assert territory.owners(match) == {}
    battle.resolve_round(session, match, 0, now=rnd.started_at + timedelta(minutes=2))
    assert match.players[0].score == 0
