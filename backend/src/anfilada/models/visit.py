import enum
import uuid
from datetime import datetime
from uuid import UUID

from sqlalchemy import DateTime, Enum, ForeignKey, String, UniqueConstraint, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from anfilada.db.base import Base, TimestampMixin


class VisitMode(enum.StrEnum):
    PHYSICAL = "physical"
    VIRTUAL = "virtual"


class HallVisit(Base, TimestampMixin):
    """One row per (user, hall) the first time they check in. A second check-in in a
    different mode upgrades the row rather than inserting a duplicate."""

    __tablename__ = "hall_visit"
    __table_args__ = (UniqueConstraint("user_id", "hall_slug", name="uq_hall_visit"),)

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"), index=True)
    hall_slug: Mapped[str] = mapped_column(ForeignKey("hall.slug"), index=True)
    mode: Mapped[VisitMode] = mapped_column(Enum(VisitMode, native_enum=False))

    # Client clock. Fine for display and ordering, never trusted for rewards.
    occurred_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    idempotency_key: Mapped[str] = mapped_column(String(64))
