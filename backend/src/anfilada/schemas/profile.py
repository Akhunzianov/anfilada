from uuid import UUID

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
