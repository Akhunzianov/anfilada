"""Live battles: both players connected over a WebSocket, playing the same timed round.

Rooms and connections are kept in this process's memory, which is enough for a single
API process. Running more than one instance needs the rooms to fan out over Redis
pub/sub instead, because the two players may be connected to different instances.

Database work is synchronous and done between awaits, one short session per step, so
two coroutines never interleave inside a transaction.
"""

import asyncio
import contextlib
import logging
import math
from dataclasses import dataclass, field
from typing import Any
from uuid import UUID

from fastapi import WebSocket, WebSocketDisconnect
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.core.errors import AuthError, BattleWrongModeError, DomainError
from anfilada.db.base import utcnow
from anfilada.db.session import SessionFactory
from anfilada.models.battle import Battle, BattleMode, BattleStatus
from anfilada.models.user import User
from anfilada.services import battle as battles
from anfilada.services import territory
from anfilada.services.accounts import session_from_token

logger = logging.getLogger(__name__)

_ROUND_FIELDS_HIDDEN_WHILE_PLAYING = {
    "resolved",
    "answer",
    "answers",
    "answered_by",
    "explanation",
    "capture_owner",
}


def authorise(session: Session, code: str, token: str) -> UUID:
    """Who is connecting, checked before the socket is accepted."""
    user_id = session_from_token(session, token).user_id
    if session.get(User, user_id) is None:
        raise AuthError("Token refers to a user that no longer exists")
    battle = battles.find_battle(session, code)
    if battle.mode is not BattleMode.LIVE:
        raise BattleWrongModeError("This battle is not a live one")
    battles.find_player(battle, user_id)
    return user_id


def _state_message(session: Session, battle: Battle, viewer_id: UUID, kind: str) -> dict[str, Any]:
    state = battles.battle_state(session, battle, viewer_id)
    return {"type": kind, **state.model_dump(mode="json")}


@dataclass
class _Room:
    connections: dict[UUID, WebSocket] = field(default_factory=dict)
    runner: asyncio.Task[None] | None = None
    everyone_answered: asyncio.Event = field(default_factory=asyncio.Event)


class LiveBattles:
    def __init__(self) -> None:
        self._rooms: dict[str, _Room] = {}

    async def connect(
        self, code: str, user_id: UUID, websocket: WebSocket, sessions: SessionFactory
    ) -> None:
        room = self._rooms.setdefault(code, _Room())
        room.connections[user_id] = websocket
        with sessions() as session:
            battle = battles.find_battle(session, code)
            states = {
                viewer: _state_message(session, battle, viewer, "state")
                for viewer in room.connections
            }
            ready = (
                battle.status is BattleStatus.ACTIVE
                and len(room.connections) == battles.MAX_PLAYERS
            )
            current = next(
                (
                    rnd
                    for rnd in battle.rounds
                    if rnd.started_at is not None and rnd.resolved_at is None
                ),
                None,
            )
            resumed = None
            if current is not None and battle.status is BattleStatus.ACTIVE:
                assert current.started_at is not None
                elapsed = (utcnow() - battles.as_utc(current.started_at)).total_seconds()
                remaining = max(0, get_settings().battle_round_seconds - elapsed)
                question = battles.round_state(battle, current).model_dump(
                    mode="json", exclude=_ROUND_FIELDS_HIDDEN_WHILE_PLAYING
                )
                resumed = {
                    "type": "round",
                    **question,
                    "preview_ms": max(0, 3000 - int(elapsed * 1000))
                    if question["variant"] == "flash"
                    else 0,
                    "deadline_ms": int(remaining * 1000),
                    "answered": any(
                        answer.user_id == user_id and answer.round_index == current.index
                        for answer in battle.answers
                    ),
                }
        await self._send_each(room, states)
        if resumed is not None:
            await self._send(room, user_id, resumed)
        if ready and room.runner is None:
            room.runner = asyncio.create_task(self._run(code, room, sessions))

    def disconnect(self, code: str, user_id: UUID, websocket: WebSocket) -> None:
        room = self._rooms.get(code)
        if room is None or room.connections.get(user_id) is not websocket:
            return
        del room.connections[user_id]
        if not room.connections and room.runner is None:
            del self._rooms[code]

    async def answer(
        self, code: str, user_id: UUID, round_index: int, value: int, sessions: SessionFactory
    ) -> None:
        room = self._rooms.get(code)
        with sessions() as session:
            battle = battles.find_battle(session, code)
            try:
                battles.record_answer(
                    session,
                    battle,
                    user_id=user_id,
                    round_index=round_index,
                    value=value,
                    idempotency_key=None,
                    now=utcnow(),
                )
            except DomainError as exc:
                # record_answer validates before it changes anything, so nothing to undo.
                error: str | None = exc.code
            else:
                session.commit()
                error = None
            everyone = battles.everyone_answered(battle, round_index)
        if error is not None:
            if room is not None and user_id in room.connections:
                await self._send(room, user_id, {"type": "error", "code": error})
        elif everyone and room is not None:
            room.everyone_answered.set()

    async def _run(self, code: str, room: _Room, sessions: SessionFactory) -> None:
        settings = get_settings()
        try:
            for seconds in range(math.ceil(settings.battle_countdown_seconds), 0, -1):
                await self._broadcast(room, {"type": "countdown", "seconds": seconds})
                await asyncio.sleep(settings.battle_tick_seconds)
            with sessions() as session:
                battle = battles.find_battle(session, code)
                pending = [r.index for r in battle.rounds if r.resolved_at is None]
            for index in pending:
                await self._play_round(code, index, room, sessions)
            with sessions() as session:
                battle = battles.find_battle(session, code)
                finals = {
                    viewer: _state_message(session, battle, viewer, "finished")
                    for viewer in room.connections
                }
            await self._send_each(room, finals)
        except Exception:
            logger.exception("Live battle %s stopped unexpectedly", code)
        finally:
            self._rooms.pop(code, None)

    async def _play_round(
        self, code: str, index: int, room: _Room, sessions: SessionFactory
    ) -> None:
        round_seconds = get_settings().battle_round_seconds
        room.everyone_answered.clear()
        with sessions() as session:
            battle = battles.find_battle(session, code)
            rnd = battle.rounds[index]
            rnd.started_at = utcnow()
            session.commit()
            question = battles.round_state(battle, rnd).model_dump(
                mode="json", exclude=_ROUND_FIELDS_HIDDEN_WHILE_PLAYING
            )
        await self._broadcast(
            room,
            {
                "type": "round",
                **question,
                "deadline_ms": int(round_seconds * 1000),
                "preview_ms": 3000 if question["variant"] == "flash" else 0,
            },
        )

        with contextlib.suppress(TimeoutError):
            await asyncio.wait_for(room.everyone_answered.wait(), timeout=round_seconds)

        with sessions() as session:
            battle = battles.find_battle(session, code)
            battles.resolve_round(session, battle, index, now=utcnow())
            session.commit()
            revealed = battles.round_state(battle, battle.rounds[index])
            result = {
                "type": "round_result",
                "index": index,
                "answer": revealed.answer,
                "answers": [a.model_dump(mode="json") for a in revealed.answers or []],
                "totals": {str(p.user_id): p.score for p in battle.players},
                "territory_owners": {
                    room: str(owner) for room, owner in territory.owners(battle).items()
                },
                "capture_owner": str(revealed.capture_owner) if revealed.capture_owner else None,
                "explanation": revealed.explanation.model_dump() if revealed.explanation else None,
            }
        await self._broadcast(room, result)
        # The final score is already committed and includes the last answer.
        # Only pause between rounds, never before the results screen.
        if battle.status is not BattleStatus.FINISHED:
            await asyncio.sleep(get_settings().battle_result_seconds)

    async def cancelled(self, code: str) -> None:
        """Tells anyone waiting in a cancelled battle, and closes their sockets."""
        room = self._rooms.pop(code, None)
        if room is None:
            return
        await self._broadcast(room, {"type": "cancelled"})
        for websocket in list(room.connections.values()):
            with contextlib.suppress(RuntimeError, OSError):
                await websocket.close()

    async def _send(self, room: _Room, user_id: UUID, message: dict[str, Any]) -> None:
        websocket = room.connections.get(user_id)
        if websocket is None:
            return
        try:
            await websocket.send_json(message)
        except (WebSocketDisconnect, RuntimeError, OSError):
            # The player dropped; the battle goes on and their missing answers score 0.
            room.connections.pop(user_id, None)

    async def _send_each(self, room: _Room, messages: dict[UUID, dict[str, Any]]) -> None:
        for user_id, message in messages.items():
            await self._send(room, user_id, message)

    async def _broadcast(self, room: _Room, message: dict[str, Any]) -> None:
        for user_id in list(room.connections):
            await self._send(room, user_id, message)


live_battles = LiveBattles()
