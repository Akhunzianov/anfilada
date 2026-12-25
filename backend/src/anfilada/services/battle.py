import random
import secrets
from datetime import UTC, datetime
from typing import Any, Literal
from uuid import UUID

from sqlalchemy import select, update
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.core.errors import (
    BattleAlreadyStartedError,
    BattleCancelledError,
    BattleFullError,
    BattleNotActiveError,
    BattleRoundAlreadyAnsweredError,
    BattleRoundNotOpenError,
    BattleWrongModeError,
    ConflictError,
    DomainError,
    NoBattleQuestionsError,
    NotBattlePlayerError,
    NotFoundError,
)
from anfilada.models.battle import (
    Battle,
    BattleAnswer,
    BattleMode,
    BattlePlayer,
    BattleRound,
    BattleStatus,
    RoundKind,
)
from anfilada.models.content import Course, GuessYearExercise
from anfilada.models.ledger import EventKind
from anfilada.models.quest import Quest, QuestMode
from anfilada.models.user import User
from anfilada.schemas.battle import (
    BattleState,
    BattleVariant,
    PlayerState,
    RematchState,
    RoundAnswer,
    RoundState,
)
from anfilada.schemas.common import LocalisedText
from anfilada.services import ledger, territory

ROUND_COUNT = 5
MAX_PLAYERS = 2
CODE_LENGTH = 6
# No 0/O or 1/I: the code is read aloud and typed by kids.
CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
MAX_POINTS = 100
YEAR_PENALTY_PER_YEAR = 2
MAX_SPEED_BONUS = 50
RECENT_BATTLES = 20


def points_for(kind: RoundKind, *, answer: int, value: int) -> int:
    if kind is RoundKind.CHOICE:
        return MAX_POINTS if value == answer else 0
    return max(0, MAX_POINTS - YEAR_PENALTY_PER_YEAR * abs(value - answer))


def speed_bonus(*, elapsed_seconds: float, round_seconds: float) -> int:
    remaining = max(0.0, round_seconds - elapsed_seconds)
    return round(MAX_SPEED_BONUS * remaining / round_seconds)


def as_utc(moment: datetime) -> datetime:
    # SQLite hands timezone-aware columns back naive; Postgres does not.
    return moment if moment.tzinfo is not None else moment.replace(tzinfo=UTC)


def _localised(ru: str, en: str) -> dict[str, str]:
    return {"ru": ru, "en": en}


def _draw_rounds(session: Session, course_slug: str, variant: BattleVariant) -> list[BattleRound]:
    # Freeze the draw (including the distractors) once, for both players and reconnects.
    pool: list[tuple[RoundKind, dict[str, Any], int]] = []
    exercises = list(
        session.scalars(
            select(GuessYearExercise).where(GuessYearExercise.course_slug == course_slug)
        )
    )
    if variant == "restore":
        for picture in sorted({e.picture_file for e in exercises if e.picture_file}):
            # One hole and three pieces from the same painting, frozen for both players.
            tiles = random.sample(range(9), 3)
            answer = random.randrange(3)
            pool.append(
                (
                    RoundKind.CHOICE,
                    {
                        "picture": picture,
                        "prompt": _localised(
                            "Верни недостающий фрагмент", "Replace the missing piece"
                        ),
                        "options": [_localised(c, c) for c in "ABC"],
                        "gap": tiles[answer],
                        "tiles": tiles,
                    },
                    answer,
                )
            )
    elif variant in {"detail", "flash"}:
        pictures = sorted({e.picture_file for e in exercises if e.picture_file})
        if len(pictures) >= 3:
            for picture in pictures:
                choices = [picture, *random.sample([f for f in pictures if f != picture], 2)]
                random.shuffle(choices)
                pool.append(
                    (
                        RoundKind.CHOICE,
                        {
                            "picture": picture,
                            "prompt": _localised(
                                "Какой фрагмент был на картине?", "Which detail did you just see?"
                            )
                            if variant == "flash"
                            else _localised(
                                "Узнай картину по фрагменту",
                                "Which painting is this detail from?",
                            ),
                            "options": [_localised(c, c) for c in "ABC"],
                            "picture_choices": choices,
                        },
                        choices.index(picture),
                    )
                )
    elif variant == "compare":
        for exercise in exercises:
            if not exercise.picture_file:
                continue
            pivot = exercise.answer_year + random.choice((-1, 1)) * random.randint(6, 24)
            pool.append(
                (
                    RoundKind.CHOICE,
                    {
                        "picture": exercise.picture_file,
                        # The year may refer to an acquisition rather than the artwork's creation.
                        "prompt": _localised(exercise.prompt_ru, exercise.prompt_en),
                        "explanation": _localised(
                            f"{exercise.answer_year} год", str(exercise.answer_year)
                        ),
                        "options": [
                            _localised(f"До {pivot} года", f"Before {pivot}"),
                            _localised(f"После {pivot} года", f"After {pivot}"),
                        ],
                    },
                    int(exercise.answer_year > pivot),
                )
            )
    else:
        for exercise in exercises:
            question = {
                "prompt": _localised(exercise.prompt_ru, exercise.prompt_en),
                "range_start": exercise.range_start,
                "range_end": exercise.range_end,
                "picture": exercise.picture_file,
            }
            pool.append((RoundKind.YEAR, question, exercise.answer_year))
    if variant == "classic":
        for quest in session.scalars(
            select(Quest).where(Quest.course_slug == course_slug, Quest.mode == QuestMode.ANYWHERE)
        ):
            question = {
                "prompt": _localised(quest.prompt_ru, quest.prompt_en),
                "options": quest.options,
                "picture": quest.picture_file,
            }
            pool.append((RoundKind.CHOICE, question, quest.answer_index))

    if not pool:
        raise NoBattleQuestionsError(f"Course {course_slug} has nothing to battle over yet")
    drawn = random.sample(pool, k=min(ROUND_COUNT, len(pool)))
    return [
        BattleRound(
            index=index, kind=kind, question={**question, "variant": variant}, answer=answer
        )
        for index, (kind, question, answer) in enumerate(drawn)
    ]


def _new_code(session: Session) -> str:
    while True:
        code = "".join(secrets.choice(CODE_ALPHABET) for _ in range(CODE_LENGTH))
        if session.scalar(select(Battle.id).where(Battle.code == code)) is None:
            return code


def create_battle(
    session: Session,
    *,
    user_id: UUID,
    course_slug: str,
    mode: BattleMode,
    variant: BattleVariant = "classic",
) -> Battle:
    if session.get(Course, course_slug) is None:
        raise NotFoundError(f"Unknown course: {course_slug}")
    if variant == "territory":
        if mode is not BattleMode.LIVE:
            raise BattleWrongModeError("Territory battles require live mode")
        if course_slug != territory.catalogue()["course_slug"]:
            raise NoBattleQuestionsError("This course has no territory catalogue")
    battle = Battle(
        code=_new_code(session),
        course_slug=course_slug,
        mode=mode,
        status=BattleStatus.WAITING,
        created_by=user_id,
        rounds=territory.draw_rounds()
        if variant == "territory"
        else _draw_rounds(session, course_slug, variant),
        players=[BattlePlayer(user_id=user_id)],
    )
    session.add(battle)
    session.flush()
    return battle


def find_battle(session: Session, code: str) -> Battle:
    battle = session.scalar(select(Battle).where(Battle.code == code.upper()))
    if battle is None:
        raise NotFoundError(f"Unknown battle: {code}")
    return battle


def join_battle(session: Session, *, user_id: UUID, code: str) -> Battle:
    battle = find_battle(session, code)
    if battle.status is BattleStatus.CANCELLED:
        raise BattleCancelledError("This battle was cancelled")
    if any(p.user_id == user_id for p in battle.players):
        return battle
    if len(battle.players) >= MAX_PLAYERS:
        raise BattleFullError("This battle already has two players")
    battle.players.append(BattlePlayer(user_id=user_id))
    battle.status = BattleStatus.ACTIVE
    session.flush()
    return battle


def rematch_state(battle: Battle) -> RematchState:
    return RematchState(requested_by=battle.rematch_by, code=battle.rematch_code)


def rematch(
    session: Session, code: str, user_id: UUID, action: Literal["read", "play", "cancel"]
) -> RematchState:
    prior = find_battle(session, code)
    find_player(prior, user_id)
    if prior.status is not BattleStatus.FINISHED:
        raise ConflictError("Finish the battle before requesting a rematch")
    if action == "read" or prior.rematch_code:
        return rematch_state(prior)

    # The conditional update serializes simultaneous taps, including on SQLite.
    # Retrying the first player's request never counts as the second player's vote.
    change = update(Battle).where(Battle.id == prior.id, Battle.rematch_code.is_(None))
    if action == "cancel":
        session.execute(change.where(Battle.rematch_by == user_id).values(rematch_by=None))
    else:
        session.execute(change.where(Battle.rematch_by.is_(None)).values(rematch_by=user_id))
    session.refresh(prior, with_for_update=True)
    if (
        action == "play"
        and prior.rematch_by
        and prior.rematch_by != user_id
        and not prior.rematch_code
    ):
        fresh = create_battle(
            session,
            user_id=prior.rematch_by,
            course_slug=prior.course_slug,
            mode=prior.mode,
            variant=prior.rounds[0].question.get("variant", "classic"),
        )
        fresh.players.append(BattlePlayer(user_id=user_id))
        fresh.status = BattleStatus.ACTIVE
        prior.rematch_code = fresh.code
        session.flush()
    return rematch_state(prior)


def cancel_battle(session: Session, *, user_id: UUID, code: str) -> Battle:
    """Calls off a battle nobody has joined yet. Once a second player is in, it is a
    real game and can only be played out."""
    battle = find_battle(session, code)
    find_player(battle, user_id)
    if battle.status is BattleStatus.CANCELLED:
        return battle
    if battle.status is not BattleStatus.WAITING:
        raise BattleAlreadyStartedError("This battle has already started")
    battle.status = BattleStatus.CANCELLED
    session.flush()
    return battle


def find_player(battle: Battle, user_id: UUID) -> BattlePlayer:
    for player in battle.players:
        if player.user_id == user_id:
            return player
    raise NotBattlePlayerError("You are not playing in this battle")


def _round(battle: Battle, round_index: int) -> BattleRound:
    if round_index < 0 or round_index >= len(battle.rounds):
        raise NotFoundError(f"Battle {battle.code} has no round {round_index}")
    return battle.rounds[round_index]


def _round_answers(battle: Battle, round_index: int) -> list[BattleAnswer]:
    return [a for a in battle.answers if a.round_index == round_index]


def everyone_answered(battle: Battle, round_index: int) -> bool:
    return len(battle.players) == MAX_PLAYERS and len(_round_answers(battle, round_index)) == len(
        battle.players
    )


def record_answer(
    session: Session,
    battle: Battle,
    *,
    user_id: UUID,
    round_index: int,
    value: int,
    idempotency_key: str | None,
    now: datetime,
) -> None:
    """The one place an answer is scored and stored, for both async and live battles."""
    player = find_player(battle, user_id)
    rnd = _round(battle, round_index)
    if territory.is_territory(battle) and not 0 <= value < len(rnd.question["territory_locations"]):
        raise DomainError("Unknown territory choice")
    previous = next((a for a in _round_answers(battle, round_index) if a.user_id == user_id), None)
    if previous is not None:
        if idempotency_key is not None and previous.idempotency_key == idempotency_key:
            return
        raise BattleRoundAlreadyAnsweredError("You already answered this round")

    if battle.status in (BattleStatus.FINISHED, BattleStatus.CANCELLED):
        raise BattleNotActiveError("This battle is over")
    points = points_for(rnd.kind, answer=rnd.answer, value=value)
    if battle.mode is BattleMode.LIVE:
        if rnd.started_at is None or rnd.resolved_at is not None:
            raise BattleRoundNotOpenError("This round is not being played right now")
        elapsed = (now - as_utc(rnd.started_at)).total_seconds()
        if rnd.question.get("variant") == "flash" and elapsed < 3:
            raise BattleRoundNotOpenError("The painting is still visible")
        if elapsed >= get_settings().battle_round_seconds:
            raise BattleRoundNotOpenError("The round deadline has passed")
        if points > 0:
            points += speed_bonus(
                elapsed_seconds=elapsed, round_seconds=get_settings().battle_round_seconds
            )

    battle.answers.append(
        BattleAnswer(
            round_index=round_index,
            user_id=user_id,
            value=value,
            points=points,
            answered_at=now,
            idempotency_key=idempotency_key,
        )
    )
    if battle.mode is BattleMode.ASYNC:
        player.finished = sum(a.user_id == user_id for a in battle.answers) == len(battle.rounds)
    if everyone_answered(battle, round_index):
        resolve_round(session, battle, round_index, now=now)
    session.flush()


def answer_async(
    session: Session,
    *,
    user_id: UUID,
    code: str,
    round_index: int,
    value: int,
    idempotency_key: str,
    now: datetime,
) -> Battle:
    battle = find_battle(session, code)
    if battle.mode is not BattleMode.ASYNC:
        raise BattleWrongModeError("Live battles take answers over the live connection")
    record_answer(
        session,
        battle,
        user_id=user_id,
        round_index=round_index,
        value=value,
        idempotency_key=idempotency_key,
        now=now,
    )
    return battle


def resolve_round(session: Session, battle: Battle, round_index: int, *, now: datetime) -> None:
    """Reveal a round and bank its points. A player who never answered scores nothing."""
    rnd = _round(battle, round_index)
    if rnd.resolved_at is not None:
        return
    rnd.resolved_at = now
    if territory.is_territory(battle):
        owner = territory.capture_owner(battle, rnd)
        for answer in _round_answers(battle, round_index):
            answer.points = int(answer.user_id == owner)
        held = territory.owners(battle)
        for player in battle.players:
            player.score = sum(owner == player.user_id for owner in held.values())
    else:
        for answer in _round_answers(battle, round_index):
            find_player(battle, answer.user_id).score += answer.points
    if all(r.resolved_at is not None for r in battle.rounds):
        _finish(session, battle, now=now)


def _finish(session: Session, battle: Battle, *, now: datetime) -> None:
    battle.status = BattleStatus.FINISHED
    battle.finished_at = now
    for player in battle.players:
        player.finished = True
        # The ledger is per user, so the battle id alone makes the key unique per player.
        ledger.award(
            session,
            user_id=player.user_id,
            kind=EventKind.DUEL_PLAYED,
            idempotency_key=f"battle-played-{battle.id.hex}",
            subject=battle.code,
        )
    winner = winner_user_id(battle)
    if winner is not None:
        ledger.award(
            session,
            user_id=winner,
            kind=EventKind.DUEL_WON,
            idempotency_key=f"battle-won-{battle.id.hex}",
            subject=battle.code,
        )


def winner_user_id(battle: Battle) -> UUID | None:
    if battle.status is not BattleStatus.FINISHED:
        return None
    first, second = sorted(battle.players, key=lambda p: p.score, reverse=True)
    return first.user_id if first.score > second.score else None


def recent_battles(session: Session, user_id: UUID) -> list[Battle]:
    return list(
        session.scalars(
            select(Battle)
            .join(BattlePlayer)
            .where(BattlePlayer.user_id == user_id, Battle.status != BattleStatus.CANCELLED)
            .order_by(Battle.created_at.desc())
            .limit(RECENT_BATTLES)
        )
    )


def round_state(battle: Battle, rnd: BattleRound) -> RoundState:
    answers = _round_answers(battle, rnd.index)
    resolved = rnd.resolved_at is not None
    options = rnd.question.get("options")
    return RoundState(
        index=rnd.index,
        variant=rnd.question.get("variant", "classic"),
        gap=rnd.question.get("gap"),
        tiles=rnd.question.get("tiles"),
        kind=rnd.kind,
        prompt=LocalisedText.model_validate(rnd.question["prompt"]),
        options=[LocalisedText.model_validate(o) for o in options] if options else None,
        range_start=rnd.question.get("range_start"),
        range_end=rnd.question.get("range_end"),
        picture=rnd.question.get("picture"),
        picture_choices=rnd.question.get("picture_choices"),
        resolved=resolved,
        answer=rnd.answer if resolved else None,
        answers=[RoundAnswer(user_id=a.user_id, value=a.value, points=a.points) for a in answers]
        if resolved
        else None,
        answered_by=[a.user_id for a in answers],
        explanation=LocalisedText.model_validate(rnd.question["explanation"])
        if resolved and "explanation" in rnd.question
        else None,
        capture_owner=territory.capture_owner(battle, rnd)
        if resolved and territory.is_territory(battle)
        else None,
    )


def battle_state(session: Session, battle: Battle, viewer_id: UUID) -> BattleState:
    find_player(battle, viewer_id)
    winner = winner_user_id(battle)
    result: Literal["won", "lost", "draw"] | None = None
    if battle.status is BattleStatus.FINISHED:
        result = "draw" if winner is None else ("won" if winner == viewer_id else "lost")
    names = dict(
        session.execute(
            select(User.id, User.display_name).where(
                User.id.in_([p.user_id for p in battle.players])
            )
        ).all()
    )
    players = [
        PlayerState(
            user_id=p.user_id, display_name=names[p.user_id], score=p.score, finished=p.finished
        )
        for p in battle.players
    ]
    return BattleState(
        rematch=rematch_state(battle),
        variant=battle.rounds[0].question.get("variant", "classic") if battle.rounds else "classic",
        territory_locations=battle.rounds[0].question["territory_locations"]
        if territory.is_territory(battle)
        else [],
        territory_owners=territory.owners(battle),
        code=battle.code,
        mode=battle.mode,
        status=battle.status,
        course_slug=battle.course_slug,
        rounds=[round_state(battle, r) for r in battle.rounds],
        players=players,
        me=viewer_id,
        winner_user_id=winner,
        result=result,
    )
