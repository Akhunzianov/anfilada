import random
from datetime import UTC
from functools import lru_cache
from pathlib import Path
from typing import Any
from uuid import UUID

import yaml

from anfilada.models.battle import Battle, BattleRound, RoundKind


@lru_cache
def catalogue() -> dict[str, Any]:
    path = Path(__file__).resolve().parents[4] / "content/territory/hermitage.yaml"
    document: dict[str, Any] = yaml.safe_load(path.read_text(encoding="utf-8"))
    return document


def is_territory(battle: Battle) -> bool:
    return bool(battle.rounds and battle.rounds[0].question.get("variant") == "territory")


def draw_rounds() -> list[BattleRound]:
    document = catalogue()
    locations = document["locations"]
    public_locations = [
        {k: location[k] for k in ("number", "title", "x", "y", "w", "h")} for location in locations
    ]
    deck = random.sample(range(len(locations)), len(locations))
    deck.extend(random.sample(range(len(locations)), 3))
    return [
        BattleRound(
            index=index,
            kind=RoundKind.CHOICE,
            answer=target,
            question={
                "variant": "territory",
                "prompt": document["prompt"],
                "territory_locations": public_locations,
                "options": [
                    {
                        locale: f"{room['number']} · {room['title'][locale]}"
                        for locale in ("ru", "en")
                    }
                    for room in locations
                ],
                "picture": locations[target]["picture"]["file"],
                "explanation": locations[target]["explanation"],
            },
        )
        for index, target in enumerate(deck)
    ]


def capture_owner(battle: Battle, rnd: BattleRound) -> UUID | None:
    correct = [
        answer
        for answer in battle.answers
        if answer.round_index == rnd.index and answer.value == rnd.answer
    ]
    correct.sort(key=lambda answer: answer.answered_at.replace(tzinfo=UTC))
    if not correct:
        return None
    if len(correct) == 2 and correct[0].answered_at.replace(tzinfo=UTC) == correct[
        1
    ].answered_at.replace(tzinfo=UTC):
        return None
    return correct[0].user_id


def owners(battle: Battle) -> dict[str, UUID]:
    result: dict[str, UUID] = {}
    if not is_territory(battle):
        return result
    for rnd in sorted(battle.rounds, key=lambda rnd: rnd.index):
        if rnd.resolved_at is not None and (owner := capture_owner(battle, rnd)) is not None:
            result[rnd.question["territory_locations"][rnd.answer]["number"]] = owner
    return result
