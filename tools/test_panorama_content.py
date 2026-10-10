import hashlib
import json
import math
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent


def test_moving_links_are_bounded_and_record_the_official_source():
    document = json.loads((ROOT / "content/panoramas/hermitage.json").read_text(encoding="utf-8"))
    locations = document["locations"]
    links = []
    for index, location in enumerate(locations):
        assert location["links_source"] == document["source"] + "pano.xml?ts=16202025"
        for link in location["links"]:
            assert 0 <= link["target"] < len(locations)
            assert link["target"] != index
            assert math.isfinite(link["pan_degrees"])
            assert -90 <= link["tilt_degrees"] <= 90
            links.append((location["node"], locations[link["target"]]["node"]))
    assert ("node11", "node398") in links
    assert ("node396", "node11") in links
    assert ("node158", "node164") in links
    assert len(links) > 35


def test_panorama_catalogue_matches_territory_order_and_sources():
    document = json.loads((ROOT / "content/panoramas/hermitage.json").read_text(encoding="utf-8"))
    territory = yaml.safe_load(
        (ROOT / "content/territory/hermitage.yaml").read_text(encoding="utf-8")
    )
    assert document["face_order"] == ["front", "right", "back", "left", "up", "down"]
    assert [room["number"] for room in document["locations"][:6]] == [
        room["number"] for room in territory["locations"]
    ]
    assert set(document["copyright"]) == {"ru", "en"}
    assert all(document["copyright"].values())
    for panorama, room in zip(document["locations"][:6], territory["locations"], strict=True):
        assert room["panorama_url"] == document["source"] + "#" + panorama["node"]


def test_all_six_private_educational_assets_match_recorded_provenance():
    document = json.loads((ROOT / "content/panoramas/hermitage.json").read_text(encoding="utf-8"))
    provenance = json.loads(
        (ROOT / "app/assets/panoramas/local-provenance.json").read_text(encoding="utf-8-sig")
    )
    assert len(provenance) == len(document["locations"]) == 23
    for location, recorded in zip(document["locations"], provenance, strict=True):
        assert recorded["room"] == location["number"]
        assert recorded["node"] == location["node"]
        image = (ROOT / "app" / location["asset"]).read_bytes()
        assert image.startswith(b"\xff\xd8")
        assert hashlib.sha256(image).hexdigest().upper() == recorded["sha256"]
        assert 0 < recorded["faceWidth"] <= 1024
