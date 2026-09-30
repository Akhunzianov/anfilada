from typing import Literal

from pydantic import BaseModel, ConfigDict

Locale = Literal["ru", "en"]


class ApiModel(BaseModel):
    model_config = ConfigDict(from_attributes=True, extra="forbid")


class LocalisedText(BaseModel):
    ru: str
    en: str

    def get(self, locale: Locale) -> str:
        return self.ru if locale == "ru" else self.en
