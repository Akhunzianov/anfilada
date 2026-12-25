"""Verify and locally sign an Android candidate from our own trusted CI run."""

import argparse
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

import android_preview

ROOT = Path(__file__).resolve().parents[1]
# Pin the public certificates to prevent accidental key changes between updates.
CERTS = {
    "preview": "dbf9538ea10b6f5f958ff7ff45ec8ed3f0c788b230ae7fa4860670f8f0f7e4ee",
    "classroom": "cccc6bb40c6c746d4b7bfc35b2f6885996ba3b5f07585ffb2e73d8ae4f864051",
}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def inspect_apk(apk, variant, version, build):
    package = "ru.spbu.anfilada." + variant
    metadata = output("aapt", "dump", "badging", apk).splitlines()[0]
    check(
        f"name='{package}' versionCode='{build}' versionName='{version}'" in metadata,
        f"Unexpected APK version or package: {metadata}",
    )
    network = "android.permission.INTERNET" in output(
        "aapt", "dump", "permissions", apk
    )
    check(network == (variant == "classroom"), "Incorrect Internet permission")
    if variant == "preview":
        android_preview.verify(apk)
    else:
        with zipfile.ZipFile(apk) as archive:
            for folder in ("maps", "pictures", "panoramas"):
                files = list((ROOT / "app/assets" / folder).glob("*.jpg"))
                check(files, f"No source files for {folder}")
                for f in files:
                    name = (
                        android_preview.ASSETS + f.relative_to(ROOT / "app").as_posix()
                    )
                    check(archive.read(name) == f.read_bytes(), f"Wrong image: {name}")
            # Release builds shorten resource filenames. Follow the actual
            # Android manifest reference instead of guessing its ZIP path.
            manifest = output("aapt", "dump", "xmltree", apk, "AndroidManifest.xml")
            ref = re.search(
                r"android:networkSecurityConfig\([^)]+\)=@(0x\w+)", manifest
            )
            check(ref, "Missing network policy reference")
            resources = output("aapt2", "dump", "resources", apk)
            xml = re.search(
                rf"resource {ref[1]} xml/usb_network\s+\(\) \(file\) (\S+)", resources
            )
            check(xml, "No USB network policy")
            policy = output("aapt2", "dump", "xmltree", apk, "--file", xml[1])
            rules = [
                re.sub(r" \(line=\d+\)$", "", line.strip())
                for line in policy.splitlines()
            ]
            check(
                rules
                == [
                    "E: network-security-config",
                    "E: base-config",
                    "A: cleartextTrafficPermitted=false",
                    "E: domain-config",
                    "A: cleartextTrafficPermitted=true",
                    "E: domain",
                    "A: includeSubdomains=false",
                    "T: '127.0.0.1'",
                ],
                "Expected a cleartext exception for loopback only",
            )
            check(
                b"http://127.0.0.1:8128" in archive.read("lib/arm64-v8a/libapp.so"),
                "Wrong API",
            )
    return package


def sign(variant, candidate, dest, revision):
    sha = output("git", "-C", ROOT, "rev-parse", "--verify", revision + "^{commit}")
    spec = output("git", "-C", ROOT, "show", f"{sha}:app/pubspec.yaml")
    version, build = re.search(
        r"^version: (\d+\.\d+\.\d+)\+(\d+)$", spec, re.MULTILINE
    ).groups()
    keydir = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) / (
        "anfilada-" + variant
    )
    store = keydir / (variant + ".p12")
    password = keydir / "storepass"
    for path in (store, password):
        check(
            path.is_file() and not path.stat().st_mode & 0o077,
            f"Missing or unprotected: {path}",
        )
    dest.mkdir(parents=True, exist_ok=True)
    label = "preview" if variant == "preview" else "usb"
    filename = f"Anfilada-{version}-{label}.apk"
    check(not (dest / filename).exists(), "Destination already exists")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        apk = folder / filename
        if variant == "classroom":
            source = folder / "input.apk"
            subprocess.run(
                [
                    "age",
                    "-d",
                    "-i",
                    keydir / "transfer.agekey",
                    "-o",
                    source,
                    candidate,
                ],
                check=True,
            )
        else:
            source = candidate
        subprocess.run(["apksigner", "verify", source], check=True)
        package = inspect_apk(source, variant, version, build)
        subprocess.run(
            [
                "apksigner",
                "sign",
                "--ks",
                store,
                "--ks-key-alias",
                variant,
                "--ks-pass",
                "file:" + str(password),
                "--out",
                apk,
                source,
            ],
            check=True,
        )
        cert = output("apksigner", "verify", "--print-certs", apk)
        check(
            f"Signer #1 certificate SHA-256 digest: {CERTS[variant]}" in cert,
            "Signer differs from the pinned certificate",
        )
        inspect_apk(apk, variant, version, build)
        if variant == "preview":
            with zipfile.ZipFile(apk) as archive:
                (folder / "CREDITS.txt").write_bytes(
                    archive.read(android_preview.ASSETS + "assets/CREDITS.txt")
                )
        mode = (
            "Offline Preview"
            if variant == "preview"
            else "Classroom USB (127.0.0.1:8128)"
        )
        (folder / "BUILD.txt").write_text(
            f"Anfilada Android {version}+{build}\nGit {sha}\nPackage {package}\nMode {mode}\n"
            f"Certificate SHA-256 {CERTS[variant]}\n",
            encoding="utf-8",
        )
        for path in [apk, folder / "BUILD.txt", *folder.glob("CREDITS.txt")]:
            shutil.copyfile(path, dest / path.name)
        print(dest / filename)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("variant", choices=CERTS)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("dest", type=Path)
    parser.add_argument(
        "--revision", required=True, help="Source commit of this CI run"
    )
    args = parser.parse_args()
    sign(args.variant, args.candidate, args.dest, args.revision)
