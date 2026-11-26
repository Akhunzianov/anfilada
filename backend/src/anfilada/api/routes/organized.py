from typing import Any
from uuid import UUID

from fastapi import APIRouter
from sqlalchemy import select

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.models.organized import OrganizedQuest
from anfilada.schemas.organized import QuestDraft, QuestEdit
from anfilada.services import adventure_game, organized

router = APIRouter(tags=["organizer"])


@router.get("/organizer/quests")
def listing(user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    organized.authorized(user)
    return {
        "quests": [
            organized.document(quest)
            for quest in session.scalars(
                select(OrganizedQuest).where(OrganizedQuest.owner_id == user.id)
            )
        ]
    }


@router.post("/organizer/quests")
def create(body: QuestDraft, user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    return organized.save(session, user, body)


@router.put("/organizer/quests/{quest_id}")
def edit(quest_id: UUID, body: QuestEdit, user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    return organized.save(session, user, body, quest_id)


@router.post("/organizer/quests/{quest_id}/publish")
def publish(quest_id: UUID, user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    return organized.publish(session, user, quest_id)


@router.get("/organizer/quests/{quest_id}/results")
def results(quest_id: UUID, user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    return organized.results(session, user, quest_id)


@router.post("/organized/{code}/join")
def join(code: str, user: CurrentUser, session: SessionDep) -> dict[str, Any]:
    return organized.join(session, user, code)


@router.post("/organized/{code}/sync")
def sync(
    code: str, body: adventure_game.AdventureBatch, user: CurrentUser, session: SessionDep
) -> dict[str, Any]:
    return organized.sync(session, user, code, body)
