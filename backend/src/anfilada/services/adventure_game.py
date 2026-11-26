import hashlib
import json
from datetime import UTC, date, datetime, timedelta
from pathlib import Path
from typing import Any
from uuid import UUID
from zoneinfo import ZoneInfo

from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.models.ledger import Currency, EventKind, LedgerEntry
from anfilada.models.progress import ProgressEvent
from anfilada.models.user import User
from anfilada.services import ledger

ZONE = ZoneInfo("Europe/Moscow")


def catalogue() -> dict[str, Any]:
    document: dict[str, Any] = json.loads(
        (Path(get_settings().content_root) / "expeditions/catalogue.json").read_text(
            encoding="utf-8"
        )
    )
    return document


class AdventureEvent(BaseModel):
    model_config = ConfigDict(extra="forbid")
    idempotency_key: UUID
    task_id: str = Field(min_length=1, max_length=100)
    answers: list[int] = Field(max_length=20)
    occurred_at: datetime


class AdventureBatch(BaseModel):
    model_config = ConfigDict(extra="forbid")
    events: list[AdventureEvent] = Field(max_length=100)


def aware(value: datetime) -> datetime:
    return value.replace(tzinfo=UTC) if value.tzinfo is None else value


def activity(session: Session, user_id: UUID) -> list[dict[str, str]]:
    return [
        {"task_id": row.target, "occurred_at": aware(row.created_at).isoformat()}
        for row in session.scalars(
            select(ProgressEvent)
            .where(ProgressEvent.user_id == user_id, ProgressEvent.kind == "adventure")
            .order_by(ProgressEvent.created_at)
        )
    ]


def state(session: Session, user_id: UUID) -> dict[str, Any]:
    totals = ledger.balances(session, user_id)
    subjects = set(
        session.scalars(
            select(LedgerEntry.subject).where(
                LedgerEntry.user_id == user_id,
                LedgerEntry.kind == EventKind.CHALLENGE_BONUS,
                LedgerEntry.currency == Currency.COINS,
            )
        )
    )
    return {
        "events": activity(session, user_id),
        "xp": totals[Currency.XP],
        "coins": totals[Currency.COINS],
        "active_day_rewards": [
            milestone["days"]
            for milestone in catalogue()["game"]["active_day_milestones"]
            if f"active-days:{milestone['days']}" in subjects
        ],
    }


def award(
    session: Session,
    user_id: UUID,
    key: str,
    reward: dict[str, int],
    subject: str,
    challenge: bool = False,
) -> None:
    key = "adv:" + hashlib.sha256(key.encode()).hexdigest()[:58]
    if (
        session.scalar(
            select(LedgerEntry.id).where(
                LedgerEntry.user_id == user_id, LedgerEntry.idempotency_key == key
            )
        )
        is not None
    ):
        return
    for currency in Currency:
        session.add(
            LedgerEntry(
                user_id=user_id,
                idempotency_key=key,
                currency=currency,
                amount=reward[currency.value],
                kind=EventKind.CHALLENGE_BONUS if challenge else EventKind.ADVENTURE_TASK,
                subject=subject,
            )
        )
    session.flush()


def period_bounds(day: date, kind: str) -> tuple[date, date]:
    if kind == "daily":
        return day, day + timedelta(days=1)
    if kind == "weekly":
        start = day - timedelta(days=day.weekday())
        return start, start + timedelta(days=7)
    start = day.replace(day=1)
    return start, (
        start.replace(year=start.year + 1, month=1)
        if start.month == 12
        else start.replace(month=start.month + 1)
    )


def award_active_days(session: Session, user_id: UUID, config: dict[str, Any]) -> None:
    days = {
        datetime.fromisoformat(entry["occurred_at"]).astimezone(ZONE).date()
        for entry in activity(session, user_id)
    }
    for milestone in config["active_day_milestones"]:
        if len(days) >= milestone["days"]:
            subject = f"active-days:{milestone['days']}"
            award(session, user_id, subject, milestone, subject, True)


def sync(
    session: Session,
    user_id: UUID,
    events: list[AdventureEvent],
    frozen_content: dict[str, Any] | None = None,
) -> dict[str, Any]:
    # Serialize one account's awards on PostgreSQL, including separate devices.
    session.scalar(select(User.id).where(User.id == user_id).with_for_update())
    content = frozen_content if frozen_content is not None else catalogue()
    tasks = {task["id"]: task for task in content["tasks"]}
    config = content["game"]
    results = []
    now = datetime.now(UTC)
    for event in events:
        accepted = False
        task = tasks.get(event.task_id)
        when = aware(event.occurred_at)
        day = when.astimezone(ZONE).date()
        valid = task is not None and now - timedelta(days=31) <= when <= now + timedelta(minutes=5)
        if valid and task is not None:
            if task["kind"] == "evidence":
                expected = task["questions"][0]["answers"]
                valid = len(event.answers) == len(expected) and set(event.answers) == set(expected)
            elif task["kind"] == "match":
                valid = event.answers == task["solution"]
            elif task["kind"] == "inspect":
                targets = task["targets"]
                valid = len(event.answers) == 2 * len(targets) and all(
                    target["rect"][0] * 1000 <= event.answers[2 * index] <= target["rect"][2] * 1000
                    and target["rect"][1] * 1000
                    <= event.answers[2 * index + 1]
                    <= target["rect"][3] * 1000
                    for index, target in enumerate(targets)
                )
            elif task["mode"] == "museum" or task["kind"] in {
                "observation",
                "deduction",
                "difference",
            }:
                expected = [question["answer"] for question in task["questions"]]
                valid = event.answers == expected
            elif task["kind"] == "duel":
                answers = [question["answer"] for question in task["questions"]]
                valid = (
                    len(event.answers) == len(answers)
                    and sum(a == b for a, b in zip(event.answers, answers, strict=True)) >= 2
                )
            elif task["kind"] == "curate":
                valid = (
                    len(event.answers) == 3
                    and len(set(event.answers)) == 3
                    and all(0 <= choice < 4 for choice in event.answers)
                )
            elif task["kind"] == "palette":
                valid = event.answers == [0, 1, 2]
            else:
                valid = event.answers == [1]
        if valid and task is not None:
            completed = {entry["task_id"] for entry in activity(session, user_id)}
            valid = set(task.get("requires", [])) <= completed
        existing = session.get(ProgressEvent, (user_id, event.idempotency_key))
        if existing is not None:
            valid = (
                valid
                and existing.kind == "adventure"
                and existing.target == event.task_id
                and aware(existing.created_at) == when
            )
        if valid:
            with session.begin_nested():
                previous = activity(session, user_id)
                same_day = any(
                    entry["task_id"] == event.task_id
                    and datetime.fromisoformat(entry["occurred_at"]).astimezone(ZONE).date() == day
                    for entry in previous
                )
                if not same_day:
                    session.add(
                        ProgressEvent(
                            user_id=user_id,
                            idempotency_key=event.idempotency_key,
                            kind="adventure",
                            target=event.task_id,
                            score=1,
                            created_at=when,
                        )
                    )
                    session.flush()
                award(
                    session,
                    user_id,
                    f"task:{event.task_id}",
                    config["rewards"]["task"],
                    event.task_id,
                )
                entries = activity(session, user_id)
                for kind, goal in config["goals"].items():
                    start, end = period_bounds(day, kind)
                    done = {
                        entry["task_id"]
                        for entry in entries
                        if start
                        <= datetime.fromisoformat(entry["occurred_at"]).astimezone(ZONE).date()
                        < end
                    }
                    if len(done) >= goal:
                        award(
                            session,
                            user_id,
                            f"{kind}:{start.isoformat()}",
                            config["rewards"][kind],
                            f"{kind}:{start.isoformat()}",
                            True,
                        )
            accepted = True
        results.append({"idempotency_key": str(event.idempotency_key), "accepted": accepted})
    award_active_days(session, user_id, config)
    return {"results": results, **state(session, user_id)}
