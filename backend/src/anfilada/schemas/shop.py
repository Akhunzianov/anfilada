from pydantic import Field

from anfilada.schemas.common import ApiModel


class ShopItem(ApiModel):
    slug: str
    price: int
    owned: bool


class ShopResponse(ApiModel):
    items: list[ShopItem]
    equipped: str
    coins: int


class PurchaseRequest(ApiModel):
    item: str
    idempotency_key: str = Field(min_length=8, max_length=64)


class EquipRequest(ApiModel):
    item: str
