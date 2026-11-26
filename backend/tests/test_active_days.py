from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient

from test_adventure_game import event


def test_active_day_milestones_are_lifetime_and_replay_safe(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    now = datetime.now(UTC)
    events = [event(when=now - timedelta(days=day * 2)) for day in range(7)]
    third = client.post(
        "/adventures/sync", headers=auth_headers, json={"events": events[:3]}
    ).json()
    assert third["active_day_rewards"] == [3]
    assert third["coins"] == 30
    seventh = client.post(
        "/adventures/sync", headers=auth_headers, json={"events": events[3:]}
    ).json()
    assert seventh["active_day_rewards"] == [3, 7]
    assert seventh["coins"] == 74
    assert seventh["xp"] == 330
    for submitted in [events, [], events]:
        replay = client.post(
            "/adventures/sync", headers=auth_headers, json={"events": submitted}
        ).json()
        assert replay["coins"] == 74
        assert replay["xp"] == 330
        assert replay["active_day_rewards"] == [3, 7]


def test_opening_calendar_and_invalid_events_do_not_count_as_active_days(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    for _ in range(3):
        state = client.get("/adventures/state", headers=auth_headers).json()
        assert state["active_day_rewards"] == []
        assert state["coins"] == 0
    invalid = [
        event("missing-task", datetime.now(UTC) - timedelta(days=index)) for index in range(7)
    ]
    result = client.post("/adventures/sync", headers=auth_headers, json={"events": invalid}).json()
    assert result["coins"] == 0
    assert result["active_day_rewards"] == []
