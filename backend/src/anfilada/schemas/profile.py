from uuid import UUID

from pydantic import ConfigDict, Field

from anfilada.schemas.common import ApiModel


class Balances(ApiModel):
    xp: int
    coins: int


class ProfileResponse(ApiModel):
    id: UUID
    email: str
    display_name: str
    locale: str
    equipped_skin: str
    balances: Balances
    halls_visited: int


class UpdateProfileRequest(ApiModel):
    # Trimmed before the length check, so "   " is rejected as empty.
    model_config = ConfigDict(str_strip_whitespace=True)

    display_name: str = Field(min_length=1, max_length=64)
