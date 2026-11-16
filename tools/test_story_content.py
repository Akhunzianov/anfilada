import json
from copy import deepcopy

from validate_content import CONTENT, Report, check_stories


def documents():
    return json.loads((CONTENT / "stories/adventures.json").read_text(encoding="utf-8"))


def test_current_stories_have_bilingual_text_and_resolvable_task_references():
    report = Report()
    check_stories(documents(), "stories", report)
    assert not report.errors


def test_missing_translation_and_broken_task_reference_are_rejected():
    stories = deepcopy(documents())
    del stories[0]["title"]["en"]
    stories[1]["steps"][2]["mission_id"] = "does-not-exist"
    report = Report()
    check_stories(stories, "stories", report)
    assert len(report.errors) == 2


def test_home_cannot_silently_require_a_physical_hall_quest():
    stories = deepcopy(documents())
    task = next(step for step in stories[1]["steps"] if step["kind"] == "quest")
    task["quest_id"] = "crab-for-breakfast"
    report = Report()
    check_stories(stories, "stories", report)
    assert any("without a museum visit" in error for error in report.errors)


def test_interactive_puzzles_reject_bad_indices_and_unscrambled_tiles():
    stories = deepcopy(documents())
    task = next(step for step in stories[0]["steps"] if step["kind"] == "mosaic")
    task["interaction"]["initial"] = [0, 1, 2, 3]
    task["interaction"]["solution"] = [0, 1, 2, 99]
    report = Report()
    check_stories(stories, "stories", report)
    assert any("interactive" in error for error in report.errors)


def test_malformed_interaction_is_reported_instead_of_crashing():
    stories = deepcopy(documents())
    tasks = [
        step
        for step in stories[0]["steps"]
        if step["kind"] in {"mosaic", "order", "pattern"}
    ]
    tasks[0]["interaction"] = None
    tasks[1]["interaction"]["initial"] = ["not-an-index"]
    tasks[2]["interaction"]["labels"] = None
    report = Report()
    check_stories(stories, "stories", report)
    assert len(report.errors) == 3


def test_story_migration_metadata_is_validated():
    stories = deepcopy(documents())
    stories[0]["previous_ending_step"] = "not-an-index"
    report = Report()
    check_stories(stories, "stories", report)
    assert any("migration" in error for error in report.errors)
