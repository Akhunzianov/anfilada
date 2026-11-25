# What I changed

- Server accounts: additive session/recovery tables, atomic refresh rotation, revocation
  on one/all devices, one-time recovery codes delivered through configurable STARTTLS
  SMTP, byte-aware password validation and production JWT/CORS guards.
- Redis: server-ledger XP ranking and own position, deterministic ties, cache rebuild,
  bounded authentication attempts and dependency readiness.
- Flutter: protected credential storage, serialized refresh/session writes, recovery
  screen, account controls, explicit guest import, cached leaderboard and bilingual text.
- Sync: bounded visit/practice/adventure batches, durable per-batch acknowledgement,
  local rejected-event journals and a Profile disclosure. Wallets are never imported.
- Infrastructure: prepared web/API Docker images, staging compose, local deployment
  script, PostgreSQL backup/restore drill, readiness monitor and extended CI tests.
- Windows tests: replace hard-coded `/tmp` export paths with `Directory.systemTemp`.

# Out-of-slice edits

The user explicitly approved work across slices, token-model changes and the required
Redis/secure-storage dependencies. Shared edits include `backend/src/anfilada/main.py`,
`core/config.py`, `models/__init__.py`, `backend/pyproject.toml`, `app/pubspec.yaml`,
`app/lib/core/{providers,session,auth_client,api_client,router,server_config}.dart`,
both ARB files, migration/tests, CI, deployment and operator documentation. No clean
repository was accessed and no GitHub changes were sent.

# Verification

- Backend: 109 tests passed on SQLite; 109 passed on PostgreSQL 16.
- Separate PostgreSQL/Redis/backup/account/migration run: 17 passed. The backup test
  verifies restoration of a user and both append-only reward entries.
- Ruff check, format check, security rules and mypy: clean (58 source files).
- Architecture and monitoring tool tests: 7 passed. Architecture scan: clean.
- Dependency audit: 55 packages, no known vulnerabilities/adverse statuses.
- Content validator: 0 errors, 104 existing human-verification warnings.
- Flutter: complete suite 300 passed (`--concurrency=2`); static analysis clean;
  release web build succeeded. Earlier targeted storage/sync run: 21 passed;
  UI/refresh/import and corrected postcard/story scenarios: 26 passed.
- Staging/workflow YAML parsed; shell scripts passed `sh -n`; `git diff --check` clean.

# What a reviewer should look at closely

Migration preserves baseline accounts and ledger data, but old tokens require a new
sign-in. Legacy `create_all` adoption remains deliberately blocked after baseline
0001 until a separately reviewed migration plan exists. The existing local SQLite
database was not changed.

Review fixed session lifetimes, concurrent refresh/logout, PostgreSQL timezone
handling, ownership on guest import, unknown/rejected sync results and proxy trust.
Guest event keys survive import; only the server can grant their rewards. Existing
account story checkpoints win conflicts; checkpoints/drawings remain device-local.
Native secure storage differs from browser WebCrypto; same-origin XSS can still access
web bearer credentials. Insecure HTTP LAN demos keep credentials in memory only.

# Not done / follow-ups

- Docker is absent on this machine: Docker image builds and the complete compose stack
  have not been executed. Verify them on a Docker host before treating it as deployed.
- Nothing was published. A host, HTTPS ingress/domain, real secrets, SMTP delivery,
  backup retention/encryption/off-machine storage and alert routing need operator setup.
- No real recovery email was sent; no provider credentials were supplied.
- No Android device/emulator verification was performed. Web build/widget tests do not
  prove platform-keystore behavior on a physical device.
- Existing museum fact verification and panorama memory work remain outside this change.

# Suggested upstreaming order

1. Server account/session schema, routes and tests.
2. Redis dependency, ranking, authentication limits and readiness.
3. Client storage, account UI, guest import and sync behavior.
4. Portable test exports.
5. Prepared staging/backup/monitoring configuration, CI, ADR and operator guide.

All commits are local on `slice/5-local-followups`, based on PR #14 (`16d436c`).
