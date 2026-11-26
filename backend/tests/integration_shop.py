from concurrent.futures import ThreadPoolExecutor
from threading import Event

from sqlalchemy import Engine
from sqlalchemy.orm import Session

from anfilada.core.errors import InsufficientCoinsError
from anfilada.models.ledger import Currency, EventKind
from anfilada.models.user import User
from anfilada.services import ledger, shop


def test_concurrent_purchases_cannot_spend_the_same_coins(engine: Engine) -> None:
    with Session(engine) as setup:
        user = User(email="concurrent@example.org", display_name="Concurrent")
        setup.add(user)
        setup.flush()
        user_id = user.id
        for index in range(2):
            ledger.award(
                setup,
                user_id=user_id,
                kind=EventKind.HALL_CHECKIN_PHYSICAL,
                idempotency_key=f"earn-{index}",
            )
        setup.commit()
    entered, finished = Event(), Event()

    def second_purchase() -> str:
        with Session(engine) as second:
            other = second.get(User, user_id)
            assert other is not None
            entered.set()
            try:
                shop.purchase(second, user=other, item="vasily.scarf", idempotency_key="second-buy")
                second.commit()
                return "purchased"
            except InsufficientCoinsError:
                second.rollback()
                return "insufficient"
            finally:
                finished.set()

    with ThreadPoolExecutor(max_workers=1) as workers, Session(engine) as first:
        owner = first.get(User, user_id)
        assert owner is not None
        shop.purchase(first, user=owner, item="vasily.bow", idempotency_key="first-buy")
        future = workers.submit(second_purchase)
        try:
            assert entered.wait(3)
            assert not finished.wait(0.5), "Second purchase bypassed the wallet lock"
        finally:
            first.commit()
        assert future.result(timeout=5) == "insufficient"
    with Session(engine) as verified:
        assert ledger.balances(verified, user_id)[Currency.COINS] == 10
        assert shop.owned_items(verified, user_id) == {"vasily.bow"}
