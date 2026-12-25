import json
from pathlib import Path
from typing import cast, get_args
from uuid import UUID

import yaml
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from anfilada.core.config import get_settings
from anfilada.models.progress import ProgressEvent
from anfilada.schemas.progress import ProgressEntry, ProgressInput, ProgressKind, ProgressResult


def allowed_targets() -> dict[str, set[str]]:
    root = Path(get_settings().content_root)
    pictures = {f"assets/pictures/{p.name}" for p in root.glob("courses/**/pictures/*.jpg")}
    missions = {
        str(yaml.safe_load(p.read_text(encoding="utf-8"))["id"])
        for p in root.glob("missions/*.yaml")
    }
    document = json.loads((root / "panoramas/hermitage.json").read_text(encoding="utf-8"))
    return {
        "photo": pictures,
        "copy": pictures,
        "mission": missions,
        "panorama": {room["number"] for room in document["locations"]},
    }


def sync(session: Session, user_id: UUID, events: list[ProgressInput]) -> list[ProgressResult]:
    targets = allowed_targets()
    results = []
    for event in events:
        accepted = event.target in targets[event.kind]
        if event.kind in {"mission", "panorama"}:
            accepted = accepted and event.score == 1
        if event.kind == "photo":
            accepted = accepted and event.score >= 60
        if accepted:
            existing = session.get(ProgressEvent, (user_id, event.idempotency_key))
            if existing is None:
                try:
                    with session.begin_nested():
                        session.add(ProgressEvent(user_id=user_id, **event.model_dump()))
                        session.flush()
                except IntegrityError:
                    existing = session.get(ProgressEvent, (user_id, event.idempotency_key))
            if existing is not None:
                accepted = (existing.kind, existing.target, existing.score) == (
                    event.kind,
                    event.target,
                    event.score,
                )
        results.append(ProgressResult(idempotency_key=event.idempotency_key, accepted=accepted))
    return results


def entries(session: Session, user_id: UUID) -> list[ProgressEntry]:
    # Adventure completions share the table but have their own dated history
    # at /adventures/state. Only practice activities have best scores.
    rows = session.execute(
        select(ProgressEvent.kind, ProgressEvent.target, func.max(ProgressEvent.score))
        .where(
            ProgressEvent.user_id == user_id,
            ProgressEvent.kind.in_(get_args(ProgressKind)),
        )
        .group_by(ProgressEvent.kind, ProgressEvent.target)
        .order_by(ProgressEvent.kind, ProgressEvent.target)
    )
    return [
        ProgressEntry(kind=cast(ProgressKind, kind), target=target, score=score)
        for kind, target, score in rows
    ]
