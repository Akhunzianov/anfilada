from fastapi import APIRouter

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.schemas.progress import ProgressBatch, ProgressResponse, ProgressSyncResponse
from anfilada.services import progress

router = APIRouter(prefix="/progress", tags=["progress"])


@router.get("", response_model=ProgressResponse)
def get_progress(user: CurrentUser, session: SessionDep) -> ProgressResponse:
    return ProgressResponse(entries=progress.entries(session, user.id))


@router.post("/sync", response_model=ProgressSyncResponse)
def sync_progress(
    body: ProgressBatch, user: CurrentUser, session: SessionDep
) -> ProgressSyncResponse:
    return ProgressSyncResponse(results=progress.sync(session, user.id, body.events))
