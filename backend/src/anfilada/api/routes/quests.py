from fastapi import APIRouter

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.schemas.quest import SolvedQuestsResponse
from anfilada.services import quest

router = APIRouter(prefix="/quests", tags=["quests"])


@router.get("/solved", response_model=SolvedQuestsResponse)
def solved_quests(user: CurrentUser, session: SessionDep) -> SolvedQuestsResponse:
    """Quests are solved through POST /visits/sync, like check-ins, so they work offline."""
    return SolvedQuestsResponse(quest_ids=quest.solved_quest_ids(session, user.id))
