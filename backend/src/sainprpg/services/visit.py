from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from sainprpg.core.errors import NotFoundError, WrongCheckinAnswerError
from sainprpg.models.content import CheckinQuestion, Hall
from sainprpg.models.ledger import EventKind
from sainprpg.models.visit import HallVisit, VisitMode
from sainprpg.services import ledger

_AWARD_FOR_MODE = {
    VisitMode.PHYSICAL: EventKind.HALL_CHECKIN_PHYSICAL,
    VisitMode.VIRTUAL: EventKind.HALL_CHECKIN_VIRTUAL,
}


def _normalise(answer: str) -> str:
    return answer.strip().casefold()


def check_in(
    session: Session,
    *,
    user_id: UUID,
    hall_slug: str,
    mode: VisitMode,
    answer: str | None,
    occurred_at: datetime,
    idempotency_key: str,
) -> HallVisit:
    """Record a hall visit and award XP exactly once per idempotency key.

    A physical check-in must be accompanied by the answer to one of the hall's
    proof-of-presence questions (ADR 0004). Virtual check-ins need no answer.
    """
    hall = session.get(Hall, hall_slug)
    if hall is None:
        raise NotFoundError(f"Unknown hall: {hall_slug}")

    existing = session.scalar(
        select(HallVisit).where(HallVisit.user_id == user_id, HallVisit.hall_slug == hall_slug)
    )
    if existing is not None and existing.idempotency_key == idempotency_key:
        return existing

    if mode is VisitMode.PHYSICAL:
        accepted = {
            _normalise(q.answer)
            for q in session.scalars(
                select(CheckinQuestion).where(CheckinQuestion.hall_slug == hall_slug)
            )
        }
        if not accepted:
            raise NotFoundError(f"Hall {hall_slug} has no check-in questions")
        if answer is None or _normalise(answer) not in accepted:
            raise WrongCheckinAnswerError("That is not what this room looks like")

    if existing is not None:
        # Upgrading virtual to physical: award the difference by recording a new event.
        if existing.mode is VisitMode.VIRTUAL and mode is VisitMode.PHYSICAL:
            existing.mode = VisitMode.PHYSICAL
            ledger.award(
                session,
                user_id=user_id,
                kind=EventKind.HALL_CHECKIN_PHYSICAL,
                idempotency_key=idempotency_key,
                subject=hall_slug,
            )
        return existing

    visit = HallVisit(
        user_id=user_id,
        hall_slug=hall_slug,
        mode=mode,
        occurred_at=occurred_at,
        idempotency_key=idempotency_key,
    )
    session.add(visit)
    ledger.award(
        session,
        user_id=user_id,
        kind=_AWARD_FOR_MODE[mode],
        idempotency_key=idempotency_key,
        subject=hall_slug,
    )
    session.flush()
    return visit


def visited_hall_slugs(session: Session, user_id: UUID) -> set[str]:
    return set(session.scalars(select(HallVisit.hall_slug).where(HallVisit.user_id == user_id)))
