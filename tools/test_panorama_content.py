import hashlib
import json
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent


def test_panorama_catalogue_matches_territory_order_and_sources():
    document = json.loads((ROOT / "content/panoramas/hermitage.json").read_text(encoding="utf-8"))
    territory = yaml.safe_load(
        (ROOT / "content/territory/hermitage.yaml").read_text(encoding="utf-8")
    )
    assert document["face_order"] == ["front", "right", "back", "left", "up", "down"]
    assert [room["number"] for room in document["locations"]] == [
        room["number"] for room in territory["locations"]
    ]
    assert set(document["copyright"]) == {"ru", "en"}
    assert all(document["copyright"].values())
    for panorama, room in zip(document["locations"], territory["locations"], strict=True):
        assert room["panorama_url"] == document["source"] + "#" + panorama["node"]


def test_all_six_private_educational_assets_match_recorded_provenance():
    document = json.loads((ROOT / "content/panoramas/hermitage.json").read_text(encoding="utf-8"))
    provenance = json.loads(
        (ROOT / "app/assets/panoramas/local-provenance.json").read_text(encoding="utf-8-sig")
    )
    assert len(provenance) == len(document["locations"]) == 6
    for location, recorded in zip(document["locations"], provenance, strict=True):
        assert recorded["room"] == location["number"]
        assert recorded["node"] == location["node"]
        image = (ROOT / "app" / location["asset"]).read_bytes()
        assert image.startswith(b"\xff\xd8")
        assert hashlib.sha256(image).hexdigest().upper() == recorded["sha256"]
        assert 0 < recorded["faceWidth"] <= 1024
