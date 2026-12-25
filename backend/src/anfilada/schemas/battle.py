from typing import Literal
from uuid import UUID

from pydantic import Field, model_validator

from anfilada.models.battle import BattleMode, BattleStatus, RoundKind
from anfilada.schemas.common import ApiModel, LocalisedText

BattleVariant = Literal["classic", "territory", "dates", "compare", "detail", "flash", "restore"]

# No score or XP field is accepted from the client: it sends what it answered, the
# server works out the points.


class CreateBattleRequest(ApiModel):
    course_slug: str
    mode: BattleMode
    variant: BattleVariant = "classic"

    @model_validator(mode="after")
    def territory_requires_live(self) -> "CreateBattleRequest":
        if self.variant == "territory" and self.mode is not BattleMode.LIVE:
            raise ValueError("Territory battles require live mode")
        return self


class AnswerRequest(ApiModel):
    round_index: int = Field(ge=0)
    value: int
    idempotency_key: str = Field(min_length=8, max_length=64)


class LiveAnswerMessage(ApiModel):
    type: Literal["answer"]
    round_index: int = Field(ge=0)
    value: int


class RoundAnswer(ApiModel):
    user_id: UUID
    value: int
    points: int


class RoundState(ApiModel):
    index: int
    variant: BattleVariant = "classic"
    gap: int | None = None
    tiles: list[int] | None = None
    kind: RoundKind
    prompt: LocalisedText
    options: list[LocalisedText] | None = None
    range_start: int | None = None
    range_end: int | None = None
    picture: str | None = None
    picture_choices: list[str] | None = None
    resolved: bool
    # Only once the round is resolved, so a player cannot pass the answer to the other.
    answer: int | None = None
    answers: list[RoundAnswer] | None = None
    # Who has answered, without their values, so the app can resume an async battle.
    answered_by: list[UUID]
    explanation: LocalisedText | None = None
    capture_owner: UUID | None = None


class TerritoryLocation(ApiModel):
    number: str
    title: LocalisedText
    x: int
    y: int
    w: int
    h: int


class PlayerState(ApiModel):
    user_id: UUID
    display_name: str
    score: int
    finished: bool


class RematchState(ApiModel):
    requested_by: UUID | None = None
    code: str | None = None


class BattleState(ApiModel):
    rematch: RematchState = Field(default_factory=RematchState)
    variant: BattleVariant = "classic"
    territory_locations: list[TerritoryLocation] = Field(default_factory=list)
    territory_owners: dict[str, UUID] = Field(default_factory=dict)
    code: str
    mode: BattleMode
    status: BattleStatus
    course_slug: str
    rounds: list[RoundState]
    players: list[PlayerState]
    me: UUID
    winner_user_id: UUID | None = None
    result: Literal["won", "lost", "draw"] | None = None
