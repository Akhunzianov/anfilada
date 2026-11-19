"""Create a PostgreSQL archive or verify it by restoring a new disposable database."""

import argparse
import hashlib
import os
import subprocess
from pathlib import Path
from uuid import uuid4

from alembic.migration import MigrationContext
from sqlalchemy import MetaData, create_engine, func, inspect, select
from sqlalchemy.engine import URL, make_url


def postgres_url(variable: str) -> URL:
    url = make_url(os.environ[variable])
    if url.get_backend_name() != "postgresql":
        raise ValueError("PostgreSQL URL required")
    return url.set(drivername="postgresql")


def run(command: list[str], url: URL) -> None:
    environment = dict(os.environ)
    if url.password is not None:
        environment["PGPASSWORD"] = url.password
    subprocess.run(
        [*command, url._replace(password=None).render_as_string(hide_password=False)],
        env=environment,
        check=True,
        stdout=subprocess.DEVNULL,
    )


def backup(url: URL, destination: Path) -> None:
    if destination.exists():
        raise ValueError("Choose a new backup filename")
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix(destination.suffix + ".part")
    run(["pg_dump", "--format=custom", f"--file={temporary}"], url)
    subprocess.run(["pg_restore", "--list", str(temporary)], check=True, stdout=subprocess.DEVNULL)
    temporary.replace(destination)
    with destination.open("rb") as stream:
        checksum = hashlib.file_digest(stream, "sha256").hexdigest()
    destination.with_suffix(destination.suffix + ".sha256").write_text(checksum, encoding="ascii")


def verify(url: URL, archive: Path) -> dict[str, int]:
    expected = archive.with_suffix(archive.suffix + ".sha256").read_text(encoding="ascii").strip()
    with archive.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != expected:
            raise ValueError("Backup checksum mismatch")
    name = f"anfilada_restore_{uuid4().hex}"
    target = url.set(database=name)
    environment = dict(os.environ)
    if url.password is not None:
        environment["PGPASSWORD"] = url.password
    maintenance = url._replace(password=None).render_as_string(hide_password=False)
    subprocess.run(
        ["createdb", f"--maintenance-db={maintenance}", name], env=environment, check=True
    )
    try:
        # pg_restore takes a database option, unlike pg_dump's final positional URL.
        connection = target._replace(password=None).render_as_string(hide_password=False)
        subprocess.run(
            [
                "pg_restore",
                "--exit-on-error",
                "--no-owner",
                "--no-privileges",
                f"--dbname={connection}",
                str(archive),
            ],
            env=environment,
            check=True,
        )
        engine = create_engine(target.set(drivername="postgresql+psycopg"))
        try:
            with engine.connect() as restored:
                if not {"user", "ledger_entry", "account_session", "alembic_version"} <= set(
                    inspect(restored).get_table_names()
                ):
                    raise RuntimeError("Restored application schema is incomplete")
                if MigrationContext.configure(restored).get_current_revision() is None:
                    raise RuntimeError("Restored migration version is missing")
                metadata = MetaData()
                metadata.reflect(restored)
                return {
                    name: int(restored.scalar(select(func.count()).select_from(table)) or 0)
                    for name, table in metadata.tables.items()
                }
        finally:
            engine.dispose()
    finally:
        # Only the fresh UUID-named database created above is ever removed.
        subprocess.run(
            ["dropdb", f"--maintenance-db={maintenance}", name], env=environment, check=True
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["backup", "verify"])
    parser.add_argument("archive", type=Path)
    parser.add_argument("--url-env", default="ANFILADA_DATABASE_URL")
    arguments = parser.parse_args()
    database = postgres_url(arguments.url_env)
    if arguments.action == "backup":
        backup(database, arguments.archive)
    else:
        verify(database, arguments.archive)
    print(f"{arguments.action}: OK")
