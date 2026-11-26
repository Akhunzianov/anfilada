from fastapi.testclient import TestClient


def test_outfits_have_an_accessible_first_goal_and_longer_term_goals(
    client: TestClient, auth_headers: dict[str, str]
) -> None:
    response = client.get("/shop", headers=auth_headers)
    assert response.status_code == 200
    prices = {item["slug"]: item["price"] for item in response.json()["items"]}
    assert prices == {
        "vasily.bow": 10,
        "vasily.scarf": 30,
        "vasily.top_hat": 60,
        "vasily.beret": 90,
        "vasily.detective": 140,
        "vasily.crown": 200,
        "vasily.astronaut": 280,
        "vasily.royal": 360,
    }
