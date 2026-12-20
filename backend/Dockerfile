FROM python:3.12-slim
COPY --from=ghcr.io/astral-sh/uv:0.13.9 /uv /usr/local/bin/uv
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy
WORKDIR /srv/backend
COPY backend/pyproject.toml backend/uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project
COPY backend/src ./src
RUN uv sync --frozen --no-dev
COPY backend/alembic.ini ./
COPY backend/migrations ./migrations
COPY content /srv/content
RUN useradd --system --uid 10001 app
USER app
ENV ANFILADA_CONTENT_ROOT=/srv/content
EXPOSE 8000
CMD [".venv/bin/uvicorn", "anfilada.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log", "--no-proxy-headers"]
