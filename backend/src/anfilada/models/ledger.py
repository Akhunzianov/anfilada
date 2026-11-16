import enum
import uuid
from uuid import UUID

from sqlalchemy import Enum, ForeignKey, Integer, String, UniqueConstraint, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from anfilada.db.base import Base, TimestampMixin


class Currency(enum.StrEnum):
    XP = "xp"
    COINS = "coins"


class EventKind(enum.StrEnum):
    """What the client reports. The server, not the client, decides what each is worth."""

    HALL_CHECKIN_PHYSICAL = "hall_checkin_physical"
    HALL_CHECKIN_VIRTUAL = "hall_checkin_virtual"
    EXERCISE_CORRECT = "exercise_correct"
    QUEST_SOLVED = "quest_solved"
    COURSE_COMPLETED = "course_completed"
    DUEL_WON = "duel_won"
    DUEL_PLAYED = "duel_played"
    SHOP_PURCHASE = "shop_purchase"
    CORRECTION = "correction"
    ADVENTURE_TASK = "adventure_task"
    CHALLENGE_BONUS = "challenge_bonus"


class LedgerEntry(Base, TimestampMixin):
    """Append-only. Never UPDATE, never DELETE — correct a mistake by appending a
    CORRECTION entry. See docs/adr/0003-append-only-ledger.md.

    `idempotency_key` is generated on the client so that an offline phone retrying a
    flush cannot double-award.
    """

    __tablename__ = "ledger_entry"
    # One event awards at most one entry per currency (XP and coins together), so the
    # uniqueness that makes replay safe is per-currency, not per-key alone.
    __table_args__ = (
        UniqueConstraint("user_id", "idempotency_key", "currency", name="uq_ledger_idem"),
    )

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"), index=True)
    idempotency_key: Mapped[str] = mapped_column(String(64))

    kind: Mapped[EventKind] = mapped_column(Enum(EventKind, native_enum=False))
    currency: Mapped[Currency] = mapped_column(Enum(Currency, native_enum=False))
    amount: Mapped[int] = mapped_column(Integer)

    # Free-form provenance, e.g. the hall or exercise slug this came from.
    subject: Mapped[str | None] = mapped_column(String(128), default=None)
