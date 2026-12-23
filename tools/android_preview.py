"""Build the offline preview from a clean Git snapshot without touching the full app."""

import argparse
import hashlib
import json
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSETS = "assets/flutter_assets/"


def art_sources(content):
    result = {}

    def visit(node):
        if isinstance(node, list):
            for value in node:
                visit(value)
        if isinstance(node, dict):
            if "asset" in node:
                asset = node["asset"]
                if not (
                    asset.startswith("assets/pictures/")
                    and not Path(asset).name.startswith("geo-")
                    and node["license"]
                    == "Public domain (PD-Art), via Wikimedia Commons"
                    and node["source_url"].startswith(
                        "https://commons.wikimedia.org/wiki/File:"
                    )
                ):
                    raise ValueError(f"Unexpected image {asset}")
                result[asset] = node
            for value in node.values():
                visit(value)

    visit(content["courses"])
    if len(result) != 17:
        raise ValueError("Review the list of paintings before changing this release.")
    return result


def credits_text(sources):
    return "".join(
        f"{name} | {row['author']} | {row['license']} | {row['source_url']}\n"
        for name, row in sorted(sources.items())
    )


def prepare(app):
    for folder in ("vasily", "illustrations"):
        (app / "assets" / folder / "PROVENANCE.md").unlink(missing_ok=True)
    bundle = app / "assets/content.json"
    data = json.loads(bundle.read_text(encoding="utf-8"))
    sources = art_sources(data)
    # The optional gallery game uses photos with their own distribution requirements.
    data["territory"] = {}
    data["panoramas"] = {}
    data["panorama_collections"] = {}
    # Reuse the game's grid renderer. Do not copy plan geometry or imply directions.
    halls = data["courses"][0]["halls"]
    data["maps"] = [
        dict(
            place="hermitage",
            verified=False,
            width=15,
            height=10,
            title={"ru": "Залы курса", "en": "Course rooms"},
            halls=[
                dict(
                    number=h["number"],
                    name=h["title"],
                    x=i % 3 * 5,
                    y=i // 3 * 5,
                    w=4,
                    h=4,
                )
                for i, h in enumerate(halls)
            ],
        )
    ]
    for story in data["stories"]:
        for step in story["steps"]:
            if step.get("kind") == "panorama":
                step["kind"] = "quest"
                step["text"] = {
                    "ru": "В зале 249 потолок поднимается к центру, как крыша палатки. На что он похож?",
                    "en": "The ceiling in room 249 rises towards the centre like a canvas roof. What does it resemble?",
                }
            for label in step.get("interaction", {}).get("labels", []):
                if (
                    isinstance(label, dict)
                    and label.get("en") == "Explore the ceiling in the panorama"
                ):
                    label.update(
                        en="Solve the ceiling puzzle", ru="Разгадать загадку потолка"
                    )
    bundle.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    (app / "assets/CREDITS.txt").write_text(credits_text(sources), encoding="utf-8")
    manifest = app / "pubspec.yaml"
    spec = manifest.read_text(encoding="utf-8")
    for folder in ("maps", "pictures", "panoramas"):
        spec = spec.replace(f"    - assets/{folder}/\n", "")
    allowed = [
        *sorted(sources),
        "assets/CREDITS.txt",
        *sorted(
            p.relative_to(app).as_posix()
            for p in (app / "assets/fonts").glob("*OFL.txt")
        ),
    ]
    manifest.write_text(
        spec.replace(
            "    - assets/content.json\n",
            "    - assets/content.json\n"
            + "".join(f"    - {item}\n" for item in allowed),
        ),
        encoding="utf-8",
    )
    # Isolate application data and signing identity from the classroom APK.
    gradle = app / "android/app/build.gradle.kts"
    gradle.write_text(
        gradle.read_text(encoding="utf-8").replace(
            'applicationId = "ru.spbu.anfilada"',
            'applicationId = "ru.spbu.anfilada.preview"',
        ),
        encoding="utf-8",
    )
    android = app / "android/app/src/main/AndroidManifest.xml"
    android.write_text(
        android.read_text(encoding="utf-8")
        .replace('android:label="Anfilada"', 'android:label="Anfilada Preview"')
        .replace('<uses-permission android:name="android.permission.INTERNET" />', ""),
        encoding="utf-8",
    )


def verify(apk, expected_sha256=None):
    with apk.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    if expected_sha256 and digest != expected_sha256.lower():
        raise ValueError(f"APK SHA-256 mismatch: {digest}")
    catalogue = ROOT / "app/assets/content.json"
    sources = art_sources(json.loads(catalogue.read_text(encoding="utf-8")))
    with zipfile.ZipFile(apk) as z:
        entries = [p[len(ASSETS) :] for p in z.namelist() if p.startswith(ASSETS)]
        names = set(entries)
        if len(entries) != len(names):
            raise ValueError("Duplicate Flutter assets")
        data = json.loads(z.read(ASSETS + "assets/content.json"))
        if art_sources(data) != sources:
            raise ValueError("Painting metadata differs from checkout")
        credits = z.read(ASSETS + "assets/CREDITS.txt").decode("utf-8")
        if credits.splitlines() != credits_text(sources).splitlines():
            raise ValueError("Credits differ from checkout")
        actual = {
            p
            for p in names
            if p.startswith(("assets/pictures/", "assets/maps/", "assets/panoramas/"))
        }
        if actual != set(sources):
            raise ValueError(f"Unexpected APK asset set {actual ^ set(sources)}")
        if (
            data["panoramas"]
            or data["panorama_collections"]
            or data["territory"]
            or any("image" in m for m in data["maps"])
        ):
            raise ValueError("Expected the offline preview catalogue")
        for path in sources:
            if z.read(ASSETS + path) != (ROOT / "app" / path).read_bytes():
                raise ValueError(f"Image differs from checkout: {path}")
    print("APK SHA-256:", digest)
    print(
        "Verified 17 credited paintings, no panoramas, map images or territory photos."
    )


def build(dest):
    dest.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        app = Path(tmp) / "app"
        archive = Path(tmp) / "app.zip"
        subprocess.run(
            ["git", "archive", "HEAD", "app", "--format=zip", "-o", str(archive)],
            cwd=ROOT,
            check=True,
        )
        with zipfile.ZipFile(archive) as z:
            z.extractall(tmp)
        prepare(app)
        for args in (
            ["flutter", "pub", "get", "--enforce-lockfile"],
            ["flutter", "gen-l10n"],
            ["dart", "run", "build_runner", "build"],
            [
                "flutter",
                "build",
                "apk",
                "--release",
                "--no-pub",
                "--dart-define=ANFILADA_PREVIEW=true",
            ],
        ):
            executable = shutil.which(args[0])
            if not executable:
                raise FileNotFoundError(f"{args[0]} not found in PATH")
            subprocess.run([executable, *args[1:]], cwd=app, check=True)
        apk = app / "build/app/outputs/flutter-apk/app-release.apk"
        verify(apk)
        shutil.copyfile(apk, dest / "Anfilada-preview.apk")
        shutil.copyfile(app / "assets/CREDITS.txt", dest / "CREDITS.txt")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", type=Path)
    parser.add_argument("--sha256", help="Expected digest of the published APK")
    parser.add_argument("--output", type=Path, default=ROOT / "app/build/preview")
    args = parser.parse_args()
    if args.sha256 and not args.verify:
        parser.error("--sha256 requires --verify")
    if args.verify:
        verify(args.verify, args.sha256)
    else:
        build(args.output)
