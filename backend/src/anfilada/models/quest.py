import enum
from typing import Any

from sqlalchemy import JSON, Enum, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column

from anfilada.db.base import Base


class QuestMode(enum.StrEnum):
    HALL = "hall"  # only makes sense standing in the room
    ANYWHERE = "anywhere"  # playable online and usable as a battle round


class Quest(Base):
    """A find-it-in-the-room task seeded from content/courses/**/quests.yaml."""

    __tablename__ = "quest"

    id: Mapped[str] = mapped_column(String(128), primary_key=True)
    course_slug: Mapped[str] = mapped_column(ForeignKey("course.slug"), index=True)
    hall_slug: Mapped[str] = mapped_column(ForeignKey("hall.slug"), index=True)
    mode: Mapped[QuestMode] = mapped_column(Enum(QuestMode, native_enum=False))
    prompt_ru: Mapped[str] = mapped_column(String(500))
    prompt_en: Mapped[str] = mapped_column(String(500))
    # [{"ru": ..., "en": ...}, ...], 2 to 4 entries.
    options: Mapped[list[dict[str, Any]]] = mapped_column(JSON)
    answer_index: Mapped[int] = mapped_column(Integer)
    story_ru: Mapped[str] = mapped_column(String(2000))
    story_en: Mapped[str] = mapped_column(String(2000))
    picture_file: Mapped[str | None] = mapped_column(String(200), default=None)
