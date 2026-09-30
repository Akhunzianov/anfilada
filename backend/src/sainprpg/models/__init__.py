"""Importing every model module here is load-bearing.

`Base.metadata` only knows about mapped classes that have actually been imported, so a
model missing from this list is silently absent from `create_all` and from Alembic
autogenerate. Add new model modules here.
"""

from sainprpg.models import content, ledger, user, visit

__all__ = ["content", "ledger", "user", "visit"]
