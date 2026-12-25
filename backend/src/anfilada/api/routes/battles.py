from typing import Annotated

from anyio import from_thread
from fastapi import APIRouter, Depends, WebSocket, WebSocketDisconnect, status
from pydantic import ValidationError

from anfilada.api.deps import CurrentUser, SessionDep
from anfilada.core.errors import DomainError
from anfilada.db.base import utcnow
from anfilada.db.session import SessionFactory, get_session_factory
from anfilada.schemas.battle import (
    AnswerRequest,
    BattleState,
    CreateBattleRequest,
    LiveAnswerMessage,
    RematchState,
)
from anfilada.services import battle
from anfilada.services.battle_live import authorise, live_battles

router = APIRouter(prefix="/battles", tags=["battles"])

SessionFactoryDep = Annotated[SessionFactory, Depends(get_session_factory)]


@router.post("", response_model=BattleState, status_code=status.HTTP_201_CREATED)
def create_battle(body: CreateBattleRequest, user: CurrentUser, session: SessionDep) -> BattleState:
    created = battle.create_battle(
        session, user_id=user.id, course_slug=body.course_slug, mode=body.mode, variant=body.variant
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


@router.get("/{code}/rematch")
def rematch_status(code: str, user: CurrentUser, session: SessionDep) -> RematchState:
    return battle.rematch(session, code, user.id, "read")


@router.post("/{code}/rematch")
def request_rematch(code: str, user: CurrentUser, session: SessionDep) -> RematchState:
    return battle.rematch(session, code, user.id, "play")


@router.delete("/{code}/rematch")
def withdraw_rematch(code: str, user: CurrentUser, session: SessionDep) -> RematchState:
    return battle.rematch(session, code, user.id, "cancel")


@router.post("/{code}/join", response_model=BattleState)
def join_battle(code: str, user: CurrentUser, session: SessionDep) -> BattleState:
    joined = battle.join_battle(session, user_id=user.id, code=code)
    return battle.battle_state(session, joined, user.id)


@router.post("/{code}/cancel", response_model=BattleState)
def cancel_battle(code: str, user: CurrentUser, session: SessionDep) -> BattleState:
    """Calls off a battle nobody has joined yet, and tells a creator waiting live."""
    cancelled = battle.cancel_battle(session, user_id=user.id, code=code)
    session.commit()
    from_thread.run(live_battles.cancelled, cancelled.code)
    return battle.battle_state(session, cancelled, user.id)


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


@router.websocket("/{code}/live")
async def live(websocket: WebSocket, code: str, token: str, sessions: SessionFactoryDep) -> None:
    """Live battle. Browsers cannot set headers on a WebSocket, so the access token comes
    in the query string. Refusals close with 4000 + the HTTP status (4401, 4403, ...)."""
    code = code.upper()
    with sessions() as session:
        try:
            user_id = authorise(session, code, token)
        except DomainError as exc:
            await websocket.close(code=4000 + exc.status_code, reason=exc.code)
            return
    await websocket.accept()
    await live_battles.connect(code, user_id, websocket, sessions)
    try:
        while True:
            raw = await websocket.receive_text()
            try:
                message = LiveAnswerMessage.model_validate_json(raw)
            except ValidationError:
                await websocket.send_json({"type": "error", "code": "invalid_message"})
                continue
            await live_battles.answer(code, user_id, message.round_index, message.value, sessions)
    except WebSocketDisconnect:
        live_battles.disconnect(code, user_id, websocket)
