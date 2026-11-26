import uuid
from typing import Any
from uuid import UUID

from sqlalchemy import JSON, ForeignKey, String, UniqueConstraint, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from anfilada.db.base import Base, TimestampMixin


class OrganizedQuest(Base, TimestampMixin):
    __tablename__ = "organized_quest"
    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    owner_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"), index=True)
    revision: Mapped[int] = mapped_column(default=1)
    draft: Mapped[dict[str, Any]] = mapped_column(JSON)


class QuestRelease(Base, TimestampMixin):
    __tablename__ = "quest_release"
    __table_args__ = (UniqueConstraint("quest_id", "revision"),)
    code: Mapped[str] = mapped_column(String(32), primary_key=True)
    quest_id: Mapped[UUID] = mapped_column(ForeignKey("organized_quest.id"), index=True)
    revision: Mapped[int]
    snapshot: Mapped[dict[str, Any]] = mapped_column(JSON)


class QuestEnrollment(Base, TimestampMixin):
    __tablename__ = "quest_enrollment"
    code: Mapped[str] = mapped_column(ForeignKey("quest_release.code"), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(ForeignKey("user.id"), primary_key=True)
    completed: Mapped[list[str]] = mapped_column(JSON, default=list)
