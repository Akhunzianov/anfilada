from copy import deepcopy

import yaml
from validate_content import CONTENT, Report, check_studio


def fixture():
    doc = yaml.safe_load((CONTENT / "studio/atelier.yaml").read_text(encoding="utf-8"))
    quests = {}
    for path in CONTENT.glob("courses/**/quests.yaml"):
        quests.update(
            {q["id"]: q for q in yaml.safe_load(path.read_text(encoding="utf-8"))["quests"]}
        )
    return deepcopy(doc), quests


def test_valid_studio():
    doc, quests = fixture()
    report = Report()
    check_studio(doc, quests, "studio", report)
    assert not report.errors


def test_missing_translation_bad_reference_and_duplicate_ids():
    doc, quests = fixture()
    del doc["briefs"][0]["prompt"]["en"]
    report = Report()
    check_studio(doc, quests, "studio", report)
    assert report.errors
    doc, quests = fixture()
    doc["reference_quests"] = ["missing"]
    doc["presets"][0]["objects"][1]["id"] = doc["presets"][0]["objects"][0]["id"]
    report = Report()
    check_studio(doc, quests, "studio", report)
    assert len(report.errors) == 2


def test_palette_and_object_bounds_match_the_document_codec():
    for key, value in [("scale", 0.9), ("x", -0.1), ("color", 6), ("angle", 9)]:
        doc, quests = fixture()
        doc["presets"][0]["objects"][0][key] = value
        report = Report()
        check_studio(doc, quests, "studio", report)
        assert report.errors
    doc, quests = fixture()
    doc["palettes"][0]["id"] = "unknown"
    report = Report()
    check_studio(doc, quests, "studio", report)
    assert report.errors
