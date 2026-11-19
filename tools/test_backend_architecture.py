from pathlib import Path

from check_backend_architecture import violations


def test_model_cannot_import_a_service() -> None:
    assert violations(Path("models/user.py"), "from anfilada.services import ledger")


def test_relative_import_cannot_bypass_layer_check() -> None:
    assert violations(Path("models/user.py"), "from ..services import ledger")
    assert violations(Path("models/user.py"), "from .. import services")


def test_schema_cannot_depend_on_database_or_orm() -> None:
    assert violations(Path("schemas/user.py"), "import anfilada.models.user")
    assert violations(Path("schemas/user.py"), "from anfilada.db import session")


def test_service_cannot_import_http_route() -> None:
    assert violations(
        Path("services/visit.py"), "from anfilada.api.routes import visits"
    )


def test_allowed_dependencies_and_local_imports() -> None:
    assert not violations(
        Path("api/routes/profile.py"), "from anfilada.services import ledger"
    )
    assert not violations(Path("models/user.py"), "from ..db.base import Base")
    assert violations(
        Path("models/user.py"),
        "def hidden():\n    from anfilada.services import ledger",
    )


def test_existing_enum_import_does_not_allow_orm_models() -> None:
    assert not violations(
        Path("schemas/battle.py"), "from anfilada.models.battle import BattleMode"
    )
    assert violations(
        Path("schemas/battle.py"), "from anfilada.models.battle import Battle"
    )
    assert violations(Path("schemas/battle.py"), "from anfilada.models.battle import *")
