from fastapi import APIRouter

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.core.errors import DomainError
from anfilada.models.ledger import Currency
from anfilada.schemas.visit import EventResult, SyncRequest, SyncResponse
from anfilada.services import ledger, visit

router = APIRouter(prefix="/visits", tags=["visits"])


@router.post("/sync", response_model=SyncResponse)
def sync(body: SyncRequest, user: CurrentUser, session: SessionDep) -> SyncResponse:
    """Flush the client's offline outbox.

    Safe to replay: every event carries an idempotency key. Results are per-event so a
    single invalid event never discards the rest of the batch. See ADR 0002.
    """
    results: list[EventResult] = []
    for event in body.events:
        try:
            visit.check_in(
                session,
                user_id=user.id,
                hall_slug=event.hall_slug,
                mode=event.mode,
                answer=event.answer,
                occurred_at=event.occurred_at,
                idempotency_key=event.idempotency_key,
            )
        except DomainError as exc:
            session.flush()
            results.append(
                EventResult(idempotency_key=event.idempotency_key, accepted=False, code=exc.code)
            )
        else:
            results.append(EventResult(idempotency_key=event.idempotency_key, accepted=True))

    totals = ledger.balances(session, user.id)
    return SyncResponse(results=results, xp=totals[Currency.XP], coins=totals[Currency.COINS])
