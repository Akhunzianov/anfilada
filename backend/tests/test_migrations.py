from pathlib import Path

import pytest
from alembic import command
from alembic.autogenerate import compare_metadata
from alembic.config import Config
from alembic.migration import MigrationContext
from sqlalchemy import Engine, inspect, select
from sqlalchemy.orm import Session

from anfilada.db.base import Base
from anfilada.models.user import User


def test_session_migration_preserves_baseline_accounts(engine: Engine) -> None:
    config = Config(str(Path(__file__).parents[1] / "alembic.ini"))
    with engine.begin() as connection:
        config.attributes["connection"] = connection
        command.downgrade(config, "0001")
        with Session(bind=connection) as session:
            user = User(email="baseline@example.org", display_name="Baseline")
            session.add(user)
            session.flush()
            user_id = user.id
        command.upgrade(config, "head")
        assert connection.scalar(select(User.display_name).where(User.id == user_id)) == "Baseline"
        assert compare_metadata(MigrationContext.configure(connection), Base.metadata) == []


def test_migrations_round_trip_and_preserve_data(engine: Engine) -> None:
    config = Config(str(Path(__file__).parents[1] / "alembic.ini"))
    with engine.begin() as connection:
        config.attributes["connection"] = connection
        command.downgrade(config, "base")
        assert set(inspect(connection).get_table_names()) <= {"alembic_version"}
        command.upgrade(config, "head")
        assert set(Base.metadata.tables) <= set(inspect(connection).get_table_names())
        assert compare_metadata(MigrationContext.configure(connection), Base.metadata) == []
        with Session(bind=connection) as session:
            user = User(email="migration@example.com", display_name="Migration")
            session.add(user)
            session.flush()
            user_id = user.id
        command.upgrade(config, "head")
        assert connection.scalar(select(User.display_name).where(User.id == user_id)) == "Migration"


def test_fixture_uses_requested_engine(engine: Engine) -> None:
    import os

    from sqlalchemy.engine import make_url

    requested = make_url(os.environ["ANFILADA_DATABASE_URL"])
    assert engine.dialect.name == requested.get_backend_name()


def test_legacy_adoption_after_baseline_requires_a_reviewed_plan(engine: Engine) -> None:
    from anfilada.db.migrate import upgrade_database

    with engine.begin() as connection:
        Base.metadata.drop_all(connection)
        from sqlalchemy import MetaData, Table

        version = Table("alembic_version", MetaData(), autoload_with=connection)
        version.drop(connection)
        Base.metadata.create_all(connection)
        with Session(bind=connection) as session:
            session.add(User(email="legacy@example.com", display_name="Legacy"))
            session.flush()
    with pytest.raises(RuntimeError, match="adopt-existing"):
        upgrade_database(engine)
    with pytest.raises(RuntimeError, match="reviewed migration plan"):
        upgrade_database(engine, adopt_existing=True)
    with engine.connect() as connection:
        assert connection.scalar(select(User.display_name)) == "Legacy"


def test_legacy_schema_drift_is_rejected(engine: Engine) -> None:
    from sqlalchemy import Column, Integer, MetaData, Table

    from anfilada.db.migrate import upgrade_database

    with engine.begin() as connection:
        Table("alembic_version", MetaData(), autoload_with=connection).drop(connection)
        Table("unexpected", MetaData(), Column("id", Integer, primary_key=True)).create(connection)
    with pytest.raises(RuntimeError, match="schema"):
        upgrade_database(engine, adopt_existing=True)
    with engine.connect() as connection:
        tables = inspect(connection).get_table_names()
        assert "alembic_version" not in tables
        assert "unexpected" in tables
