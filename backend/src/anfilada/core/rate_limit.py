import hashlib

from fastapi import Request
from redis.exceptions import RedisError
from starlette.responses import JSONResponse, Response

from anfilada.core.config import get_settings
from anfilada.core.redis import redis_client

SCRIPT = """
local count = redis.call('INCR', KEYS[1])
if count == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end
return count
"""


def auth_limit(request: Request) -> Response | None:
    if get_settings().env == "test" or not request.url.path.startswith("/auth/"):
        return None
    if request.method != "POST":
        return None
    address = request.client.host if request.client else "unknown"
    key = "anfilada:auth-limit:" + hashlib.sha256(address.encode()).hexdigest()
    try:
        count = int(redis_client().eval(SCRIPT, 1, key, 60))  # type: ignore[arg-type]
    except RedisError:
        return JSONResponse(
            {"code": "auth_unavailable", "detail": "Try again later"}, status_code=503
        )
    if count > 20:
        return JSONResponse(
            {"code": "rate_limited", "detail": "Try again later"},
            status_code=429,
            headers={"Retry-After": "60"},
        )
    return None
