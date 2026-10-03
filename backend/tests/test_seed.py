from pathlib import Path

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from anfilada.models.content import CheckinQuestion, Course, GuessYearExercise, Hall
from anfilada.models.quest import Quest, QuestMode
from anfilada.seed import seed_content

COURSE_YAML = """
slug: test.course
place: hermitage
estimated_minutes: 30
title: {ru: "Маршрут", en: "Course"}
summary: {ru: "Кратко", en: "Summary"}
intro:
  - heading: {ru: "Заголовок", en: "Heading"}
    body: {ru: "Текст", en: "Body"}
halls:
  - slug: test.hall.a
    number: "101"
    verified: false
    source_url: "https://example.org/a"
    panorama_url: "https://example.org/pano-a"
    title: {ru: "Зал Альфа", en: "Hall A"}
    blurb: {ru: "Про зал Альфа", en: "About hall A"}
    checkin_questions:
      - prompt: {ru: "Сколько окон?", en: "How many windows?"}
        answer: "3"
      - prompt: {ru: "Сколько дверей?", en: "How many doors?"}
        answer: "2"
  - slug: test.hall.b
    number: "102"
    verified: false
    source_url: "https://example.org/b"
    title: {ru: "Зал Б", en: "Hall B"}
    blurb: {ru: "Про зал Б", en: "About hall B"}
    checkin_questions:
      - prompt: {ru: "Сколько люстр?", en: "How many chandeliers?"}
        answer: "1"
"""

EXERCISES_YAML = """
course_slug: test.course
exercises:
  - id: year-one
    type: guess_year
    hall_slug: test.hall.a
    prompt: {ru: "Когда?", en: "When?"}
    answer_year: 1650
    range_start: 1600
    range_end: 1700
    source_url: "https://example.org/y"
    verified: false
  - id: attribution-one
    type: attribution
    hall_slug: test.hall.a
    prompt: {ru: "Кто?", en: "Who?"}
    image: "https://example.org/img.jpg"
    options: [{ru: "Один", en: "One"}, {ru: "Два", en: "Two"}]
    answer_index: 0
    source_url: "https://example.org/x"
    verified: false
"""

QUESTS_YAML = """
course_slug: test.course
quests:
  - id: find-the-crab
    hall_slug: test.hall.b
    mode: anywhere
    prompt: {ru: "Найди краба", en: "Find the crab"}
    options: [{ru: "Возле стола", en: "On the table"}, {ru: "Внизу", en: "On the floor"}]
    answer_index: 0
    story: {ru: "История", en: "Story"}
    story_source_url: "https://example.org/s"
    picture:
      file: crab.jpg
      caption: {ru: "Крабик", en: "Crab"}
      author: "Someone"
      license: "PD"
      source_url: "https://example.org/p"
    source_url: "https://example.org/q"
    verified: false
"""


def _write_content(root: Path, *, quests: bool = True) -> None:
    course_dir = root / "courses" / "test" / "course"
    course_dir.mkdir(parents=True)
    (course_dir / "course.yaml").write_text(COURSE_YAML, encoding="utf-8")
    (course_dir / "exercises.yaml").write_text(EXERCISES_YAML, encoding="utf-8")
    if quests:
        (course_dir / "quests.yaml").write_text(QUESTS_YAML, encoding="utf-8")


def _count(session: Session, model: type[object]) -> int:
    return session.scalar(select(func.count()).select_from(model)) or 0


def test_seed_loads_course_halls_questions_exercises_and_quests(
    session: Session, tmp_path: Path
) -> None:
    _write_content(tmp_path)
    seed_content(session, tmp_path)

    course = session.get(Course, "test.course")
    assert course is not None
    assert course.title_en == "Course"
    assert [h.slug for h in course.halls] == ["test.hall.a", "test.hall.b"]
    assert [h.position for h in course.halls] == [1, 2]
    assert course.halls[0].panorama_url == "https://example.org/pano-a"
    assert len(course.halls[0].checkin_questions) == 2

    exercise = session.get(GuessYearExercise, "year-one")
    assert exercise is not None
    assert (exercise.answer_year, exercise.range_start, exercise.range_end) == (1650, 1600, 1700)
    assert _count(session, GuessYearExercise) == 1

    quest = session.get(Quest, "find-the-crab")
    assert quest is not None
    assert quest.mode is QuestMode.ANYWHERE
    assert quest.options == [
        {"ru": "Возле стола", "en": "On the table"},
        {"ru": "Внизу", "en": "On the floor"},
    ]
    assert quest.picture_file == "crab.jpg"


def test_seeding_twice_is_idempotent_and_applies_edits(session: Session, tmp_path: Path) -> None:
    _write_content(tmp_path)
    seed_content(session, tmp_path)
    course_file = tmp_path / "courses" / "test" / "course" / "course.yaml"
    course_file.write_text(COURSE_YAML.replace('en: "Course"', 'en: "Renamed"'), encoding="utf-8")
    seed_content(session, tmp_path)

    assert _count(session, Course) == 1
    assert _count(session, Hall) == 2
    assert _count(session, CheckinQuestion) == 3
    assert _count(session, GuessYearExercise) == 1
    assert _count(session, Quest) == 1
    course = session.get(Course, "test.course")
    assert course is not None
    assert course.title_en == "Renamed"


def test_missing_quests_file_is_skipped(session: Session, tmp_path: Path) -> None:
    _write_content(tmp_path, quests=False)
    seed_content(session, tmp_path)
    assert _count(session, Course) == 1
    assert _count(session, Quest) == 0
