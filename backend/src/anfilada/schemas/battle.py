from typing import Literal
from uuid import UUID

from pydantic import Field

from anfilada.models.battle import BattleMode, BattleStatus, RoundKind
from anfilada.schemas.common import ApiModel, LocalisedText

# No score or XP field is accepted from the client: it sends what it answered, the
# server works out the points.


class CreateBattleRequest(ApiModel):
    course_slug: str
    mode: BattleMode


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
    kind: RoundKind
    prompt: LocalisedText
    options: list[LocalisedText] | None = None
    range_start: int | None = None
    range_end: int | None = None
    picture: str | None = None
    resolved: bool
    # Only once the round is resolved, so a player cannot pass the answer to the other.
    answer: int | None = None
    answers: list[RoundAnswer] | None = None
    # Who has answered, without their values, so the app can resume an async battle.
    answered_by: list[UUID]


class PlayerState(ApiModel):
    user_id: UUID
    display_name: str
    score: int
    finished: bool


class BattleState(ApiModel):
    code: str
    mode: BattleMode
    status: BattleStatus
    course_slug: str
    rounds: list[RoundState]
    players: list[PlayerState]
    me: UUID
    winner_user_id: UUID | None = None
    result: Literal["won", "lost", "draw"] | None = None
