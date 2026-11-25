import os
from collections.abc import Iterator
from pathlib import Path
from uuid import uuid4

os.environ.setdefault("ANFILADA_ENV", "test")
os.environ.setdefault("ANFILADA_DATABASE_URL", "sqlite+pysqlite:///:memory:")

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import Engine, create_engine, event
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.schema import CreateSchema, DropSchema

import anfilada.models  # noqa: F401  (registers every table with Base.metadata)
from anfilada.db.session import get_session
from anfilada.main import app
from anfilada.models.content import CheckinQuestion, Course, Hall
from anfilada.models.user import User

# Tests run against a real SQLite database rather than a mocked session: mocked-DB tests
# pass while the schema is broken. CI additionally runs the suite against Postgres.


@pytest.fixture
def engine() -> Iterator[Engine]:
    database_url = os.environ["ANFILADA_DATABASE_URL"]
    admin = create_engine(database_url)
    schema = None
    if admin.dialect.name == "postgresql":
        schema = f"test_{uuid4().hex}"
        with admin.begin() as connection:
            connection.execute(CreateSchema(schema))
        eng = create_engine(database_url, connect_args={"options": f"-csearch_path={schema}"})
    elif admin.dialect.name == "sqlite":
        eng = create_engine(
            database_url,
            connect_args={"check_same_thread": False},
            poolclass=StaticPool,
        )

        @event.listens_for(eng, "connect")
        def _fk_on(dbapi_conn: object, _: object) -> None:
            cur = dbapi_conn.cursor()  # type: ignore[attr-defined]
            cur.execute("PRAGMA foreign_keys=ON")
            cur.close()
    else:
        admin.dispose()
        raise ValueError("Tests support SQLite and PostgreSQL only")

    try:
        config = Config(str(Path(__file__).parents[1] / "alembic.ini"))
        with eng.begin() as connection:
            config.attributes["connection"] = connection
            command.upgrade(config, "head")
        yield eng
    finally:
        eng.dispose()
        if schema is not None:
            with admin.begin() as connection:
                connection.execute(DropSchema(schema, cascade=True))
        admin.dispose()


@pytest.fixture
def session(engine: Engine) -> Iterator[Session]:
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
    with factory() as s:
        yield s


@pytest.fixture
def client(session: Session) -> Iterator[TestClient]:
    def _override() -> Iterator[Session]:
        yield session

    app.dependency_overrides[get_session] = _override
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


@pytest.fixture
def user(session: Session) -> User:
    from anfilada.core.security import hash_password

    u = User(
        email="vasily@hermitage.spb.ru",
        display_name="Vasily",
        password_hash=hash_password("correct-horse-battery"),
    )
    session.add(u)
    session.flush()
    return u


@pytest.fixture
def auth_headers(user: User, session: Session) -> dict[str, str]:
    from anfilada.services.accounts import issue_session

    return {"Authorization": f"Bearer {issue_session(session, user.id).access_token}"}


@pytest.fixture
def course(session: Session) -> Course:
    c = Course(
        slug="hermitage.dutch-golden-age",
        place="hermitage",
        title_ru="Голландский золотой век",
        title_en="The Dutch Golden Age",
        summary_ru="Пять залов голландской живописи.",
        summary_en="Five halls of Dutch painting.",
        estimated_minutes=75,
    )
    hall = Hall(
        slug="hermitage.hall.254",
        course_slug=c.slug,
        position=1,
        number="254",
        title_ru="Зал Рембрандта",
        title_en="Rembrandt Room",
        blurb_ru="Крупнейшее собрание Рембрандта за пределами Нидерландов.",
        blurb_en="The largest Rembrandt holding outside the Netherlands.",
        source_url="https://hermitagemuseum.org/",
    )
    hall.checkin_questions = [
        CheckinQuestion(
            prompt_ru="Сколько окон на дальней стене?",
            prompt_en="How many windows are on the far wall?",
            answer="3",
        )
    ]
    c.halls = [hall]
    session.add(c)
    session.flush()
    return c
