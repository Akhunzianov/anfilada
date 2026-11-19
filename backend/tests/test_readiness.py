import pytest
from fastapi.testclient import TestClient
from redis import Redis


def test_readiness_fails_when_dependency_unavailable(
    client: TestClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(
        "anfilada.main.redis_client", lambda: Redis(port=1, socket_connect_timeout=0.1)
    )
    response = client.get("/ready")
    assert response.status_code == 503
    assert response.json() == {"status": "unavailable"}
