from typing import Any

from fastapi import APIRouter

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.services import adventure_game

router = APIRouter(prefix="/adventures", tags=["adventures"])


@router.get("/state")
def state(user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    return adventure_game.state(session, user.id)


@router.post("/sync")
def sync(
    body: adventure_game.AdventureBatch, user: CurrentUser, session: SessionDep
) -> dict[str, Any]:
    return adventure_game.sync(session, user.id, body.events)
