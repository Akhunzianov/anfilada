from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

ProgressKind = Literal["photo", "copy", "mission", "panorama"]


class ProgressEntry(BaseModel):
    model_config = ConfigDict(extra="forbid")
    kind: ProgressKind
    target: str = Field(min_length=1, max_length=256)
    score: float = Field(ge=0, le=100, allow_inf_nan=False)


class ProgressInput(ProgressEntry):
    idempotency_key: UUID


class ProgressBatch(BaseModel):
    model_config = ConfigDict(extra="forbid")
    events: list[ProgressInput] = Field(max_length=100)


class ProgressResult(BaseModel):
    idempotency_key: UUID
    accepted: bool


class ProgressResponse(BaseModel):
    entries: list[ProgressEntry]


class ProgressSyncResponse(BaseModel):
    results: list[ProgressResult]
