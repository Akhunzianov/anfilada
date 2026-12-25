from fastapi import APIRouter
from sqlalchemy.orm import Session

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.models.ledger import Currency
from anfilada.models.user import User
from anfilada.schemas.profile import Balances, ProfileResponse, UpdateProfileRequest
from anfilada.services import ledger, visit

router = APIRouter(prefix="/profile", tags=["profile"])


def _response(session: Session, user: User) -> ProfileResponse:
    totals = ledger.balances(session, user.id)
    return ProfileResponse(
        id=user.id,
        email="" if user.email.startswith("guest:") else user.email,
        display_name=user.display_name,
        locale=user.locale,
        equipped_skin=user.equipped_skin,
        balances=Balances(xp=totals[Currency.XP], coins=totals[Currency.COINS]),
        halls_visited=len(visit.visited_hall_slugs(session, user.id)),
    )


@router.get("", response_model=ProfileResponse)
def get_profile(user: CurrentUser, session: SessionDep) -> ProfileResponse:
    return _response(session, user)


@router.patch("", response_model=ProfileResponse)
def update_profile(
    body: UpdateProfileRequest, user: CurrentUser, session: SessionDep
) -> ProfileResponse:
    user.display_name = body.display_name
    session.flush()
    return _response(session, user)
