"""Run the API on the local network so the app on a phone can reach it.

    cd backend && uv run python run_local.py

Uses a SQLite file (backend/local.db) unless a database URL is supplied, applies
Alembic migrations, seeds the content, and serves on 0.0.0.0:8000.
Legacy databases require a backup and explicit adoption; see docs/database-ci.md.
"""

import contextlib
import os
import socket
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent
HOST = "0.0.0.0"
PORT = 8000


def _lan_addresses() -> list[str]:
    addresses: set[str] = set()
    # Connecting a UDP socket sends nothing; it only asks the OS which interface it
    # would route through, which is the address other devices on the LAN can use.
    with (
        contextlib.suppress(OSError),
        socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe,
    ):
        probe.connect(("192.0.2.1", 80))
        addresses.add(probe.getsockname()[0])
    with contextlib.suppress(OSError):
        addresses.update(socket.gethostbyname_ex(socket.gethostname())[2])
    return sorted(a for a in addresses if not a.startswith("127."))


def main() -> None:
    os.environ.setdefault("ANFILADA_DATABASE_URL", f"sqlite+pysqlite:///{BACKEND_DIR / 'local.db'}")
    os.environ.setdefault("ANFILADA_CONTENT_ROOT", str(BACKEND_DIR.parent / "content"))

    # Imported here so the environment above is in place before settings are read.
    import uvicorn

    from anfilada.db.migrate import upgrade_database
    from anfilada.db.session import engine
    from anfilada.seed import main as seed

    upgrade_database(engine)
    seed()

    print(f"Database: {engine.url.render_as_string(hide_password=True)}")
    print("Open one of these from a phone on the same Wi-Fi:")
    for address in _lan_addresses() or ["<no LAN address found>"]:
        print(f"  http://{address}:{PORT}   (docs: http://{address}:{PORT}/docs)")
    uvicorn.run("anfilada.main:app", host=HOST, port=PORT)


if __name__ == "__main__":
    main()
