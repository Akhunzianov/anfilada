"""Importing every model module here is load-bearing.

`Base.metadata` only knows about mapped classes that have actually been imported, so a
model missing from this list is silently absent from `create_all` and from Alembic
autogenerate. Add new model modules here.
"""

from anfilada.models import (
    account,
    battle,
    content,
    ledger,
    organized,
    progress,
    quest,
    user,
    visit,
)

__all__ = [
    "account",
    "battle",
    "content",
    "ledger",
    "organized",
    "progress",
    "quest",
    "user",
    "visit",
]
