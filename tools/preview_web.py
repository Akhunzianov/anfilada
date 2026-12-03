#!/usr/bin/env python3
"""Serve a local Flutter release build without stale browser caches."""

import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class PreviewHandler(SimpleHTTPRequestHandler):
    def do_GET(self) -> None:
        if self.path.split("?", 1)[0] == "/telegram-preview":
            page = (Path(__file__).parent / "telegram_preview.html").read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(page)))
            self.end_headers()
            self.wfile.write(page)
            return
        if self.path.split("?", 1)[0] == "/flutter_service_worker.js":
            # Preview only: do not let an offline worker retain older builds.
            script = (
                b'self.addEventListener("install", () => self.skipWaiting());'
                b'self.addEventListener("activate", event => '
                b"event.waitUntil(self.registration.unregister()));"
            )
            self.send_response(200)
            self.send_header("Content-Type", "application/javascript")
            self.send_header("Content-Length", str(len(script)))
            self.end_headers()
            self.wfile.write(script)
            return
        super().do_GET()

    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-store, max-age=0")
        super().end_headers()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8099)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1] / "app/build/web"
    if not (root / "index.html").is_file():
        parser.error("Build the app first: cd app && flutter build web --release")
    server = ThreadingHTTPServer(
        ("127.0.0.1", args.port), partial(PreviewHandler, directory=str(root))
    )
    print(f"Preview: http://127.0.0.1:{args.port}/", flush=True)
    print(
        f"Inside a Telegram stand-in: http://127.0.0.1:{args.port}/telegram-preview",
        flush=True,
    )
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
