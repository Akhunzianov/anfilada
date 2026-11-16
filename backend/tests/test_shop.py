from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

from anfilada.models.ledger import Currency, EventKind
from anfilada.models.user import User
from anfilada.services import ledger


def _earn_coins(session: Session, user: User, checkins: int) -> None:
    """Each physical check-in pays 10 coins."""
    for i in range(checkins):
        ledger.award(
            session,
            user_id=user.id,
            kind=EventKind.HALL_CHECKIN_PHYSICAL,
            idempotency_key=f"key-earn-{i:04d}",
        )


def _buy(client: TestClient, headers: dict[str, str], item: str, key: str) -> object:
    return client.post(
        "/shop/purchase", json={"item": item, "idempotency_key": key}, headers=headers
    )


def test_catalogue_lists_every_item_as_not_owned(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    body = client.get("/shop", headers=auth_headers).json()
    assert {i["slug"] for i in body["items"]} == {
        "vasily.bow",
        "vasily.top_hat",
        "vasily.crown",
        "vasily.scarf",
        "vasily.beret",
        "vasily.detective",
        "vasily.astronaut",
        "vasily.royal",
    }
    assert not any(i["owned"] for i in body["items"])
    assert body["equipped"] == "vasily.default"
    assert body["coins"] == 0


def test_buying_spends_coins_and_marks_the_item_owned(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    _earn_coins(session, user, 2)

    r = _buy(client, auth_headers, "vasily.bow", "key-buy-0001")

    assert r.status_code == 200
    body = r.json()
    assert body["coins"] == 20 - 10
    assert {i["slug"]: i["owned"] for i in body["items"]}["vasily.bow"] is True
    assert ledger.balances(session, user.id)[Currency.COINS] == 10


def test_buying_without_enough_coins_is_refused_and_spends_nothing(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    _earn_coins(session, user, 1)

    r = _buy(client, auth_headers, "vasily.crown", "key-buy-0002")

    assert r.status_code == 409
    assert r.json()["code"] == "insufficient_coins"
    assert ledger.balances(session, user.id)[Currency.COINS] == 10


def test_replaying_a_purchase_charges_once(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    _earn_coins(session, user, 3)

    for _ in range(3):
        assert _buy(client, auth_headers, "vasily.bow", "key-buy-0003").status_code == 200

    assert ledger.balances(session, user.id)[Currency.COINS] == 30 - 10


def test_an_owned_item_cannot_be_bought_again(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    _earn_coins(session, user, 3)
    _buy(client, auth_headers, "vasily.bow", "key-buy-0004")

    r = _buy(client, auth_headers, "vasily.bow", "key-buy-0005")

    assert r.status_code == 409
    assert ledger.balances(session, user.id)[Currency.COINS] == 20


def test_unknown_item_is_not_found(client: TestClient, auth_headers: dict[str, str]) -> None:
    assert _buy(client, auth_headers, "vasily.jetpack", "key-buy-0006").status_code == 404


def test_equipping_an_owned_item_shows_on_the_profile(
    client: TestClient, session: Session, user: User, auth_headers: dict[str, str]
) -> None:
    _earn_coins(session, user, 1)
    _buy(client, auth_headers, "vasily.bow", "key-buy-0007")

    r = client.post("/shop/equip", json={"item": "vasily.bow"}, headers=auth_headers)

    assert r.status_code == 200
    assert r.json()["equipped"] == "vasily.bow"
    assert client.get("/profile", headers=auth_headers).json()["equipped_skin"] == ("vasily.bow")


def test_an_item_not_owned_cannot_be_equipped(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    r = client.post("/shop/equip", json={"item": "vasily.crown"}, headers=auth_headers)
    assert r.status_code == 409
    assert r.json()["code"] == "item_not_owned"


def test_the_default_look_can_always_be_equipped(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    r = client.post("/shop/equip", json={"item": "vasily.default"}, headers=auth_headers)
    assert r.status_code == 200
