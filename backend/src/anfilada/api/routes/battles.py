from fastapi import APIRouter, status

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.db.base import utcnow
from anfilada.schemas.battle import AnswerRequest, BattleState, CreateBattleRequest
from anfilada.services import battle

router = APIRouter(prefix="/battles", tags=["battles"])


@router.post("", response_model=BattleState, status_code=status.HTTP_201_CREATED)
def create_battle(body: CreateBattleRequest, user: CurrentUser, session: SessionDep) -> BattleState:
    created = battle.create_battle(
        session, user_id=user.id, course_slug=body.course_slug, mode=body.mode
    )
    return battle.battle_state(session, created, user.id)


@router.get("", response_model=list[BattleState])
def my_battles(user: CurrentUser, session: SessionDep) -> list[BattleState]:
    return [
        battle.battle_state(session, b, user.id) for b in battle.recent_battles(session, user.id)
    ]


@router.get("/{code}", response_model=BattleState)
def get_battle(code: str, user: CurrentUser, session: SessionDep) -> BattleState:
    return battle.battle_state(session, battle.find_battle(session, code), user.id)


@router.post("/{code}/join", response_model=BattleState)
def join_battle(code: str, user: CurrentUser, session: SessionDep) -> BattleState:
    joined = battle.join_battle(session, user_id=user.id, code=code)
    return battle.battle_state(session, joined, user.id)


@router.post("/{code}/answers", response_model=BattleState)
def answer(code: str, body: AnswerRequest, user: CurrentUser, session: SessionDep) -> BattleState:
    """Async battles only; live answers arrive over the WebSocket. Safe to replay."""
    answered = battle.answer_async(
        session,
        user_id=user.id,
        code=code,
        round_index=body.round_index,
        value=body.value,
        idempotency_key=body.idempotency_key,
        now=utcnow(),
    )
    return battle.battle_state(session, answered, user.id)
