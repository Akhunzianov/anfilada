from sqlalchemy.orm import Session

from anfilada.models.ledger import EventKind
from anfilada.models.user import User
from anfilada.services import ledger


def test_scores_derive_from_ledger_and_duplicate_awards_count_once(
    session: Session, user: User
) -> None:
    from anfilada.services.leaderboard import authoritative_scores

    for _ in range(2):
        ledger.award(session, user_id=user.id, kind=EventKind.QUEST_SOLVED, idempotency_key="once")
    assert authoritative_scores(session) == {str(user.id): 25}


def test_zero_xp_users_are_included(session: Session, user: User) -> None:
    from anfilada.services.leaderboard import authoritative_scores

    assert authoritative_scores(session) == {str(user.id): 0}
