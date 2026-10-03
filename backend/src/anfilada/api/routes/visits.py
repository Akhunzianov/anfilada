from fastapi import APIRouter
from sqlalchemy.orm import Session

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.core.errors import DomainError
from anfilada.models.ledger import Currency
from anfilada.models.user import User
from anfilada.schemas.visit import CheckinEvent, EventResult, SyncEvent, SyncRequest, SyncResponse
from anfilada.services import ledger, quest, visit

router = APIRouter(prefix="/visits", tags=["visits"])


def _apply(session: Session, user: User, event: SyncEvent) -> None:
    if isinstance(event, CheckinEvent):
        visit.check_in(
            session,
            user_id=user.id,
            hall_slug=event.hall_slug,
            mode=event.mode,
            answer=event.answer,
            occurred_at=event.occurred_at,
            idempotency_key=event.idempotency_key,
        )
    else:
        quest.solve(
            session,
            user_id=user.id,
            quest_id=event.quest_id,
            answer_index=event.answer_index,
            occurred_at=event.occurred_at,
            idempotency_key=event.idempotency_key,
        )


@router.post("/sync", response_model=SyncResponse)
def sync(body: SyncRequest, user: CurrentUser, session: SessionDep) -> SyncResponse:
    """Flush the client's offline outbox.

    Safe to replay: every event carries an idempotency key. Results are per-event so a
    single invalid event never discards the rest of the batch. See ADR 0002.
    """
    results: list[EventResult] = []
    for event in body.events:
        try:
            _apply(session, user, event)
        except DomainError as exc:
            session.flush()
            results.append(
                EventResult(idempotency_key=event.idempotency_key, accepted=False, code=exc.code)
            )
        else:
            results.append(EventResult(idempotency_key=event.idempotency_key, accepted=True))

    totals = ledger.balances(session, user.id)
    return SyncResponse(results=results, xp=totals[Currency.XP], coins=totals[Currency.COINS])
