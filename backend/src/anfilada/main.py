from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from anfilada.api.routes import auth, courses, profile, shop, visits
from anfilada.core.errors import DomainError

# Slices register their routers here. Keep this file boring — it is shared by everyone.
app = FastAPI(title="Anfilada API", version="0.1.0")

app.include_router(auth.router)
app.include_router(profile.router)
app.include_router(courses.router)
app.include_router(visits.router)
app.include_router(shop.router)


@app.exception_handler(DomainError)
def handle_domain_error(_: Request, exc: DomainError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code, content={"detail": exc.detail, "code": exc.code}
    )


@app.get("/health", tags=["ops"])
def health() -> dict[str, str]:
    return {"status": "ok"}
