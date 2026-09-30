from datetime import datetime

from pydantic import Field

from anfilada.models.visit import VisitMode
from anfilada.schemas.common import ApiModel

# Deliberately no XP field anywhere in this module: the client reports what happened,
# the server decides what it is worth. See ADR 0003.


class CheckinEvent(ApiModel):
    hall_slug: str
    mode: VisitMode
    answer: str | None = None
    occurred_at: datetime
    idempotency_key: str = Field(min_length=8, max_length=64)


class SyncRequest(ApiModel):
    """A batch flushed from the client's offline outbox. Must be safe to replay."""

    events: list[CheckinEvent] = Field(max_length=200)


class EventResult(ApiModel):
    idempotency_key: str
    accepted: bool
    code: str | None = None


class SyncResponse(ApiModel):
    """Per-event results so the client knows exactly what to drop from its outbox.
    One bad event never fails the whole batch."""

    results: list[EventResult]
    xp: int
    coins: int
