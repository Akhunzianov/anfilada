from typing import Annotated

from fastapi import APIRouter, HTTPException, Query
from redis.exceptions import RedisError

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.core.redis import redis_client
from anfilada.schemas.leaderboard import LeaderboardResponse
from anfilada.services.leaderboard import ranking

router = APIRouter(prefix="/leaderboard", tags=["leaderboard"])


@router.get("", response_model=LeaderboardResponse)
def get_leaderboard(
    user: CurrentUser, session: SessionDep, limit: Annotated[int, Query(ge=1, le=100)] = 20
) -> LeaderboardResponse:
    try:
        return ranking(session, redis_client(), user.id, limit)
    except RedisError as exc:
        raise HTTPException(503, detail="Leaderboard temporarily unavailable") from exc
