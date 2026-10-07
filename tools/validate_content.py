#!/usr/bin/env python3
"""Validate every content file against its JSON Schema.

Checks, in order of how much damage they prevent:

1. Schema conformance, including that every user-visible string has both `ru` and `en`.
2. Placeholder translations. A string that is identical in both locales, or that contains
   TODO/FIXME/PLACEHOLDER, is almost never a real translation — and shipping one is worse
   than failing the build, because nobody notices until a demo.
3. Slug uniqueness across all courses, since user progress references slugs.
4. Internal references (exercise -> hall, course hall -> map box) resolve.
5. Map boxes stay on the map and do not mostly cover each other; a plan image exists.
6. Unverified content, reported as a warning, or an error under --strict.

Exit codes: 0 ok, 1 errors found.

Usage:
    python tools/validate_content.py [--strict]

--strict additionally fails on unverified content and is what a release build should run.
CI runs the default mode on every push and --strict on release tags.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

try:
    import yaml
    from jsonschema import Draft202012Validator
except ImportError:
    sys.exit(
        "Missing dependencies. Run this through the backend environment:\n"
        "  cd backend && uv run python ../tools/validate_content.py"
    )

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
SCHEMAS = CONTENT / "schema"

PLACEHOLDER_MARKERS = ("todo", "fixme", "placeholder", "tbd", "xxx", "lorem ipsum")


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []

    def error(self, where: str, message: str) -> None:
        self.errors.append(f"{where}: {message}")

    def warn(self, where: str, message: str) -> None:
        self.warnings.append(f"{where}: {message}")


def load_schema(name: str) -> Draft202012Validator:
    with (SCHEMAS / name).open(encoding="utf-8") as fh:
        return Draft202012Validator(json.load(fh))


def rel(path: Path) -> str:
    return str(path.relative_to(ROOT))


def walk_localised(node: Any, trail: str = "") -> list[tuple[str, dict[str, str]]]:
    """Find every {'ru': ..., 'en': ...} object, with a path for error messages."""
    found: list[tuple[str, dict[str, str]]] = []
    if isinstance(node, dict):
        if set(node) == {"ru", "en"} and all(isinstance(v, str) for v in node.values()):
            found.append((trail or "<root>", node))
        else:
            for key, value in node.items():
                found.extend(walk_localised(value, f"{trail}.{key}" if trail else str(key)))
    elif isinstance(node, list):
        for i, item in enumerate(node):
            found.extend(walk_localised(item, f"{trail}[{i}]"))
    return found


def check_translations(doc: Any, where: str, report: Report) -> None:
    for path, pair in walk_localised(doc):
        ru, en = pair["ru"].strip(), pair["en"].strip()
        for locale, text in (("ru", ru), ("en", en)):
            lowered = text.lower()
            if any(marker in lowered for marker in PLACEHOLDER_MARKERS):
                report.warn(where, f"{path}.{locale} looks like a placeholder: {text[:60]!r}")
        if ru and ru == en and not ru.isdigit():
            report.warn(
                where, f"{path} is identical in both locales — is one of them untranslated?"
            )


def pictures_in(doc: Any) -> list[dict[str, Any]]:
    """Every picture object in a course or exercise file, wherever it sits."""
    found: list[dict[str, Any]] = []
    if isinstance(doc, dict):
        for key, value in doc.items():
            if key in {"cover", "picture"} and isinstance(value, dict):
                found.append(value)
            elif key == "pictures" and isinstance(value, list):
                found.extend(v for v in value if isinstance(v, dict))
            else:
                found.extend(pictures_in(value))
    elif isinstance(doc, list):
        for item in doc:
            found.extend(pictures_in(item))
    return found


def check_pictures(doc: Any, path: Path, report: Report) -> None:
    for picture in pictures_in(doc):
        if not (path.parent / "pictures" / picture["file"]).exists():
            report.error(rel(path), f"picture {picture['file']} not found in pictures/")


def validate_courses(report: Report) -> tuple[set[str], set[str], set[str]]:
    schema = load_schema("course.schema.json")
    course_slugs: set[str] = set()
    hall_slugs: set[str] = set()
    hall_numbers: set[str] = set()

    files = sorted(CONTENT.glob("courses/**/course.yaml"))
    if not files:
        report.error("content/courses", "no course.yaml files found")
        return course_slugs, hall_slugs, hall_numbers

    for path in files:
        where = rel(path)
        try:
            doc = yaml.safe_load(path.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            report.error(where, f"invalid YAML: {exc}")
            continue

        errors = sorted(schema.iter_errors(doc), key=lambda e: list(e.path))
        for err in errors:
            location = ".".join(str(p) for p in err.path) or "<root>"
            report.error(where, f"{location}: {err.message}")
        if errors:
            continue

        if doc["slug"] in course_slugs:
            report.error(where, f"duplicate course slug: {doc['slug']}")
        course_slugs.add(doc["slug"])

        for hall in doc["halls"]:
            if hall["slug"] in hall_slugs:
                report.error(where, f"duplicate hall slug: {hall['slug']}")
            hall_slugs.add(hall["slug"])
            hall_numbers.add(hall["number"])

            if not hall.get("verified", False):
                report.warn(where, f"hall {hall['slug']} is not verified")
            if len(hall["checkin_questions"]) < 3:
                report.warn(
                    where,
                    f"hall {hall['slug']} has {len(hall['checkin_questions'])} check-in "
                    "question(s); 3+ is strongly preferred so one stale question cannot "
                    "block the hall",
                )
            answers = [q["answer"].strip().casefold() for q in hall["checkin_questions"]]
            if len(answers) != len(set(answers)):
                report.warn(where, f"hall {hall['slug']} has duplicate check-in answers")

        check_translations(doc, where, report)
        check_pictures(doc, path, report)

    return course_slugs, hall_slugs, hall_numbers


def validate_exercises(course_slugs: set[str], hall_slugs: set[str], report: Report) -> None:
    schema = load_schema("exercise.schema.json")
    seen_ids: set[str] = set()

    for path in sorted(CONTENT.glob("courses/**/exercises.yaml")):
        where = rel(path)
        try:
            doc = yaml.safe_load(path.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            report.error(where, f"invalid YAML: {exc}")
            continue

        errors = sorted(schema.iter_errors(doc), key=lambda e: list(e.path))
        for err in errors:
            location = ".".join(str(p) for p in err.path) or "<root>"
            report.error(where, f"{location}: {err.message}")
        if errors:
            continue

        if doc["course_slug"] not in course_slugs:
            report.error(where, f"unknown course_slug: {doc['course_slug']}")

        for ex in doc["exercises"]:
            if ex["id"] in seen_ids:
                report.error(where, f"duplicate exercise id: {ex['id']}")
            seen_ids.add(ex["id"])

            if ex["hall_slug"] not in hall_slugs:
                report.error(where, f"exercise {ex['id']} references unknown hall")
            if not ex.get("verified", False):
                report.warn(where, f"exercise {ex['id']} is not verified")

            if ex["type"] == "guess_year" and not (
                ex["range_start"] <= ex["answer_year"] <= ex["range_end"]
            ):
                report.error(where, f"exercise {ex['id']}: answer_year outside its range")
            if ex["type"] in {"find_detail", "attribution"} and ex["answer_index"] >= len(
                ex["options"]
            ):
                report.error(where, f"exercise {ex['id']}: answer_index out of bounds")
            if ex["type"] == "timeline_sort":
                years = [item["year"] for item in ex["items"]]
                if len(years) != len(set(years)):
                    report.error(
                        where,
                        f"exercise {ex['id']}: duplicate years make the ordering ambiguous",
                    )

        check_translations(doc, where, report)
        check_pictures(doc, path, report)


def validate_quests(course_slugs: set[str], hall_slugs: set[str], report: Report) -> None:
    schema = load_schema("quest.schema.json")
    seen_ids: set[str] = set()

    for path in sorted(CONTENT.glob("courses/**/quests.yaml")):
        where = rel(path)
        try:
            doc = yaml.safe_load(path.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            report.error(where, f"invalid YAML: {exc}")
            continue

        errors = sorted(schema.iter_errors(doc), key=lambda e: list(e.path))
        for err in errors:
            location = ".".join(str(p) for p in err.path) or "<root>"
            report.error(where, f"{location}: {err.message}")
        if errors:
            continue

        if doc["course_slug"] not in course_slugs:
            report.error(where, f"unknown course_slug: {doc['course_slug']}")
        for quest in doc["quests"]:
            if quest["id"] in seen_ids:
                report.error(where, f"duplicate quest id: {quest['id']}")
            seen_ids.add(quest["id"])
            if quest["hall_slug"] not in hall_slugs:
                report.error(where, f"quest {quest['id']} references unknown hall")
            if quest["answer_index"] >= len(quest["options"]):
                report.error(where, f"quest {quest['id']}: answer_index out of bounds")
            if quest["mode"] == "anywhere" and "picture" not in quest:
                report.error(where, f"quest {quest['id']}: an 'anywhere' quest needs a picture")
            if not quest["verified"]:
                report.warn(where, f"quest {quest['id']} is not verified")

        check_translations(doc, where, report)
        check_pictures(doc, path, report)


def validate_maps(course_hall_numbers: set[str], report: Report) -> None:
    schema = load_schema("map.schema.json")
    for path in sorted(CONTENT.glob("places/*/map.yaml")):
        where = rel(path)
        try:
            doc = yaml.safe_load(path.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            report.error(where, f"invalid YAML: {exc}")
            continue

        errors = sorted(schema.iter_errors(doc), key=lambda e: list(e.path))
        for err in errors:
            location = ".".join(str(p) for p in err.path) or "<root>"
            report.error(where, f"{location}: {err.message}")
        if errors:
            continue

        if not doc["verified"]:
            report.warn(where, "map layout is not verified")

        numbers: set[str] = set()
        boxes: list[tuple[str, int, int, int, int]] = []
        for box in doc["halls"]:
            number = box["number"]
            if number in numbers:
                report.error(where, f"hall {number} appears twice")
            numbers.add(number)
            x, y, w, h = box["x"], box["y"], box["w"], box["h"]
            if x + w > doc["width"] or y + h > doc["height"]:
                report.error(
                    where, f"hall {number} extends outside the {doc['width']}x{doc['height']} map"
                )
            boxes.append((number, x, y, w, h))

        # Tap targets traced from a plan may touch or overlap slightly; only flag boxes
        # that mostly cover each other, which would make one of them hard to tap.
        for i, (a, ax, ay, aw, ah) in enumerate(boxes):
            for b, bx, by, bw, bh in boxes[i + 1 :]:
                overlap_w = min(ax + aw, bx + bw) - max(ax, bx)
                overlap_h = min(ay + ah, by + bh) - max(ay, by)
                overlaps = overlap_w > 0 and overlap_h > 0
                if overlaps and overlap_w * overlap_h > 0.5 * min(aw * ah, bw * bh):
                    report.warn(where, f"halls {a} and {b} mostly overlap")

        if "image" in doc and not (path.parent / doc["image"]["file"]).exists():
            report.error(where, f"plan image {doc['image']['file']} not found next to map.yaml")

        for number in sorted(course_hall_numbers - numbers):
            report.warn(where, f"course hall {number} has no box on the map")

        check_translations(doc, where, report)


def check_mission(doc: dict[str, Any], quests: dict[str, Any], where: str, report: Report) -> None:
    errors = list(load_schema("mission.schema.json").iter_errors(doc))
    for error in errors:
        report.error(where, error.message)
    if errors:
        return
    check_translations(doc, where, report)
    for step in doc["steps"]:
        quest = quests.get(step["quest_id"])
        if not quest or not quest.get("picture"):
            report.error(where, f"quest {step['quest_id']} must reference a bundled picture")
        elif step["source_url"] != quest["source_url"]:
            report.error(where, f"source does not match quest {step['quest_id']}")
        if "target" in step:
            left, top, right, bottom = step["target"]
            if left >= right or top >= bottom:
                report.error(where, "target must have positive width and height")
        for fragment in step.get("fragments", []):
            left, top, right, bottom = fragment
            if left >= right or top >= bottom:
                report.error(where, "fragment must have positive width and height")
    if len({step["symbol"] for step in doc["steps"]}) != 3:
        report.error(where, "each clue must have a different symbol")


def validate_missions(report: Report) -> None:
    quests = {}
    for path in CONTENT.glob("courses/**/quests.yaml"):
        doc = yaml.safe_load(path.read_text(encoding="utf-8"))
        quests.update({quest["id"]: quest for quest in doc["quests"]})
    ids = set()
    for path in sorted(CONTENT.glob("missions/*.yaml")):
        try:
            doc = yaml.safe_load(path.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            report.error(rel(path), f"invalid YAML: {exc}")
            continue
        check_mission(doc, quests, rel(path), report)
        if not isinstance(doc, dict):
            continue
        if doc.get("id") in ids:
            report.error(rel(path), "duplicate mission id")
        ids.add(doc.get("id"))


def check_studio(doc: dict[str, Any], quests: dict[str, Any], where: str, report: Report) -> None:
    errors = list(load_schema("studio.schema.json").iter_errors(doc))
    for error in errors:
        report.error(where, error.message)
    if errors:
        return
    check_translations(doc, where, report)
    for group in ("palettes", "briefs", "presets"):
        ids = [entry["id"] for entry in doc[group]]
        if len(ids) != len(set(ids)):
            report.error(where, f"duplicate {group} ids")
    for preset in doc["presets"]:
        ids = [entry["id"] for entry in preset["objects"]]
        if len(ids) != len(set(ids)):
            report.error(where, f"duplicate object ids in {preset['id']}")
    for identifier in doc["reference_quests"]:
        if not quests.get(identifier, {}).get("picture"):
            report.error(where, f"reference {identifier} must have a bundled picture")


def validate_studio(report: Report) -> None:
    quests = {}
    for path in CONTENT.glob("courses/**/quests.yaml"):
        quests.update(
            {q["id"]: q for q in yaml.safe_load(path.read_text(encoding="utf-8"))["quests"]}
        )
    path = CONTENT / "studio/atelier.yaml"
    check_studio(yaml.safe_load(path.read_text(encoding="utf-8")), quests, rel(path), report)


def check_territory(doc: dict[str, Any], where: str, report: Report) -> None:
    errors = list(load_schema("territory.schema.json").iter_errors(doc))
    for error in errors:
        report.error(where, error.message)
    if errors:
        return
    check_translations(doc, where, report)
    plan = yaml.safe_load((CONTENT / "places/hermitage/map.yaml").read_text(encoding="utf-8"))
    boxes = {hall["number"]: hall for hall in plan["halls"]}
    numbers = [room["number"] for room in doc["locations"]]
    if len(numbers) != len(set(numbers)):
        report.error(where, "duplicate territory room")
    files = [room["picture"]["file"] for room in doc["locations"]]
    if len(files) != len(set(files)):
        report.error(where, "each room needs a distinct photo")
    courses = [
        yaml.safe_load(path.read_text(encoding="utf-8"))["slug"]
        for path in CONTENT.glob("courses/**/course.yaml")
    ]
    if doc["course_slug"] not in courses:
        report.error(where, "unknown territory course")
    for room in doc["locations"]:
        box = boxes.get(room["number"])
        if box is None or any(room[key] != box[key] for key in ("x", "y", "w", "h")):
            report.error(where, f"room {room['number']} does not match the floor plan")
        picture = room["picture"]
        if picture["license"][-3:] not in picture["license_url"]:
            report.error(where, "photo licence and licence URL disagree")
        if not room["verified"]:
            report.warn(where, f"room {room['number']} awaits human verification")


def validate_territory(report: Report) -> None:
    path = CONTENT / "territory/hermitage.yaml"
    document = yaml.safe_load(path.read_text(encoding="utf-8"))
    check_territory(document, rel(path), report)
    check_pictures(document, path, report)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--strict",
        action="store_true",
        help="treat warnings (including unverified content) as errors; use for releases",
    )
    args = parser.parse_args()

    report = Report()
    course_slugs, hall_slugs, hall_numbers = validate_courses(report)
    validate_exercises(course_slugs, hall_slugs, report)
    validate_quests(course_slugs, hall_slugs, report)
    validate_maps(hall_numbers, report)
    validate_missions(report)
    validate_studio(report)
    validate_territory(report)

    for warning in report.warnings:
        print(f"warning: {warning}")
    for error in report.errors:
        print(f"error:   {error}")

    print(
        f"\n{len(course_slugs)} course(s), {len(hall_slugs)} hall(s), "
        f"{len(report.errors)} error(s), {len(report.warnings)} warning(s)"
    )

    if report.errors:
        return 1
    if args.strict and report.warnings:
        print("failing because --strict was given and there are warnings")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
