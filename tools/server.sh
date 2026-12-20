#!/usr/bin/env bash
# Standalone backend: build first, then take a consistent snapshot before changing data.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
export ANFILADA_ENV_FILE=backend/server.env
project=${ANFILADA_COMPOSE_PROJECT:-anfilada-api}
[[ $project =~ ^[a-z0-9][a-z0-9_-]*$ ]] || { echo "Invalid project name" >&2; exit 2; }
port=${ANFILADA_API_PORT:-8000}
address="http://127.0.0.1:$port"
compose() {
  docker compose -p "$project" --env-file "$ANFILADA_ENV_FILE" \
    -f docker-compose.staging.yml -f docker-compose.api.yml "$@"
}
check() {
  python3 - "$address" <<'PY'
import json, sys, urllib.request
for path in ('/health', '/ready'):
    with urllib.request.urlopen(sys.argv[1] + path, timeout=6) as reply:
        if reply.status != 200 or json.load(reply) != {"status":"ok"}:
            raise SystemExit(f"Failed {path}")
    print(sys.argv[1] + path, "OK")
PY
}
backup() {
  mkdir -p backups
  name="backups/api-$(date -u +%Y%m%dT%H%M%SZ)-$$.dump"
  compose exec -T db pg_dump -Fc -U anfilada anfilada > "$name.part"
  compose exec -T db pg_restore --list < "$name.part" > /dev/null
  mv "$name.part" "$name"
  sha256sum "$name" > "$name.sha256"
  echo "Saved $name"
}
case "${1:-}" in
  up|update|backup|stop)
    exec 9>backend/.server.lock
    flock -n 9 || { echo "Another server operation is in progress." >&2; exit 1; };;
  check) check; exit;;
  logs|status) ;;
  *) echo "Usage: tools/server.sh up|update|status|check|logs|backup|stop" >&2; exit 2;;
esac
if [[ ! -f $ANFILADA_ENV_FILE ]]; then
  [[ $1 == up ]] || { echo "Run tools/server.sh up first." >&2; exit 1; }
  volumes=$(docker volume ls -q --filter "label=com.docker.compose.project=$project")
  [[ -z "$volumes" ]] || { echo "Existing volume: recover backend/server.env first." >&2; exit 1; }
  python3 - "$ANFILADA_ENV_FILE" <<'PY'
import secrets, sys
password = secrets.token_hex(24)
with open(sys.argv[1], 'x') as out:
    print('POSTGRES_PASSWORD=' + password, file=out)
    print(f'ANFILADA_DATABASE_URL=postgresql+psycopg://anfilada:{password}@db:5432/anfilada', file=out)
    print('ANFILADA_JWT_SECRET=' + secrets.token_hex(48), file=out)
    print('ANFILADA_CORS_ORIGINS=["https://localhost"]', file=out)
PY
  echo "Generated backend/server.env. Keep a private copy for recovery."
fi
case "$1" in
  up|update)
    compose build api
    compose up -d --wait --wait-timeout 120 db redis
    # The server is single-process. Schedule downtime outside live battles.
    compose stop api
    backup
    for module in anfilada.db.migrate anfilada.seed; do
      compose run --rm --no-deps -T api .venv/bin/python -m "$module"
    done
    compose up -d --no-deps --wait --wait-timeout 120 api
    check
    echo "API: $address/docs"
    ;;
  stop) compose stop api db redis;;
  status) compose ps;;
  logs) compose logs --tail=100 api;;
  backup) backup;;
esac
