from sqlalchemy.orm import Session

from anfilada.models.ledger import Currency, EventKind
from anfilada.models.user import User
from anfilada.services import ledger


def test_award_adds_xp_and_coins(session: Session, user: User) -> None:
    ledger.award(
        session,
        user_id=user.id,
        kind=EventKind.HALL_CHECKIN_PHYSICAL,
        idempotency_key="key-aaaa-0001",
    )
    totals = ledger.balances(session, user.id)
    assert totals[Currency.XP] == 50
    assert totals[Currency.COINS] == 10


def test_replaying_the_same_idempotency_key_awards_once(session: Session, user: User) -> None:
    for _ in range(4):
        ledger.award(
            session,
            user_id=user.id,
            kind=EventKind.HALL_CHECKIN_PHYSICAL,
            idempotency_key="key-same-0001",
        )
    assert ledger.balances(session, user.id)[Currency.XP] == 50


def test_distinct_keys_accumulate(session: Session, user: User) -> None:
    ledger.award(
        session, user_id=user.id, kind=EventKind.EXERCISE_CORRECT, idempotency_key="key-aaaa-0002"
    )
    ledger.award(
        session, user_id=user.id, kind=EventKind.EXERCISE_CORRECT, idempotency_key="key-bbbb-0003"
    )
    assert ledger.balances(session, user.id)[Currency.XP] == 20


def test_virtual_checkin_is_worth_less_than_physical(session: Session, user: User) -> None:
    physical = ledger.AWARDS[EventKind.HALL_CHECKIN_PHYSICAL][Currency.XP]
    virtual = ledger.AWARDS[EventKind.HALL_CHECKIN_VIRTUAL][Currency.XP]
    assert virtual < physical


def test_spend_appends_a_negative_entry(session: Session, user: User) -> None:
    ledger.award(
        session, user_id=user.id, kind=EventKind.COURSE_COMPLETED, idempotency_key="key-done-0004"
    )
    ledger.spend(
        session,
        user_id=user.id,
        currency=Currency.COINS,
        amount=20,
        idempotency_key="key-hat-0005",
        subject="vasily.guard_cap",
    )
    assert ledger.balances(session, user.id)[Currency.COINS] == 30
