from fastapi.testclient import TestClient


def test_preflight_from_a_phone_on_the_lan_is_allowed(client: TestClient) -> None:
    r = client.options(
        "/health",
        headers={
            "Origin": "http://192.168.1.20:5000",
            "Access-Control-Request-Method": "GET",
        },
    )
    assert r.status_code == 200
    assert r.headers["access-control-allow-origin"] == "*"
