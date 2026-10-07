from copy import deepcopy

import yaml
from validate_content import CONTENT, Report, check_territory


def catalogue():
    return deepcopy(
        yaml.safe_load((CONTENT / "territory/hermitage.yaml").read_text(encoding="utf-8"))
    )


def test_valid_territory_catalogue():
    report = Report()
    check_territory(catalogue(), "territory", report)
    assert not report.errors


def test_translation_license_and_duplicate_room_fail():
    for mutate in (
        lambda doc: doc["locations"][0]["title"].pop("en"),
        lambda doc: doc["locations"][0]["picture"].pop("license_url"),
        lambda doc: doc["locations"][0].update(number=doc["locations"][1]["number"]),
        lambda doc: doc["locations"][0].update(x=99999),
    ):
        doc = catalogue()
        mutate(doc)
        report = Report()
        check_territory(doc, "territory", report)
        assert report.errors
