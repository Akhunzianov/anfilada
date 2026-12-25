"""Exercise the release checks without Flutter or an Android signing key."""

import json
import shutil
import tempfile
import unittest
import zipfile
from pathlib import Path

import android_preview as preview
import android_classroom as classroom


class ClassroomTest(unittest.TestCase):
    def test_isolated_app_and_loopback_only(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = Path(tmp)
            main = app / "android/app/src/main"
            (main / "res/xml").mkdir(parents=True)
            for name in (
                "android/app/build.gradle.kts",
                "android/app/src/main/AndroidManifest.xml",
            ):
                shutil.copyfile(preview.ROOT / "app" / name, app / name)
            classroom.prepare(app)
            self.assertIn(
                "ru.spbu.anfilada.classroom",
                (app / "android/app/build.gradle.kts").read_text(),
            )
            manifest = (main / "AndroidManifest.xml").read_text()
            self.assertIn("android.permission.INTERNET", manifest)
            self.assertIn("@xml/usb_network", manifest)
            policy = (main / "res/xml/usb_network.xml").read_text()
            self.assertIn('base-config cleartextTrafficPermitted="false"', policy)
            self.assertIn(">127.0.0.1</domain>", policy)
            self.assertEqual(classroom.SERVER, "http://127.0.0.1:8128")


class PreviewTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.app = Path(tmp.name) / "app"
        for path in (
            "assets/content.json",
            "pubspec.yaml",
            "android/app/build.gradle.kts",
            "android/app/src/main/AndroidManifest.xml",
        ):
            target = self.app / path
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(preview.ROOT / "app" / path, target)
        preview.prepare(self.app)
        self.data = json.loads((self.app / "assets/content.json").read_bytes())
        self.credits = (self.app / "assets/CREDITS.txt").read_bytes()

    def bundle(self, extra=None):
        apk = self.app / "fixture.apk"
        with zipfile.ZipFile(apk, "w") as archive:
            archive.writestr(
                preview.ASSETS + "assets/content.json", json.dumps(self.data)
            )
            archive.writestr(preview.ASSETS + "assets/CREDITS.txt", self.credits)
            for name in preview.art_sources(self.data):
                archive.write(preview.ROOT / "app" / name, preview.ASSETS + name)
            if extra:
                archive.writestr(preview.ASSETS + extra, b"unexpected")
        return apk

    def test_prepared_assets_and_wrong_digest(self):
        apk = self.bundle()
        preview.verify(apk)
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            preview.verify(apk, "0" * 64)

    def test_empty_credits(self):
        self.credits = b""
        with self.assertRaisesRegex(ValueError, "Credits differ"):
            preview.verify(self.bundle())

    def test_changed_author_even_with_matching_credits(self):
        sources = preview.art_sources(self.data)
        next(iter(sources.values()))["author"] = "Unknown"
        self.credits = preview.credits_text(sources).encode()
        with self.assertRaisesRegex(ValueError, "metadata differs"):
            preview.verify(self.bundle())

    def test_classroom_assets(self):
        for name in ("pictures/geo-room.jpg", "maps/plan.jpg", "panoramas/pano-1.jpg"):
            with (
                self.subTest(name=name),
                self.assertRaisesRegex(ValueError, "asset set"),
            ):
                preview.verify(self.bundle("assets/" + name))

    def test_panorama_catalogue(self):
        self.data["panoramas"] = {"room": "example"}
        with self.assertRaisesRegex(ValueError, "offline preview catalogue"):
            preview.verify(self.bundle())
