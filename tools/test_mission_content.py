from copy import deepcopy

import yaml
from validate_content import CONTENT, Report, check_mission


def fixture(name="vasily-seal"):
    doc = yaml.safe_load((CONTENT / f"missions/{name}.yaml").read_text(encoding="utf-8"))
    quests = {}
    for path in CONTENT.glob("courses/**/quests.yaml"):
        quests.update(
            {q["id"]: q for q in yaml.safe_load(path.read_text(encoding="utf-8"))["quests"]}
        )
    return deepcopy(doc), quests


def test_valid_mission():
    doc, quests = fixture()
    report = Report()
    check_mission(doc, quests, "fixture", report)
    assert not report.errors


def test_missing_translation_and_duplicate_combination():
    doc, quests = fixture()
    del doc["intro"]["en"]
    doc["lock_order"] = [0, 0, 2]
    report = Report()
    check_mission(doc, quests, "fixture", report)
    assert len(report.errors) == 2


def test_broken_reference_and_inverted_hotspot():
    doc, quests = fixture()
    doc["steps"][0]["quest_id"] = "missing"
    doc["steps"][0]["target"] = [0.9, 0.9, 0.1, 0.1]
    report = Report()
    check_mission(doc, quests, "fixture", report)
    assert len(report.errors) == 2


def test_valid_memory_mission():
    doc, quests = fixture("vasily-memory")
    report = Report()
    check_mission(doc, quests, "fixture", report)
    assert not report.errors
    assert [len(step["fragments"]) for step in doc["steps"]] == [3, 4, 6]


def test_memory_requires_distinct_positive_fragments():
    doc, quests = fixture("vasily-memory")
    step = doc["steps"][0]
    for fragments in [None, [[0, 0, 1, 1]] * 3, [[0.8, 0.8, 0.1, 0.1]] * 3]:
        if fragments is None:
            del step["fragments"]
        else:
            step["fragments"] = fragments
        report = Report()
        check_mission(doc, quests, "fixture", report)
        assert report.errors
    step["fragments"] = [[0.8, 0, 0.1, 0.3], [0, 0.3, 1, 0.6], [0, 0.6, 1, 1]]
    report = Report()
    check_mission(doc, quests, "fixture", report)
    assert len(report.errors) == 1
