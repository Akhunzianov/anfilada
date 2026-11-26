import secrets
from typing import Any
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.core.errors import ConflictError, DomainError, NotFoundError
from anfilada.models.organized import OrganizedQuest, QuestEnrollment, QuestRelease
from anfilada.models.user import User
from anfilada.schemas.organized import QuestDraft, QuestEdit
from anfilada.services import adventure_game


class OrganizerRequiredError(DomainError):
    status_code = 403
    code = "organizer_required"


class InvalidQuestError(DomainError):
    status_code = 422
    code = "invalid_quest"


def authorized(user: User) -> None:
    if user.id not in get_settings().organizer_user_ids:
        raise OrganizerRequiredError("Organizer access required")


def validate(body: QuestDraft) -> None:
    tasks = {task["id"]: task for task in adventure_game.catalogue()["tasks"]}
    seen: set[str] = set()
    for task_id in body.task_ids:
        task = tasks.get(task_id)
        if task is None or task_id in seen or task["mode"] != body.mode:
            raise InvalidQuestError("Unknown, duplicate or wrong-mode task")
        if not set(task.get("requires", [])) <= seen:
            raise InvalidQuestError("Prerequisite tasks must appear earlier in this quest")
        seen.add(task_id)


def owned(session: Session, user: User, quest_id: UUID) -> OrganizedQuest:
    authorized(user)
    quest = session.scalar(
        select(OrganizedQuest).where(OrganizedQuest.id == quest_id).with_for_update()
    )
    if quest is None or quest.owner_id != user.id:
        raise NotFoundError("Quest not found")
    return quest


def document(quest: OrganizedQuest) -> dict[str, Any]:
    return {"id": str(quest.id), "revision": quest.revision, **quest.draft}


def save(
    session: Session, user: User, body: QuestDraft, quest_id: UUID | None = None
) -> dict[str, Any]:
    authorized(user)
    validate(body)
    data = body.model_dump(exclude={"revision"})
    if quest_id is None:
        quest = OrganizedQuest(owner_id=user.id, draft=data)
        session.add(quest)
    else:
        quest = owned(session, user, quest_id)
        if not isinstance(body, QuestEdit) or body.revision != quest.revision:
            raise ConflictError("Draft changed; reload before editing")
        if quest.draft != data:
            quest.draft = data
            quest.revision += 1
    session.flush()
    return document(quest)


def publish(session: Session, user: User, quest_id: UUID) -> dict[str, Any]:
    quest = owned(session, user, quest_id)
    validate(QuestDraft.model_validate(quest.draft))
    release = session.scalar(
        select(QuestRelease).where(
            QuestRelease.quest_id == quest.id, QuestRelease.revision == quest.revision
        )
    )
    if release is None:
        release = QuestRelease(
            code=secrets.token_hex(16),
            quest_id=quest.id,
            revision=quest.revision,
            snapshot={**quest.draft, "catalogue": adventure_game.catalogue()},
        )
        session.add(release)
        session.flush()
    return {"code": release.code, "revision": release.revision}


def enrollment(
    session: Session, user: User, code: str, join: bool = False
) -> tuple[QuestRelease, QuestEnrollment]:
    session.scalar(select(User.id).where(User.id == user.id).with_for_update())
    release = session.get(QuestRelease, code)
    if release is None:
        raise NotFoundError("Invitation not found")
    entry = session.get(QuestEnrollment, (code, user.id))
    if entry is None:
        if not join:
            raise NotFoundError("Join this quest first")
        entry = QuestEnrollment(code=code, user_id=user.id, completed=[])
        session.add(entry)
        session.flush()
    return release, entry


def join(session: Session, user: User, code: str) -> dict[str, Any]:
    release, entry = enrollment(session, user, code, True)
    return {"code": code, "snapshot": release.snapshot, "completed": entry.completed}


def sync(
    session: Session, user: User, code: str, batch: adventure_game.AdventureBatch
) -> dict[str, Any]:
    release, entry = enrollment(session, user, code)
    task_ids = release.snapshot["task_ids"]
    results = []
    for event in batch.events:
        position = len(entry.completed)
        allowed = event.task_id in entry.completed or (
            position < len(task_ids) and event.task_id == task_ids[position]
        )
        accepted = False
        if allowed:
            response = adventure_game.sync(session, user.id, [event], release.snapshot["catalogue"])
            accepted = response["results"][0]["accepted"]
            if accepted and event.task_id not in entry.completed:
                entry.completed = [*entry.completed, event.task_id]
                session.flush()
        results.append({"idempotency_key": str(event.idempotency_key), "accepted": accepted})
    return {
        **adventure_game.state(session, user.id),
        "completed": entry.completed,
        "results": results,
    }


def results(session: Session, user: User, quest_id: UUID) -> dict[str, Any]:
    owned(session, user, quest_id)
    releases = []
    for release in session.scalars(
        select(QuestRelease)
        .where(QuestRelease.quest_id == quest_id)
        .order_by(QuestRelease.revision)
    ):
        entries = list(
            session.scalars(select(QuestEnrollment).where(QuestEnrollment.code == release.code))
        )
        releases.append(
            {
                "code": release.code,
                "revision": release.revision,
                "joined": len(entries),
                "started": sum(bool(entry.completed) for entry in entries),
                "finished": sum(
                    len(entry.completed) == len(release.snapshot["task_ids"]) for entry in entries
                ),
            }
        )
    return {"releases": releases}
