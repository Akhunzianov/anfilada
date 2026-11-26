from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class BilingualText(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    ru: str = Field(min_length=1, max_length=2000)
    en: str = Field(min_length=1, max_length=2000)


class QuestDraft(BaseModel):
    model_config = ConfigDict(extra="forbid")
    title: BilingualText
    intro: BilingualText
    mode: Literal["museum", "home"]
    task_ids: list[str] = Field(min_length=1, max_length=12)


class QuestEdit(QuestDraft):
    revision: int = Field(ge=1)
