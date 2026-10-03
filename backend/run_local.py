"""Run the API on the local network so the app on a phone can reach it.

    cd backend && uv run python run_local.py

Uses a SQLite file (backend/local.db) instead of Postgres, creates the tables directly
because there are no Alembic migrations yet, seeds the content, and serves on
0.0.0.0:8000. `create_all` never alters an existing table, so after a model change
delete local.db and start again.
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

    import anfilada.models  # noqa: F401  (registers every table with Base.metadata)
    from anfilada.db.base import Base
    from anfilada.db.session import engine
    from anfilada.seed import main as seed

    Base.metadata.create_all(engine)
    seed()

    print(f"Database: {engine.url}")
    print("Open one of these from a phone on the same Wi-Fi:")
    for address in _lan_addresses() or ["<no LAN address found>"]:
        print(f"  http://{address}:{PORT}   (docs: http://{address}:{PORT}/docs)")
    uvicorn.run("anfilada.main:app", host=HOST, port=PORT)


if __name__ == "__main__":
    main()
