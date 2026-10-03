"""Load content/courses/**/*.yaml into the database.

Run with `uv run python -m anfilada.seed`. Every row is upserted by its slug or id, so
running it again after editing the YAML updates the database in place. Rows that were
removed from the YAML are left alone: user progress may still reference them.
"""

from dataclasses import dataclass
from pathlib import Path
from typing import Any

import yaml
from sqlalchemy.orm import Session

from anfilada.models.content import CheckinQuestion, Course, GuessYearExercise, Hall
from anfilada.models.quest import Quest, QuestMode


@dataclass
class SeedSummary:
    courses: int = 0
    halls: int = 0
    exercises: int = 0
    quests: int = 0


def _load(path: Path) -> dict[str, Any]:
    with path.open(encoding="utf-8") as f:
        data: dict[str, Any] = yaml.safe_load(f)
    return data


def _picture_file(item: dict[str, Any]) -> str | None:
    picture = item.get("picture")
    if not picture:
        return None
    file: str = picture["file"]
    return file


def _seed_course(session: Session, data: dict[str, Any], summary: SeedSummary) -> None:
    course = session.get(Course, data["slug"]) or Course(slug=data["slug"])
    course.place = data["place"]
    course.title_ru = data["title"]["ru"]
    course.title_en = data["title"]["en"]
    course.summary_ru = data["summary"]["ru"]
    course.summary_en = data["summary"]["en"]
    course.estimated_minutes = data["estimated_minutes"]
    session.add(course)
    summary.courses += 1

    for position, item in enumerate(data["halls"], start=1):
        hall = session.get(Hall, item["slug"]) or Hall(slug=item["slug"])
        session.add(hall)
        hall.course = course
        hall.position = position
        hall.number = item["number"]
        hall.title_ru = item["title"]["ru"]
        hall.title_en = item["title"]["en"]
        hall.blurb_ru = item["blurb"]["ru"]
        hall.blurb_en = item["blurb"]["en"]
        hall.panorama_url = item.get("panorama_url")
        hall.source_url = item["source_url"]
        hall.checkin_questions = [
            CheckinQuestion(
                prompt_ru=q["prompt"]["ru"], prompt_en=q["prompt"]["en"], answer=q["answer"]
            )
            for q in item["checkin_questions"]
        ]
        summary.halls += 1


def _seed_exercises(session: Session, data: dict[str, Any], summary: SeedSummary) -> None:
    for item in data["exercises"]:
        if item["type"] != "guess_year":
            continue
        exercise = session.get(GuessYearExercise, item["id"]) or GuessYearExercise(id=item["id"])
        exercise.course_slug = data["course_slug"]
        exercise.hall_slug = item["hall_slug"]
        exercise.prompt_ru = item["prompt"]["ru"]
        exercise.prompt_en = item["prompt"]["en"]
        exercise.range_start = item["range_start"]
        exercise.range_end = item["range_end"]
        exercise.answer_year = item["answer_year"]
        exercise.picture_file = _picture_file(item)
        session.add(exercise)
        summary.exercises += 1


def _seed_quests(session: Session, data: dict[str, Any], summary: SeedSummary) -> None:
    for item in data["quests"]:
        quest = session.get(Quest, item["id"]) or Quest(id=item["id"])
        quest.course_slug = data["course_slug"]
        quest.hall_slug = item["hall_slug"]
        quest.mode = QuestMode(item["mode"])
        quest.prompt_ru = item["prompt"]["ru"]
        quest.prompt_en = item["prompt"]["en"]
        quest.options = [{"ru": o["ru"], "en": o["en"]} for o in item["options"]]
        quest.answer_index = item["answer_index"]
        quest.story_ru = item["story"]["ru"]
        quest.story_en = item["story"]["en"]
        quest.picture_file = _picture_file(item)
        session.add(quest)
        summary.quests += 1


def seed_content(session: Session, content_root: Path) -> SeedSummary:
    summary = SeedSummary()
    course_files = sorted(content_root.glob("courses/**/course.yaml"))
    # Every course and hall first: exercises and quests reference halls by foreign key.
    for course_file in course_files:
        _seed_course(session, _load(course_file), summary)
    session.flush()
    for course_file in course_files:
        exercises_file = course_file.with_name("exercises.yaml")
        if exercises_file.exists():
            _seed_exercises(session, _load(exercises_file), summary)
        quests_file = course_file.with_name("quests.yaml")
        if quests_file.exists():
            _seed_quests(session, _load(quests_file), summary)
    session.flush()
    return summary


def main() -> None:
    from anfilada.core.config import get_settings
    from anfilada.db.session import SessionLocal

    content_root = Path(get_settings().content_root).resolve()
    with SessionLocal() as session:
        summary = seed_content(session, content_root)
        session.commit()
    print(
        f"Seeded from {content_root}: {summary.courses} courses, {summary.halls} halls, "
        f"{summary.exercises} guess_year exercises, {summary.quests} quests."
    )


if __name__ == "__main__":
    main()
