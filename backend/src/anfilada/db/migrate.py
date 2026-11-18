"""Apply migrations; legacy create_all databases require explicit adoption."""

import argparse
from pathlib import Path

from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.config import Config
from alembic.migration import MigrationContext
from alembic.script import ScriptDirectory
from sqlalchemy import Engine, inspect

import anfilada.models  # noqa: F401
from anfilada.db.base import Base


def upgrade_database(engine: Engine, *, adopt_existing: bool = False) -> None:
    config = Config(str(Path(__file__).resolve().parents[3] / "alembic.ini"))
    with engine.begin() as connection:
        config.attributes["connection"] = connection
        tables = inspect(connection).get_table_names()
        if tables and "alembic_version" not in tables:
            if not adopt_existing:
                raise RuntimeError("Legacy database: back up and use --adopt-existing explicitly")
            # Adoption is only defined for the initial, exactly matching schema.
            if ScriptDirectory.from_config(config).get_current_head() != "0001":
                raise RuntimeError("Legacy schema requires a reviewed migration plan")
            if compare_metadata(MigrationContext.configure(connection), Base.metadata):
                raise RuntimeError("Legacy schema differs from the baseline; adoption refused")
            command.stamp(config, "0001")
        command.upgrade(config, "head")


def main() -> None:
    from anfilada.db.session import engine

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adopt-existing", action="store_true")
    arguments = parser.parse_args()
    upgrade_database(engine, adopt_existing=arguments.adopt_existing)


if __name__ == "__main__":
    main()
