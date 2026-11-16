from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from anfilada.api.routes import (
    adventures,
    auth,
    battles,
    courses,
    profile,
    progress,
    quests,
    shop,
    visits,
)
from anfilada.core.config import get_settings
from anfilada.core.errors import DomainError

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
app.include_router(auth.router)
app.include_router(profile.router)
app.include_router(progress.router)
app.include_router(courses.router)
app.include_router(visits.router)
app.include_router(shop.router)
app.include_router(quests.router)
app.include_router(battles.router)


@app.exception_handler(DomainError)
def handle_domain_error(_: Request, exc: DomainError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code, content={"detail": exc.detail, "code": exc.code}
    )


@app.get("/health", tags=["ops"])
def health() -> dict[str, str]:
    return {"status": "ok"}
