import hashlib
import json
from typing import cast
from uuid import UUID

from redis import Redis
from sqlalchemy import and_, func, select
from sqlalchemy.orm import Session

from anfilada.models.ledger import Currency, LedgerEntry
from anfilada.models.user import User
from anfilada.schemas.leaderboard import LeaderboardEntry, LeaderboardResponse


def authoritative_scores(session: Session) -> dict[str, int]:
    rows = session.execute(
        select(User.id, func.coalesce(func.sum(LedgerEntry.amount), 0))
        .outerjoin(
            LedgerEntry, and_(LedgerEntry.user_id == User.id, LedgerEntry.currency == Currency.XP)
        )
        .group_by(User.id)
    )
    return {str(user_id): int(score) for user_id, score in rows}


def ranking(session: Session, cache: Redis, user_id: UUID, limit: int) -> LeaderboardResponse:
    scores = authoritative_scores(session)
    fingerprint = hashlib.sha256(json.dumps(scores, sort_keys=True).encode()).hexdigest()
    key = f"anfilada:leaderboard:{fingerprint}"
    # Content-addressed snapshots cannot publish stale scores over a newer snapshot.
    with cache.pipeline() as pipeline:
        pipeline.zadd(key, scores)
        pipeline.expire(key, 60)
        pipeline.zrevrange(key, 0, limit - 1, withscores=True)
        pipeline.zrevrank(key, str(user_id))
        results = pipeline.execute()
    top = cast(list[tuple[str, float]], results[2])
    own_rank = cast(int, results[3]) + 1
    ids = [UUID(member) for member, _ in top]
    names = dict(session.execute(select(User.id, User.display_name).where(User.id.in_(ids))).all())
    own_user = session.get(User, user_id)
    if own_user is None:
        raise ValueError("Ranking requires an existing account")
    return LeaderboardResponse(
        entries=[
            LeaderboardEntry(
                rank=index + 1,
                display_name=names[UUID(member)],
                xp=int(score),
                is_self=member == str(user_id),
            )
            for index, (member, score) in enumerate(top)
        ],
        own=LeaderboardEntry(
            rank=own_rank, display_name=own_user.display_name, xp=scores[str(user_id)], is_self=True
        ),
    )
