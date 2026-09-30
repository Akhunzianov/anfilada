# 03 — Backend conventions (Python / FastAPI)

## Layering

```
api/routes/*.py   HTTP only: parse, authorise, delegate, serialise. No business logic.
services/*.py     Business logic. Pure functions where possible. Takes a Session.
models/*.py       SQLAlchemy ORM. Schema only, no query logic, no business rules.
schemas/*.py      Pydantic v2 request/response models. Never expose an ORM model directly.
```

A route handler longer than about 15 lines is a signal that logic belongs in a service.

## Style

- Python 3.12, full type annotations, `mypy` strict-ish (see `pyproject.toml`) must pass.
- SQLAlchemy 2.0 style only: `Mapped[...]` / `mapped_column(...)`, `select()` statements.
  No `Query` API, no `Column()` declarations, no raw SQL strings.
- Pydantic v2: `model_config = ConfigDict(...)`, `model_validate`, `model_dump`.
  Not `class Config`, not `.dict()`, not `.parse_obj()`.
- `ruff check` and `ruff format` must be clean.
- Timestamps are `datetime` with `timezone.utc`, always. Never naive datetimes.
- IDs are UUIDs for user-facing entities; content entities use stable human-readable
  string slugs (`hall.dutch.254`) so content files can reference them.

## The XP / currency ledger — read this before touching progression

Progression is **append-only and server-authoritative**. This is the single most
important invariant in the backend.

- The `ledger_entry` table is append-only. There is no `UPDATE`, no `DELETE`. A mistake
  is corrected by appending a compensating entry.
- A balance is *derived* by summing the ledger, never stored as a mutable column. If
  performance ever demands it, add a cache that can be rebuilt from the ledger, and
  document it in an ADR.
- The client submits **events**, not amounts: `{"kind": "hall_checkin", "hall_id": "..."}`.
  The server looks up what that event is worth. A request body containing an XP amount
  is a bug; reject it.
- Every entry carries an **idempotency key** supplied by the client. Re-submitting the
  same key is a no-op that returns the original result. This is what makes offline sync
  safe: a phone that loses connectivity mid-sync will retry, and must not double-award.
- Award values live in one place (`services/ledger.py`), not scattered across routes.

## Offline sync contract

The app queues events locally and flushes them in a batch. Therefore:

- Sync endpoints accept a **list** of events and must be safe to call twice with the
  same list.
- Events carry a client-side `occurred_at`. Trust it for ordering and display, but never
  for anything security- or reward-sensitive — clocks are wrong and users can change them.
- Partial success is normal: return per-event results so the client knows what to
  drop from its queue. Never fail a whole batch because one event was invalid.

## Errors

- Raise `HTTPException` (or the project's typed errors in `core/errors.py`) at the
  boundary. Services raise domain exceptions; the API layer maps them to status codes.
- Validate untrusted input (HTTP bodies, OAuth callbacks, external APIs). Do **not**
  write defensive checks for conditions internal callers cannot produce.
- Error responses are a consistent shape: `{"detail": "...", "code": "snake_case_code"}`.
  The app maps `code` to a localised message; `detail` is for developers and is not shown
  to users, so it does not need translating.

## Tests

- `pytest`, with an in-memory or throwaway Postgres via fixtures in `tests/conftest.py`.
- Test the service layer directly for logic; test routes through `TestClient` for
  wiring, auth and serialisation.
- **Do not mock the database.** Use a real transactional test database. Mocked DB tests
  pass while migrations break.
- Every ledger-touching test must include an idempotency case: submit twice, assert the
  balance moved once.
- Name tests for the behaviour asserted: `test_duplicate_checkin_awards_xp_once`.

## Migrations

Alembic. Autogenerate, then **read and edit** the result — autogenerate misses index
and enum changes and sometimes proposes destructive operations. Every migration must
have a working `downgrade`. Only slice 6 authors migrations; other slices write the
model and flag that a migration is needed.
