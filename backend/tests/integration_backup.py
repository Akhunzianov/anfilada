import importlib.util
import os
import subprocess
from pathlib import Path
from uuid import uuid4

from sqlalchemy import create_engine
from sqlalchemy.engine import make_url
from sqlalchemy.orm import Session

from anfilada.db.migrate import upgrade_database
from anfilada.models.ledger import EventKind
from anfilada.models.user import User
from anfilada.services.ledger import award


def test_backup_restores_users_and_append_only_rewards(tmp_path: Path) -> None:
    spec = importlib.util.spec_from_file_location(
        "backup_tool", Path(__file__).parents[2] / "tools/database_backup.py"
    )
    assert spec is not None and spec.loader is not None
    backup_tool = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(backup_tool)
    admin = make_url(os.environ["ANFILADA_DATABASE_URL"]).set(drivername="postgresql")
    name = f"anfilada_backup_{uuid4().hex}"
    environment = dict(os.environ, PGPASSWORD=admin.password or "")
    maintenance = admin._replace(password=None).render_as_string(hide_password=False)
    subprocess.run(
        ["createdb", f"--maintenance-db={maintenance}", name], env=environment, check=True
    )
    source = admin.set(database=name)
    engine = create_engine(source.set(drivername="postgresql+psycopg"))
    try:
        upgrade_database(engine)
        with Session(engine) as session:
            user = User(email="backup@example.org", display_name="Backup")
            session.add(user)
            session.flush()
            award(session, user_id=user.id, kind=EventKind.QUEST_SOLVED, idempotency_key="once")
            session.commit()
        archive = tmp_path / "database.dump"
        backup_tool.backup(source, archive)
        counts = backup_tool.verify(admin, archive)
        assert counts["user"] == 1
        assert counts["ledger_entry"] == 2
    finally:
        engine.dispose()
        subprocess.run(
            ["dropdb", f"--maintenance-db={maintenance}", name], env=environment, check=True
        )
