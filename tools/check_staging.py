"""Exit nonzero if the website or API readiness probe fails; suitable for cron."""

import argparse
import json
from urllib.request import urlopen


def check(base: str) -> None:
    with urlopen(base.rstrip("/") + "/", timeout=10) as response:
        if response.status != 200 or b"flutter_bootstrap.js" not in response.read():
            raise RuntimeError("Website unavailable")
    with urlopen(base.rstrip("/") + "/api/ready", timeout=10) as response:
        if response.status != 200 or json.load(response) != {"status": "ok"}:
            raise RuntimeError("API dependencies unavailable")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base_url")
    check(parser.parse_args().base_url)
    print("Website and API ready")
