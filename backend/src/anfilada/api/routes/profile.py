from fastapi import APIRouter

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.models.ledger import Currency
from anfilada.schemas.profile import Balances, ProfileResponse
from anfilada.services import ledger, visit

router = APIRouter(prefix="/profile", tags=["profile"])


@router.get("", response_model=ProfileResponse)
def get_profile(user: CurrentUser, session: SessionDep) -> ProfileResponse:
    totals = ledger.balances(session, user.id)
    return ProfileResponse(
        id=user.id,
        email=user.email,
        display_name=user.display_name,
        locale=user.locale,
        equipped_skin=user.equipped_skin,
        balances=Balances(xp=totals[Currency.XP], coins=totals[Currency.COINS]),
        halls_visited=len(visit.visited_hall_slugs(session, user.id)),
    )
