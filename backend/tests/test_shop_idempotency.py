from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.models.ledger import Currency, EventKind
from anfilada.models.user import User
from anfilada.services import ledger


def test_purchase_key_cannot_acknowledge_a_different_outfit(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    for index in range(4):
        ledger.award(
            session,
            user_id=user.id,
            kind=EventKind.HALL_CHECKIN_PHYSICAL,
            idempotency_key=f"earn-{index}",
        )
    body = {"item": "vasily.bow", "idempotency_key": "purchase-same-key"}
    first = client.post("/shop/purchase", json=body, headers=auth_headers)
    assert first.status_code == 200
    repeated = client.post("/shop/purchase", json=body, headers=auth_headers)
    assert repeated.status_code == 200
    assert repeated.json()["coins"] == first.json()["coins"]
    conflicting = client.post(
        "/shop/purchase", json={**body, "item": "vasily.top_hat"}, headers=auth_headers
    )
    assert conflicting.status_code == 409
    assert conflicting.json()["code"] == "conflict"
    assert ledger.balances(session, user.id)[Currency.COINS] == 30


def test_reward_key_cannot_be_reused_for_a_purchase(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    ledger.award(
        session,
        user_id=user.id,
        kind=EventKind.HALL_CHECKIN_PHYSICAL,
        idempotency_key="reward-and-purchase",
    )
    result = client.post(
        "/shop/purchase",
        json={"item": "vasily.bow", "idempotency_key": "reward-and-purchase"},
        headers=auth_headers,
    )
    assert result.status_code == 409
    assert ledger.balances(session, user.id)[Currency.COINS] == 10
