from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.core.errors import (
    ConflictError,
    InsufficientCoinsError,
    ItemNotOwnedError,
    LevelRequiredError,
    NotFoundError,
)
from anfilada.models.ledger import Currency, EventKind, LedgerEntry
from anfilada.models.user import User
from anfilada.services import ledger
from anfilada.services.adventure_game import catalogue

DEFAULT_SKIN = "vasily.default"


def prices() -> dict[str, int]:
    return {item["slug"]: item["price"] for item in catalogue()["game"]["items"]}


def owned_items(session: Session, user_id: UUID) -> set[str]:
    """Derived from the ledger: a purchase entry is the proof of ownership, so there is
    no second table that could disagree with what was paid for."""
    subjects = session.scalars(
        select(LedgerEntry.subject).where(
            LedgerEntry.user_id == user_id,
            LedgerEntry.kind == EventKind.SHOP_PURCHASE,
        )
    )
    return {s for s in subjects if s is not None}


def purchase(session: Session, *, user: User, item: str, idempotency_key: str) -> None:
    """Buy an item. Safe to replay with the same key: a retry after a dropped response
    must not charge twice."""
    price = prices().get(item)
    if price is None:
        raise NotFoundError(f"Unknown item: {item}")

    session.scalar(select(User.id).where(User.id == user.id).with_for_update())

    replayed = session.scalar(
        select(LedgerEntry).where(
            LedgerEntry.user_id == user.id,
            LedgerEntry.idempotency_key == idempotency_key,
        )
    )
    if replayed is not None:
        if (
            replayed.kind != EventKind.SHOP_PURCHASE
            or replayed.currency != Currency.COINS
            or replayed.subject != item
        ):
            raise ConflictError("Idempotency key belongs to a different event")
        return

    if item in owned_items(session, user.id):
        raise ConflictError(f"{item} is already owned")
    required_level = next(
        entry["level"] for entry in catalogue()["game"]["items"] if entry["slug"] == item
    )
    if ledger.balances(session, user.id)[Currency.XP] // 100 + 1 < required_level:
        raise LevelRequiredError(f"{item} needs explorer level {required_level}")
    if ledger.balances(session, user.id)[Currency.COINS] < price:
        raise InsufficientCoinsError(f"{item} costs {price} coins")

    ledger.spend(
        session,
        user_id=user.id,
        currency=Currency.COINS,
        amount=price,
        idempotency_key=idempotency_key,
        subject=item,
    )


def equip(session: Session, *, user: User, item: str) -> None:
    if item != DEFAULT_SKIN and item not in owned_items(session, user.id):
        raise ItemNotOwnedError(f"{item} is not owned")
    user.equipped_skin = item
    session.flush()
