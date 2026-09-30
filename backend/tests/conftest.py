import os
from collections.abc import Iterator

os.environ.setdefault("ANFILADA_ENV", "test")
os.environ.setdefault("ANFILADA_DATABASE_URL", "sqlite+pysqlite:///:memory:")

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy.pool import StaticPool

import anfilada.models  # noqa: F401  (registers every table with Base.metadata)
from anfilada.db.base import Base
from anfilada.db.session import get_session
from anfilada.main import app
from anfilada.models.content import CheckinQuestion, Course, Hall
from anfilada.models.user import User

# Tests run against a real SQLite database rather than a mocked session: mocked-DB tests
# pass while the schema is broken. CI additionally runs the suite against Postgres.


@pytest.fixture
def engine() -> Iterator[object]:
    eng = create_engine(
        "sqlite+pysqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )

    @event.listens_for(eng, "connect")
    def _fk_on(dbapi_conn: object, _: object) -> None:
        cur = dbapi_conn.cursor()  # type: ignore[attr-defined]
        cur.execute("PRAGMA foreign_keys=ON")
        cur.close()

    Base.metadata.create_all(eng)
    yield eng
    eng.dispose()


@pytest.fixture
def session(engine: object) -> Iterator[Session]:
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)  # type: ignore[arg-type]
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
def auth_headers(user: User) -> dict[str, str]:
    from anfilada.core.security import create_token

    return {"Authorization": f"Bearer {create_token(user.id, 'access')}"}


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
