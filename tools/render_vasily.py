#!/usr/bin/env python3
"""Render Vasily's outfits from the layered SVG to the PNGs the app bundles.

The app ships PNGs rather than the SVG because Flutter cannot draw SVG without a new
package. Run this after editing app/assets/vasily/src/vasily.svg and commit the PNGs.

Usage:
    python3 tools/render_vasily.py [--chrome PATH]

Needs a Chrome or Chromium binary (found on PATH, or passed with --chrome / $CHROME).
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "app/assets/vasily/src/vasily.svg"
OUTPUT = ROOT / "app/assets/vasily"
VARIANTS = ["default", "bow", "top_hat", "crown"]
BASE_WIDTH, BASE_HEIGHT = 130, 150
SCALES = {1: "", 2: "2.0x/", 3: "3.0x/"}

# The bow is worn over the collar medallion, so the medallion is hidden with it.
EXTRA_CSS = {"bow": "#medallion{display:none}"}


def find_chrome(explicit: str | None) -> str:
    candidates = [explicit, os.environ.get("CHROME")]
    candidates += [
        shutil.which(name)
        for name in ("google-chrome", "chromium", "chromium-browser", "chrome")
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return candidate
    sys.exit("Chrome not found: pass --chrome or set $CHROME")


def page(svg: str, variant: str, scale: int) -> str:
    css = "" if variant == "default" else f"#outfit-{variant}{{display:inline!important}}"
    css += EXTRA_CSS.get(variant, "")
    width, height = BASE_WIDTH * scale, BASE_HEIGHT * scale
    return (
        "<!doctype html><html><head><style>"
        f"html,body{{margin:0;background:transparent}}"
        f"svg{{width:{width}px;height:{height}px;display:block}}{css}"
        f"</style></head><body>{svg}</body></html>"
    )


def render(chrome: str, html: Path, png: Path, scale: int) -> None:
    png.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            chrome,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--default-background-color=00000000",
            f"--window-size={BASE_WIDTH * scale},{BASE_HEIGHT * scale}",
            f"--screenshot={png}",
            html.as_uri(),
        ],
        check=True,
        capture_output=True,
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--chrome")
    args = parser.parse_args()
    chrome = find_chrome(args.chrome)
    svg = SOURCE.read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as work:
        for variant in VARIANTS:
            for scale, folder in SCALES.items():
                html = Path(work) / f"{variant}@{scale}.html"
                html.write_text(page(svg, variant, scale), encoding="utf-8")
                render(chrome, html, OUTPUT / folder / f"{variant}.png", scale)
                print(OUTPUT / folder / f"{variant}.png")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
