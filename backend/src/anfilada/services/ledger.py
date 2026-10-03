from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.models.ledger import Currency, EventKind, LedgerEntry

# The single source of truth for reward values. Rebalancing the economy is a change to
# this table and nothing else. Physical visits are worth more than virtual ones by
# design — see docs/adr/0004-checkin-without-positioning.md.
AWARDS: dict[EventKind, dict[Currency, int]] = {
    EventKind.HALL_CHECKIN_PHYSICAL: {Currency.XP: 50, Currency.COINS: 10},
    EventKind.HALL_CHECKIN_VIRTUAL: {Currency.XP: 15, Currency.COINS: 3},
    EventKind.EXERCISE_CORRECT: {Currency.XP: 10, Currency.COINS: 1},
    EventKind.QUEST_SOLVED: {Currency.XP: 25, Currency.COINS: 5},
    EventKind.COURSE_COMPLETED: {Currency.XP: 200, Currency.COINS: 50},
    EventKind.DUEL_WON: {Currency.XP: 60, Currency.COINS: 15},
    EventKind.DUEL_PLAYED: {Currency.XP: 20, Currency.COINS: 5},
}


def award(
    session: Session,
    *,
    user_id: UUID,
    kind: EventKind,
    idempotency_key: str,
    subject: str | None = None,
) -> list[LedgerEntry]:
    """Append ledger entries for an event. Safe to call repeatedly with the same key.

    Returns the entries that already existed if this key was seen before, so a retrying
    client observes the same outcome rather than a duplicate award.
    """
    existing = list(
        session.scalars(
            select(LedgerEntry).where(
                LedgerEntry.user_id == user_id,
                LedgerEntry.idempotency_key == idempotency_key,
            )
        )
    )
    if existing:
        return existing

    entries = [
        LedgerEntry(
            user_id=user_id,
            idempotency_key=idempotency_key,
            kind=kind,
            currency=currency,
            amount=amount,
            subject=subject,
        )
        for currency, amount in AWARDS.get(kind, {}).items()
    ]
    session.add_all(entries)
    session.flush()
    return entries


def spend(
    session: Session,
    *,
    user_id: UUID,
    currency: Currency,
    amount: int,
    idempotency_key: str,
    subject: str,
) -> LedgerEntry:
    """Append a negative entry. Callers must check the balance first; this does not."""
    if amount <= 0:
        raise ValueError("spend amount must be positive")
    entry = LedgerEntry(
        user_id=user_id,
        idempotency_key=idempotency_key,
        kind=EventKind.SHOP_PURCHASE,
        currency=currency,
        amount=-amount,
        subject=subject,
    )
    session.add(entry)
    session.flush()
    return entry


def balances(session: Session, user_id: UUID) -> dict[Currency, int]:
    """Derived from the ledger, never stored. See ADR 0003."""
    rows = session.execute(
        select(LedgerEntry.currency, LedgerEntry.amount).where(LedgerEntry.user_id == user_id)
    ).all()
    totals = dict.fromkeys(Currency, 0)
    for currency, amount in rows:
        totals[currency] += amount
    return totals
