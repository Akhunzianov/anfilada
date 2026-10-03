from datetime import datetime
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.core.errors import NotFoundError, WrongQuestAnswerError
from anfilada.models.ledger import EventKind
from anfilada.models.quest import Quest, QuestCompletion
from anfilada.services import ledger


def solve(
    session: Session,
    *,
    user_id: UUID,
    quest_id: str,
    answer_index: int,
    occurred_at: datetime,
    idempotency_key: str,
) -> QuestCompletion:
    """Record a solved quest and award it once per user, however many times it is solved."""
    quest = session.get(Quest, quest_id)
    if quest is None:
        raise NotFoundError(f"Unknown quest: {quest_id}")

    existing = session.scalar(
        select(QuestCompletion).where(
            QuestCompletion.user_id == user_id, QuestCompletion.quest_id == quest_id
        )
    )
    if existing is not None and existing.idempotency_key == idempotency_key:
        return existing

    if answer_index != quest.answer_index:
        raise WrongQuestAnswerError("That is not where it is")

    if existing is not None:
        return existing

    completion = QuestCompletion(
        user_id=user_id,
        quest_id=quest_id,
        occurred_at=occurred_at,
        idempotency_key=idempotency_key,
    )
    session.add(completion)
    ledger.award(
        session,
        user_id=user_id,
        kind=EventKind.QUEST_SOLVED,
        idempotency_key=idempotency_key,
        subject=quest_id,
    )
    session.flush()
    return completion


def solved_quest_ids(session: Session, user_id: UUID) -> list[str]:
    return list(
        session.scalars(
            select(QuestCompletion.quest_id)
            .where(QuestCompletion.user_id == user_id)
            .order_by(QuestCompletion.quest_id)
        )
    )
