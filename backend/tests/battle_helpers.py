from sqlalchemy.orm import Session, object_session

from anfilada.models.content import Course, GuessYearExercise
from anfilada.models.quest import Quest, QuestMode
from anfilada.models.user import User
from anfilada.services.accounts import issue_session

HALL = "hermitage.hall.254"


def add_user(session: Session, name: str) -> User:
    u = User(email=f"{name.lower()}@test.io", display_name=name)
    session.add(u)
    session.flush()
    return u


def headers_for(user: User) -> dict[str, str]:
    session = object_session(user)
    assert session is not None
    return {"Authorization": f"Bearer {issue_session(session, user.id).access_token}"}


def add_battle_content(session: Session, course: Course) -> None:
    """Three year rounds and three choice rounds for the course, plus a hall-only quest
    that must never be drawn into a battle."""
    for n in range(3):
        session.add(
            GuessYearExercise(
                id=f"year-{n}",
                course_slug=course.slug,
                hall_slug=HALL,
                prompt_ru=f"Год {n}?",
                prompt_en=f"Year {n}?",
                range_start=1600,
                range_end=1700,
                answer_year=1640 + n,
                picture_file=f"year-{n}.jpg",
            )
        )
        session.add(
            Quest(
                id=f"anywhere-{n}",
                course_slug=course.slug,
                hall_slug=HALL,
                mode=QuestMode.ANYWHERE,
                prompt_ru=f"Вопрос {n}?",
                prompt_en=f"Question {n}?",
                options=[{"ru": "Левый", "en": "Left"}, {"ru": "Правый", "en": "Right"}],
                answer_index=1,
                story_ru="Сюжет",
                story_en="Story",
            )
        )
    session.add(
        Quest(
            id="hall-only",
            course_slug=course.slug,
            hall_slug=HALL,
            mode=QuestMode.HALL,
            prompt_ru="Только в зале",
            prompt_en="Only in the room",
            options=[{"ru": "Левый", "en": "Left"}, {"ru": "Правый", "en": "Right"}],
            answer_index=0,
            story_ru="Сюжет",
            story_en="Story",
        )
    )
    session.flush()
