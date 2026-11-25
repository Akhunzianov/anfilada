# Local continuation of PR #14

Work is based on `16d436c` (PR #14), on the local branch `slice/5-local-followups`.
No merge, push, PR creation or deployment is part of this work.

## Run and migrate

Backend prerequisites: Python 3.12+, uv, PostgreSQL 16 and Redis 7. Existing users keep
their records and rewards after `uv run python -m anfilada.db.migrate`; they must sign
in again because tokens now identify revocable sessions. Back up a real database first.
The existing `backend/local.db` was not modified.

```sh
cd backend
uv sync --frozen
uv run python -m anfilada.db.migrate
uv run python -m anfilada.seed
uv run uvicorn anfilada.main:app --reload
```

Configure `ANFILADA_REDIS_URL` when Redis is not at `redis://127.0.0.1:6379/0`.
Authentication fails closed when Redis is unavailable. Demo Flutter builds still do
not require a backend. Server builds use `--dart-define=ANFILADA_SERVER=<API URL>`;
the staging build uses `same-origin` and routes requests under `/api`.

On this Windows machine Flutter is at `C:\Users\Кирилл\development\flutter`.
`subst U: C:\Users\Кирилл` provides paths without Cyrillic for tools that cannot handle
the physical path. From `U:\anfilada-draft\app`, run Flutter/Dart through
`U:\development\flutter\bin`. Sequential tests use `flutter test --concurrency=1`.

## Try the account flows

- Sign in, then use Profile to sign out on one device or on every device.
- From the login screen, Recover password sends a recovery code through configured SMTP.
  Enter the code and a new password on that screen. Code lifetime: twenty minutes.
  `ANFILADA_SMTP_HOST`, `ANFILADA_SMTP_PORT`, `ANFILADA_SMTP_FROM`,
  `ANFILADA_SMTP_USER` and `ANFILADA_SMTP_PASSWORD` configure STARTTLS delivery.
  An unconfigured development server does not send codes; the generic response is the
  same for every email. Delivery failure is logged without addresses or codes.
  On an insecure HTTP LAN address, sign-in is kept in memory only. HTTPS or localhost
  is required for persistent web credentials; guest play still opens normally.
- Profile → Import guest progress explains the transfer before the player confirms.
  Local story checkpoints, practice results and event queues move to one account.
  Existing account checkpoints are kept; server validators decide pending rewards.
- Profile → optional activities → Leaderboard. Opening uses device-cached data;
  Refresh explicitly contacts the server. The signed-in player's own rank is included
  even when outside the first twenty entries.
- Rejected sync events appear in Profile under Results requiring attention. They remain
  on the device without blocking newer events or being retried forever.

## Local integration services

`tools/start_wsl_test_services.sh` starts the already installed PostgreSQL/Redis in
WSL and creates the dedicated `anfilada_codex_test` database/role. Its published
password is for this local disposable test environment only. Never use a production
URL for tests. The test role has CREATEDB so restore verification can create and
remove its own temporary databases.

```sh
cd backend
ANFILADA_DATABASE_URL=postgresql+psycopg://anfilada_codex_test:anfilada_test_local@127.0.0.1:5432/anfilada_codex_test \
  uv run pytest tests/integration_redis.py tests/integration_backup.py -q
```

Regular `uv run pytest -q` uses SQLite by default. Set the URL above for the full
PostgreSQL suite. Each ordinary database test uses an isolated schema, as in PR #14.
Redis integration keys expire and tests never flush a Redis database.

## Prepared staging stack — run only after choosing a host

Docker/Compose is required. Copy `tools/staging.env.example` to
`backend/staging.env` (gitignored). Generate strong independent passwords/JWT secrets,
set an explicit HTTPS CORS origin and configure SMTP. Percent-encode special password
characters in `ANFILADA_DATABASE_URL`; its host is the compose service `db`.

Run `sh tools/deploy_staging.sh` from the repository on the chosen host. It builds both
images, starts dependencies, applies migrations and seeds, then starts API/web with
health checks. The site binds `127.0.0.1:8080`. Supply an HTTPS reverse proxy to that
port; API, Redis and PostgreSQL have no host ports. The script neither accesses GitHub
nor changes repository settings. Do not expose the internal service network publicly.

Docker was not installed on the development Windows machine; image builds and the
complete compose stack require verification on a Docker host. No public hostname,
certificate, credentials, SMTP account or paid monitoring provider was created.

## Backups and monitoring

Install PostgreSQL 16 client tools on the operator machine and use the backend Python
environment. Database URLs are read from environment variables, not command arguments:

```sh
cd backend
uv run python ../tools/database_backup.py backup ../backups/staging-2026-11-19.dump
uv run python ../tools/database_backup.py verify ../backups/staging-2026-11-19.dump --url-env ANFILADA_RESTORE_ADMIN_URL
uv run python ../tools/check_staging.py https://your-staging-host.example
```

The backup source is `ANFILADA_DATABASE_URL`. The restore-admin URL must point to an
operator-controlled PostgreSQL instance with CREATEDB permission. The verification
command restores only into a new `anfilada_restore_<uuid>` database; it never restores
over the source and removes its disposable database afterward. It checks archive
checksum, required tables, a migration version and successful row-count queries.
The integration test verifies that a user and both reward entries survive restoration.

Schedule a backup nightly, a restore drill weekly and the monitor every minute using
the host scheduler. Treat any nonzero exit as an alert. Protect backup files (they
contain account data), configure retention, encryption/off-machine storage and an
alert recipient before publishing. These operational choices require the host owner;
no scheduler entries or outbound alerts were created locally.

## Human review

Review the additive migration and session lifetime/rotation, Redis score reconstruction,
guest account ownership, partial-upload persistence and proxy trust settings. The web
secure-storage implementation is not an HttpOnly-cookie session and cannot defend
against same-origin XSS. Existing museum facts still have human-verification warnings.
See ADR 0021 for the design and limits.
