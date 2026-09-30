from fastapi import APIRouter
from sqlalchemy.orm import Session

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.models.ledger import Currency
from anfilada.models.user import User
from anfilada.schemas.shop import EquipRequest, PurchaseRequest, ShopItem, ShopResponse
from anfilada.services import ledger, shop

router = APIRouter(prefix="/shop", tags=["shop"])


def _state(session: Session, user: User) -> ShopResponse:
    owned = shop.owned_items(session, user.id)
    return ShopResponse(
        items=[
            ShopItem(slug=slug, price=price, owned=slug in owned)
            for slug, price in shop.CATALOGUE.items()
        ],
        equipped=user.equipped_skin,
        coins=ledger.balances(session, user.id)[Currency.COINS],
    )


@router.get("", response_model=ShopResponse)
def get_shop(user: CurrentUser, session: SessionDep) -> ShopResponse:
    return _state(session, user)


@router.post("/purchase", response_model=ShopResponse)
def purchase(body: PurchaseRequest, user: CurrentUser, session: SessionDep) -> ShopResponse:
    """The client names the item, never the price: what it costs is decided here."""
    shop.purchase(session, user=user, item=body.item, idempotency_key=body.idempotency_key)
    return _state(session, user)


@router.post("/equip", response_model=ShopResponse)
def equip(body: EquipRequest, user: CurrentUser, session: SessionDep) -> ShopResponse:
    shop.equip(session, user=user, item=body.item)
    return _state(session, user)
