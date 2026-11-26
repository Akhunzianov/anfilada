from collections.abc import Awaitable, Callable

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.responses import Response

from anfilada.api.deps import SessionDep
from anfilada.api.routes import (
    adventures,
    auth,
    battles,
    courses,
    leaderboard,
    organized,
    profile,
    progress,
    quests,
    shop,
    visits,
)
from anfilada.core.config import get_settings
from anfilada.core.errors import DomainError
from anfilada.core.rate_limit import auth_limit
from anfilada.core.redis import redis_client

# Slices register their routers here. Keep this file boring — it is shared by everyone.
app = FastAPI(title="Anfilada API", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=get_settings().cors_origins,
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(adventures.router)
app.include_router(organized.router)
app.include_router(auth.router)
app.include_router(profile.router)
app.include_router(progress.router)
app.include_router(courses.router)
app.include_router(visits.router)
app.include_router(shop.router)
app.include_router(quests.router)
app.include_router(battles.router)
app.include_router(leaderboard.router)


@app.middleware("http")
async def limit_auth(
    request: Request, call_next: Callable[[Request], Awaitable[Response]]
) -> Response:
    from starlette.concurrency import run_in_threadpool

    limited = await run_in_threadpool(auth_limit, request)
    return limited if limited is not None else await call_next(request)


@app.exception_handler(DomainError)
def handle_domain_error(_: Request, exc: DomainError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code, content={"detail": exc.detail, "code": exc.code}
    )


@app.get("/health", tags=["ops"])
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/ready", tags=["ops"], response_model=None)
def ready(session: SessionDep) -> Response:
    from fastapi.responses import JSONResponse
    from redis.exceptions import RedisError
    from sqlalchemy import select
    from sqlalchemy.exc import SQLAlchemyError

    from anfilada.models.account import AccountSession

    try:
        session.scalar(select(AccountSession.id).limit(1))
        redis_client().ping()
    except (SQLAlchemyError, RedisError):
        return JSONResponse({"status": "unavailable"}, status_code=503)
    return JSONResponse({"status": "ok"})
