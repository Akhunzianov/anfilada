"""Install or reopen Anfilada USB and attach it to a local demonstration API."""

import argparse
import json
import shutil
import subprocess
import urllib.request
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--device", help="Serial from adb devices (if multiple devices)"
    )
    parser.add_argument("--port", type=int, default=8128, help="Local API port")
    parser.add_argument("--apk", type=Path, help="USB APK to install or update")
    parser.add_argument(
        "--disconnect", action="store_true", help="Remove this port forward"
    )
    args = parser.parse_args()
    if not shutil.which("adb"):
        parser.error("Install Android SDK Platform Tools and add adb to PATH.")
    adb = ["adb"]
    if args.device:
        adb.extend(["-s", args.device])

    def run(*cmd):
        subprocess.run([*adb, *cmd], check=True)

    if args.disconnect:
        run("reverse", "--remove", "tcp:8128")
        return
    if not 1 <= args.port <= 65535:
        parser.error("Invalid API port")
    try:
        with urllib.request.urlopen(
            f"http://127.0.0.1:{args.port}/ready", timeout=5
        ) as r:
            if json.load(r).get("status") != "ok":
                parser.error("API not ready")
    except (OSError, ValueError):
        parser.error(f"Start the Anfilada API on port {args.port} first.")
    if args.apk:
        run("install", "-r", str(args.apk))
    run("reverse", "tcp:8128", f"tcp:{args.port}")
    run(
        "shell",
        "am",
        "start",
        "-W",
        "-n",
        "ru.spbu.anfilada.classroom/ru.spbu.anfilada.MainActivity",
    )
    print(
        f"Anfilada USB is connected to the laptop on port {args.port}. Keep USB connected."
    )


if __name__ == "__main__":
    main()
