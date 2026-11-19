#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
docker compose --env-file backend/staging.env -f docker-compose.staging.yml build
docker compose --env-file backend/staging.env -f docker-compose.staging.yml up -d db redis
docker compose --env-file backend/staging.env -f docker-compose.staging.yml run --rm api .venv/bin/python -m anfilada.db.migrate
docker compose --env-file backend/staging.env -f docker-compose.staging.yml run --rm api .venv/bin/python -m anfilada.seed
docker compose --env-file backend/staging.env -f docker-compose.staging.yml up -d --wait api web
python3 tools/check_staging.py http://127.0.0.1:8080
