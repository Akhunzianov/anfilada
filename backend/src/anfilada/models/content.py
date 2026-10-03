from sqlalchemy import ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from anfilada.db.base import Base

# Content rows are seeded from content/*.yaml, so primary keys are the stable
# human-readable slugs used in those files rather than generated UUIDs.


class Course(Base):
    __tablename__ = "course"

    slug: Mapped[str] = mapped_column(String(128), primary_key=True)
    place: Mapped[str] = mapped_column(String(64), index=True)  # "hermitage"
    title_ru: Mapped[str] = mapped_column(String(200))
    title_en: Mapped[str] = mapped_column(String(200))
    summary_ru: Mapped[str] = mapped_column(String(1000))
    summary_en: Mapped[str] = mapped_column(String(1000))
    estimated_minutes: Mapped[int] = mapped_column(Integer)

    halls: Mapped[list["Hall"]] = relationship(
        back_populates="course", order_by="Hall.position", cascade="all, delete-orphan"
    )


class Hall(Base):
    __tablename__ = "hall"

    slug: Mapped[str] = mapped_column(String(128), primary_key=True)
    course_slug: Mapped[str] = mapped_column(ForeignKey("course.slug"), index=True)
    position: Mapped[int] = mapped_column(Integer)
    number: Mapped[str] = mapped_column(String(16))  # museum's own hall number
    title_ru: Mapped[str] = mapped_column(String(200))
    title_en: Mapped[str] = mapped_column(String(200))
    blurb_ru: Mapped[str] = mapped_column(String(2000))
    blurb_en: Mapped[str] = mapped_column(String(2000))
    panorama_url: Mapped[str | None] = mapped_column(String(500), default=None)
    source_url: Mapped[str] = mapped_column(String(500), default="")

    course: Mapped[Course] = relationship(back_populates="halls")
    checkin_questions: Mapped[list["CheckinQuestion"]] = relationship(
        back_populates="hall", cascade="all, delete-orphan"
    )


class CheckinQuestion(Base):
    """Proof-of-presence question. Several per hall so a repeat visitor gets a different
    one and a single stale question cannot block progression. See ADR 0004."""

    __tablename__ = "checkin_question"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    hall_slug: Mapped[str] = mapped_column(ForeignKey("hall.slug"), index=True)
    prompt_ru: Mapped[str] = mapped_column(String(500))
    prompt_en: Mapped[str] = mapped_column(String(500))
    answer: Mapped[str] = mapped_column(String(64))

    hall: Mapped[Hall] = relationship(back_populates="checkin_questions")


class GuessYearExercise(Base):
    """The guess_year exercises from content/courses/**/exercises.yaml. Only this type is
    stored for now because battles draw their year rounds from it."""

    __tablename__ = "guess_year_exercise"

    id: Mapped[str] = mapped_column(String(128), primary_key=True)
    course_slug: Mapped[str] = mapped_column(ForeignKey("course.slug"), index=True)
    hall_slug: Mapped[str] = mapped_column(ForeignKey("hall.slug"), index=True)
    prompt_ru: Mapped[str] = mapped_column(String(500))
    prompt_en: Mapped[str] = mapped_column(String(500))
    range_start: Mapped[int] = mapped_column(Integer)
    range_end: Mapped[int] = mapped_column(Integer)
    answer_year: Mapped[int] = mapped_column(Integer)
    picture_file: Mapped[str | None] = mapped_column(String(200), default=None)
