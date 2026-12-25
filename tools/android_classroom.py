"""Build the USB-only classroom APK in an isolated copy of the complete app."""

import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SERVER = "http://127.0.0.1:8128"


def replace(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    if text.count(old) != 1:
        raise ValueError(f"Expected exactly one {old!r} in {path}")
    path.write_text(text.replace(old, new), encoding="utf-8")


def prepare(app: Path) -> None:
    android = app / "android/app"
    replace(
        android / "build.gradle.kts",
        'applicationId = "ru.spbu.anfilada"',
        'applicationId = "ru.spbu.anfilada.classroom"',
    )
    main = android / "src/main"
    replace(
        main / "AndroidManifest.xml",
        'android:label="Anfilada"',
        'android:label="Anfilada USB" android:networkSecurityConfig="@xml/usb_network"',
    )
    # ADB forwards this device-local port to the demonstration server.
    (main / "res/xml/usb_network.xml").write_text(
        """<network-security-config>
    <base-config cleartextTrafficPermitted="false"/>
    <domain-config cleartextTrafficPermitted="true">
        <domain includeSubdomains="false">127.0.0.1</domain>
    </domain-config>
</network-security-config>
""",
        encoding="utf-8",
    )


def build() -> None:
    source = ROOT / "app"
    with tempfile.TemporaryDirectory() as tmp:
        app = Path(tmp) / "app"
        # Only tracked files, including classroom media excluded from git archive.
        tracked = (
            subprocess.check_output(["git", "ls-files", "-z"], cwd=source)
            .decode()
            .split("\0")
        )
        for name in filter(None, tracked):
            target = app / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source / name, target)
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
                f"--dart-define=ANFILADA_SERVER={SERVER}",
            ],
        ):
            subprocess.run(args, cwd=app, check=True)
        dest = source / "build/classroom"
        dest.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(
            app / "build/app/outputs/flutter-apk/app-release.apk",
            dest / "Anfilada-usb.apk",
        )


if __name__ == "__main__":
    build()
