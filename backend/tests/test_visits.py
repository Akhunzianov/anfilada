from datetime import UTC, datetime

from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from sainprpg.models.content import Course
from sainprpg.models.ledger import Currency
from sainprpg.models.user import User
from sainprpg.models.visit import VisitMode
from sainprpg.services import ledger, visit


def _event(key: str, mode: str = "virtual", answer: str | None = None) -> dict[str, object]:
    return {
        "hall_slug": "hermitage.hall.254",
        "mode": mode,
        "answer": answer,
        "occurred_at": datetime.now(UTC).isoformat(),
        "idempotency_key": key,
    }


def test_virtual_checkin_needs_no_answer(session: Session, user: User, course: Course) -> None:
    v = visit.check_in(
        session,
        user_id=user.id,
        hall_slug="hermitage.hall.254",
        mode=VisitMode.VIRTUAL,
        answer=None,
        occurred_at=datetime.now(UTC),
        idempotency_key="key-virt-001",
    )
    assert v.mode is VisitMode.VIRTUAL
    assert ledger.balances(session, user.id)[Currency.XP] == 15


def test_physical_checkin_rejects_a_wrong_answer(
    session: Session, user: User, course: Course
) -> None:
    from sainprpg.core.errors import WrongCheckinAnswerError

    try:
        visit.check_in(
            session,
            user_id=user.id,
            hall_slug="hermitage.hall.254",
            mode=VisitMode.PHYSICAL,
            answer="47",
            occurred_at=datetime.now(UTC),
            idempotency_key="key-phys-001",
        )
    except WrongCheckinAnswerError:
        pass
    else:
        raise AssertionError("a wrong answer must not check the user in")
    assert ledger.balances(session, user.id)[Currency.XP] == 0


def test_physical_checkin_answer_is_case_and_space_insensitive(
    session: Session, user: User, course: Course
) -> None:
    v = visit.check_in(
        session,
        user_id=user.id,
        hall_slug="hermitage.hall.254",
        mode=VisitMode.PHYSICAL,
        answer="  3 ",
        occurred_at=datetime.now(UTC),
        idempotency_key="key-phys-002",
    )
    assert v.mode is VisitMode.PHYSICAL


def test_sync_is_safe_to_replay(
    client: TestClient, auth_headers: dict[str, str], course: Course, user: User
) -> None:
    body = {"events": [_event("key-dup-0001")]}
    first = client.post("/visits/sync", json=body, headers=auth_headers)
    second = client.post("/visits/sync", json=body, headers=auth_headers)
    assert first.status_code == second.status_code == 200
    assert first.json()["xp"] == second.json()["xp"] == 15


def test_sync_reports_per_event_and_does_not_fail_the_batch(
    client: TestClient, auth_headers: dict[str, str], course: Course
) -> None:
    body = {
        "events": [
            _event("key-good-001"),
            {**_event("key-bad-0001"), "hall_slug": "hermitage.hall.does-not-exist"},
            _event("key-good-002", mode="physical", answer="3"),
        ]
    }
    r = client.post("/visits/sync", json=body, headers=auth_headers)
    assert r.status_code == 200
    results = {x["idempotency_key"]: x for x in r.json()["results"]}
    assert results["key-good-001"]["accepted"] is True
    assert results["key-bad-0001"]["accepted"] is False
    assert results["key-bad-0001"]["code"] == "not_found"
    assert results["key-good-002"]["accepted"] is True


def test_course_detail_marks_visited_halls(
    client: TestClient, auth_headers: dict[str, str], course: Course
) -> None:
    client.post("/visits/sync", json={"events": [_event("key-seen-001")]}, headers=auth_headers)
    r = client.get(f"/courses/{course.slug}", headers=auth_headers)
    assert r.status_code == 200
    assert r.json()["halls"][0]["visited"] is True


def test_course_detail_is_localised_by_accept_language(
    client: TestClient, auth_headers: dict[str, str], course: Course
) -> None:
    ru = client.get(f"/courses/{course.slug}", headers=auth_headers)
    en = client.get(f"/courses/{course.slug}", headers={**auth_headers, "Accept-Language": "en-GB"})
    assert ru.json()["title"] == "Голландский золотой век"
    assert en.json()["title"] == "The Dutch Golden Age"


def test_checkin_question_never_leaks_the_answer(
    client: TestClient, auth_headers: dict[str, str], course: Course
) -> None:
    r = client.get("/courses/halls/hermitage.hall.254/checkin-question", headers=auth_headers)
    assert r.status_code == 200
    assert "answer" not in r.json()
