from datetime import datetime
from typing import Annotated, Literal

from pydantic import Discriminator, Field, Tag

from anfilada.models.visit import VisitMode
from anfilada.schemas.common import ApiModel

# Deliberately no XP field anywhere in this module: the client reports what happened,
# the server decides what it is worth. See ADR 0003.


class CheckinEvent(ApiModel):
    kind: Literal["checkin"] = "checkin"
    hall_slug: str
    mode: VisitMode
    answer: str | None = None
    occurred_at: datetime
    idempotency_key: str = Field(min_length=8, max_length=64)


class QuestEvent(ApiModel):
    kind: Literal["quest"]
    quest_id: str
    answer_index: int = Field(ge=0, le=3)
    occurred_at: datetime
    idempotency_key: str = Field(min_length=8, max_length=64)


def _event_kind(event: object) -> str:
    # Check-ins predate the `kind` field, so an event without one is a check-in.
    if isinstance(event, dict):
        return str(event.get("kind", "checkin"))
    return str(getattr(event, "kind", "checkin"))


SyncEvent = Annotated[
    Annotated[CheckinEvent, Tag("checkin")] | Annotated[QuestEvent, Tag("quest")],
    Discriminator(_event_kind),
]


class SyncRequest(ApiModel):
    """A batch flushed from the client's offline outbox. Must be safe to replay."""

    events: list[SyncEvent] = Field(max_length=200)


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
