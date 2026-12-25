import enum
import uuid
from datetime import datetime
from typing import Any
from uuid import UUID

from sqlalchemy import (
    JSON,
    DateTime,
    Enum,
    ForeignKey,
    Integer,
    String,
    UniqueConstraint,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from anfilada.db.base import Base, TimestampMixin, utcnow


class BattleMode(enum.StrEnum):
    ASYNC = "async"  # each player answers whenever they like
    LIVE = "live"  # both play the same timed round at once over a WebSocket


class BattleStatus(enum.StrEnum):
    WAITING = "waiting"
    ACTIVE = "active"
    FINISHED = "finished"
    CANCELLED = "cancelled"  # by its creator, before anyone joined


class RoundKind(enum.StrEnum):
    YEAR = "year"
    CHOICE = "choice"


class Battle(Base, TimestampMixin):
    __tablename__ = "battle"

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    # Short enough for a kid to read out to a friend.
    code: Mapped[str] = mapped_column(String(6), unique=True, index=True)
    course_slug: Mapped[str] = mapped_column(ForeignKey("course.slug"), index=True)
    mode: Mapped[BattleMode] = mapped_column(Enum(BattleMode, native_enum=False))
    status: Mapped[BattleStatus] = mapped_column(Enum(BattleStatus, native_enum=False))
    created_by: Mapped[UUID] = mapped_column(ForeignKey("user.id"))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utcnow, onupdate=utcnow
    )
    finished_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)
    rematch_by: Mapped[UUID | None] = mapped_column(Uuid, default=None)
    rematch_code: Mapped[str | None] = mapped_column(String(6), default=None)

    players: Mapped[list["BattlePlayer"]] = relationship(
        order_by="BattlePlayer.joined_at", cascade="all, delete-orphan"
    )
    rounds: Mapped[list["BattleRound"]] = relationship(
        order_by="BattleRound.index", cascade="all, delete-orphan"
    )
    answers: Mapped[list["BattleAnswer"]] = relationship(cascade="all, delete-orphan")


class BattlePlayer(Base):
    __tablename__ = "battle_player"

    battle_id: Mapped[UUID] = mapped_column(ForeignKey("battle.id"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"), primary_key=True, index=True)
    joined_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    # Sum of points over resolved rounds only, so it never hints at an unrevealed answer.
    score: Mapped[int] = mapped_column(Integer, default=0)
    finished: Mapped[bool] = mapped_column(default=False)


class BattleRound(Base):
    __tablename__ = "battle_round"

    battle_id: Mapped[UUID] = mapped_column(ForeignKey("battle.id"), primary_key=True)
    index: Mapped[int] = mapped_column(Integer, primary_key=True)
    kind: Mapped[RoundKind] = mapped_column(Enum(RoundKind, native_enum=False))
    # What the client may see: prompt, options or year range, picture. Never the answer.
    question: Mapped[dict[str, Any]] = mapped_column(JSON)
    answer: Mapped[int] = mapped_column(Integer)
    # Live mode only: when the round was sent to the players. Drives the speed bonus.
    started_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)
    resolved_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), default=None)


class BattleAnswer(Base):
    __tablename__ = "battle_answer"
    __table_args__ = (
        UniqueConstraint("battle_id", "round_index", "user_id", name="uq_battle_answer"),
    )

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    battle_id: Mapped[UUID] = mapped_column(ForeignKey("battle.id"), index=True)
    round_index: Mapped[int] = mapped_column(Integer)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"))
    value: Mapped[int] = mapped_column(Integer)
    points: Mapped[int] = mapped_column(Integer)
    answered_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    # Null for live answers, which arrive over the socket and are not retried.
    idempotency_key: Mapped[str | None] = mapped_column(String(64), default=None)
