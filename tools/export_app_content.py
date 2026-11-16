#!/usr/bin/env python3
"""Bundle content/ into one JSON file the app ships with.

The app reads it for two things that must work with no server:

- the schematic map, which is needed inside the museum where there is no signal;
- the stub client, so a demo build shows the real courses rather than invented ones.

Both locales are kept; the app picks one at runtime so the language switch needs no
refetch. Check-in answers are included for the stub. That lets a determined user find
them, which ADR 0004 accepts: physical visits are rewarded, not policed.

Run it after changing anything in content/, and commit the result. `--check` fails if
the committed file is out of date, which is what CI runs.

Usage:
    cd backend && uv run python ../tools/export_app_content.py [--check]
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

import yaml

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
OUTPUT = ROOT / "app" / "assets" / "content.json"
MAP_IMAGES = ROOT / "app" / "assets" / "maps"
PICTURES = ROOT / "app" / "assets" / "pictures"


def load(path: Path) -> Any:
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def picture_objects(doc: Any) -> list[dict[str, Any]]:
    """Every picture object in a course document, wherever it sits."""
    found: list[dict[str, Any]] = []
    if isinstance(doc, dict):
        for key, value in doc.items():
            if key in {"cover", "picture"} and isinstance(value, dict):
                found.append(value)
            elif key == "pictures" and isinstance(value, list):
                found.extend(v for v in value if isinstance(v, dict))
            else:
                found.extend(picture_objects(value))
    elif isinstance(doc, list):
        for item in doc:
            found.extend(picture_objects(item))
    return found


def build() -> dict[str, Any]:
    courses = []
    for course_file in sorted(CONTENT.glob("courses/**/course.yaml")):
        course = load(course_file)
        exercises_file = course_file.with_name("exercises.yaml")
        course["exercises"] = (
            load(exercises_file)["exercises"] if exercises_file.exists() else []
        )
        quests_file = course_file.with_name("quests.yaml")
        course["quests"] = load(quests_file)["quests"] if quests_file.exists() else []
        for picture in picture_objects(course):
            picture["asset"] = f"assets/pictures/{picture.pop('file')}"
        courses.append(course)

    maps = []
    for path in sorted(CONTENT.glob("places/*/map.yaml")):
        place_map = load(path)
        if "image" in place_map:
            image = place_map["image"]
            image["asset"] = f"assets/maps/{place_map['place']}-{image.pop('file')}"
        maps.append(place_map)
    missions = [load(path) for path in sorted(CONTENT.glob("missions/*.yaml"))]
    studio = load(CONTENT / "studio/atelier.yaml")
    territory = load(CONTENT / "territory/hermitage.yaml")
    for location in territory["locations"]:
        picture = location["picture"]
        picture["asset"] = f"assets/pictures/{picture.pop('file')}"
    return {
        "courses": courses,
        "maps": maps,
        "missions": missions,
        "studio": studio,
        "expeditions": load(CONTENT / "expeditions/catalogue.json"),
        "territory": territory,
        "panoramas": load(CONTENT / "panoramas/hermitage.json"),
        "panorama_collections": {
            doc["place"]: doc
            for path in sorted(CONTENT.glob("panoramas/*.json"))
            for doc in [load(path)]
        },
        "stories": load(CONTENT / "stories/adventures.json"),
    }


def image_copies() -> dict[Path, Path]:
    """Plan images and pictures to copy into the app, source -> destination."""
    copies = {}
    for location in load(CONTENT / "territory/hermitage.yaml")["locations"]:
        name = location["picture"]["file"]
        copies[CONTENT / "territory/pictures" / name] = PICTURES / name
    for course_file in sorted(CONTENT.glob("courses/**/course.yaml")):
        docs = [load(course_file)]
        for extra in ("exercises.yaml", "quests.yaml"):
            extra_file = course_file.with_name(extra)
            if extra_file.exists():
                docs.append(load(extra_file))
        for picture in (p for doc in docs for p in picture_objects(doc)):
            name = picture["file"]
            copies[course_file.parent / "pictures" / name] = PICTURES / name
    for path in sorted(CONTENT.glob("places/*/map.yaml")):
        place_map = load(path)
        if "image" in place_map:
            name = place_map["image"]["file"]
            copies[path.parent / name] = MAP_IMAGES / f"{place_map['place']}-{name}"
    return copies


def render(bundle: dict[str, Any]) -> str:
    return json.dumps(bundle, ensure_ascii=False, indent=1, sort_keys=True) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="fail if the committed bundle is out of date",
    )
    args = parser.parse_args()

    text = render(build())
    copies = image_copies()
    if args.check:
        current = OUTPUT.read_text(encoding="utf-8") if OUTPUT.exists() else ""
        stale = current != text or any(
            not dst.exists() or dst.read_bytes() != src.read_bytes()
            for src, dst in copies.items()
        )
        if stale:
            print(
                "app content bundle is out of date; run this tool and commit the result"
            )
            return 1
        print("app content bundle is up to date")
        return 0

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(text, encoding="utf-8")
    print(f"wrote {OUTPUT.relative_to(ROOT)}")
    for src, dst in copies.items():
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_bytes(src.read_bytes())
        print(f"copied {dst.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
