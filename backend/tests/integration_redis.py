import hashlib
import json
from uuid import uuid4

import pytest
from fastapi import Request
from redis import Redis
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.core.rate_limit import auth_limit
from anfilada.core.redis import redis_client
from anfilada.models.ledger import EventKind
from anfilada.models.user import User
from anfilada.services import ledger
from anfilada.services.leaderboard import authoritative_scores, ranking


def test_ranking_uses_real_redis_and_recovers_after_cache_loss(
    session: Session, user: User
) -> None:
    cache = redis_client()
    rival = User(email="rival@example.org", display_name="Rival")
    session.add(rival)
    session.flush()
    ledger.award(session, user_id=rival.id, kind=EventKind.DUEL_WON, idempotency_key="rival")
    first = ranking(session, cache, user.id, 1)
    assert first.entries[0].display_name == "Rival"
    assert first.entries[0].xp == 60
    assert first.own.rank == 2
    scores = authoritative_scores(session)
    fingerprint = hashlib.sha256(json.dumps(scores, sort_keys=True).encode()).hexdigest()
    cache.delete(f"anfilada:leaderboard:{fingerprint}")
    assert ranking(session, cache, user.id, 1) == first
    ledger.award(session, user_id=user.id, kind=EventKind.COURSE_COMPLETED, idempotency_key="self")
    assert ranking(session, cache, user.id, 1).own.rank == 1


def test_redis_limits_auth_and_expires_keys(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(get_settings(), "env", "dev")
    address = uuid4().hex
    request = Request(
        {
            "type": "http",
            "path": "/auth/login",
            "method": "POST",
            "headers": [],
            "client": (address, 1234),
        }
    )
    for _ in range(20):
        assert auth_limit(request) is None
    response = auth_limit(request)
    assert response is not None and response.status_code == 429
    key = "anfilada:auth-limit:" + hashlib.sha256(address.encode()).hexdigest()
    assert 0 < redis_client().ttl(key) <= 60
    redis_client().delete(key)


def test_auth_fails_closed_when_redis_is_unavailable(monkeypatch: pytest.MonkeyPatch) -> None:
    from anfilada.core import rate_limit

    monkeypatch.setattr(get_settings(), "env", "dev")
    monkeypatch.setattr(
        rate_limit, "redis_client", lambda: Redis(port=1, socket_connect_timeout=0.1)
    )
    request = Request(
        {
            "type": "http",
            "path": "/auth/login",
            "method": "POST",
            "headers": [],
            "client": (uuid4().hex, 1234),
        }
    )
    response = auth_limit(request)
    assert response is not None and response.status_code == 503
