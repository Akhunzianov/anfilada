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
import re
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
                found.extend(
                    walk_localised(value, f"{trail}.{key}" if trail else str(key))
                )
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
                report.warn(
                    where, f"{path}.{locale} looks like a placeholder: {text[:60]!r}"
                )
        if ru and ru == en and not ru.isdigit():
            report.warn(
                where,
                f"{path} is identical in both locales — is one of them untranslated?",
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
            answers = [
                q["answer"].strip().casefold() for q in hall["checkin_questions"]
            ]
            if len(answers) != len(set(answers)):
                report.warn(
                    where, f"hall {hall['slug']} has duplicate check-in answers"
                )

        check_translations(doc, where, report)
        check_pictures(doc, path, report)

    return course_slugs, hall_slugs, hall_numbers


def validate_exercises(
    course_slugs: set[str], hall_slugs: set[str], report: Report
) -> None:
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
                report.error(
                    where, f"exercise {ex['id']}: answer_year outside its range"
                )
            if ex["type"] in {"find_detail", "attribution"} and ex[
                "answer_index"
            ] >= len(ex["options"]):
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


def validate_quests(
    course_slugs: set[str], hall_slugs: set[str], report: Report
) -> None:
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
                report.error(
                    where, f"quest {quest['id']}: an 'anywhere' quest needs a picture"
                )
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
                    where,
                    f"hall {number} extends outside the {doc['width']}x{doc['height']} map",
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
            report.error(
                where, f"plan image {doc['image']['file']} not found next to map.yaml"
            )

        for number in sorted(course_hall_numbers - numbers):
            report.warn(where, f"course hall {number} has no box on the map")

        check_translations(doc, where, report)


def check_mission(
    doc: dict[str, Any], quests: dict[str, Any], where: str, report: Report
) -> None:
    errors = list(load_schema("mission.schema.json").iter_errors(doc))
    for error in errors:
        report.error(where, error.message)
    if errors:
        return
    check_translations(doc, where, report)
    for step in doc["steps"]:
        quest = quests.get(step["quest_id"])
        if not quest or not quest.get("picture"):
            report.error(
                where, f"quest {step['quest_id']} must reference a bundled picture"
            )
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


def check_studio(
    doc: dict[str, Any], quests: dict[str, Any], where: str, report: Report
) -> None:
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
            {
                q["id"]: q
                for q in yaml.safe_load(path.read_text(encoding="utf-8"))["quests"]
            }
        )
    path = CONTENT / "studio/atelier.yaml"
    check_studio(
        yaml.safe_load(path.read_text(encoding="utf-8")), quests, rel(path), report
    )


def check_territory(doc: dict[str, Any], where: str, report: Report) -> None:
    errors = list(load_schema("territory.schema.json").iter_errors(doc))
    for error in errors:
        report.error(where, error.message)
    if errors:
        return
    check_translations(doc, where, report)
    plan = yaml.safe_load(
        (CONTENT / "places/hermitage/map.yaml").read_text(encoding="utf-8")
    )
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


def check_stories(documents: list[dict[str, Any]], where: str, report: Report) -> None:
    museum_ids = {doc.get("museum_id") for doc in documents}
    story_ids = [doc.get("id") for doc in documents]
    if None in story_ids or len(set(story_ids)) != len(story_ids):
        report.error(where, "story ids must be present and unique")
    for museum_id in museum_ids:
        locations = sorted(
            doc.get("location", "")
            for doc in documents
            if doc.get("museum_id") == museum_id
        )
        if locations != ["home", "museum"]:
            report.error(
                where, "each museum needs exactly one home and museum storyline"
            )
    courses = {
        doc["slug"]: doc
        for path in CONTENT.glob("courses/**/course.yaml")
        for doc in [yaml.safe_load(path.read_text(encoding="utf-8"))]
    }
    quests = {
        quest["id"]: quest
        for path in CONTENT.glob("courses/**/quests.yaml")
        for quest in yaml.safe_load(path.read_text(encoding="utf-8"))["quests"]
    }
    missions = {
        doc["id"]: doc
        for path in CONTENT.glob("missions/*.yaml")
        for doc in [yaml.safe_load(path.read_text(encoding="utf-8"))]
    }
    kinds = {
        "introduction",
        "ending",
        "quest",
        "panorama",
        "spot",
        "memory",
        "restore",
        "sketch",
        "mosaic",
        "order",
        "pattern",
        "lock",
    }
    for doc in documents:
        museum_id = doc.get("museum_id")
        if not isinstance(museum_id, str) or not museum_id.replace("-", "").isalnum():
            report.error(where, "museum id must be a simple slug")
            continue
        course = courses.get(doc.get("course_slug"))
        if course is None or course["place"] != doc.get("museum_id"):
            report.error(where, "story course must belong to its museum")
        if not isinstance(doc.get("version"), int) or doc["version"] < 1:
            report.error(where, "story version must be a positive integer")
        if (
            course is not None
            and doc.get("location") == "museum"
            and str(doc.get("starting_hall"))
            not in {str(h["number"]) for h in course["halls"]}
        ):
            report.error(where, "museum story needs a sourced starting hall")
        steps = doc.get("steps", [])
        if (
            len(steps) < 3
            or steps[0].get("kind") != "introduction"
            or steps[-1].get("kind") != "ending"
        ):
            report.error(where, "each story needs an introduction, tasks and an ending")
        previous_ending = doc.get("previous_ending_step")
        if previous_ending is not None and (
            type(previous_ending) is not int
            or not 1 <= previous_ending < len(steps) - 1
            or steps[previous_ending].get("kind") not in {"mosaic", "order", "pattern"}
        ):
            report.error(
                where, "story migration must point to the first appended puzzle"
            )
        identifiers = [step.get("id") for step in steps]
        if None in identifiers or len(set(identifiers)) != len(identifiers):
            report.error(where, "story step ids must be present and unique")
        for node, fields in [(doc, ("title", "museum_name"))] + [
            (step, ("title", "text", "action", "discovery")) for step in steps
        ]:
            for field in fields:
                value = node.get(field)
                if (
                    not isinstance(value, dict)
                    or set(value) != {"ru", "en"}
                    or any(not isinstance(v, str) for v in value.values())
                ):
                    report.error(where, f"{field} requires Russian and English text")
        for step in steps:
            kind = step.get("kind")
            if kind not in kinds:
                report.error(where, f"unknown story task: {kind}")
            if kind in {"mosaic", "order", "pattern"}:
                interaction = step.get("interaction", {})
                if not isinstance(interaction, dict):
                    report.error(where, "interactive task needs an interaction object")
                    continue
                labels = interaction.get("labels", [])
                if not isinstance(labels, list):
                    report.error(where, "interactive task labels must be a list")
                    continue
                solution = interaction.get("solution", [])
                initial = interaction.get("initial", [])
                valid_labels = (
                    isinstance(labels, list)
                    and len(labels) >= 2
                    and all(
                        isinstance(label, dict)
                        and set(label) == {"ru", "en"}
                        and all(
                            isinstance(v, str) and v.strip() for v in label.values()
                        )
                        for label in labels
                    )
                )
                valid_solution = (
                    isinstance(solution, list)
                    and bool(solution)
                    and all(
                        type(index) is int and 0 <= index < len(labels)
                        for index in solution
                    )
                )
                if not valid_labels or not valid_solution:
                    report.error(
                        where,
                        "interactive task needs bilingual labels and valid solution indices",
                    )
                valid_initial = isinstance(initial, list) and all(
                    type(index) is int for index in initial
                )
                if kind in {"mosaic", "order"} and (
                    not valid_solution
                    or not valid_initial
                    or sorted(solution) != list(range(len(labels)))
                    or sorted(initial) != list(range(len(labels)))
                    or initial == solution
                ):
                    report.error(
                        where, "interactive arrangement needs scrambled permutations"
                    )
                if kind == "mosaic" and (
                    len(labels) != 4
                    or interaction.get("picture_quest_id") not in quests
                    or not quests.get(interaction.get("picture_quest_id"), {}).get(
                        "picture"
                    )
                ):
                    report.error(
                        where, "mosaic needs four tiles and a sourced picture quest"
                    )
                if kind == "pattern" and (
                    not valid_solution
                    or not valid_initial
                    or initial
                    or not 3 <= len(solution) <= 8
                ):
                    report.error(
                        where, "pattern needs an empty start and a short sequence"
                    )
            if kind in {"quest", "panorama"} and step.get("quest_id") not in quests:
                report.error(where, f"unknown story quest: {step.get('quest_id')}")
            if (
                kind in {"quest", "panorama"}
                and step.get("quest_id") in quests
                and course is not None
                and quests[step["quest_id"]]["hall_slug"]
                not in {hall["slug"] for hall in course["halls"]}
            ):
                report.error(where, "story quest belongs to another museum or course")
            if kind == "panorama":
                path = CONTENT / "panoramas" / f"{doc.get('museum_id')}.json"
                panorama = (
                    yaml.safe_load(path.read_text(encoding="utf-8"))
                    if path.exists()
                    else {}
                )
                if str(doc.get("panorama_room")) not in {
                    str(room["number"]) for room in panorama.get("locations", [])
                }:
                    report.error(
                        where,
                        "story panorama room is missing from its museum collection",
                    )
                if not isinstance(step.get("fallback"), dict) or set(
                    step["fallback"]
                ) != {"ru", "en"}:
                    report.error(where, "panorama fallback needs both locales")
            if kind in {"spot", "memory", "restore"}:
                mission = missions.get(step.get("mission_id"))
                index = step.get("mission_step")
                if (
                    mission is None
                    or not isinstance(index, int)
                    or not 0 <= index < len(mission["steps"])
                    or mission["steps"][index]["kind"] != kind
                ):
                    report.error(
                        where, "story task does not match its mission reference"
                    )
            if (
                doc.get("location") == "home"
                and kind == "quest"
                and step.get("quest_id") in quests
                and quests[step["quest_id"]]["mode"] != "anywhere"
            ):
                report.error(
                    where,
                    "home picture quests must be answerable without a museum visit",
                )


def check_expeditions(document: dict[str, Any], where: str, report: Report) -> None:
    def bilingual(value: Any) -> bool:
        return (
            isinstance(value, dict)
            and set(value) == {"ru", "en"}
            and all(isinstance(text, str) for text in value.values())
        )

    for task in document.get("tasks", []):
        for entry in [task, *task.get("questions", [])]:
            if "coaching_steps" in entry:
                steps = entry["coaching_steps"]
                if (
                    not isinstance(steps, list)
                    or not 1 <= len(steps) <= 3
                    or not all(bilingual(step) for step in steps)
                ):
                    report.error(where, "coaching needs one to three bilingual reasoning steps")
    milestones = document.get("game", {}).get("active_day_milestones", [])
    thresholds = []
    for milestone in milestones:
        days = milestone.get("days")
        if type(days) is not int or not 1 <= days <= 3650:
            report.error(where, "active-day milestones need a bounded positive day count")
        else:
            thresholds.append(days)
        if any(
            type(milestone.get(key)) is not int or not 0 <= milestone[key] <= 1000
            for key in ["xp", "coins"]
        ):
            report.error(where, "active-day rewards must be bounded non-negative integers")
    if thresholds != sorted(set(thresholds)):
        report.error(where, "active-day milestone thresholds must be unique and increasing")
    if any(not bilingual(value) for value in document.get("daily_story", {}).values()):
        report.error(where, "daily story needs bilingual copy")
    bonus = document.get("bonus_story", {})
    if any(
        not bilingual(bonus.get(field))
        for field in ["title", "text", "ending_title", "ending_text"]
    ):
        report.error(where, "new-cases story needs bilingual copy")
    if any(
        task_id
        not in {
            task.get("id")
            for task in document.get("tasks", [])
            if task.get("mode") == "home"
        }
        for task_id in bonus.get("task_ids", [])
    ):
        report.error(where, "new-cases story references an unknown home task")
    for value in document.get("detour_story", {}).values():
        if not bilingual(value):
            report.error(where, "detour narration needs Russian and English")
    for task in document.get("tasks", []):
        for field in ("reaction", "wayfinding"):
            if field in task and not bilingual(task[field]):
                report.error(where, "guided task copy needs Russian and English")
        if "arrival" in task:
            arrival = task["arrival"]
            if not isinstance(arrival, dict) or any(
                not bilingual(arrival.get(field)) for field in ("landmark", "find")
            ):
                report.error(
                    where,
                    "arrival guidance needs bilingual landmark and find instructions",
                )
    facts = document.get("facts", [])
    fact_ids = [fact.get("id") for fact in facts]
    if len(fact_ids) != len(set(fact_ids)):
        report.error(where, "fact identifiers must be unique")
    for fact in facts:
        if any(
            not bilingual(fact.get(field)) or not all(fact[field].values())
            for field in ("title", "text", "source_title")
        ):
            report.error(where, "facts need bilingual text and source titles")
        if not str(fact.get("source_url", "")).startswith("https://"):
            report.error(where, "facts need an HTTPS source")
    if facts:
        for task in document.get("tasks", []):
            if task.get("fact_id") not in fact_ids:
                report.error(where, "each level needs a known contextual fact")
    codes = [
        task["challenge_code"]
        for task in document.get("tasks", [])
        if "challenge_code" in task
    ]
    if len(codes) != len(set(codes)) or any(
        not re.fullmatch(r"[a-f0-9]{10}", code) for code in codes
    ):
        report.error(where, "public challenges need unique opaque codes")
    shareable_kinds = {
        "inspect",
        "match",
        "evidence",
        "observation",
        "difference",
        "duel",
        "palette",
    }
    for task in document.get("tasks", []):
        shareable = (
            task.get("mode") == "home"
            and task.get("kind") in shareable_kinds
            and not task.get("requires")
        )
        if shareable != ("challenge_code" in task):
            report.error(
                where, "only independent home puzzles need public challenge codes"
            )
    for value in document.get("epilogue_story", {}).values():
        if not bilingual(value):
            report.error(where, "home epilogues need bilingual narration")
    rooms = document.get("rooms", {})
    tasks = document.get("tasks", [])
    ids = [task.get("id") for task in tasks]
    if None in ids or len(ids) != len(set(ids)):
        report.error(where, "expedition task ids must be unique")
    for room in rooms.values():
        if not bilingual(room.get("name")) or not str(
            room.get("source", "")
        ).startswith("https://"):
            report.error(where, "room needs a bilingual name and museum source")
    for route in document.get("routes", []):
        if not bilingual(route.get("title")) or not bilingual(route.get("hint")):
            report.error(where, "route needs bilingual title and hint")
        if any(room not in rooms for room in route.get("rooms", [])):
            report.error(where, "route references an unknown room")
    pictured = {
        quest["id"]
        for path in CONTENT.glob("courses/**/quests.yaml")
        for quest in yaml.safe_load(path.read_text(encoding="utf-8"))["quests"]
        if quest.get("picture")
    }
    for task in tasks:
        if task.get("verified") is not True:
            report.warn(
                where, f"expedition task {task.get('id')} awaits human verification"
            )
        if any(
            not bilingual(task.get(field)) for field in ["title", "brief", "discovery"]
        ) or any(not bilingual(action) for action in task.get("actions", [])):
            report.error(where, "task needs bilingual copy")
        if not str(task.get("source_url", "")).startswith("https://"):
            report.error(where, "task needs a source")
        if task.get("mode") == "museum":
            if task.get("room") not in rooms:
                report.error(where, "museum task references an unknown room")
            if task.get("kind") not in {
                "field",
                "evidence",
                "observation",
                "deduction",
            } or any(key in task for key in ["picture", "asset", "picture_quest_id"]):
                report.error(
                    where,
                    "museum tasks must use the real gallery, without artwork previews",
                )
            if task.get("actions") or not task.get("questions"):
                report.error(
                    where,
                    "museum tasks need answerable questions, not completion checklists",
                )
        if (
            task.get("kind")
            in {"duel", "evidence", "observation", "deduction", "difference"}
            or task.get("mode") == "museum"
        ):
            questions = task.get("questions", [])
            if task.get("kind") == "duel" and len(questions) != 3:
                report.error(where, "Vasily battles need three rounds")
            for question in questions:
                options = question.get("options", [])
                answer = question.get("answer")
                evidence_answers = question.get("answers", [])
                if "response_hints" in question:
                    hints = question["response_hints"]
                    correct_options = (
                        evidence_answers if task.get("kind") == "evidence" else [answer]
                    )
                    if not isinstance(hints, dict) or any(
                        not isinstance(key, str)
                        or not key.isdigit()
                        or int(key) >= len(options)
                        or int(key) in correct_options
                        or not bilingual(text)
                        for key, text in hints.items()
                    ):
                        report.error(
                            where,
                            "response hints must reference wrong options and include both languages",
                        )
                valid_answer = (
                    (
                        isinstance(evidence_answers, list)
                        and 1 < len(evidence_answers) < len(options)
                        and all(
                            type(value) is int and 0 <= value < len(options)
                            for value in evidence_answers
                        )
                        and len(evidence_answers) == len(set(evidence_answers))
                    )
                    if task.get("kind") == "evidence"
                    else type(answer) is int and 0 <= answer < len(options)
                )
                if task.get("mode") == "museum" and (
                    not bilingual(question.get("hint"))
                    or not bilingual(question.get("explanation"))
                    or not str(question.get("source_url", "")).startswith("https://")
                ):
                    report.error(
                        where,
                        "museum questions need sourced answers, bilingual hints and explanations",
                    )
                if (
                    not bilingual(question.get("prompt"))
                    or len(options) < 2
                    or not all(bilingual(option) for option in options)
                    or not valid_answer
                ):
                    report.error(
                        where,
                        "battle question needs bilingual options and a valid answer",
                    )
        if task.get("kind") not in {
            "field",
            "legacy",
            "duel",
            "palette",
            "curate",
            "evidence",
            "match",
            "inspect",
            "observation",
            "deduction",
            "difference",
        }:
            report.error(where, "unknown expedition task kind")
        if (
            task.get("picture_quest_id") is not None
            and task["picture_quest_id"] not in pictured
        ):
            report.error(where, "puzzle references an unknown picture")
        if task.get("kind") == "match":
            left, right, solution = (
                task.get("left", []),
                task.get("right", []),
                task.get("solution", []),
            )
            if (
                task.get("mode") != "home"
                or not 2 <= len(left) <= 4
                or len(left) != len(right)
                or len(solution) != len(left)
                or any(type(value) is not int for value in solution)
                or sorted(solution) != list(range(len(left)))
            ):
                report.error(
                    where,
                    "matching puzzle needs equal sides and a complete one-to-one solution",
                )
            for item in [*left, *right]:
                if not bilingual(item.get("label")) or (
                    item.get("picture_quest_id") is not None
                    and item["picture_quest_id"] not in pictured
                ):
                    report.error(
                        where, "matching card needs bilingual text and a known picture"
                    )
        if task.get("kind") == "inspect":
            targets = task.get("targets", [])
            ratio = task.get("image_ratio")
            if (
                task.get("mode") != "home"
                or task.get("picture_quest_id") not in pictured
                or not isinstance(ratio, (float, int))
                or not 0 < ratio <= 4
                or not 2 <= len(targets) <= 5
            ):
                report.error(
                    where, "detail hunt needs a picture, aspect ratio and 2–5 targets"
                )
            for target in targets:
                rect = target.get("rect", [])
                if (
                    not bilingual(target.get("label"))
                    or not bilingual(target.get("hint"))
                    or len(rect) != 4
                    or not all(isinstance(value, (float, int)) for value in rect)
                    or not (0 <= rect[0] < rect[2] <= 1 and 0 <= rect[1] < rect[3] <= 1)
                ):
                    report.error(
                        where,
                        "detail target needs a bilingual label/hint and a valid rectangle",
                    )
    for task in tasks:
        if task.get("kind") == "difference":
            rect = task.get("rect", [])
            if (
                task.get("mode") != "home"
                or task.get("picture_quest_id") not in pictured
                or task.get("variant") not in {"cover", "mirror"}
                or len(rect) != 4
                or not (0 <= rect[0] < rect[2] <= 1 and 0 <= rect[1] < rect[3] <= 1)
            ):
                report.error(
                    where,
                    "altered copies require home mode, a sourced original and a valid alteration",
                )
    known = {task["id"]: task for task in tasks}
    for task_id, picture_id in document.get("epilogue_pictures", {}).items():
        if known.get(task_id, {}).get("mode") != "museum" or picture_id not in pictured:
            report.error(
                where,
                "epilogue pictures need a museum task and a known sourced artwork",
            )
    groups = [group.get("id") for group in document.get("collections", [])]
    entries = document.get("discoveries", [])
    if len(groups) != len(set(groups)) or len(entries) != len(
        {entry.get("id") for entry in entries}
    ):
        report.error(where, "duplicate notebook identifiers")
    for entry in entries:
        if (
            entry.get("collection") not in groups
            or not entry.get("unlocks")
            or any(identifier not in known for identifier in entry.get("unlocks", []))
        ):
            report.error(
                where, "notebook entry needs a collection and known unlock tasks"
            )
        if entry.get("picture_quest_id") is not None:
            rect = entry.get("rect", [])
            if (
                entry["picture_quest_id"] not in pictured
                or len(rect) != 4
                or not all(isinstance(v, (int, float)) for v in rect)
                or not (0 <= rect[0] < rect[2] <= 1 and 0 <= rect[1] < rect[3] <= 1)
            ):
                report.error(
                    where,
                    "notebook illustration needs a sourced picture and valid crop",
                )
        for field in ("title", "description"):
            if set(entry.get(field, {})) != {"ru", "en"}:
                report.error(where, "notebook requires bilingual text")
    for case in document.get("cases", []):
        clues = {clue["id"] for clue in case.get("clues", [])}
        connections = case.get("connections", {})
        if (
            not isinstance(connections, dict)
            or set(connections) != clues
            or any(not bilingual(text) for text in connections.values())
        ):
            report.error(
                where, "case connections must cover all clues in both languages"
            )
        if case.get("reveal_picture_quest_id") not in pictured:
            report.error(where, "case reveal needs a known sourced artwork")
        if not bilingual(case.get("reveal_caption")):
            report.error(where, "case reveal caption needs both languages")
        if any(
            not bilingual(case.get(field))
            for field in [
                "title",
                "intro",
                "ending_title",
                "ending_text",
                "fiction_notice",
                "route",
            ]
        ):
            report.error(where, "detective case needs bilingual narration")
        for mode, ordered in case.get("tasks", {}).items():
            if (
                mode not in {"home", "museum"}
                or not 4 <= len(ordered) <= 6
                or len(set(ordered)) != len(ordered)
            ):
                report.error(where, "case needs 4–6 ordered unique tasks per location")
            previous = set()
            for task_id in ordered:
                task = known.get(task_id)
                if (
                    task is None
                    or task.get("mode") != mode
                    or task.get("case_id") != case["id"]
                ):
                    report.error(where, "case references an incompatible task")
                    continue
                if not set(task.get("requires", [])) <= previous:
                    report.error(where, "case prerequisite must precede its task")
                previous.add(task_id)
            if ordered and known.get(ordered[-1], {}).get("kind") != "deduction":
                report.error(where, "case must end in a deduction")
    game = document.get("game", {})
    for reward in game.get("rewards", {}).values():
        if any(
            type(reward.get(key)) is not int or not 0 <= reward[key] <= 1000
            for key in ["xp", "coins"]
        ):
            report.error(where, "rewards must be bounded non-negative integers")
    for item in game.get("items", []):
        if (
            not bilingual(item.get("name"))
            or type(item.get("price")) is not int
            or item["price"] < 0
            or type(item.get("level")) is not int
            or item["level"] < 1
        ):
            report.error(where, "outfit needs bilingual name, price and unlock level")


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
    expedition_path = CONTENT / "expeditions/catalogue.json"
    check_expeditions(
        yaml.safe_load(expedition_path.read_text(encoding="utf-8")),
        rel(expedition_path),
        report,
    )
    story_path = CONTENT / "stories/adventures.json"
    check_stories(
        yaml.safe_load(story_path.read_text(encoding="utf-8")), rel(story_path), report
    )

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
